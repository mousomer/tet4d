extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var owner := OS.get_environment("TET4D_AV9_STATE_ROOT").simplify_path().trim_suffix("/")
	if args.size() != 2 or owner.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(owner + "/"):
		quit(2)
		return
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av9/density_profile.json"))
	var chosen: Dictionary = {}
	for board in JSON.parse_string(FileAccess.get_file_as_string(args[0])).boards:
		if board.id == policy.board: chosen = board
	if chosen.is_empty():
		quit(2)
		return
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	for frame in int(policy.warmup_frames): await process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	var renderer = app._renderer
	renderer.set_process(false)
	var Spec = load("res://scripts/ui/game_setup/game_setup_spec.gd")
	var model = load("res://scripts/ui/game_setup/game_setup_model.gd").new()
	var setup: Dictionary = model.canonical_session_setup("live_4d").duplicate(true)
	setup.board_preset_id = "custom"
	setup.board_shape = chosen.shape.map(func(value): return int(value))
	setup.topology_profile = Spec.bounded_topology_profile(setup.board_shape)
	if not app._start_configured_live_game(setup):
		quit(3)
		return
	app.apply_presentation_profile(app._presentation_profile.with_overrides({"display.cockpit_layout": policy.layout, "endgame.boundary_mode": policy.boundary_mode, "accessibility.reduced_motion": false}))
	hud._set_onboarding_visible(false)
	hud._settings_store.set_value("display.windowed_size", policy.window)
	hud._apply_window_mode("windowed")
	root.size = Vector2i(int(policy.window[0]), int(policy.window[1]))
	root.content_scale_size = root.size
	for frame in int(policy.warmup_frames): await process_frame
	var snapshot: Dictionary = app._current_snapshot.duplicate(true)
	snapshot.locked_cells = chosen.locked_cells
	snapshot.active_cells = []
	snapshot.ghost_cells = []
	snapshot.game_over = true
	app._current_snapshot = snapshot
	app._refresh_render()
	app._refresh_hud()
	app._fit_view()
	renderer._release_profile_enabled = true
	var started := Time.get_ticks_usec()
	if not renderer.begin_endgame(snapshot):
		quit(3)
		return
	var begin_us := Time.get_ticks_usec() - started
	var rows: Array = []
	var fixed_step: float = renderer._release_policy.fixed_step_seconds
	for frame in int(policy.sample_frames) + int(policy.warmup_frames):
		started = Time.get_ticks_usec()
		renderer.advance_endgame(fixed_step)
		var cpu_us := Time.get_ticks_usec() - started
		await process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		if frame >= int(policy.warmup_frames):
			rows.append({"cpu_us": cpu_us, "frame_us": Time.get_ticks_usec() - started, "stages": renderer._release_profile.duplicate(true)})
	var output := {"source_cells": chosen.locked_cells.size(), "retained_cells": renderer._release_state.cells.size(), "begin_us": begin_us, "samples": rows}
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	file.store_string(JSON.stringify(output, "\t") + "\n")
	file.close()
	scene.queue_free()
	await process_frame
	quit()
