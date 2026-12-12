extends RefCounted

const Inspector = preload("res://scripts/ui/p4_slice_inspector.gd")
const View4D = TraceCoordinateMapper.View4D


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var shell := (load("res://scenes/game_bootstrap.tscn") as PackedScene).instantiate()
	tree.root.add_child(shell)
	await tree.process_frame
	await tree.process_frame
	var app = shell.get_node("App")
	var hud = shell.get_node("ReplayHud")
	app.set_process(false)
	var shape := [5, 10, 4, 4]
	var setup := {
		"schema_version": 2, "contract_version": 1, "mode": "live_4d",
		"board_preset_id": "p4_test", "board_shape": shape,
		"piece_set_id": "standard_4d_5", "random_mode": "fixed_seed", "seed": 1337,
		"initial_speed_level": 1,
		"topology_profile": {"contract_version": 1, "rank": 4, "dimensions": shape, "seams": []},
	}
	if app._p4_inspector == null:
		app._install_p4_inspector()
	var inspector: Inspector = app._p4_inspector
	var renderer: TraceSceneRenderer = app._renderer
	var baseline := ""
	for view in [View4D.W_SLICES, View4D.TESSERACT, View4D.PROJECTION]:
		app._start_configured_live_game(setup.duplicate(true), false, true)
		app._update_p4_visibility()
		if not inspector.is_visible_in_tree() or inspector._view_picker.selected != View4D.W_SLICES:
			failures.append("The prototype must open Play at the W-slice baseline")
		inspector._select_view(view)
		app._reset_playback()
		hud._set_onboarding_visible(false)
		var before := int(app._current_snapshot.get("frame_index", -1))
		app._process(app._live_gravity_interval_seconds + 0.001)
		if int(app._current_snapshot.get("frame_index", -1)) <= before:
			failures.append("Gravity must advance a real 4D Play session in view %d" % view)
		app._live_command("live_4d", "hard_drop")
		var hash: String = app._live_bridge.live_state_hash(4)
		if hash.is_empty():
			failures.append("P4 Play test requires the native runtime")
		if view == View4D.W_SLICES:
			baseline = hash
		elif hash != baseline:
			failures.append("P4 view %d changed the native state for the same seeded commands" % view)

	if not app._start_p4_overlap_drill():
		failures.append("The P4 overlap drill must start a native 4D game")
	else:
		var occupied := {}
		var has_stack := false
		for cell in app._current_snapshot.get("locked_cells", []):
			var coordinate: Array = cell.position
			var local := Vector3i(coordinate[0], coordinate[1], coordinate[2])
			if occupied.has(local) and occupied[local] != coordinate[3]:
				has_stack = true
			occupied[local] = coordinate[3]
		if not has_stack or not app._waiting_to_start or app._live_snapshot_game_over():
			failures.append("The P4 drill must wait at Ready with a playable cross-slice stack")
		app._update_p4_visibility()
		inspector._select_view(View4D.PROJECTION)
		for frame in range(3):
			await tree.process_frame
		var inspect_key := InputEventKey.new()
		inspect_key.pressed = true
		inspect_key.keycode = KEY_F8
		if not inspector.handle_key(inspect_key):
			failures.append("The keyboard cursor must work in live 4D projection")
		inspector._process(0.0)
		if "locked" not in inspector._readout.text or "W slice" not in inspector._readout.text:
			failures.append("Keyboard inspection must show a live cell's exact slice and role")
		app._enter_live_mode("live_3d")
		app._update_p4_visibility()
		if inspector.visible or renderer.experimental_4d_view != View4D.W_SLICES:
			failures.append("P4 controls and view must leave with 4D Play")
		app._enter_live_mode("live_4d")

	var fixture := {
		"trace_type": "live_4d", "dimension": 4, "board_shape": shape,
		"locked_cells": [{"position": [1, 5, 1, 0], "color_id": 1}],
		"ghost_cells": [{"position": [1, 5, 1, 1], "color_id": 1}],
		"active_cells": [{"position": [1, 5, 1, 3], "color_id": 1}],
	}
	for view in [View4D.TESSERACT, View4D.PROJECTION]:
		renderer.experimental_4d_view = view
		renderer.render_snapshot(fixture)
		var cells := renderer.inspection_cells
		if cells.size() != 3:
			failures.append("P4 view %d silently dropped fixture contributions" % view)
			continue
		if [cells[0].layer, cells[1].layer, cells[2].layer] != [0, 1, 3]:
			failures.append("P4 contributions must retain their exact layer")
		if renderer.inspection_slice_labels() != PackedStringArray(["W slice 1", "W slice 2", "W slice 3", "W slice 4"]):
			failures.append("P4 labels must match the W-slice labels")
		var first: Vector3 = cells[0].node.global_position
		var last: Vector3 = cells[2].node.global_position
		var direction := (last - first).normalized() if view == View4D.TESSERACT else Vector3.FORWARD
		var hits: Array[Dictionary] = Inspector.ray_hits(cells, first - direction * 8.0, direction)
		if hits.size() != 3:
			failures.append("P4 view %d must expose all three occluded or coincident hits" % view)
		renderer.set_isolated_slice(1)
		if cells[0].node.visible or not cells[1].node.visible or cells[2].node.visible:
			failures.append("Isolating W slice 2 must show its ghost alone")
		if Inspector.ray_hits(cells, first - direction * 8.0, direction).size() != 3:
			failures.append("Isolation must retain the complete inspection result")
		renderer.set_isolated_slice(-1)
		if view == View4D.PROJECTION and (cells[0].node.visible or cells[1].node.visible or not cells[2].node.visible):
			failures.append("Projection must give coincident active cells visual priority")
	renderer.set_live_4d_basis(preload("res://scripts/presentation/slice_basis_4d.gd").identity().turned("xw", 1), false)
	renderer.render_snapshot(fixture)
	if renderer.inspection_slice_labels()[0].begins_with("W "):
		failures.append("P4 must identify the signed slice axis after a basis turn")
	shell.queue_free()
	await tree.process_frame
	return failures
