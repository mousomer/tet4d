"""Build and run the native catalogue on its own, then hold it to Python.

The C++ library is compiled with only the standard library and its own
headers, which also proves it needs nothing from tet4d_core or Godot.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from pathlib import Path

import pytest
import tet4d_pieces
from catalogue_dump import dump_python_catalogue

MODULE_ROOT = Path(__file__).resolve().parents[1]
NATIVE = MODULE_ROOT / "native"
FIXTURE = Path(__file__).parent / "fixtures" / "catalogue_native_v1.json"
# Sets the native runtime offers and Python does not yet: PR 1 of the
# debug-block plan gives Python the same expander.
NATIVE_ONLY_SETS = {"large_debug_3d", "large_debug_4d"}
COMPILER_CANDIDATES = ("clang++", "c++", "g++")


def _compiler() -> str:
    configured = os.environ.get("CXX")
    if configured:
        return configured
    for candidate in COMPILER_CANDIDATES:
        found = shutil.which(candidate)
        if found:
            return found
    pytest.fail("no C++ compiler: install clang++ or g++, or set CXX")


@pytest.fixture(scope="module")
def catalogue_binary(tmp_path_factory) -> Path:
    binary = tmp_path_factory.mktemp("tet4d_pieces_native") / "catalogue_tests"
    command = [
        _compiler(),
        "-std=c++17",
        "-Wall",
        "-Wextra",
        "-Werror",
        f"-I{NATIVE / 'include'}",
        str(NATIVE / "src" / "catalogue.cpp"),
        str(NATIVE / "tests" / "catalogue_tests.cpp"),
        "-o",
        str(binary),
    ]
    subprocess.run(command, check=True, capture_output=True, text=True)
    return binary


@pytest.fixture(scope="module")
def native_dump(catalogue_binary) -> dict[str, object]:
    result = subprocess.run(
        [str(catalogue_binary), "--dump"], check=True, capture_output=True, text=True
    )
    return json.loads(result.stdout)


def test_native_unit_checks_pass(catalogue_binary):
    result = subprocess.run(
        [str(catalogue_binary)], capture_output=True, text=True, check=False
    )
    assert result.returncode == 0, result.stdout


def test_native_catalogue_matches_pre_module_fixture(native_dump):
    expected = json.loads(FIXTURE.read_text(encoding="utf-8"))
    assert native_dump == expected


def test_native_and_python_build_identical_shared_sets(native_dump):
    python = json.loads(json.dumps(dump_python_catalogue(tet4d_pieces, tet4d_pieces)))
    python_sets = {
        (entry["dimension"], entry["piece_set_id"]): entry["pieces"]
        for entry in python["sets"]
        if not entry["case"]
    }
    compared = 0
    for entry in native_dump["sets"]:
        set_id = entry["piece_set_id"]
        if entry["board"] or set_id.startswith("lookup:"):
            continue
        if set_id in NATIVE_ONLY_SETS:
            continue
        key = (entry["dimension"], set_id)
        assert key in python_sets, f"Python does not offer native set {key}"
        assert entry["pieces"] == python_sets[key], key
        compared += 1
    assert compared >= len(tet4d_pieces.PIECE_SET_2D_OPTIONS)


def test_every_native_set_is_offered_by_python_or_listed(native_dump):
    python_ids = {
        *tet4d_pieces.PIECE_SET_2D_OPTIONS,
        *tet4d_pieces.PIECE_SET_3D_OPTIONS,
        *tet4d_pieces.PIECE_SET_4D_OPTIONS,
    }
    native_ids = {name for name, known in native_dump["known"].items() if known}
    assert native_ids - python_ids == NATIVE_ONLY_SETS
