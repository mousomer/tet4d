"""Consume files from the Godot job. No network access or synthetic reconstruction."""

import csv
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
