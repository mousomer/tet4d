"""Python-only debug rectangles, scaled to the board.

Moved unchanged from the engine. The 3D and 4D sets give way to Large Debug
Blocks in PR 4 of the debug-block plan, and their span rules move into config
with the debug schema in PR 1; until then the spans stay as they were.
"""

from __future__ import annotations

from collections.abc import Sequence

from ._shapes import (
    PieceShape2D,
    PieceShapeND,
    rect_cells,
    scaled_span,
    validate_dimension,
)

_DEFAULT_BOARD_2D = (10, 20)
_DEFAULT_BOARD_ND = (10, 20, 6, 4)
_DEFAULT_EXTRA_AXIS = 4


def _rect_blocks_2d(width: int, height: int) -> list[tuple[int, int]]:
    return [(cell[0], cell[1]) for cell in rect_cells((width, height))]


def get_debug_rectangles_2d(
    board_dims: tuple[int, int] | None = None,
) -> list[PieceShape2D]:
    width, height = board_dims if board_dims is not None else _DEFAULT_BOARD_2D
    width = max(1, int(width))
    height = max(1, int(height))

    long_1d = width
    half_w = max(2, width // 2)
    long_2d_w = half_w
    long_2d_h = scaled_span(height, 0.08, min_size=2, max_cap=2)
    flat_w = width
    flat_h = scaled_span(height, 0.12, min_size=2, max_cap=3)
    thick_w = half_w
    thick_h = scaled_span(height, 0.2, min_size=3, max_cap=5)

    return [
        PieceShape2D("DBG_LONG_1D", _rect_blocks_2d(long_1d, 1), 1),
        PieceShape2D("DBG_LONG_2D", _rect_blocks_2d(long_2d_w, long_2d_h), 2),
        PieceShape2D("DBG_SURFACE_FLAT", _rect_blocks_2d(flat_w, flat_h), 3),
        PieceShape2D("DBG_SURFACE_THICK", _rect_blocks_2d(thick_w, thick_h), 4),
    ]


def _debug_board_dims(ndim: int, board_dims: Sequence[int] | None) -> tuple[int, ...]:
    if board_dims is None:
        defaults = _DEFAULT_BOARD_ND
        if ndim <= len(defaults):
            return defaults[:ndim]
        return defaults + tuple(
            _DEFAULT_EXTRA_AXIS for _ in range(ndim - len(defaults))
        )
    dims = tuple(max(1, int(value)) for value in board_dims)
    if len(dims) >= ndim:
        return dims[:ndim]
    return dims + tuple(_DEFAULT_EXTRA_AXIS for _ in range(ndim - len(dims)))


def _extend_sizes(head: Sequence[int], ndim: int) -> tuple[int, ...]:
    return tuple(head) + tuple(1 for _ in range(max(0, ndim - len(head))))


def get_debug_rectangles_nd(
    ndim: int, board_dims: Sequence[int] | None = None
) -> list[PieceShapeND]:
    validate_dimension(ndim)
    dims = _debug_board_dims(ndim, board_dims)
    x_size = dims[0]
    y_size = dims[1]
    z_size = dims[2] if ndim >= 3 else 1
    w_size = dims[3] if ndim >= 4 else 1

    long_x = scaled_span(x_size, 0.65, min_size=4, max_cap=10)
    thin_y = scaled_span(y_size, 0.08, min_size=2, max_cap=2)
    thin_z = scaled_span(z_size, 0.2, min_size=2, max_cap=2)
    thin_w = scaled_span(w_size, 0.25, min_size=2, max_cap=2)

    flat_x = scaled_span(x_size, 0.6, min_size=3, max_cap=9)
    flat_z = scaled_span(z_size, 0.65, min_size=3, max_cap=5)

    thick_x = scaled_span(x_size, 0.5, min_size=3, max_cap=7)
    thick_y = scaled_span(y_size, 0.12, min_size=2, max_cap=3)
    thick_z = scaled_span(z_size, 0.5, min_size=2, max_cap=4)

    layer_x = scaled_span(x_size, 0.65, min_size=4, max_cap=10)
    layer_z = scaled_span(z_size, 0.65, min_size=3, max_cap=5)
    layer_w = scaled_span(w_size, 0.5, min_size=2, max_cap=3)

    specs: list[tuple[str, tuple[int, ...], int]] = [
        ("DBG_LONG_1D", _extend_sizes((long_x, 1), ndim), 1),
        ("DBG_LONG_2D", _extend_sizes((long_x, thin_y), ndim), 2),
    ]

    if ndim >= 3:
        specs.append(("DBG_LONG_3D", _extend_sizes((long_x, thin_y, thin_z), ndim), 3))
        specs.append(("DBG_SURFACE_FLAT", _extend_sizes((flat_x, 1, flat_z), ndim), 4))
        specs.append(
            ("DBG_SURFACE_THICK", _extend_sizes((thick_x, thick_y, thick_z), ndim), 5)
        )

    if ndim >= 4:
        specs.append(
            ("DBG_LONG_4D", _extend_sizes((long_x, thin_y, thin_z, thin_w), ndim), 6)
        )
        specs.append(
            ("DBG_LAYER_4D", _extend_sizes((layer_x, 1, layer_z, layer_w), ndim), 7)
        )

    return [
        PieceShapeND(name=name, blocks=rect_cells(size_by_axis), color_id=color_id)
        for name, size_by_axis, color_id in specs
    ]
