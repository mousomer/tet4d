"""Let one disposable project copy reach one hosted demonstration backend.

The committed policy lists no host. This writes a bare host name into a copy, so
that build may use https://<host>. The full address, with its secret path prefix,
is given to the running game in TET4D_API_URL and never enters a build.
"""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CANONICAL = ROOT / "godot/Tet4D.Godot"
POLICY = "scripts/history/policy.json"
HOST = re.compile(r"(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}")


def allow_host(project: Path, host: str) -> None:
    if not HOST.fullmatch(host):
        raise ValueError("give a bare lower-case host name, without scheme or path")
    project = project.resolve()
    if project.is_relative_to(CANONICAL.resolve()):
        raise ValueError("the target must be a copy, not the repository's project")
    path = project / POLICY
    policy = json.loads(path.read_text(encoding="utf-8"))
    policy["api"] = {"address": "", "hosts": [host]}
    path.write_text(json.dumps(policy, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--staged-root", type=Path, required=True)
    parser.add_argument("--host", required=True)
    args = parser.parse_args()
    try:
        allow_host(args.staged_root, args.host)
    except (OSError, ValueError) as exc:
        raise SystemExit(f"demonstration host not staged: {exc}") from exc


if __name__ == "__main__":
    main()
