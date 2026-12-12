extends RefCounted

const SETTLE_LIMIT := 120
const STABLE_FRAMES := 4


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if tree == null or scene == null:
		return ["Stage 56B runtime tiling test requires SceneTree and live shell"]
	var original_size := tree.root.size
	tree.root.size = Vector2i(1600, 960)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	var hud = root.get_node_or_null("ReplayHud")
	if app == null or hud == null:
		root.queue_free()
		tree.root.size = original_size
		return ["Stage 56B runtime tiling test requires app and HUD"]

	var counts := [5, 6, 7, 8]
	for count in counts:
		if not app._start_configured_live_game(_setup(count)):
			failures.append("%d-slice runtime setup must start" % count)
			continue
		# Freeze gravity while leaving the app's camera and layout loop active.
		app._set_live_pause_states()
		if not await _wait_for_viewport(tree, app, hud):
			failures.append("%d-slice board viewport must settle before the drop" % count)
			continue
		var layout = app._renderer._presentation.projection.mapper.layer_layout
		var viewport_size: Vector2 = hud.board_viewport_size()
		if layout.viewport_size.distance_to(viewport_size) > 0.1:
			failures.append("%d-slice runtime layout must consume the displayed board viewport" % count)
		for columns in range(1, count + 1):
			if layout.projected_board_scale + 0.0001 < float(layout.candidate_snapshot(columns).get("projected_board_scale", 0.0)):
				failures.append("%d-slice runtime must maximize cell scale at %s" % [count, viewport_size])
		var before: Dictionary = layout.snapshot()
		var state_hash: String = app._live_bridge.live_state_hash(4)
		app._live_command("live_4d", "hard_drop")
		if app._live_bridge.live_state_hash(4) == state_hash:
			failures.append("%d-slice hard drop must change the live board state" % count)
		if not await _wait_for_viewport(tree, app, hud):
			failures.append("%d-slice board viewport must settle after the drop" % count)
			continue
		if hud.board_viewport_size() != viewport_size or app._renderer._presentation.projection.mapper.layer_layout.snapshot() != before:
			failures.append("%d-slice runtime layout must not depend on active-piece activity" % count)

	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	return failures


# Earlier UI tests can leave a resize in flight. A single matching pair can
# occur while the final container and camera updates are still queued.
func _wait_for_viewport(tree: SceneTree, app, hud) -> bool:
	var previous := Vector2.ZERO
	var stable_frames := 0
	for _frame in range(SETTLE_LIMIT):
		await tree.process_frame
		var viewport_size: Vector2 = hud.board_viewport_size()
		if viewport_size == previous and not app._pending_fit_view and hud._live_cockpit.fit_settled():
			stable_frames += 1
			if stable_frames >= STABLE_FRAMES:
				return true
		else:
			stable_frames = 0
		previous = viewport_size
	return false


func _setup(slice_count: int) -> Dictionary:
	var shape := [8, 16, 5, slice_count]
	return {
		"schema_version": 2,
		"contract_version": 1,
		"mode": "live_4d",
		"board_preset_id": "stage56_tiling",
		"board_shape": shape,
		"piece_set_id": "standard_4d_5",
		"random_mode": "fixed_seed",
		"seed": 1337,
		"initial_speed_level": 1,
		"topology_profile": {"contract_version": 1, "rank": 4, "dimensions": shape, "seams": []},
	}
