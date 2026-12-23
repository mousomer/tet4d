import copy
import json
import math
import re

import pytest

from tools.history.export_history import ROOT, VALIDATE, decode


def effective_definition(function: str) -> str:
    """Return the body of the latest migration that (re)defines ``function``."""
    needle = f"function {function}("
    return next(
        path.read_text()
        for path in sorted((ROOT / "supabase/migrations").glob("*.sql"), reverse=True)
        if needle in path.read_text().lower()
    )


def sql_constants(source: str) -> dict[str, int]:
    """Parse ``name constant int[eger] := a * b;`` declarations into values."""
    pattern = r"(\w+)\s+constant\s+int(?:eger)?\s*:=\s*([0-9\s*]+);"
    return {
        name: math.prod(int(factor) for factor in expression.split("*"))
        for name, expression in re.findall(pattern, source)
    }


def test_effective_sql_schema():
    source = effective_definition("public.valid_game_history")
    schema = VALIDATE.schema.copy()
    schema.pop("description")
    schema.pop("$schema")
    assert json.loads(source.split("$schema$")[1]) == schema
    VALIDATE.check_schema(VALIDATE.schema)


@pytest.mark.parametrize(
    "change",
    [
        lambda d: d.update(duration=d.pop("active_ms")),
        lambda d: d.pop("config"),
        lambda d: d.update(locks="10"),
        lambda d: d.update(schema=7),
        lambda d: d["windows"][0]["actions"]["hard_drop"].pop(),
        lambda d: d["windows"][0]["actions"].update(raw_input=[0] * 7),
        lambda d: d["windows"][0]["actions"]["hard_drop"].__setitem__(1, 13),
        lambda d: d["windows"][0].update(start_ms=1),
        lambda d: d.update(clears={"2": 1}),
        lambda d: d.update(score=61),
        lambda d: d["config"].update(shape=[10, 20, 30]),
        lambda d: d["windows"][0].update(planning=[-1, 0, 0]),
    ],
)
def test_bad_document(change, tmp_path):
    doc = json.loads((ROOT / "supabase/tests/play.json").read_text())
    owner = "00000000-0000-4000-8000-000000000001"
    doc.update(player_id=owner, record_id=owner)
    p = tmp_path / "doc.json"
    p.write_text(json.dumps(doc))
    assert decode(p, owner) == doc
    bad = copy.deepcopy(doc)
    change(bad)
    p.write_text(json.dumps(bad))
    with pytest.raises(ValueError):
        decode(p, owner)


def test_policy_matches_effective_limits():
    policy = json.loads(
        (ROOT / "godot/Tet4D.Godot/scripts/history/policy.json").read_text()
    )
    server = sql_constants(effective_definition("public.history_sync"))
    assert {
        "max_body",
        "max_windows",
        "max_actions",
        "calls_per_minute",
        "account_budget",
    } <= server.keys()
    assert all(value > 0 for value in server.values())
    # The server counts calls per one-minute bucket; the client must stay inside it.
    minute_ms = 60000
    assert policy["sync"]["submission_ms"] * server["calls_per_minute"] >= minute_ms
    assert policy["sync"]["cooldown_ms"] >= minute_ms
    assert policy["auth"]["password_length"] >= 6
    play = VALIDATE.schema["oneOf"][0]["properties"]
    assert policy["recording"]["minimum_locks"] == play["locks"]["minimum"]
    validator = sql_constants(effective_definition("public.valid_game_history"))
    for branch in VALIDATE.schema["oneOf"]:
        window = branch["properties"]["windows"]["items"]["properties"]
        assert (
            policy["recording"]["window_ms"]
            == window["duration_ms"]["maximum"]
            == validator["window_ms"]
        )
