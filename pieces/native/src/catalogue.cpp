#include "tet4d_pieces/catalogue.hpp"

#include "tet4d_pieces/generated/debug_blocks.hpp"
#include "tet4d_pieces/generated/piece_sets.hpp"

#include <algorithm>
#include <cstddef>
#include <initializer_list>
#include <utility>

namespace tet4d::pieces {
namespace {

constexpr std::string_view kClassic = "classic";
constexpr std::string_view kEmbedded2d = "embedded_2d";
constexpr std::string_view kNative3d = "native_3d";
constexpr std::string_view kEmbedded3d = "embedded_3d";
constexpr std::string_view kStandard4d5 = "standard_4d_5";
constexpr std::string_view kStandard4d6 = "standard_4d_6";
constexpr std::string_view kStandard4d7 = "standard_4d_7";
constexpr std::string_view kBalanced4d = "balanced_4d";
constexpr std::string_view kFiveCell4d = "five_cell_4d";
constexpr std::string_view kLargeDebug3d = "large_debug_3d";
constexpr std::string_view kLargeDebug4d = "large_debug_4d";
constexpr std::string_view kEmbedded2dSuffix = "_E2";
// Gravity runs along axis 1; debug recipes cap that axis by height.
constexpr int kGravityAxis = 1;

Shape classic(std::string name, std::initializer_list<std::initializer_list<int>> cells,
              int color_id) {
    Shape shape{std::move(name), {}, color_id};
    for (const auto& cell : cells) {
        shape.cells.emplace_back(cell);
    }
    return shape;
}

// The classic tetrominoes. PR 1 of the debug-block plan moves them into
// pieces/config/piece_sets.json with the Python copy.
std::vector<Shape> classic_tetrominoes() {
    return {
        classic("I", {{-1, 0}, {0, 0}, {1, 0}, {2, 0}}, 1),
        classic("O", {{0, 0}, {1, 0}, {0, 1}, {1, 1}}, 2),
        classic("T", {{-1, 0}, {0, 0}, {1, 0}, {0, 1}}, 3),
        classic("S", {{0, 0}, {1, 0}, {-1, 1}, {0, 1}}, 4),
        classic("Z", {{-1, 0}, {0, 0}, {0, 1}, {1, 1}}, 5),
        classic("J", {{-1, 0}, {-1, 1}, {0, 0}, {1, 0}}, 6),
        classic("L", {{-1, 0}, {0, 0}, {1, 0}, {1, 1}}, 7),
    };
}

// Append zero coordinates so every cell has `dimension` axes.
Shape embedded(const Shape& source, int dimension, std::string_view suffix) {
    Shape shape{source.name + std::string(suffix), source.cells, source.color_id};
    for (Cell& cell : shape.cells) {
        cell.resize(static_cast<std::size_t>(dimension), 0);
    }
    return shape;
}

std::vector<Shape> embedded_all(const std::vector<Shape>& sources, int dimension,
                                std::string_view suffix) {
    std::vector<Shape> shapes;
    shapes.reserve(sources.size());
    for (const Shape& source : sources) {
        shapes.push_back(embedded(source, dimension, suffix));
    }
    return shapes;
}

template <std::size_t N>
std::vector<Shape> generated_shapes(const generated::ShapeRecord (&records)[N],
                                    const int* values, int source_dimension) {
    std::vector<Shape> shapes;
    shapes.reserve(N);
    for (const generated::ShapeRecord& record : records) {
        Shape shape{record.name, {}, record.color_id};
        const int* first = values + record.first_value;
        for (int cell = 0; cell < record.cell_count; ++cell) {
            const int* begin = first + cell * source_dimension;
            shape.cells.emplace_back(begin, begin + source_dimension);
        }
        shapes.push_back(std::move(shape));
    }
    return shapes;
}

std::vector<Shape> pieces_3d() {
    return generated_shapes(generated::PIECES_3D, generated::PIECES_3D_VALUES,
                            generated::PIECES_3D_DIMENSION);
}

std::vector<Shape> pieces_4d_5() {
    return generated_shapes(generated::PIECES_4D_5, generated::PIECES_4D_5_VALUES,
                            generated::PIECES_4D_5_DIMENSION);
}

std::vector<Shape> pieces_4d_6() {
    return generated_shapes(generated::PIECES_4D_6, generated::PIECES_4D_6_VALUES,
                            generated::PIECES_4D_6_DIMENSION);
}

std::vector<Shape> pieces_4d_7() {
    return generated_shapes(generated::PIECES_4D_7, generated::PIECES_4D_7_VALUES,
                            generated::PIECES_4D_7_DIMENSION);
}

std::vector<Shape> pieces_4d_balanced() {
    return generated_shapes(generated::PIECES_4D_BALANCED, generated::PIECES_4D_BALANCED_VALUES,
                            generated::PIECES_4D_BALANCED_DIMENSION);
}

std::vector<Shape> pieces_4d_five_cell() {
    return generated_shapes(generated::PIECES_4D_FIVE_CELL, generated::PIECES_4D_FIVE_CELL_VALUES,
                            generated::PIECES_4D_FIVE_CELL_DIMENSION);
}

// Expand every debug recipe to a box sized from the board: the gravity axis is
// capped at the recipe height, every other axis is ceil(extent / divisor).
std::vector<Shape> large_debug_blocks(int dimension, const std::vector<int>& board_shape) {
    if (board_shape.size() != static_cast<std::size_t>(dimension) ||
        std::any_of(board_shape.begin(), board_shape.end(), [](int n) { return n <= 0; })) {
        return {};
    }
    std::vector<Shape> pieces;
    for (const auto& recipe : generated::DEBUG_BLOCKS) {
        std::vector<int> spans = board_shape;
        for (int axis = 0; axis < dimension; ++axis) {
            spans[axis] = axis == kGravityAxis
                              ? std::min(spans[axis], recipe.height)
                              : 1 + (spans[axis] - 1) / recipe.transverse_divisor;
        }
        Shape piece{recipe.name, {}, recipe.color_id};
        Cell cell(static_cast<std::size_t>(dimension), 0);
        bool done = false;
        while (!done) {
            piece.cells.push_back(cell);
            for (int axis = 0; axis < dimension; ++axis) {
                if (++cell[axis] < spans[axis]) {
                    break;
                }
                cell[axis] = 0;
                if (axis == dimension - 1) {
                    done = true;
                }
            }
        }
        pieces.push_back(std::move(piece));
    }
    return pieces;
}

} // namespace

const std::vector<Shape>& piece_set_2d(std::string_view piece_set_id) {
    static const std::vector<Shape> classic_set = classic_tetrominoes();
    static const std::vector<Shape> empty;
    return piece_set_id == kClassic ? classic_set : empty;
}

const std::vector<PieceSet>& production_sets_nd() {
    static const std::vector<PieceSet> sets = [] {
        const std::vector<Shape>& classic_set = piece_set_2d(kClassic);
        const std::vector<Shape> shapes_3d = pieces_3d();
        return std::vector<PieceSet>{
            {3, std::string(kEmbedded2d), embedded_all(classic_set, 3, kEmbedded2dSuffix)},
            {3, std::string(kNative3d), embedded_all(shapes_3d, 3, "")},
            {4, std::string(kEmbedded2d), embedded_all(classic_set, 4, kEmbedded2dSuffix)},
            {4, std::string(kEmbedded3d), embedded_all(shapes_3d, 4, "")},
            {4, std::string(kStandard4d5), pieces_4d_5()},
            {4, std::string(kBalanced4d), pieces_4d_balanced()},
            {4, std::string(kFiveCell4d), pieces_4d_five_cell()},
            {4, std::string(kStandard4d6), pieces_4d_6()},
            {4, std::string(kStandard4d7), pieces_4d_7()},
        };
    }();
    return sets;
}

bool is_board_relative_set(int dimension, std::string_view piece_set_id) {
    return (dimension == 3 && piece_set_id == kLargeDebug3d) ||
           (dimension == 4 && piece_set_id == kLargeDebug4d);
}

std::vector<Shape> piece_set_nd(int dimension, std::string_view piece_set_id,
                                const std::vector<int>& board_shape) {
    if (is_board_relative_set(dimension, piece_set_id)) {
        return large_debug_blocks(dimension, board_shape);
    }
    for (const PieceSet& set : production_sets_nd()) {
        if (set.dimension == dimension && set.piece_set_id == piece_set_id) {
            return set.pieces;
        }
    }
    return {};
}

bool is_supported_set(int dimension, std::string_view piece_set_id) {
    if (dimension == 2) {
        return piece_set_id == kClassic;
    }
    return is_board_relative_set(dimension, piece_set_id) ||
           !piece_set_nd(dimension, piece_set_id).empty();
}

bool is_known_set(std::string_view piece_set_id) {
    if (piece_set_id == kClassic || piece_set_id == kLargeDebug3d ||
        piece_set_id == kLargeDebug4d) {
        return true;
    }
    const std::vector<PieceSet>& sets = production_sets_nd();
    return std::any_of(sets.begin(), sets.end(), [piece_set_id](const PieceSet& set) {
        return set.piece_set_id == piece_set_id;
    });
}

} // namespace tet4d::pieces
