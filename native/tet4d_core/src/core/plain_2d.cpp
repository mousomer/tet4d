#include "tet4d_core/plain_2d.hpp"
#include "tet4d_core/cleanup_scoring.hpp"

#include <algorithm>
#include <cmath>
#include <set>

namespace tet4d::core {
namespace {

std::vector<Coord2D> rotate_blocks_2d(std::vector<Coord2D> blocks, int rotation) {
    const int turns = ((rotation % 4) + 4) % 4;
    for (int step = 0; step < turns; ++step) {
        int min_x = blocks.front().x;
        int max_x = blocks.front().x;
        int min_y = blocks.front().y;
        int max_y = blocks.front().y;
        for (const Coord2D& coord : blocks) {
            min_x = std::min(min_x, coord.x);
            max_x = std::max(max_x, coord.x);
            min_y = std::min(min_y, coord.y);
            max_y = std::max(max_y, coord.y);
        }

        const int span_x = max_x - min_x;
        const int span_y = max_y - min_y;
        double pivot_x = static_cast<double>(min_x + max_x) / 2.0;
        double pivot_y = static_cast<double>(min_y + max_y) / 2.0;
        if ((span_x % 2) != (span_y % 2)) {
            double center_x = 0.0;
            double center_y = 0.0;
            for (const Coord2D& coord : blocks) {
                center_x += coord.x;
                center_y += coord.y;
            }
            center_x /= static_cast<double>(blocks.size());
            center_y /= static_cast<double>(blocks.size());
            double best_dist = 0.0;
            Coord2D best = blocks.front();
            bool first = true;
            for (const Coord2D& coord : blocks) {
                const double dx = static_cast<double>(coord.x) - center_x;
                const double dy = static_cast<double>(coord.y) - center_y;
                const double dist = dx * dx + dy * dy;
                if (first || dist < best_dist) {
                    first = false;
                    best_dist = dist;
                    best = coord;
                }
            }
            pivot_x = static_cast<double>(best.x);
            pivot_y = static_cast<double>(best.y);
        }

        std::vector<Coord2D> next;
        next.reserve(blocks.size());
        for (const Coord2D& coord : blocks) {
            const double rel_x = static_cast<double>(coord.x) - pivot_x;
            const double rel_y = static_cast<double>(coord.y) - pivot_y;
            next.push_back({
                static_cast<int>(std::lround(rel_y + pivot_x)),
                static_cast<int>(std::lround(-rel_x + pivot_y)),
            });
        }
        blocks = next;
    }
    return blocks;
}

} // namespace

bool Coord2D::operator<(const Coord2D& other) const {
    if (x != other.x) {
        return x < other.x;
    }
    return y < other.y;
}

bool Coord2D::operator==(const Coord2D& other) const {
    return x == other.x && y == other.y;
}

std::vector<Coord2D> ActivePiece2D::cells() const {
    std::vector<Coord2D> result;
    result.reserve(shape.blocks.size());
    for (const Coord2D& block : rotate_blocks_2d(shape.blocks, rotation)) {
        result.push_back({pos.x + block.x, pos.y + block.y});
    }
    std::sort(result.begin(), result.end());
    return result;
}

ActivePiece2D ActivePiece2D::moved(int dx, int dy) const {
    ActivePiece2D result = *this;
    result.pos.x += dx;
    result.pos.y += dy;
    return result;
}

ActivePiece2D ActivePiece2D::rotated(int delta_steps) const {
    ActivePiece2D result = *this;
    result.rotation = (result.rotation + delta_steps) % 4;
    if (result.rotation < 0) {
        result.rotation += 4;
    }
    return result;
}

Board2D::Board2D(int width, int height) : width_(width), height_(height) {}

int Board2D::width() const {
    return width_;
}

int Board2D::height() const {
    return height_;
}

const std::map<Coord2D, int>& Board2D::cells() const {
    return cells_;
}

bool Board2D::has_cell(const Coord2D& coord) const {
    return cells_.find(coord) != cells_.end();
}

void Board2D::set_cell(const Coord2D& coord, int value) {
    cells_[coord] = value;
}

int Board2D::clear_full_lines(TransitionGeometry* capture) {
    std::set<int> full_rows;
    for (int y = 0; y < height_; ++y) {
        bool full = true;
        for (int x = 0; x < width_; ++x) {
            if (!has_cell({x, y})) {
                full = false;
                break;
            }
        }
        if (full) {
            full_rows.insert(y);
        }
    }
    if (capture) {
        capture->gravity_axis = 1;
        capture->layers.assign(full_rows.begin(), full_rows.end());
        capture->cleared_cells.clear();
        capture->survivors.clear();
    }
    if (full_rows.empty()) {
        if (capture) {
            for (const auto& [coord, value] : cells_)
                capture->survivors.push_back({{coord.x, coord.y}, {coord.x, coord.y}, value});
        }
        return 0;
    }

    std::map<Coord2D, int> shifted;
    for (const auto& [coord, value] : cells_) {
        if (full_rows.find(coord.y) != full_rows.end()) {
            if (capture)
                capture->cleared_cells.push_back({{coord.x, coord.y}, value});
            continue;
        }
        int drop = 0;
        for (const int full_y : full_rows) {
            if (coord.y < full_y) {
                ++drop;
            }
        }
        shifted[{coord.x, coord.y + drop}] = value;
        if (capture)
            capture->survivors.push_back({{coord.x, coord.y}, {coord.x, coord.y + drop}, value});
    }
    cells_ = shifted;
    return static_cast<int>(full_rows.size());
}

GameState2D::GameState2D(int width, int height) : board(width, height) {}

std::vector<Coord2D> GameState2D::active_cells() const {
    if (!active_piece.has_value()) {
        return {};
    }
    return active_piece->cells();
}

bool GameState2D::can_exist(const ActivePiece2D& piece) const {
    for (const Coord2D& cell : piece.cells()) {
        if (cell.x < 0 || cell.x >= board.width() || cell.y >= board.height()) {
            return false;
        }
        if (cell.y >= 0 && board.has_cell(cell)) {
            return false;
        }
    }
    return true;
}

bool GameState2D::try_move(int dx, int dy) {
    if (game_over) {
        return false;
    }
    if (!active_piece.has_value()) {
        game_over = true;
        game_over_reason = "no_active_piece";
        return false;
    }
    const ActivePiece2D moved = active_piece->moved(dx, dy);
    if (!can_exist(moved)) {
        return false;
    }
    active_piece = moved;
    return true;
}

bool GameState2D::try_soft_drop() {
    return try_move(0, 1);
}

void GameState2D::try_rotate(int delta_steps, bool* accepted) {
    if (accepted)
        *accepted = false;
    if (game_over) {
        return;
    }
    if (!active_piece.has_value()) {
        game_over = true;
        game_over_reason = "no_active_piece";
        return;
    }
    const ActivePiece2D rotated = active_piece->rotated(delta_steps);
    if (can_exist(rotated)) {
        active_piece = rotated;
        if (accepted)
            *accepted = true;
    }
}

std::optional<ActivePiece2D> GameState2D::hard_drop_destination() const {
    if (game_over || !active_piece.has_value()) {
        return std::nullopt;
    }
    ActivePiece2D destination = *active_piece;
    while (true) {
        const ActivePiece2D candidate = destination.moved(0, 1);
        if (!can_exist(candidate)) {
            return destination;
        }
        destination = candidate;
    }
}

void GameState2D::hard_drop() {
    if (game_over) {
        return;
    }
    const std::optional<ActivePiece2D> destination = hard_drop_destination();
    if (destination.has_value()) {
        active_piece = *destination;
    }
    lock_current_piece();
    if (!game_over) {
        spawn_piece(post_lock_spawn_shape.value_or(classic_i_shape_2d()));
    }
}

int GameState2D::lock_current_piece() {
    transition_geometry = {};
    transition_geometry.lock_attempted = true;
    if (!active_piece.has_value()) {
        game_over = true;
        game_over_reason = "no_active_piece";
        return 0;
    }

    const int color_id = active_piece->shape.color_id;
    for (const Coord2D& cell : active_piece->cells()) {
        if (cell.y < 0) {
            game_over = true;
            game_over_reason = "out_of_bounds";
            active_piece.reset();
            return 0;
        }
        board.set_cell(cell, color_id);
        transition_geometry.inserted_cells.push_back({{cell.x, cell.y}, color_id});
    }
    active_piece.reset();

    transition_geometry.lock_completed = true;
    const int cleared = board.clear_full_lines(&transition_geometry);
    lines += cleared;
    int clear_score = 0;
    if (cleared == 1) {
        clear_score = 40;
    } else if (cleared == 2) {
        clear_score = 100 + 80;
    } else if (cleared == 3) {
        clear_score = 300 + 240;
    } else if (cleared == 4) {
        clear_score = 1200 + 600;
    } else if (cleared > 4) {
        clear_score = 1200 + (cleared - 4) * 400 + 900;
    }
    score =
        award_clear_cleanup(score, static_cast<std::int64_t>(lock_piece_points) + clear_score,
                            board_clear_bonus, cleared, board.cells().empty(), transition_geometry);
    return cleared;
}

void GameState2D::spawn_piece(const PieceShape2D& shape) {
    if (game_over) {
        return;
    }
    if (shape.blocks.empty()) {
        game_over = true;
        game_over_reason = "spawn_blocked";
        return;
    }
    active_piece = ActivePiece2D{shape, canonical_spawn_pose_2d(board.width(), shape), 0};
    if (!can_exist(*active_piece)) {
        game_over = true;
        game_over_reason = "spawn_blocked";
        active_piece.reset();
        return;
    }
    ActivePiece2D entry_probe = *active_piece;
    for (int step = 0; step <= board.height(); ++step) {
        bool has_visible_cell = false;
        for (const Coord2D& cell : entry_probe.cells()) {
            if (cell.y >= 0) {
                has_visible_cell = true;
                break;
            }
        }
        if (has_visible_cell) {
            return;
        }
        const ActivePiece2D next_probe = entry_probe.moved(0, 1);
        if (!can_exist(next_probe)) {
            game_over = true;
            game_over_reason = "spawn_blocked";
            active_piece.reset();
            return;
        }
        entry_probe = next_probe;
    }
    game_over = true;
    game_over_reason = "spawn_blocked";
    active_piece.reset();
}

Coord2D canonical_spawn_pose_2d(int width, const PieceShape2D& shape) {
    if (shape.blocks.empty()) {
        return {};
    }
    int min_x = shape.blocks.front().x;
    int max_x = min_x;
    int min_y = shape.blocks.front().y;
    for (const Coord2D& block : shape.blocks) {
        min_x = std::min(min_x, block.x);
        max_x = std::max(max_x, block.x);
        min_y = std::min(min_y, block.y);
    }
    const int span_x = max_x - min_x + 1;
    return {(width - span_x) / 2 - min_x, -2 - min_y};
}

bool canonical_spawn_viable_2d(int width, int height, const PieceShape2D& shape) {
    if (width <= 0 || height <= 0 || shape.blocks.empty()) {
        return false;
    }
    ActivePiece2D probe{shape, canonical_spawn_pose_2d(width, shape), 0};
    const auto can_exist_on_empty_board = [width, height](const ActivePiece2D& piece) {
        for (const Coord2D& cell : piece.cells()) {
            if (cell.x < 0 || cell.x >= width || cell.y >= height) {
                return false;
            }
        }
        return true;
    };
    if (!can_exist_on_empty_board(probe)) {
        return false;
    }
    for (int step = 0; step <= height; ++step) {
        for (const Coord2D& cell : probe.cells()) {
            if (cell.y >= 0) {
                return true;
            }
        }
        probe = probe.moved(0, 1);
        if (!can_exist_on_empty_board(probe)) {
            return false;
        }
    }
    return false;
}

CommandResult2D GameStepper2D::apply(GameState2D& state, const GameCommand2D& command) {
    CommandResult2D result;
    result.active_cells_before = state.active_cells();
    const int locked_before = static_cast<int>(state.board.cells().size());
    if (command.kind == GameCommandKind2D::Move) {
        result.return_value = state.try_move(command.dx, command.dy);
    } else if (command.kind == GameCommandKind2D::SoftDrop) {
        result.return_value = state.try_soft_drop();
    } else if (command.kind == GameCommandKind2D::HardDrop) {
        state.hard_drop();
        result.return_value = std::nullopt;
    } else if (command.kind == GameCommandKind2D::Rotate) {
        state.try_rotate(command.dx);
        result.return_value = std::nullopt;
    }
    const int locked_after = static_cast<int>(state.board.cells().size());
    result.locked_cell_delta = locked_after - locked_before;
    return result;
}

PieceShape2D trace_domino_shape_2d() {
    return {"TRACE_2D", {{0, 0}, {1, 0}}, 8};
}

PieceShape2D trace_dot_shape_2d() {
    return {"TRACE_2D", {{0, 0}}, 8};
}

PieceShape2D trace_t_shape_2d() {
    return {"TRACE_2D", {{-1, 0}, {0, 0}, {1, 0}, {0, 1}}, 8};
}

PieceShape2D classic_i_shape_2d() {
    return {"I", {{-1, 0}, {0, 0}, {1, 0}, {2, 0}}, 1};
}

PieceShape2D classic_s_shape_2d() {
    return {"S", {{0, 0}, {1, 0}, {-1, 1}, {0, 1}}, 4};
}

GameState2D make_builtin_plain_2d_initial_state() {
    GameState2D state(6, 6);
    state.active_piece = ActivePiece2D{trace_domino_shape_2d(), {2, 3}, 0};
    return state;
}

std::vector<GameCommand2D> builtin_plain_2d_commands() {
    return {
        {"move_right", GameCommandKind2D::Move, 1, 0},
        {"soft_drop", GameCommandKind2D::SoftDrop, 0, 1},
        {"hard_drop", GameCommandKind2D::HardDrop, 0, 0},
    };
}

} // namespace tet4d::core
