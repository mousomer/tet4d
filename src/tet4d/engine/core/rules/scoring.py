def score_for_clear(cleared_count: int) -> int:
    if cleared_count <= 0:
        return 0
    table = {
        1: 40,
        2: 100,
        3: 300,
        4: 1200,
    }
    if cleared_count in table:
        return table[cleared_count]
    return table[4] + (cleared_count - 4) * 400


def awarded_score(raw_points: int, score_multiplier: float) -> int:
    multiplier = max(0.1, float(score_multiplier))
    return max(0, round(raw_points * multiplier))


__all__ = ["awarded_score", "score_for_clear"]
