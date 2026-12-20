"""Consume files from the Godot job. No network access or synthetic reconstruction."""

import csv
import json
import os
from pathlib import Path

import pytest

from tools.history.export_history import export, read_profile


@pytest.fixture
def recorded_profile():
    if "TET4D_HISTORY_CORPUS" not in os.environ:
        pytest.skip("Requires the Godot history integration lane")
    return Path(os.environ["TET4D_HISTORY_CORPUS"])


def test_recorder_export(recorded_profile, tmp_path):
    records, daily = read_profile(recorded_profile)
    assert len(records) == 9
    assert sum(row["count"] for row in daily.values()) == 3
    assert sum(row["active_ms"] for row in daily.values()) == 2100
    rows = export(recorded_profile, tmp_path / "out")
    assert len(rows["games"]) == 6 and len(rows["activities"]) == 3
    assert sorted(row[6] for row in rows["activities"]) == [2, 3, 4]
    with (tmp_path / "out/games.csv").open() as stream:
        games = list(csv.DictReader(stream))
    assert sum(int(row["locks"]) for row in games) == 66
    assert sum(int(row["layers"]) for row in games) == 6
    assert len(rows["windows"]) == 18
    explorer = {
        a
        for doc in records.values()
        if doc["kind"] == "explorer"
        for w in doc["windows"]
        for a in w["actions"]
    }
    assert {
        "rotate_xw_neg",
        "rotate_zw_pos",
        "camera_turn_xy_neg",
        "camera_fit_view",
        "resize",
        "topology",
        "replace",
        "target",
        "retry",
        "move_y_pos",
    } <= explorer


def test_disposable_history(recorded_profile):
    import subprocess
    import sys

    if "TET4D_DISPOSABLE_DB" not in os.environ:
        pytest.skip("Disposable Supabase lane only")
    assert os.environ["TET4D_DISPOSABLE_DB"].startswith("supabase_db_")
    assert recorded_profile.is_dir()
    # Suppress raw CLI and server diagnostics, including local keys.
    driver = Path(__file__).resolve().parents[2] / "supabase/tests/local_auth.py"
    result = subprocess.run(
        [sys.executable, str(driver)],
        cwd=os.environ.get("TET4D_STACK_DIR"),
        capture_output=True,
        check=False,
    )
    if result.returncode:
        pytest.fail(f"Disposable Supabase check failed (exit {result.returncode})")
    assert b"Recorder corpus accepted" in result.stdout
    assert b"cascade and stale retry passed" in result.stdout


def test_compact(recorded_profile, tmp_path):
    records, _ = read_profile(recorded_profile)
    controlled = [doc for doc in records.values() if doc.get("locks") == 10]
    assert {doc["config"]["set"] for doc in controlled} == {
        "classic",
        "embedded_2d",
        "embedded_3d",
    }
    for doc in controlled:
        assert set(doc) == {
            "active_ms",
            "build",
            "clears",
            "config",
            "end",
            "kind",
            "layers",
            "locks",
            "max_level",
            "occupied",
            "player_id",
            "record_id",
            "schema",
            "score",
            "start_score",
            "started",
            "windows",
        }
        assert set(doc["config"]) == {
            "actor",
            "assistance",
            "binding",
            "dimension",
            "gravity_ms",
            "initial_level",
            "rules",
            "set",
            "shape",
            "topology",
            "view",
        }
        assert doc["active_ms"] == 240350
        first, middle, last = doc["windows"]
        assert [(w["start_ms"], w["duration_ms"]) for w in doc["windows"]] == [
            (0, 120000),
            (120000, 120000),
            (240000, 350),
        ]
        for window in doc["windows"]:
            assert set(window) == {
                "actions",
                "changes",
                "complete",
                "duration_ms",
                "help_count",
                "help_ms",
                "layers",
                "level",
                "locks",
                "occupied",
                "pairs",
                "peak",
                "planning",
                "score_delta",
                "start_level",
                "start_ms",
                "travel",
            }
            assert window["occupied"] is window["peak"] is None
            assert window["complete"] is True
        assert first["planning"] == [1, 100, 10000]
        assert first["travel"] == {"orbit": 90, "pan": 0.5, "zoom": 0.25}
        assert first["pairs"] == {"camera/camera": 2, "move/camera": 1, "move/move": 1}
        assert first["actions"]["move_right"] == [2, 1, 1, 1, 2, 250, 42500]
        assert first["actions"]["auto_move_left"] == [1, 0, 0, 0, 0, 0, 0]
        assert middle["actions"] == last["actions"] == {}
        assert (last["locks"], last["layers"], last["score_delta"]) == (10, 2, 17)
        assert json.loads(json.dumps(doc)) == doc
    # Identical receipts produce identical windows independent of catalogue.
    assert all(doc["windows"] == controlled[0]["windows"] for doc in controlled)
    export(recorded_profile, tmp_path / "compact")
    with (tmp_path / "compact/actions.csv").open() as stream:
        right = [
            row
            for row in csv.DictReader(stream)
            if row["action"] == "move_right" and row["interval_ms"] == "250"
        ]
    assert len(right) == 3
    for row in right:
        assert [
            int(row[k])
            for k in (
                "attempts",
                "rejected",
                "reversals",
                "repeats",
                "interval_count",
                "interval_squared_ms2",
            )
        ] == [2, 1, 1, 1, 2, 42500]
