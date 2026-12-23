"""Validate every configuration file in ``pieces/config``.

Uses the same validator as both runtimes' loaders. Exits 0 when all files are
valid, 1 with the first problem otherwise. ``--config-dir`` checks another copy
of the folder, for example a candidate edit.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

MODULE_ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(MODULE_ROOT / "python"))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config-dir", type=Path, default=MODULE_ROOT / "config")
    args = parser.parse_args(argv)
    try:
        # The package reads its own config on import, so import inside the guard.
        from tet4d_pieces._config import validate_config_dir

        validate_config_dir(args.config_dir)
    except ValueError as exc:
        print(f"pieces config invalid: {exc}")
        return 1
    print(f"pieces config valid: {args.config_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
