"""Real ref updates must certify outgoing content, never an unrelated checkout."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

pytestmark = pytest.mark.canonical_gate_environment
ROOT = Path(__file__).resolve().parents[3]
ZERO = "0" * 40


def command(root: Path, env: dict, *args: str, input: str | None = None):
    return subprocess.run(
        args,
        cwd=root,
        env=env,
        input=input,
        text=True,
        capture_output=True,
        check=False,
    )


@pytest.fixture
def checkout(tmp_path: Path):
    root = tmp_path / "checkout with spaces"
    root.mkdir()
    env = {"PATH": os.environ["PATH"]}
    env.update(
        GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull, CODEX_MODE="1"
    )
    # Keep external dependency enumeration hermetic; mutation coverage below
    # exercises the real fingerprint with a controlled distribution.
    support = root / "test-support"
    support.mkdir()
    (support / "sitecustomize.py").write_text(
        "import importlib.metadata\nimportlib.metadata.distributions = lambda: []\n"
    )
    env["PYTHONPATH"] = str(support)
    for args in [
        ("init", "-qb", "work"),
        ("config", "user.name", "Test"),
        ("config", "user.email", "test@example.invalid"),
    ]:
        assert command(root, env, "git", *args).returncode == 0
    for name in [
        ".githooks/pre-push",
        "tools/governance/verify_outgoing.py",
        "tools/governance/validate_handoff_lifecycle.py",
    ]:
        target = root / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / name, target)
    (root / "scripts").mkdir()
    (root / "config/project").mkdir(parents=True)
    (root / "config/project/policy_pack.json").write_text(
        json.dumps({"authority_model": {"handoff_doc": "CURRENT_STATE.md"}})
    )
    (root / "CURRENT_STATE.md").write_text("""<!-- BEGIN HANDOFF:state -->
```json
{"schema_version":1,"status":"none","branch":null,"pull_request":null}
```
<!-- END HANDOFF:state -->
<!-- BEGIN HANDOFF:notes -->
No active handoff.
<!-- END HANDOFF:notes -->
""")
    (root / "gov").write_text(
        f"#!/usr/bin/env bash\nprintf 'export PYTHON_BIN=%q\\n' '{sys.executable}'\n"
    )
    (root / "gov").chmod(0o755)
    (root / "scripts/verify.sh").write_text("""#!/usr/bin/env bash
set -euo pipefail
# outgoing-verification: publication-v1
mkdir -p state
if [[ "${1:-}" == "--publication" ]]; then
  echo publication >> state/calls
  [[ "${FAIL_PUBLICATION:-0}" == "0" ]]
  exit $?
fi
if [[ -n "${TET4D_STATE_ROOT:-}" ]]; then
  "$PYTHON_BIN" tools/governance/verify_outgoing.py fail
else
  "$PYTHON_BIN" tools/governance/verify_outgoing.py start
fi
echo full >> state/calls
if grep -q BAD payload.txt; then
  "$PYTHON_BIN" tools/governance/verify_outgoing.py fail
  exit 23
fi
"$PYTHON_BIN" tools/governance/verify_outgoing.py finish
""")
    (root / "scripts/ci_check.sh").write_text(
        "#!/usr/bin/env bash\nexec bash scripts/verify.sh\n"
    )
    (root / "payload.txt").write_text("GOOD\n")
    (root / ".gitignore").write_text(
        "state/\n__pycache__/\n.governance/workspace.local.json\n"
    )
    assert command(root, env, "git", "add", ".").returncode == 0
    assert command(root, env, "git", "commit", "-qm", "seed").returncode == 0
    return root, env


def head(root: Path, env: dict) -> str:
    return command(root, env, "git", "rev-parse", "HEAD").stdout.strip()


def push(root: Path, env: dict, sha: str | None = None, destination: str = "work"):
    record = (
        f"refs/heads/work {sha or head(root, env)} refs/heads/{destination} {ZERO}\n"
    )
    return command(root, env, "bash", ".githooks/pre-push", input=record)


def calls(root: Path) -> list[str]:
    path = root / "state/calls"
    return path.read_text().splitlines() if path.exists() else []


def test_full_success_is_reused_and_metadata_is_refreshed(checkout):
    root, env = checkout
    first = push(root, env)
    assert first.returncode == 0, first.stderr
    assert calls(root) == ["full"]
    # A history-only commit must not rerun product tests.
    assert (
        command(
            root, env, "git", "commit", "--allow-empty", "-qm", "history"
        ).returncode
        == 0
    )
    again = push(root, env)
    assert again.returncode == 0, again.stderr
    assert "Reusing" in again.stdout
    assert calls(root) == ["full", "publication"]
    rejected = push(root, env | {"FAIL_PUBLICATION": "1"})
    # A changed env forces a full check; then a failing publication is separately covered below.
    assert rejected.returncode == 0
    assert calls(root)[-1] == "full"
    failed_publication = push(root, env | {"FAIL_PUBLICATION": "1"})
    assert failed_publication.returncode != 0
    assert calls(root)[-1] == "publication"


def test_wrong_outgoing_revision_rejected_before_gate_without_changing_checkout(
    checkout,
):
    root, env = checkout
    old = head(root, env)
    (root / "payload.txt").write_text("GOOD other revision\n")
    command(root, env, "git", "add", "payload.txt")
    command(root, env, "git", "commit", "-qm", "different tree")
    before = head(root, env)
    result = push(root, env, old)
    assert result.returncode != 0 and "differs from this checkout" in result.stderr
    assert calls(root) == []
    assert head(root, env) == before
    assert (root / "payload.txt").read_text() == "GOOD other revision\n"


@pytest.mark.parametrize("kind", ["unstaged", "untracked"])
def test_dirty_inputs_cannot_certify_push(checkout, kind):
    root, env = checkout
    path = root / ("payload.txt" if kind == "unstaged" else "unknown.py")
    path.write_text("unverified")
    assert push(root, env).returncode != 0
    assert not calls(root)


def test_content_environment_overlay_and_expiry_invalidate_success(checkout):
    root, env = checkout
    assert push(root, env).returncode == 0
    (root / "payload.txt").write_text("GOOD updated\n")
    command(root, env, "git", "add", "payload.txt")
    command(root, env, "git", "commit", "-qm", "content")
    assert push(root, env).returncode == 0
    changed = env | {"TET4D_TEST_INPUT": "changed"}
    assert push(root, changed).returncode == 0
    overlay = root / ".governance/workspace.local.json"
    overlay.parent.mkdir()
    overlay.write_text('{"input":"changed"}')
    assert push(root, changed).returncode == 0
    receipt = root / "state/verification-success.json"
    data = json.loads(receipt.read_text())
    data["at"] = 0
    receipt.write_text(json.dumps(data))
    assert push(root, changed).returncode == 0
    assert calls(root) == ["full"] * 5


@pytest.mark.parametrize("status", ["failed", "running", "not-reusable", "corrupt"])
def test_failure_interruption_and_corrupt_receipts_are_not_reused(checkout, status):
    root, env = checkout
    assert push(root, env).returncode == 0
    receipt = root / "state/verification-success.json"
    data = json.loads(receipt.read_text())
    data["status"] = status
    receipt.write_text("broken" if status == "corrupt" else json.dumps(data))
    assert push(root, env).returncode == 0
    assert calls(root) == ["full", "full"]


def test_failed_full_gate_remains_failure_and_does_not_certify(checkout):
    root, env = checkout
    (root / "payload.txt").write_text("BAD\n")
    command(root, env, "git", "add", "payload.txt")
    command(root, env, "git", "commit", "-qm", "failing content")
    assert push(root, env).returncode != 0
    assert (
        json.loads((root / "state/verification-success.json").read_text())["status"]
        == "failed"
    )
    assert push(root, env).returncode != 0
    assert calls(root) == ["full", "full"]


def test_destination_handoff_cannot_be_bypassed_by_receipt(checkout):
    root, env = checkout
    path = root / "CURRENT_STATE.md"
    text = path.read_text().replace(
        '"status":"none","branch":null', '"status":"active","branch":"work"'
    )
    path.write_text(text.replace("No active handoff.", "Active work."))
    command(root, env, "git", "add", "CURRENT_STATE.md")
    command(root, env, "git", "commit", "-qm", "active work")
    assert push(root, env).returncode == 0
    rejected = push(root, env, destination="master")
    assert rejected.returncode != 0
    assert calls(root) == ["full"]


@pytest.mark.parametrize(
    "records,success",
    [
        (f"(delete) {ZERO} refs/heads/old {'a' * 40}\n", True),
        ("", True),
        ("malformed", False),
        (f"(delete) {ZERO} refs/tags/old {'a' * 40}\n", False),
    ],
)
def test_cleanup_and_malformed_boundaries(checkout, records, success):
    root, env = checkout
    result = command(root, env, "bash", ".githooks/pre-push", input=records)
    assert (result.returncode == 0) is success
    assert not calls(root)


def test_dependency_file_change_invalidates_fingerprint(checkout, monkeypatch):
    from tools.governance import verify_outgoing

    root, _env = checkout
    package = root / "state/dependency.py"
    package.parent.mkdir()
    package.write_text("version = 1\n")

    class Distribution:
        def __init__(self):
            self.metadata = {"Name": "controlled-test-dependency"}
            self.version = "1"
            self.files = [Path("dependency.py")]

        def locate_file(self, file):
            return package.parent / file

    monkeypatch.chdir(root)
    monkeypatch.setattr(
        verify_outgoing.importlib.metadata, "distributions", lambda: [Distribution()]
    )
    before = verify_outgoing.inputs()
    package.write_text("version = 2\n")
    after = verify_outgoing.inputs()
    assert before["tree"] == after["tree"]
    assert before["packages"] != after["packages"]


def test_busy_verifier_does_not_remove_another_runs_lock(checkout):
    root, env = checkout
    shutil.copy2(ROOT / "scripts/verify.sh", root / "scripts/verify.sh")
    lock = root / "state/.verify.lock"
    lock.mkdir(parents=True)
    (lock / "pid").write_text("another run")
    result = command(root, env, "bash", "scripts/verify.sh")
    assert result.returncode != 0
    assert (lock / "pid").read_text() == "another run"


@pytest.mark.parametrize("flag", ["--assume-unchanged", "--skip-worktree"])
def test_hidden_index_changes_cannot_certify_push(checkout, flag):
    root, env = checkout
    assert (
        command(root, env, "git", "update-index", flag, "payload.txt").returncode == 0
    )
    (root / "payload.txt").write_text("BAD hidden change\n")
    result = push(root, env)
    assert result.returncode != 0 and "hidden index inputs" in result.stderr
    assert not calls(root)


def test_up_to_date_real_push_does_not_run_verification(checkout):
    root, env = checkout
    remote = root.parent / "remote.git"
    assert (
        command(root, env, "git", "init", "--bare", "-q", str(remote)).returncode == 0
    )
    assert (
        command(root, env, "git", "config", "core.hooksPath", ".githooks").returncode
        == 0
    )
    # Apple Git may add SDK paths to hook subprocesses. Seed the manual
    # run with those same inputs so this case tests receipt reuse.
    probe = command(root, env, "git", "-c", "alias.fixture-env=!env", "fixture-env")
    assert probe.returncode == 0, probe.stderr
    manual_env = env.copy()
    for line in probe.stdout.splitlines():
        key, _, value = line.partition("=")
        if key in {"CPATH", "SDKROOT", "LIBRARY_PATH", "MANPATH"}:
            manual_env[key] = value
    manual = command(
        root, manual_env | {"PYTHON_BIN": sys.executable}, "bash", "scripts/verify.sh"
    )
    assert manual.returncode == 0, manual.stderr
    first = command(root, env, "git", "push", str(remote), "work")
    assert first.returncode == 0, first.stderr
    assert calls(root) == ["full", "publication"]
    assert (
        command(
            root, env, "git", "commit", "--allow-empty", "-qm", "history"
        ).returncode
        == 0
    )
    history = command(root, env, "git", "push", str(remote), "work")
    assert history.returncode == 0, history.stderr
    again = command(root, env, "git", "push", str(remote), "work")
    assert again.returncode == 0, again.stderr
    assert calls(root) == ["full", "publication", "publication"]


def test_custom_state_cannot_reuse_or_issue_success(checkout):
    root, env = checkout
    assert push(root, env).returncode == 0
    custom = env | {"TET4D_STATE_ROOT": str(root.parent / "mutable-state")}
    assert push(root, custom).returncode == 0
    assert push(root, custom).returncode == 0
    receipt = json.loads((root / "state/verification-success.json").read_text())
    assert receipt["status"] == "not-reusable"
    assert push(root, env).returncode == 0
    assert calls(root) == ["full"] * 4


def test_transport_ids_do_not_invalidate_but_execution_mode_does(checkout):
    root, env = checkout
    assert push(root, env).returncode == 0
    transport = env | {
        "CODEX_TOOL_CALL_ID": "another-call",
        "BROWSER_USE_ACCESS_EXECUTOR_ID": "another-executor",
    }
    reused = push(root, transport)
    assert reused.returncode == 0 and "Reusing" in reused.stdout
    assert push(root, transport | {"CODEX_MODE": "0"}).returncode == 0
    assert calls(root) == ["full", "publication", "full"]
