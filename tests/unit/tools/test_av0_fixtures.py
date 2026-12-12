"""Protect AV0 oracle inputs and expected completion provenance."""

from __future__ import annotations

import json
from pathlib import Path

from tools.benchmarks.generate_av0_fixtures import CONFIG, ROOT, generate, receipt_cases

FIXTURES = ROOT / "godot/Tet4D.Godot/tests/fixtures/av0"


def test_committed_receipts_match_owning_oracle() -> None:
    payload = json.loads((FIXTURES / "clear_receipts.json").read_text())
    config = json.loads(CONFIG.read_text())
    assert payload["cases"] == receipt_cases(config)
    for case in payload["cases"]:
        preclear = {
            tuple(c["position"]): c["color_id"]
            for c in case["pre_lock_cells"] + case["just_locked_cells"]
        }
        removed = {
            tuple(c["position"]): c["color_id"]
            for c in case["expected"]["cleared_cells"]
        }
        survivors = {
            tuple(c["source"]): c["color_id"] for c in case["expected"]["survivors"]
        }
        assert preclear == removed | survivors
        assert not removed.keys() & survivors.keys()
        assert len(
            {tuple(c["destination"]) for c in case["expected"]["survivors"]}
        ) == len(survivors)
        assert case["expected"]["count"] == len(case["expected"]["layers"])
        if case["just_locked_cells"]:
            assert any(
                tuple(c["position"]) in removed for c in case["just_locked_cells"]
            )


def test_generation_is_reproducible_and_pinned(tmp_path: Path) -> None:
    first = generate(tmp_path / "first")
    second = generate(tmp_path / "second")
    assert (
        first
        == second
        == json.loads((FIXTURES / "generated_manifest.json").read_text())
    )
    for filename in first["files"]:
        assert (tmp_path / "first" / filename).read_bytes() == (
            tmp_path / "second" / filename
        ).read_bytes()


def test_performance_loads_preserve_declared_capacity(tmp_path: Path) -> None:
    generate(tmp_path)
    boards = json.loads((tmp_path / "performance_boards.json").read_text())["boards"]
    contract = json.loads(
        (ROOT / "contracts/board_extent_contract_v1.json").read_text()
    )
    by_rank = {m["rank"]: m for m in contract["modes"]}
    for board in boards:
        mode = by_rank[board["dimension"]]
        positions = [tuple(c["position"]) for c in board["locked_cells"]]
        assert len(positions) == len(set(positions))
        assert all(
            all(0 <= v < limit for v, limit in zip(point, board["shape"], strict=True))
            for point in positions
        )
        assert all(
            lo <= n <= hi
            for n, lo, hi in zip(
                board["shape"], mode["axis_minima"], mode["axis_maxima"], strict=True
            )
        )
        if "maximum" in board["id"]:
            assert board["shape"] == mode["axis_maxima"]
    # The supported maximum 4D fixture must not be reduced to the provisional
    # independent-animation budget; retain every selected source identity.
    maximum = next(b for b in boards if b["id"] == "4d_maximum_dense")
    assert len(maximum["locked_cells"]) > len(
        next(b for b in boards if b["id"] == "4d_default_dense")["locked_cells"]
    )


def test_summary_retains_slow_cases_and_percentiles(tmp_path: Path) -> None:
    from tools.benchmarks.summarize_av0_baseline import summarize

    source = tmp_path / "records.json"
    source.write_text(
        json.dumps(
            {
                "records": [
                    {
                        "sample_target_met": False,
                        "samples": [
                            {"frame_ms": 10.0, "nodes": 100},
                            {"frame_ms": 20.0, "nodes": 100},
                            {"frame_ms": 100.0, "nodes": 100},
                        ],
                    }
                ]
            }
        )
    )
    report = summarize(source)
    assert report["all_sample_targets_met"] is False
    assert report["records"][0]["sample_count"] == 3
    assert report["records"][0]["metrics"]["frame_ms"] == {
        "median": 20.0,
        "p95": 100.0,
        "max": 100.0,
    }


def test_summary_rejects_empty_measurements(tmp_path: Path) -> None:
    import pytest

    from tools.benchmarks.summarize_av0_baseline import summarize

    source = tmp_path / "records.json"
    source.write_text(json.dumps({"records": [{"samples": []}]}))
    with pytest.raises(ValueError, match="Empty performance sample"):
        summarize(source)


def test_summary_does_not_call_missing_gpu_timing_zero_cost(tmp_path: Path) -> None:
    from tools.benchmarks.summarize_av0_baseline import summarize

    source = tmp_path / "records.json"
    source.write_text(
        json.dumps(
            {
                "records": [
                    {
                        "sample_target_met": True,
                        "samples": [{"frame_ms": 10.0, "board_gpu_ms": 0.0}],
                    }
                ]
            }
        )
    )
    report = summarize(source)
    assert report["records"][0]["metrics"]["board_gpu_ms"]["available"] is False
    assert report["records"][0]["metrics"]["board_gpu_ms"]["median"] is None


def test_summary_retains_render_allocation_failure(tmp_path: Path) -> None:
    from tools.benchmarks.summarize_av0_baseline import summarize

    source = tmp_path / "records.json"
    failure = {
        "group": "capacity",
        "exit_code": -15,
        "failure": "Element limit reached",
    }
    source.write_text(
        json.dumps(
            {
                "records": [
                    {"sample_target_met": True, "samples": [{"frame_ms": 10.0}]}
                ],
                "outcomes": [failure],
            }
        )
    )
    report = summarize(source)
    assert report["all_render_groups_succeeded"] is False
    assert report["failures"] == [failure]
