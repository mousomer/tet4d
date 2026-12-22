from __future__ import annotations

import json
import re
import subprocess
from datetime import UTC, datetime, timedelta
from pathlib import Path

import pytest

from tools.governance import reuse_ci_evidence as reuse
from tools.governance.select_codex_ci_lanes import (
    LaneSelectionError,
    load_lane_config,
    select_lanes,
)

ROOT = Path(__file__).resolve().parents[3]
LANE_CONFIG_PATH = ROOT / "config/project/codex_ci_lanes.json"
WORKFLOW = (ROOT / reuse.WORKFLOW_PATH).read_text(encoding="utf-8")
REPOSITORY = "owner/repo"
TREE = "a" * 40
NOW = datetime(2026, 12, 22, 12, tzinfo=UTC)
SELECTED = ("baseline", "python", "godot")


def _artifact(**overrides: object) -> dict[str, object]:
    return {
        "name": reuse.artifact_name(TREE),
        "expired": False,
        "created_at": "2026-12-22T11:00:00Z",
        "workflow_run": {"id": 7},
        **overrides,
    }


def _run(**overrides: object) -> dict[str, object]:
    return {
        "path": reuse.WORKFLOW_PATH,
        "event": "pull_request",
        "status": "completed",
        "conclusion": "success",
        "head_repository": {"full_name": REPOSITORY},
        **overrides,
    }


def _record(**overrides: object) -> dict[str, object]:
    return {"schema_version": 1, "tree": TREE, "lanes": list(SELECTED), **overrides}


def _decide(
    *,
    selected: tuple[str, ...] = SELECTED,
    artifacts: list[dict[str, object]] | None = None,
    run: dict[str, object] | None = None,
    record: dict[str, object] | None = None,
    run_attempt: int = 1,
) -> reuse.ReuseDecision:
    listing = {"artifacts": [_artifact()] if artifacts is None else artifacts}
    return reuse.decide_reuse(
        selected,
        always_run=("baseline",),
        tree=TREE,
        repository=REPOSITORY,
        run_attempt=run_attempt,
        max_age=timedelta(hours=24),
        now=NOW,
        api_get=lambda path: listing if "artifacts?" in path else run or _run(),
        download=lambda _run_id, _name: record or _record(),
    )


def test_identical_tree_with_full_coverage_is_reused() -> None:
    decision = _decide()

    assert decision.run_id == 7
    assert decision.reused_lanes == ("python", "godot")


def test_evidence_covering_more_lanes_than_needed_is_reused() -> None:
    assert _decide(selected=("baseline", "python")).reused_lanes == ("python",)


@pytest.mark.parametrize(
    ("overrides", "reason"),
    [
        ({"artifacts": []}, "no earlier passing evidence"),
        ({"artifacts": [_artifact(expired=True)]}, "no earlier passing evidence"),
        ({"artifacts": [_artifact(name="ci-evidence-x")]}, "no earlier passing"),
        (
            {"artifacts": [_artifact(created_at="2026-12-21T11:59:59Z")]},
            "too old",
        ),
        ({"run": _run(conclusion="failure")}, "did not succeed"),
        ({"run": _run(status="in_progress", conclusion=None)}, "did not succeed"),
        ({"run": _run(path=".github/workflows/other.yml")}, "another workflow"),
        ({"run": _run(event="workflow_dispatch")}, "event does not produce"),
        (
            {"run": _run(head_repository={"full_name": "fork/repo"})},
            "another repository",
        ),
        ({"run": _run(head_repository=None)}, "another repository"),
        ({"record": _record(tree="b" * 40)}, "different content"),
        ({"record": _record(schema_version=2)}, "different content"),
        ({"record": _record(lanes=["baseline", "python"])}, "did not cover: godot"),
        ({"run_attempt": 2}, "manual rerun"),
        ({"selected": ("baseline",)}, "no test lanes"),
    ],
)
def test_any_doubt_runs_the_selected_lanes(
    overrides: dict[str, object], reason: str
) -> None:
    decision = _decide(**overrides)  # type: ignore[arg-type]

    assert decision.reused is False
    assert decision.reused_lanes == ()
    assert reason in decision.reason


def test_a_rejected_run_does_not_hide_a_later_valid_one() -> None:
    runs = {8: _run(conclusion="failure"), 7: _run()}
    artifacts = [_artifact(workflow_run={"id": 8}), _artifact()]

    decision = reuse.decide_reuse(
        SELECTED,
        always_run=("baseline",),
        tree=TREE,
        repository=REPOSITORY,
        run_attempt=1,
        max_age=timedelta(hours=24),
        now=NOW,
        api_get=lambda path: (
            {"artifacts": artifacts}
            if "artifacts?" in path
            else runs[int(path.rsplit("/", 1)[1])]
        ),
        download=lambda _run_id, _name: _record(),
    )

    assert decision.run_id == 7


@pytest.mark.parametrize("value", [None, 0, -1, True, "24"])
def test_max_age_must_be_a_positive_integer(value: object) -> None:
    with pytest.raises(LaneSelectionError, match="max_age_hours"):
        reuse.load_max_age({"evidence_reuse": {"max_age_hours": value}})


# --- Command behaviour ----------------------------------------------------


def _main(tmp_path: Path) -> tuple[int, dict[str, str]]:
    config = load_lane_config(json.loads(LANE_CONFIG_PATH.read_text("utf-8")))
    selection = select_lanes(
        {
            "schema_version": 1,
            "repository_changed": True,
            "verification_requirements": ["python", "godot"],
            "requires_full_repository_gate": False,
        },
        config=config,
    )
    source = tmp_path / "selection.json"
    source.write_text(json.dumps(selection.to_dict()), encoding="utf-8")
    output = tmp_path / "output"
    code = reuse.main(
        [str(source), "--tree", TREE, "--repository", REPOSITORY]
        + ["--run-attempt", "1", "--github-output", str(output)]
    )
    lines = output.read_text("utf-8").splitlines()
    return code, dict(line.split("=", 1) for line in lines)


def test_reuse_leaves_only_the_baseline_and_records_nothing(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    decision = reuse.ReuseDecision(7, ("python", "godot"), "run 7 passed this tree")
    monkeypatch.setattr(reuse, "decide_reuse", lambda *_a, **_k: decision)

    code, outputs = _main(tmp_path)

    assert code == 0
    assert outputs["selected_lanes"] == '["baseline"]'
    assert outputs["lane_python"] == outputs["lane_godot"] == "false"
    assert outputs["reused_lanes"] == '["python","godot"]'
    assert outputs["record_evidence"] == "false"


@pytest.mark.parametrize(
    "error",
    [
        subprocess.CalledProcessError(1, "gh"),
        FileNotFoundError("gh"),
        json.JSONDecodeError("bad", "", 0),
        KeyError("workflow_run"),
    ],
)
def test_failed_lookup_runs_the_selected_lanes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, error: Exception
) -> None:
    def fail(_path: str) -> dict[str, object]:
        raise error

    monkeypatch.setattr(reuse, "_gh_api_get", fail)

    code, outputs = _main(tmp_path)

    assert code == 0
    assert outputs["lane_python"] == outputs["lane_godot"] == "true"
    assert outputs["reused_lanes"] == "[]"
    assert outputs["record_evidence"] == "true"
    assert outputs["evidence_name"] == reuse.artifact_name(TREE)


# --- Workflow contract ----------------------------------------------------


def _job(name: str) -> str:
    body = WORKFLOW.split(f"\n  {name}:\n", 1)[1]
    return re.split(r"\n  [a-z0-9-]+:\n", body, maxsplit=1)[0]


def test_plan_lanes_come_from_the_reuse_step_and_cannot_fail_silently() -> None:
    plan = _job("plan")
    outputs = plan.split("    outputs:\n", 1)[1].split("    steps:\n", 1)[0]
    step = plan.split("        id: reuse\n", 1)[1].split("      - name:", 1)[0]

    assert "steps.select." not in outputs
    assert outputs.count("steps.reuse.outputs.") == len(outputs.strip().splitlines())
    # The summary pipe would otherwise mask a crash and deselect every lane.
    assert step.index("set -o pipefail") < step.index("reuse_ci_evidence.py")
    assert "actions: read" in plan


def test_evidence_is_recorded_only_after_the_required_gate_passes() -> None:
    gate = _job("required-gate")
    passed = gate.index('echo "All selected CI lanes passed."')
    condition = "if: needs.plan.outputs.record_evidence == 'true'"

    assert gate.index("evidence.json") > passed
    assert gate.count(condition) == 2
    assert "always()" not in gate[passed:]


def test_seeded_native_cache_uses_the_godot_lane_key() -> None:
    def key_step(job: str) -> str:
        return job.split("        id: native-cache\n", 1)[1].split("      - name:")[0]

    assert key_step(_job("seed-native-cache")) == key_step(_job("godot-4-7"))
