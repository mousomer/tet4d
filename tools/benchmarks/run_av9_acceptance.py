"""Run isolated AV9 contexts without changing normal application profiles."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
from pathlib import Path

from tools.benchmarks.av9_acceptance import cases, validate
from tools.benchmarks.run_av0_baseline import _measure_group

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / "godot/Tet4D.Godot"
PROTOCOL = PROJECT / "tests/fixtures/av9/integration_protocol.json"


def run(godot: Path, output: Path, rendered: bool, selected: list[str] | None) -> dict:
    output = output.expanduser().resolve()
    if output.exists():
        raise ValueError(
            "Use a new evidence directory; old evidence is never overwritten"
        )
    protocol = json.loads(PROTOCOL.read_text())
    lifecycle = json.loads(
        (PROJECT / protocol["lifecycle_fixture"].removeprefix("res://")).read_text()
    )
    policy = json.loads((ROOT / "config/project/policy_pack.json").read_text())
    engine = subprocess.check_output([str(godot), "--version"], text=True).strip()
    if engine != policy["governance"]["godot_toolchain"]["build_identifier"]:
        raise ValueError("Use the pinned Godot build")
    all_cases = cases(protocol, lifecycle)
    wanted = (
        all_cases
        if selected is None
        else [case for case in all_cases if case["id"] in selected]
    )
    if selected is not None and (
        len(set(selected)) != len(selected)
        or {case["id"] for case in wanted} != set(selected)
    ):
        raise ValueError("Unknown or duplicate case selection")
    if not wanted:
        raise ValueError("Empty AV9 selection")
    output.mkdir(parents=True)
    sources = subprocess.check_output(
        ["git", "ls-files", "-co", "--exclude-standard"], cwd=ROOT, text=True
    ).splitlines()
    inputs = {
        name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
        for name in sorted(set(sources))
        if (ROOT / name).is_file()
        and (
            name.startswith(
                (
                    "godot/Tet4D.Godot/scripts/",
                    "godot/Tet4D.Godot/config/",
                    "godot/Tet4D.Godot/tests/fixtures/av0/",
                    "godot/Tet4D.Godot/tests/fixtures/av9/",
                    "godot/Tet4D.Godot/assets/tet4d_bundle/config/",
                    "config/audio/",
                    "config/ui/",
                    "native/tet4d_core/",
                    "tools/benchmarks/av9_",
                    "tools/benchmarks/run_av9_",
                )
            )
            or name == "godot/Tet4D.Godot/tools/capture_av9_integration.gd"
        )
    }
    extension = PROJECT / "addons/tet4d_core/bin"
    provenance = {
        "revision": subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True
        ).strip(),
        "working_changes": subprocess.check_output(
            ["git", "status", "--porcelain"], cwd=ROOT, text=True
        ),
        "engine": engine,
        "rendered": rendered,
        "requested_cases": wanted,
        "full_slice": len(wanted) == len(all_cases),
        "source_sha256": inputs,
        "extension_sha256": {
            str(p.relative_to(extension)): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in extension.rglob("*")
            if p.is_file()
        },
        "audio_driver": protocol["audio_driver"],
    }
    (output / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n")
    cases_path = output / "cases.json"
    cases_path.write_text(json.dumps(wanted, indent=2) + "\n")
    rows = []
    for case in wanted:
        home = output / case["id"]
        home.mkdir()
        command = [
            str(godot),
            *([] if rendered else ["--headless"]),
            "--audio-driver",
            protocol["audio_driver"],
            "--path",
            str(PROJECT),
            "--script",
            "res://tools/capture_av9_integration.gd",
            "--",
            str(cases_path),
            case["id"],
            str(home / "result.json"),
        ]
        result = _measure_group(
            command,
            dict(
                os.environ,
                HOME=str(home),
                USERPROFILE=str(home),
                APPDATA=str(home / "appdata"),
                LOCALAPPDATA=str(home / "localappdata"),
                XDG_CONFIG_HOME=str(home / "config"),
                XDG_CACHE_HOME=str(home / "cache"),
                XDG_DATA_HOME=str(home / "data"),
                TET4D_AV9_STATE_ROOT=str(home),
            ),
            home / "process.log",
            float(protocol["case_timeout_seconds"]),
        )
        print(json.dumps({"case": case["id"], **result}), flush=True)
        if result["exit_code"] != 0 or result["failure"] is not None:
            raise ValueError(
                f"AV9 process failed: {case['id']}; see {home / 'process.log'}"
            )
        log = (home / "process.log").read_text()
        if re.search(
            r"^(SCRIPT ERROR:|ERROR:|WARNING:.*(?:leaked|resources still in use))",
            log,
            re.MULTILINE,
        ):
            raise ValueError(f"AV9 engine error or teardown leak: {case['id']}")
        rows.append(json.loads((home / "result.json").read_text()))
    summary = validate(rows, wanted, protocol, rendered)
    summary["full_slice"] = provenance["full_slice"]
    (output / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    files = {
        str(p.relative_to(output)): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in output.rglob("*")
        if p.is_file()
    }
    (output / "manifest.json").write_text(json.dumps(files, indent=2) + "\n")
    return summary


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument(
        "--rendered",
        action="store_true",
        help="Use the real window/rendering backend; default is headless diagnostic evidence",
    )
    parser.add_argument(
        "--cases",
        help="Explicit comma-separated subset; never reported as full coverage",
    )
    args = parser.parse_args()
    print(
        json.dumps(
            run(
                args.godot,
                args.output,
                args.rendered,
                args.cases.split(",") if args.cases else None,
            ),
            indent=2,
        )
    )
