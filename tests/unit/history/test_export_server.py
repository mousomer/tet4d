"""Exercise the export of a whole backend without a database."""

import csv
import json
import re
from pathlib import Path
from uuid import uuid4

import pytest

from tools.history.export_history import COLUMNS, DICTIONARY
from tools.history.export_server import export, read_key

PLAY = Path(__file__).resolve().parents[3] / "supabase/tests/play.json"
KEY = bytes(32)


def game(player, profile, **changes):
    doc = json.loads(PLAY.read_text(encoding="utf-8"))
    doc.update(player_id=profile, record_id=str(uuid4()), **changes)
    return {"player": player, "profile": profile, "body": json.dumps(doc)}


def totals(player, profile, count):
    doc = {"day": "2026-12-26", "revision": count, "count": count, "active_ms": 900}
    return {"player": player, "profile": profile, "body": json.dumps(doc)}


def text(rows, end=None):
    lines = [*rows, {"end": len(rows) if end is None else end}]
    return "\n".join(json.dumps(line) for line in lines)


def test_two_computers_are_one_player_and_codes_repeat(tmp_path):
    a, b = str(uuid4()), str(uuid4())
    home, school, other = str(uuid4()), str(uuid4()), str(uuid4())
    source = [
        game(a, home),
        game(a, school),
        totals(a, home, 2),
        totals(a, school, 3),
        game(b, other),
    ]
    rows = export(text(source), KEY, tmp_path / "one")
    names = [row[1] for row in rows["games"]]
    assert sorted(names.count(name) for name in set(names)) == [1, 2]
    pupil = max(set(names), key=names.count)
    assert [(row[0], row[3]) for row in rows["short_totals"]] == [
        (pupil, 2),
        (pupil, 3),
    ]
    assert export(text(source), KEY, tmp_path / "two") == rows
    changed = export(text(source), bytes([1] * 32), tmp_path / "three")
    assert not set(names) & {row[1] for row in changed["games"]}
    files = "".join(p.read_text() for p in (tmp_path / "one").iterdir())
    records = [json.loads(row["body"]).get("record_id", a) for row in source]
    for hidden in (a, b, home, school, other, *records):
        assert hidden not in files


def test_a_provider_reply_reads_the_same(tmp_path):
    source = text([game(str(uuid4()), str(uuid4()))])
    rows = [{"line": line} for line in source.splitlines()]
    direct = export(source, KEY, tmp_path / "direct")
    assert export(json.dumps({"rows": rows}), KEY, tmp_path / "reply") == direct
    assert export(json.dumps(rows), KEY, tmp_path / "list") == direct


def test_cut_foreign_or_empty_input_writes_nothing(tmp_path):
    good = game(str(uuid4()), str(uuid4()))
    foreign = {**good, "profile": str(uuid4())}
    cases = ["", text([]), text([good], end=2), json.dumps(good), text([foreign])]
    for source in cases:
        with pytest.raises(ValueError):
            export(source, KEY, tmp_path / "out")
    assert not (tmp_path / "out").exists()


def test_key_is_private_and_never_replaced(tmp_path):
    path = tmp_path / "key"
    with pytest.raises(FileNotFoundError):
        read_key(path, create=False)
    key = read_key(path, create=True)
    assert path.stat().st_mode & 0o777 == 0o600
    assert read_key(path, create=False) == key
    with pytest.raises(FileExistsError):
        read_key(path, create=True)
    path.write_text("short")
    with pytest.raises(ValueError):
        read_key(path, create=False)


def test_dictionary_describes_every_exported_column(tmp_path):
    player, profile = str(uuid4()), str(uuid4())
    doc = json.loads(game(player, profile)["body"])
    doc["windows"][0]["changes"] = [[50, "level", 2]]
    doc["windows"][0]["travel"] = {"orbit": 2.5}
    source = [
        {"player": player, "profile": profile, "body": json.dumps(doc)},
        totals(player, profile, 2),
    ]
    export(text(source), KEY, tmp_path / "out")

    def read(name):
        with (tmp_path / "out" / name).open(newline="", encoding="utf-8") as file:
            return list(csv.DictReader(file))

    entries = read(DICTIONARY.name)
    described = {name: [] for name in COLUMNS}
    for entry in entries:
        described[entry["table"]].append(entry["column"])
        assert entry["description"]
    assert described == {name: columns.split() for name, columns in COLUMNS.items()}
    forms = {
        "code": "[0-9a-f]{24}",
        "integer": "-?[0-9]+",
        "number": "-?[0-9.]+",
        "boolean": "True|False",
        "json": "[{].*[}]",
        "text": ".+",
    }
    for table in COLUMNS:
        for row in read(table + ".csv"):
            for entry in (e for e in entries if e["table"] == table):
                value, form = row[entry["column"]], forms[entry["type"]]
                empty = "Empty" in entry["description"] or table == "windows"
                assert re.fullmatch(form, value) or (value == "" and empty), entry
