"""Piece shape types and the cell helpers every builder shares."""

from __future__ import annotations

from collections.abc import Iterable, Sequence
from dataclasses import dataclass

RelCoord2D = tuple[int, int]
RelCoordND = tuple[int, ...]

MIN_DIMENSION = 2


@dataclass(frozen=True)
class PieceShape2D:
    name: str
    blocks: list[RelCoord2D]  # local occupied-cell offsets from the piece origin
    color_id: int  # palette index; the front end maps it to a colour


@dataclass(frozen=True)
class PieceShapeND:
    name: str
    blocks: tuple[RelCoordND, ...]
    color_id: int


def validate_dimension(ndim: int) -> None:
    if ndim < MIN_DIMENSION:
        raise ValueError(f"ndim must be >= {MIN_DIMENSION}")


def normalize_cells(cells: Iterable[Sequence[int]]) -> tuple[RelCoordND, ...]:
    """Centre every axis on the floor midpoint of its extent, then sort.

    This is the engine's canonical piece normalisation, kept here so the module
    builds pieces without importing the engine.
    """
    coords = tuple(tuple(int(value) for value in cell) for cell in cells)
    if not coords:
        raise ValueError("piece must contain at least one block")
    ndim = len(coords[0])
    if any(len(coord) != ndim for coord in coords):
        raise ValueError("inconsistent coordinate dimensions")
    centres = tuple(
        (min(coord[axis] for coord in coords) + max(coord[axis] for coord in coords))
        // 2
        for axis in range(ndim)
    )
    return tuple(
        sorted(
            tuple(value - centre for value, centre in zip(coord, centres))
            for coord in coords
        )
    )


def axis_neighbors(cell: RelCoordND) -> tuple[RelCoordND, ...]:
    """Face neighbours in axis order, minus before plus on each axis."""
    neighbors: list[RelCoordND] = []
    for axis in range(len(cell)):
        for delta in (-1, 1):
            updated = list(cell)
            updated[axis] += delta
            neighbors.append(tuple(updated))
    return tuple(neighbors)


def rect_cells(size_by_axis: Sequence[int]) -> tuple[RelCoordND, ...]:
    coords: list[RelCoordND] = [()]
    for axis_size in size_by_axis:
        if axis_size < 1:
            raise ValueError("axis sizes must be >= 1")
        coords = [(*base, value) for base in coords for value in range(axis_size)]
    return normalize_cells(coords)


def embed_cells(blocks: Sequence[Sequence[int]], ndim: int) -> tuple[RelCoordND, ...]:
    """Embed lower-dimensional cells into ``ndim`` by appending trailing zeros."""
    validate_dimension(ndim)
    if not blocks:
        raise ValueError("blocks must be non-empty")
    src_dim = len(blocks[0])
    if src_dim > ndim:
        raise ValueError("source block dimension cannot exceed target ndim")
    for block in blocks:
        if len(block) != src_dim:
            raise ValueError("all blocks must have equal dimension")
    tail = (0,) * (ndim - src_dim)
    return tuple(tuple(block) + tail for block in blocks)


def lift_2d_blocks_to_nd(
    blocks_2d: Sequence[tuple[int, int]],
    ndim: int,
) -> tuple[RelCoordND, ...]:
    """Embed 2D blocks into N dimensions by appending zeros on extra axes."""
    validate_dimension(ndim)
    extra_zeros = (0,) * (ndim - MIN_DIMENSION)
    return tuple((x, y) + extra_zeros for (x, y) in blocks_2d)


def scaled_span(
    axis_size: int,
    ratio: float,
    min_size: int,
    max_cap: int | None = None,
) -> int:
    clamped_axis = max(1, int(axis_size))
    scaled = max(min_size, round(clamped_axis * ratio))
    scaled = min(scaled, clamped_axis)
    if max_cap is not None:
        scaled = min(scaled, max_cap)
    return max(1, scaled)
