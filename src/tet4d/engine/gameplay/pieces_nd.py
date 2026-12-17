"""ND pieces: the falling piece, plus the piece module's 3D and 4D sets.

Piece definitions and building live in the piece module (``pieces/``); this
module re-exports them for existing importers and keeps the runtime
``ActivePieceND``.
"""

from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass

from ..core.model import Coord
from ..core.piece_transform import (
    rotate_blocks_nd,
    rotate_point_nd,  # noqa: F401
)
from .piece_module import (  # noqa: F401 - re-exported piece-module API
    DEFAULT_RANDOM_BAG_SIZE_ND,
    DEFAULT_RANDOM_CELL_COUNT_3D,
    DEFAULT_RANDOM_CELL_COUNT_4D,
    PIECE_SET_3D_DEBUG,
    PIECE_SET_3D_EMBED_2D,
    PIECE_SET_3D_OPTIONS,
    PIECE_SET_3D_RANDOM,
    PIECE_SET_3D_STANDARD,
    PIECE_SET_4D_DEBUG,
    PIECE_SET_4D_EIGHT,
    PIECE_SET_4D_EMBED_2D,
    PIECE_SET_4D_EMBED_3D,
    PIECE_SET_4D_OPTIONS,
    PIECE_SET_4D_RANDOM,
    PIECE_SET_4D_SEVEN,
    PIECE_SET_4D_SIX,
    PIECE_SET_4D_STANDARD,
    PieceSetFactoryND,
    PieceShapeND,
    RelCoordND,
    get_debug_rectangles_nd,
    get_piece_shapes_nd,
    get_standard_pieces_nd,
    lift_2d_blocks_to_nd,
    normalize_piece_set_4d,
    normalize_piece_set_for_dimension,
    piece_set_label,
    piece_set_options_for_dimension,
)

_MIN_DIMENSION = 2


def _validate_ndim(ndim: int) -> None:
    if ndim < _MIN_DIMENSION:
        raise ValueError("ndim must be >= 2")


@dataclass(frozen=True)
class ActivePieceND:
    """
    A falling ND piece.
    Position is the piece origin in board space.
    rel_blocks contains oriented local occupied-cell offsets from that origin.
    last_rotation_plane tracks the rotation axes used in the most recent rotation,
    for smooth animation purposes.
    """

    shape: PieceShapeND
    pos: Coord
    rel_blocks: tuple[RelCoordND, ...]
    last_rotation_plane: tuple[int, int] | None = None
    last_rotation_steps: int = 0

    def __post_init__(self) -> None:
        ndim = len(self.pos)
        _validate_ndim(ndim)
        if not self.rel_blocks:
            raise ValueError("piece must have at least one block")
        for block in self.rel_blocks:
            if len(block) != ndim:
                raise ValueError("block dimension does not match piece position")

    @classmethod
    def from_shape(cls, shape: PieceShapeND, pos: Coord) -> ActivePieceND:
        if not shape.blocks:
            raise ValueError("shape has no blocks")
        if len(shape.blocks[0]) != len(pos):
            raise ValueError("shape dimension does not match position dimension")
        return cls(shape=shape, pos=pos, rel_blocks=shape.blocks)

    def cells(self) -> list[Coord]:
        result: list[Coord] = []
        for block in self.rel_blocks:
            result.append(tuple(p + b for p, b in zip(self.pos, block)))
        return result

    def moved(self, delta: Sequence[int]) -> ActivePieceND:
        if len(delta) != len(self.pos):
            raise ValueError("delta dimension mismatch")
        new_pos = tuple(p + d for p, d in zip(self.pos, delta))
        return ActivePieceND(
            shape=self.shape,
            pos=new_pos,
            rel_blocks=self.rel_blocks,
            last_rotation_plane=self.last_rotation_plane,
            last_rotation_steps=self.last_rotation_steps,
        )

    def rotated(self, axis_a: int, axis_b: int, delta_steps: int) -> ActivePieceND:
        new_blocks = rotate_blocks_nd(
            self.rel_blocks,
            axis_a=axis_a,
            axis_b=axis_b,
            quarter_turns=delta_steps,
        )
        return ActivePieceND(
            shape=self.shape,
            pos=self.pos,
            rel_blocks=new_blocks,
            last_rotation_plane=(axis_a, axis_b),
            last_rotation_steps=delta_steps,
        )
