"""The module's one validator accepts the shipped config and rejects bad edits."""

from __future__ import annotations

import copy
import itertools
import json
import shutil
import subprocess
import sys
from pathlib import Path

import pytest
from tet4d_pieces import PieceConfigError, validate_config_dir
from tet4d_pieces._config import (
    SHAPE_LISTS,
    piece_sets,
    validate_debug_blocks,
    validate_generators,
    validate_piece_sets,
)

MODULE_ROOT = Path(__file__).resolve().parents[1]
CONFIG = MODULE_ROOT / "config"


def _load(name: str) -> dict:
    return json.loads((CONFIG / name).read_text(encoding="utf-8"))


def test_shipped_config_is_valid():
    validate_config_dir(CONFIG)


# Shipped before this check existed; kept so fixed-seed games replay unchanged.
KNOWN_SPLIT = {
    "pieces_4d_5": {"TEE4", "CORK4", "FORK4"},
    "pieces_4d_6": {"FORK6"},
}
KNOWN_REPEATS = {"pieces_4d_5": {("SKEW4_B", "STAIR4")}}


def _is_connected(cells) -> bool:
    remaining = set(cells)
    queue = [remaining.pop()]
    while queue:
        cell = queue.pop()
        touching = {
            other
            for other in remaining
            if sum(abs(a - b) for a, b in zip(cell, other)) == 1
        }
        remaining -= touching
        queue.extend(touching)
    return not remaining


def _turned_forms(cells) -> set:
    """Every form the shape takes under quarter-turns, moved to the origin."""

    def settled(form):
        low = [min(axis) for axis in zip(*form)]
        return tuple(sorted(tuple(v - m for v, m in zip(c, low)) for c in form))

    forms = {settled(cells)}
    queue = list(forms)
    while queue:
        form = queue.pop()
        for a, b in itertools.combinations(range(len(form[0])), 2):
            turned = []
            for cell in form:
                moved = list(cell)
                moved[a], moved[b] = cell[b], -cell[a]
                turned.append(tuple(moved))
            result = settled(turned)
            if result not in forms:
                forms.add(result)
                queue.append(result)
    return forms


@pytest.mark.parametrize("key", SHAPE_LISTS)
def test_pieces_are_connected_and_distinct(key):
    records = piece_sets()[key]
    split = {record.name for record in records if not _is_connected(record.cells)}
    assert split == KNOWN_SPLIT.get(key, set())
    forms = {record.name: _turned_forms(record.cells) for record in records}
    repeats = {
        (first, second)
        for first, second in itertools.combinations(forms, 2)
        if forms[first] == forms[second]
    }
    assert repeats == KNOWN_REPEATS.get(key, set())


def test_piece_colours_are_unique_within_the_candidate_sets():
    for key in ("pieces_4d_balanced", "pieces_4d_five_cell"):
        colours = [record.color_id for record in piece_sets()[key]]
        assert len(set(colours)) == len(colours), key


def _broken_piece_sets():
    base = _load("piece_sets.json")
    cases = {}
    cases["version"] = {**copy.deepcopy(base), "version": 2}
    cases["unknown key"] = {**copy.deepcopy(base), "pieces_5d": []}
    broken = copy.deepcopy(base)
    broken["pieces_3d"][1]["name"] = broken["pieces_3d"][0]["name"]
    cases["repeated name"] = broken
    broken = copy.deepcopy(base)
    broken["pieces_4d_5"][0]["blocks"][0] = [0, 0, 0]
    cases["wrong dimension"] = broken
    broken = copy.deepcopy(base)
    broken["pieces_3d"][0]["blocks"] = []
    cases["no cells"] = broken
    broken = copy.deepcopy(base)
    broken["pieces_3d"][0]["blocks"].append(broken["pieces_3d"][0]["blocks"][0])
    cases["duplicate cell"] = broken
    broken = copy.deepcopy(base)
    broken["pieces_3d"][0]["color_id"] = 0
    cases["colour zero"] = broken
    broken = copy.deepcopy(base)
    broken["pieces_3d"][0]["blocks"][0] = [0.5, 0, 0]
    cases["non-integer cell"] = broken
    return cases


@pytest.mark.parametrize("case", sorted(_broken_piece_sets()))
def test_piece_sets_rejections(case):
    with pytest.raises(PieceConfigError):
        validate_piece_sets(_broken_piece_sets()[case])


def _broken_debug_blocks():
    base = _load("debug_blocks.json")
    cases = {}
    broken = copy.deepcopy(base)
    broken["pieces"][0]["name"] = "not an identifier"
    cases["name"] = broken
    broken = copy.deepcopy(base)
    broken["pieces"][0]["transverse_divisor"] = 0
    cases["zero divisor"] = broken
    broken = copy.deepcopy(base)
    broken["pieces"][0]["height"] = True
    cases["boolean height"] = broken
    broken = copy.deepcopy(base)
    broken["pieces"][1]["name"] = broken["pieces"][0]["name"]
    cases["repeated name"] = broken
    cases["empty"] = {"version": 1, "pieces": []}
    return cases


@pytest.mark.parametrize("case", sorted(_broken_debug_blocks()))
def test_debug_blocks_rejections(case):
    with pytest.raises(PieceConfigError):
        validate_debug_blocks(_broken_debug_blocks()[case])


def _broken_generators():
    base = _load("generators.json")
    cases = {}
    broken = copy.deepcopy(base)
    del broken["random_cells"]["dimensions"]["4"]
    cases["missing dimension"] = broken
    broken = copy.deepcopy(base)
    broken["random_cells"]["dimensions"]["3"]["cell_count"] = 0
    cases["zero cells"] = broken
    broken = copy.deepcopy(base)
    broken["random_cells"]["dimensions"]["2"]["min_cell_attempts"] = -1
    cases["negative attempts"] = broken
    broken = copy.deepcopy(base)
    broken["random_cells"]["color_cycle"] = 0
    cases["colour cycle"] = broken
    return cases


@pytest.mark.parametrize("case", sorted(_broken_generators()))
def test_generators_rejections(case):
    with pytest.raises(PieceConfigError):
        validate_generators(_broken_generators()[case])


def _run_validate_tool(config_dir: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            sys.executable,
            str(MODULE_ROOT / "tools" / "validate.py"),
            "--config-dir",
            str(config_dir),
        ],
        capture_output=True,
        text=True,
        check=False,
    )


def test_validate_tool_exit_codes(tmp_path):
    candidate = tmp_path / "config"
    shutil.copytree(CONFIG, candidate)
    assert _run_validate_tool(candidate).returncode == 0
    payload = json.loads((candidate / "debug_blocks.json").read_text())
    payload["pieces"][0]["height"] = 0
    (candidate / "debug_blocks.json").write_text(json.dumps(payload))
    result = _run_validate_tool(candidate)
    assert result.returncode == 1
    assert "height" in result.stdout
