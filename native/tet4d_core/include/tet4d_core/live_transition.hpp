#pragma once

#include <cstdint>
#include <limits>
#include <string>
#include <vector>

namespace tet4d::core {
// Owned presentation metadata only. Excluded from canonical state/hash/RNG.
struct TransitionCell {
    std::vector<int> position;
    int color_id = 0;
};
struct TransitionSurvivor {
    std::vector<int> source;
    std::vector<int> destination;
    int color_id = 0;
};
struct TransitionGeometry {
    bool lock_attempted = false;
    bool lock_completed = false;
    bool board_cleared = false;
    int cleanup_bonus = 0;
    std::vector<TransitionCell> inserted_cells;
    int gravity_axis = 1;
    std::vector<int> layers;
    std::vector<TransitionCell> cleared_cells;
    std::vector<TransitionSurvivor> survivors;
};
struct LiveTransitionReceipt {
    std::int64_t revision = 0;
    bool valid = false;
    std::string command;
    std::string outcome;
    bool pre_terminal = false;
    bool post_terminal = false;
    std::string terminal_reason;
    TransitionGeometry geometry;
    std::vector<int> drop_source;
    std::vector<int> drop_destination;
    bool hold_accepted = false;
    bool hold_spawned = false;
    std::string outgoing_piece;
    std::string incoming_piece;
    bool hold_available_before = false;
    bool hold_available_after = false;
    // Counter exhaustion suppresses presentation only; never wraps or gates play.
    void begin(const std::string& action, bool terminal) {
        const auto previous = revision;
        *this = {};
        revision = previous;
        if (previous == std::numeric_limits<std::int64_t>::max()) {
            return;
        }
        ++revision;
        valid = true;
        command = action;
        pre_terminal = terminal;
    }
};
} // namespace tet4d::core
