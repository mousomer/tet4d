extends SceneTree

# Measurement harness only: actual production game scene and Metal renderer.
# User arguments: config.json performance_boards.json existing_output_directory.
var _config: Dictionary
var _out: String
var _root_node
var _app
var _hud
var _records: Array = []
var _failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or DisplayServer.get_name() == "headless":
		push_error("AV0 baseline requires a real window: -- config boards output")
		quit(2)
		return
	_config = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var board_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	_out = args[2]
	if not DirAccess.dir_exists_absolute(_out):
		quit(2)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_root_node = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(_root_node)
	_app = _root_node.get_node("App")
	_hud = _root_node.get_node("ReplayHud")
	for frame in int(_config.settle_frames):
		await process_frame
	_app.set_process(false)
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir().path_join("av0"))
	_hud._set_onboarding_visible(false)
	
	for board in board_data.boards:
		var selected := OS.get_environment("TET4D_AV0_ONLY_BOARDS")
		if not selected.is_empty() and not str(board.id) in selected.split(","):
			continue
		# Cover both reference sizes/layouts and actual persisted-profile reload.
		# Full Cartesian multiplication adds no different renderer load; record
		# the exact selected combination in every observation.
		for variant in range(_config.layouts.size()):
			var layout: String = _config.layouts[variant]
			var size_value: Array = _config.window_sizes[(variant + int(board.dimension)) % _config.window_sizes.size()]
			var profile_state := "fresh" if variant == 0 else "saved"
			await _configure(board, layout, size_value, profile_state)
			if _failed:
				quit(3)
				return
			for workload in _config.workloads:
				await _measure(board, layout, size_value, profile_state, workload)
	# Actual native input cost uses legal configured sessions, not synthetic boards.
	for dimension_key in _config.command_samples:
		if OS.get_environment("TET4D_AV0_NATIVE_INPUT") == "0":
			continue
		for layout in _config.layouts:
			var dimension := int(dimension_key)
			var pixels := Vector2i(Vector2(float(_config.window_sizes[0][0]), float(_config.window_sizes[0][1])) * DisplayServer.screen_get_scale())
			DisplayServer.window_set_size(pixels)
			var mode := "live_%dd" % dimension
			var setup: Dictionary = _hud.configured_live_setup(mode)
			setup.random_mode = "fixed_seed"
			setup.seed = int(_config.seed)
			if not _app._start_configured_live_game(setup):
				quit(3)
				return
			_app.set_process(false)
			var profile = _hud.presentation_profile().with_overrides({"display.cockpit_layout": layout, "interface.show_onboarding": false})
			_app.restore_presentation_design(profile)
			var board := {"id": "native_%dd" % dimension, "dimension": dimension, "shape": setup.board_shape, "locked_cells": [], "fixture_kind": "native_configured_session"}
			await _measure(board, layout, _config.window_sizes[0], "fresh", "native_input")
	_write_records()
	quit()

func _configure(board: Dictionary, layout: String, size_value: Array, profile_state: String) -> void:
	var size_points := Vector2i(int(size_value[0]), int(size_value[1]))
	var pixel_size := Vector2i(Vector2(size_points) * DisplayServer.screen_get_scale())
	root.size = pixel_size
	DisplayServer.window_set_size(pixel_size)
	var registry = _hud._settings_registry
	var store_script = preload("res://scripts/ui/settings/settings_store.gd")
	var path: String = "user://av0/" + str(board.id) + "_" + layout + ".json"
	var store = store_script.new(registry, path)
	if profile_state == "saved":
		store.set_value("display.cockpit_layout", layout)
		store = store_script.new(registry, path)
		if str(store.value("display.cockpit_layout")) != layout:
			push_error("Saved layout failed to reload")
			quit(3)
	_hud._settings_store = store
	var profile = _hud.presentation_profile().with_overrides({"display.cockpit_layout": layout, "interface.show_onboarding": false})
	_app.restore_presentation_design(profile)
	var mode := "live_%dd" % int(board.dimension)
	var setup: Dictionary = _hud.configured_live_setup(mode)
	var shape: Array = []
	for extent in board.shape:
		shape.append(int(extent))
	setup.board_shape = shape
	setup.board_preset_id = "custom"
	setup.topology_profile = preload("res://scripts/ui/game_setup/game_setup_spec.gd").bounded_topology_profile(shape)
	setup.random_mode = "fixed_seed"
	setup.seed = int(_config.seed)
	if not _app._start_configured_live_game(setup):
		push_error("AV0 benchmark setup rejected: " + board.id)
		_failed = true
		quit(3)
		return
	_app.set_process(false)
	var snapshot: Dictionary = _app._current_snapshot.duplicate(true)
	snapshot.locked_cells = board.locked_cells
	snapshot.active_cells = []
	snapshot.ghost_cells = []
	_app._current_snapshot = snapshot
	_app._refresh_render()
	_app._refresh_hud()
	_app._pending_fit_view = true
	_app._fit_view()
	for frame in int(_config.settle_frames):
		await process_frame
		if _app._pending_fit_view:
			_app._fit_view()

func _measure(board: Dictionary, layout: String, requested_size: Array, profile_state: String, workload: String) -> void:
	print("AV0_BEGIN ", board.id, " ", layout, " ", workload)
	var viewport: Viewport = _app._renderer.get_viewport()
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for frame in int(_config.warmup_frames):
		await RenderingServer.frame_post_draw
	var samples: Array = []
	var command_index := 0
	var rss_before := _rss_kib()
	var started := Time.get_ticks_usec()
	var previous := started
	while true:
		if workload == "refresh":
			_app._refresh_render()
		elif workload == "native_input":
			var commands: Array = _config.command_samples[str(int(board.dimension))]
			_app._live_command("live_%dd" % int(board.dimension), commands[command_index % commands.size()])
			command_index += 1
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append({"frame_ms": float(now - previous) / 1000.0,
			"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			"board_cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid()),
			"board_gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid()),
			"root_cpu_ms": RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),
			"root_gpu_ms": RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),
			"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			"static_bytes": Performance.get_monitor(Performance.MEMORY_STATIC),
			"video_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)})
		previous = now
		var elapsed := float(now - started) / 1000000.0
		if elapsed >= float(_config.maximum_sample_seconds) or (samples.size() >= int(_config.sample_frames) and elapsed >= float(_config.sample_seconds)):
			break
	var record := {"board_id": board.id, "dimension": board.dimension, "shape": board.shape,
		"fixture_kind": board.fixture_kind, "occupied_cells": board.locked_cells.size(), "layout": layout,
		"profile_state": profile_state, "requested_size": requested_size,
		"observed_window_pixels": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"logical_window_points": [DisplayServer.window_get_size().x / DisplayServer.screen_get_scale(), DisplayServer.window_get_size().y / DisplayServer.screen_get_scale()],
		"board_render_pixels": [viewport.get_visible_rect().size.x, viewport.get_visible_rect().size.y],
		"screen_scale": DisplayServer.screen_get_scale(), "workload": workload, "samples": samples,
		"rss_before_kib": rss_before, "rss_after_kib": _rss_kib(), "sample_seconds": float(previous - started) / 1000000.0,
		"sample_target_met": samples.size() >= int(_config.sample_frames),
		"display_server": DisplayServer.get_name(), "rendering_method": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(), "engine": Engine.get_version_info().string,
		"user_data": OS.get_user_data_dir(), "effects": "not_implemented_off"}
	_records.append(record)
	_write_records()
	if workload == "static":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.save_png(_out.path_join(board.id + "_" + layout + ".png")) != OK:
			push_error("AV0 capture failed")
			quit(4)
	print("AV0_END ", board.id, " ", layout, " ", workload, " frames=", samples.size())

func _rss_kib() -> int:
	var output: Array = []
	var status := OS.execute("/bin/ps", ["-p", str(OS.get_process_id()), "-o", "rss="], output)
	return int(str(output[0]).strip_edges()) if status == 0 and not output.is_empty() else -1

func _write_records() -> void:
	var file := FileAccess.open(_out.path_join("records.json"), FileAccess.WRITE)
	if file == null:
		push_error("Cannot write AV0 measurements")
		quit(4)
		return
	file.store_string(JSON.stringify({"records": _records}, "\t") + "\n")
