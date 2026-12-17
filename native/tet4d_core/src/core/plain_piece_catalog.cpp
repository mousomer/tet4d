#include "tet4d_core/plain_piece_catalog.hpp"

#include "tet4d_pieces/catalogue.hpp"

#include <string_view>
#include <utility>

// Adapter between the independent piece module (pieces/, tet4d_pieces) and the
// core's piece types. Piece data and piece building live in the module; this
// file only converts shapes and keeps the core's catalogue signatures.

namespace tet4d::core {
namespace {

PieceShape2D to_shape_2d(const pieces::Shape& shape) {
    PieceShape2D result{shape.name, {}, shape.color_id};
    result.blocks.reserve(shape.cells.size());
    for (const pieces::Cell& cell : shape.cells) {
        result.blocks.push_back({cell.at(0), cell.at(1)});
    }
    return result;
}

PieceShapeND to_shape_nd(const pieces::Shape& shape) {
    PieceShapeND result{shape.name, {}, shape.color_id};
    result.blocks.reserve(shape.cells.size());
    for (const pieces::Cell& cell : shape.cells) {
        result.blocks.push_back({cell});
    }
    return result;
}

std::vector<PieceShapeND> to_shapes_nd(const std::vector<pieces::Shape>& shapes) {
    std::vector<PieceShapeND> result;
    result.reserve(shapes.size());
    for (const pieces::Shape& shape : shapes) {
        result.push_back(to_shape_nd(shape));
    }
    return result;
}

std::vector<PieceShape2D> to_shapes_2d(const std::vector<pieces::Shape>& shapes) {
    std::vector<PieceShape2D> result;
    result.reserve(shapes.size());
    for (const pieces::Shape& shape : shapes) {
        result.push_back(to_shape_2d(shape));
    }
    return result;
}

PieceShape2D classic_shape_2d(std::string_view name) {
    for (const PieceShape2D& shape : plain_piece_catalog_2d("classic")) {
        if (shape.name == name) {
            return shape;
        }
    }
    return {};
}

} // namespace

PieceShape2D classic_i_shape_2d() {
    return classic_shape_2d("I");
}

PieceShape2D classic_s_shape_2d() {
    return classic_shape_2d("S");
}

const std::vector<PieceShape2D>& plain_piece_catalog_2d(std::string_view piece_set_id) {
    static const std::vector<PieceShape2D> classic =
        to_shapes_2d(pieces::piece_set_2d("classic"));
    static const std::vector<PieceShape2D> empty;
    return piece_set_id == "classic" ? classic : empty;
}

const std::vector<ProductionPieceSetND>& production_piece_catalogs_nd() {
    static const std::vector<ProductionPieceSetND> catalogs = [] {
        std::vector<ProductionPieceSetND> result;
        for (const pieces::PieceSet& set : pieces::production_sets_nd()) {
            result.push_back({set.dimension, set.piece_set_id, to_shapes_nd(set.pieces)});
        }
        return result;
    }();
    return catalogs;
}

std::vector<PieceShapeND> plain_piece_catalog_nd(int dimension, std::string_view piece_set_id,
                                                 const std::vector<int>& board_shape) {
    if (pieces::is_board_relative_set(dimension, piece_set_id)) {
        return to_shapes_nd(pieces::piece_set_nd(dimension, piece_set_id, board_shape));
    }
    for (const ProductionPieceSetND& catalog : production_piece_catalogs_nd()) {
        if (catalog.dimension == dimension && catalog.piece_set_id == piece_set_id) {
            return catalog.pieces;
        }
    }
    return {};
}

std::vector<PieceShapeND> legacy_live_piece_sequence_for_dimension(int dimension) {
    if (dimension == 4) {
        return {trace_shape_4d(), standard_stair_shape_4d(), trace_rotation_shape_4d(),
                trace_single_shape_4d(), trace_spawn_blocked_shape_4d()};
    }
    return dimension == 3 ? plain_piece_catalog_nd(3, "native_3d") : std::vector<PieceShapeND>{};
}

bool is_supported_live_piece_set(int dimension, std::string_view piece_set_id) {
    return pieces::is_supported_set(dimension, piece_set_id);
}

bool is_known_live_piece_set(std::string_view piece_set_id) {
    return pieces::is_known_set(piece_set_id);
}

} // namespace tet4d::core
