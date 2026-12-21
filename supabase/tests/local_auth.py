"""Run directly against a disposable local Supabase CLI project after migration."""

import hashlib
import json
import os
import secrets
import subprocess
import uuid
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import HTTPRedirectHandler, ProxyHandler, Request, build_opener


class LocalOnly(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def assert_cascade(runner, owner):
    for table in ("public.history", "public.short_totals", "tet4d_history.rate"):
        count = subprocess.check_output(
            [
                "docker",
                "exec",
                runner,
                "psql",
                "-U",
                "postgres",
                "-Atc",
                f"select count(*) from {table} where owner='{owner}'",
            ]
        )
        assert count.strip() == b"0"


def ingest_corpus(request, token):
    if "TET4D_HISTORY_CORPUS" not in os.environ:
        return
    folder = Path(os.environ["TET4D_HISTORY_CORPUS"])
    rpc = "/rest/v1/rpc/history_sync"
    receipts = 0
    for path in folder.glob("*.json"):
        text = path.read_text()
        data = json.loads(text)
        if "day" in data:
            reply = request(
                rpc,
                token,
                {
                    "operation": "totals",
                    "profile_id": folder.name,
                    "day_utc": data["day"],
                    "version_no": data["revision"],
                    "games": data["count"],
                    "duration_ms": data["active_ms"],
                },
            )
            assert str(reply) == str(data["revision"])
            continue
        args = {
            "operation": "upload",
            "profile_id": folder.name,
            "item_id": data["record_id"],
            "body": text,
        }
        assert (
            request(rpc, token, args) == hashlib.sha256(path.read_bytes()).hexdigest()
        )
        receipts += 1
    assert receipts == 9
    print("Recorder corpus accepted with nine exact receipts")


def stack_status():
    return json.loads(
        subprocess.check_output(
            (
                [os.environ["TET4D_SUPABASE_CLI"]]
                if "TET4D_SUPABASE_CLI" in os.environ
                else ["npx", "--yes", "supabase"]
            )
            + ["status", "--output", "json"]
        )
    )


def main():
    status = stack_status()
    url = "http://127.0.0.1:54321"
    if status["API_URL"] != url:
        raise RuntimeError("Only a disposable local stack on port 54321 is supported")
    opener = build_opener(ProxyHandler({}), LocalOnly())

    def request(path, token=None, data=None, expected=(200,)):
        headers = {"apikey": status["ANON_KEY"], "Content-Type": "application/json"}
        if token:
            headers["Authorization"] = "Bearer " + token
        body = json.dumps(data).encode() if data is not None else None
        try:
            response = opener.open(Request(url + path, body, headers), timeout=10)
        except HTTPError as exc:
            if exc.code not in expected:
                raise RuntimeError(f"Unexpected HTTP {exc.code} on {path}") from None
            return None
        with response:
            if response.status not in expected:
                raise RuntimeError(f"Unexpected HTTP {response.status} on {path}")
            return json.load(response)

    def provision():
        credentials = {
            "email": f"synthetic-{uuid.uuid4().hex}@example.com",
            "password": secrets.token_urlsafe(32),
        }
        request(
            "/auth/v1/admin/users",
            status["SERVICE_ROLE_KEY"],
            {**credentials, "email_confirm": True},
            (200, 201),
        )
        return request("/auth/v1/token?grant_type=password", data=credentials)

    a, b = provision(), provision()
    first, second = a["access_token"], b["access_token"]
    profile, record = str(uuid.uuid4()), str(uuid.uuid4())
    fixture = Path(__file__).with_name("history.sql").read_text()
    payload = json.loads(Path(__file__).with_name("play.json").read_text())
    payload.update(player_id=profile, record_id=record)
    upload = {
        "operation": "upload",
        "profile_id": profile,
        "item_id": record,
        "body": json.dumps(payload),
    }
    rpc = "/rest/v1/rpc/history_sync"
    query = "/rest/v1/history?record_id=eq." + record
    receipt = request(rpc, first, upload)
    retry = request(rpc, first, upload)
    assert receipt == retry and len(request(query, first)) == 1
    assert request(query, second) == []
    request(
        "/rest/v1/history",
        second,
        {"owner": a["user"]["id"], "record_id": record},
        (403,),
    )
    request(rpc, second, {"operation": "delete_profile", "profile_id": profile})
    assert request(query, first)[0]["digest"] == receipt
    ingest_corpus(request, first)
    if runner := os.environ.get("TET4D_DISPOSABLE_DB"):
        if not runner.startswith("supabase_db_"):
            raise ValueError("Expected disposable Supabase container name")
        subjects = "".join(
            f"set tet4d.test_owner_{name} = '{uuid.UUID(user['user']['id'])}';\n"
            for name, user in (("a", a), ("b", b))
        )
        subprocess.run(
            [
                "docker",
                "exec",
                "-i",
                runner,
                "psql",
                "-U",
                "postgres",
                "-v",
                "ON_ERROR_STOP=1",
            ],
            input=subjects
            + "set tet4d.test_play = '"
            + json.dumps(payload).replace("'", "''")
            + "';\n"
            + fixture,
            text=True,
            check=True,
        )
        endpoint = "/functions/v1/delete-own-account"
        request(
            endpoint, second, {"confirmation": "DELETE", "id": a["user"]["id"]}, (400,)
        )
        assert request(query, first)[0]["digest"] == receipt
        request(
            rpc,
            first,
            {
                "operation": "totals",
                "profile_id": profile,
                "day_utc": "2026-01-01",
                "version_no": 1,
                "games": 1,
                "duration_ms": 1000,
            },
        )
        assert request(endpoint, first, {"confirmation": "DELETE"})["deleted"]
        assert request(query, first, expected=(200, 401, 403)) in ([], None)
        owner = uuid.UUID(a["user"]["id"])
        assert_cascade(runner, owner)
        request(
            "/auth/v1/token?grant_type=refresh_token",
            data={"refresh_token": a["refresh_token"]},
            expected=(400, 401, 403),
        )
        request(rpc, first, upload, (401, 403, 409))
        assert request("/auth/v1/user", second)["id"] == b["user"]["id"]
        print("Self-deletion, foreign target rejection, cascade and stale retry passed")
    print(
        "Local Auth and REST: retry, foreign read/write and deletion isolation passed"
    )


if __name__ == "__main__":
    main()
