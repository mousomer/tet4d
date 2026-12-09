"""Explicit reviewed AV6 swept-boundary cases; no Python physics mirror."""

import json
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
BINARY = ROOT / "native/tet4d_core/build/tests/endgame_field_tests"
CASES = json.loads((ROOT / "tests/fixtures/av6/boundary_cases.json").read_text())[
    "cases"
]


@pytest.mark.parametrize("case", CASES, ids=[case["name"] for case in CASES])
def test_native_boundary_fixture(case):
    if not BINARY.exists():
        pytest.skip("native test binary is not built")
    result = subprocess.run(
        [str(BINARY), "--sweep"],
        input=f"{case['position']} {case['velocity']} {case['extent']} {case['seconds']} 0.5 1 64\n",
        capture_output=True,
        text=True,
        check=True,
    )
    position, velocity = map(float, result.stdout.split())
    assert position == pytest.approx(case["expected_position"])
    assert velocity == pytest.approx(case["expected_velocity"])
