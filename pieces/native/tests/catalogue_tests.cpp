// Standalone tests for the tet4d_pieces native catalogue.
//
//   catalogue_tests          run the checks; exit 0 when all pass
//   catalogue_tests --dump   print the catalogue as JSON for the fixture and
//                            parity tests in pieces/tests/test_native.py

#include "tet4d_pieces/catalogue.hpp"

#include <cstdio>
#include <cstdlib>
#include <string>
#include <string_view>
#include <vector>

namespace {

using tet4d::pieces::Cell;
using tet4d::pieces::PieceSet;
using tet4d::pieces::Shape;

int failures = 0;

void check(bool condition, const char* what) {
    if (!condition) {
        std::printf("FAIL: %s\n", what);
        ++failures;
    }
}

std::size_t cell_count(const std::vector<Shape>& shapes, std::string_view name) {
    for (const Shape& shape : shapes) {
        if (shape.name == name) {
            return shape.cells.size();
        }
    }
    return 0;
}

void test_classic() {
    const std::vector<Shape>& classic = tet4d::pieces::piece_set_2d("classic");
    const char* names[] = {"I", "O", "T", "S", "Z", "J", "L"};
    check(classic.size() == 7, "classic has 7 tetrominoes");
    for (std::size_t i = 0; i < classic.size() && i < 7; ++i) {
        check(classic[i].name == names[i], "classic order is I O T S Z J L");
        check(classic[i].color_id == static_cast<int>(i) + 1, "classic colours are 1..7");
        check(classic[i].cells.size() == 4, "every tetromino has 4 cells");
    }
    check(tet4d::pieces::piece_set_2d("random_cells_2d").empty(), "no native random 2D set");
}

void test_production_sets() {
    const std::vector<PieceSet>& sets = tet4d::pieces::production_sets_nd();
    check(sets.size() == 9, "nine fixed 3D/4D sets");
    for (const PieceSet& set : sets) {
        for (const Shape& shape : set.pieces) {
            for (const Cell& cell : shape.cells) {
                check(static_cast<int>(cell.size()) == set.dimension,
                      "every cell has one coordinate per axis");
            }
        }
    }
    const std::vector<Shape> embedded = tet4d::pieces::piece_set_nd(4, "embedded_2d");
    check(!embedded.empty() && embedded.front().name == "I_E2", "embedded 2D names end in _E2");
    check(tet4d::pieces::piece_set_nd(3, "standard_4d_5").empty(), "4D set is not offered in 3D");
}

void test_large_debug_blocks() {
    const std::vector<Shape> pieces = tet4d::pieces::piece_set_nd(3, "large_debug_3d", {6, 12, 6});
    check(pieces.size() == 4, "four debug recipes");
    check(cell_count(pieces, "DBG_FULL_SLAB") == 6 * 1 * 6, "full slab spans the floor");
    check(cell_count(pieces, "DBG_THICK_SLAB") == 6 * 2 * 6, "thick slab is two high");
    check(cell_count(pieces, "DBG_HALF_BLOCK") == 3 * 2 * 3, "half block halves each side");
    check(cell_count(pieces, "DBG_COLUMN") == 2 * 3 * 2, "column is ceil(extent / 4)");
    const std::vector<Shape> pieces_4d =
        tet4d::pieces::piece_set_nd(4, "large_debug_4d", {6, 12, 6, 4});
    check(cell_count(pieces_4d, "DBG_FULL_SLAB") == 6 * 1 * 6 * 4, "4D slab keeps every axis");
    check(tet4d::pieces::piece_set_nd(3, "large_debug_3d", {6, 12}).empty(),
          "a board with too few axes gives no pieces");
    check(tet4d::pieces::piece_set_nd(3, "large_debug_3d", {6, 0, 6}).empty(),
          "a zero extent gives no pieces");
    check(tet4d::pieces::is_board_relative_set(4, "large_debug_4d"), "debug blocks follow the board");
    check(!tet4d::pieces::is_board_relative_set(3, "large_debug_4d"), "4D debug set is 4D only");
}

void test_lookups() {
    check(tet4d::pieces::is_known_set("classic"), "classic is known");
    check(tet4d::pieces::is_known_set("large_debug_3d"), "large debug 3D is known");
    check(!tet4d::pieces::is_known_set("random_cells_3d"), "Python-only sets are not native");
    check(tet4d::pieces::is_supported_set(2, "classic"), "2D offers classic");
    check(!tet4d::pieces::is_supported_set(2, "native_3d"), "2D offers classic only");
    check(tet4d::pieces::is_supported_set(4, "embedded_3d"), "4D offers embedded 3D");
    check(!tet4d::pieces::is_supported_set(5, "standard_4d_5"), "no native 5D sets");
}

// ---- JSON dump ------------------------------------------------------------

void print_cells(const Shape& shape) {
    std::printf("[");
    for (std::size_t i = 0; i < shape.cells.size(); ++i) {
        std::printf("%s[", i ? "," : "");
        for (std::size_t axis = 0; axis < shape.cells[i].size(); ++axis) {
            std::printf("%s%d", axis ? "," : "", shape.cells[i][axis]);
        }
        std::printf("]");
    }
    std::printf("]");
}

void print_set(int dimension, const std::string& id, const std::vector<int>& board,
               const std::vector<Shape>& pieces, bool& first) {
    std::printf("%s{\"dimension\":%d,\"piece_set_id\":\"%s\",\"board\":[", first ? "" : ",",
                dimension, id.c_str());
    first = false;
    for (std::size_t i = 0; i < board.size(); ++i) {
        std::printf("%s%d", i ? "," : "", board[i]);
    }
    std::printf("],\"pieces\":[");
    for (std::size_t i = 0; i < pieces.size(); ++i) {
        std::printf("%s{\"name\":\"%s\",\"color_id\":%d,\"cells\":", i ? "," : "",
                    pieces[i].name.c_str(), pieces[i].color_id);
        print_cells(pieces[i]);
        std::printf("}");
    }
    std::printf("]}");
}

void dump() {
    using tet4d::pieces::piece_set_nd;
    std::printf("{\"sets\":[");
    bool first = true;
    print_set(2, "classic", {}, tet4d::pieces::piece_set_2d("classic"), first);
    for (const PieceSet& set : tet4d::pieces::production_sets_nd()) {
        print_set(set.dimension, set.piece_set_id, {}, set.pieces, first);
    }
    const std::vector<std::vector<int>> boards_3d = {{6, 12, 6}, {10, 20, 10}, {3, 4, 5}, {1, 1, 1}};
    const std::vector<std::vector<int>> boards_4d = {
        {6, 12, 6, 4}, {8, 16, 8, 8}, {2, 3, 4, 5}, {1, 1, 1, 1}};
    for (const auto& board : boards_3d) {
        print_set(3, "large_debug_3d", board, piece_set_nd(3, "large_debug_3d", board), first);
    }
    for (const auto& board : boards_4d) {
        print_set(4, "large_debug_4d", board, piece_set_nd(4, "large_debug_4d", board), first);
    }
    for (int dimension : {3, 4}) {
        for (const char* id : {"embedded_2d", "native_3d", "embedded_3d", "standard_4d_5",
                               "balanced_4d", "five_cell_4d", "standard_4d_6",
                               "standard_4d_7"}) {
            print_set(dimension, std::string("lookup:") + id, {}, piece_set_nd(dimension, id),
                      first);
        }
    }
    const std::vector<std::vector<int>> invalid = {{6, 12}, {6, 0, 6}};
    for (const auto& board : invalid) {
        print_set(3, "large_debug_3d", board, piece_set_nd(3, "large_debug_3d", board), first);
    }
    print_set(4, "large_debug_3d", {6, 12, 6, 4}, piece_set_nd(4, "large_debug_3d", {6, 12, 6, 4}),
              first);
    const char* ids[] = {"classic",        "embedded_2d",    "native_3d",       "embedded_3d",
                         "standard_4d_5",  "standard_4d_6",  "large_debug_3d",  "large_debug_4d",
                         "random_cells_3d", "debug_rectangles_3d", "",          "bogus",
                         "balanced_4d",    "five_cell_4d",   "standard_4d_7"};
    std::printf("],\"known\":{");
    bool first_entry = true;
    for (const char* id : ids) {
        std::printf("%s\"%s\":%s", first_entry ? "" : ",", id,
                    tet4d::pieces::is_known_set(id) ? "true" : "false");
        first_entry = false;
    }
    std::printf("},\"supported\":{");
    first_entry = true;
    for (int dimension : {2, 3, 4, 5}) {
        for (const char* id : ids) {
            std::printf("%s\"%d:%s\":%s", first_entry ? "" : ",", dimension, id,
                        tet4d::pieces::is_supported_set(dimension, id) ? "true" : "false");
            first_entry = false;
        }
    }
    std::printf("}}\n");
}

} // namespace

int main(int argc, char** argv) {
    if (argc > 1 && std::string_view(argv[1]) == "--dump") {
        dump();
        return EXIT_SUCCESS;
    }
    test_classic();
    test_production_sets();
    test_large_debug_blocks();
    test_lookups();
    if (failures != 0) {
        std::printf("tet4d_pieces native catalogue tests: %d failed\n", failures);
        return EXIT_FAILURE;
    }
    std::printf("tet4d_pieces native catalogue tests passed\n");
    return EXIT_SUCCESS;
}
