"""Semantic gates binding platform verification identity to executable CI jobs.

These tests read the real machine configuration, the real CI workflow, and the
real product/platform contract. They exist because a lane name alone proves
nothing: a `platform` requirement is only meaningful when the selected job
actually exercises that platform's governed build path.
"""

from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path

import pytest

from tools.governance.classify_codex_ci_paths import (
    classify_paths,
    load_path_classification_config,
)
from tools.governance.select_codex_ci_lanes import (
    LaneSelectionError,
    load_lane_config,
    select_lanes,
)

ROOT = Path(__file__).resolve().parents[3]
LANE_CONFIG_PATH = ROOT / "config/project/codex_ci_lanes.json"
POLICY_PATH = ROOT / "config/project/policy_pack.json"
CI_WORKFLOW_PATH = ROOT / ".github/workflows/ci.yml"
RELEASE_WORKFLOW_PATH = ROOT / ".github/workflows/release-packaging.yml"

IPADOS_PACKAGING_DIFF = (
    "packaging/godot/build_ipados.sh",
    "packaging/godot/ipados_native.py",
    "packaging/godot/validate_ipados_project.py",
    "tests/test_ipados_native_packaging.py",
    "tests/test_ipados_xcode_project_validator.py",
    "docs/rds/RDS_PACKAGING.md",
)
PLATFORM_LABELS = {
    "macos": "macos",
    "windows": "windows",
    "linux": "linux",
    "android": "android",
    "ipados": "ipados",
}


def _lane_payload() -> dict[str, object]:
    return json.loads(LANE_CONFIG_PATH.read_text(encoding="utf-8"))


def _policy() -> dict[str, object]:
    return json.loads(POLICY_PATH.read_text(encoding="utf-8"))


def _workflow_jobs(path: Path) -> dict[str, str]:
    """Split a workflow into job identifier -> job text, without a YAML parser."""
    text = path.read_text(encoding="utf-8")
    jobs: dict[str, list[str]] = {}
    current = ""
    in_jobs = False
    for line in text.splitlines():
        if line == "jobs:":
            in_jobs = True
            continue
        if not in_jobs:
            continue
        match = re.fullmatch(r"  ([a-z0-9-]+):", line)
        if match:
            current = match.group(1)
            jobs[current] = []
            continue
        if current:
            jobs[current].append(line)
    return {job: "\n".join(lines) for job, lines in jobs.items()}


def _platform_evidence() -> dict[str, object]:
    block = _lane_payload()["platform_evidence"]
    assert isinstance(block, dict)
    return block


def _hosted_lanes() -> dict[str, dict[str, str]]:
    hosted = _platform_evidence()["hosted_lanes"]
    assert isinstance(hosted, dict)
    return hosted


def _ipados_consumer() -> dict[str, str]:
    contract = _policy()["product_platform_contract"]
    assert isinstance(contract, dict)
    return next(
        item
        for item in contract["packaging_consumers"]
        if item["consumer_id"] == "legacy_designer_ipados"
    )


def _resolve(changed_paths: tuple[str, ...]):
    payload = _lane_payload()
    classification = classify_paths(
        list(changed_paths),
        config=load_path_classification_config(payload),
    )
    return classification, select_lanes(
        classification.to_dict(), config=load_lane_config(payload)
    )


def _tracked(prefix: str) -> tuple[str, ...]:
    output = subprocess.run(
        ["git", "ls-files", prefix],
        cwd=ROOT,
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return tuple(line for line in output.splitlines() if line.strip())


# --- Platform identity is derived, never a second matrix ------------------


def test_platform_requirement_ids_cover_exactly_the_contract_platforms() -> None:
    contract = _policy()["product_platform_contract"]
    assert isinstance(contract, dict)
    ids = _platform_evidence()["platform_requirement_ids"]
    assert isinstance(ids, dict)

    assert sorted(ids) == sorted(contract["platform_ids"])
    for platform_id, requirement in ids.items():
        assert requirement == f"platform_{platform_id}"


def test_abstract_platform_requirement_expands_to_every_platform_id() -> None:
    payload = _lane_payload()
    evidence = _platform_evidence()
    abstract = payload["abstract_requirements"]
    assert isinstance(abstract, dict)
    ids = evidence["platform_requirement_ids"]
    assert isinstance(ids, dict)

    assert evidence["abstract_requirement"] == "platform"
    assert sorted(abstract["platform"]) == sorted(ids.values())


def test_unhosted_platform_requirements_are_declared_manual() -> None:
    payload = _lane_payload()
    evidence = _platform_evidence()
    ids = evidence["platform_requirement_ids"]
    assert isinstance(ids, dict)
    hosted = set(_hosted_lanes())
    manual = payload["manual_requirements"]
    assert isinstance(manual, list)

    unhosted = evidence["unhosted_platform_requirements"]
    assert isinstance(unhosted, list)
    assert sorted(unhosted) == sorted(set(ids.values()) - hosted)
    # A platform CI cannot run is reported as unprovided evidence, never
    # silently satisfied by a different platform's package job.
    assert set(unhosted).issubset(manual)


# --- Semantic gate A: a lane maps to executable platform evidence ---------


def test_hosted_platform_lanes_bind_to_real_gated_workflow_jobs() -> None:
    payload = _lane_payload()
    lane_order = payload["lane_order"]
    assert isinstance(lane_order, list)
    mapping = payload["requirement_to_lanes"]
    assert isinstance(mapping, dict)
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)

    for requirement, binding in _hosted_lanes().items():
        lane = binding["lane"]
        assert lane in lane_order
        assert mapping[requirement] == [lane]
        job_text = jobs[binding["workflow_job"]]
        assert f"needs.plan.outputs.lane_{lane} == 'true'" in job_text
        assert binding["build_entrypoint"] in job_text


def test_hosted_platform_lanes_run_their_canonical_governed_command() -> None:
    commands = _policy()["governance"]["godot_toolchain"]["canonical_commands"]

    for binding in _hosted_lanes().values():
        command = commands[binding["canonical_command"]]
        assert binding["build_entrypoint"] in command


def test_hosted_platform_lanes_name_a_registered_packaging_consumer() -> None:
    contract = _policy()["product_platform_contract"]
    assert isinstance(contract, dict)
    consumers = {
        consumer["consumer_id"]: consumer
        for consumer in contract["packaging_consumers"]
    }

    for binding in _hosted_lanes().values():
        consumer = consumers[binding["packaging_consumer"]]
        assert consumer["platform_id"] == binding["platform_id"]


def test_ipados_packaging_change_reports_manual_platform_evidence() -> None:
    _classification, selection = _resolve(IPADOS_PACKAGING_DIFF)
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)

    # iPadOS is a long-term option outside the immediate goals: its packaging paths
    # report outstanding platform evidence instead of running a hosted job.
    assert "platform_ipados" not in _hosted_lanes()
    assert "platform_ipados" in selection.verification_requirements
    assert "platform_ipados" in selection.manual_requirements
    assert not any("build_ipados.sh" in job for job in jobs.values())


def test_paused_macos_lane_is_never_selected_and_stays_outstanding() -> None:
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)

    _classification, packaging = _resolve(("packaging/godot/build_macos.sh",))
    assert "platform_macos" in packaging.manual_requirements
    assert "platform_macos" not in packaging.selected_lanes

    _classification, full_gate = _resolve((".github/workflows/ci.yml",))
    assert full_gate.requires_full_repository_gate is True
    assert "platform_macos" not in full_gate.selected_lanes

    # The gates reject a blank selection, so the absent lane output must
    # resolve to an explicit "false" rather than an empty string.
    assert (
        "lane_platform_macos: ${{ steps.reuse.outputs.lane_platform_macos || 'false' }}"
        in jobs["plan"]
    )
    assert "needs.plan.outputs.lane_platform_macos == 'true'" in jobs["platform-macos"]


def test_ipados_release_job_executes_the_release_export_and_final_link() -> None:
    job_text = _workflow_jobs(RELEASE_WORKFLOW_PATH)[_ipados_consumer()["workflow_job"]]
    build_script = (ROOT / "packaging/godot/build_ipados.sh").read_text(
        encoding="utf-8"
    )

    # Release mode is the mode that produces final-link evidence; the
    # configuration-only mode would not compile the exported project.
    assert "build_ipados.sh" in job_text
    assert "--configuration-only" not in job_text
    assert "--export-release" in build_script
    assert "xcodebuild -create-xcframework" in build_script
    assert "-sdk iphonesimulator" in build_script
    assert "CODE_SIGNING_ALLOWED=NO" in build_script
    assert "validate_ipados_project.py" in build_script


# --- Semantic gate B: no cross-platform substitution ----------------------


def test_macos_package_job_cannot_provide_ipados_evidence() -> None:
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)
    macos_job = jobs["platform-macos"]

    # The iPadOS build also runs on a macOS host; a shared runner is not
    # shared evidence.
    assert "runs-on: macos-latest" in macos_job
    assert "build_ipados.sh" not in macos_job


def test_substituting_the_macos_lane_does_not_satisfy_ipados_evidence() -> None:
    payload = _lane_payload()
    mapping = payload["requirement_to_lanes"]
    assert isinstance(mapping, dict)

    assert mapping["platform_ipados"] == []
    assert "platform_ipados" not in mapping["platform_macos"]

    _classification, selection = _resolve(IPADOS_PACKAGING_DIFF)
    assert "platform_ipados" in selection.verification_requirements
    assert "platform_macos" not in selection.verification_requirements
    assert "platform_macos" not in selection.selected_lanes


def test_abstract_platform_requirement_alone_is_rejected() -> None:
    config = load_lane_config(_lane_payload())

    with pytest.raises(LaneSelectionError, match="explicit expansion"):
        select_lanes(
            {
                "schema_version": 1,
                "repository_changed": True,
                "verification_requirements": ["packaging", "platform"],
                "requires_full_repository_gate": False,
            },
            config=config,
        )


# --- Semantic gate C/D: product truth is untouched by CI routing ----------


def test_target_platform_matrix_is_unchanged_by_ci_routing() -> None:
    contract = _policy()["product_platform_contract"]
    assert isinstance(contract, dict)

    assert contract["target_platforms"] == {
        "python_tet4d": ["macos", "windows", "linux"],
        "godot_game": ["macos", "windows", "linux", "android", "ipados"],
        "godot_designer": ["macos", "windows"],
    }


def test_legacy_designer_ipados_remains_transitional() -> None:
    consumer = _ipados_consumer()
    release_jobs = _workflow_jobs(RELEASE_WORKFLOW_PATH)

    assert consumer["status"] == "transitional_mismatch"
    assert consumer["product_id"] == "godot_designer"
    assert consumer["workflow_job"] in release_jobs
    # The release job names the transitional Designer artifact it builds and
    # never claims the godot_game/ipados target.
    release_job = release_jobs[consumer["workflow_job"]]
    assert "transitional" in release_job.casefold()
    assert "not a target" in release_job


# --- Semantic gate E: the conservative fallback is untouched --------------


def test_unknown_path_still_forces_the_full_repository_gate() -> None:
    classification, selection = _resolve(("assets/some_new_binary.dat",))

    assert classification.unmatched_paths == ("assets/some_new_binary.dat",)
    assert classification.requires_full_repository_gate is True
    assert selection.selected_lanes == tuple(
        load_lane_config(_lane_payload()).lane_order
    )


# --- Semantic gate F: outputs name the platform actually exercised --------


def test_plan_exposes_an_output_for_every_selectable_lane() -> None:
    payload = _lane_payload()
    lane_order = payload["lane_order"]
    assert isinstance(lane_order, list)
    always_run = payload["always_run_lanes"]
    assert isinstance(always_run, list)
    plan_job = _workflow_jobs(CI_WORKFLOW_PATH)["plan"]

    for lane in lane_order:
        if lane in always_run:
            continue
        assert f"lane_{lane}: " in plan_job
    assert "platform_requirements: " in plan_job


def test_no_ambiguous_platform_lane_survives() -> None:
    workflow = CI_WORKFLOW_PATH.read_text(encoding="utf-8")

    assert "lane_platform:" not in workflow
    assert "Current Godot platform package" not in workflow
    for binding in _hosted_lanes().values():
        job_text = _workflow_jobs(CI_WORKFLOW_PATH)[binding["workflow_job"]]
        label = PLATFORM_LABELS[binding["platform_id"]]
        name = next(
            line for line in job_text.splitlines() if line.startswith("    name: ")
        )
        assert label in name.casefold()


# --- Routing coverage: no Godot platform file escapes platform evidence ---


def test_every_godot_packaging_path_selects_explicit_platform_evidence() -> None:
    config = load_path_classification_config(_lane_payload())
    platform_ids = _platform_evidence()["platform_requirement_ids"]
    assert isinstance(platform_ids, dict)
    known = set(platform_ids.values())

    for path in _tracked("packaging/godot"):
        result = classify_paths([path], config=config)
        selected = known.intersection(result.verification_requirements)
        assert selected, f"{path} selects no explicit platform evidence"


# --- Script routing: a script selects every lane whose job runs it --------

LANE_JOBS = {
    "documentation-governance": "documentation_governance",
    "checks": "python",
    "native": "native",
    "deterministic-parity": "deterministic_parity",
    "godot-4-7": "godot",
    "packaging": "packaging",
    "platform-macos": "platform_macos",
    "integration": "integration",
    "release-acceptance": "release_acceptance",
}


def test_scripts_select_every_lane_whose_job_runs_them() -> None:
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)
    checked = 0

    for job, lane in LANE_JOBS.items():
        assert f"needs.plan.outputs.lane_{lane} == 'true'" in jobs[job]
        for path in set(re.findall(r"(?<![\w/])scripts/[\w.-]+", jobs[job])):
            _classification, selection = _resolve((path,))
            assert lane in selection.selected_lanes, f"{path} skips {job}"
            checked += 1
    assert checked


def test_every_tracked_script_has_an_explicit_rule() -> None:
    classification, _selection = _resolve(_tracked("scripts"))

    assert classification.unmatched_paths == ()


@pytest.mark.parametrize(
    "path",
    [
        "scripts/verify.sh",
        "scripts/ci_check.sh",
        "scripts/build_godot_tet4d_core.sh",
        "scripts/resolve_python_env.sh",
        "scripts/a_new_unrouted_script.sh",
    ],
)
def test_shared_and_new_scripts_force_the_full_gate(path: str) -> None:
    classification, _selection = _resolve((path,))

    assert classification.requires_full_repository_gate is True


@pytest.mark.parametrize(
    ("path", "lanes"),
    [
        (
            "scripts/godot_dependencies.py",
            {"documentation_governance", "python"},
        ),
        (
            "scripts/verify_godot_4_7.sh",
            {"documentation_governance", "godot"},
        ),
        (
            "scripts/test_godot_tet4d_core.sh",
            {"python", "godot", "native", "deterministic_parity", "integration"},
        ),
    ],
)
def test_lane_scripts_select_only_their_lanes(path: str, lanes: set[str]) -> None:
    _classification, selection = _resolve((path,))

    assert set(selection.selected_lanes) == {"baseline"} | lanes


def test_master_learning_guard_rejects_only_learning_changes(tmp_path: Path) -> None:
    jobs = _workflow_jobs(CI_WORKFLOW_PATH)
    guard = jobs["learning-master-guard"]
    condition = "github.event_name == 'pull_request' && github.base_ref == 'master'"
    assert f"    if: {condition}" in guard
    assert "fetch-depth: 0" in guard
    assert "    needs:" not in guard

    gate = jobs["required-gate"]
    assert "      - learning-master-guard\n" in gate
    assert "needs.learning-master-guard.result" in gate
    assert 'check_lane "$IS_MASTER_PR" "$RESULT_LEARNING_GUARD"' in gate

    def git(*args: str) -> None:
        subprocess.run(["git", *args], cwd=tmp_path, capture_output=True, check=True)

    git("init", "-q")
    git("config", "user.email", "test@example.com")
    git("config", "user.name", "CI fixture")
    git("config", "commit.gpgsign", "false")
    git("commit", "--allow-empty", "-m", "master base")
    git("update-ref", "refs/remotes/origin/master", "HEAD")

    script = guard.split("        run: |\n", 1)[1]
    (tmp_path / "unrelated.md").write_text("Unrelated change.\n")
    git("add", ".")
    git("commit", "-m", "unrelated change")
    clean = subprocess.run(
        ["bash", "-e", "-c", script], cwd=tmp_path, capture_output=True, check=False
    )
    assert clean.returncode == 0, clean.stderr

    (tmp_path / "learning").mkdir()
    (tmp_path / "learning" / "probe.md").write_text("Learning change.\n")
    git("add", "learning")
    git("commit", "-m", "learning change")
    rejected = subprocess.run(
        ["bash", "-e", "-c", script], cwd=tmp_path, capture_output=True, check=False
    )
    assert rejected.returncode == 1
    assert b"learning/ changes go to the learning branch" in rejected.stderr

    git("update-ref", "refs/remotes/origin/master", "HEAD")
    git("rm", "-q", "learning/probe.md")
    git("commit", "-m", "remove learning from master")
    removed = subprocess.run(
        ["bash", "-e", "-c", script], cwd=tmp_path, capture_output=True, check=False
    )
    assert removed.returncode == 0, removed.stderr
