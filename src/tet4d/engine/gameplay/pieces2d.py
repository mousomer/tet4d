"""2D pieces: the falling piece, plus the piece module's 2D sets.

Piece definitions and building live in the piece module (``pieces/``); this
module re-exports them for existing importers and keeps the runtime
``ActivePiece2D``.
"""

from __future__ import annotations

from dataclasses import dataclass

from ..core.piece_transform import (
    rotate_blocks_2d,
    rotate_point_2d,  # noqa: F401
)
from .piece_module import (  # noqa: F401 - re-exported piece-module API
    DEFAULT_RANDOM_BAG_SIZE_2D,
    DEFAULT_RANDOM_CELL_COUNT_2D,
    PIECE_SET_2D_CLASSIC,
    PIECE_SET_2D_DEBUG,
    PIECE_SET_2D_OPTIONS,
    PIECE_SET_2D_RANDOM,
    PieceShape2D,
    RelCoord2D,
    get_debug_rectangles_2d,
    get_piece_bag_2d,
    get_random_pieces_2d,
    get_standard_tetrominoes,
    normalize_piece_set_2d,
    piece_set_2d_label,
)


@dataclass
class ActivePiece2D:
    """
    A falling tetromino in 2D. Position is the piece origin on the board.
    """

    shape: PieceShape2D
    pos: tuple[int, int]  # (x, y) of the piece origin on board
    rotation: int = 0  # signed quarter-turn count in the canonical x/y plane

    def cells(self) -> list[tuple[int, int]]:
        """
        List of absolute board cells currently occupied by this piece.
        """
        px, py = self.pos
        result: list[tuple[int, int]] = []
        for rx, ry in rotate_blocks_2d(self.shape.blocks, self.rotation):
            result.append((px + rx, py + ry))
        return result

    def moved(self, dx: int, dy: int) -> ActivePiece2D:
        return ActivePiece2D(
            self.shape, (self.pos[0] + dx, self.pos[1] + dy), self.rotation
        )

    def rotated(self, delta_steps: int) -> ActivePiece2D:
        return ActivePiece2D(self.shape, self.pos, (self.rotation + delta_steps) % 4)
