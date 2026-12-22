from __future__ import annotations

from tet4d.engine.runtime.project_config import project_constant_int

ATTEMPTS_PER_CELL_2D = project_constant_int(
    ("random_piece_attempts", "per_cell_2d"), 80, min_value=1
)

ATTEMPTS_PER_SHAPE_2D = project_constant_int(
    ("random_piece_attempts", "per_shape_2d"), 120, min_value=1
)

ATTEMPTS_PER_CELL_ND = project_constant_int(
    ("random_piece_attempts", "per_cell_nd"), 120, min_value=1
)

ATTEMPTS_MINIMUM_ND = project_constant_int(
    ("random_piece_attempts", "minimum_nd"), 50, min_value=1
)

ATTEMPTS_PER_SHAPE_ND = project_constant_int(
    ("random_piece_attempts", "per_shape_nd"), 160, min_value=1
)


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
