"""Retain raw samples and summarize AV0 measurements, including slow cases."""

from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path


def percentile(values: list[float], fraction: float) -> float:
    ordered = sorted(values)
    return ordered[max(0, math.ceil(len(ordered) * fraction) - 1)]


def summarize(source: Path) -> dict:
    raw = json.loads(source.read_text())
    if not raw.get("records"):
        raise ValueError("No performance records")
    rows = []
    for record in raw["records"]:
        samples = record["samples"]
        if not samples:
            raise ValueError("Empty performance sample is not a measurement")
        row = {k: v for k, v in record.items() if k != "samples"}
        row["sample_count"] = len(samples)
        row["metrics"] = {}
        for name in samples[0]:
            values = [float(s[name]) for s in samples]
            if not all(math.isfinite(v) and v >= 0 for v in values):
                raise ValueError(f"Invalid measured {name}")
            if name.endswith("gpu_ms") and not any(v > 0 for v in values):
                row["metrics"][name] = {
                    "available": False,
                    "median": None,
                    "p95": None,
                    "max": None,
                }
            else:
                row["metrics"][name] = {
                    "median": percentile(values, 0.5),
                    "p95": percentile(values, 0.95),
                    "max": max(values),
                }
        rows.append(row)
    failures = raw.get("failures", []) or [
        o
        for o in raw.get("outcomes", [])
        if o.get("failure") or o.get("exit_code") != 0
    ]
    return {
        "failures": failures,
        "outcomes": raw.get("outcomes", []),
        "all_render_groups_succeeded": not failures,
        "raw_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "record_count": len(rows),
        "all_sample_targets_met": all(r["sample_target_met"] for r in rows),
        "records": rows,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_text(json.dumps(summarize(args.source), indent=2) + "\n")
