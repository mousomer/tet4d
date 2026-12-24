"""Canonical dump of a Python piece catalogue, for golden-fixture comparison.

The dump is a plain JSON-ready structure: every set the Python runtime offers,
built for fixed boards and seeds, plus labels, options and defaults. The same
function dumped the pre-module engine (``pieces2d``/``pieces_nd``) to write
``fixtures/catalogue_python_v1.json``, so the module must reproduce it exactly.
"""

from __future__ import annotations

import random
from types import ModuleType

RANDOM_SEEDS = (0, 7, 1337)
DEBUG_BOARDS = {
    2: (None, (10, 20), (6, 12), (1, 1)),
    3: (None, (6, 12, 6), (10, 20, 10)),
    4: (None, (6, 12, 6, 4), (8, 16, 8, 8)),
}
RANDOM_CELL_OVERRIDE = 6
SMALL_BAG = 3


def _shape(shape) -> dict[str, object]:
    return {
        "name": shape.name,
        "color_id": shape.color_id,
        "cells": [list(cell) for cell in shape.blocks],
    }


def _entry(dimension, set_id, pieces, **case) -> dict[str, object]:
    return {
        "dimension": dimension,
        "piece_set_id": set_id,
        "case": {key: value for key, value in case.items() if value is not None},
        "pieces": [_shape(shape) for shape in pieces],
    }


def _sets_2d(api2d: ModuleType) -> list[dict[str, object]]:
    entries = [_entry(2, api2d.PIECE_SET_2D_CLASSIC, api2d.get_piece_bag_2d("classic"))]
    for seed in RANDOM_SEEDS:
        pieces = api2d.get_piece_bag_2d(
            api2d.PIECE_SET_2D_RANDOM, rng=random.Random(seed)
        )
        entries.append(_entry(2, api2d.PIECE_SET_2D_RANDOM, pieces, seed=seed))
    for board in DEBUG_BOARDS[2]:
        pieces = api2d.get_piece_bag_2d(api2d.PIECE_SET_2D_DEBUG, board_dims=board)
        board_case = list(board) if board else None
        entries.append(_entry(2, api2d.PIECE_SET_2D_DEBUG, pieces, board=board_case))
    small = api2d.get_piece_bag_2d(
        api2d.PIECE_SET_2D_RANDOM,
        rng=random.Random(RANDOM_SEEDS[-1]),
        random_cell_count=RANDOM_CELL_OVERRIDE,
        bag_size=SMALL_BAG,
    )
    entries.append(
        _entry(
            2,
            api2d.PIECE_SET_2D_RANDOM,
            small,
            seed=RANDOM_SEEDS[-1],
            cell_count=RANDOM_CELL_OVERRIDE,
            bag_size=SMALL_BAG,
        )
    )
    return entries


def _sets_nd(apind: ModuleType, dimension: int) -> list[dict[str, object]]:
    entries: list[dict[str, object]] = []
    for set_id in apind.piece_set_options_for_dimension(dimension):
        if set_id.startswith("random_cells"):
            for seed in RANDOM_SEEDS:
                pieces = apind.get_piece_shapes_nd(
                    dimension, piece_set_id=set_id, rng=random.Random(seed)
                )
                entries.append(_entry(dimension, set_id, pieces, seed=seed))
            pieces = apind.get_piece_shapes_nd(
                dimension,
                piece_set_id=set_id,
                rng=random.Random(RANDOM_SEEDS[-1]),
                random_cell_count=RANDOM_CELL_OVERRIDE,
            )
            entries.append(
                _entry(
                    dimension,
                    set_id,
                    pieces,
                    seed=RANDOM_SEEDS[-1],
                    cell_count=RANDOM_CELL_OVERRIDE,
                )
            )
        elif set_id.startswith("debug_rectangles"):
            for board in DEBUG_BOARDS[dimension]:
                pieces = apind.get_piece_shapes_nd(
                    dimension, piece_set_id=set_id, board_dims=board
                )
                board_case = list(board) if board else None
                entries.append(_entry(dimension, set_id, pieces, board=board_case))
        else:
            pieces = apind.get_piece_shapes_nd(dimension, piece_set_id=set_id)
            entries.append(_entry(dimension, set_id, pieces))
    return entries


def dump_python_catalogue(api2d: ModuleType, apind: ModuleType) -> dict[str, object]:
    """Dump every Python set; ``api2d``/``apind`` expose the 2D and ND names."""
    ids_3d = apind.piece_set_options_for_dimension(3)
    ids_4d = apind.piece_set_options_for_dimension(4)
    return {
        "defaults": {
            "random_cell_count_2d": api2d.DEFAULT_RANDOM_CELL_COUNT_2D,
            "random_cell_count_3d": apind.DEFAULT_RANDOM_CELL_COUNT_3D,
            "random_cell_count_4d": apind.DEFAULT_RANDOM_CELL_COUNT_4D,
            "set_2d": api2d.normalize_piece_set_2d(None),
            "set_3d": apind.normalize_piece_set_for_dimension(3, None),
            "set_4d": apind.normalize_piece_set_for_dimension(4, None),
            "set_4d_legacy": apind.normalize_piece_set_4d(None),
        },
        "options": {
            "2": list(api2d.PIECE_SET_2D_OPTIONS),
            "3": list(ids_3d),
            "4": list(ids_4d),
        },
        "labels": {
            "2": {i: api2d.piece_set_2d_label(i) for i in api2d.PIECE_SET_2D_OPTIONS},
            "nd": {i: apind.piece_set_label(i) for i in (*ids_3d, *ids_4d)},
        },
        "standard": {
            str(dimension): [
                _shape(shape) for shape in apind.get_standard_pieces_nd(dimension)
            ]
            for dimension in (2, 3, 4)
        },
        "standard_4d_6": [
            _shape(shape) for shape in apind.get_standard_pieces_nd(4, "standard_4d_6")
        ],
        "embedded_2d_in_2d": [_shape(shape) for shape in apind.get_piece_shapes_nd(2)],
        "sets": [*_sets_2d(api2d), *_sets_nd(apind, 3), *_sets_nd(apind, 4)],
    }
