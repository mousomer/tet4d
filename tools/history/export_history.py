"""Export a single player's completed files. Requires jsonschema."""

import argparse
import csv
import json
import secrets
from datetime import date
from pathlib import Path
from uuid import UUID

from jsonschema import Draft7Validator

ROOT = Path(__file__).resolve().parents[2]
DICTIONARY = Path(__file__).with_name("data_dictionary.csv")
SCHEMA = ROOT / "config/schema/game_history_v6.schema.json"
VALIDATE = Draft7Validator(json.loads(SCHEMA.read_text(encoding="utf-8")))
WINDOW_MS = VALIDATE.schema["oneOf"][0]["properties"]["windows"]["items"]["properties"][
    "duration_ms"
]["maximum"]
COLUMNS = {
    "games": "record player schema day ordinal build dimension piece_set shape topology initial_level gravity_ms binding view actor assistance rules active_ms locks start_score score layers max_level occupied end clears",
    "activities": "record player schema day ordinal build dimension piece_set shape topology initial_level gravity_ms binding view actor assistance rules active_ms kind completed end lesson",
    "windows": "record window start_ms duration_ms complete help_count help_ms planning_count planning_ms planning_squared_ms2 locks layers score_delta occupied peak start_level level orbit_degrees pan_fraction zoom_log",
    "actions": "record window action attempts rejected reversals repeats interval_count interval_ms interval_squared_ms2",
    "transitions": "record window source target count",
    "changes": "record window offset_ms setting value",
    "short_totals": "player day revision count active_ms",
}


def decode(path, player):
    return decode_text(path.read_text(encoding="utf-8"), player)


def number(text):
    """JSON may write a whole number as 2.0. The CSV files write it as 2."""
    value = float(text)
    return int(value) if value.is_integer() else value


def decode_text(text, player):
    data = json.loads(text, parse_float=number)
    if not isinstance(data, dict):
        raise TypeError("Expected one aggregate per file")
    if set(data) == {"count", "revision", "active_ms", "day"}:
        return decode_daily(data)

    if not VALIDATE.is_valid(data) or data["player_id"] != player:
        raise ValueError("Unsupported or foreign record")
    if len(data["config"]["shape"]) != data["config"]["dimension"]:
        raise ValueError("Invalid board rank")
    windows = data["windows"]
    if any(w["start_ms"] != i * WINDOW_MS for i, w in enumerate(windows)):
        raise ValueError("Invalid window order")
    if any(w["duration_ms"] != WINDOW_MS for w in windows[:-1]):
        raise ValueError("Non-final partial window")
    if sum(w["duration_ms"] for w in windows) != data["active_ms"]:
        raise ValueError("Invalid exposure")
    check_counters(data, windows)
    return data


def decode_daily(data):
    date.fromisoformat(data["day"])
    if any(
        type(data[k]) is not int or data[k] < 0
        for k in ("count", "active_ms", "revision")
    ):
        raise ValueError("Invalid daily totals")
    return data


def check_counters(data, windows):
    for window in windows:
        for attempts, rejected, reversed_count, repeats, intervals, _, _ in window[
            "actions"
        ].values():
            if (
                rejected + reversed_count > attempts
                or max(repeats, intervals) > attempts
            ):
                raise ValueError("Impossible action counters")
    if data["kind"] != "play":
        return
    for key in ("locks", "layers"):
        if sum(w[key] for w in windows) != data[key]:
            raise ValueError("Inconsistent totals")
    if sum(int(k) * v for k, v in data["clears"].items()) != data["layers"]:
        raise ValueError("Inconsistent clear histogram")
    if (
        all(w["complete"] for w in windows)
        and sum(w["score_delta"] for w in windows)
        != data["score"] - data["start_score"]
    ):
        raise ValueError("Inconsistent score")


def append_record(rows, doc, player, record, day, ordinal):
    config = doc["config"]
    common = [
        record,
        player,
        doc["schema"],
        day,
        ordinal,
        doc["build"],
        config["dimension"],
        config["set"],
        "x".join(str(int(n)) for n in config["shape"]),
    ]
    common.extend(
        config[k]
        for k in (
            "topology",
            "initial_level",
            "gravity_ms",
            "binding",
            "view",
            "actor",
            "assistance",
            "rules",
        )
    )
    common.append(doc["active_ms"])
    if doc["kind"] == "play":
        fields = (
            "locks",
            "start_score",
            "score",
            "layers",
            "max_level",
            "occupied",
            "end",
        )
        rows["games"].append(
            common + [doc[k] for k in fields] + [json.dumps(doc["clears"])]
        )
    else:
        rows["activities"].append(
            common + [doc["kind"], doc["completed"], doc["end"], config.get("lesson")]
        )
    for i, window in enumerate(doc["windows"]):
        keys = [record, i]
        basic = ("start_ms", "duration_ms", "complete", "help_count", "help_ms")
        outcome = (
            "locks",
            "layers",
            "score_delta",
            "occupied",
            "peak",
            "start_level",
            "level",
        )
        rows["windows"].append(
            keys
            + [window[k] for k in basic]
            + window["planning"]
            + [window.get(k) for k in outcome]
            + [window["travel"].get(k) for k in ("orbit", "pan", "zoom")]
        )
        for action, counters in window["actions"].items():
            rows["actions"].append(keys + [action] + counters)
        for pair, count in window["pairs"].items():
            rows["transitions"].append(keys + pair.split("/") + [count])
        for change in window["changes"]:
            rows["changes"].append(keys + change)


def read_profile(source):
    player = str(UUID(source.name))
    records = {}
    daily = {}
    for path in sorted(source.glob("*.json")):
        doc = decode(path, player)
        if "day" in doc:
            old = daily.get(doc["day"])
            if old and old["revision"] == doc["revision"] and old != doc:
                raise ValueError("Conflicting daily revision")
            if not old or old["revision"] < doc["revision"]:
                daily[doc["day"]] = doc
        elif records.setdefault(doc["record_id"], doc) != doc:
            raise ValueError("Conflicting record")
    return records, daily


def append_player(rows, player, records, daily, code):
    """Add one player's results. Days count from that player's first result."""
    dates = [d["day"] for d in daily] + [d["started"][:10] for d in records]
    first = date.fromisoformat(min(dates))
    for i, doc in enumerate(
        sorted(records, key=lambda d: (d["started"], d["record_id"]))
    ):
        day = (date.fromisoformat(doc["started"][:10]) - first).days
        append_record(rows, doc, player, code(doc["record_id"]), day, i)
    for totals in sorted(daily, key=lambda d: d["day"]):
        rows["short_totals"].append(
            [
                player,
                (date.fromisoformat(totals["day"]) - first).days,
                totals["revision"],
                totals["count"],
                totals["active_ms"],
            ]
        )


def write(rows, output):
    output.mkdir(parents=True, exist_ok=True)
    if any(output.iterdir()):
        raise ValueError("Choose an empty export directory")
    for name, columns in COLUMNS.items():
        with (output / (name + ".csv")).open("x", newline="", encoding="utf-8") as file:
            writer = csv.writer(file)
            writer.writerow(columns.split())
            writer.writerows(rows[name])
    (output / DICTIONARY.name).write_bytes(DICTIONARY.read_bytes())


def export(source, output):
    records, daily = read_profile(source)
    if not records and not daily:
        raise ValueError("No completed results")
    rows = {name: [] for name in COLUMNS}
    append_player(
        rows,
        secrets.token_hex(12),
        list(records.values()),
        list(daily.values()),
        lambda _record: secrets.token_hex(12),
    )
    write(rows, output)
    return rows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    export(args.profile, args.output)
