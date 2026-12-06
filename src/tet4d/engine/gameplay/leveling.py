from __future__ import annotations

import sys


def compute_speed_level(
    *,
    start_level: int,
    lines_cleared: int,
    enabled: bool,
    lines_per_level: int,
    min_level: int = 1,
    max_level: int = sys.maxsize,
) -> int:
    """Earn levels without a gameplay cap; saturate at the native integer boundary."""
    start = max(min_level, min(max_level, int(start_level)))
    if not enabled:
        return start
    delta = max(0, int(lines_cleared)) // max(1, int(lines_per_level))
    return min(max_level, start + delta)
