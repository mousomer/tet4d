import copy
import json

import pytest

from tools.history.export_history import ROOT, VALIDATE, decode


def test_effective_sql_schema():
    source = next(
        p.read_text()
        for p in sorted((ROOT / "supabase/migrations").glob("*.sql"), reverse=True)
        if "function public.valid_game_history(" in p.read_text().lower()
    )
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
    migrations = ROOT / "supabase/migrations"
    sql = next(migrations.glob("*_history_budget.sql")).read_text()
    for assignment in (
        "max_body constant int := 512 * 1024;",
        "max_windows constant int := 360;",
        "max_actions constant int := 500000;",
        "account_budget constant int := 4 * 1024 * 1024;",
        "calls_per_minute constant int := 30;",
    ):
        assert assignment in sql
    assert policy["sync"]["submission_ms"] * 30 >= 60000
    assert policy["sync"]["cooldown_ms"] >= 60000
    assert policy["auth"]["password_length"] >= 6
    play = VALIDATE.schema["oneOf"][0]["properties"]
    assert policy["recording"]["minimum_locks"] == play["locks"]["minimum"] == 10
    for branch in VALIDATE.schema["oneOf"]:
        window = branch["properties"]["windows"]["items"]["properties"]
        assert (
            policy["recording"]["window_ms"]
            == window["duration_ms"]["maximum"]
            == 120000
        )
    assert (
        "window_ms constant integer := 120000;"
        in next(migrations.glob("*_history_conformance.sql")).read_text()
    )
