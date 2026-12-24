"""Verify the piece module on its own, with the interpreter that runs this file.

Validates the config, checks the generated headers, then runs the module's tests:
both runtimes, their parity, and the independence checks. The repository gate
calls it as ``"$PYTHON_BIN" pieces/tools/verify.py``; ``pieces/verify.sh`` is the
standalone wrapper that picks the governed interpreter first.
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

MODULE_ROOT = Path(__file__).resolve().parents[1]


def _steps() -> list[list[str]]:
    pytest_args = [
        "-m",
        "pytest",
        "-q",
        "-p",
        "no:cacheprovider",
        "-c",
        str(MODULE_ROOT / "pytest.ini"),
    ]
    state_root = os.environ.get("TET4D_STATE_ROOT")
    if state_root:
        pytest_args.append(f"--basetemp={Path(state_root) / 'pieces_pytest_basetemp'}")
    return [
        [str(MODULE_ROOT / "tools" / "validate.py")],
        [str(MODULE_ROOT / "tools" / "generate.py"), "--check"],
        [*pytest_args, str(MODULE_ROOT / "tests")],
    ]


def main() -> int:
    for step in _steps():
        status = subprocess.run([sys.executable, *step], check=False).returncode
        if status != 0:
            return status
    print("pieces: OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
