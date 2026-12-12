#pragma once

#include "tet4d_core/endgame_field.hpp"
#include "tet4d_core/explorer_piece.hpp"
#include "tet4d_core/plain_2d_session.hpp"
#include "tet4d_core/plain_nd_session.hpp"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/variant.hpp>

namespace godot {

class Tet4DCoreApi : public RefCounted {
    GDCLASS(Tet4DCoreApi, RefCounted);

  protected:
    static void _bind_methods();

  public:
    // Detached, single-object candidate Explorer runtime owned by this bridge.
    // Inputs/results are copied. Begin rejects unsupported presets or invalid poses
    // without replacing the previous runtime. Move/Retry use the T2A native owner;
    // no gameplay session, persistence identity or authority transfer is implied.
    // This main-thread Godot instance owns one detached Explorer runtime. begin replaces it
    // only after strict rank-2/profile/state admission; subsequent actions require success.
    // Returned dictionaries/arrays own their values (no borrowed core state) and report
    // {ok, reason}. Successful snapshots include stable IDs, chart coordinates, domains,
    // frames and separate display coordinates. Invalid/blocked requests leave state intact.
    // Single-domain topology remains a candidate; disk-double mechanics follow AE-0056.
    Dictionary explorer_begin(const Array& dims, const Array& original, const Array& cells,
                              const String& preset);
    Dictionary explorer_move(int64_t axis, int64_t direction);
    Dictionary explorer_retry();
    Dictionary explorer_rotate(int64_t direction); // Exact coherent quarter turn, direction -1/+1.
    Dictionary explorer_undo(); // Source-bound inverse of the last retained action; empty rejects.
    Dictionary
    explorer_neighbors(int64_t cell_id); // Read-only, four chart-axis neighbors of an ID.
    String get_core_version() const;
    String get_core_status() const;
    String echo_text(const String& text) const;
    String stable_hash_text(const String& text) const;
    int64_t add_integers(int64_t a, int64_t b) const;
    double gravity_interval_ms(int64_t level, double base_ms, double min_ms, double exponent) const;
    int64_t compute_speed_level(int64_t start_level, int64_t lines_cleared, bool enabled,
                                int64_t lines_per_level) const;
    Array geometry_normalize_blocks(const Array& blocks) const;
    Array geometry_translate_blocks(const Array& blocks, const Array& offset) const;
    Array geometry_rotate_blocks(const Array& blocks, int64_t axis_a, int64_t axis_b,
                                 int64_t quarter_turns) const;
    String geometry_hash_blocks(const Array& blocks) const;
    Dictionary query_piece_pose_legal(const Array& dims, const Array& piece_cells,
                                      const Array& occupied_cells) const;
    Dictionary query_topology_axis_wrap_cell_step(const Array& dims, const Array& wrapped_axes,
                                                  const Array& coord, int64_t axis,
                                                  int64_t delta) const;
    Dictionary topology_transport_profile(const Variant& profile) const;
    Dictionary topology_transport_resolve_cell_step(const Variant& profile,
                                                    const Variant& query) const;
    Dictionary get_board_extent_contract() const;
    Dictionary validate_live_board_setup(const Variant& setup) const;
    // Value-owned, read-only production geometry for presentation conformance;
    // this observation does not construct or mutate a live session or its RNG.
    Array get_live_2d_production_piece_catalog() const;
    Array get_live_nd_production_piece_catalog() const;
    bool run_builtin_plain_2d_smoke_case() const;
    PackedStringArray list_plain_2d_parity_cases() const;
    String get_plain_2d_parity_status() const;
    String export_plain_2d_trace_json(const String& case_id) const;
    bool get_plain_2d_required_field_parity(const String& case_id) const;
    bool run_builtin_plain_nd_smoke_case() const;
    PackedStringArray list_plain_nd_parity_cases() const;
    String get_plain_nd_parity_status() const;
    String export_plain_nd_trace_json(const String& case_id) const;
    bool get_plain_nd_required_field_parity(const String& case_id) const;
    bool live_configure(int64_t dimension, const Dictionary& setup);
    Dictionary live_configure_checked(int64_t dimension, const Dictionary& setup);
    // Fixture seam: changes only the board of the unconfigured session, keeping its
    // fixed (unshuffled) piece order, so recorded traces stay independent of the
    // product default board.
    bool live_2d_configure_fixture_board(int64_t width, int64_t height);
    void live_reset(int64_t dimension);
    String live_apply_command(int64_t dimension, const String& command);
    String live_tick(int64_t dimension);
    // Detached latest receipt; idempotent and outside gameplay identity. Empty on
    // exhausted metadata. Invalid dimensions return explicit failure, no session.
    Dictionary live_last_transition_receipt(int64_t dimension) const;
    String live_snapshot_json(int64_t dimension) const;
    Dictionary live_next_piece_preview(int64_t dimension) const;
    Dictionary live_held_piece_preview(int64_t dimension) const;
    bool live_hold_available(int64_t dimension) const;
    Dictionary live_hard_drop_destination(int64_t dimension) const;
    String live_status(int64_t dimension) const;
    String live_state_hash(int64_t dimension) const;

    // Detached presentation field. All inputs/results are copied; failure cancels release.
    Dictionary endgame_begin(const Array& dims, const Array& cells, const Dictionary& config);
    Dictionary endgame_advance(double seconds);
    Dictionary endgame_snapshot() const;
    Dictionary endgame_retire(const Array& ids);
    // Copies already-projected presentation values into Godot's 3D+color buffer.
    // Owns no simulation state; invalid/nonfinite input returns an empty buffer.
    PackedFloat32Array endgame_instance_buffer(const Array& copies, const Basis& basis,
                                              const Transform3D& part, bool resize,
                                              int64_t capacity) const;
    // Execute Godot-owned projection data; camera is borrowed only during this call.
    // Returns copied packed groups/retirement IDs; malformed descriptors fail closed.
    Dictionary endgame_render_groups(const Dictionary& context, Camera3D* camera,
                                    const Rect2& view_rect, const Transform3D& global) const;
    Array endgame_instance_buffers(const PackedVector3Array& positions,
                                  const PackedFloat64Array& weights, const Basis& basis,
                                  const Array& parts, const Array& capacities, bool resize) const;
    // Same integrator, without exporting a diagnostic Dictionary for every frame.
    bool endgame_advance_in_place(double seconds);
    bool endgame_active() const;
    void endgame_retire_in_place(const PackedInt64Array& ids);
    void endgame_cancel();

  private:
    tet4d::core::EndgameField endgame_field_;
    template <typename Operation>
    auto with_live_session(int64_t dimension, Operation operation) const;

    std::unique_ptr<tet4d::core::ExplorerPieceRuntime> explorer_runtime_;
    mutable tet4d::core::Plain2DSession live_2d_session_;
    mutable tet4d::core::PlainNDSession live_3d_session_{3};
    mutable tet4d::core::PlainNDSession live_4d_session_{4};
};

} // namespace godot
