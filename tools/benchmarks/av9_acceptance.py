"""Fixture-owned AV9 case generation and fail-closed first-slice evidence checks."""

from __future__ import annotations

import math
from itertools import product


def cases(protocol: dict, lifecycle: dict) -> list[dict]:
    result = []
    for group in protocol["groups"]:
        windows = (
            range(len(protocol["window_sizes"]))
            if group["windows"] == "all"
            else group["windows"]
        )
        profiles = (
            protocol["profiles"] if group["profiles"] == "all" else group["profiles"]
        )
        for dimension, layout, window, profile, access, boundary in product(
            lifecycle["dimensions"],
            protocol["layouts"],
            windows,
            profiles,
            group["accessibility"],
            group["boundary_modes"],
        ):
            width, height = protocol["window_sizes"][window]
            result.append(
                {
                    "id": f"{dimension}d_{layout}_{width}x{height}_{profile}_{access}_{boundary}",
                    "dimension": dimension,
                    "board_shape": lifecycle["shapes"][str(dimension)],
                    "trace": {
                        "commands": [
                            lifecycle["nd_aliases"].get(command, command)
                            if dimension != 2
                            else command
                            for command in lifecycle["commands"]
                        ],
                        "terminal_command": lifecycle["terminal_command"],
                        "terminal_attempt_limit": lifecycle["terminal_attempt_limit"],
                        "post_terminal_commands": lifecycle["post_terminal_commands"],
                    },
                    "layout": layout,
                    "window": [width, height],
                    "settings": {
                        "display.cockpit_layout": layout,
                        "accessibility.high_contrast": access == "high_contrast",
                        "accessibility.reduced_motion": access == "reduced_motion",
                        "endgame.boundary_mode": boundary,
                        "interface.show_onboarding": profile == "fresh",
                        "audio.mute": False,
                    },
                    "profile": profile,
                    "accessibility": access,
                    "boundary_mode": boundary,
                }
            )
    if not result or len({case["id"] for case in result}) != len(result):
        raise ValueError("AV9 protocol must declare nonempty unique contexts")
    return result


def _validate_trace(phase: dict, case: dict) -> None:
    trace = case["trace"]
    commands = phase["commands"]
    count, post = len(trace["commands"]), len(trace["post_terminal_commands"])
    terminal = commands[count:-post] if post else commands[count:]
    if (
        commands[:count] != trace["commands"]
        or (post and commands[-post:] != trace["post_terminal_commands"])
        or not 1 <= len(terminal) <= trace["terminal_attempt_limit"]
        or any(command != trace["terminal_command"] for command in terminal)
    ):
        raise ValueError("Missing or altered command trace")
    if (
        len(phase["hashes"]) != len(commands) + 1
        or any(not isinstance(value, str) or not value for value in phase["hashes"])
        or phase["terminal"] is not True
    ):
        raise ValueError("Missing command hashes or native terminal state")


def _validate_resources(phase: dict) -> None:
    if not 0 <= phase["peak_audio_players"] <= phase["audio_player_limit"]:
        raise ValueError("Audio pool exceeded configured bound")
    if (
        any(phase["after_reset"].values())
        or phase["nodes_after"] != phase["nodes_before"]
    ):
        raise ValueError("Stale field, batches, overlay, voices or nodes after cleanup")


def _validate_motion(phase: dict, case: dict) -> None:
    initial = phase["initial_cells"]
    if (
        initial != phase["repeat_initial_cells"]
        or len(initial) != phase["initial_release_cells"]
    ):
        raise ValueError("Terminal initialization is not reproducible")
    final = phase["final_cells"]
    if initial and final and initial == final:
        raise ValueError("Animated field did not advance")
    if case["boundary_mode"] == "confined" and len(final) != len(initial):
        raise ValueError("Confined field lost identities")
    if not {cell["id"] for cell in final} <= {cell["id"] for cell in initial}:
        raise ValueError("Released source identity changed")
    for cells in [initial, final]:
        if len({cell["id"] for cell in cells}) != len(cells):
            raise ValueError("Duplicate physical cell identity")
        for cell in cells:
            _validate_cell(cell, case, phase["board_shape"])


def _validate_cell(cell: dict, case: dict, shape: list) -> None:
    for field in ["position", "velocity"]:
        vector = cell[field]
        if len(vector) != case["dimension"] or any(
            isinstance(x, bool)
            or not isinstance(x, (int, float))
            or not math.isfinite(x)
            for x in vector
        ):
            raise ValueError("Invalid physical coordinate")
    if case["boundary_mode"] == "confined" and (
        cell["escaping"]
        or any(
            not 0 <= x <= extent - 1
            for x, extent in zip(cell["position"], shape, strict=True)
        )
    ):
        raise ValueError("Confined cell left the physical board")
    if case["boundary_mode"] == "escape" and not cell["escaping"]:
        raise ValueError("Escape mode retained a confined cell")


def _validate_phase(phase: dict, case: dict, protocol: dict, enabled: bool) -> int:
    _validate_trace(phase, case)
    if phase.get("profile_isolated") is not True or phase["fresh_before_boot"] != (
        case["profile"] == "fresh"
    ):
        raise ValueError("Incorrect profile isolation or initial persistence state")
    if phase["board_shape"] != case["board_shape"]:
        raise ValueError("Unexpected physical board shape")
    if phase["window"] != case["window"] or phase["loaded_values"] != case["settings"]:
        raise ValueError("Window or persisted/applied profile does not match")
    ids = [event["identity"] for event in phase["events"]]
    if len(ids) != len(set(ids)):
        raise ValueError("Duplicate feedback event identity")
    terminals = sum(event["kind"] == "game_over" for event in phase["events"])
    if terminals != int(enabled) or (not enabled and phase["events"]):
        raise ValueError(
            "Wrong terminal delivery or disabled provider emitted feedback"
        )
    expected_release = (
        phase["source_cells"]
        if enabled and case["accessibility"] != "reduced_motion"
        else 0
    )
    if phase["source_cells"] <= 0 or phase["initial_release_cells"] != expected_release:
        raise ValueError(
            "Missing terminal source identities or wrong static/release state"
        )
    intervals = phase["frame_ms"]
    valid = all(
        not isinstance(x, bool)
        and isinstance(x, (int, float))
        and math.isfinite(x)
        and x > 0
        for x in intervals
    )
    if (
        not valid
        or len(intervals) < protocol["sample_frames"]
        or sum(intervals) < protocol["sample_seconds"] * 1000
    ):
        raise ValueError("Nonfinite or insufficient frame sampling")
    _validate_resources(phase)
    _validate_motion(phase, case)
    return len(intervals)


def validate(
    rows: list[dict], expected: list[dict], protocol: dict, rendered: bool
) -> dict:
    """Validate requested coverage; timing never establishes visual/device approval."""
    expected_by_id = {case["id"]: case for case in expected}
    if len(rows) != len(expected) or {row["case"]["id"] for row in rows} != set(
        expected_by_id
    ):
        raise ValueError("Missing, duplicate or unexpected AV9 context")
    samples = []
    for row in rows:
        case = expected_by_id[row["case"]["id"]]
        if (
            row["case"] != case
            or row.get("failures")
            or row.get("rendered") is not rendered
            or row["requested_values"] != case["settings"]
        ):
            raise ValueError(
                "Context, runtime or assertions do not match requested evidence"
            )
        off, on = row["effects_off"], row["effects_on"]
        if not off["hashes"] or off["hashes"] != on["hashes"]:
            raise ValueError("Effects changed native hashes or command coverage")
        samples.extend(
            [
                _validate_phase(off, case, protocol, False),
                _validate_phase(on, case, protocol, True),
            ]
        )
    return {
        "status": "requested_slice_passed",
        "contexts": len(rows),
        "effect_runs": len(rows) * 2,
        "rendered": rendered,
        "minimum_samples": min(samples),
        "uncovered": protocol["uncovered"],
        "av9_complete": False,
        "boundary": "Synthetic small AV0 lifecycle fixtures; no maximum-load, human or platform acceptance. Headless intervals are not rendered performance.",
    }
