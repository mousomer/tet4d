"""Verify pushed content in a matching checkout and reuse bounded local success."""

from __future__ import annotations

import argparse
import hashlib
import importlib.metadata
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

RECEIPT = Path("state/verification-success.json")
SUPPORT = "# outgoing-verification: publication-v1"
TTL = 24 * 60 * 60
OID = re.compile(r"(?:[0-9a-f]{40}|[0-9a-f]{64})\Z")
# Execution-control identities do not affect the verifier. CODEX_MODE is added
# explicitly below because it selects the declared test profile.
CONTROL_PREFIXES = (
    "GIT_",
    "CODEX_",
    "BROWSER_USE_",
    "NODE_REPL_",
    "MACH_PORT_RENDEZVOUS_",
)
VOLATILE = {
    "PWD",
    "OLDPWD",
    "SHLVL",
    "_",
    "QUIET",
    "GOV_ENV_VERBOSE",
    "KEEP_VERIFY_STATE",
    "TET4D_STATE_ROOT",
    "TET4D_PYTEST_TMP_WORKAROUND",
    "CODEX_THREAD_ID",
    "CODEX_SESSION_ID",
    "CLAUDE_CODE_SESSION_ID",
}


def run(*args: str, capture: bool = True) -> str:
    result = subprocess.run(
        args,
        check=True,
        text=True,
        capture_output=capture,
    )
    return result.stdout.strip() if capture else ""


def hashed(value: object) -> str:
    return hashlib.sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


def file_signature(path: Path) -> list[str | int] | None:
    try:
        stat = path.stat()
        return [
            str(path.absolute()),
            stat.st_size,
            stat.st_mtime_ns,
            stat.st_ctime_ns,
            stat.st_ino,
        ]
    except FileNotFoundError:
        return None


def checked_tree() -> str:
    # Staged, uncommitted changes can be tested once and committed without
    # changing their content. Unstaged/untracked inputs cannot certify a tree.
    flags = run("git", "ls-files", "-v", "-z").split("\0")
    if any(entry and (entry[0].islower() or entry[0] == "S") for entry in flags):
        raise ValueError(
            "hidden index inputs: clear assume-unchanged/skip-worktree before verification"
        )
    run(
        "git",
        "-c",
        "core.fsmonitor=false",
        "-c",
        "core.trustctime=true",
        "-c",
        "core.checkStat=default",
        "diff",
        "--quiet",
        "--ignore-submodules=none",
        "--",
    )
    if run("git", "ls-files", "--others", "--exclude-standard", "-z"):
        raise ValueError("untracked inputs: stage or exclude them before verification")
    return run("git", "write-tree")


def inputs() -> dict:
    tree = checked_tree()
    files = run("git", "ls-files", "--stage", "-z").split("\0")
    raw_files = []
    for entry in files:
        if not entry:
            continue
        metadata, name = entry.split("\t", 1)
        if metadata.startswith("160000 "):
            continue
        path = Path(name)
        content = os.readlink(path).encode() if path.is_symlink() else path.read_bytes()
        raw_files.append((name, hashlib.sha256(content).hexdigest()))
    environment = {
        k: v
        for k, v in os.environ.items()
        if k not in VOLATILE and not k.startswith(CONTROL_PREFIXES)
    }
    mode = os.environ.get("CODEX_MODE", "0")
    environment.update(
        CODEX_MODE=mode,
        STABILITY_REPEATS=os.environ.get(
            "STABILITY_REPEATS", "5" if mode == "1" else "20"
        ),
        STABILITY_SEED_BASE=os.environ.get("STABILITY_SEED_BASE", "0"),
    )
    packages = []
    for distribution in importlib.metadata.distributions():
        signatures = [
            file_signature(Path(distribution.locate_file(file)))
            for file in distribution.files or []
            if "__pycache__" not in file.parts and file.suffix != ".pyc"
        ]
        packages.append(
            (distribution.metadata.get("Name", ""), distribution.version, signatures)
        )
    local_files = {}
    for name in [".governance/workspace.local.json", ".workspace_policy_version.json"]:
        path = Path(name)
        local_files[name] = (
            hashlib.sha256(path.read_bytes()).hexdigest() if path.exists() else None
        )
    # Ignored native binaries may be imported by tests; include their bytes.
    artifacts = []
    for base in [
        Path("src"),
        Path("native/tet4d_core"),
        Path("godot/Tet4D.Godot/addons/tet4d_core/bin"),
    ]:
        if base.exists():
            for path in sorted(base.rglob("*")):
                if path.is_file() and path.suffix in {".so", ".dylib", ".dll", ".pyd"}:
                    artifacts.append(
                        (str(path), hashlib.sha256(path.read_bytes()).hexdigest())
                    )
    return {
        "version": 1,
        "tree": tree,
        "root": str(Path.cwd().resolve()),
        "files": hashed(raw_files),
        "helper": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        "environment": hashed(environment),
        "python": [sys.version, sys.executable, file_signature(Path(sys.executable))],
        "platform": platform.platform(),
        "packages": hashed(
            sorted(packages, key=lambda value: (value[0], value[1], repr(value[2])))
        ),
        "tools": {
            name: file_signature(Path(found)) if (found := shutil.which(name)) else None
            for name in ["git", "bash", "clang-format", "cmake", "scons", "godot"]
        },
        "local": local_files,
        "artifacts": hashed(artifacts),
        "submodules": run("git", "submodule", "status", "--recursive"),
        "governance": hashed(run("./gov", "resolve")),
        "git_config": hashed(
            run(
                "git",
                "config",
                "--null",
                "--get-regexp",
                r"^(core|extensions|filter|diff|merge|submodule)\.",
            )
        ),
    }


def read_receipt() -> dict:
    try:
        value = json.loads(RECEIPT.read_text())
        return value if isinstance(value, dict) else {}
    except (OSError, ValueError):
        return {}


def write_receipt(value: dict) -> None:
    RECEIPT.parent.mkdir(parents=True, exist_ok=True)
    temporary = RECEIPT.with_suffix(".tmp")
    temporary.write_text(json.dumps(value, sort_keys=True) + "\n")
    temporary.replace(RECEIPT)


def record(action: str) -> None:
    if action == "start":
        try:
            snapshot = inputs()
        except (OSError, ValueError, subprocess.CalledProcessError):
            snapshot = None  # The full gate may run, but cannot certify a tree.
        write_receipt({"status": "running", "inputs": snapshot, "at": time.time()})
        return
    receipt = read_receipt()
    if action == "fail":
        write_receipt({**receipt, "status": "failed"})
        return
    try:
        unchanged = receipt.get("inputs") is not None and receipt["inputs"] == inputs()
    except (OSError, ValueError, subprocess.CalledProcessError):
        unchanged = False
    passed = receipt.get("status") == "running" and unchanged
    write_receipt(
        {**receipt, "status": "passed" if passed else "not-reusable", "at": time.time()}
    )
    if not passed:
        print(
            "verification: full gate passed, but changed or untracked inputs prevent reuse"
        )


def outgoing(text: str) -> list[tuple[str, str]]:
    rows = [line.split() for line in text.splitlines() if line.strip()]
    if not rows:
        return []
    if any(
        len(r) != 4 or not OID.fullmatch(r[1]) or not OID.fullmatch(r[3]) for r in rows
    ):
        raise ValueError("missing or malformed pre-push update records")
    if all(set(r[1]) == {"0"} and r[2].startswith("refs/heads/") for r in rows):
        return []
    commits = [(r[1], r[2]) for r in rows if set(r[1]) != {"0"}]
    if not commits:
        raise ValueError("no outgoing commit to verify for this non-branch deletion")
    return commits


def pre_push(text: str) -> None:
    commits = outgoing(text)
    if not commits:
        print("[tet4d pre-push] Branch cleanup only; no content gate required.")
        return
    snapshot = inputs()
    head = run("git", "rev-parse", "HEAD")
    for sha, destination in commits:
        if run("git", "rev-parse", sha + "^{commit}") != head:
            raise ValueError(
                f"outgoing {sha[:12]} differs from this checkout; verify and push from that revision's checkout"
            )
        tree = run("git", "rev-parse", "--verify", sha + "^{tree}")
        if snapshot["tree"] != tree:
            raise ValueError(
                f"outgoing {sha[:12]} differs from this checkout; verify and push from a matching checkout"
            )
        if destination.startswith("refs/heads/"):
            run(
                sys.executable,
                "tools/governance/validate_handoff_lifecycle.py",
                "--branch",
                destination.removeprefix("refs/heads/"),
                "--event",
                "push",
                capture=False,
            )
    receipt = read_receipt()
    elapsed = (
        time.time() - receipt.get("at", 0)
        if isinstance(receipt.get("at", 0), (float, int))
        else TTL + 1
    )
    capable = SUPPORT in Path("scripts/verify.sh").read_text()
    reusable = (
        capable
        and not os.environ.get("TET4D_STATE_ROOT")
        and receipt.get("status") == "passed"
        and receipt.get("inputs") == snapshot
        and 0 <= elapsed <= TTL
    )
    if reusable:
        print(
            "[tet4d pre-push] Reusing matching full-gate success; refreshing publication checks.",
            flush=True,
        )
        run("bash", "scripts/verify.sh", "--publication", capture=False)
    else:
        print(
            "[tet4d pre-push] Verifying outgoing content with the full gate.",
            flush=True,
        )
        run("bash", "scripts/ci_check.sh", capture=False)
    if inputs() != snapshot:
        raise ValueError(
            "verification inputs changed during publication checks; push refused"
        )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["start", "finish", "fail", "pre-push"])
    args = parser.parse_args(argv)
    try:
        if args.action == "pre-push":
            pre_push(sys.stdin.read())
        else:
            record(args.action)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"outgoing-verification: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
