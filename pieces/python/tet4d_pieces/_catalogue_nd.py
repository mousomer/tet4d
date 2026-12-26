"""The 3D and 4D piece sets and the catalogue functions that select them."""

from __future__ import annotations

import random
from collections.abc import Callable, Sequence

from ._catalogue_2d import get_standard_tetrominoes
from ._config import ShapeRecord, generators, piece_sets
from ._debug_rectangles import get_debug_rectangles_nd
from ._random import random_bag
from ._shapes import (
    PieceShapeND,
    embed_cells,
    lift_2d_blocks_to_nd,
    validate_dimension,
)

PIECE_SET_3D_STANDARD = "native_3d"
PIECE_SET_3D_EMBED_2D = "embedded_2d"
PIECE_SET_3D_RANDOM = "random_cells_3d"
PIECE_SET_3D_DEBUG = "debug_rectangles_3d"
PIECE_SET_3D_OPTIONS = (
    PIECE_SET_3D_STANDARD,
    PIECE_SET_3D_EMBED_2D,
    PIECE_SET_3D_RANDOM,
    PIECE_SET_3D_DEBUG,
)

PIECE_SET_4D_STANDARD = "standard_4d_5"
PIECE_SET_4D_SIX = "standard_4d_6"
PIECE_SET_4D_SEVEN = "standard_4d_7"
PIECE_SET_4D_EIGHT = "standard_4d_8"
PIECE_SET_4D_EMBED_3D = "embedded_3d"
PIECE_SET_4D_EMBED_2D = "embedded_2d"
PIECE_SET_4D_RANDOM = "random_cells_4d"
PIECE_SET_4D_DEBUG = "debug_rectangles_4d"
PIECE_SET_4D_BALANCED = "balanced_4d"
PIECE_SET_4D_FIVE_CELL = "five_cell_4d"
PIECE_SET_4D_OPTIONS = (
    PIECE_SET_4D_STANDARD,
    PIECE_SET_4D_SIX,
    PIECE_SET_4D_SEVEN,
    PIECE_SET_4D_EIGHT,
    PIECE_SET_4D_EMBED_3D,
    PIECE_SET_4D_EMBED_2D,
    PIECE_SET_4D_RANDOM,
    PIECE_SET_4D_DEBUG,
    PIECE_SET_4D_BALANCED,
    PIECE_SET_4D_FIVE_CELL,
)

DEFAULT_RANDOM_CELL_COUNT_3D = generators().random_params(3).cell_count
DEFAULT_RANDOM_CELL_COUNT_4D = generators().random_params(4).cell_count
DEFAULT_RANDOM_BAG_SIZE_ND = generators().random_params(3).bag_size

_PIECE_SET_OPTIONS_BY_DIM = {
    3: PIECE_SET_3D_OPTIONS,
    4: PIECE_SET_4D_OPTIONS,
}
_HIGHEST_SET_DIMENSION = 4
_EMBEDDED_2D_SUFFIX = "_E2"

# Config shape lists behind each set that is read from piece_sets.json.
_SHAPE_LIST_BY_SET = {
    PIECE_SET_3D_STANDARD: "pieces_3d",
    PIECE_SET_4D_EMBED_3D: "pieces_3d",
    PIECE_SET_4D_STANDARD: "pieces_4d_5",
    PIECE_SET_4D_SIX: "pieces_4d_6",
    PIECE_SET_4D_SEVEN: "pieces_4d_7",
    PIECE_SET_4D_EIGHT: "pieces_4d_8",
    PIECE_SET_4D_BALANCED: "pieces_4d_balanced",
    PIECE_SET_4D_FIVE_CELL: "pieces_4d_five_cell",
}

PieceSetFactoryND = Callable[
    [int, random.Random | None, int | None, Sequence[int] | None],
    list[PieceShapeND],
]


def piece_set_options_for_dimension(ndim: int) -> tuple[str, ...]:
    validate_dimension(ndim)
    dim_key = min(_HIGHEST_SET_DIMENSION, ndim)
    if dim_key in _PIECE_SET_OPTIONS_BY_DIM:
        return _PIECE_SET_OPTIONS_BY_DIM[dim_key]
    # Kept for generic callers; ND gameplay currently starts at 3D.
    return (PIECE_SET_3D_EMBED_2D,)


def piece_set_label(piece_set_id: str) -> str:
    labels = {
        PIECE_SET_3D_STANDARD: "True 3D",
        PIECE_SET_3D_EMBED_2D: "Embedded 2D",
        PIECE_SET_3D_RANDOM: "Random Cells 3D",
        PIECE_SET_3D_DEBUG: "Debug Rectangles 3D",
        PIECE_SET_4D_STANDARD: "True 4D (5-cell)",
        PIECE_SET_4D_SIX: "True 4D (6-cell)",
        PIECE_SET_4D_SEVEN: "True 4D (7-cell)",
        PIECE_SET_4D_EIGHT: "True 4D (8-cell)",
        PIECE_SET_4D_EMBED_3D: "Embedded 3D",
        PIECE_SET_4D_EMBED_2D: "Embedded 2D",
        PIECE_SET_4D_RANDOM: "Random Cells 4D",
        PIECE_SET_4D_DEBUG: "Debug Rectangles 4D",
        PIECE_SET_4D_BALANCED: "Balanced 4D",
        PIECE_SET_4D_FIVE_CELL: "Five-cell 4D",
    }
    return labels.get(piece_set_id, piece_set_id)


def normalize_piece_set_4d(piece_set_4d: str | None) -> str:
    if piece_set_4d is None:
        return PIECE_SET_4D_STANDARD
    if piece_set_4d in PIECE_SET_4D_OPTIONS:
        return piece_set_4d
    raise ValueError(f"unsupported 4D piece set: {piece_set_4d}")


def normalize_piece_set_for_dimension(ndim: int, piece_set_id: str | None) -> str:
    options = piece_set_options_for_dimension(ndim)
    if piece_set_id is None:
        if ndim == 3:
            return PIECE_SET_3D_STANDARD
        if ndim >= 4:
            return PIECE_SET_4D_STANDARD
        return options[0]
    if piece_set_id in options:
        return piece_set_id
    raise ValueError(f"unsupported piece set for {ndim}D: {piece_set_id}")


def _records_to_nd(records: Sequence[ShapeRecord], ndim: int) -> list[PieceShapeND]:
    return [
        PieceShapeND(
            name=record.name,
            blocks=embed_cells(record.cells, ndim),
            color_id=record.color_id,
        )
        for record in records
    ]


def _embedded_2d_shapes_nd(ndim: int) -> list[PieceShapeND]:
    return [
        PieceShapeND(
            name=f"{shape.name}{_EMBEDDED_2D_SUFFIX}",
            blocks=lift_2d_blocks_to_nd(shape.blocks, ndim),
            color_id=shape.color_id,
        )
        for shape in get_standard_tetrominoes()
    ]


def _config_set_factory(set_id: str) -> PieceSetFactoryND:
    list_key = _SHAPE_LIST_BY_SET[set_id]

    def factory(
        ndim: int,
        _rng: random.Random | None,
        _random_cell_count: int | None,
        _board_dims: Sequence[int] | None,
    ) -> list[PieceShapeND]:
        return _records_to_nd(piece_sets()[list_key], ndim)

    return factory


def _embedded_2d_piece_set(
    ndim: int,
    _rng: random.Random | None,
    _random_cell_count: int | None,
    _board_dims: Sequence[int] | None,
) -> list[PieceShapeND]:
    return _embedded_2d_shapes_nd(ndim)


def _debug_piece_set(
    ndim: int,
    _rng: random.Random | None,
    _random_cell_count: int | None,
    board_dims: Sequence[int] | None,
) -> list[PieceShapeND]:
    return get_debug_rectangles_nd(ndim, board_dims=board_dims)


def _random_set_factory(set_dimension: int) -> PieceSetFactoryND:
    default_cell_count = generators().random_params(set_dimension).cell_count
    name_prefix = f"R{set_dimension}"

    def factory(
        ndim: int,
        rng: random.Random | None,
        random_cell_count: int | None,
        _board_dims: Sequence[int] | None,
    ) -> list[PieceShapeND]:
        active_rng = rng if rng is not None else random.Random()
        count = default_cell_count if random_cell_count is None else random_cell_count
        bag = random_bag(
            ndim,
            active_rng,
            cell_count=max(1, count),
            bag_size=generators().random_params(ndim).bag_size,
            name_prefix=name_prefix,
        )
        return [
            PieceShapeND(name=name, blocks=cells, color_id=color_id)
            for name, cells, color_id in bag
        ]

    return factory


_PIECE_SET_FACTORIES_3D: dict[str, PieceSetFactoryND] = {
    PIECE_SET_3D_STANDARD: _config_set_factory(PIECE_SET_3D_STANDARD),
    PIECE_SET_3D_EMBED_2D: _embedded_2d_piece_set,
    PIECE_SET_3D_RANDOM: _random_set_factory(3),
    PIECE_SET_3D_DEBUG: _debug_piece_set,
}

_PIECE_SET_FACTORIES_4D: dict[str, PieceSetFactoryND] = {
    PIECE_SET_4D_STANDARD: _config_set_factory(PIECE_SET_4D_STANDARD),
    PIECE_SET_4D_SIX: _config_set_factory(PIECE_SET_4D_SIX),
    PIECE_SET_4D_SEVEN: _config_set_factory(PIECE_SET_4D_SEVEN),
    PIECE_SET_4D_EIGHT: _config_set_factory(PIECE_SET_4D_EIGHT),
    PIECE_SET_4D_EMBED_3D: _config_set_factory(PIECE_SET_4D_EMBED_3D),
    PIECE_SET_4D_EMBED_2D: _embedded_2d_piece_set,
    PIECE_SET_4D_RANDOM: _random_set_factory(4),
    PIECE_SET_4D_DEBUG: _debug_piece_set,
    PIECE_SET_4D_BALANCED: _config_set_factory(PIECE_SET_4D_BALANCED),
    PIECE_SET_4D_FIVE_CELL: _config_set_factory(PIECE_SET_4D_FIVE_CELL),
}

_PIECE_SET_FACTORIES_BY_DIM = {
    3: _PIECE_SET_FACTORIES_3D,
    4: _PIECE_SET_FACTORIES_4D,
}


def _piece_set_factories_for_dimension(ndim: int) -> dict[str, PieceSetFactoryND]:
    factories = _PIECE_SET_FACTORIES_BY_DIM.get(min(_HIGHEST_SET_DIMENSION, ndim))
    if factories is None:
        raise ValueError(f"unsupported piece-set dimension: {ndim}")
    return factories


def get_piece_shapes_nd(
    ndim: int,
    *,
    piece_set_id: str | None = None,
    piece_set_4d: str | None = None,
    random_cell_count: int | None = None,
    rng: random.Random | None = None,
    board_dims: Sequence[int] | None = None,
) -> list[PieceShapeND]:
    validate_dimension(ndim)

    if ndim == 2:
        return _embedded_2d_shapes_nd(ndim)

    selected = piece_set_id
    if selected is None and ndim >= 4 and piece_set_4d is not None:
        selected = normalize_piece_set_4d(piece_set_4d)
    selected = normalize_piece_set_for_dimension(ndim, selected)
    factory = _piece_set_factories_for_dimension(ndim).get(selected)
    if factory is None:
        raise ValueError(f"unsupported piece set for {ndim}D: {selected}")
    return factory(ndim, rng, random_cell_count, board_dims)


def get_standard_pieces_nd(
    ndim: int, piece_set_4d: str | None = None
) -> list[PieceShapeND]:
    """Backward-compatible API.

    2D gives the classic tetrominoes, 3D the true 3D polycubes, and 4D and up
    the 4D set selected by ``piece_set_4d``.
    """
    if ndim == 2:
        return _embedded_2d_shapes_nd(2)
    if ndim == 3:
        return get_piece_shapes_nd(3, piece_set_id=PIECE_SET_3D_STANDARD)
    return get_piece_shapes_nd(
        ndim,
        piece_set_id=normalize_piece_set_4d(piece_set_4d),
    )
