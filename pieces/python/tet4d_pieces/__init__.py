"""tet4d_pieces: piece definitions, piece configuration and piece building.

The public API is the names below. Consumers import only from ``tet4d_pieces``
itself, never from its private submodules; ``pieces/tests`` enforces that.
"""

from __future__ import annotations

from ._catalogue_2d import (
    DEFAULT_RANDOM_BAG_SIZE_2D,
    DEFAULT_RANDOM_CELL_COUNT_2D,
    PIECE_SET_2D_CLASSIC,
    PIECE_SET_2D_DEBUG,
    PIECE_SET_2D_OPTIONS,
    PIECE_SET_2D_RANDOM,
    get_piece_bag_2d,
    get_random_pieces_2d,
    get_standard_tetrominoes,
    normalize_piece_set_2d,
    piece_set_2d_label,
)
from ._catalogue_nd import (
    DEFAULT_RANDOM_BAG_SIZE_ND,
    DEFAULT_RANDOM_CELL_COUNT_3D,
    DEFAULT_RANDOM_CELL_COUNT_4D,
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
    get_piece_shapes_nd,
    get_standard_pieces_nd,
    normalize_piece_set_4d,
    normalize_piece_set_for_dimension,
    piece_set_label,
    piece_set_options_for_dimension,
)
from ._config import PieceConfigError, config_dir, validate_config_dir
from ._debug_rectangles import get_debug_rectangles_2d, get_debug_rectangles_nd
from ._shapes import (
    PieceShape2D,
    PieceShapeND,
    RelCoord2D,
    RelCoordND,
    lift_2d_blocks_to_nd,
)
from ._version import MODULE_VERSION, read_module_version

__version__ = MODULE_VERSION

__all__ = [
    "DEFAULT_RANDOM_BAG_SIZE_2D",
    "DEFAULT_RANDOM_BAG_SIZE_ND",
    "DEFAULT_RANDOM_CELL_COUNT_2D",
    "DEFAULT_RANDOM_CELL_COUNT_3D",
    "DEFAULT_RANDOM_CELL_COUNT_4D",
    "MODULE_VERSION",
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
    "PieceConfigError",
    "PieceSetFactoryND",
    "PieceShape2D",
    "PieceShapeND",
    "RelCoord2D",
    "RelCoordND",
    "config_dir",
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
    "read_module_version",
    "validate_config_dir",
]
