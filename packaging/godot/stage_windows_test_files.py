"""Add the test notes and logging launcher to a Windows game folder."""

from __future__ import annotations

import argparse
import subprocess
from pathlib import Path

SOURCE = Path(__file__).resolve().parent / "windows_test"
# The name each file has in the test folder, and its source here.
TEST_FILES = {
    "READ ME FIRST.txt": "read_me_first.txt",
    "Start with log.bat": "start_with_log.bat",
}
BUILD_TOKEN = "@BUILD@"


def source_revision(repository_root: Path) -> str:
    def git(*arguments: str) -> str:
        return subprocess.run(
            ["git", "-C", str(repository_root), *arguments],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()

    changed = git("status", "--porcelain", "--", "godot", "native", "pieces")
    return git("rev-parse", "--short=8", "HEAD") + (
        " with uncommitted changes" if changed else ""
    )


def stage(folder: Path, build: str) -> None:
    for name, source in TEST_FILES.items():
        text = (SOURCE / source).read_text(encoding="ascii").replace(BUILD_TOKEN, build)
        # Windows cmd and older Notepad versions need CRLF line endings.
        (folder / name).write_text(text, encoding="ascii", newline="\r\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repository-root", type=Path, required=True)
    parser.add_argument("--folder", type=Path, required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--engine", required=True)
    args = parser.parse_args()
    revision = source_revision(args.repository_root)
    stage(args.folder, f"Tet4D {args.version}, {revision}, Godot {args.engine}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
