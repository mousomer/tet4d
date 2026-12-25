from __future__ import annotations

import io
import json
import re
import subprocess
import textwrap
from datetime import UTC, datetime, timedelta
from pathlib import Path
from zipfile import ZipFile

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
HEAD = "b" * 40
CHECKOUT = "c" * 40
NOW = datetime(2026, 12, 22, 12, tzinfo=UTC)
SELECTED = ("baseline", "python", "godot")


def _artifact(**overrides: object) -> dict[str, object]:
    return {
        "name": reuse.artifact_name(TREE),
        "expired": False,
        "created_at": "2026-12-22T11:00:00Z",
        "id": 19,
        "workflow_run": {"id": 7, "head_sha": HEAD},
        **overrides,
    }


def _run(**overrides: object) -> dict[str, object]:
    return {
        "path": reuse.WORKFLOW_PATH,
        "event": "pull_request",
        "status": "completed",
        "conclusion": "success",
        "head_repository": {"full_name": REPOSITORY},
        "repository": {"full_name": REPOSITORY},
        "id": 7,
        "head_sha": HEAD,
        "run_attempt": 1,
        **overrides,
    }


def _record(**overrides: object) -> dict[str, object]:
    return {
        "schema_version": 2,
        "tree": TREE,
        "commit": CHECKOUT,
        "run_id": 7,
        "run_attempt": 1,
        "lanes": list(SELECTED),
        **overrides,
    }


def _gate(**overrides: object) -> dict[str, object]:
    return {
        "name": "CI required gate",
        "run_id": 7,
        "run_attempt": 2,
        "head_sha": HEAD,
        "status": "completed",
        "conclusion": "success",
        "steps": [
            {"name": name, "conclusion": "success"}
            for name in (
                "Confirm every selected lane passed",
                "Describe the evidence for this tree",
                "Record the evidence for this tree",
            )
        ],
        **overrides,
    }


def _decide(
    *,
    selected: tuple[str, ...] = SELECTED,
    artifacts: list[dict[str, object]] | None = None,
    run: dict[str, object] | None = None,
    record: dict[str, object] | None = None,
    run_attempt: int = 1,
    head_tree: str = TREE,
    checkout_tree: str = TREE,
    jobs: list[dict[str, object]] | None = None,
) -> reuse.ReuseDecision:
    listing = {"artifacts": [_artifact()] if artifacts is None else artifacts}

    def api_get(path: str) -> dict[str, object]:
        if "artifacts?" in path:
            return listing
        if "/attempts/" in path:
            assert (
                path
                == f"repos/{REPOSITORY}/actions/runs/7/attempts/2/jobs?per_page=100"
            )
            return {"jobs": [_gate()] if jobs is None else jobs}
        if "/git/commits/" in path:
            return {
                "tree": {"sha": head_tree if path.endswith(HEAD) else checkout_tree}
            }
        return run or _run()

    return reuse.decide_reuse(
        selected,
        always_run=("baseline",),
        tree=TREE,
        repository=REPOSITORY,
        run_attempt=run_attempt,
        max_age=timedelta(hours=24),
        now=NOW,
        api_get=api_get,
        download=lambda _artifact_id: record or _record(),
    )


def test_identical_tree_with_full_coverage_is_reused() -> None:
    decision = _decide()

    assert decision.run_id == 7
    assert decision.reused_lanes == ("python", "godot")


@pytest.mark.parametrize(
    "ref", ["refs/pull/42/merge", "refs/heads/master", "refs/heads/topic/nested"]
)
def test_github_workflow_path_with_ref_suffix_is_accepted(ref: str) -> None:
    assert _decide(run=_run(path=f"{reuse.WORKFLOW_PATH}@{ref}")).reused


def test_successful_rerun_with_attempt_bound_gate_is_reused() -> None:
    selected = (*SELECTED, "platform_macos")
    decision = _decide(
        selected=selected,
        run=_run(run_attempt=2),
        record=_record(run_attempt=2, lanes=list(selected)),
    )
    assert decision.reused_lanes == ("python", "godot", "platform_macos")


@pytest.mark.parametrize(
    "jobs",
    [
        [],
        [_gate(run_attempt=1)],
        [_gate(run_id=8)],
        [_gate(head_sha="d" * 40)],
        [_gate(conclusion="cancelled")],
        [_gate(status="in_progress")],
        [_gate(steps=[])],
        [
            _gate(
                steps=[
                    {
                        "name": "Confirm every selected lane passed",
                        "conclusion": "failure",
                    }
                ]
            )
        ],
        [_gate(), _gate()],
    ],
)
def test_rerun_without_a_successful_recording_gate_is_rejected(
    jobs: list[dict[str, object]],
) -> None:
    decision = _decide(
        run=_run(run_attempt=2), record=_record(run_attempt=2), jobs=jobs
    )
    assert not decision.reused
    assert "recording gate" in decision.reason


def test_exact_tree_default_branch_push_is_accepted() -> None:
    assert _decide(run=_run(event="push", head_branch="master")).reused


def test_macos_platform_is_never_inferred_from_other_lanes() -> None:
    decision = _decide(selected=(*SELECTED, "platform_macos"))
    assert not decision.reused
    assert "platform_macos" in decision.reason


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
        ({"record": _record(schema_version=1)}, "different content"),
        ({"run": _run(conclusion="cancelled")}, "did not succeed"),
        ({"run": _run(run_attempt=2)}, "different attempt"),
        ({"run": _run(run_attempt=0)}, "invalid attempt"),
        ({"run": _run(run_attempt=True)}, "invalid attempt"),
        ({"run": _run(path=reuse.WORKFLOW_PATH + "@malformed")}, "another workflow"),
        ({"run": _run(event="push", head_branch="topic")}, "default-branch"),
        ({"head_tree": "d" * 40}, "different head tree"),
        ({"checkout_tree": "d" * 40}, "different tree"),
        ({"record": _record(run_id=8)}, "different content"),
        ({"record": _record(run_attempt=2)}, "different attempt"),
        ({"record": _record(lanes="baseline,python,godot")}, "malformed lane"),
        ({"record": _record(lanes=["python", "godot"])}, "malformed lane"),
        (
            {"record": _record(lanes=["baseline", "godot", "godot", "python"])},
            "malformed lane",
        ),
        ({"artifacts": [_artifact(created_at="2026-12-22T12:01:00Z")]}, "future-dated"),
        (
            {"artifacts": [_artifact(workflow_run={"id": 7, "head_sha": "d" * 40})]},
            "inconsistent commit",
        ),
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
    runs = {8: _run(id=8, conclusion="failure"), 7: _run()}
    artifacts = [_artifact(workflow_run={"id": 8, "head_sha": HEAD}), _artifact()]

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
            else {"tree": {"sha": TREE}}
            if "/git/commits/" in path
            else runs[int(path.rsplit("/", 1)[1])]
        ),
        download=lambda _artifact_id: _record(),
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


def test_partial_reuse_decision_cannot_skip_uncovered_lanes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    decision = reuse.ReuseDecision(7, ("python",), "incomplete")
    monkeypatch.setattr(reuse, "decide_reuse", lambda *_a, **_k: decision)
    with pytest.raises(LaneSelectionError, match="every selected lane"):
        _main(tmp_path)
    assert not (tmp_path / "output").exists()


@pytest.mark.parametrize("filename", ["evidence.json", "../evidence.json"])
def test_download_reads_only_the_identified_artifact(
    filename: str, monkeypatch: pytest.MonkeyPatch
) -> None:
    archive = io.BytesIO()
    with ZipFile(archive, "w") as zipped:
        zipped.writestr(filename, json.dumps(_record()))

    def run(args: list[str], **_kwargs: object) -> subprocess.CompletedProcess[bytes]:
        assert args == ["gh", "api", f"repos/{REPOSITORY}/actions/artifacts/19/zip"]
        return subprocess.CompletedProcess(args, 0, stdout=archive.getvalue())

    monkeypatch.setattr(reuse.subprocess, "run", run)
    if filename == "evidence.json":
        assert reuse._gh_download(REPOSITORY)(19) == _record()
    else:
        with pytest.raises(ValueError, match="unexpected CI evidence archive"):
            reuse._gh_download(REPOSITORY)(19)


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
    assert "github.run_attempt == 1" not in gate[passed:]


def test_seeded_native_cache_uses_the_godot_lane_key() -> None:
    def key_step(job: str) -> str:
        return job.split("        id: native-cache\n", 1)[1].split("      - name:")[0]

    assert key_step(_job("seed-native-cache")) == key_step(_job("godot-4-7"))


@pytest.mark.parametrize("job", ["required-gate", "integration"])
@pytest.mark.parametrize(
    ("selected", "result", "expected"),
    [
        ("true", "success", 0),
        ("true", "cancelled", 1),
        ("true", "abandoned", 1),
        ("true", "failure", 1),
        ("true", "skipped", 1),
        ("", "skipped", 1),
        ("false", "skipped", 0),
    ],
)
def test_gates_reject_missing_selection_and_unavailable_platform(
    job: str, selected: str, result: str, expected: int
) -> None:
    gate = _job(job)
    step = gate.split("      - name: Confirm ", 1)[1]
    script = textwrap.dedent(
        step.split("run: |\n", 1)[1].split("\n      - name:", 1)[0]
    )
    env = {
        "RESULT_PLAN": "success",
        "IS_MASTER_PR": "false",
        "RESULT_LEARNING_GUARD": "skipped",
    }
    for lane in (
        "DOCS",
        "PYTHON",
        "NATIVE",
        "PARITY",
        "GODOT",
        "PACKAGING",
        "PLATFORM_MACOS",
        "INTEGRATION",
        "RELEASE",
    ):
        env[f"SELECT_{lane}"] = "false"
        env[f"RESULT_{lane}"] = "skipped"
    # The integration gate requires at least one selected provider/consumer.
    env.update(SELECT_PYTHON="true", RESULT_PYTHON="success")
    env.update(SELECT_PLATFORM_MACOS=selected, RESULT_PLATFORM_MACOS=result)
    process = subprocess.run(
        ["bash", "-e", "-c", script], env=env, capture_output=True, check=False
    )
    assert process.returncode == expected, process.stderr
    if selected == "true" and result in {"abandoned", "cancelled", "skipped"}:
        assert b"EVIDENCE_UNAVAILABLE" in process.stderr
    if selected == "true" and result == "failure":
        assert b"VERIFICATION_FAILED" in process.stderr
    if job == "required-gate":
        assert "run_id: $run_id, run_attempt: $run_attempt" in gate
