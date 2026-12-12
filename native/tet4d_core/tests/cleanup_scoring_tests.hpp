#pragma once
#include "tet4d_core/cleanup_scoring.hpp"
#include "tet4d_core/plain_2d.hpp"
#include "tet4d_core/plain_nd.hpp"
#include <iostream>
#include <limits>

namespace cleanup_tests {
inline int fixture() {
    int dimension = 0, bonus = 0, survivor = 0, clear = 0;
    if (!(std::cin >> dimension >> bonus >> survivor >> clear) || dimension < 2 || dimension > 4)
        return 1;
    int score = 0, cleared = 0, count = 0;
    tet4d::core::TransitionGeometry capture;
    if (dimension == 2) {
        tet4d::core::GameState2D state(2, 4);
        state.board_clear_bonus = bonus;
        if (clear)
            state.board.set_cell({0, 3}, 7);
        if (survivor)
            state.board.set_cell({0, 0}, 6);
        state.active_piece =
            tet4d::core::ActivePiece2D{tet4d::core::PieceShape2D{"dot", {{0, 0}}, 9}, {1, 3}, 0};
        cleared = state.lock_current_piece();
        score = state.score;
        count = static_cast<int>(state.board.cells().size());
        capture = state.transition_geometry;
    } else {
        std::vector<int> shape(dimension, 1);
        shape[0] = 2;
        shape[1] = 4;
        tet4d::core::GameStateND state({shape});
        state.board_clear_bonus = bonus;
        std::vector<int> bottom(dimension, 0);
        bottom[1] = 3;
        if (clear)
            state.board.set_cell({bottom}, 7);
        if (survivor)
            state.board.set_cell({std::vector<int>(dimension, 0)}, 6);
        bottom[0] = 1;
        const tet4d::core::PieceShapeND dot{"dot", {{std::vector<int>(dimension, 0)}}, 9};
        state.active_piece = tet4d::core::ActivePieceND::from_shape(dot, {bottom});
        cleared = state.lock_current_piece();
        score = state.score;
        count = static_cast<int>(state.board.cells().size());
        capture = state.transition_geometry;
    }
    std::cout << "{\"score\":" << score << ",\"cleared\":" << cleared << ",\"remaining\":" << count
              << ",\"board_cleared\":" << (capture.board_cleared ? "true" : "false")
              << ",\"cleanup_bonus\":" << capture.cleanup_bonus << "}\n";
    return 0;
}
inline bool safety() {
    tet4d::core::TransitionGeometry capture;
    const int maximum = std::numeric_limits<int>::max();
    const int total = tet4d::core::award_clear_cleanup(maximum - 100, 45, 1500, 1, true, capture);
    if (total != maximum || capture.cleanup_bonus != 55 || !capture.board_cleared)
        return false;
    if (tet4d::core::award_clear_cleanup(0, 5, 1500, 0, true, capture) != 5 ||
        capture.board_cleared || capture.cleanup_bonus != 0)
        return false;
    return tet4d::core::award_clear_cleanup(0, 45, 0, 1, true, capture) == 45 &&
           capture.board_cleared && capture.cleanup_bonus == 0;
}
} // namespace cleanup_tests
