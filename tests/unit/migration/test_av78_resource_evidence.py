"""A completed process alone must not turn missing/failed evidence into acceptance."""

import copy

import pytest

from tools.benchmarks.summarize_av78_resources import summarize_document


def document():
    return {
        "protocol": {
            "boundary_modes": ["mixed"],
            "layouts": ["concept_a"],
            "lifecycle_cycles": 1,
            "sample_frames": 2,
            "sample_seconds": 0.001,
        },
        "results": [
            {
                "fixture": "tiny",
                "fixture_kind": "synthetic",
                "mode": "mixed",
                "layout": "concept_a",
                "window": [1280, 720],
                "source_cells": 2,
                "remaining_cells": 1,
                "release_batches": 1,
                "rss_kib": 100,
                "native_hash_unchanged": True,
                "cycles": [
                    {
                        "before_nodes": 3,
                        "after_nodes": 3,
                        "retained_cells": 0,
                        "retained_batches": 0,
                    }
                ],
                "off_ms": [1.0, 2.0],
                "on_ms": [2.0, 4.0],
            }
        ],
    }


def test_valid_evidence_retains_cost_and_source_count():
    result = summarize_document(document())[0]
    assert result["on_p95_ms"] == 4.0
    assert result["source_cells"] == 2
    assert result["cleanup_cycles"] == 1


@pytest.mark.parametrize(
    "mutation",
    [
        "missing_mode",
        "undersampled",
        "short_duration",
        "nan",
        "hash",
        "leak",
        "stale_field",
    ],
)
def test_incomplete_or_failed_evidence_is_never_accepted(mutation):
    value = copy.deepcopy(document())
    row = value["results"][0]
    if mutation == "missing_mode":
        value["protocol"]["boundary_modes"].append("escape")
    elif mutation == "undersampled":
        row["on_ms"] = [2.0]
    elif mutation == "short_duration":
        row["on_ms"] = [0.1, 0.1]
    elif mutation == "nan":
        row["on_ms"][0] = float("nan")
    elif mutation == "hash":
        row["native_hash_unchanged"] = False
    elif mutation == "leak":
        row["cycles"][0]["after_nodes"] = 4
    else:
        row["cycles"][0]["retained_cells"] = 1
    with pytest.raises(ValueError):
        summarize_document(value)
