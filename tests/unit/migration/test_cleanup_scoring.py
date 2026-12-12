"""Cleanup-bonus conformance to the inherited Python scoring owner."""

import json
import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

import pytest

from tet4d.engine.gameplay.scoring_bonus import score_with_clear_bonuses

ROOT = Path(__file__).resolve().parents[3]
BINARY = ROOT / "native/tet4d_core/build/tests/plain_nd_core_tests"


@pytest.mark.parametrize("dimension", [2, 3, 4])
@pytest.mark.parametrize("bonus", [0, 1500, 2500])
@pytest.mark.parametrize("survivor,clear", [(0, 1), (1, 1), (0, 0), (1, 0)])
def test_cleanup_reward_matches_existing_reference(dimension, bonus, survivor, clear):
    if not BINARY.exists():
        pytest.skip("native test binary is not built")

    def native(value):
        result = subprocess.run(
            [str(BINARY), "--cleanup-reward"],
            input=f"{dimension} {value} {survivor} {clear}",
            capture_output=True,
            text=True,
            check=True,
        )
        return json.loads(result.stdout)

    actual = native(bonus)
    ordinary = native(0)
    with patch(
        "tet4d.engine.gameplay.scoring_bonus.clear_scoring_board_clear_bonus",
        return_value=bonus,
    ):
        _, expected_bonus = score_with_clear_bonuses(
            raw_base_points=0,
            cleared_count=actual["cleared"],
            plane_cell_count=2,
            board_cell_count_after_clear=actual["remaining"],
            score_multiplier=1.0,
        )
    assert actual["score"] - ordinary["score"] == expected_bonus
    assert actual["cleanup_bonus"] == expected_bonus
    assert actual["board_cleared"] == bool(clear and not survivor)


def test_native_cleanup_defaults_match_canonical_tuning():
    subprocess.run(
        [
            sys.executable,
            "tools/codegen/generate_cleanup_scoring_defaults.py",
            "--check",
        ],
        cwd=ROOT,
        check=True,
    )
