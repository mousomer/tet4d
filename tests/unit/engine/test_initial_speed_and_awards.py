import json
from pathlib import Path
from unittest.mock import Mock

import pytest

from tet4d.ai.playbot.controller import PlayBotController
from tet4d.engine.core.rules.locking import apply_lock_and_score
from tet4d.engine.gameplay.game2d import GameConfig
from tet4d.engine.gameplay.game_nd import GameConfigND
from tet4d.engine.gameplay.scoring_bonus import score_with_clear_bonuses
from tet4d.engine.runtime import menu_settings_state, settings_sanitize


@pytest.mark.parametrize("dimension", [2, 3, 4])
def test_initial_speed_contract(dimension):
    schema = json.loads(Path("config/schema/menu_settings.schema.json").read_text())
    fields = schema["$defs"][f"settings{dimension}d"]["allOf"][1]
    assert "speed_level" in fields["required"]
    assert fields["properties"]["speed_level"] == {
        "type": "integer",
        "minimum": 1,
        "maximum": 10,
    }

    def config(**kwargs):
        if dimension == 2:
            return GameConfig(**kwargs)
        return GameConfigND(dims=(10, 20, 6, 4)[:dimension], **kwargs)

    assert config().speed_level == 1
    for level in range(1, 11):
        assert config(speed_level=level).speed_level == level
    for invalid in [0, 11, True, 1.5, 1.0, None]:
        with pytest.raises(ValueError):
            config(speed_level=invalid)


@pytest.mark.parametrize(
    "value, expected",
    [(0, 1), (1, 1), (10, 10), (11, 10), (True, 6), (1.5, 6), (None, 6)],
)
def test_sanitized_speed(value, expected):
    defaults = menu_settings_state._default_settings_payload()
    payload = {"settings": {}}
    for mode, fields in defaults["settings"].items():
        fields.update(speed_level=6, bot_speed_level=6)
        payload["settings"][mode] = {"speed_level": value, "bot_speed_level": value}
    for candidate, level in ((payload, expected), ({}, 6)):
        settings_sanitize._sanitize_mode_settings(
            candidate, defaults, defaults=menu_settings_state._RUNTIME_DEFAULTS
        )
        for mode in ("2d", "3d", "4d"):
            fields = candidate["settings"][mode]
            assert fields["speed_level"] == fields["bot_speed_level"] == level


def test_bot_cadence():
    interval = PlayBotController.action_interval_from_speed
    assert interval(1000, 0) == interval(1000, 1) == 1150
    assert interval(1000, 11) == interval(1000, 10) == 250


@pytest.mark.parametrize(
    "points,multiplier,expected",
    [
        (15, -1, 2),
        (15, 0, 2),
        (15, 0.09, 2),
        (15, 0.1, 2),
        (5, 0.5, 2),
        (7, 0.5, 4),
        (0, 2, 0),
        (-5, 1, 0),
        (40, 1.25, 50),
    ],
)
def test_equal_awards(points, multiplier, expected):
    board = Mock()
    board.clear_planes.return_value = 0
    result = apply_lock_and_score(
        board=board,
        visible_piece_cells=[],
        color_id=1,
        gravity_axis=1,
        lock_piece_points=points,
        score_multiplier=multiplier,
    )
    assert (result.raw_points, result.awarded_points) == (points, expected)
    assert score_with_clear_bonuses(
        raw_base_points=points,
        cleared_count=0,
        board_cell_count_after_clear=1,
        score_multiplier=multiplier,
    ) == (points, expected)
    assert type(result.awarded_points) is int


@pytest.mark.parametrize(
    "cleared,remaining,expected", [(1, 2, 40), (2, 2, 180), (2, 0, 1680)]
)
def test_clear_bonus_before_multiplier(cleared, remaining, expected):
    board = Mock()
    board.clear_planes.return_value = cleared
    result = apply_lock_and_score(
        board=board,
        visible_piece_cells=[],
        color_id=1,
        gravity_axis=1,
        lock_piece_points=0,
        score_multiplier=0.5,
    )
    assert (result.raw_points, result.awarded_points) == (
        (40, 20) if cleared == 1 else (100, 50)
    )
    assert score_with_clear_bonuses(
        raw_base_points=result.raw_points,
        cleared_count=cleared,
        plane_cell_count=10,
        board_cell_count_after_clear=remaining,
        score_multiplier=0.5,
    ) == (expected, expected // 2)
