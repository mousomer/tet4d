extends RefCounted
# Live 4D slice transition: a pure slice move (Q/E) draws the piece in the slice
# it left and the one it entered for the configured time, as Fade or Shrink and
# Grow; Simple jumps. Display only: real cell positions change at once.
const Renderer = preload("res://scripts/rendering/trace_scene_renderer.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
var failures: Array = []


func check(value: bool, message: String) -> void:
	if not value: failures.append(message)


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var policy: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload
	var seconds := float(policy.slice_transition.duration_seconds)
	check(seconds > 0.0, "slice transition duration is configured")
	for mode in ["simple", "fade", "resize"]:
		var renderer = _renderer(tree, policy, {"slice_set.transition": mode})
		renderer.render_snapshot(_snap(0))
		check(renderer.slice_move_progress() < 0.0, "%s: the first frame has nothing to transition from" % mode)
		renderer.render_snapshot(_snap(1))
		var targets: Array = _nodes(renderer, "active")
		check(targets.size() == 2 and targets.all(func(node): return _world(renderer, node.get_meta("canonical_position")).is_equal_approx(node.position)), "%s: real active cells move at once" % mode)
		if mode == "simple":
			check(renderer.slice_move_progress() < 0.0 and _nodes(renderer, "active_slice_source").is_empty(), "simple: a slice move jumps")
		else:
			check(is_equal_approx(renderer.slice_move_progress(), 0.0), "%s: a slice move starts a transition" % mode)
			check(_positions(_nodes(renderer, "active_slice_source")) == _expected(renderer, 0), "%s: source copies sit in the slice the piece left" % mode)
			renderer.advance_slice_move(seconds * 0.5)
			var sources: Array = _nodes(renderer, "active_slice_source")
			check(sources.all(func(node): return is_equal_approx(node.get_meta("slice_transition_weight"), 0.5)) and targets.all(func(node): return is_equal_approx(node.get_meta("slice_transition_weight"), 0.5)), "%s: halfway weights split evenly" % mode)
			if DisplayServer.get_name() != "headless": _check_batches(renderer, mode)
			renderer.render_snapshot(_snap(1))
			check(is_equal_approx(renderer.slice_move_progress(), 0.5) and _nodes(renderer, "active_slice_source").size() == 2, "%s: a refresh of the same state keeps the transition" % mode)
			renderer.render_snapshot(_snap(2))
			check(is_equal_approx(renderer.slice_move_progress(), 0.0) and _positions(_nodes(renderer, "active_slice_source")) == _expected(renderer, 1), "%s: a new slice move restarts from the last real position" % mode)
			renderer.advance_slice_move(seconds)
			check(renderer.slice_move_progress() < 0.0 and _nodes(renderer, "active_slice_source").is_empty(), "%s: the transition ends and source copies hide" % mode)
			check(_nodes(renderer, "active").all(func(node): return is_equal_approx(node.get_meta("slice_transition_weight"), 1.0)), "%s: target cells end at full weight" % mode)
			renderer.render_snapshot(_snap(1))
			renderer.render_snapshot(_snap(1, 2))
			check(renderer.slice_move_progress() < 0.0, "%s: a gravity step cuts the transition short" % mode)
			renderer.render_snapshot(_snap(1, 2, true))
			check(renderer.slice_move_progress() < 0.0, "%s: game over never starts a slice transition" % mode)
		renderer.queue_free()
	var reduced = _renderer(tree, policy, {"slice_set.transition": "fade", "accessibility.reduced_motion": true})
	reduced.render_snapshot(_snap(0))
	reduced.render_snapshot(_snap(1))
	check(reduced.slice_move_progress() < 0.0, "reduced motion always jumps")
	reduced.queue_free()
	await tree.process_frame
	return failures


func _renderer(tree: SceneTree, policy: Dictionary, overrides: Dictionary):
	var renderer = Renderer.new()
	tree.root.add_child(renderer)
	renderer.set_process(false)
	var values := {"accessibility.reduced_motion": false}
	values.merge(overrides, true)
	renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides(values))
	renderer.configure_completion(policy)
	return renderer


func _snap(w: int, y: int = 1, game_over: bool = false) -> Dictionary:
	return {"dimension": 4, "trace_type": "live_4d", "board_shape": [4, 6, 3, 4], "locked_cells": [], "ghost_cells": [], "game_over": game_over,
		"active_cells": [{"position": [1, y, 1, w], "color_id": 3}, {"position": [2, y, 1, w], "color_id": 3}]}


func _nodes(renderer, role: String) -> Array:
	var found: Array = []
	for pool in renderer._board_pool.values():
		for node in pool:
			if node.get_parent() != null and node.visible and str(node.get_meta("presentation_role", "")) == role: found.append(node)
	return found


func _world(renderer, position: Array) -> Vector3:
	return renderer._presentation.render_active_world_position(position)


func _positions(nodes: Array) -> Array:
	var result: Array = nodes.map(func(node): return node.position)
	result.sort()
	return result


func _expected(renderer, w: int) -> Array:
	var result: Array = _snap(w).active_cells.map(func(cell): return _world(renderer, cell.position))
	result.sort()
	return result


func _check_batches(renderer, mode: String) -> void:
	renderer._sync_board_batches()
	var halo_keys := {}
	for pool_key in renderer._board_pool:
		var part_index := 0
		for part in renderer._board_pool[pool_key][0].get_children():
			if not part is MeshInstance3D: continue
			if part.name == "Halo": halo_keys[pool_key + "/" + str(part_index)] = true
			part_index += 1
	check(not halo_keys.is_empty(), "live pieces carry halo parts")
	for key in renderer._board_batches:
		if not key.begins_with("active/"): continue
		var batch: MultiMeshInstance3D = renderer._board_batches[key]
		for index in batch.multimesh.visible_instance_count:
			var alpha: float = batch.multimesh.get_instance_color(index).a
			var scale: float = batch.multimesh.get_instance_transform(index).basis.get_scale().x
			if mode == "fade" or halo_keys.has(key): check(is_equal_approx(alpha, 0.5), "%s: halfway cells and halos are drawn at half opacity" % mode)
			else: check(is_equal_approx(alpha, 1.0) and scale < 0.99, "resize: halfway cells are opaque and smaller")
