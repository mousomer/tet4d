from __future__ import annotations

from bisect import bisect_right
from collections.abc import Iterable
from itertools import product

from tet4d.engine.core.model import BoardND
from tet4d.engine.core.piece_transform import block_axis_bounds
from tet4d.engine.gameplay.api import piece_pose_legal_gameplay
from tet4d.engine.gameplay.game_nd import GameStateND
from tet4d.engine.gameplay.pieces_nd import ActivePieceND, PieceShapeND
from tet4d.shared.nd_coords import coord_from_column

RelBlocks = tuple[tuple[int, ...], ...]


def build_column_levels(
    cells: dict[tuple[int, ...], int],
    *,
    lateral_axes: tuple[int, ...],
    gravity_axis: int,
) -> dict[tuple[int, ...], list[int]]:
    levels: dict[tuple[int, ...], list[int]] = {}
    for coord in cells:
        column = tuple(coord[axis] for axis in lateral_axes)
        values = levels.setdefault(column, [])
        values.append(coord[gravity_axis])
    for values in levels.values():
        values.sort()
    return levels


def drop_piece_fast(
    piece: ActivePieceND,
    *,
    dims: tuple[int, ...],
    gravity_axis: int,
    lateral_axes: tuple[int, ...],
    column_levels: dict[tuple[int, ...], list[int]],
) -> ActivePieceND:
    drop_limit = 10**9
    for block in piece.rel_blocks:
        curr_g = piece.pos[gravity_axis] + block[gravity_axis]
        max_drop = dims[gravity_axis] - 1 - curr_g
        column = tuple(piece.pos[axis] + block[axis] for axis in lateral_axes)
        levels = column_levels.get(column)
        if levels:
            idx = bisect_right(levels, curr_g)
            if idx < len(levels):
                max_drop = min(max_drop, levels[idx] - 1 - curr_g)
        drop_limit = min(drop_limit, max_drop)
        if drop_limit <= 0:
            return piece

    if drop_limit <= 0:
        return piece
    delta = [0] * len(dims)
    delta[gravity_axis] = drop_limit
    return piece.moved(delta)


def column_key(
    coord: tuple[int, ...], lateral_axes: tuple[int, ...]
) -> tuple[int, ...]:
    return tuple(coord[axis] for axis in lateral_axes)


def iter_lateral_columns(
    dims: tuple[int, ...], lateral_axes: tuple[int, ...]
) -> Iterable[tuple[int, ...]]:
    axis_sizes = [dims[axis] for axis in lateral_axes]
    if not axis_sizes:
        yield ()
        return
    for values in product(*(range(size) for size in axis_sizes)):
        yield tuple(values)


def top_by_column(
    cells: dict[tuple[int, ...], int],
    lateral_axes: tuple[int, ...],
    gravity_axis: int,
) -> dict[tuple[int, ...], int]:
    top_by_col: dict[tuple[int, ...], int] = {}
    for coord in cells:
        column = column_key(coord, lateral_axes)
        g_val = coord[gravity_axis]
        prev = top_by_col.get(column)
        if prev is None or g_val < prev:
            top_by_col[column] = g_val
    return top_by_col


def column_height_and_holes(
    column: tuple[int, ...],
    top: int,
    cells: dict[tuple[int, ...], int],
    *,
    dims: tuple[int, ...],
    lateral_axes: tuple[int, ...],
    gravity_axis: int,
) -> tuple[int, int]:
    g_size = dims[gravity_axis]
    height = g_size - top
    holes = 0
    seen_block = False
    for g_val in range(top, g_size):
        coord = coord_from_column(column, lateral_axes, gravity_axis, g_val, len(dims))
        if coord in cells:
            seen_block = True
        elif seen_block:
            holes += 1
    return height, holes


def height_roughness(
    heights: dict[tuple[int, ...], int],
    *,
    dims: tuple[int, ...],
    lateral_axes: tuple[int, ...],
) -> int:
    roughness = 0
    for column, h_val in heights.items():
        column_list = list(column)
        for axis_idx, axis in enumerate(lateral_axes):
            if column[axis_idx] + 1 >= dims[axis]:
                continue
            column_list[axis_idx] += 1
            neighbor = tuple(column_list)
            column_list[axis_idx] -= 1
            roughness += abs(h_val - heights.get(neighbor, 0))
    return roughness


def height_features(
    cells: dict[tuple[int, ...], int],
    dims: tuple[int, ...],
    gravity_axis: int,
) -> tuple[int, int, int, int]:
    lateral_axes = tuple(axis for axis in range(len(dims)) if axis != gravity_axis)
    top_map = top_by_column(cells, lateral_axes, gravity_axis)

    heights: dict[tuple[int, ...], int] = {}
    holes = 0
    aggregate_height = 0
    max_height = 0

    for column in iter_lateral_columns(dims, lateral_axes):
        top = top_map.get(column)
        if top is None:
            heights[column] = 0
            continue

        height, col_holes = column_height_and_holes(
            column,
            top,
            cells,
            dims=dims,
            lateral_axes=lateral_axes,
            gravity_axis=gravity_axis,
        )
        heights[column] = height
        aggregate_height += height
        max_height = max(max_height, height)
        holes += col_holes

    roughness = height_roughness(heights, dims=dims, lateral_axes=lateral_axes)
    return aggregate_height, holes, roughness, max_height


def evaluate_nd_board(
    cells: dict[tuple[int, ...], int],
    dims: tuple[int, ...],
    gravity_axis: int,
    cleared: int,
    game_over: bool,
) -> float:
    aggregate_height, holes, roughness, max_height = height_features(
        cells, dims, gravity_axis
    )
    score = (
        cleared * 12000
        - aggregate_height * 3.8
        - holes * 28.0
        - roughness * 1.7
        - max_height * 8.5
    )
    if game_over:
        score -= 1e9
    return score


def simulate_lock_board(
    state: GameStateND,
    piece: ActivePieceND,
) -> tuple[dict[tuple[int, ...], int], int, bool]:
    dims = state.config.dims
    gravity_axis = state.config.gravity_axis
    game_over = any(coord[gravity_axis] < 0 for coord in piece.cells())
    board = BoardND(dims, cells=dict(state.board.cells))
    for coord in piece.cells():
        if board.inside_bounds(coord):
            board.cells[coord] = piece.shape.color_id
    cleared = board.clear_planes(gravity_axis)
    return dict(board.cells), cleared, game_over


def level_completion_score(
    cells: dict[tuple[int, ...], int],
    *,
    dims: tuple[int, ...],
    gravity_axis: int,
) -> int:
    counts = [0] * dims[gravity_axis]
    for coord in cells:
        counts[coord[gravity_axis]] += 1
    return sum(count * count for count in counts)


def hole_count(
    cells: dict[tuple[int, ...], int],
    *,
    dims: tuple[int, ...],
    gravity_axis: int,
) -> int:
    # From the top occupied cell to the floor, every site is either occupied
    # or a hole. Empty lateral columns contribute zero. Avoid scanning every
    # possible column (particularly costly for sparse 4D candidate boards).
    lateral_axes = tuple(axis for axis in range(len(dims)) if axis != gravity_axis)
    gravity_size = dims[gravity_axis]
    tops: dict[tuple[int, ...], int] = {}
    occupied = 0
    for coord in cells:
        column = column_key(coord, lateral_axes)
        level = coord[gravity_axis]
        if level >= gravity_size or any(
            value < 0 or value >= dims[axis]
            for value, axis in zip(column, lateral_axes)
        ):
            continue
        tops[column] = min(tops.get(column, level), level)
        occupied += 1
    return sum(gravity_size - top for top in tops.values()) - occupied


def greedy_key_4d(
    cells: dict[tuple[int, ...], int],
    *,
    dims: tuple[int, ...],
    gravity_axis: int,
    cleared: int,
    game_over: bool,
) -> tuple[int, int, int, int]:
    completion = level_completion_score(cells, dims=dims, gravity_axis=gravity_axis)
    holes = hole_count(cells, dims=dims, gravity_axis=gravity_axis)
    return (
        0 if game_over else 1,
        cleared,
        completion,
        -holes,
    )


def greedy_score_4d(greedy_key: tuple[int, int, int, int]) -> float:
    alive, cleared, completion, neg_holes = greedy_key
    holes = -neg_holes
    return float(
        alive * 1_000_000_000 + cleared * 10_000_000 + completion - holes * 1_000
    )


def lateral_ranges_for_blocks(
    blocks: RelBlocks,
    *,
    ndim: int,
    dims: tuple[int, ...],
    lateral_axes: tuple[int, ...],
) -> tuple[list[range], list[int]]:
    mins_raw, maxs_raw = block_axis_bounds(blocks)
    mins = [int(value) for value in mins_raw]
    maxs = [int(value) for value in maxs_raw]
    ranges: list[range] = []
    for axis in lateral_axes:
        start = -mins[axis]
        stop = dims[axis] - maxs[axis]
        if start >= stop:
            return [], mins
        ranges.append(range(start, stop))
    return ranges, mins


def candidate_from_lateral_values(
    *,
    shape: PieceShapeND,
    blocks: RelBlocks,
    ndim: int,
    gravity_axis: int,
    lateral_axes: tuple[int, ...],
    lateral_values: tuple[int, ...],
    spawn_g: int,
) -> ActivePieceND:
    pos = [0] * ndim
    pos[gravity_axis] = spawn_g
    for idx, axis in enumerate(lateral_axes):
        pos[axis] = lateral_values[idx]
    return ActivePieceND(
        shape=shape,
        pos=tuple(pos),
        rel_blocks=blocks,
    )


def iter_settled_candidates(
    state: GameStateND,
    *,
    piece: ActivePieceND,
    orientations: tuple[RelBlocks, ...],
    ndim: int,
    dims: tuple[int, ...],
    gravity_axis: int,
    lateral_axes: tuple[int, ...],
    column_levels: dict[tuple[int, ...], list[int]],
) -> Iterable[ActivePieceND]:
    for blocks in orientations:
        ranges, mins = lateral_ranges_for_blocks(
            blocks,
            ndim=ndim,
            dims=dims,
            lateral_axes=lateral_axes,
        )
        if not ranges:
            continue
        spawn_g = -2 - mins[gravity_axis]
        for lateral_values in product(*ranges):
            candidate = candidate_from_lateral_values(
                shape=piece.shape,
                blocks=blocks,
                ndim=ndim,
                gravity_axis=gravity_axis,
                lateral_axes=lateral_axes,
                lateral_values=lateral_values,
                spawn_g=spawn_g,
            )
            if not piece_pose_legal_gameplay(state, candidate):
                continue
            yield drop_piece_fast(
                candidate,
                dims=dims,
                gravity_axis=gravity_axis,
                lateral_axes=lateral_axes,
                column_levels=column_levels,
            )
