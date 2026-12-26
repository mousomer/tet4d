"""Keep provider knowledge inside adapters, so that Supabase stays replaceable."""

from __future__ import annotations

import json
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
GAME = ROOT / "godot/Tet4D.Godot"
HISTORY = GAME / "scripts/history"
SQL = sorted((ROOT / "backend/sql").glob("*.sql"))
CONTRACT = json.loads((ROOT / "backend/contract/v1.json").read_text())
VENDOR = re.compile(
    r"supabase|postgrest|pgrst|gotrue|pg_jsonschema|sb_publishable|apikey"
    r"|service_role|access_token|refresh_token|\bjwt\b"
    r"|/(?:auth|rest|functions)/v1|\bauth\.(?:uid|jwt|users|sessions)\b",
    re.IGNORECASE,
)
# The only places that may know a provider. supabase/ is provider-owned entirely.
ADAPTERS = (ROOT / "backend/src/adapters", HISTORY / "provider")


def migrated_files() -> list[Path]:
    roots = [ROOT / "backend/src", ROOT / "backend/sql", ROOT / "backend/contract"]
    roots += [ROOT / "backend/tools", GAME / "scripts", GAME / "scenes"]
    return [
        path
        for root in roots
        for path in sorted(root.rglob("*"))
        if path.suffix in {".js", ".mjs", ".sql", ".json", ".gd", ".tscn"}
        and not any(path.is_relative_to(adapter) for adapter in ADAPTERS)
    ]


def test_provider_names_stay_in_adapters() -> None:
    files = migrated_files()
    assert len(files) > 50
    found = [
        f"{path.relative_to(ROOT)}:{number}"
        for path in files
        for number, line in enumerate(path.read_text().splitlines(), 1)
        if VENDOR.search(line)
    ]
    assert found == []


@pytest.mark.parametrize(
    "text",
    ["select auth.uid()", "/rest/v1/rpc/x", "SUPABASE_URL", "data.access_token"],
)
def test_the_check_recognises_a_leak(text: str) -> None:
    assert VENDOR.search(text)


def test_the_application_receives_its_adapters() -> None:
    source = (ROOT / "backend/src/app.js").read_text()
    imports = set(re.findall(r'from "([^"]+)"', source))
    assert imports == {"../contract/v1.json", "./schema.js", "./errors.js"}
    assert "fetch(" not in source.replace("app.fetch(", "")
    assert not re.search(r"\b(?:Deno|process)\.", source)


def test_portable_sql_needs_only_postgresql() -> None:
    text = "\n".join(path.read_text().lower() for path in SQL)
    assert "create extension" not in text
    schemas = set(re.findall(r"\b(?:references|from|join|into|update)\s+(\w+)\.", text))
    assert schemas <= {"tet4d"}
    # Every function pins its search path, and only named entries raise privilege.
    functions = re.findall(
        r"create function (tet4d\.\w+)(.*?)\bas\s+\$\$", text, re.DOTALL
    )
    assert len(functions) > 20
    assert [name for name, head in functions if "set search_path=" not in head] == []
    definers = {name for name, head in functions if "security definer" in head}
    assert definers == {
        "tet4d.command",
        "tet4d.history_change",
        "tet4d.history_read",
    }


def test_every_sql_refusal_has_a_contract_code() -> None:
    raised = {
        code for path in SQL for code in re.findall(r"'(TD\d{3})'", path.read_text())
    }
    source = (ROOT / "backend/src/errors.js").read_text()
    mapped = dict(re.findall(r'(TD\d{3}): "(\w+)"', source))
    assert raised == mapped.keys()
    codes = CONTRACT["components"]["schemas"]["Error"]["properties"]["error"]["enum"]
    assert set(mapped.values()) <= set(codes)


def test_the_game_calls_only_contract_operations() -> None:
    source = (HISTORY / "tet4d_api.gd").read_text()
    table = source[source.index("const OPERATIONS") : source.index("var address")]
    used = dict(re.findall(r'"(\w+)":"(/[\w/-]+)"', table))
    offered = {
        item["post"]["operationId"]: path
        for path, item in CONTRACT["paths"].items()
        if "post" in item
    }
    assert used and used.items() <= offered.items()
    landing = (HISTORY / "school_landing.gd").read_text()
    forms = landing[landing.index("const FORMS") : landing.index("const LABELS")]
    assert set(re.findall(r'\["(\w+)"', forms)) <= used.keys()


def test_exports_carry_both_client_settings() -> None:
    presets = (GAME / "export_presets.cfg").read_text()
    filters = re.findall(r'^include_filter="(.*)"$', presets, re.MULTILINE)
    assert filters
    for value in filters:
        assert {
            "scripts/history/policy.json",
            "scripts/history/provider/provider.json",
        } <= set(value.split(","))


def test_backend_limits_match_the_client_and_the_ordinary_path() -> None:
    names = r"max_body|max_windows|max_actions|calls_per_minute|account_budget"
    rule = re.compile(rf"\b({names}) constant int := ([\d *]+);")
    portable = dict(rule.findall((ROOT / "backend/sql/002_history.sql").read_text()))
    budget = ROOT / "supabase/migrations/20261220051412_history_budget.sql"
    ordinary = dict(rule.findall(budget.read_text()))

    def value(text: str) -> int:
        total = 1
        for part in text.split("*"):
            total *= int(part)
        return total

    assert len(portable) == 5
    assert {k: value(v) for k, v in portable.items()} == {
        k: value(v) for k, v in ordinary.items()
    }
