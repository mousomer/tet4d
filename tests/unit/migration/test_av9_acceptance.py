from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

import pytest

from tools.benchmarks.av9_acceptance import cases, validate

ROOT = Path(__file__).resolve().parents[3]
PROJECT = ROOT / "godot/Tet4D.Godot"
PROTOCOL = json.loads(
    (PROJECT / "tests/fixtures/av9/integration_protocol.json").read_text()
)
LIFECYCLE = json.loads(
    (PROJECT / PROTOCOL["lifecycle_fixture"].removeprefix("res://")).read_text()
)


def row():
    case = cases(PROTOCOL, LIFECYCLE)[0]
    commands = (
        case["trace"]["commands"]
        + [case["trace"]["terminal_command"]]
        + case["trace"]["post_terminal_commands"]
    )
    cell = {
        "id": 0,
        "position": [0.0] * case["dimension"],
        "velocity": [1.0] * case["dimension"],
        "escaping": True,
    }
    final = deepcopy(cell)
    final["position"][0] = 0.25
    phase = {
        "hashes": ["native"] * (len(commands) + 1),
        "commands": commands,
        "terminal": True,
        "profile_isolated": True,
        "fresh_before_boot": True,
        "window": case["window"],
        "loaded_values": case["settings"],
        "source_cells": 1,
        "initial_release_cells": 0,
        "events": [],
        "frame_ms": [1000 * PROTOCOL["sample_seconds"] / PROTOCOL["sample_frames"]]
        * PROTOCOL["sample_frames"],
        "peak_audio_players": 1,
        "audio_player_limit": 1,
        "after_reset": {
            "field": 0,
            "release_batches": 0,
            "voices": 0,
            "completion_instances": 0,
        },
        "nodes_before": 1,
        "nodes_after": 1,
        "initial_cells": [],
        "repeat_initial_cells": [],
        "final_cells": [],
        "board_shape": case["board_shape"],
    }
    on = deepcopy(phase)
    on.update(
        initial_release_cells=1,
        initial_cells=[cell],
        repeat_initial_cells=[deepcopy(cell)],
        final_cells=[final],
        events=[{"identity": "owner:1:1:0", "kind": "game_over"}],
    )
    return {
        "case": case,
        "rendered": False,
        "requested_values": case["settings"],
        "failures": [],
        "effects_off": phase,
        "effects_on": on,
    }


def test_reviewed_first_slice_coverage_and_no_premature_closure():
    matrix = cases(PROTOCOL, LIFECYCLE)
    assert len(matrix) == 48
    assert {case["dimension"] for case in matrix} == {2, 3, 4}
    assert {case["accessibility"] for case in matrix} == {
        "standard",
        "high_contrast",
        "reduced_motion",
    }
    assert {case["boundary_mode"] for case in matrix} == {"mixed", "confined", "escape"}
    item = row()
    summary = validate([item], [item["case"]], PROTOCOL, False)
    assert summary["contexts"] == 1 and summary["av9_complete"] is False
    assert summary["uncovered"] == PROTOCOL["uncovered"]


@pytest.mark.parametrize(
    ("path", "value"),
    [
        ("effects_on.hashes.0", "changed"),
        ("effects_on.commands", []),
        ("effects_on.window", [1, 1]),
        ("effects_on.loaded_values", {}),
        ("effects_on.events", row()["effects_on"]["events"] * 2),
        ("effects_on.events", []),
        ("effects_on.hashes", []),
        ("effects_on.frame_ms", [1.0]),
        ("effects_on.frame_ms.0", float("nan")),
        ("effects_on.nodes_after", 2),
        ("effects_on.after_reset.field", 1),
        ("effects_on.peak_audio_players", 2),
        ("effects_on.final_cells.0.position.0", float("nan")),
        ("effects_on.final_cells.0.id", 99),
        ("effects_on.repeat_initial_cells", []),
        ("effects_on.final_cells", row()["effects_on"]["initial_cells"]),
        ("effects_off.events", row()["effects_on"]["events"]),
        ("failures", ["failed"]),
        ("rendered", True),
        ("effects_on.profile_isolated", False),
        ("effects_on.fresh_before_boot", False),
    ],
)
def test_rejects_misleading_evidence(path, value):
    item = row()
    expected = deepcopy(item["case"])
    parts = [int(part) if part.isdigit() else part for part in path.split(".")]
    target = item
    for part in parts[:-1]:
        target = target[part]
    target[parts[-1]] = deepcopy(value)
    with pytest.raises(ValueError):
        validate([item], [expected], PROTOCOL, False)


def test_rejects_missing_and_duplicate_contexts():
    item = row()
    with pytest.raises(ValueError):
        validate([], [item["case"]], PROTOCOL, False)
    with pytest.raises(ValueError):
        validate([item, item], [item["case"]], PROTOCOL, False)
    protocol = deepcopy(PROTOCOL)
    protocol["groups"].append(protocol["groups"][0])
    with pytest.raises(ValueError):
        cases(protocol, LIFECYCLE)
