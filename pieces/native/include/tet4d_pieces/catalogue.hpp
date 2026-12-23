#pragma once

// tet4d_pieces native catalogue: the public C++ API of the piece module.
// Standard library only; it must not include tet4d_core or Godot headers.

#include <string>
#include <string_view>
#include <vector>

namespace tet4d::pieces {

// One cell: as many coordinates as the shape's dimension.
using Cell = std::vector<int>;

struct Shape {
    std::string name;
    std::vector<Cell> cells;
    int color_id = 0;
};

struct PieceSet {
    int dimension = 0;
    std::string piece_set_id;
    std::vector<Shape> pieces;
};

// The 2D sets the native runtime offers: "classic" gives the 7 tetrominoes;
// any other id gives an empty list.
const std::vector<Shape>& piece_set_2d(std::string_view piece_set_id);

// Fixed 3D and 4D sets, in catalogue order.
const std::vector<PieceSet>& production_sets_nd();

// True for sets whose pieces are sized from the board (Large Debug Blocks).
bool is_board_relative_set(int dimension, std::string_view piece_set_id);

// The pieces of one 3D or 4D set. Board-relative sets need `board_shape`
// with one positive extent per axis and return no pieces otherwise; fixed
// sets ignore it. Unknown sets return no pieces.
std::vector<Shape> piece_set_nd(int dimension, std::string_view piece_set_id,
                                const std::vector<int>& board_shape = {});

// Whether `dimension` offers `piece_set_id` in the native runtime.
bool is_supported_set(int dimension, std::string_view piece_set_id);

// Whether any dimension offers `piece_set_id` in the native runtime.
bool is_known_set(std::string_view piece_set_id);

} // namespace tet4d::pieces
