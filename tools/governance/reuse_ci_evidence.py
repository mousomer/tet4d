"""Reuse hosted CI evidence for a tree that already passed its selected lanes.

Merging an up-to-date pull request gives the default branch the exact tree the
pull request tested, and draft transitions rerun CI on unchanged content. The
evidence is keyed by Git tree, which includes the workflow and lane
configuration, so matching content also means a matching verifier.

Only complete coverage is reused, and every doubt runs the selected lanes.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import tempfile
from collections.abc import Callable
from dataclasses import dataclass, replace
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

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

EVIDENCE_SCHEMA_VERSION = 1
WORKFLOW_PATH = ".github/workflows/ci.yml"
EVIDENCE_EVENTS = frozenset({"pull_request", "push"})

ApiGet = Callable[[str], dict[str, Any]]
Download = Callable[[int, str], dict[str, Any]]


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
    if run.get("path") != WORKFLOW_PATH:
        return "it came from another workflow"
    if run.get("event") not in EVIDENCE_EVENTS:
        return "its event does not produce evidence"
    if (run.get("head_repository") or {}).get("full_name") != repository:
        return "it came from another repository"
    if run.get("status") != "completed" or run.get("conclusion") != "success":
        return "its run did not succeed"
    return None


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
    if run_attempt > 1:
        return ReuseDecision(None, (), "a manual rerun always tests")

    name = artifact_name(tree)
    listing = api_get(f"repos/{repository}/actions/artifacts?name={name}&per_page=100")
    reason = "this tree has no earlier passing evidence"
    for artifact in listing.get("artifacts", []):
        if artifact.get("name") != name or artifact.get("expired") is not False:
            continue
        if now - datetime.fromisoformat(artifact["created_at"]) > max_age:
            reason = "the earlier evidence is too old"
            continue
        run_id = int(artifact["workflow_run"]["id"])
        rejection = _run_rejection(
            api_get(f"repos/{repository}/actions/runs/{run_id}"),
            repository=repository,
        )
        if rejection is not None:
            reason = f"run {run_id} was not accepted: {rejection}"
            continue
        record = download(run_id, name)
        if (
            record.get("schema_version") != EVIDENCE_SCHEMA_VERSION
            or record.get("tree") != tree
        ):
            reason = f"run {run_id} recorded different content"
            continue
        missing = sorted(set(needed) - set(record.get("lanes", [])))
        if missing:
            reason = f"run {run_id} did not cover: " + ", ".join(missing)
            continue
        return ReuseDecision(run_id, needed, f"run {run_id} passed this tree")
    return ReuseDecision(None, (), reason)


def _gh_api_get(path: str) -> dict[str, Any]:
    output = subprocess.run(
        ["gh", "api", path], check=True, capture_output=True, text=True
    ).stdout
    payload = json.loads(output)
    if not isinstance(payload, dict):
        raise TypeError("GitHub returned a non-object payload")
    return payload


def _gh_download(repository: str) -> Download:
    def download(run_id: int, name: str) -> dict[str, Any]:
        with tempfile.TemporaryDirectory() as target:
            subprocess.run(
                ["gh", "run", "download", str(run_id)]
                + ["--repo", repository, "--name", name, "--dir", target],
                check=True,
                capture_output=True,
                text=True,
            )
            payload = json.loads((Path(target) / "evidence.json").read_text("utf-8"))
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
