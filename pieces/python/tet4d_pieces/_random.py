"""Seeded random connected pieces, in any dimension from 2 up.

Each shape grows from the origin by adding a random face neighbour of a random
cell. A bag holds distinct shapes while attempts last, then accepts repeats.
"""

from __future__ import annotations

import random

from ._config import RandomCellParams, generators
from ._shapes import RelCoordND, axis_neighbors, normalize_cells, validate_dimension


def random_connected_cells(
    ndim: int,
    cell_count: int,
    rng: random.Random,
    params: RandomCellParams,
) -> tuple[RelCoordND, ...]:
    validate_dimension(ndim)
    if cell_count < 1:
        raise ValueError("cell_count must be >= 1")
    cells: set[RelCoordND] = {(0,) * ndim}
    attempts = 0
    max_attempts = max(
        params.min_cell_attempts, cell_count * params.cell_attempts_per_cell
    )
    while len(cells) < cell_count and attempts < max_attempts:
        base = rng.choice(tuple(cells))
        candidate = rng.choice(axis_neighbors(base))
        attempts += 1
        if candidate in cells:
            continue
        cells.add(candidate)
    # Guaranteed completion: extend along the first axis.
    next_coord = [0] * ndim
    while len(cells) < cell_count:
        next_coord[0] += 1
        cells.add(tuple(next_coord))
    return normalize_cells(cells)


def random_bag(
    ndim: int,
    rng: random.Random,
    *,
    cell_count: int,
    bag_size: int,
    name_prefix: str,
) -> list[tuple[str, tuple[RelCoordND, ...], int]]:
    """``bag_size`` (name, cells, color id) triples, distinct while attempts last."""
    config = generators()
    params = config.random_params(ndim)
    bag_size = max(1, bag_size)
    cell_count = max(1, cell_count)
    seen: set[tuple[RelCoordND, ...]] = set()
    pieces: list[tuple[str, tuple[RelCoordND, ...], int]] = []

    def add(cells: tuple[RelCoordND, ...]) -> None:
        index = len(pieces)
        name = f"{name_prefix}_{index + 1}"
        pieces.append((name, cells, index % config.color_cycle + 1))

    attempts = 0
    max_attempts = bag_size * params.bag_attempts_per_piece
    while len(pieces) < bag_size and attempts < max_attempts:
        cells = random_connected_cells(ndim, cell_count, rng, params)
        attempts += 1
        if cells in seen:
            continue
        seen.add(cells)
        add(cells)
    while len(pieces) < bag_size:
        add(random_connected_cells(ndim, cell_count, rng, params))
    return pieces
