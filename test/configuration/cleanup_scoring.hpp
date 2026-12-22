#pragma once

namespace cleanup_tests {
struct ClearCase {
    int layers;
    int points;
};

inline constexpr ClearCase base_cases[] = {{0, 0}, {4, 1200}, {6, 2000}};
inline constexpr ClearCase plain_2d_cases[] = {
    {1, 40}, {2, 180}, {3, 540}, {4, 1800}, {5, 2500}, {6, 2900}};
inline constexpr int cleanup_bonus = 1500;
inline constexpr int points_before_cleanup = 45;
inline constexpr int remaining_capacity = 100;
inline constexpr int capped_bonus = 55;
inline constexpr int no_clear_points = 5;
} // namespace cleanup_tests
