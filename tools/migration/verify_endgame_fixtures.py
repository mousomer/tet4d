"""Check explicit AV6 boundary fixtures against the freshly built native test CLI."""

from __future__ import annotations

import json
import math
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> int:
    binary = Path(sys.argv[1])
    corpus = json.loads((ROOT / "tests/fixtures/av6/boundary_cases.json").read_text())
    for case in corpus["cases"]:
        result = subprocess.run(
            [str(binary), "--sweep"],
            input=f"{case['position']} {case['velocity']} {case['extent']} {case['seconds']} 0.5 1 64\n",
            text=True,
            capture_output=True,
            check=True,
        )
        position, velocity = map(float, result.stdout.split())
        if not math.isclose(
            position, case["expected_position"], abs_tol=1e-12
        ) or not math.isclose(velocity, case["expected_velocity"], abs_tol=1e-12):
            raise AssertionError(f"Native boundary fixture failed: {case['name']}")
    print(f"AV6 native boundary fixtures passed: {len(corpus['cases'])} cases")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
