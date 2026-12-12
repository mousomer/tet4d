#pragma once
#include "tet4d_core/plain_2d.hpp"
#include "tet4d_core/plain_nd.hpp"
#include <iostream>
#include <limits>

namespace av1_tests {
inline void ints(const std::vector<int>& values) {
    std::cout << "[";
    for (std::size_t i = 0; i < values.size(); ++i) { if (i) std::cout << ","; std::cout << values[i]; }
    std::cout << "]";
}
inline int clear_fixture() {
    int dimension = 0, gravity = 0, count = 0;
    std::cin >> dimension >> gravity;
    std::vector<int> shape(dimension);
    for (auto& value : shape) std::cin >> value;
    tet4d::core::Board2D board2(shape[0], shape[1]);
    tet4d::core::BoardND board({shape});
    std::cin >> count;
    for (int i = 0; i < count; ++i) {
        std::vector<int> point(dimension); int color = 0;
        for (auto& value : point) std::cin >> value;
        std::cin >> color;
        if (dimension == 2) board2.set_cell({point[0], point[1]}, color);
        else board.set_cell({point}, color);
    }
    tet4d::core::TransitionGeometry capture;
    const auto cleared = dimension == 2 ? board2.clear_full_lines(&capture) : board.clear_planes(gravity, &capture);
    std::cout << "{\"count\":" << cleared << ",\"layers\":";
    ints(capture.layers);
    std::cout << ",\"cleared_cells\":[";
    for (std::size_t i = 0; i < capture.cleared_cells.size(); ++i) {
        if (i) std::cout << ",";
        const auto& cell = capture.cleared_cells[i];
        std::cout << "{\"position\":"; ints(cell.position); std::cout << ",\"color_id\":" << cell.color_id << "}";
    }
    std::cout << "],\"survivors\":[";
    for (std::size_t i = 0; i < capture.survivors.size(); ++i) {
        if (i) std::cout << ",";
        const auto& cell = capture.survivors[i];
        std::cout << "{\"source\":"; ints(cell.source); std::cout << ",\"destination\":"; ints(cell.destination);
        std::cout << ",\"color_id\":" << cell.color_id << "}";
    }
    std::cout << "]}\n";
    return 0;
}
inline bool lock_capture() {
    using namespace tet4d::core;
    GameState2D two(2, 4);
    two.board.set_cell({0, 3}, 7);
    two.active_piece = ActivePiece2D{PieceShape2D{"dot", {{0, 0}}, 9}, {1, 3}, 0};
    if (two.lock_current_piece() != 1 || !two.transition_geometry.lock_completed || two.transition_geometry.inserted_cells.size() != 1 || two.transition_geometry.cleared_cells.size() != 2 || !two.board.cells().empty()) return false;
    for (int dimension : {3, 4}) {
        std::vector<int> shape(dimension, 1); shape[1] = 4;
        GameStateND state({shape});
        std::vector<int> point(dimension, 0); point[1] = 3;
        std::vector<int> zero(dimension, 0);
        state.active_piece = ActivePieceND::from_shape(PieceShapeND{"dot", {{zero}}, 9}, {point});
        if (state.lock_current_piece() != 1 || !state.transition_geometry.lock_completed || state.transition_geometry.cleared_cells.size() != 1 || !state.board.cells().empty()) return false;
    }
    // Existing partial-insertion failure is observed, not repaired by feedback.
    GameState2D partial(2, 4);
    partial.active_piece = ActivePiece2D{PieceShape2D{"partial", {{0, 0}, {1, -1}}, 8}, {0, 0}, 0};
    partial.lock_current_piece();
    if (!partial.game_over || partial.transition_geometry.lock_completed || partial.transition_geometry.inserted_cells.size() != 1 || partial.board.cells().size() != 1) return false;
    LiveTransitionReceipt receipt;
    receipt.revision = std::numeric_limits<std::int64_t>::max();
    receipt.begin("tick", false);
    return !receipt.valid && receipt.revision == std::numeric_limits<std::int64_t>::max();
}
} // namespace av1_tests
