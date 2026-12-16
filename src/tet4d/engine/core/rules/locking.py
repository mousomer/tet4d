from __future__ import annotations

from collections.abc import Iterable
from dataclasses import dataclass

from ..model.board import BoardND
from .scoring import awarded_score, score_for_clear

Coord = tuple[int, ...]


@dataclass(frozen=True)
class LockScoreResult:
    cleared: int
    raw_points: int
    awarded_points: int


def apply_lock_and_score(
    *,
    board: BoardND,
    visible_piece_cells: Iterable[Coord],
    color_id: int,
    gravity_axis: int,
    lock_piece_points: int,
    score_multiplier: float,
) -> LockScoreResult:
    for coord in visible_piece_cells:
        board.cells[coord] = color_id

    cleared = board.clear_planes(gravity_axis)
    raw_points = int(lock_piece_points) + score_for_clear(cleared)
    awarded_points = awarded_score(raw_points, score_multiplier)
    return LockScoreResult(
        cleared=cleared,
        raw_points=raw_points,
        awarded_points=awarded_points,
    )


__all__ = ["LockScoreResult", "apply_lock_and_score"]
