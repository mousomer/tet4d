extends RefCounted
const Model = preload("res://scripts/presentation/board_presentation_model.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const Orientation = preload("res://scripts/presentation/slice_local_orientation.gd")
class ScopedEngineErrors extends Logger:
	var errors: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			errors.append("%s: %s" % [code, rationale])


var failures: Array = []
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition and failures.size() < 30: failures.append(message)

func run() -> Array:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av9/batch_conformance.json"))
	var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var policy: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload.endgame_release.duplicate(true)
	policy.retained_volume_fraction = 0.0
	policy.minimum_escaping_fraction = 1.0
	var step: Array = policy.single_slice_anchor_step
	var singleton := Vector3(float(step[0]), float(step[1]), float(step[2]))
	for raw_shape in fixture.shapes:
		var shape: Array = raw_shape.map(func(value): return int(value))
		var cells: Array = []
		for index in int(fixture.source_cells):
			var point: Array = []
			for extent in shape: point.append(index % extent)
			cells.append({"position": point, "color_id": int(fixture.color_ids[index % fixture.color_ids.size()])})
		for slots in fixture.slots:
			for window in fixture.windows:
				var model = Model.new()
				model.configure({"dimension": shape.size(), "trace_type": "live_%dd" % shape.size(), "board_shape": shape}, Basis4D.new(slots.map(func(value): return int(value)), true), Orientation.new(float(fixture.orientation[0]), float(fixture.orientation[1])), 1.0, Vector2(float(window[0]), float(window[1])))
				for seconds in fixture.times:
					var fast = ClassDB.instantiate("Tet4DCoreApi")
					var legacy = ClassDB.instantiate("Tet4DCoreApi")
					fast.endgame_begin(shape, cells, policy)
					legacy.endgame_begin(shape, cells, policy)
					fast.endgame_advance_in_place(float(seconds))
					check(fast.endgame_snapshot() == legacy.endgame_advance(float(seconds)), "in-place advance preserves exact native snapshot")
					for style in fixture.styles:
						var context: Dictionary = model.continuous_projection_context(singleton, style == "simple")
						var result: Dictionary = fast.endgame_render_groups(context, null, Rect2(), Transform3D.IDENTITY)
						check(result.get("ok", false), "valid prepared projection accepted")
						if not result.get("ok", false): continue
						var expected := {}
						for cell in fast.endgame_snapshot().cells:
							var copies: Array = model.render_continuous_layers(cell.position, singleton).copies
							if style == "simple": copies = copies.filter(func(copy): return copy.weight >= 0.5).map(func(copy): return {"world_position": copy.world_position, "weight": 1.0}).slice(0, 1)
							var color := int(cell.color_id)
							if not expected.has(color): expected[color] = []
							expected[color].append_array(copies)
						check(result.groups.keys() == expected.keys(), "source/color ordering preserved")
						for color in expected:
							var group: Dictionary = result.groups[color]
							check(group.positions.size() == expected[color].size(), "same projected copy count")
							for index in expected[color].size():
								check(group.positions[index].is_equal_approx(expected[color][index].world_position), "batched position equals Godot oracle")
								check(is_equal_approx(group.weights[index], expected[color][index].weight), "batched slice weight equals Godot oracle")
							var parts: Array = []
							var capacities: Array = []
							for part_index in fixture.part_offsets.size():
								var offset: Array = fixture.part_offsets[part_index]
								var euler: Array = fixture.part_eulers[part_index]
								var scale: Array = fixture.part_scales[part_index]
								var part_basis := Basis.from_euler(Vector3(float(euler[0]), float(euler[1]), float(euler[2]))).scaled(Vector3(float(scale[0]), float(scale[1]), float(scale[2])))
								parts.append(Transform3D(part_basis, Vector3(float(offset[0]), float(offset[1]), float(offset[2]))))
								capacities.append(cells.size() * 2)
							var buffers: Array = fast.endgame_instance_buffers(group.positions, group.weights, model.local_render_basis(), parts, capacities, style == "resize")
							check(buffers.size() == parts.size(), "all mesh parts packed together")
							var old_copies: Array = []
							for index in group.positions.size(): old_copies.append({"world_position": group.positions[index], "weight": group.weights[index]})
							for index in parts.size():
								check(buffers[index].to_byte_array() == fast.endgame_instance_buffer(old_copies, model.local_render_basis(), parts[index], style == "resize", capacities[index]).to_byte_array(), "packed bytes exactly match per-part reference")
					if shape.size() == 4 and model.projection.mapper.current_layer_count() == 1:
						var old_stride: float = model.projection.mapper.slice_stride
						model.projection.mapper.slice_stride = 0.0
						var collapsed: Dictionary = fast.endgame_render_groups(model.continuous_projection_context(singleton, false), null, Rect2(), Transform3D.IDENTITY)
						check(collapsed.get("ok", false), "zero-spacing singleton descriptor preserves reference acceptance")
						if collapsed.get("ok", false):
							var offsets := {}
							for cell in fast.endgame_snapshot().cells:
								var color := int(cell.color_id)
								var offset: int = offsets.get(color, 0)
								var reference: Dictionary = model.render_continuous_layers(cell.position, singleton)
								check(collapsed.groups[color].positions[offset].is_equal_approx(reference.copies[0].world_position), "zero-spacing position matches retained Godot oracle")
								offsets[color] = offset + 1
						model.projection.mapper.slice_stride = old_stride
					var before: Dictionary = fast.endgame_snapshot()
					check(not fast.endgame_render_groups({}, null, Rect2(), Transform3D.IDENTITY).get("ok", false), "invalid projection fails closed")
					check(before == fast.endgame_snapshot(), "render query cannot mutate native field")
	await _camera_and_lifecycle(fixture, policy, singleton)
	print("AV9 batch conformance checks: ", checks)
	return failures


func _camera_and_lifecycle(fixture: Dictionary, policy: Dictionary, singleton: Vector3) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	var p: Array = fixture.camera_position
	camera.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	camera.look_at(Vector3.ZERO)
	var shape: Array = fixture.shapes.back().map(func(value): return int(value))
	var cells: Array = []
	for index in int(fixture.source_cells):
		var point: Array = []
		for extent in shape: point.append(index % extent)
		cells.append({"position": point, "color_id": int(fixture.color_ids[index % fixture.color_ids.size()])})
	var model = Model.new()
	model.configure({"dimension": shape.size(), "trace_type": "live_4d", "board_shape": shape})
	var api = ClassDB.instantiate("Tet4DCoreApi")
	api.endgame_begin(shape, cells, policy)
	var viewport := camera.get_viewport().get_visible_rect()
	var f: Array = fixture.clip_fraction
	var rect := Rect2(viewport.position + viewport.size * Vector2(float(f[0]), float(f[1])), viewport.size * Vector2(float(f[2]), float(f[3])))
	var offset: Array = fixture.global_offset
	var global := Transform3D(Basis.IDENTITY, Vector3(float(offset[0]), float(offset[1]), float(offset[2])))
	var context: Dictionary = model.continuous_projection_context(singleton, false)
	var expected_gone: Array = []
	for cell in api.endgame_snapshot().cells:
		var visible := false
		for copy in model.render_continuous_layers(cell.position, singleton).copies:
			var world: Vector3 = global * copy.world_position
			visible = visible or (not camera.is_position_behind(world) and rect.has_point(camera.unproject_position(world)))
		if not visible: expected_gone.append(cell.id)
	var projected: Dictionary = api.endgame_render_groups(context, camera, rect, global)
	check(Array(projected.gone) == expected_gone, "batched viewport retirement equals Godot camera oracle")
	var legacy = ClassDB.instantiate("Tet4DCoreApi")
	legacy.endgame_begin(shape, cells, policy)
	api.endgame_retire_in_place(projected.gone)
	check(api.endgame_snapshot() == legacy.endgame_retire(expected_gone), "in-place retirement equals legacy snapshot API")
	var bad := context.duplicate(true)
	bad.slots = PackedInt32Array([0, 0, 0, 0])
	check(not api.endgame_render_groups(bad, null, Rect2(), Transform3D.IDENTITY).get("ok", false), "malformed basis rejected")
	check(api.endgame_instance_buffers(PackedVector3Array([Vector3.ZERO]), PackedFloat64Array([NAN]), Basis.IDENTITY, [Transform3D.IDENTITY], [1], false).is_empty(), "nonfinite packed input fails closed")
	check(api.endgame_instance_buffers(PackedVector3Array([Vector3.ZERO]), PackedFloat64Array([1.0]), Basis.IDENTITY, [Transform3D.IDENTITY], [cells.size() * 2 + 1], false).is_empty(), "packing bound derives from source domain")
	camera.queue_free()
	await tree.process_frame
	var renderer = load("res://scripts/rendering/trace_scene_renderer.gd").new()
	tree.root.add_child(renderer)
	renderer.set_process(false)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json")).source_files["config/ui/gameplay_feedback.json"].payload
	renderer.configure_completion(config)
	var snapshot := {"dimension": shape.size(), "trace_type": "live_4d", "board_shape": shape, "locked_cells": cells, "active_cells": [], "ghost_cells": [], "game_over": true}
	renderer.render_snapshot(snapshot)
	check(renderer.begin_endgame(snapshot), "real renderer begins packed field")
	var before: Dictionary = renderer._release_state.duplicate(true)
	renderer.advance_endgame(float(policy.fixed_step_seconds))
	check(renderer._release_state_dirty, "normal frame avoids diagnostic snapshot serialization")
	check(renderer._release_state == renderer._release_api.endgame_snapshot(), "inspection lazily exports the exact current snapshot")
	check(not renderer._release_state_dirty, "inspection cache is current")
	renderer._release_suspended = true
	before = renderer._release_state.duplicate(true)
	renderer.advance_endgame(float(policy.fixed_step_seconds))
	check(renderer._release_state == before, "suspension still freezes exact field")
	renderer.cancel_endgame()
	check(not renderer.endgame_active() and renderer._release_state.is_empty(), "cancel clears active state and inspection cache")
	check(renderer.begin_endgame(snapshot), "off-tree regression starts from a configured renderer")
	var engine_errors := ScopedEngineErrors.new()
	OS.add_logger(engine_errors)
	tree.root.remove_child(renderer)
	renderer.advance_endgame(float(policy.fixed_step_seconds))
	var field_preserved: bool = renderer.endgame_active() and renderer._release_state.get("ok", false)
	renderer.cancel_endgame()
	renderer.free()
	OS.remove_logger(engine_errors)
	check(field_preserved, "off-tree batch rendering preserves the field without a camera")
	check(engine_errors.errors.is_empty(), "off-tree rendering logged engine errors: %s" % engine_errors.errors)
	await tree.process_frame
