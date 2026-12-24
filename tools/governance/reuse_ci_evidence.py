"""Reuse hosted CI evidence for a tree that already passed its selected lanes.

Merging an up-to-date pull request gives the default branch the exact tree the
pull request tested, and draft transitions rerun CI on unchanged content. The
evidence is keyed by Git tree, which includes the workflow and lane
configuration, so matching content also means a matching verifier.

Only complete coverage is reused, and every doubt runs the selected lanes.
"""

from __future__ import annotations

import argparse
import io
import json
import re
import subprocess
import sys
from collections.abc import Callable
from dataclasses import dataclass, replace
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any
from zipfile import BadZipFile, ZipFile

PROJECT_ROOT = Path(__file__).resolve().parents[2]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from tools.governance.select_codex_ci_lanes import (
    DEFAULT_LANE_CONFIG_PATH,
    LaneConfig,
    LaneSelection,
    LaneSelectionError,
    load_lane_config,
    write_github_outputs,
)

EVIDENCE_SCHEMA_VERSION = 2
WORKFLOW_PATH = ".github/workflows/ci.yml"
EVIDENCE_EVENTS = frozenset({"pull_request", "push"})

ApiGet = Callable[[str], dict[str, Any]]
Download = Callable[[int], dict[str, Any]]
_SHA = re.compile(r"[0-9a-f]{40}")
_WORKFLOW_REF = re.compile(r"refs/(?:heads/[^\s]+|pull/[1-9][0-9]*/merge)")
_MAX_RECORD_BYTES = 16_384


@dataclass(frozen=True)
class ReuseDecision:
    run_id: int | None
    reused_lanes: tuple[str, ...]
    reason: str

    @property
    def reused(self) -> bool:
        return self.run_id is not None


def artifact_name(tree: str) -> str:
    return f"ci-evidence-{tree}"


def load_max_age(payload: dict[str, object]) -> timedelta:
    block = payload.get("evidence_reuse")
    hours = block.get("max_age_hours") if isinstance(block, dict) else None
    if not isinstance(hours, int) or isinstance(hours, bool) or hours < 1:
        raise LaneSelectionError(
            "evidence_reuse.max_age_hours must be a positive integer"
        )
    return timedelta(hours=hours)


def _run_rejection(run: dict[str, Any], *, repository: str) -> str | None:
    """Reject evidence that this repository's own successful CI did not produce."""
    path, separator, ref = str(run.get("path", "")).partition("@")
    if path != WORKFLOW_PATH or (separator and not _WORKFLOW_REF.fullmatch(ref)):
        return "it came from another workflow"
    if run.get("event") not in EVIDENCE_EVENTS:
        return "its event does not produce evidence"
    if any(
        (run.get(field) or {}).get("full_name") != repository
        for field in ("repository", "head_repository")
    ):
        return "it came from another repository"
    if run.get("status") != "completed" or run.get("conclusion") != "success":
        return "its run did not succeed"
    if type(run.get("run_attempt")) is not int or run["run_attempt"] < 1:
        return "it has an invalid attempt identity"
    if run.get("event") == "push" and run.get("head_branch") != "master":
        return "it was not a default-branch push"
    return None


def _matching_tree(api_get: ApiGet, repository: str, commit: object, tree: str) -> bool:
    return (
        isinstance(commit, str)
        and bool(_SHA.fullmatch(commit))
        and api_get(f"repos/{repository}/git/commits/{commit}")
        .get("tree", {})
        .get("sha")
        == tree
    )


def _record_rejection(
    record: dict[str, Any],
    *,
    run_id: int,
    run_attempt: int,
    tree: str,
    always_run: tuple[str, ...],
    needed: tuple[str, ...],
    repository: str,
    api_get: ApiGet,
) -> str | None:
    if (
        type(record.get("schema_version")) is not int
        or record["schema_version"] != EVIDENCE_SCHEMA_VERSION
        or record.get("tree") != tree
        or type(record.get("run_id")) is not int
        or record["run_id"] != run_id
    ):
        return "recorded different content or identity"
    if (
        type(record.get("run_attempt")) is not int
        or record["run_attempt"] != run_attempt
    ):
        return "recorded a different attempt"
    if not _matching_tree(api_get, repository, record.get("commit"), tree):
        return "checked out a different tree"
    lanes = record.get("lanes")
    if (
        not isinstance(lanes, list)
        or not all(isinstance(lane, str) for lane in lanes)
        or len(lanes) != len(set(lanes))
        or not set(always_run) <= set(lanes)
    ):
        return "recorded malformed lane evidence"
    missing = sorted(set(needed) - set(lanes))
    return "did not cover: " + ", ".join(missing) if missing else None


def _attempt_gate_passed(
    api_get: ApiGet, repository: str, run_id: int, attempt: int, head: str
) -> bool:
    """Independently verify that the latest rerun actually issued its own record."""
    jobs = api_get(
        f"repos/{repository}/actions/runs/{run_id}/attempts/{attempt}/jobs?per_page=100"
    ).get("jobs")
    if not isinstance(jobs, list):
        return False
    gates = [job for job in jobs if job.get("name") == "CI required gate"]
    if len(gates) != 1:
        return False
    gate = gates[0]
    if (
        gate.get("run_id") != run_id
        or gate.get("run_attempt") != attempt
        or gate.get("head_sha") != head
        or gate.get("status") != "completed"
        or gate.get("conclusion") != "success"
    ):
        return False
    steps = gate.get("steps")
    if not isinstance(steps, list):
        return False
    passed = {step.get("name") for step in steps if step.get("conclusion") == "success"}
    return {
        "Confirm every selected lane passed",
        "Describe the evidence for this tree",
        "Record the evidence for this tree",
    } <= passed


def _candidate_decision(
    artifact: dict[str, Any],
    *,
    tree: str,
    repository: str,
    always_run: tuple[str, ...],
    needed: tuple[str, ...],
    api_get: ApiGet,
    download: Download,
) -> ReuseDecision:
    artifact_run = artifact["workflow_run"]
    run_id, artifact_id = artifact_run["id"], artifact["id"]
    if any(type(value) is not int or value < 1 for value in (run_id, artifact_id)):
        return ReuseDecision(None, (), "invalid artifact or run identity")
    run = api_get(f"repos/{repository}/actions/runs/{run_id}")
    rejection = _run_rejection(run, repository=repository)
    if rejection is not None:
        return ReuseDecision(None, (), f"run {run_id} was not accepted: {rejection}")
    head = run.get("head_sha")
    if run.get("id") != run_id or artifact_run.get("head_sha") != head:
        return ReuseDecision(None, (), f"run {run_id} has inconsistent commit identity")
    # Query GitHub's Git objects, not the artifact author's claimed tree.
    # Stale synthetic merges or inaccessible commits conservatively run all lanes.
    if not _matching_tree(api_get, repository, head, tree):
        return ReuseDecision(None, (), f"run {run_id} tested a different head tree")
    rejection = _record_rejection(
        download(artifact_id),
        run_id=run_id,
        run_attempt=run["run_attempt"],
        tree=tree,
        always_run=always_run,
        needed=needed,
        repository=repository,
        api_get=api_get,
    )
    if rejection is not None:
        return ReuseDecision(None, (), f"run {run_id} {rejection}")
    # The current successful attempt must have executed the recording gate itself;
    # a receipt left over from an older attempt is not evidence of this rerun.
    if run["run_attempt"] > 1 and not _attempt_gate_passed(
        api_get, repository, run_id, run["run_attempt"], head
    ):
        return ReuseDecision(
            None, (), f"run {run_id} lacks a successful recording gate"
        )
    return ReuseDecision(run_id, needed, f"run {run_id} passed this tree")


def decide_reuse(
    selected: tuple[str, ...],
    *,
    always_run: tuple[str, ...],
    tree: str,
    repository: str,
    run_attempt: int,
    max_age: timedelta,
    now: datetime,
    api_get: ApiGet,
    download: Download,
) -> ReuseDecision:
    needed = tuple(lane for lane in selected if lane not in always_run)
    if not needed:
        return ReuseDecision(None, (), "no test lanes are selected")
    if run_attempt != 1:
        return ReuseDecision(None, (), "a manual rerun always tests")

    name = artifact_name(tree)
    listing = api_get(f"repos/{repository}/actions/artifacts?name={name}&per_page=100")
    decision = ReuseDecision(None, (), "this tree has no earlier passing evidence")
    for artifact in listing.get("artifacts", []):
        if artifact.get("name") != name or artifact.get("expired") is not False:
            continue
        age = now - datetime.fromisoformat(artifact["created_at"])
        if age < timedelta(0) or age > max_age:
            decision = ReuseDecision(
                None, (), "the earlier evidence is too old or future-dated"
            )
            continue
        decision = _candidate_decision(
            artifact,
            tree=tree,
            repository=repository,
            always_run=always_run,
            needed=needed,
            api_get=api_get,
            download=download,
        )
        if decision.reused:
            return decision
    return decision


def _gh_api_get(path: str) -> dict[str, Any]:
    output = subprocess.run(
        ["gh", "api", path], check=True, capture_output=True, text=True
    ).stdout
    payload = json.loads(output)
    if not isinstance(payload, dict):
        raise TypeError("GitHub returned a non-object payload")
    return payload


def _gh_download(repository: str) -> Download:
    def download(artifact_id: int) -> dict[str, Any]:
        archive = subprocess.run(
            ["gh", "api", f"repos/{repository}/actions/artifacts/{artifact_id}/zip"],
            check=True,
            capture_output=True,
        ).stdout
        with ZipFile(io.BytesIO(archive)) as zipped:
            # Never extract paths supplied by an artifact. One small record only.
            if zipped.namelist() != ["evidence.json"]:
                raise ValueError("unexpected CI evidence archive contents")
            if zipped.getinfo("evidence.json").file_size > _MAX_RECORD_BYTES:
                raise ValueError("CI evidence record is too large")
            payload = json.loads(zipped.read("evidence.json"))
        if not isinstance(payload, dict):
            raise TypeError("CI evidence must be a JSON object")
        return payload

    return download


def _load_selection(path: Path) -> LaneSelection:
    payload = json.loads(path.read_text(encoding="utf-8"))
    payload.pop("schema_version")
    return LaneSelection(
        **{
            key: tuple(value) if isinstance(value, list) else value
            for key, value in payload.items()
        }
    )


def write_outputs(
    path: Path,
    selection: LaneSelection,
    decision: ReuseDecision,
    *,
    config: LaneConfig,
    tree: str,
) -> None:
    always_run = config.always_run_lanes
    needed = tuple(lane for lane in selection.selected_lanes if lane not in always_run)
    if decision.reused and decision.reused_lanes != needed:
        raise LaneSelectionError("CI reuse decision does not cover every selected lane")
    to_run = (
        tuple(lane for lane in selection.selected_lanes if lane in always_run)
        if decision.reused
        else selection.selected_lanes
    )
    write_github_outputs(path, replace(selection, selected_lanes=to_run), config=config)
    record = bool(set(to_run) - set(always_run))
    reused = json.dumps(list(decision.reused_lanes), separators=(",", ":"))
    with path.open("a", encoding="utf-8") as output_file:
        output_file.write(f"reused_lanes={reused}\n")
        output_file.write(f"record_evidence={'true' if record else 'false'}\n")
        output_file.write(f"evidence_name={artifact_name(tree)}\n")
        output_file.write(f"tree={tree}\n")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=(__doc__ or "").splitlines()[0])
    parser.add_argument("selection", type=Path, help="lane selection JSON")
    parser.add_argument("--config", type=Path, default=DEFAULT_LANE_CONFIG_PATH)
    parser.add_argument("--tree", required=True, help="Git tree under test")
    parser.add_argument("--repository", required=True, help="owner/name")
    parser.add_argument("--run-attempt", type=int, required=True)
    parser.add_argument("--github-output", type=Path, required=True)
    args = parser.parse_args(argv)
    try:
        payload = json.loads(args.config.read_text(encoding="utf-8"))
        config = load_lane_config(payload)
        max_age = load_max_age(payload)
        selection = _load_selection(args.selection)
    except (OSError, ValueError, KeyError, TypeError) as exc:
        print(f"CI evidence reuse failed: {exc}", file=sys.stderr)
        return 2
    try:
        decision = decide_reuse(
            selection.selected_lanes,
            always_run=config.always_run_lanes,
            tree=args.tree,
            repository=args.repository,
            run_attempt=args.run_attempt,
            max_age=max_age,
            now=datetime.now(UTC),
            api_get=_gh_api_get,
            download=_gh_download(args.repository),
        )
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        AttributeError,
        subprocess.SubprocessError,
        BadZipFile,
    ) as exc:
        # Reuse only saves time. A failed lookup must cost time, not coverage.
        decision = ReuseDecision(None, (), f"the lookup failed: {exc}")
    write_outputs(
        args.github_output, selection, decision, config=config, tree=args.tree
    )
    verdict = "Reusing earlier results" if decision.reused else "Running selected lanes"
    print(f"{verdict}: {decision.reason}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
