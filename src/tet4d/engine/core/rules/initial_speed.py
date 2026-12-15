"""Game setup bounds, independent of earned levels and bot cadence."""

MIN_INITIAL_SPEED = 1
MAX_INITIAL_SPEED = 10


def clamp_initial_speed(value: int) -> int:
    return max(MIN_INITIAL_SPEED, min(MAX_INITIAL_SPEED, value))
