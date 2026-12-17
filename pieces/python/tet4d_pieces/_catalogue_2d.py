"""The 2D piece sets: classic tetrominoes, random cells and debug rectangles."""

from __future__ import annotations

import random

from ._config import generators
from ._debug_rectangles import get_debug_rectangles_2d
from ._random import random_bag
from ._shapes import PieceShape2D

PIECE_SET_2D_CLASSIC = "classic"
PIECE_SET_2D_RANDOM = "random_cells_2d"
PIECE_SET_2D_DEBUG = "debug_rectangles_2d"
PIECE_SET_2D_OPTIONS = (
    PIECE_SET_2D_CLASSIC,
    PIECE_SET_2D_RANDOM,
    PIECE_SET_2D_DEBUG,
)
_RANDOM_2D = generators().random_params(2)
DEFAULT_RANDOM_CELL_COUNT_2D = _RANDOM_2D.cell_count
DEFAULT_RANDOM_BAG_SIZE_2D = _RANDOM_2D.bag_size
_RANDOM_NAME_PREFIX_2D = "R2"


def get_standard_tetrominoes() -> list[PieceShape2D]:
    """The classic 7 tetrominoes as local occupied-cell offsets.

    Some offsets are negative: a piece may sit partly above the board's top.
    PR 1 of the debug-block plan moves this table into ``piece_sets.json``.
    """
    return [
        PieceShape2D("I", [(-1, 0), (0, 0), (1, 0), (2, 0)], 1),
        PieceShape2D("O", [(0, 0), (1, 0), (0, 1), (1, 1)], 2),
        PieceShape2D("T", [(-1, 0), (0, 0), (1, 0), (0, 1)], 3),
        PieceShape2D("S", [(0, 0), (1, 0), (-1, 1), (0, 1)], 4),
        PieceShape2D("Z", [(-1, 0), (0, 0), (0, 1), (1, 1)], 5),
        PieceShape2D("J", [(-1, 0), (-1, 1), (0, 0), (1, 0)], 6),
        PieceShape2D("L", [(-1, 0), (0, 0), (1, 0), (1, 1)], 7),
    ]


def normalize_piece_set_2d(piece_set: str | None) -> str:
    if piece_set is None:
        return PIECE_SET_2D_CLASSIC
    if piece_set in PIECE_SET_2D_OPTIONS:
        return piece_set
    raise ValueError(f"unsupported 2D piece set: {piece_set}")


def piece_set_2d_label(piece_set: str) -> str:
    if piece_set == PIECE_SET_2D_RANDOM:
        return "Random Cells"
    if piece_set == PIECE_SET_2D_DEBUG:
        return "Debug Rectangles"
    return "Classic Tetrominoes"


def get_random_pieces_2d(
    rng: random.Random,
    cell_count: int = DEFAULT_RANDOM_CELL_COUNT_2D,
    bag_size: int = DEFAULT_RANDOM_BAG_SIZE_2D,
) -> list[PieceShape2D]:
    bag = random_bag(
        2,
        rng,
        cell_count=cell_count,
        bag_size=bag_size,
        name_prefix=_RANDOM_NAME_PREFIX_2D,
    )
    return [
        PieceShape2D(name, [(cell[0], cell[1]) for cell in cells], color_id)
        for name, cells, color_id in bag
    ]


def get_piece_bag_2d(
    piece_set: str | None = None,
    *,
    rng: random.Random | None = None,
    random_cell_count: int = DEFAULT_RANDOM_CELL_COUNT_2D,
    bag_size: int = DEFAULT_RANDOM_BAG_SIZE_2D,
    board_dims: tuple[int, int] | None = None,
) -> list[PieceShape2D]:
    selected = normalize_piece_set_2d(piece_set)
    if selected == PIECE_SET_2D_CLASSIC:
        return get_standard_tetrominoes()
    if selected == PIECE_SET_2D_DEBUG:
        return get_debug_rectangles_2d(board_dims=board_dims)
    active_rng = rng if rng is not None else random.Random()
    return get_random_pieces_2d(
        active_rng,
        cell_count=random_cell_count,
        bag_size=bag_size,
    )
