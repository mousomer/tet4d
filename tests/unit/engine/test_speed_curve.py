from __future__ import annotations

import unittest

from tet4d.engine.gameplay.speed_curve import gravity_interval_ms


class TestSpeedCurve(unittest.TestCase):
    def test_default_level_1_intervals_are_dimension_scaled(self) -> None:
        self.assertEqual(gravity_interval_ms(1, dimension=2), 1000)
        self.assertEqual(gravity_interval_ms(1, dimension=3), 1350)
        self.assertEqual(gravity_interval_ms(1, dimension=4), 1700)

    def test_level_10_intervals_are_dimension_scaled(self) -> None:
        self.assertEqual(gravity_interval_ms(10, dimension=2), 100)
        self.assertEqual(gravity_interval_ms(10, dimension=3), 135)
        self.assertEqual(gravity_interval_ms(10, dimension=4), 170)

    def test_same_level_gets_slower_for_higher_dimensions(self) -> None:
        for level in (1, 2, 4, 7, 10):
            interval_2d = gravity_interval_ms(level, dimension=2)
            interval_3d = gravity_interval_ms(level, dimension=3)
            interval_4d = gravity_interval_ms(level, dimension=4)
            self.assertGreater(interval_3d, interval_2d)
            self.assertGreater(interval_4d, interval_3d)

    def test_speed_level_is_clamped(self) -> None:
        self.assertEqual(
            gravity_interval_ms(0, dimension=2), gravity_interval_ms(1, dimension=2)
        )
        self.assertLess(
            gravity_interval_ms(99, dimension=4), gravity_interval_ms(10, dimension=4)
        )


def test_configured_nonlinear_curve():
    from tet4d.engine.gameplay.speed_curve import evaluate_speed_curve

    assert evaluate_speed_curve(2, base_ms=1000, min_ms=80, exponent=1) == 500
    assert evaluate_speed_curve(2, base_ms=1000, min_ms=80, exponent=2) == 250
    assert evaluate_speed_curve(1000, base_ms=1000, min_ms=80, exponent=2) == 80


def test_curve_rejects_invalid_exponents():
    import pytest

    from tet4d.engine.runtime.runtime_config import gameplay_tuning_payload
    from tet4d.engine.runtime.runtime_config_validation_gameplay import (
        validate_gameplay_tuning_payload,
    )

    for exponent in (0, -1, float("nan"), float("inf")):
        payload = gameplay_tuning_payload()
        payload["speed_curve"]["2d"]["exponent"] = exponent
        with pytest.raises(RuntimeError):
            validate_gameplay_tuning_payload(payload)


if __name__ == "__main__":
    unittest.main()
