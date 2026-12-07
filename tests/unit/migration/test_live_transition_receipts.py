"""Native capture conformance to the reviewed AV0 Python clear oracle corpus."""

import json
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
BINARY = ROOT / "native/tet4d_core/build/tests/plain_nd_core_tests"
CORPUS = ROOT / "godot/Tet4D.Godot/tests/fixtures/av0/clear_receipts.json"


def test_native_capture_matches_reviewed_clear_corpus():
    if not BINARY.exists():
        pytest.skip("native test binary is not built")
    for case in json.loads(CORPUS.read_text())["cases"]:
        cells = case["pre_lock_cells"] + case["just_locked_cells"]
        values = [case["dimension"], case["gravity_axis"], *case["shape"], len(cells)]
        for cell in cells:
            values.extend([*cell["position"], cell["color_id"]])
        result = subprocess.run(
            [str(BINARY), "--av1-clear"],
            input=" ".join(map(str, values)),
            capture_output=True,
            text=True,
            check=True,
        )
        assert json.loads(result.stdout) == case["expected"], case["id"]
