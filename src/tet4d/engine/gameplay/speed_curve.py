from __future__ import annotations

from math import floor

from ..runtime.runtime_config import (
    speed_curve_exponent_for_dimension,
    speed_curve_for_dimension,
)


def evaluate_speed_curve(
    level: int, *, base_ms: int, min_ms: int, exponent: float
) -> int:
    """Independent gravity mapping; exponent makes nonlinear tuning data-only."""
    try:
        divisor = max(1, int(level)) ** exponent
    except OverflowError:
        return min_ms
    return max(min_ms, floor(base_ms / divisor))


def gravity_interval_ms(speed_level: int, *, dimension: int) -> int:
    base_ms, min_ms = speed_curve_for_dimension(dimension)
    return evaluate_speed_curve(
        speed_level,
        base_ms=base_ms,
        min_ms=min_ms,
        exponent=speed_curve_exponent_for_dimension(dimension),
    )
