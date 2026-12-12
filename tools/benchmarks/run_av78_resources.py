"""Measure AV7/AV8 in independent rendered processes using the AV0 board corpus."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

from tools.benchmarks.generate_av0_fixtures import ROOT, generate
from tools.benchmarks.run_av0_baseline import _measure_group


def run(godot: Path, output: Path, board_ids: list[str] | None = None) -> bool:
    if output.exists():
        raise ValueError(
            "Use a new evidence directory; previous runs are never overwritten"
        )
    policy = json.loads((ROOT / "config/project/policy_pack.json").read_text())
    expected = policy["governance"]["godot_toolchain"]["build_identifier"]
    actual = subprocess.check_output([str(godot), "--version"], text=True).strip()
    if actual != expected:
        raise ValueError(f"Expected {expected}, got {actual}")
    protocol_path = (
        ROOT / "godot/Tet4D.Godot/tests/fixtures/av78/resource_protocol.json"
    )
    protocol = json.loads(protocol_path.read_text())
    output.mkdir(parents=True)
    fixture_manifest = generate(output / "fixtures")
    boards_path = output / "fixtures/performance_boards.json"
    boards = json.loads(boards_path.read_text())["boards"]
    available = {board["id"] for board in boards}
    if board_ids is not None and not set(board_ids) <= available:
        raise ValueError("Unknown board IDs")
    sources = [
        "config/ui/gameplay_feedback.json",
        "native/tet4d_core/include/tet4d_core/endgame_field.hpp",
        "native/tet4d_core/src/godot/endgame_field_variant.cpp",
        "native/tet4d_core/src/godot/tet4d_core_api.h",
        "native/tet4d_core/src/godot/tet4d_core_api.cpp",
        "godot/Tet4D.Godot/config/shell_settings_registry.json",
        "tools/benchmarks/run_av78_resources.py",
        "godot/Tet4D.Godot/scripts/rendering/trace_scene_renderer.gd",
        "godot/Tet4D.Godot/scripts/presentation/endgame_release_policy.gd",
        "godot/Tet4D.Godot/scripts/presentation/board_presentation_model.gd",
        "godot/Tet4D.Godot/scripts/rendering/trace_coordinate_mapper.gd",
        "godot/Tet4D.Godot/tools/capture_endgame_resources.gd",
        "godot/Tet4D.Godot/tests/fixtures/av78/resource_protocol.json",
    ]
    extension = ROOT / "godot/Tet4D.Godot/addons/tet4d_core/bin"
    provenance = {
        "revision": subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True
        ).strip(),
        "working_changes": subprocess.check_output(
            ["git", "status", "--porcelain"], cwd=ROOT, text=True
        ),
        "engine": actual,
        "fixture_manifest": fixture_manifest,
        "source_sha256": {
            name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
            for name in sources
        },
        "extension_sha256": {
            str(path.relative_to(extension)): hashlib.sha256(
                path.read_bytes()
            ).hexdigest()
            for path in extension.rglob("*")
            if path.is_file()
        },
        "boundary": "Synthetic rendered load; not reachable gameplay, device-wide acceptance or GPU latency.",
    }
    (output / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n")
    home = output / "home"
    env = dict(
        os.environ,
        HOME=str(home),
        USERPROFILE=str(home),
        APPDATA=str(home / "appdata"),
        LOCALAPPDATA=str(home / "localappdata"),
        XDG_CONFIG_HOME=str(home / "config"),
        XDG_CACHE_HOME=str(home / "cache"),
        XDG_DATA_HOME=str(home / "data"),
        TET4D_AV9_STATE_ROOT=str(output),
    )
    (output / "home").mkdir()
    results = []
    for board in boards:
        if board_ids is not None and board["id"] not in board_ids:
            continue
        result = _measure_group(
            [
                str(godot),
                "--audio-driver",
                "Dummy",
                "--windowed",
                "--path",
                str(ROOT / "godot/Tet4D.Godot"),
                "--script",
                "res://tools/capture_endgame_resources.gd",
                "--",
                str(boards_path),
                board["id"],
                str(output / f"{board['id']}.json"),
            ],
            env,
            output / f"{board['id']}.log",
            float(protocol["case_timeout_seconds"]),
        )
        log = (output / f"{board['id']}.log").read_text()
        if re.search(
            r"^(SCRIPT ERROR:|ERROR:|WARNING:.*(?:leaked|resources still in use))",
            log,
            re.MULTILINE,
        ):
            result["failure"] = "Engine error or teardown leak; see process log"
        result.update(
            {"fixture": board["id"], "source_cells": len(board["locked_cells"])}
        )
        results.append(result)
        (output / "run_results.json").write_text(json.dumps(results, indent=2) + "\n")
        print(json.dumps(result), flush=True)

    return bool(results) and all(
        row["exit_code"] == 0 and row["failure"] is None for row in results
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument(
        "--boards",
        help="Comma-separated AV0 fixture IDs; omitted means the complete corpus",
    )
    args = parser.parse_args()
    ok = run(
        args.godot.resolve(),
        args.output.resolve(),
        args.boards.split(",") if args.boards else None,
    )

    sys.exit(0 if ok else 1)
