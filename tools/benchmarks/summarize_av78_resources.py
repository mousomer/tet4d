"""Validate AV7/AV8 sampling, cleanup and hash evidence before summarizing it."""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path


def summarize_document(document: dict) -> list[dict]:
    protocol = document["protocol"]
    expected = {
        (mode, layout)
        for mode in protocol["boundary_modes"]
        for layout in protocol["layouts"]
    }
    rows = document["results"]
    if (
        len(rows) != len(expected)
        or {(row["mode"], row["layout"]) for row in rows} != expected
    ):
        raise ValueError("Incomplete or duplicate mode/layout coverage")
    summary = []
    for row in rows:
        if row.get("native_hash_unchanged") is not True:
            raise ValueError("Native hash changed or was not verified")
        if any(
            row.get(key) is not True
            for key in (
                "identities_unique",
                "identities_in_source",
                "source_count_unchanged",
            )
        ):
            raise ValueError("Missing or invalid source-identity evidence")
        if row["mode"] == "confined" and row["remaining_cells"] != row["source_cells"]:
            raise ValueError("Confined field lost source identities")
        cycles = row["cycles"]
        if len(cycles) != int(protocol["lifecycle_cycles"]) or any(
            c["before_nodes"] != c["after_nodes"]
            or c["retained_cells"] != 0
            or c["retained_batches"] != 0
            for c in cycles
        ):
            raise ValueError("Incomplete or unstable resource cleanup")
        record = {
            key: row[key]
            for key in [
                "fixture",
                "fixture_kind",
                "mode",
                "layout",
                "window",
                "source_cells",
                "remaining_cells",
                "release_batches",
                "rss_kib",
                "native_hash_unchanged",
            ]
        }
        for phase in ["off", "on"]:
            samples = sorted(row[phase + "_ms"])
            if (
                any(not math.isfinite(value) or value < 0 for value in samples)
                or len(samples) < int(protocol["sample_frames"])
                or sum(samples) < float(protocol["sample_seconds"]) * 1000
            ):
                raise ValueError("Invalid or undersampled frame intervals")
            record[phase + "_samples"] = len(samples)
            record[phase + "_median_ms"] = samples[len(samples) // 2]
            record[phase + "_p95_ms"] = samples[math.ceil(0.95 * len(samples)) - 1]
        record.update(cleanup_cycles=len(cycles), cleanup_nodes_stable=True)
        summary.append(record)
    return summary


def summarize_run(directory: Path) -> list[dict]:
    results = json.loads((directory / "run_results.json").read_text())
    if not results or any(
        row["exit_code"] != 0 or row["failure"] is not None for row in results
    ):
        raise ValueError(
            "Run has failed/incomplete processes; preserve and resolve them before acceptance"
        )
    return [
        row
        for result in results
        for row in summarize_document(
            json.loads((directory / f"{result['fixture']}.json").read_text())
        )
    ]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run_directory", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    payload = json.dumps(summarize_run(args.run_directory), indent=2) + "\n"
    if args.output:
        if args.output.exists():
            raise ValueError("Do not overwrite earlier evidence")
        args.output.write_text(payload)
    else:
        print(payload, end="")
