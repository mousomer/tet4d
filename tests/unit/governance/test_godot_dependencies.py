from graphlib import TopologicalSorter
from pathlib import Path

import pytest

from scripts.godot_dependencies import PROJECT, references


def test_new_replay_edges_are_visible(tmp_path: Path) -> None:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    target = "scripts/playback.gd"
    (tmp_path / target).write_text("class_name Playback\n")
    live = scripts / "live.gd"
    live.write_text('# Playback.new()\nvar msg = "Playback"\n"""\nPlayback\n"""\n')
    assert list(references(tmp_path)) == []
    live.write_text(
        "var state = Playback.new()\n"
        "var a = preload('res://scripts/playback.gd')\n"
        'var b = ResourceLoader.load("res://scripts/playback.gd")\n'
        'var c = load("res://scripts/" + path)\n'
    )
    for folder, suffix in (("scenes", "tscn"), ("themes", "tres")):
        (tmp_path / folder).mkdir()
        (tmp_path / folder / f"live.{suffix}").write_text(
            f'\n[ext_resource type="Script" path="res://{target}" id="1"]\n'
        )
    assert list(references(tmp_path)) == [
        ("scripts/live.gd", 1, "class", target),
        ("scripts/live.gd", 2, "preload", target),
        ("scripts/live.gd", 3, "load", target),
        ("scripts/live.gd", 4, "unresolved", "?"),
        ("scenes/live.tscn", 2, "resource", target),
        ("themes/live.tres", 2, "resource", target),
    ]


def test_conflicting_global_names_are_not_silently_resolved(tmp_path: Path) -> None:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    for name in ("first.gd", "second.gd"):
        (scripts / name).write_text("class_name Playback\n")
    with pytest.raises(ValueError, match="Ambiguous class Playback"):
        list(references(tmp_path))


def test_global_dispatch_and_helper_back_edge(tmp_path: Path) -> None:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    (scripts / "dispatch.gd").write_text(
        "class_name Dispatch\nstatic func run(): Detail.extract()\n"
    )
    detail = scripts / "detail.gd"
    detail.write_text("class_name Detail\nstatic func extract(): pass\n")
    forward = ("scripts/dispatch.gd", 2, "class", "scripts/detail.gd")
    assert list(references(tmp_path)) == [forward]
    detail.write_text("class_name Detail\nstatic func extract(): Dispatch.helper()\n")
    assert set(references(tmp_path)) == {
        forward,
        ("scripts/detail.gd", 2, "class", "scripts/dispatch.gd"),
    }


def _production_edges() -> dict[str, set[str]]:
    edges: dict[str, set[str]] = {}
    for source, _, mechanism, target in references(PROJECT):
        if mechanism != "unresolved":
            edges.setdefault(source, set()).add(target)
    return edges


def _reachable(edges: dict[str, set[str]], start: str) -> set[str]:
    pending = [start]
    seen: set[str] = set()
    while pending:
        current = pending.pop()
        if current not in seen:
            seen.add(current)
            pending.extend(edges.get(current, ()))
    return seen


def test_trace_extractors_have_acyclic_dependencies() -> None:
    edges = _production_edges()
    dispatcher = "scripts/traces/trace_snapshot_extractor.gd"
    families = {
        f"scripts/traces/{family}_snapshot_extractor.gd"
        for family in ("topology", "gameplay", "endgame")
    }
    assert families <= edges[dispatcher]
    # Include indirect dependencies outside scripts/traces as well.
    reachable = _reachable(edges, dispatcher)
    TopologicalSorter({node: edges.get(node, set()) for node in reachable}).prepare()


def test_only_designer_and_replay_reach_authoring_scripts() -> None:
    edges = _production_edges()

    game = "scenes/game_bootstrap.tscn"
    designer = "scenes/designer_bootstrap.tscn"
    editors = {
        "scripts/ui/presentation_designer.gd",
        "scripts/ui/design_laboratory_panel.gd",
    }
    editors.update(
        path.relative_to(PROJECT).as_posix()
        for path in (PROJECT / "scripts/design_lab").rglob("*.gd")
    )
    editors.update(
        {
            "scripts/platform/design_platform_profile.gd",
            "scripts/ui/designer_panel_frame.gd",
            "scripts/ui/designer_panel_session.gd",
        }
    )
    assert game in edges[designer]
    playback = {
        "scripts/app/replay_viewer_app.gd",
        "scripts/app/trace_playback_state.gd",
        "scripts/ui/replay_viewer_hud.gd",
        "scripts/ui/case_browser.gd",
        "scripts/bundle/bundle_loader.gd",
        *(
            path.relative_to(PROJECT).as_posix()
            for path in (PROJECT / "scripts/traces").rglob("*.gd")
        ),
    }
    assert (
        "scripts/app/replay_viewer_app.gd"
        in edges["scripts/design_lab/designer_app.gd"]
    )
    assert (
        "scripts/ui/replay_viewer_hud.gd" in edges["scripts/design_lab/designer_hud.gd"]
    )
    assert "scripts/design_lab/designer_hud.gd" in edges[designer]
    game_paths = _reachable(edges, game)
    assert "scripts/ui/replay_hud.gd" in game_paths
    assert "scripts/ui/diagnostics_panel.gd" in game_paths
    assert "scripts/bundle/runtime_config.gd" in game_paths
    assert game_paths.isdisjoint(editors | playback), game_paths & (editors | playback)
    assert playback <= _reachable(edges, designer)
    assert playback <= _reachable(edges, "scenes/trace_replay.tscn")
    assert game_paths | editors <= _reachable(edges, designer)
    assert editors <= _reachable(edges, "scenes/trace_replay.tscn")


def test_quoted_inheritance(tmp_path: Path) -> None:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    child = scripts / "child.gd"
    for base in ("res://scripts/base.gd", "./base.gd"):
        child.write_text(f'# extends "ignored.gd"\nextends "{base}"\n')
        assert list(references(tmp_path)) == [
            ("scripts/child.gd", 2, "extends", "scripts/base.gd")
        ]
