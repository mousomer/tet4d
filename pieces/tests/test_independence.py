"""The module stays independent, and the rest of the repository uses its API only.

1. The Python package imports only the standard library and itself.
2. The C++ library includes only standard headers and its own.
3. Code outside ``pieces/`` imports ``tet4d_pieces`` and includes
   ``tet4d_pieces/catalogue.hpp`` only: never a private submodule or header.
4. No product source outside ``pieces/`` keeps its own copy of a piece set, and
   the old config files are gone.
"""

from __future__ import annotations

import ast
import json
import re
import sys
from pathlib import Path

MODULE_ROOT = Path(__file__).resolve().parents[1]
REPO_ROOT = MODULE_ROOT.parent
PACKAGE = "tet4d_pieces"
PUBLIC_HEADER = "tet4d_pieces/catalogue.hpp"
CPP_SUFFIXES = {".cpp", ".hpp", ".h", ".cc"}
INCLUDE_RE = re.compile(r'^\s*#\s*include\s*([<"])([^>"]+)[>"]', re.MULTILINE)
# Consumer code that may reach the module.
CONSUMER_ROOTS = ("src", "tools", "tests", "cli", "native/tet4d_core", "scripts")
# Product sources that must not carry piece-set tables of their own.
PRODUCT_SOURCES = (
    ("src", "*.py"),
    ("native/tet4d_core/src", "*.cpp"),
    ("native/tet4d_core/include", "*.hpp"),
    ("godot/Tet4D.Godot/scripts", "*.gd"),
)
# This many names from one config list in one file make a copy of the list.
COPIED_SET_THRESHOLD = 3
MIN_NAME_LENGTH = 3
RETIRED_CONFIG = (
    "config/gameplay/piece_sets_nd.json",
    "config/gameplay/debug_blocks.json",
)


def _module_python_files() -> list[Path]:
    return sorted((MODULE_ROOT / "python").rglob("*.py"))


def test_python_package_imports_only_stdlib():
    allowed = set(sys.stdlib_module_names) | {"__future__", PACKAGE}
    offenders = []
    for path in _module_python_files():
        tree = ast.parse(path.read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                names = [alias.name for alias in node.names]
            elif isinstance(node, ast.ImportFrom) and node.level == 0:
                names = [node.module or ""]
            else:
                continue
            for name in names:
                if name.split(".")[0] not in allowed:
                    offenders.append(f"{path.relative_to(REPO_ROOT)}: {name}")
    assert offenders == []


def test_cpp_library_includes_only_std_and_its_own_headers():
    offenders = []
    for path in sorted((MODULE_ROOT / "native").rglob("*")):
        if path.suffix not in CPP_SUFFIXES:
            continue
        for kind, header in INCLUDE_RE.findall(path.read_text(encoding="utf-8")):
            own = kind == '"' and header.startswith(f"{PACKAGE}/")
            standard = kind == "<" and "/" not in header and "." not in header
            if not (own or standard):
                offenders.append(f"{path.relative_to(REPO_ROOT)}: {header}")
    assert offenders == []


def _consumer_files(suffixes: set[str]) -> list[Path]:
    files = []
    for root in CONSUMER_ROOTS:
        base = REPO_ROOT / root
        if base.exists():
            files.extend(
                path
                for path in base.rglob("*")
                if path.suffix in suffixes and "third_party" not in path.parts
            )
    return sorted(files)


def test_python_consumers_use_the_public_package_only():
    offenders = []
    for path in _consumer_files({".py"}):
        tree = ast.parse(path.read_text(encoding="utf-8"))
        for node in ast.walk(tree):
            names = []
            if isinstance(node, ast.Import):
                names = [alias.name for alias in node.names]
            elif isinstance(node, ast.ImportFrom) and node.level == 0:
                names = [node.module or ""]
            for name in names:
                if name.startswith(f"{PACKAGE}."):
                    offenders.append(f"{path.relative_to(REPO_ROOT)}: {name}")
    assert offenders == []


def test_cpp_consumers_include_the_public_header_only():
    offenders = []
    for path in _consumer_files(CPP_SUFFIXES):
        for _kind, header in INCLUDE_RE.findall(path.read_text(encoding="utf-8")):
            if header.startswith(f"{PACKAGE}/") and header != PUBLIC_HEADER:
                offenders.append(f"{path.relative_to(REPO_ROOT)}: {header}")
    assert offenders == []


def _config_name_lists() -> dict[str, set[str]]:
    config = MODULE_ROOT / "config"
    piece_sets = json.loads((config / "piece_sets.json").read_text(encoding="utf-8"))
    debug = json.loads((config / "debug_blocks.json").read_text(encoding="utf-8"))
    lists = {
        key: {record["name"] for record in records}
        for key, records in piece_sets.items()
        if isinstance(records, list)
    }
    lists["debug_blocks"] = {record["name"] for record in debug["pieces"]}
    return {
        key: {name for name in names if len(name) >= MIN_NAME_LENGTH}
        for key, names in lists.items()
    }


def test_no_product_source_copies_a_piece_set():
    lists = _config_name_lists()
    offenders = []
    for root, pattern in PRODUCT_SOURCES:
        for path in sorted((REPO_ROOT / root).rglob(pattern)):
            text = path.read_text(encoding="utf-8")
            literals = set(re.findall(r'"([A-Za-z0-9_]+)"', text))
            for key, names in lists.items():
                found = names & literals
                if len(found) >= COPIED_SET_THRESHOLD:
                    rel = path.relative_to(REPO_ROOT)
                    offenders.append(f"{rel}: {key} {sorted(found)}")
    assert offenders == []


def test_retired_config_paths_are_gone():
    assert [rel for rel in RETIRED_CONFIG if (REPO_ROOT / rel).exists()] == []
