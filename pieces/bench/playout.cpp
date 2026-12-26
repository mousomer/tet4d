// Plays 4D piece sets with a bot so sets can be compared on evidence.
//
// Rules copied from native/tet4d_core/src/core/plain_nd.cpp: quarter-turns use
// the same pivot rule, there are no wall kicks, bags are shuffled, every full
// layer clears at once and survivors fall by the number of layers cleared below
// them. Two simplifications: a piece is always turned and moved above the stack
// before it drops (no sliding under overhangs), and there is no hold.
//
// Standard library only. Input on stdin, one JSON object per line on stdout;
// pieces/bench/compare_sets.py owns both formats.

#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <random>
#include <set>
#include <string>
#include <thread>
#include <vector>

namespace {

constexpr int AXES = 4;
constexpr int GRAVITY = 1;
constexpr int FEATURES = 6;
using Cell = std::array<int, AXES>;
using Cells = std::vector<Cell>;
using Weights = std::array<double, FEATURES>;

int round_half_even(double value) {
    const double lower = std::floor(value);
    const double fraction = value - lower;
    if (fraction < 0.5 - 1e-9) {
        return static_cast<int>(lower);
    }
    if (fraction > 0.5 + 1e-9) {
        return static_cast<int>(std::ceil(value));
    }
    const int even = static_cast<int>(lower);
    return even % 2 == 0 ? even : static_cast<int>(std::ceil(value));
}

// One quarter-turn in plane (a, b), as rotate_blocks_nd does it.
Cells turned(const Cells& cells, int a, int b) {
    int min_a = cells[0][a], max_a = min_a, min_b = cells[0][b], max_b = min_b;
    double mean_a = 0, mean_b = 0;
    for (const Cell& cell : cells) {
        min_a = std::min(min_a, cell[a]);
        max_a = std::max(max_a, cell[a]);
        min_b = std::min(min_b, cell[b]);
        max_b = std::max(max_b, cell[b]);
        mean_a += cell[a];
        mean_b += cell[b];
    }
    double pivot_a = (min_a + max_a) / 2.0, pivot_b = (min_b + max_b) / 2.0;
    if ((max_a - min_a) % 2 != (max_b - min_b) % 2) {
        mean_a /= static_cast<double>(cells.size());
        mean_b /= static_cast<double>(cells.size());
        double best = 1e300;
        for (const Cell& cell : cells) {
            const double da = cell[a] - mean_a, db = cell[b] - mean_b;
            if (da * da + db * db < best) {
                best = da * da + db * db;
                pivot_a = cell[a];
                pivot_b = cell[b];
            }
        }
    }
    Cells result = cells;
    for (Cell& cell : result) {
        const double rel_a = cell[a] - pivot_a, rel_b = cell[b] - pivot_b;
        cell[a] = round_half_even(rel_b + pivot_a);
        cell[b] = round_half_even(-rel_a + pivot_b);
    }
    return result;
}

Cell lows(const Cells& cells) {
    Cell low = cells[0];
    for (const Cell& cell : cells) {
        for (int axis = 0; axis < AXES; ++axis) {
            low[axis] = std::min(low[axis], cell[axis]);
        }
    }
    return low;
}

Cell highs(const Cells& cells) {
    Cell high = cells[0];
    for (const Cell& cell : cells) {
        for (int axis = 0; axis < AXES; ++axis) {
            high[axis] = std::max(high[axis], cell[axis]);
        }
    }
    return high;
}

Cells shifted(Cells cells, const Cell& by, int sign = 1) {
    for (Cell& cell : cells) {
        for (int axis = 0; axis < AXES; ++axis) {
            cell[axis] += sign * by[axis];
        }
    }
    return cells;
}

struct Board {
    Cell dims{};
    int columns = 0;
    std::vector<std::array<int, 6>> neighbours; // per column; `columns` is a wall
    int column(int x, int z, int w) const { return x + dims[0] * (z + dims[2] * w); }
    explicit Board(const Cell& size) : dims(size), columns(size[0] * size[2] * size[3]) {
        neighbours.resize(static_cast<std::size_t>(columns));
        for (int w = 0; w < dims[3]; ++w) {
            for (int z = 0; z < dims[2]; ++z) {
                for (int x = 0; x < dims[0]; ++x) {
                    neighbours[static_cast<std::size_t>(column(x, z, w))] = {
                        x > 0 ? column(x - 1, z, w) : columns,
                        x + 1 < dims[0] ? column(x + 1, z, w) : columns,
                        z > 0 ? column(x, z - 1, w) : columns,
                        z + 1 < dims[2] ? column(x, z + 1, w) : columns,
                        w > 0 ? column(x, z, w - 1) : columns,
                        w + 1 < dims[3] ? column(x, z, w + 1) : columns};
                }
            }
        }
    }
};

struct Pose {
    int turns = 0;     // fewest quarter-turns from spawn
    int height = 0;    // extent along gravity
    int positions = 0; // legal places above an empty floor
    struct Column {
        int offset;          // lowest cell above the piece's base
        int top;             // highest cell above the piece's base
        std::vector<int> up; // every cell above the base
        std::array<int, 6> beside; // piece column on each side, or -1
    };
    std::vector<Column> columns;
    std::vector<std::vector<int>> places; // board column per piece column
};

struct Piece {
    int cells = 0;
    int orientations = 0; // poses on an unlimited board
    std::vector<Pose> poses;
};

bool fits_walls(const Board& board, const Cells& cells) {
    for (const Cell& cell : cells) {
        for (int axis = 0; axis < AXES; ++axis) {
            if (axis != GRAVITY && (cell[axis] < 0 || cell[axis] >= board.dims[axis])) {
                return false;
            }
        }
    }
    return true;
}

Pose make_pose(const Board& board, const Cells& normal, int turns) {
    Pose pose;
    pose.turns = turns;
    const Cell high = highs(normal);
    pose.height = high[GRAVITY] + 1;
    std::map<std::array<int, 3>, std::vector<int>> columns;
    for (const Cell& cell : normal) {
        // Y grows downwards in the game; count upwards from the piece's base.
        columns[{cell[0], cell[2], cell[3]}].push_back(high[GRAVITY] - cell[GRAVITY]);
    }
    std::vector<std::array<int, 3>> keys;
    for (auto& [key, up] : columns) {
        std::sort(up.begin(), up.end());
        pose.columns.push_back({up.front(), up.back(), up, {}});
        keys.push_back(key);
    }
    for (std::size_t i = 0; i < keys.size(); ++i) {
        for (int side = 0; side < 6; ++side) {
            auto key = keys[i];
            key[static_cast<std::size_t>(side / 2)] += side % 2 ? 1 : -1;
            const auto found = std::find(keys.begin(), keys.end(), key);
            pose.columns[i].beside[static_cast<std::size_t>(side)] =
                found == keys.end() ? -1 : static_cast<int>(found - keys.begin());
        }
    }
    for (int w = 0; w + high[3] < board.dims[3]; ++w) {
        for (int z = 0; z + high[2] < board.dims[2]; ++z) {
            for (int x = 0; x + high[0] < board.dims[0]; ++x) {
                std::vector<int> place;
                for (const auto& key : keys) {
                    place.push_back(board.column(x + key[0], z + key[1], w + key[2]));
                }
                pose.places.push_back(std::move(place));
            }
        }
    }
    pose.positions = static_cast<int>(pose.places.size());
    return pose;
}

int free_orientations(const Cells& shape) {
    std::set<Cells> seen;
    std::vector<Cells> queue;
    auto visit = [&](Cells cells) {
        cells = shifted(cells, lows(cells), -1);
        std::sort(cells.begin(), cells.end());
        if (seen.insert(cells).second) {
            queue.push_back(cells);
        }
    };
    visit(shape);
    for (std::size_t i = 0; i < queue.size(); ++i) {
        for (int a = 0; a < AXES; ++a) {
            for (int b = a + 1; b < AXES; ++b) {
                visit(turned(queue[i], a, b));
            }
        }
    }
    return static_cast<int>(seen.size());
}

// Every orientation the player can reach above the stack, with the fewest turns.
Piece make_piece(const Board& board, const Cells& shape) {
    Piece piece;
    piece.cells = static_cast<int>(shape.size());
    piece.orientations = free_orientations(shape);
    // Key: cells in block order (the pivot rule depends on it) with zero minima.
    std::map<Cells, int> turns;
    std::vector<Cells> layer{shifted(shape, lows(shape), -1)};
    turns[layer[0]] = 0;
    if (!fits_walls(board, layer[0])) {
        return piece;
    }
    for (int depth = 1; !layer.empty(); ++depth) {
        std::vector<Cells> next;
        for (const Cells& cells : layer) {
            const Cell high = highs(cells);
            for (int a = 0; a < AXES; ++a) {
                for (int b = a + 1; b < AXES; ++b) {
                    for (int steps : {1, 3}) {
                        Cells result = cells;
                        for (int step = 0; step < steps; ++step) {
                            result = turned(result, a, b);
                        }
                        Cells normal = shifted(result, lows(result), -1);
                        if (turns.count(normal)) {
                            continue;
                        }
                        bool legal = false;
                        for (int x = 0; x + high[0] < board.dims[0] && !legal; ++x) {
                            for (int z = 0; z + high[2] < board.dims[2] && !legal; ++z) {
                                for (int w = 0; w + high[3] < board.dims[3] && !legal; ++w) {
                                    legal = fits_walls(board, shifted(result, {x, 0, z, w}));
                                }
                            }
                        }
                        if (legal) {
                            turns[normal] = depth;
                            next.push_back(normal);
                        }
                    }
                }
            }
        }
        layer = std::move(next);
    }
    std::map<Cells, int> fewest;
    for (const auto& [ordered, count] : turns) {
        Cells sorted = ordered;
        std::sort(sorted.begin(), sorted.end());
        auto [entry, added] = fewest.emplace(sorted, count);
        if (!added) {
            entry->second = std::min(entry->second, count);
        }
    }
    for (const auto& [cells, count] : fewest) {
        piece.poses.push_back(make_pose(board, cells, count));
    }
    std::stable_sort(piece.poses.begin(), piece.poses.end(),
                     [](const Pose& a, const Pose& b) { return a.turns < b.turns; });
    return piece;
}

struct Result {
    int pieces = 0;
    int placed_cells = 0;
    int cleared_cells = 0;
    int layers = 0;
    double holes = 0;  // mean covered empty cells after each lock
    double height = 0; // mean stack height after each lock
    bool survived = false;
};

struct Game {
    const Board& board;
    std::size_t levels;       // counted up from the floor
    std::size_t width;        // columns plus one always-filled wall
    std::vector<char> filled; // [level * width + column]
    std::vector<int> count;   // filled cells per level
    std::vector<int> top;     // stack height per column
    int holes = 0;

    explicit Game(const Board& b)
        : board(b), levels(static_cast<std::size_t>(b.dims[GRAVITY] + 1)),
          width(static_cast<std::size_t>(b.columns) + 1), filled(levels * width, 0),
          count(levels, 0), top(static_cast<std::size_t>(b.columns), 0) {
        for (std::size_t level = 0; level < levels; ++level) {
            filled[level * width + width - 1] = 1;
        }
    }

    int landing(const Pose& pose, const std::vector<int>& place) const {
        int base = 0;
        for (std::size_t i = 0; i < place.size(); ++i) {
            base = std::max(base, top[static_cast<std::size_t>(place[i])] - pose.columns[i].offset);
        }
        return base;
    }

    // Cost terms of one placement; lower is better except cleared and contact.
    std::array<double, FEATURES> features(const Pose& pose, const std::vector<int>& place,
                                          int base) const {
        double height = 0, holes_added = 0, bump = 0, contact = 0;
        int peak = 0, cleared = 0;
        std::array<int, 8> added{};
        for (std::size_t i = 0; i < place.size(); ++i) {
            const auto& column = pose.columns[i];
            const auto here = static_cast<std::size_t>(place[i]);
            const int new_top = base + column.top + 1;
            peak = std::max(peak, new_top);
            holes_added += new_top - top[here] - static_cast<int>(column.up.size());
            for (int up : column.up) {
                const auto level = static_cast<std::size_t>(base + up);
                height += static_cast<double>(level);
                ++added[static_cast<std::size_t>(up)];
                contact += level == 0 || filled[(level - 1) * width + here] ? 1 : 0;
                const char* row = &filled[level * width];
                for (int side : board.neighbours[here]) {
                    contact += row[side];
                }
            }
            for (std::size_t side = 0; side < 6; ++side) {
                const int next = board.neighbours[here][side];
                if (next == board.columns) {
                    continue;
                }
                const int side_top = top[static_cast<std::size_t>(next)];
                const int before = std::abs(side_top - top[here]);
                const int beside = column.beside[side];
                if (beside < 0) {
                    bump += std::abs(side_top - new_top) - before;
                } else {
                    // Both columns visit this pair, so each counts half.
                    const int other = base + pose.columns[static_cast<std::size_t>(beside)].top + 1;
                    bump += 0.5 * (std::abs(other - new_top) - before);
                }
            }
        }
        for (int up = 0; up < pose.height; ++up) {
            const auto level = static_cast<std::size_t>(base + up);
            cleared += count[level] + added[static_cast<std::size_t>(up)] == board.columns;
        }
        return {height, holes_added, bump, static_cast<double>(peak),
                static_cast<double>(cleared), contact};
    }

    int lock(const Pose& pose, const std::vector<int>& place, int base) {
        for (std::size_t i = 0; i < place.size(); ++i) {
            for (int up : pose.columns[i].up) {
                const auto level = static_cast<std::size_t>(base + up);
                filled[level * width + static_cast<std::size_t>(place[i])] = 1;
                ++count[level];
            }
        }
        int cleared = 0;
        std::size_t write = 0;
        for (std::size_t read = 0; read < levels; ++read) {
            if (count[read] == board.columns) {
                ++cleared;
                continue;
            }
            if (write != read) {
                std::copy_n(&filled[read * width], width, &filled[write * width]);
                count[write] = count[read];
            }
            ++write;
        }
        for (; write < levels; ++write) {
            std::fill_n(&filled[write * width], width - 1, 0);
            count[write] = 0;
        }
        holes = 0;
        for (std::size_t column = 0; column < top.size(); ++column) {
            std::size_t height = levels;
            while (height > 0 && !filled[(height - 1) * width + column]) {
                --height;
            }
            top[column] = static_cast<int>(height);
            for (std::size_t level = 0; level < height; ++level) {
                holes += !filled[level * width + column];
            }
        }
        return cleared;
    }
};

// One placement in board coordinates, so the game engine can replay it.
void write_move(std::ostream& out, const Board& board, int piece, const Pose& pose,
                const std::vector<int>& place, int base, int cleared) {
    out << "{\"piece\":" << piece << ",\"turns\":" << pose.turns << ",\"cleared\":" << cleared
        << ",\"cells\":[";
    const char* separator = "";
    for (std::size_t i = 0; i < place.size(); ++i) {
        const int x = place[i] % board.dims[0];
        const int z = place[i] / board.dims[0] % board.dims[2];
        const int w = place[i] / board.dims[0] / board.dims[2];
        for (int up : pose.columns[i].up) {
            out << separator << "[" << x << "," << board.dims[GRAVITY] - 1 - base - up << "," << z
                << "," << w << "]";
            separator = ",";
        }
    }
    out << "]}\n";
}

Result play(const Board& board, const std::vector<Piece>& pieces, const Weights& weights,
            std::uint32_t seed, int max_cells, int max_turns, double attention,
            std::ostream* trace = nullptr) {
    std::mt19937 rng(seed);
    std::uniform_real_distribution<double> glance(0, 1);
    Game game(board);
    Result result;
    std::vector<int> bag;
    while (result.placed_cells < max_cells) {
        if (bag.empty()) {
            bag.resize(pieces.size());
            std::iota(bag.begin(), bag.end(), 0);
            std::shuffle(bag.begin(), bag.end(), rng);
        }
        const int index = bag.back();
        const Piece& piece = pieces[static_cast<std::size_t>(index)];
        bag.pop_back();
        double best = 1e300;
        const Pose* best_pose = nullptr;
        const std::vector<int>* best_place = nullptr;
        int best_base = 0;
        for (const Pose& pose : piece.poses) {
            if (pose.turns > max_turns) {
                break;
            }
            // A casual player overlooks poses, but never the one in hand.
            if (pose.turns > 0 && attention < 1 && glance(rng) > attention) {
                continue;
            }
            for (const auto& place : pose.places) {
                const int base = game.landing(pose, place);
                if (base + pose.height > board.dims[GRAVITY]) {
                    continue; // would lock above the board
                }
                const auto f = game.features(pose, place, base);
                double cost = 0;
                for (std::size_t i = 0; i < f.size(); ++i) {
                    cost += weights[i] * f[i];
                }
                if (cost < best) {
                    best = cost;
                    best_pose = &pose;
                    best_place = &place;
                    best_base = base;
                }
            }
        }
        if (!best_pose) {
            return result; // topped out
        }
        const int cleared = game.lock(*best_pose, *best_place, best_base);
        if (trace) {
            write_move(*trace, board, index, *best_pose, *best_place, best_base, cleared);
        }
        ++result.pieces;
        result.placed_cells += piece.cells;
        result.layers += cleared;
        result.cleared_cells += cleared * board.columns;
        const double n = result.pieces;
        result.holes += (game.holes - result.holes) / n;
        result.height += (*std::max_element(game.top.begin(), game.top.end()) - result.height) / n;
    }
    result.survived = true;
    return result;
}

std::vector<Result> play_many(const Board& board, const std::vector<Piece>& pieces,
                              const Weights& weights, std::uint32_t first_seed, int games,
                              int max_cells, int max_turns, double attention,
                              int threads) {
    std::vector<Result> results(static_cast<std::size_t>(games));
    std::atomic<int> next{0};
    std::vector<std::thread> pool;
    for (int t = 0; t < threads; ++t) {
        pool.emplace_back([&] {
            for (int i = next++; i < games; i = next++) {
                results[static_cast<std::size_t>(i)] =
                    play(board, pieces, weights, first_seed + static_cast<std::uint32_t>(i),
                         max_cells, max_turns, attention);
            }
        });
    }
    for (auto& worker : pool) {
        worker.join();
    }
    return results;
}

// Share of the cell budget that was cleared, plus the share that was placed.
double fitness(const std::vector<Result>& results, int max_cells) {
    double total = 0;
    for (const Result& r : results) {
        total += static_cast<double>(r.cleared_cells + r.placed_cells) / max_cells;
    }
    return total / static_cast<double>(results.size());
}

// Cross-entropy search, so each set is judged with a bot tuned for that set.
Weights tune(const Board& board, const std::vector<Piece>& pieces, Weights mean, int rounds,
             int population, int games, int max_cells, int max_turns, double attention,
             int threads) {
    Weights spread;
    for (std::size_t i = 0; i < spread.size(); ++i) {
        spread[i] = std::max(0.3, std::abs(mean[i]) * 0.6);
    }
    std::mt19937 rng(20261226);
    for (int round = 0; round < rounds; ++round) {
        std::vector<std::pair<double, Weights>> scored(static_cast<std::size_t>(population));
        for (std::size_t p = 0; p < scored.size(); ++p) {
            for (std::size_t i = 0; i < mean.size(); ++i) {
                std::normal_distribution<double> noise(mean[i], spread[i]);
                scored[p].second[i] = p == 0 ? mean[i] : noise(rng);
            }
        }
        std::atomic<std::size_t> next{0};
        std::vector<std::thread> pool;
        for (int t = 0; t < threads; ++t) {
            pool.emplace_back([&] {
                for (std::size_t p = next++; p < scored.size(); p = next++) {
                    scored[p].first = fitness(
                        play_many(board, pieces, scored[p].second,
                                  1000000u + static_cast<std::uint32_t>(round) * 1000u, games,
                                  max_cells, max_turns, attention, 1),
                        max_cells);
                }
            });
        }
        for (auto& worker : pool) {
            worker.join();
        }
        std::sort(scored.begin(), scored.end(),
                  [](const auto& a, const auto& b) { return a.first > b.first; });
        const std::size_t elite = std::max<std::size_t>(3, scored.size() / 5);
        for (std::size_t i = 0; i < mean.size(); ++i) {
            double sum = 0, square = 0;
            for (std::size_t p = 0; p < elite; ++p) {
                sum += scored[p].second[i];
                square += scored[p].second[i] * scored[p].second[i];
            }
            mean[i] = sum / static_cast<double>(elite);
            spread[i] = std::sqrt(std::max(0.0, square / static_cast<double>(elite) -
                                                    mean[i] * mean[i])) +
                        0.02;
        }
    }
    return mean;
}

} // namespace

// stdin: x y z w | first_seed games max_cells max_turns attention | rounds population tune_games | set_count
// then per set: id piece_count, and per piece: cell_count followed by its cells.
// With --trace, prints every placement of each set's first game instead of the scores.
int main(int argc, char** argv) {
    const bool trace = argc > 1 && std::string(argv[1]) == "--trace";
    Cell dims{};
    int first_seed = 0, games = 0, max_cells = 0, max_turns = 0, rounds = 0, population = 0, tune_games = 0;
    int set_count = 0;
    double attention = 1;
    std::cin >> dims[0] >> dims[1] >> dims[2] >> dims[3] >> first_seed >> games >> max_cells >> max_turns >>
        attention >> rounds >> population >> tune_games >> set_count;
    const Board board(dims);
    const int threads = std::max(1, static_cast<int>(std::thread::hardware_concurrency()) - 2);
    const Weights start{0.35, 2.5, 0.35, 0.3, -4.0, -0.5};
    std::cout << std::setprecision(6);
    for (int s = 0; s < set_count; ++s) {
        std::string id;
        int piece_count = 0;
        std::cin >> id >> piece_count;
        std::vector<Piece> pieces;
        for (int p = 0; p < piece_count; ++p) {
            int cell_count = 0;
            std::cin >> cell_count;
            Cells cells(static_cast<std::size_t>(cell_count));
            for (Cell& cell : cells) {
                std::cin >> cell[0] >> cell[1] >> cell[2] >> cell[3];
            }
            pieces.push_back(make_piece(board, cells));
        }
        if (!std::cin) {
            std::cerr << "bad input\n";
            return 1;
        }
        const Weights weights = rounds > 0 ? tune(board, pieces, start, rounds, population,
                                                  tune_games, max_cells, max_turns, attention, threads)
                                           : start;
        if (trace) {
            play(board, pieces, weights, static_cast<std::uint32_t>(first_seed), max_cells, max_turns,
                 attention, &std::cout);
            continue;
        }
        const auto results =
            play_many(board, pieces, weights, static_cast<std::uint32_t>(first_seed), games, max_cells, max_turns, attention, threads);
        std::cout << "{\"set\":\"" << id << "\",\"pieces\":[";
        for (std::size_t p = 0; p < pieces.size(); ++p) {
            int turn_sum = 0, low = 99, places = 0;
            for (const Pose& pose : pieces[p].poses) {
                turn_sum += pose.turns;
                low = std::min(low, pose.height);
                places += pose.positions;
            }
            const auto reachable = pieces[p].poses.size();
            std::cout << (p ? "," : "") << "{\"cells\":" << pieces[p].cells
                      << ",\"orientations\":" << pieces[p].orientations
                      << ",\"reachable\":" << reachable << ",\"mean_turns\":"
                      << static_cast<double>(turn_sum) / std::max<std::size_t>(1, reachable)
                      << ",\"max_turns\":" << (reachable ? pieces[p].poses.back().turns : 0)
                      << ",\"min_height\":" << low << ",\"places\":" << places << "}";
        }
        std::cout << "],\"weights\":[";
        for (std::size_t i = 0; i < weights.size(); ++i) {
            std::cout << (i ? "," : "") << weights[i];
        }
        std::cout << "],\"games\":[";
        for (std::size_t g = 0; g < results.size(); ++g) {
            const Result& r = results[g];
            std::cout << (g ? "," : "") << "[" << r.pieces << "," << r.placed_cells << ","
                      << r.cleared_cells << "," << r.layers << "," << r.holes << "," << r.height
                      << "," << (r.survived ? 1 : 0) << "]";
        }
        std::cout << "]}" << std::endl;
    }
    return 0;
}
