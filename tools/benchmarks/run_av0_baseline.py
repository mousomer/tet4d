"""Reproduce AV0 in a disposable imported project with real rendered samples."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import threading
import time
from pathlib import Path

from tools.benchmarks.generate_av0_fixtures import CONFIG, ROOT, generate


def run(godot: Path, extension: Path, output: Path, timeout: float) -> None:
    if output.exists():
        raise ValueError(
            "Output must be a new directory; previous evidence is never overwritten"
        )
    policy = json.loads((ROOT / "config/project/policy_pack.json").read_text())
    expected = policy["governance"]["godot_toolchain"]["build_identifier"]
    actual = subprocess.check_output([str(godot), "--version"], text=True).strip()
    if actual != expected:
        raise ValueError(f"Expected {expected}, got {actual}")
    if not extension.is_dir() or not extension.name.endswith(".framework"):
        raise ValueError(
            "Pass the built macOS debug framework from this runtime revision"
        )
    output.mkdir(parents=True)
    project = output / "project"
    shutil.copytree(
        ROOT / "godot/Tet4D.Godot",
        project,
        ignore=shutil.ignore_patterns(".godot", "bin", "*.uid", "*.import"),
    )
    target = project / "addons/tet4d_core/bin" / extension.name
    shutil.copytree(extension, target)
    project_file = project / "project.godot"
    name = "Tet4D-AV0-" + hashlib.sha256(str(output.resolve()).encode()).hexdigest()
    project_file.write_text(
        project_file.read_text()
        .replace('config/name="Tet4D"', f'config/name="{name}"')
        .replace(
            'config/custom_user_dir_name="Tet4D"',
            f'config/custom_user_dir_name="{name}"',
        )
    )
    fixtures = output / "fixtures"
    manifest = generate(fixtures)
    measurements = output / "measurements"
    measurements.mkdir()
    provenance = {
        "revision": subprocess.check_output(
            ["git", "-C", str(ROOT), "rev-parse", "HEAD"], text=True
        ).strip(),
        "working_changes": subprocess.check_output(
            ["git", "-C", str(ROOT), "status", "--porcelain"], text=True
        ),
        "engine": actual,
        "fixture_manifest": manifest,
        "harness_sha256": hashlib.sha256(
            (project / "tests/run_av0_rendered_baseline.gd").read_bytes()
        ).hexdigest(),
        "contract_probe_sha256": hashlib.sha256(
            (project / "tests/run_av0_contract_probe.gd").read_bytes()
        ).hexdigest(),
        "extension_files": {
            str(p.relative_to(target)): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in target.rglob("*")
            if p.is_file()
        },
        "user_namespace": name,
    }
    (output / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n")
    commands = [
        ("import", ["--headless", "--editor", "--import"]),
        (
            "contract",
            [
                "--headless",
                "--script",
                "tests/run_av0_contract_probe.gd",
                "--",
                str(output / "contract_observations.json"),
            ],
        ),
    ]
    for label, args in commands:
        with (output / f"{label}.log").open("w") as log:
            subprocess.run(
                [str(godot), "--path", str(project), *args],
                stdout=log,
                stderr=subprocess.STDOUT,
                check=True,
                timeout=timeout,
            )
        contents = (output / f"{label}.log").read_text()
        if "SCRIPT ERROR" in contents or "Parse Error" in contents:
            raise RuntimeError(f"{label} aborted a script: see its log")
    protocol = json.loads((CONFIG.parent / "measurement_groups.json").read_text())
    groups = [
        (g["id"], ",".join(g["boards"]), "1" if g["native_input"] else "0")
        for g in protocol["groups"]
    ]
    outcomes = []
    for label, selection, native in groups:
        group_output = measurements / label
        group_output.mkdir()
        env = dict(
            os.environ, TET4D_AV0_ONLY_BOARDS=selection, TET4D_AV0_NATIVE_INPUT=native
        )
        command = [
            str(godot),
            "--path",
            str(project),
            "--script",
            "tests/run_av0_rendered_baseline.gd",
            "--",
            str(CONFIG),
            str(fixtures / "performance_boards.json"),
            str(group_output),
        ]
        outcome = _measure_group(command, env, group_output / "run.log", timeout)
        outcome.update({"group": label, "selection": selection})
        outcomes.append(outcome)
        (group_output / "status.json").write_text(json.dumps(outcome, indent=2) + "\n")
    (measurements / "outcomes.json").write_text(json.dumps(outcomes, indent=2) + "\n")
    records = []
    for group in outcomes:
        record_path = measurements / group["group"] / "records.json"
        if record_path.exists():
            records.extend(json.loads(record_path.read_text())["records"])
    (measurements / "records.json").write_text(
        json.dumps({"records": records, "outcomes": outcomes}, indent=2) + "\n"
    )
    print(f"AV0 observations: {measurements / 'records.json'}")


def _expire(process: subprocess.Popen, deadline: threading.Event) -> None:
    deadline.set()
    process.terminate()


def _measure_group(
    command: list[str], env: dict[str, str], log_path: Path, timeout: float
) -> dict:
    started = time.monotonic()
    failure = None
    with log_path.open("w") as log:
        process = subprocess.Popen(
            command,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=env,
        )
        deadline = threading.Event()
        timer = threading.Timer(timeout, _expire, args=(process, deadline))
        timer.daemon = True
        timer.start()
        try:
            assert process.stdout is not None
            for line in process.stdout:
                log.write(line)
                log.flush()
                if "ERROR:" in line or "SCRIPT ERROR" in line:
                    failure = line.strip()
                    process.terminate()
                    break
            code = process.wait(timeout=timeout)
        finally:
            timer.cancel()
        if deadline.is_set():
            failure = "operation deadline exceeded"
    return {
        "exit_code": code,
        "failure": failure,
        "elapsed_seconds": time.monotonic() - started,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--native-extension", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument(
        "--timeout",
        required=True,
        type=float,
        help="per-operation wall-clock safety deadline in seconds",
    )
    args = parser.parse_args()
    run(
        args.godot.resolve(),
        args.native_extension.resolve(),
        args.output.resolve(),
        args.timeout,
    )
