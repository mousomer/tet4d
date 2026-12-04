"""Exercise installed Git hooks against real isolated refs and pushes."""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

from tools.governance.check_branch_reasons import NoteError, parse_note

pytestmark = pytest.mark.canonical_gate_environment
ROOT = Path(__file__).resolve().parents[3]


def note(
    branch: str, scope: str = "new enforcement", why: str = "isolate this guard"
) -> str:
    return (
        f"Branch: {branch}\nBase/target: master\nScope: {scope}\n"
        f"Why separate: {why}\nCompletion/removal: remove after delivery"
    )


@pytest.fixture
def env() -> dict[str, str]:
    return {
        "PATH": os.environ["PATH"],
        "GIT_CONFIG_GLOBAL": os.devnull,
        "GIT_CONFIG_SYSTEM": os.devnull,
        "GOVERNANCE_PYTHON": sys.executable,
    }


def git(root: Path, env: dict[str, str], *args: str, input: str | None = None):
    return subprocess.run(
        ["git", *args],
        cwd=root,
        env=env,
        input=input,
        capture_output=True,
        text=True,
        check=False,
    )


def describe(root: Path, env: dict[str, str], branch: str, value: str | None = None):
    result = git(
        root, env, "config", f"branch.{branch}.description", value or note(branch)
    )
    assert result.returncode == 0, result.stderr


@pytest.fixture
def repo(tmp_path: Path, env: dict[str, str]) -> Path:
    root = tmp_path / "checkout with spaces"
    root.mkdir()
    assert git(root, env, "init", "-q", "-b", "master").returncode == 0
    git(root, env, "config", "user.name", "Hook Test")
    git(root, env, "config", "user.email", "hooks@example.invalid")
    assert git(root, env, "commit", "--allow-empty", "-qm", "seed").returncode == 0
    describe(
        root,
        env,
        "master",
        note("master", "accepted product", "maintain product baseline"),
    )
    for relative in [
        ".githooks/pre-push",
        ".githooks/reference-transaction",
        ".githooks/branch-reason-pre-push",
        "scripts/install_git_hooks.sh",
        "scripts/resolve_bootstrap_python.sh",
        "tools/governance/check_branch_reasons.py",
        "tools/governance/verify_outgoing.py",
    ]:
        target = root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / relative, target)
    # Keep content-gate execution observable without running the repository suite.
    (root / ".githooks/pre-push").write_text(
        '#!/usr/bin/env bash\ncat > push-records\necho called > gate-called\nexit "${CONTENT_GATE_STATUS:-0}"\n'
    )
    install = subprocess.run(
        ["bash", "scripts/install_git_hooks.sh"],
        cwd=root,
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )
    assert install.returncode == 0, install.stderr
    return root


@pytest.mark.parametrize(
    "command",
    ["branch", "switch", "checkout", "update-ref", "worktree"],
)
def test_missing_note_rejected_before_creation(repo: Path, env, command: str) -> None:
    args = {
        "branch": ["branch", "missing"],
        "switch": ["switch", "-c", "missing"],
        "checkout": ["checkout", "-b", "missing"],
        "update-ref": ["update-ref", "refs/heads/missing", "HEAD"],
        "worktree": ["worktree", "add", "-b", "missing", str(repo.parent / "linked")],
    }[command]
    result = git(repo, env, *args)
    assert result.returncode != 0
    assert "branch-reasons:" in result.stderr
    assert git(repo, env, "show-ref", "--verify", "refs/heads/missing").returncode != 0


def test_valid_creation_and_normal_commits(repo: Path, env) -> None:
    describe(repo, env, "work")
    assert git(repo, env, "switch", "-c", "work").returncode == 0
    assert git(repo, env, "commit", "--allow-empty", "-qm", "work").returncode == 0


@pytest.mark.parametrize(
    "value", [note("wrong"), note("work").replace("Scope: new enforcement", "Scope:")]
)
def test_incomplete_or_stale_note_rejected(repo: Path, env, value: str) -> None:
    describe(repo, env, "work", value)
    assert git(repo, env, "branch", "work").returncode != 0


def test_normalized_duplicate_rejected(repo: Path, env) -> None:
    describe(
        repo,
        env,
        "copy",
        note("copy", "ＡＣＣＥＰＴＥＤ,  PRODUCT!", "Maintain—product BASELINE."),
    )
    result = git(repo, env, "branch", "copy")
    assert result.returncode != 0
    assert "duplicate purpose with master" in result.stderr


def test_duplicate_batch_is_atomic(repo: Path, env) -> None:
    describe(repo, env, "one")
    describe(repo, env, "two")
    head = git(repo, env, "rev-parse", "HEAD").stdout.strip()
    result = git(
        repo,
        env,
        "update-ref",
        "--stdin",
        input=f"create refs/heads/one {head}\ncreate refs/heads/two {head}\n",
    )
    assert result.returncode != 0
    assert "duplicate purpose" in result.stderr
    for branch in ["one", "two"]:
        assert (
            git(repo, env, "show-ref", "--verify", f"refs/heads/{branch}").returncode
            != 0
        )


def test_guard_survives_old_checkout_and_linked_worktree(repo: Path, env) -> None:
    # Installed enforcement cannot disappear when a checkout lacks the new files.
    (repo / ".githooks/reference-transaction").unlink()
    (repo / "tools/governance/check_branch_reasons.py").unlink()
    linked = repo.parent / "older linked checkout"
    assert git(repo, env, "worktree", "add", "--detach", str(linked)).returncode == 0
    result = git(linked, env, "branch", "missing")
    assert result.returncode != 0
    assert "missing branch reason note" in result.stderr
    describe(linked, env, "work")
    assert git(linked, env, "branch", "work").returncode == 0


@pytest.fixture
def remote(repo: Path, env) -> Path:
    target = repo.parent / "remote.git"
    assert git(repo, env, "init", "--bare", "-q", str(target)).returncode == 0
    assert git(repo, env, "remote", "add", "origin", str(target)).returncode == 0
    return target


def test_push_missing_note_stops_before_gate_and_transport(
    repo: Path, remote: Path, env
) -> None:
    describe(repo, env, "work")
    assert git(repo, env, "branch", "work").returncode == 0
    git(repo, env, "config", "--unset", "branch.work.description")
    result = git(repo, env, "push", "origin", "work")
    assert result.returncode != 0
    assert "missing branch reason note" in result.stderr
    assert not (repo / "gate-called").exists()
    assert git(remote, env, "show-ref", "--verify", "refs/heads/work").returncode != 0


def test_push_rechecks_edited_note_for_duplicates(
    repo: Path, remote: Path, env
) -> None:
    describe(repo, env, "work")
    assert git(repo, env, "branch", "work").returncode == 0
    describe(
        repo, env, "work", note("work", "accepted product", "maintain product baseline")
    )
    result = git(repo, env, "push", "origin", "work")
    assert result.returncode != 0
    assert "duplicate purpose" in result.stderr
    assert not (repo / "gate-called").exists()


def test_destination_note_and_content_gate_preserved(
    repo: Path, remote: Path, env
) -> None:
    describe(repo, env, "work")
    assert git(repo, env, "branch", "work").returncode == 0
    missing = git(repo, env, "push", "origin", "work:destination")
    assert missing.returncode != 0 and "destination: missing" in missing.stderr
    describe(
        repo,
        env,
        "destination",
        note("destination", "downstream delivery", "isolate downstream review"),
    )
    failed = git(
        repo, env | {"CONTENT_GATE_STATUS": "23"}, "push", "origin", "work:destination"
    )
    assert failed.returncode != 0
    assert (repo / "gate-called").exists()
    assert (
        git(remote, env, "show-ref", "--verify", "refs/heads/destination").returncode
        != 0
    )
    assert git(repo, env, "push", "origin", "work:destination").returncode == 0
    assert (
        git(remote, env, "show-ref", "--verify", "refs/heads/destination").returncode
        == 0
    )
    assert "refs/heads/destination" in (repo / "push-records").read_text()


def test_cleanup_needs_no_note_or_python(repo: Path, remote: Path, env) -> None:
    describe(repo, env, "work")
    assert git(repo, env, "branch", "work").returncode == 0
    assert git(repo, env, "push", "origin", "work").returncode == 0
    (repo / "gate-called").unlink()
    git(repo, env, "config", "--unset", "branch.work.description")
    runtime = repo / ".git/tet4d-hooks/runtime.sh"
    runtime.write_text("BRANCH_REASON_PYTHON=/does-not-exist\n")
    assert git(repo, env, "push", "origin", "--delete", "work").returncode == 0
    assert git(repo, env, "branch", "-D", "work").returncode == 0
    assert not (repo / "gate-called").exists()


def test_installation_is_idempotent_and_preserves_unknown_hooks(
    repo: Path, env
) -> None:
    installed = repo / ".git/tet4d-hooks/pre-push"
    before = installed.read_bytes()
    assert (
        subprocess.run(
            ["bash", "scripts/install_git_hooks.sh"],
            cwd=repo,
            env=env,
            capture_output=True,
            check=False,
        ).returncode
        == 0
    )
    assert installed.read_bytes() == before
    git(repo, env, "config", "core.hooksPath", "custom-hooks")
    rejected = subprocess.run(
        ["bash", "scripts/install_git_hooks.sh"],
        cwd=repo,
        env=env,
        capture_output=True,
        check=False,
    )
    assert rejected.returncode != 0
    assert git(repo, env, "config", "core.hooksPath").stdout.strip() == "custom-hooks"


def test_parser_never_uses_name_as_reason() -> None:
    with pytest.raises(NoteError, match="missing note fields"):
        parse_note("named-like-a-purpose", "Branch: named-like-a-purpose")


def test_punctuation_is_not_a_purpose() -> None:
    with pytest.raises(NoteError, match="need words"):
        parse_note("work", note("work", "...", "---"))


def test_retiring_ref_does_not_create_false_duplicate(repo: Path, env) -> None:
    describe(repo, env, "old")
    assert git(repo, env, "branch", "old").returncode == 0
    describe(repo, env, "renamed")
    head = git(repo, env, "rev-parse", "HEAD").stdout.strip()
    result = git(
        repo,
        env,
        "update-ref",
        "--stdin",
        input=f"delete refs/heads/old {head}\ncreate refs/heads/renamed {head}\n",
    )
    assert result.returncode == 0, result.stderr
    assert git(repo, env, "show-ref", "--verify", "refs/heads/old").returncode != 0
    assert git(repo, env, "show-ref", "--verify", "refs/heads/renamed").returncode == 0


def test_existing_ref_update_is_not_creation(repo: Path, env) -> None:
    git(repo, env, "config", "--unset", "branch.master.description")
    assert git(repo, env, "update-ref", "refs/heads/master", "HEAD").returncode == 0


def test_mixed_push_is_not_cleanup(repo: Path, remote: Path, env) -> None:
    assert git(repo, env, "push", "origin", "master").returncode == 0
    (repo / "gate-called").unlink()
    describe(repo, env, "work")
    assert git(repo, env, "branch", "work").returncode == 0
    git(repo, env, "config", "--unset", "branch.work.description")
    result = git(repo, env, "push", "origin", ":master", "work")
    assert result.returncode != 0
    assert "missing branch reason" in result.stderr
    assert not (repo / "gate-called").exists()
    assert git(remote, env, "show-ref", "--verify", "refs/heads/master").returncode == 0


def test_detached_push_checks_destination(repo: Path, remote: Path, env) -> None:
    assert git(repo, env, "switch", "--detach").returncode == 0
    result = git(repo, env, "push", "origin", "HEAD:refs/heads/destination")
    assert result.returncode != 0
    assert "destination: missing" in result.stderr
    describe(repo, env, "destination")
    assert (
        git(repo, env, "push", "origin", "HEAD:refs/heads/destination").returncode == 0
    )


def test_tag_push_keeps_content_gate_without_branch_note(
    repo: Path, remote: Path, env
) -> None:
    assert git(repo, env, "tag", "v-test").returncode == 0
    result = git(repo, env | {"CONTENT_GATE_STATUS": "23"}, "push", "origin", "v-test")
    assert result.returncode != 0
    assert (repo / "gate-called").exists()


@pytest.mark.parametrize("operation", ["copy", "rename"])
def test_guarded_copy_rename_checks_before_creating(
    repo: Path, env, operation: str
) -> None:
    describe(repo, env, "old")
    assert git(repo, env, "branch", "old").returncode == 0
    checker = repo / ".git/tet4d-hooks/check_branch_reasons.py"
    command = [sys.executable, str(checker), "--" + operation, "old", "destination"]
    missing = subprocess.run(
        command, cwd=repo, env=env, capture_output=True, check=False
    )
    assert missing.returncode != 0
    assert (
        git(repo, env, "show-ref", "--verify", "refs/heads/destination").returncode != 0
    )
    describe(
        repo,
        env,
        "destination",
        note("destination", "downstream delivery", "isolate downstream review"),
    )
    accepted = subprocess.run(
        command, cwd=repo, env=env, capture_output=True, check=False
    )
    assert accepted.returncode == 0, accepted.stderr
    assert (
        git(repo, env, "show-ref", "--verify", "refs/heads/destination").returncode == 0
    )
    result = subprocess.run(
        [sys.executable, str(checker), "--branch", "destination"],
        cwd=repo,
        env=env,
        capture_output=True,
        check=False,
    )
    assert result.returncode == 0, result.stderr


def test_raw_git_copy_cannot_publish_stale_note(repo: Path, remote: Path, env) -> None:
    describe(repo, env, "old")
    assert git(repo, env, "branch", "old").returncode == 0
    assert git(repo, env, "branch", "-c", "old", "copied").returncode == 0
    rejected = git(repo, env, "push", "origin", "copied")
    assert rejected.returncode != 0
    assert "Branch field does not match" in rejected.stderr
