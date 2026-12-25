extends RefCounted

const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const Policy = preload("res://scripts/presentation/endgame_release_policy.gd")
const Registry = preload("res://scripts/ui/settings/settings_registry.gd")
const Store = preload("res://scripts/ui/settings/settings_store.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const ExportBundle = preload("res://scripts/design_lab/design_export_bundle.gd")

class CountingRenderer:
	extends "res://scripts/rendering/trace_scene_renderer.gd"
	var board_syncs := 0
	func _sync_board_batches() -> void:
		board_syncs += 1
		super._sync_board_batches()

var failures: Array = []

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var config: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload
	check(Policy.select(config.endgame_release, config.endgame_boundary_modes, "unknown").is_empty(), "invalid boundary selection fails closed")
	check(Policy.select(config.endgame_release, config.endgame_boundary_modes, "mixed") == config.endgame_release, "mixed preserves AV6 policy exactly")
	var api = ClassDB.instantiate("Tet4DCoreApi")
	api.endgame_begin([4, 4], [{"position": [1, 1], "color_id": 3}], config.endgame_release)
	var position := Vector3(1.0, -2.0, 3.0)
	var basis := Basis(Vector3.UP, 0.3)
	var part := Transform3D(Basis.IDENTITY, Vector3(0.1, 0.2, 0.3))
	for resize in [false, true]:
		var packed: PackedFloat32Array = api.endgame_instance_buffer([{"world_position": position, "weight": 0.25}], basis, part, resize, 2)
		var expected := Transform3D(basis * (0.25 if resize else 1.0), position) * part
		check(packed.size() == 32, "capacity buffer includes two 16-float engine records")
		for axis in 3:
			for column in 3:
				check(is_equal_approx(packed[axis * 4 + column], expected.basis[column][axis]), "packed GPU basis rows match existing transform")
			check(is_equal_approx(packed[axis * 4 + 3], expected.origin[axis]), "packed GPU translation matches")
		check(is_equal_approx(packed[15], 1.0 if resize else 0.25), "packed alpha follows slice style")
		for index in range(16, 32): check(packed[index] == 0.0, "unused capacity is cleared")
	check(api.endgame_instance_buffer([{"world_position": Vector3(NAN, 0, 0), "weight": 1.0}], basis, part, false, 1).is_empty(), "packing rejects nonfinite positions")
	check(api.endgame_instance_buffer([], basis, part, false, 3).is_empty(), "packing capacity cannot exceed the source identity domain times two slice copies")
	api.endgame_cancel()
	check(api.endgame_instance_buffer([], basis, part, false, 1).is_empty(), "cancel releases packing domain")
	var registry = Registry.new()
	registry.load_from_path(Registry.REGISTRY_PATH)
	var legacy := {"preset_type": ExportBundle.PRESET_TYPE, "preset_schema_version": ExportBundle.PRESET_SCHEMA_VERSION, "preset_id": "legacy_boundary", "presentation_profile_schema_version": Profile.SCHEMA_VERSION, "properties": registry.default_values(), "semantic_owners": {}}
	for spec in registry.settings: legacy.semantic_owners[spec.id()] = spec.semantic_owner()
	for added in ["endgame.boundary_mode", "camera.keep_upright"]:
		legacy.properties.erase(added)
		legacy.semantic_owners.erase(added)
	var conformed: Dictionary = ExportBundle.new(registry).conform_preset_document(legacy)
	check(conformed.ok and conformed.profile.value("endgame.boundary_mode") == "mixed", "AV6 design exports resolve the canonical mixed default")
	check(conformed.ok and conformed.profile.value("camera.keep_upright") == false, "exports older than Tilt Lock resolve to free tilt")
	check(not legacy.semantic_owners.has("endgame.boundary_mode"), "export compatibility leaves source metadata unchanged")
	var path := "user://av78-boundary-mode-test.json"
	var store = Store.new(registry, path)
	store.set_value("endgame.boundary_mode", "escape")
	var restored = Store.new(registry, path)
	check(restored.value("endgame.boundary_mode") == "escape", "boundary setting persists")
	check(not restored.set_value("endgame.boundary_mode", "unknown"), "unknown mode cannot be persisted")
	var opening = Profile.canonical_defaults().with_overrides({"endgame.boundary_mode": "escape"})
	check(opening.with_style_of(Profile.canonical_defaults()).value("endgame.boundary_mode") == "escape", "style changes preserve boundary preference")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for dimension in [2, 3, 4]:
		var shape: Array = []
		var first: Array = []
		var second: Array = []
		var third: Array = []
		for axis in dimension:
			shape.append(4)
			first.append(1)
			second.append(2)
			third.append(0)
		var snapshot := {"dimension": dimension, "trace_type": "live_%dd" % dimension, "board_shape": shape, "locked_cells": [{"position": first, "color_id": 3}, {"position": second, "color_id": 4}, {"position": third, "color_id": 3}], "active_cells": [], "ghost_cells": [], "game_over": true}
		for mode in config.endgame_boundary_modes:
			var renderer := CountingRenderer.new()
			tree.root.add_child(renderer)
			renderer.set_process(false)
			renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"endgame.boundary_mode": mode, "accessibility.reduced_motion": false}))
			renderer.configure_completion(config)
			for cycle in 3:
				renderer.render_snapshot(snapshot)
				check(renderer._board_pool["locked/3"][0].get_child_count() > 0 and renderer._board_pool["locked/3"][1].get_child_count() == 0, "same-appearance identities share prototype geometry rather than hidden mesh instances")
				check(renderer.begin_endgame(snapshot), "%s %dD begins" % [mode, dimension])
				var escaping := 0
				for cell in renderer._release_state.cells:
					if cell.escaping: escaping += 1
				if mode == "confined": check(escaping == 0, "confined never escapes")
				if mode == "escape": check(escaping == snapshot.locked_cells.size(), "escape releases every source identity")
				check(not renderer._cell_root.visible and not renderer._board_batch_root.visible, "ordinary board roots hidden during release")
				var syncs: int = renderer.board_syncs
				var batches := renderer._release_batches.duplicate()
				renderer.advance_endgame(0.05)
				check(renderer.board_syncs == syncs, "release frame does not synchronize hidden ordinary buffers")
				renderer._refresh_settled_weights(true)
				check(renderer.board_syncs == syncs, "camera/depth refresh also skips the hidden ordinary board during release")
				check(renderer._release_batches == batches, "release batches reused")
				var frozen: Dictionary = renderer._release_state.duplicate(true)
				renderer.cancel_endgame(0, "suspended")
				renderer.advance_endgame(1.0)
				check(renderer._release_state == frozen, "suspension preserves the field")
				renderer._release_suspended = false
				renderer.set_layout_viewport_size(Vector2(1440, 900))
				if dimension == 4: renderer._live_4d_basis = Basis4D.new([-1, 2, 3, -4], true)
				renderer.render_snapshot(snapshot)
				check(renderer._release_state.cells.map(func(cell): return cell.id) == frozen.cells.map(func(cell): return cell.id), "resize and signed basis preserve IDs")
				renderer.cancel_endgame()
				check(renderer._cell_root.visible and renderer._board_batch_root.visible, "cancel restores ordinary roots")
				check(renderer._release_state.is_empty() and renderer._release_batches.is_empty() and renderer._release_root.get_child_count() == 0, "cancel detaches all field resources synchronously")
				await tree.process_frame
			if dimension == 4:
				renderer.render_snapshot(snapshot)
				renderer.begin_endgame(snapshot)
				renderer.experimental_4d_view = 1
				renderer.render_snapshot(snapshot)
				check(renderer._release_state.is_empty(), "unsupported projection cancels actual rendered field")
				renderer.experimental_4d_view = 0
			renderer.render_snapshot(snapshot)
			renderer.begin_endgame(snapshot)
			renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"accessibility.reduced_motion": true}))
			check(renderer._release_state.is_empty() and renderer._release_batches.is_empty(), "profile/Reduced Motion change tears down active field")
			check(not renderer.begin_endgame(snapshot), "Reduced Motion does not launch a field")
			renderer.queue_free()
			await tree.process_frame
	return failures
