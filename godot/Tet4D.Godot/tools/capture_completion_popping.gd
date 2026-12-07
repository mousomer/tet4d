extends SceneTree

# Reproducible rendered fixture evidence; never part of ordinary gameplay.
const Test = preload("res://tests/test_completion_popping.gd")
const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
var _output := ""
var _protocol: Dictionary = {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass an output directory after --")
		quit(1)
		return
	_output = args[0]
	DirAccess.make_dir_recursive_absolute(_output)
	_protocol = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av4/render_acceptance.json"))
	root.size = Vector2i(int(_protocol.window_size[0]), int(_protocol.window_size[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	call_deferred("_run")

func _run() -> void:
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	app._renderer.set_process(false)
	var renderer = app._renderer
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	var helper = Test.new()
	var results: Array = []
	for selected in _protocol.cases:
		var case: Dictionary = {}
		for candidate in corpus.cases:
			if candidate.id == selected: case = candidate
		var mode := "live_%dd" % int(case.dimension)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		app._start_ordinary_live_mode(mode, false, false)
		app.apply_presentation_profile(app._presentation_profile.with_overrides({"accessibility.reduced_motion": false}))
		hud._set_persistent_setting("interface.show_onboarding", false)
		hud._set_onboarding_visible(false)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		var geometry: Dictionary
		if int(case.dimension) == 2:
			app._live_bridge = Bridge.new()
			app._live_bridge.live_2d_configure_fixture_board(int(case.shape[0]), int(case.shape[1]))
			app._refresh_live_snapshot(mode)
			app._begin_live_feedback_session(mode)
			app._fit_view()
			for frame in int(_protocol.warmup_frames): await process_frame
			hud._set_onboarding_visible(false)
			app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
			app._live_command(mode, "hard_drop")
			geometry = app.live_completion_geometry()
		else:
			geometry = helper._geometry(case)
			app._current_snapshot = helper._snapshot(geometry)
			app._refresh_render()
			app._fit_view()
			for frame in int(_protocol.warmup_frames): await process_frame
			renderer.begin_completion(geometry)
		if geometry.is_empty() or not renderer.completion_animated():
			push_error("Capture requires actual completion geometry: " + selected + " router=" + app._live_feedback_router.diagnostic() + " suspended=" + str(app._live_feedback_router._suspended))
			quit(1)
			return
		var native_hash: String = app._live_bridge.live_state_hash(int(case.dimension))
		var directory := _output.path_join(selected)
		DirAccess.make_dir_recursive_absolute(directory)
		var duration: float = renderer._completion_timeline.policy.wave_duration_ms + renderer._completion_timeline.policy.pop_duration_ms
		var frames := ceili(duration / float(_protocol.capture_step_ms)) + 1
		for index in frames:
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.save_png(directory.path_join("frame_%04d.png" % index))
			renderer.advance_completion(float(_protocol.capture_step_ms) / 1000.0)
		var metrics := {"case": selected, "dimension": int(case.dimension), "cleared_cells": geometry.completion.cleared_cells.size(), "survivors": geometry.completion.survivors.size(), "actual_window_size": [root.size.x, root.size.y], "peak_overlay_nodes": 0, "peak_visible_instances": 0, "off_ms": [], "on_ms": []}
		for enabled in [false, true]:
			renderer.cancel_completion()
			for frame in int(_protocol.warmup_frames): await process_frame
			var previous := Time.get_ticks_usec()
			var started := previous
			var samples := 0
			while (samples < int(_protocol.sample_frames) or float(previous - started) / 1000000.0 < float(_protocol.sample_min_seconds)) and float(previous - started) / 1000000.0 < float(_protocol.sample_deadline_seconds):
				if enabled:
					if not renderer.completion_animated(): renderer.begin_completion(geometry)
					renderer.advance_completion(float(_protocol.capture_step_ms) / 1000.0)
				metrics.peak_overlay_nodes = maxi(int(metrics.peak_overlay_nodes), renderer._completion_root.get_child_count())
				metrics.peak_visible_instances = maxi(int(metrics.peak_visible_instances), renderer.completion_visible_instances())
				await process_frame
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				metrics["on_ms" if enabled else "off_ms"].append(float(now - previous) / 1000.0)
				previous = now
				samples += 1
		metrics["native_hash_unchanged"] = app._live_bridge.live_state_hash(int(case.dimension)) == native_hash
		results.append(metrics)
		renderer.cancel_completion()
	var output := FileAccess.open(_output.path_join("frame_metrics.json"), FileAccess.WRITE)
	output.store_string(JSON.stringify({"godot": Engine.get_version_info(), "protocol": _protocol, "results": results}, "  ") + "\n")
	output.close()
	scene.queue_free()
	await process_frame
	quit()
