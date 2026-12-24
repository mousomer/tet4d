#pragma once
#include "tet4d_core/generated/cleanup_scoring_defaults.hpp"
#include "tet4d_core/live_transition.hpp"
#include <algorithm>
#include <cstdint>
#include <limits>

namespace tet4d::core {
// Match engine/core/rules/scoring.py. Counts above four extend the final tier.
inline constexpr int base_clear_points(int layers) {
    constexpr int points[] = {0, 40, 100, 300, 1200};
    constexpr int extra_layer_points = 400;
    constexpr int final_tier = 4;
    return points[std::clamp(layers, 0, final_tier)] +
           std::max(0, layers - final_tier) * extra_layer_points;
}

inline constexpr std::int64_t plain_2d_clear_points(int layers) {
    // The last generated bonus covers all clears of five or more layers.
    return static_cast<std::int64_t>(base_clear_points(layers)) +
           generated::MULTI_LAYER_BONUSES[std::clamp(layers, 0, 5)];
}

// Python scoring_bonus.py board-clear clause only. No UI/receipt can award points.
// Saturation preserves the existing native int score representation.
inline int award_clear_cleanup(int score, std::int64_t ordinary_points, int configured_bonus,
                               int cleared_layers, bool board_empty, TransitionGeometry& receipt) {
    const auto maximum = static_cast<std::int64_t>(std::numeric_limits<int>::max());
    const auto ordinary =
        std::clamp(static_cast<std::int64_t>(score) + ordinary_points, std::int64_t{0}, maximum);
    receipt.board_cleared = cleared_layers > 0 && board_empty;
    const auto requested = receipt.board_cleared ? std::max(0, configured_bonus) : 0;
    const auto total = std::min(maximum, ordinary + requested);
    receipt.cleanup_bonus = static_cast<int>(total - ordinary);
    return static_cast<int>(total);
}
} // namespace tet4d::core
