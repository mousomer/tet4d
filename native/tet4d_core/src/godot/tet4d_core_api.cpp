#include "tet4d_core_api.h"

#include "topology_transport_variant.h"

#include "tet4d_core/board_extent_contract.hpp"
#include "tet4d_core/core_api.hpp"
#include "tet4d_core/generated/board_extent_contract_v1.hpp"
#include "tet4d_core/geometry.hpp"
#include "tet4d_core/plain_game_setup.hpp"
#include "tet4d_core/plain_piece_catalog.hpp"
#include "tet4d_core/query.hpp"
#include "tet4d_core/topology_transport.hpp"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/error_macros.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/char_string.hpp>
#include <godot_cpp/variant/variant.hpp>

#include <algorithm>
#include <limits>
#include <new>
#include <optional>
#include <set>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace godot {
namespace {

std::string to_std_string(const String& text) {
    const CharString utf8 = text.utf8();
    return std::string(utf8.get_data());
}

String to_godot_string(const std::string& text) {
    return String::utf8(text.c_str());
}

tet4d::core::CoordND coord_from_array(const Array& values, bool& valid) {
    tet4d::core::CoordND coord;
    coord.values.reserve(static_cast<std::size_t>(values.size()));
    for (int64_t index = 0; index < values.size(); ++index) {
        const Variant value = values[index];
        if (value.get_type() != Variant::INT) {
            ERR_PRINT("Tet4D geometry coordinates must contain integer values.");
            valid = false;
            return {};
        }
        coord.values.push_back(static_cast<int>(value));
    }
    valid = true;
    return coord;
}

std::vector<int> ints_from_array(const Array& values, bool& valid) {
    std::vector<int> result;
    result.reserve(static_cast<std::size_t>(values.size()));
    for (int64_t index = 0; index < values.size(); ++index) {
        const Variant value = values[index];
        if (value.get_type() != Variant::INT) {
            ERR_PRINT("Tet4D query arrays must contain integer values.");
            valid = false;
            return {};
        }
        const int64_t integer = static_cast<int64_t>(value);
        if (integer < std::numeric_limits<int>::min() ||
            integer > std::numeric_limits<int>::max()) {
            ERR_PRINT("Tet4D query integers exceed native range.");
            valid = false;
            return {};
        }
        result.push_back(static_cast<int>(integer));
    }
    valid = true;
    return result;
}

std::vector<tet4d::core::CoordND> blocks_from_array(const Array& blocks, bool& valid) {
    std::vector<tet4d::core::CoordND> result;
    result.reserve(static_cast<std::size_t>(blocks.size()));
    for (int64_t index = 0; index < blocks.size(); ++index) {
        const Variant value = blocks[index];
        if (value.get_type() != Variant::ARRAY) {
            ERR_PRINT("Tet4D geometry blocks must be arrays of integer coordinates.");
            valid = false;
            return {};
        }
        bool coord_valid = false;
        tet4d::core::CoordND coord = coord_from_array(static_cast<Array>(value), coord_valid);
        if (!coord_valid) {
            valid = false;
            return {};
        }
        result.push_back(std::move(coord));
    }
    valid = true;
    return result;
}

Dictionary legality_result_to_dictionary(const tet4d::core::LegalityQueryResult& result) {
    Dictionary dictionary;
    dictionary["ok"] = true;
    dictionary["legal"] = result.legal;
    dictionary["reason"] = to_godot_string(result.reason);
    return dictionary;
}

Dictionary query_error_dictionary(const String& message) {
    Dictionary dictionary;
    dictionary["ok"] = false;
    dictionary["legal"] = false;
    dictionary["reason"] = message;
    dictionary["error"] = message;
    return dictionary;
}

Array coord_to_array(const tet4d::core::CoordND& coord) {
    Array result;
    for (const int value : coord.values) {
        result.push_back(value);
    }
    return result;
}

Array blocks_to_array(const std::vector<tet4d::core::CoordND>& blocks) {
    Array result;
    for (const tet4d::core::CoordND& coord : blocks) {
        result.push_back(coord_to_array(coord));
    }
    return result;
}

Dictionary piece_preview_dictionary(const tet4d::core::PieceShape2D& shape,
                                    const std::string& piece_set_id) {
    Dictionary result;
    const bool ok = !shape.name.empty() && !shape.blocks.empty();
    result["ok"] = ok;
    result["status"] = ok ? "piece" : "failure";
    result["dimension"] = 2;
    result["piece_set_id"] = to_godot_string(piece_set_id);
    result["piece_name"] = to_godot_string(shape.name);
    result["color_id"] = shape.color_id;
    Array cells;
    for (const tet4d::core::Coord2D& coord : shape.blocks) {
        Array cell;
        cell.push_back(coord.x);
        cell.push_back(coord.y);
        cells.push_back(cell);
    }
    result["cells"] = cells;
    return result;
}

Dictionary hard_drop_destination_dictionary(const std::optional<tet4d::core::ActivePiece2D>& piece,
                                            int64_t /* dimension */) {
    Dictionary result;
    const bool ok = piece.has_value();
    result["ok"] = ok;
    result["status"] = ok ? "destination" : "unavailable";
    result["dimension"] = 2;
    result["piece_name"] = ok ? to_godot_string(piece->shape.name) : String();
    result["color_id"] = ok ? piece->shape.color_id : 0;
    Array cells;
    if (ok) {
        for (const tet4d::core::Coord2D& coord : piece->cells()) {
            Array cell;
            cell.push_back(coord.x);
            cell.push_back(coord.y);
            cells.push_back(cell);
        }
    }
    result["cells"] = cells;
    return result;
}

Dictionary hard_drop_destination_dictionary(const std::optional<tet4d::core::ActivePieceND>& piece,
                                            int dimension) {
    Dictionary result;
    const bool ok = piece.has_value();
    result["ok"] = ok;
    result["status"] = ok ? "destination" : "unavailable";
    result["dimension"] = dimension;
    result["piece_name"] = ok ? to_godot_string(piece->shape.name) : String();
    result["color_id"] = ok ? piece->shape.color_id : 0;
    result["cells"] = ok ? blocks_to_array(piece->cells()) : Array();
    return result;
}

Dictionary piece_preview_dictionary(const tet4d::core::PieceShapeND& shape,
                                    const std::string& piece_set_id) {
    Dictionary result;
    const int dimension = shape.blocks.empty() ? 0 : shape.blocks.front().dimension();
    const bool ok =
        !shape.name.empty() && !shape.blocks.empty() && (dimension == 3 || dimension == 4);
    result["ok"] = ok;
    result["status"] = ok ? "piece" : "failure";
    result["dimension"] = dimension;
    result["piece_set_id"] = to_godot_string(piece_set_id);
    result["piece_name"] = to_godot_string(shape.name);
    result["color_id"] = shape.color_id;
    result["cells"] = blocks_to_array(shape.blocks);
    return result;
}

String boundary_label(const tet4d::core::BoundaryQueryRef& boundary) {
    const char* names[] = {"x", "y", "z", "w"};
    return String(names[boundary.axis]) + (boundary.side < 0 ? "-" : "+");
}

String step_label(const tet4d::core::MoveStepQuery& step) {
    const char* names[] = {"x", "y", "z", "w"};
    return String(names[step.axis]) + (step.delta < 0 ? "-" : "+");
}

Variant frame_to_variant(const std::optional<tet4d::core::TopologyFrameQueryTransform>& frame) {
    if (!frame.has_value()) {
        return Variant();
    }
    Dictionary result;
    Array permutation;
    Array signs;
    for (const int value : frame->permutation) {
        permutation.push_back(value);
    }
    for (const int value : frame->signs) {
        signs.push_back(value);
    }
    result["permutation"] = permutation;
    result["signs"] = signs;
    result["translation"] = coord_to_array(frame->translation);
    return result;
}

Dictionary
topology_query_result_to_dictionary(const tet4d::core::TopologyCellStepQueryResult& result) {
    Dictionary dictionary;
    dictionary["ok"] = result.ok;
    dictionary["error"] = to_godot_string(result.error);
    if (result.target.has_value()) {
        dictionary["target"] = coord_to_array(*result.target);
    } else {
        dictionary["target"] = Variant();
    }
    dictionary["glue_id"] =
        result.glue_id.has_value() ? to_godot_string(*result.glue_id) : String();
    dictionary["source_boundary"] =
        result.source_boundary.has_value() ? boundary_label(*result.source_boundary) : String();
    dictionary["target_boundary"] =
        result.target_boundary.has_value() ? boundary_label(*result.target_boundary) : String();
    dictionary["entry_step"] = step_label(result.entry_step);
    dictionary["frame_transform"] = frame_to_variant(result.frame_transform);
    dictionary["piece_frame_transform"] = frame_to_variant(result.piece_frame_transform);
    return dictionary;
}

Array board_shape_to_array(const std::vector<int>& shape) {
    Array result;
    for (const int extent : shape) {
        result.push_back(extent);
    }
    return result;
}

Dictionary board_extent_error_dictionary(const tet4d::core::BoardExtentValidationError& detail) {
    Dictionary result;
    result["code"] = to_godot_string(detail.code);
    result["path"] = to_godot_string(detail.path);
    result["expected"] = to_godot_string(detail.expected);
    result["actual"] = to_godot_string(detail.actual);
    result["message"] = to_godot_string(detail.message);
    return result;
}

Dictionary board_extent_result_dictionary(const tet4d::core::BoardExtentValidationResult& result) {
    Dictionary response;
    response["ok"] = result.ok;
    Array errors;
    for (const tet4d::core::BoardExtentValidationError& detail : result.errors) {
        errors.push_back(board_extent_error_dictionary(detail));
    }
    response["errors"] = errors;
    Dictionary validated;
    if (result.validated_setup.has_value()) {
        const tet4d::core::ValidatedLiveBoardSetup& setup = *result.validated_setup;
        validated["contract_version"] = setup.contract_version;
        validated["mode"] = to_godot_string(setup.mode);
        validated["board_shape"] = board_shape_to_array(setup.board_shape);
        validated["piece_set_id"] = to_godot_string(setup.piece_set_id);
        validated["native_cell_count"] = setup.native_cell_count;
        validated["topology_profile"] =
            topology_transport_profile_dictionary(setup.topology_profile)
                .get("profile", Dictionary());
    }
    response["validated_setup"] = validated;
    return response;
}

Dictionary configuration_error_dictionary(const std::string& path, const std::string& message) {
    tet4d::core::BoardExtentValidationResult result;
    result.errors.push_back({"invalid_field_type", path, "valid live setup", "invalid", message});
    return board_extent_result_dictionary(result);
}

std::optional<tet4d::core::PlainGameSetup>
plain_setup_from_dictionary(const Dictionary& payload, const std::string& expected_mode) {
    static const std::set<std::string> allowed_fields = {
        "schema_version", "contract_version", "mode", "board_preset_id",     "board_shape",
        "piece_set_id",   "random_mode",      "seed", "initial_speed_level", "topology_profile",
    };
    const Array keys = payload.keys();
    for (int64_t index = 0; index < keys.size(); ++index) {
        const Variant key_value = keys[index];
        if (key_value.get_type() != Variant::STRING &&
            key_value.get_type() != Variant::STRING_NAME) {
            ERR_PRINT("Tet4D live setup keys must be strings.");
            return std::nullopt;
        }
        const std::string key = to_std_string(static_cast<String>(key_value));
        if (allowed_fields.find(key) == allowed_fields.end()) {
            ERR_PRINT(("Tet4D live setup contains unsupported field: " + key).c_str());
            return std::nullopt;
        }
    }
    for (const char* required : {
             "schema_version",
             "contract_version",
             "mode",
             "board_preset_id",
             "board_shape",
             "piece_set_id",
             "random_mode",
             "initial_speed_level",
             "topology_profile",
         }) {
        if (!payload.has(required)) {
            ERR_PRINT(
                (std::string("Tet4D live setup missing required field: ") + required).c_str());
            return std::nullopt;
        }
    }
    const Variant schema_version = payload["schema_version"];
    const Variant mode = payload["mode"];
    const Variant preset_id = payload["board_preset_id"];
    const Variant board_shape = payload["board_shape"];
    const Variant piece_set_id = payload["piece_set_id"];
    const Variant random_mode = payload["random_mode"];
    const Variant speed_level = payload["initial_speed_level"];
    if (schema_version.get_type() != Variant::INT || mode.get_type() != Variant::STRING ||
        preset_id.get_type() != Variant::STRING || board_shape.get_type() != Variant::ARRAY ||
        piece_set_id.get_type() != Variant::STRING || random_mode.get_type() != Variant::STRING ||
        speed_level.get_type() != Variant::INT) {
        ERR_PRINT("Tet4D live setup field types are invalid.");
        return std::nullopt;
    }
    bool shape_valid = false;
    const std::vector<int> dims = ints_from_array(static_cast<Array>(board_shape), shape_valid);
    if (!shape_valid) {
        return std::nullopt;
    }
    tet4d::core::PlainGameSetup result;
    result.schema_version = static_cast<int>(static_cast<int64_t>(schema_version));
    result.mode = to_std_string(static_cast<String>(mode));
    result.board_preset_id = to_std_string(static_cast<String>(preset_id));
    result.board_shape = dims;
    result.piece_set_id = to_std_string(static_cast<String>(piece_set_id));
    result.random_mode = to_std_string(static_cast<String>(random_mode));
    result.initial_speed_level = static_cast<int>(static_cast<int64_t>(speed_level));
    if (result.mode != expected_mode) {
        ERR_PRINT("Tet4D live setup mode does not match the native session.");
        return std::nullopt;
    }
    if (payload.has("seed")) {
        const Variant seed = payload["seed"];
        if (seed.get_type() != Variant::INT) {
            ERR_PRINT("Tet4D live setup seed must be an integer.");
            return std::nullopt;
        }
        const int64_t raw_seed = static_cast<int64_t>(seed);
        if (raw_seed < std::numeric_limits<int>::min() ||
            raw_seed > std::numeric_limits<int>::max()) {
            ERR_PRINT("Tet4D live setup seed exceeds native integer range.");
            return std::nullopt;
        }
        result.configured_seed = static_cast<int>(raw_seed);
    } else {
        result.configured_seed.reset();
    }
    if (result.random_mode == tet4d::core::RANDOM_MODE_FIXED_SEED &&
        !result.configured_seed.has_value()) {
        ERR_PRINT("Tet4D fixed-seed live setup requires seed.");
        return std::nullopt;
    }
    return result;
}

template <typename Session>
Dictionary configure_checked(const Dictionary& setup, const std::string& mode, Session& session) {
    auto transported = topology_transport_value_from_variant(setup, "$");
    if (!transported.ok()) {
        return configuration_error_dictionary(
            "$", "The live setup contains an unsupported Variant value.");
    }
    const tet4d::core::BoardExtentValidationResult validation =
        tet4d::core::validate_live_board_setup_transport(*transported.value);
    if (!validation.ok) {
        return board_extent_result_dictionary(validation);
    }
    const auto parsed = plain_setup_from_dictionary(setup, mode);
    if (!parsed.has_value()) {
        return configuration_error_dictionary("$", "The non-extent live setup fields are invalid.");
    }
    if (!session.configure(*parsed)) {
        return configuration_error_dictionary(
            "$", "The validated setup could not be committed atomically.");
    }
    return board_extent_result_dictionary(validation);
}

} // namespace

void Tet4DCoreApi::_bind_methods() {
    ClassDB::bind_method(D_METHOD("endgame_begin", "dims", "cells", "config"),
                         &Tet4DCoreApi::endgame_begin);
    ClassDB::bind_method(D_METHOD("endgame_advance", "seconds"), &Tet4DCoreApi::endgame_advance);
    ClassDB::bind_method(D_METHOD("endgame_snapshot"), &Tet4DCoreApi::endgame_snapshot);
    ClassDB::bind_method(D_METHOD("endgame_retire", "ids"), &Tet4DCoreApi::endgame_retire);
    ClassDB::bind_method(D_METHOD("endgame_instance_buffer", "copies", "basis", "part", "resize", "capacity"), &Tet4DCoreApi::endgame_instance_buffer);
    ClassDB::bind_method(D_METHOD("endgame_render_groups", "context", "camera", "view_rect", "global"), &Tet4DCoreApi::endgame_render_groups);
    ClassDB::bind_method(D_METHOD("endgame_instance_buffers", "positions", "weights", "basis", "parts", "capacities", "resize"), &Tet4DCoreApi::endgame_instance_buffers);
    ClassDB::bind_method(D_METHOD("endgame_advance_in_place", "seconds"), &Tet4DCoreApi::endgame_advance_in_place);
    ClassDB::bind_method(D_METHOD("endgame_active"), &Tet4DCoreApi::endgame_active);
    ClassDB::bind_method(D_METHOD("endgame_retire_in_place", "ids"), &Tet4DCoreApi::endgame_retire_in_place);
    ClassDB::bind_method(D_METHOD("endgame_cancel"), &Tet4DCoreApi::endgame_cancel);

    ClassDB::bind_method(D_METHOD("get_core_version"), &Tet4DCoreApi::get_core_version);
    ClassDB::bind_method(D_METHOD("get_core_status"), &Tet4DCoreApi::get_core_status);
    ClassDB::bind_method(D_METHOD("echo_text", "text"), &Tet4DCoreApi::echo_text);
    ClassDB::bind_method(D_METHOD("stable_hash_text", "text"), &Tet4DCoreApi::stable_hash_text);
    ClassDB::bind_method(D_METHOD("add_integers", "a", "b"), &Tet4DCoreApi::add_integers);
    ClassDB::bind_method(D_METHOD("gravity_interval_ms", "level", "base_ms", "min_ms", "exponent"),
                         &Tet4DCoreApi::gravity_interval_ms);
    ClassDB::bind_method(D_METHOD("compute_speed_level", "start_level", "lines_cleared", "enabled",
                                  "lines_per_level"),
                         &Tet4DCoreApi::compute_speed_level);
    ClassDB::bind_method(D_METHOD("geometry_normalize_blocks", "blocks"),
                         &Tet4DCoreApi::geometry_normalize_blocks);
    ClassDB::bind_method(D_METHOD("geometry_translate_blocks", "blocks", "offset"),
                         &Tet4DCoreApi::geometry_translate_blocks);
    ClassDB::bind_method(
        D_METHOD("geometry_rotate_blocks", "blocks", "axis_a", "axis_b", "quarter_turns"),
        &Tet4DCoreApi::geometry_rotate_blocks);
    ClassDB::bind_method(D_METHOD("geometry_hash_blocks", "blocks"),
                         &Tet4DCoreApi::geometry_hash_blocks);
    ClassDB::bind_method(
        D_METHOD("query_piece_pose_legal", "dims", "piece_cells", "occupied_cells"),
        &Tet4DCoreApi::query_piece_pose_legal);
    ClassDB::bind_method(D_METHOD("query_topology_axis_wrap_cell_step", "dims", "wrapped_axes",
                                  "coord", "axis", "delta"),
                         &Tet4DCoreApi::query_topology_axis_wrap_cell_step);
    ClassDB::bind_method(D_METHOD("topology_transport_profile", "profile"),
                         &Tet4DCoreApi::topology_transport_profile);
    ClassDB::bind_method(D_METHOD("topology_transport_resolve_cell_step", "profile", "query"),
                         &Tet4DCoreApi::topology_transport_resolve_cell_step);
    ClassDB::bind_method(D_METHOD("get_board_extent_contract"),
                         &Tet4DCoreApi::get_board_extent_contract);
    ClassDB::bind_method(D_METHOD("validate_live_board_setup", "setup"),
                         &Tet4DCoreApi::validate_live_board_setup);
    ClassDB::bind_method(D_METHOD("explorer_begin", "dims", "original", "cells", "preset"),
                         &Tet4DCoreApi::explorer_begin);
    ClassDB::bind_method(D_METHOD("explorer_move", "axis", "direction"),
                         &Tet4DCoreApi::explorer_move);
    ClassDB::bind_method(D_METHOD("explorer_retry"), &Tet4DCoreApi::explorer_retry);
    ClassDB::bind_method(D_METHOD("explorer_rotate", "direction"), &Tet4DCoreApi::explorer_rotate);
    ClassDB::bind_method(D_METHOD("explorer_undo"), &Tet4DCoreApi::explorer_undo);
    ClassDB::bind_method(D_METHOD("explorer_neighbors", "cell_id"),
                         &Tet4DCoreApi::explorer_neighbors);
    ClassDB::bind_method(D_METHOD("get_live_2d_production_piece_catalog"),
                         &Tet4DCoreApi::get_live_2d_production_piece_catalog);
    ClassDB::bind_method(D_METHOD("get_live_nd_production_piece_catalog"),
                         &Tet4DCoreApi::get_live_nd_production_piece_catalog);
    ClassDB::bind_method(D_METHOD("run_builtin_plain_2d_smoke_case"),
                         &Tet4DCoreApi::run_builtin_plain_2d_smoke_case);
    ClassDB::bind_method(D_METHOD("list_plain_2d_parity_cases"),
                         &Tet4DCoreApi::list_plain_2d_parity_cases);
    ClassDB::bind_method(D_METHOD("get_plain_2d_parity_status"),
                         &Tet4DCoreApi::get_plain_2d_parity_status);
    ClassDB::bind_method(D_METHOD("export_plain_2d_trace_json", "case_id"),
                         &Tet4DCoreApi::export_plain_2d_trace_json);
    ClassDB::bind_method(D_METHOD("get_plain_2d_required_field_parity", "case_id"),
                         &Tet4DCoreApi::get_plain_2d_required_field_parity);
    ClassDB::bind_method(D_METHOD("run_builtin_plain_nd_smoke_case"),
                         &Tet4DCoreApi::run_builtin_plain_nd_smoke_case);
    ClassDB::bind_method(D_METHOD("list_plain_nd_parity_cases"),
                         &Tet4DCoreApi::list_plain_nd_parity_cases);
    ClassDB::bind_method(D_METHOD("get_plain_nd_parity_status"),
                         &Tet4DCoreApi::get_plain_nd_parity_status);
    ClassDB::bind_method(D_METHOD("export_plain_nd_trace_json", "case_id"),
                         &Tet4DCoreApi::export_plain_nd_trace_json);
    ClassDB::bind_method(D_METHOD("get_plain_nd_required_field_parity", "case_id"),
                         &Tet4DCoreApi::get_plain_nd_required_field_parity);
    ClassDB::bind_method(D_METHOD("live_configure", "dimension", "setup"),
                         &Tet4DCoreApi::live_configure);
    ClassDB::bind_method(D_METHOD("live_configure_checked", "dimension", "setup"),
                         &Tet4DCoreApi::live_configure_checked);
    ClassDB::bind_method(D_METHOD("live_2d_configure_fixture_board", "width", "height"),
                         &Tet4DCoreApi::live_2d_configure_fixture_board);
    ClassDB::bind_method(D_METHOD("live_reset", "dimension"), &Tet4DCoreApi::live_reset);
    ClassDB::bind_method(D_METHOD("live_apply_command", "dimension", "command"),
                         &Tet4DCoreApi::live_apply_command);
    ClassDB::bind_method(D_METHOD("live_tick", "dimension"), &Tet4DCoreApi::live_tick);
    ClassDB::bind_method(D_METHOD("live_last_transition_receipt", "dimension"),
                         &Tet4DCoreApi::live_last_transition_receipt);
    ClassDB::bind_method(D_METHOD("live_snapshot_json", "dimension"),
                         &Tet4DCoreApi::live_snapshot_json);
    ClassDB::bind_method(D_METHOD("live_next_piece_preview", "dimension"),
                         &Tet4DCoreApi::live_next_piece_preview);
    ClassDB::bind_method(D_METHOD("live_held_piece_preview", "dimension"),
                         &Tet4DCoreApi::live_held_piece_preview);
    ClassDB::bind_method(D_METHOD("live_hold_available", "dimension"),
                         &Tet4DCoreApi::live_hold_available);
    ClassDB::bind_method(D_METHOD("live_hard_drop_destination", "dimension"),
                         &Tet4DCoreApi::live_hard_drop_destination);
    ClassDB::bind_method(D_METHOD("live_status", "dimension"), &Tet4DCoreApi::live_status);
    ClassDB::bind_method(D_METHOD("live_state_hash", "dimension"), &Tet4DCoreApi::live_state_hash);
}

String Tet4DCoreApi::get_core_version() const {
    return to_godot_string(tet4d::core::get_core_version());
}

String Tet4DCoreApi::get_core_status() const {
    return to_godot_string(tet4d::core::get_core_status());
}

String Tet4DCoreApi::echo_text(const String& text) const {
    return to_godot_string(tet4d::core::echo_text(to_std_string(text)));
}

String Tet4DCoreApi::stable_hash_text(const String& text) const {
    return to_godot_string(tet4d::core::stable_hash_text(to_std_string(text)));
}

int64_t Tet4DCoreApi::add_integers(int64_t a, int64_t b) const {
    return tet4d::core::add_integers(a, b);
}

double Tet4DCoreApi::gravity_interval_ms(int64_t level, double base_ms, double min_ms,
                                         double exponent) const {
    return tet4d::core::gravity_interval_ms(level, base_ms, min_ms, exponent);
}

int64_t Tet4DCoreApi::compute_speed_level(int64_t start_level, int64_t lines_cleared, bool enabled,
                                          int64_t lines_per_level) const {
    return tet4d::core::compute_speed_level(start_level, lines_cleared, enabled, lines_per_level);
}

Array Tet4DCoreApi::geometry_normalize_blocks(const Array& blocks) const {
    bool valid = false;
    const std::vector<tet4d::core::CoordND> converted = blocks_from_array(blocks, valid);
    if (!valid) {
        return {};
    }
    return blocks_to_array(tet4d::core::normalize_blocks_nd(converted));
}

Array Tet4DCoreApi::geometry_translate_blocks(const Array& blocks, const Array& offset) const {
    bool valid = false;
    const std::vector<tet4d::core::CoordND> converted = blocks_from_array(blocks, valid);
    if (!valid) {
        return {};
    }
    bool offset_valid = false;
    const tet4d::core::CoordND converted_offset = coord_from_array(offset, offset_valid);
    if (!offset_valid) {
        return {};
    }
    return blocks_to_array(tet4d::core::translate_blocks_nd(converted, converted_offset));
}

Array Tet4DCoreApi::geometry_rotate_blocks(const Array& blocks, int64_t axis_a, int64_t axis_b,
                                           int64_t quarter_turns) const {
    bool valid = false;
    const std::vector<tet4d::core::CoordND> converted = blocks_from_array(blocks, valid);
    if (!valid) {
        return {};
    }
    return blocks_to_array(tet4d::core::rotate_blocks_nd(converted, static_cast<int>(axis_a),
                                                         static_cast<int>(axis_b),
                                                         static_cast<int>(quarter_turns)));
}

String Tet4DCoreApi::geometry_hash_blocks(const Array& blocks) const {
    bool valid = false;
    const std::vector<tet4d::core::CoordND> converted = blocks_from_array(blocks, valid);
    if (!valid) {
        return String();
    }
    return to_godot_string(tet4d::core::geometry_hash_blocks(converted));
}

Dictionary Tet4DCoreApi::query_piece_pose_legal(const Array& dims, const Array& piece_cells,
                                                const Array& occupied_cells) const {
    bool dims_valid = false;
    const std::vector<int> converted_dims = ints_from_array(dims, dims_valid);
    if (!dims_valid) {
        return query_error_dictionary("invalid_dims");
    }
    bool cells_valid = false;
    const std::vector<tet4d::core::CoordND> converted_cells =
        blocks_from_array(piece_cells, cells_valid);
    if (!cells_valid) {
        return query_error_dictionary("invalid_piece_cells");
    }
    bool occupied_valid = false;
    const std::vector<tet4d::core::CoordND> converted_occupied =
        blocks_from_array(occupied_cells, occupied_valid);
    if (!occupied_valid) {
        return query_error_dictionary("invalid_occupied_cells");
    }
    return legality_result_to_dictionary(tet4d::core::piece_pose_legal_query(
        tet4d::core::BoardShapeND{converted_dims}, converted_cells, converted_occupied));
}

Dictionary Tet4DCoreApi::query_topology_axis_wrap_cell_step(const Array& dims,
                                                            const Array& wrapped_axes,
                                                            const Array& coord, int64_t axis,
                                                            int64_t delta) const {
    bool dims_valid = false;
    const std::vector<int> converted_dims = ints_from_array(dims, dims_valid);
    if (!dims_valid) {
        return query_error_dictionary("invalid_dims");
    }
    bool axes_valid = false;
    const std::vector<int> converted_axes = ints_from_array(wrapped_axes, axes_valid);
    if (!axes_valid) {
        return query_error_dictionary("invalid_wrapped_axes");
    }
    bool coord_valid = false;
    const tet4d::core::CoordND converted_coord = coord_from_array(coord, coord_valid);
    if (!coord_valid) {
        return query_error_dictionary("invalid_coord");
    }
    const tet4d::core::TopologyCellStepQueryResult result =
        tet4d::core::resolve_topology_cell_step_query(
            tet4d::core::axis_wrap_topology_profile(static_cast<int>(converted_dims.size()),
                                                    converted_axes),
            tet4d::core::BoardShapeND{converted_dims}, converted_coord,
            tet4d::core::MoveStepQuery{static_cast<int>(axis), static_cast<int>(delta)});
    return topology_query_result_to_dictionary(result);
}

Dictionary Tet4DCoreApi::topology_transport_profile(const Variant& profile) const {
    auto transported = topology_transport_value_from_variant(profile, "profile");
    if (!transported.ok()) {
        return topology_transport_error_dictionary(*transported.error);
    }
    auto decoded = tet4d::core::decode_topology_transport_profile(*transported.value);
    if (!decoded.ok()) {
        return topology_transport_error_dictionary(*decoded.error);
    }
    return topology_transport_profile_dictionary(*decoded.value);
}

Dictionary Tet4DCoreApi::topology_transport_resolve_cell_step(const Variant& profile,
                                                              const Variant& query) const {
    auto transported_profile = topology_transport_value_from_variant(profile, "profile");
    if (!transported_profile.ok()) {
        return topology_transport_error_dictionary(*transported_profile.error);
    }
    auto decoded_profile =
        tet4d::core::decode_topology_transport_profile(*transported_profile.value);
    if (!decoded_profile.ok()) {
        return topology_transport_error_dictionary(*decoded_profile.error);
    }
    auto transported_query = topology_transport_value_from_variant(query, "query");
    if (!transported_query.ok()) {
        return topology_transport_error_dictionary(*transported_query.error);
    }
    auto decoded_query = tet4d::core::decode_topology_transport_query(*transported_query.value,
                                                                      *decoded_profile.value);
    if (!decoded_query.ok()) {
        return topology_transport_error_dictionary(*decoded_query.error);
    }
    const auto result =
        tet4d::core::resolve_topology_transport_query(*decoded_profile.value, *decoded_query.value);
    if (!result.ok) {
        return topology_transport_error_dictionary(
            {"unknown_required_value", "query", "valid resolver query", result.error,
             "validated topology query was rejected by the native resolver"});
    }
    Dictionary response = topology_query_result_to_dictionary(result);
    response["query"] = topology_transport_query_dictionary(*decoded_query.value);
    return response;
}

Dictionary Tet4DCoreApi::get_board_extent_contract() const {
    Dictionary result;
    result["contract"] =
        to_godot_string(std::string(tet4d::core::generated::BOARD_EXTENT_CONTRACT_NAME));
    result["contract_version"] = tet4d::core::generated::BOARD_EXTENT_CONTRACT_VERSION;
    result["fingerprint"] =
        to_godot_string(std::string(tet4d::core::generated::BOARD_EXTENT_CONTRACT_FINGERPRINT));
    Array modes;
    for (const tet4d::core::generated::BoardExtentModeSpec& spec :
         tet4d::core::generated::BOARD_EXTENT_MODE_SPECS) {
        Dictionary mode;
        mode["id"] = to_godot_string(std::string(spec.id));
        mode["rank"] = spec.rank;
        Array axes;
        Array minima;
        Array maxima;
        Array defaults;
        for (std::int64_t axis = 0; axis < spec.rank; ++axis) {
            axes.push_back(
                to_godot_string(std::string(spec.axis_order[static_cast<std::size_t>(axis)])));
            minima.push_back(spec.axis_minima[static_cast<std::size_t>(axis)]);
            maxima.push_back(spec.axis_maxima[static_cast<std::size_t>(axis)]);
            defaults.push_back(spec.canonical_default_shape[static_cast<std::size_t>(axis)]);
        }
        mode["axis_order"] = axes;
        mode["axis_minima"] = minima;
        mode["axis_maxima"] = maxima;
        mode["canonical_default_shape"] = defaults;
        mode["native_maximum_cells"] = spec.native_maximum_cells;
        mode["supported_topology_kind"] =
            to_godot_string(std::string(spec.supported_topology_kind));
        modes.push_back(mode);
    }
    result["modes"] = modes;
    return result;
}

Dictionary Tet4DCoreApi::validate_live_board_setup(const Variant& setup) const {
    auto transported = topology_transport_value_from_variant(setup, "$");
    if (!transported.ok()) {
        return configuration_error_dictionary(
            "$", "The live setup contains an unsupported Variant value.");
    }
    return board_extent_result_dictionary(
        tet4d::core::validate_live_board_setup_transport(*transported.value));
}

namespace {
Dictionary explorer_result(tet4d::core::PieceFailure failure,
                           const tet4d::core::PieceEnvelope* state = nullptr) {
    Dictionary result;
    result["ok"] = failure == tet4d::core::PieceFailure::none;
    result["reason"] = tet4d::core::piece_failure_name(failure);
    if (state != nullptr) {
        Array cells;
        Array initial;
        Array ids, domains, frames, display;
        const bool sphere = state->piece.version == tet4d::core::EXPLORER_DOMAIN_VERSION;
        for (const auto& cell : state->piece.cells) {
            Array coordinate;
            for (int value : cell.coordinate.values)
                coordinate.push_back(value);
            cells.push_back(coordinate);
            ids.push_back(cell.id);
            domains.push_back(cell.domain);
            Dictionary frame;
            Array permutation, signs;
            for (int value : cell.frame.permutation)
                permutation.push_back(value);
            for (int value : cell.frame.signs)
                signs.push_back(value);
            frame["permutation"] = permutation;
            frame["signs"] = signs;
            frames.push_back(frame);
            Array drawn = coordinate.duplicate();
            if (sphere)
                drawn[0] = cell.coordinate.values[0] +
                           cell.domain * (state->piece.profile.dimensions[0] + 1);
            display.push_back(drawn);
        }
        for (const auto& cell : state->initial_piece.cells) {
            Array coordinate;
            for (int value : cell.coordinate.values)
                coordinate.push_back(value);
            initial.push_back(coordinate);
        }
        Array seams;
        for (const auto& seam : state->piece.profile.seams) {
            if (!seam.enabled)
                continue;
            Dictionary item;
            item["id"] = to_godot_string(seam.id);
            item["source_axis"] = seam.source.axis;
            item["source_side"] = seam.source.side == "-" ? -1 : 1;
            item["target_axis"] = seam.target.axis;
            item["target_side"] = seam.target.side == "-" ? -1 : 1;
            item["tangent_sign"] = seam.transform.signs.front();
            seams.push_back(item);
        }
        result["seams"] = seams;
        result["cells"] = cells;
        result["initial_cells"] = initial;
        result["cell_ids"] = ids;
        result["domains"] = domains;
        result["frames"] = frames;
        result["display_cells"] = display;
        Array display_shape;
        display_shape.push_back(sphere ? 2 * state->piece.profile.dimensions[0] + 1
                                       : state->piece.profile.dimensions[0]);
        display_shape.push_back(state->piece.profile.dimensions[1]);
        result["display_shape"] = display_shape;
        Array origins;
        for (int domain = 0; domain < (sphere ? 2 : 1); ++domain) {
            Array origin;
            origin.push_back(domain * (state->piece.profile.dimensions[0] + 1));
            origin.push_back(0);
            origins.push_back(origin);
        }
        result["chart_origins"] = origins;
        result["version"] = to_godot_string(state->piece.version);
        result["pristine"] = state->piece == state->initial_piece;
        result["revision"] = state->revision;
    }
    return result;
}
// Materialize all result/undo allocations before the runtime's no-throw publication.
Dictionary commit_explorer_candidate(tet4d::core::ExplorerPieceRuntime& runtime,
                                     const tet4d::core::PieceProposal& proposal) {
    using namespace tet4d::core;
    if (!proposal.candidate)
        return explorer_result(proposal.failure);
    const auto& candidate = *proposal.candidate;
    auto next = runtime.snapshot();
    next.piece = candidate.target;
    ++next.revision;
    if (candidate.is_inverse) {
        if (!next.undo.empty() && next.undo.back() == candidate.inverse)
            next.undo.pop_back();
    } else
        next.undo.push_back(candidate.inverse);
    auto result = explorer_result(PieceFailure::none, &next);
    result["classification"] =
        candidate.classification == PieceClassification::plain_translation ? "plain_translation"
        : candidate.classification == PieceClassification::rigid_transform ? "rigid_transform"
                                                                           : "cellwise_deformation";
    const auto status = runtime.apply(candidate);
    return status == PieceFailure::none ? result : explorer_result(status);
}

} // namespace

Dictionary Tet4DCoreApi::explorer_begin(const Array& dims, const Array& original,
                                        const Array& cells, const String& preset) {
    using namespace tet4d::core;
    try {
        if (dims.size() != 2 || original.is_empty() || original.size() != cells.size() ||
            original.size() > static_cast<int64_t>(EXPLORER_MAX_CELLS))
            return explorer_result(PieceFailure::invalid_piece_state);
        bool valid = false;
        const auto shape = coord_from_array(dims, valid);
        if (!valid)
            return explorer_result(PieceFailure::invalid_profile);
        if ((preset == "projective" || preset == "sphere_adjacent_positive") &&
            shape.values[0] != shape.values[1])
            return explorer_result(PieceFailure::invalid_profile);
        const auto rest = blocks_from_array(original, valid);
        if (!valid)
            return explorer_result(PieceFailure::invalid_piece_state);
        const auto current = blocks_from_array(cells, valid);
        if (!valid)
            return explorer_result(PieceFailure::invalid_piece_state);
        for (const auto& coord : rest) {
            if (coord.dimension() != 2)
                return explorer_result(PieceFailure::invalid_piece_state);
            for (int axis = 0; axis < 2; ++axis)
                if (coord.values[axis] < 0 || coord.values[axis] >= shape.values[axis])
                    return explorer_result(PieceFailure::invalid_piece_state);
        }
        for (const auto& coord : current)
            if (coord.dimension() != 2)
                return explorer_result(PieceFailure::invalid_piece_state);
        if (preset != "bounded" && preset != "cylinder_x" && preset != "cylinder_y" &&
            preset != "torus" && preset != "mobius" && preset != "klein" &&
            preset != "projective" && preset != "sphere_adjacent_positive" &&
            preset != "sphere_double_2d")
            return explorer_result(PieceFailure::unsupported_representation);
        ExplorerPiece piece;
        // Identity is scoped to this detached, non-persistent single-object bridge.
        piece.object_namespace = "00000000000000000000000000000001";
        piece.object_ordinal = 1;
        piece.profile = {1, 2, {shape.values[0], shape.values[1]}, {}};
        if (preset == "sphere_double_2d")
            piece.version = EXPLORER_DOMAIN_VERSION;
        if (preset == "sphere_adjacent_positive") {
            piece.profile.seams = {{"seam_000", {0, "-"}, {1, "-"}, {{0}, {1}}, true},
                                   {"seam_001", {0, "+"}, {1, "+"}, {{0}, {1}}, true}};
        }
        for (int axis = 0; axis < 2; ++axis) {
            if (preset == "torus" || preset == "klein" || preset == "projective" ||
                (axis == 0 && (preset == "cylinder_x" || preset == "mobius")) ||
                (axis == 1 && preset == "cylinder_y")) {
                const int tangent = (preset == "projective" || preset == "mobius" ||
                                     (preset == "klein" && axis == 1))
                                        ? -1
                                        : 1;
                piece.profile.seams.push_back({"seam_" + std::to_string(axis),
                                               {axis, "-"},
                                               {axis, "+"},
                                               {{0}, {tangent}},
                                               true});
            }
        }
        CoordND mins = rest.front();
        for (const auto& coord : rest)
            for (int axis = 0; axis < 2; ++axis)
                mins.values[axis] = std::min(mins.values[axis], coord.values[axis]);
        std::vector<std::size_t> order;
        for (std::size_t i = 0; i < rest.size(); ++i)
            order.push_back(i);
        std::sort(order.begin(), order.end(), [&](auto a, auto b) { return rest[a] < rest[b]; });
        ExplorerPiece initial = piece;
        for (std::size_t id = 0; id < order.size(); ++id) {
            const auto index = order[id];
            CoordND normalized = rest[index];
            for (int axis = 0; axis < 2; ++axis)
                normalized.values[axis] -= mins.values[axis];
            piece.rest_cells.push_back({static_cast<int64_t>(id), normalized});
            piece.cells.push_back({static_cast<int64_t>(id), 0, current[index], {}});
            initial.rest_cells.push_back({static_cast<int64_t>(id), normalized});
            initial.cells.push_back({static_cast<int64_t>(id), 0, rest[index], {}});
        }
        ExplorerPiece canonical, canonical_initial;
        auto status = validate_explorer_piece(piece, canonical);
        if (status != PieceFailure::none)
            return explorer_result(status);
        status = validate_explorer_piece(initial, canonical_initial);
        if (status != PieceFailure::none)
            return explorer_result(status);
        PieceEnvelope envelope{0, canonical, canonical_initial, {}};
        auto candidate = std::make_unique<ExplorerPieceRuntime>(envelope);
        auto result = explorer_result(PieceFailure::none, &envelope);
        explorer_runtime_.swap(candidate);
        return result;
    } catch (const std::bad_alloc&) {
        return explorer_result(PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(PieceFailure::resource_limit);
    }
}

Dictionary Tet4DCoreApi::explorer_move(int64_t axis, int64_t direction) {
    try {
        using namespace tet4d::core;
        if (!explorer_runtime_ || axis < 0 || axis > 1 || (direction != -1 && direction != 1))
            return explorer_result(PieceFailure::invalid_action);
        const auto source = explorer_runtime_->snapshot();
        const auto proposal = propose_piece_translation(
            source.piece, source.revision, {static_cast<int>(axis), static_cast<int>(direction)});
        return commit_explorer_candidate(*explorer_runtime_, proposal);

    } catch (const std::bad_alloc&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    }
}

Dictionary Tet4DCoreApi::explorer_retry() {
    try {
        using namespace tet4d::core;
        if (!explorer_runtime_)
            return explorer_result(PieceFailure::invalid_piece_state);
        auto next = explorer_runtime_->snapshot();
        if (next.revision == std::numeric_limits<int64_t>::max())
            return explorer_result(PieceFailure::resource_limit);
        next.piece = next.initial_piece;
        next.undo.clear();
        ++next.revision;
        auto result = explorer_result(PieceFailure::none, &next);
        const auto status = explorer_runtime_->retry();
        return status == PieceFailure::none ? result : explorer_result(status);

    } catch (const std::bad_alloc&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    }
}

Dictionary Tet4DCoreApi::explorer_rotate(int64_t direction) {
    try {
        using namespace tet4d::core;
        if (!explorer_runtime_ || (direction != -1 && direction != 1))
            return explorer_result(PieceFailure::invalid_action);
        const auto before = explorer_runtime_->snapshot();
        const auto proposal =
            propose_piece_rotation(before.piece, before.revision, static_cast<int>(direction));
        return commit_explorer_candidate(*explorer_runtime_, proposal);

    } catch (const std::bad_alloc&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    }
}

Dictionary Tet4DCoreApi::explorer_undo() {
    try {
        using namespace tet4d::core;
        if (!explorer_runtime_)
            return explorer_result(PieceFailure::invalid_piece_state);
        const auto before = explorer_runtime_->snapshot();
        if (before.undo.empty())
            return explorer_result(PieceFailure::invalid_action);
        const auto proposal =
            propose_piece_inverse(before.piece, before.revision, before.undo.back());
        return commit_explorer_candidate(*explorer_runtime_, proposal);

    } catch (const std::bad_alloc&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    }
}

Dictionary Tet4DCoreApi::explorer_neighbors(int64_t cell_id) {
    try {
        using namespace tet4d::core;
        if (!explorer_runtime_)
            return explorer_result(PieceFailure::invalid_piece_state);
        const auto state = explorer_runtime_->snapshot();
        if (cell_id < 0 || static_cast<std::size_t>(cell_id) >= state.piece.cells.size())
            return explorer_result(PieceFailure::invalid_action);
        Dictionary result;
        result["ok"] = true;
        Array neighbors;
        for (int axis = 0; axis < 2; ++axis)
            for (int direction : {-1, 1}) {
                const auto proposal =
                    propose_piece_neighbor(state.piece, cell_id, {axis, direction});
                Dictionary row;
                row["axis"] = axis;
                row["direction"] = direction;
                row["reason"] = piece_failure_name(proposal.failure);
                if (proposal.candidate) {
                    const auto& cell = proposal.candidate->target.cells.front();
                    Array coordinate;
                    for (int value : cell.coordinate.values)
                        coordinate.push_back(value);
                    row["target"] = coordinate;
                    row["domain"] = cell.domain;
                    Array display = coordinate.duplicate();
                    if (state.piece.version == EXPLORER_DOMAIN_VERSION)
                        display[0] = cell.coordinate.values[0] +
                                     cell.domain * (state.piece.profile.dimensions[0] + 1);
                    row["display_target"] = display;
                }
                neighbors.push_back(row);
            }
        result["neighbors"] = neighbors;
        return result;

    } catch (const std::bad_alloc&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    } catch (const std::length_error&) {
        return explorer_result(tet4d::core::PieceFailure::resource_limit);
    }
}

Array Tet4DCoreApi::get_live_2d_production_piece_catalog() const {
    Array result;
    for (const tet4d::core::PieceShape2D& piece : tet4d::core::plain_piece_catalog_2d("classic")) {
        result.push_back(piece_preview_dictionary(piece, "classic"));
    }
    return result;
}

Array Tet4DCoreApi::get_live_nd_production_piece_catalog() const {
    Array result;
    for (const tet4d::core::ProductionPieceSetND& catalog :
         tet4d::core::production_piece_catalogs_nd()) {
        for (const tet4d::core::PieceShapeND& piece : catalog.pieces) {
            result.push_back(piece_preview_dictionary(piece, catalog.piece_set_id));
        }
    }
    return result;
}

bool Tet4DCoreApi::run_builtin_plain_2d_smoke_case() const {
    return tet4d::core::run_builtin_plain_2d_smoke_case();
}

PackedStringArray Tet4DCoreApi::list_plain_2d_parity_cases() const {
    PackedStringArray result;
    for (const std::string& case_id : tet4d::core::list_plain_2d_parity_cases()) {
        result.push_back(to_godot_string(case_id));
    }
    return result;
}

String Tet4DCoreApi::get_plain_2d_parity_status() const {
    return to_godot_string(tet4d::core::get_plain_2d_parity_status());
}

String Tet4DCoreApi::export_plain_2d_trace_json(const String& case_id) const {
    return to_godot_string(tet4d::core::export_plain_2d_trace_json(to_std_string(case_id)));
}

bool Tet4DCoreApi::get_plain_2d_required_field_parity(const String& case_id) const {
    return tet4d::core::get_plain_2d_required_field_parity(to_std_string(case_id));
}

bool Tet4DCoreApi::run_builtin_plain_nd_smoke_case() const {
    return tet4d::core::run_builtin_plain_nd_smoke_case();
}

PackedStringArray Tet4DCoreApi::list_plain_nd_parity_cases() const {
    PackedStringArray result;
    for (const std::string& case_id : tet4d::core::list_plain_nd_parity_cases()) {
        result.push_back(to_godot_string(case_id));
    }
    return result;
}

String Tet4DCoreApi::get_plain_nd_parity_status() const {
    return to_godot_string(tet4d::core::get_plain_nd_parity_status());
}

String Tet4DCoreApi::export_plain_nd_trace_json(const String& case_id) const {
    return to_godot_string(tet4d::core::export_plain_nd_trace_json(to_std_string(case_id)));
}

bool Tet4DCoreApi::get_plain_nd_required_field_parity(const String& case_id) const {
    return tet4d::core::get_plain_nd_required_field_parity(to_std_string(case_id));
}

template <typename Operation>
auto Tet4DCoreApi::with_live_session(int64_t dimension, Operation operation) const {
    using Result = decltype(operation(live_2d_session_));
    switch (dimension) {
    case 2:
        return operation(live_2d_session_);
    case 3:
        return operation(live_3d_session_);
    case 4:
        return operation(live_4d_session_);
    default:
        return Result();
    }
}

bool Tet4DCoreApi::live_configure(int64_t dimension, const Dictionary& setup) {
    return bool(live_configure_checked(dimension, setup).get("ok", false));
}

Dictionary Tet4DCoreApi::live_configure_checked(int64_t dimension, const Dictionary& setup) {
    if (dimension < 2 || dimension > 4) {
        return configuration_error_dictionary("$.dimension", "Live dimensions must be 2, 3, or 4.");
    }
    const std::string mode = "live_" + std::to_string(dimension) + "d";
    return with_live_session(dimension, [&](auto& session) {
        const auto revision = session.last_transition_receipt().revision;
        auto result = configure_checked(setup, mode, session);
        if (!bool(result.get("ok", false)) &&
            session.last_transition_receipt().revision == revision)
            session.record_configuration_failure();
        return result;
    });
}

bool Tet4DCoreApi::live_2d_configure_fixture_board(int64_t width, int64_t height) {
    return live_2d_session_.configure(static_cast<int>(width), static_cast<int>(height));
}

void Tet4DCoreApi::live_reset(int64_t dimension) {
    with_live_session(dimension, [](auto& session) { session.reset(); });
}

String Tet4DCoreApi::live_apply_command(int64_t dimension, const String& command) {
    return with_live_session(dimension, [&](auto& session) {
        return to_godot_string(session.apply_command(to_std_string(command)));
    });
}

String Tet4DCoreApi::live_tick(int64_t dimension) {
    return with_live_session(dimension,
                             [](auto& session) { return to_godot_string(session.tick()); });
}

namespace {
Array receipt_cells(const std::vector<tet4d::core::TransitionCell>& cells) {
    Array result;
    for (const auto& cell : cells) {
        Dictionary item;
        item["position"] = board_shape_to_array(cell.position);
        item["color_id"] = cell.color_id;
        result.push_back(item);
    }
    return result;
}
Dictionary receipt_dictionary(const tet4d::core::LiveTransitionReceipt& receipt,
                              int64_t dimension) {
    Dictionary result;
    if (!receipt.valid)
        return result;
    result["contract_version"] = 1;
    result["dimension"] = dimension;
    result["revision"] = receipt.revision;
    result["command"] = to_godot_string(receipt.command);
    result["outcome"] = to_godot_string(receipt.outcome);
    result["pre_terminal"] = receipt.pre_terminal;
    result["post_terminal"] = receipt.post_terminal;
    result["terminal_reason"] = to_godot_string(receipt.terminal_reason);
    if (!receipt.drop_source.empty()) {
        Dictionary drop;
        drop["source"] = board_shape_to_array(receipt.drop_source);
        drop["destination"] = board_shape_to_array(receipt.drop_destination);
        auto displacement = receipt.drop_destination;
        for (std::size_t axis = 0; axis < displacement.size(); ++axis)
            displacement[axis] -= receipt.drop_source[axis];
        drop["displacement"] = board_shape_to_array(displacement);
        result["drop"] = drop;
    }
    const auto& geometry = receipt.geometry;
    if (geometry.lock_attempted) {
        Dictionary lock;
        lock["attempted"] = true;
        lock["completed"] = geometry.lock_completed;
        lock["inserted_cells"] = receipt_cells(geometry.inserted_cells);
        result["lock"] = lock;
    }
    if (!geometry.layers.empty()) {
        Dictionary completion;
        completion["gravity_axis"] = geometry.gravity_axis;
        completion["layers"] = board_shape_to_array(geometry.layers);
        completion["cleared_cells"] = receipt_cells(geometry.cleared_cells);
        Array survivors;
        for (const auto& cell : geometry.survivors) {
            Dictionary item;
            item["source"] = board_shape_to_array(cell.source);
            item["destination"] = board_shape_to_array(cell.destination);
            item["color_id"] = cell.color_id;
            survivors.push_back(item);
        }
        completion["survivors"] = survivors;
        completion["board_cleared"] = geometry.board_cleared;
        completion["cleanup_bonus"] = geometry.cleanup_bonus;
        result["completion"] = completion;
    }
    if (receipt.command == "hold") {
        Dictionary hold;
        hold["accepted"] = receipt.hold_accepted;
        hold["spawned"] = receipt.hold_spawned;
        hold["outgoing_piece"] = to_godot_string(receipt.outgoing_piece);
        hold["incoming_piece"] = to_godot_string(receipt.incoming_piece);
        hold["available_before"] = receipt.hold_available_before;
        hold["available_after"] = receipt.hold_available_after;
        result["hold"] = hold;
    }
    return result;
}
} // namespace

Dictionary Tet4DCoreApi::live_last_transition_receipt(int64_t dimension) const {
    if (dimension < 2 || dimension > 4) {
        tet4d::core::LiveTransitionReceipt failure;
        failure.begin("configure", false);
        failure.outcome = "configuration_failed";
        return receipt_dictionary(failure, dimension);
    }
    return with_live_session(dimension, [dimension](const auto& session) {
        return receipt_dictionary(session.last_transition_receipt(), dimension);
    });
}

String Tet4DCoreApi::live_snapshot_json(int64_t dimension) const {
    return with_live_session(
        dimension, [](const auto& session) { return to_godot_string(session.snapshot_json()); });
}

Dictionary Tet4DCoreApi::live_next_piece_preview(int64_t dimension) const {
    return with_live_session(dimension, [](const auto& session) {
        return piece_preview_dictionary(session.peek_next_piece_shape(), session.piece_set_id());
    });
}

Dictionary Tet4DCoreApi::live_held_piece_preview(int64_t dimension) const {
    return with_live_session(dimension, [](const auto& session) {
        const auto held = session.held_piece_shape();
        return held.has_value() ? piece_preview_dictionary(*held, session.piece_set_id())
                                : Dictionary{};
    });
}

bool Tet4DCoreApi::live_hold_available(int64_t dimension) const {
    return with_live_session(dimension,
                             [](const auto& session) { return session.hold_available(); });
}

Dictionary Tet4DCoreApi::live_hard_drop_destination(int64_t dimension) const {
    return with_live_session(dimension, [dimension](const auto& session) {
        return hard_drop_destination_dictionary(session.hard_drop_destination(),
                                                static_cast<int>(dimension));
    });
}

String Tet4DCoreApi::live_status(int64_t dimension) const {
    return with_live_session(dimension,
                             [](const auto& session) { return to_godot_string(session.status()); });
}

String Tet4DCoreApi::live_state_hash(int64_t dimension) const {
    return with_live_session(
        dimension, [](const auto& session) { return to_godot_string(session.state_hash()); });
}

} // namespace godot
