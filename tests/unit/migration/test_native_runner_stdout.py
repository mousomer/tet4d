"""Exercise the real shell dispatch without compiling the native suite per case."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]


@pytest.fixture
def runner(tmp_path: Path) -> tuple[Path, dict[str, str]]:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    target = scripts / "test_godot_tet4d_core.sh"
    shutil.copyfile(ROOT / "scripts/test_godot_tet4d_core.sh", target)
    gov = tmp_path / "gov"
    gov.write_text(f"#!/bin/sh\nprintf '%s\\n' 'export PYTHON_BIN={sys.executable}'\n")
    gov.chmod(0o755)
    tools = tmp_path / "tools/migration"
    tools.mkdir(parents=True)
    (tools / "export_explorer_piece_fixtures.py").write_text("")
    (tools / "verify_endgame_fixtures.py").write_text(
        "print('endgame fixtures checked')\n"
    )
    compiler = tmp_path / "compiler"
    compiler.write_text(
        f"#!{sys.executable}\n"
        "import pathlib, sys\n"
        "target = pathlib.Path(sys.argv[sys.argv.index('-o') + 1])\n"
        f"program = '#!{sys.executable}\\n' + "
        "'import json, os, sys\\n' + "
        "'if len(sys.argv) > 1: print(json.dumps({\"binary\": ' + repr(target.name) + ', \"args\": sys.argv[1:]}))\\n' + "
        "'else: print(' + repr(target.name) + ')\\n' + "
        '\'if \' + repr(target.name) + \' == "endgame_field_tests": sys.exit(int(os.environ.get("FAIL_ENDGAME", "0")))\\n\'\n'
        "target.write_text(program)\n"
        "target.chmod(0o755)\n"
    )
    compiler.chmod(0o755)
    return target, {**os.environ, "CXX": str(compiler)}


@pytest.mark.parametrize(
    "args",
    [
        ["--export-plain-2d-trace", "gameplay_plain_2d_short"],
        ["--export-plain-nd-trace", "gameplay_plain_4d_short"],
        ["--export-plain-setup", "setup_plain_2d_standard"],
        ["--export-plain-setup", "setup_plain_4d_standard"],
        ["--pilot-stable-hash"],
        ["--geometry-parity"],
        ["--query-parity"],
        ["--trace-metadata-identity-digest"],
        ["--topology-contract-metadata"],
    ],
)
def test_protocol_stdout_is_one_json_document(runner, args):
    script, env = runner
    result = subprocess.run(
        ["bash", str(script), *args],
        env=env,
        capture_output=True,
        text=True,
        check=True,
    )
    assert json.loads(result.stdout)["binary"] != "endgame_field_tests"
    assert "endgame fixtures checked" not in result.stdout


def test_full_suite_keeps_endgame_checks(runner):
    script, env = runner
    result = subprocess.run(
        ["bash", str(script)], env=env, capture_output=True, text=True, check=True
    )
    assert "endgame_field_tests\n" in result.stdout
    assert "endgame fixtures checked\n" in result.stdout


def test_full_suite_propagates_endgame_failure(runner):
    script, env = runner
    result = subprocess.run(
        ["bash", str(script)],
        env={**env, "FAIL_ENDGAME": "7"},
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode == 7
    assert "endgame fixtures checked" not in result.stdout
