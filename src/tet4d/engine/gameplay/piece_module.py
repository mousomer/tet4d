"""The engine's binding to the independent piece module, ``tet4d_pieces``.

Piece definitions, piece configuration and piece building live in ``pieces/``
(see ``pieces/README.md``). The engine reaches them only through this module,
which ``pieces2d`` and ``pieces_nd`` re-export so their importers do not change.

An installed or frozen build ships ``tet4d_pieces`` as a package. A source
checkout bound with ``PYTHONPATH=src`` has it at ``pieces/python``, so the
binding adds that folder when the package is not already importable.
"""

from __future__ import annotations

import importlib.util
import sys

from ..runtime.project_config import project_root_path

_PACKAGE = "tet4d_pieces"
_SOURCE_PACKAGE_ROOT = ("pieces", "python")


def _bind_source_checkout() -> None:
    if importlib.util.find_spec(_PACKAGE) is not None:
        return
    package_root = str(project_root_path().joinpath(*_SOURCE_PACKAGE_ROOT))
    if package_root not in sys.path:
        sys.path.append(package_root)


_bind_source_checkout()

from tet4d_pieces import (
    DEFAULT_RANDOM_BAG_SIZE_2D,
    DEFAULT_RANDOM_BAG_SIZE_ND,
    DEFAULT_RANDOM_CELL_COUNT_2D,
    DEFAULT_RANDOM_CELL_COUNT_3D,
    DEFAULT_RANDOM_CELL_COUNT_4D,
    PIECE_SET_2D_CLASSIC,
    PIECE_SET_2D_DEBUG,
    PIECE_SET_2D_OPTIONS,
    PIECE_SET_2D_RANDOM,
    PIECE_SET_3D_DEBUG,
    PIECE_SET_3D_EMBED_2D,
    PIECE_SET_3D_OPTIONS,
    PIECE_SET_3D_RANDOM,
    PIECE_SET_3D_STANDARD,
    PIECE_SET_4D_BALANCED,
    PIECE_SET_4D_DEBUG,
    PIECE_SET_4D_EIGHT,
    PIECE_SET_4D_EMBED_2D,
    PIECE_SET_4D_EMBED_3D,
    PIECE_SET_4D_FIVE_CELL,
    PIECE_SET_4D_OPTIONS,
    PIECE_SET_4D_RANDOM,
    PIECE_SET_4D_SEVEN,
    PIECE_SET_4D_SIX,
    PIECE_SET_4D_STANDARD,
    PieceSetFactoryND,
    PieceShape2D,
    PieceShapeND,
    RelCoord2D,
    RelCoordND,
    get_debug_rectangles_2d,
    get_debug_rectangles_nd,
    get_piece_bag_2d,
    get_piece_shapes_nd,
    get_random_pieces_2d,
    get_standard_pieces_nd,
    get_standard_tetrominoes,
    lift_2d_blocks_to_nd,
    normalize_piece_set_2d,
    normalize_piece_set_4d,
    normalize_piece_set_for_dimension,
    piece_set_2d_label,
    piece_set_label,
    piece_set_options_for_dimension,
)

__all__ = [
    "DEFAULT_RANDOM_BAG_SIZE_2D",
    "DEFAULT_RANDOM_BAG_SIZE_ND",
    "DEFAULT_RANDOM_CELL_COUNT_2D",
    "DEFAULT_RANDOM_CELL_COUNT_3D",
    "DEFAULT_RANDOM_CELL_COUNT_4D",
    "PIECE_SET_2D_CLASSIC",
    "PIECE_SET_2D_DEBUG",
    "PIECE_SET_2D_OPTIONS",
    "PIECE_SET_2D_RANDOM",
    "PIECE_SET_3D_DEBUG",
    "PIECE_SET_3D_EMBED_2D",
    "PIECE_SET_3D_OPTIONS",
    "PIECE_SET_3D_RANDOM",
    "PIECE_SET_3D_STANDARD",
    "PIECE_SET_4D_BALANCED",
    "PIECE_SET_4D_DEBUG",
    "PIECE_SET_4D_EIGHT",
    "PIECE_SET_4D_EMBED_2D",
    "PIECE_SET_4D_EMBED_3D",
    "PIECE_SET_4D_FIVE_CELL",
    "PIECE_SET_4D_OPTIONS",
    "PIECE_SET_4D_RANDOM",
    "PIECE_SET_4D_SEVEN",
    "PIECE_SET_4D_SIX",
    "PIECE_SET_4D_STANDARD",
    "PieceSetFactoryND",
    "PieceShape2D",
    "PieceShapeND",
    "RelCoord2D",
    "RelCoordND",
    "get_debug_rectangles_2d",
    "get_debug_rectangles_nd",
    "get_piece_bag_2d",
    "get_piece_shapes_nd",
    "get_random_pieces_2d",
    "get_standard_pieces_nd",
    "get_standard_tetrominoes",
    "lift_2d_blocks_to_nd",
    "normalize_piece_set_2d",
    "normalize_piece_set_4d",
    "normalize_piece_set_for_dimension",
    "piece_set_2d_label",
    "piece_set_label",
    "piece_set_options_for_dimension",
]
