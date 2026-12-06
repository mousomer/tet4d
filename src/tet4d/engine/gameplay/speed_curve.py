from __future__ import annotations

from math import floor

from ..runtime.runtime_config import gameplay_tuning_payload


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
    key = "2d" if dimension <= 2 else "3d" if dimension == 3 else "4d_plus"
    return evaluate_speed_curve(
        speed_level, **gameplay_tuning_payload()["speed_curve"][key]
    )
