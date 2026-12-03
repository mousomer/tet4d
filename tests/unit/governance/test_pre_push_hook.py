"""Branch cleanup skips content checks; every content push keeps its gate."""

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

import pytest

pytestmark = pytest.mark.canonical_gate_environment
HOOK = Path(__file__).resolve().parents[3] / ".githooks" / "pre-push"
SHA = "a" * 40
ZERO = "0" * 40
DELETE = f"(delete) {ZERO} refs/heads/old {SHA}\n"
UPDATE = f"refs/heads/work {SHA} refs/heads/work {SHA}\n"


@pytest.mark.parametrize(
    ("updates", "runs_gate"),
    [
        (DELETE, False),
        (DELETE + DELETE.replace("heads/old", "heads/other"), False),
        (UPDATE, True),
        (DELETE + UPDATE, True),
        (UPDATE + DELETE, True),
        (DELETE.replace("heads/old", "tags/old"), True),
        (f"refs/heads/work {SHA} refs/heads/work {ZERO}\n", True),
        ("(delete) 0 refs/heads/old\n", True),
        (DELETE.rstrip() + " extra\n", True),
        ("", True),
    ],
    ids=[
        "branch-delete",
        "multiple-branch-deletes",
        "update",
        "delete-then-update",
        "update-then-delete",
        "tag-delete",
        "branch-create",
        "malformed",
        "extra-field",
        "no-updates",
    ],
)
def test_cleanup_boundary(tmp_path: Path, updates: str, runs_gate: bool) -> None:
    env = {
        key: value for key, value in os.environ.items() if not key.startswith("GIT_")
    }
    subprocess.run(["git", "init", "-q", str(tmp_path)], env=env, check=True)
    hook = tmp_path / "pre-push"
    shutil.copy2(HOOK, hook)
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    # A failing sentinel proves normal and mixed pushes preserve gate failures.
    (scripts / "ci_check.sh").write_text(
        "#!/usr/bin/env bash\nprintf '%s' \"$CODEX_MODE\" > gate-called\nexit 23\n",
        encoding="utf-8",
    )
    (scripts / "ci_check.sh").chmod(0o755)
    result = subprocess.run(
        ["bash", str(hook)],
        cwd=tmp_path,
        env=env | {"CODEX_MODE": "1"},
        input=updates,
        text=True,
        capture_output=True,
        check=False,
    )
    assert result.returncode == (23 if runs_gate else 0), result.stderr
    assert (tmp_path / "gate-called").exists() is runs_gate
    if runs_gate:
        assert (tmp_path / "gate-called").read_text(encoding="utf-8") == "1"
