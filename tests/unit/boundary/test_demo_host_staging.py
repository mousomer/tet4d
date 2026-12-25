"""Only a disposable copy of the game may name a hosted demonstration."""

from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "packaging/godot"))

import stage_demo_host as staging

COMMITTED = staging.CANONICAL / staging.POLICY


@pytest.fixture
def copy(tmp_path: Path) -> Path:
    target = tmp_path / staging.POLICY
    target.parent.mkdir(parents=True)
    shutil.copy(COMMITTED, target)
    return tmp_path


def test_the_committed_game_names_no_host() -> None:
    assert json.loads(COMMITTED.read_text())["api"] == {"address": "", "hosts": []}


def test_a_copy_gains_one_host_and_nothing_else(copy: Path) -> None:
    staging.allow_host(copy, "demo.example.org")
    staged = json.loads((copy / staging.POLICY).read_text())
    assert staged.pop("api") == {"address": "", "hosts": ["demo.example.org"]}
    committed = json.loads(COMMITTED.read_text())
    committed.pop("api")
    assert staged == committed


@pytest.mark.parametrize(
    "host",
    [
        "",
        "localhost",
        "http://demo.example.org",
        "https://demo.example.org",
        "demo.example.org/secret",
        "demo.example.org:8080",
        "Demo.example.org",
        "demo.example.org\n",
        "*.example.org",
    ],
)
def test_anything_but_a_bare_host_is_refused(copy: Path, host: str) -> None:
    before = (copy / staging.POLICY).read_text()
    with pytest.raises(ValueError):
        staging.allow_host(copy, host)
    assert (copy / staging.POLICY).read_text() == before


def test_the_repository_project_is_refused() -> None:
    with pytest.raises(ValueError, match="copy"):
        staging.allow_host(staging.CANONICAL, "demo.example.org")
