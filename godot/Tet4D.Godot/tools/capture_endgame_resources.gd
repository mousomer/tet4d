extends SceneTree

# Render-load fixtures are synthetic, never claims of reachable gameplay states.
var protocol: Dictionary
var output: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var owner := OS.get_environment("TET4D_AV9_STATE_ROOT").simplify_path().trim_suffix("/")
	if args.size() != 3 or DisplayServer.get_name() == "headless" or owner.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(owner + "/"):
		push_error("Use a rendered window: -- performance_boards.json board_id output.json")
		quit(2)
		return
	protocol = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av78/resource_protocol.json"))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var chosen: Dictionary = {}
	for board in data.boards:
		if board.id == args[1]: chosen = board
	if chosen.is_empty():
		quit(2)
		return
	output = args[2]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	app._renderer.set_process(false)
	hud._set_onboarding_visible(false)
	var rows: Array = []
	for variant in protocol.layouts.size():
		var requested: Array = protocol.window_sizes[variant % protocol.window_sizes.size()]
		hud._settings_store.set_value("display.windowed_size", requested)
		hud._apply_window_mode("windowed")
		root.size = Vector2i(int(requested[0]), int(requested[1]))
		root.content_scale_size = root.size
		for mode in protocol.boundary_modes:
			var setup: Dictionary = hud.configured_live_setup("live_%dd" % int(chosen.dimension))
			setup.board_shape = chosen.shape.map(func(value): return int(value))
			setup.board_preset_id = "custom"
			setup.topology_profile = preload("res://scripts/ui/game_setup/game_setup_spec.gd").bounded_topology_profile(setup.board_shape)
			setup.random_mode = "fixed_seed"
			setup.seed = int(protocol.seed)
			if not app._start_configured_live_game(setup):
				push_error("Configured legal session rejected fixture shape")
				quit(3)
				return
			app.set_process(false)
			var profile = app._presentation_profile.with_overrides({"display.cockpit_layout": protocol.layouts[variant], "endgame.boundary_mode": mode, "accessibility.reduced_motion": false})
			app.apply_presentation_profile(profile)
			hud._set_onboarding_visible(false)
			await process_frame
			if root.size != Vector2i(int(requested[0]), int(requested[1])):
				push_error("Measured window differs from requested fixture")
				quit(3)
				return
			var renderer = app._renderer
			renderer.set_process(false)
			var snapshot: Dictionary = app._current_snapshot.duplicate(true)
			snapshot.locked_cells = chosen.locked_cells
			snapshot.active_cells = []
			snapshot.ghost_cells = []
			snapshot.game_over = true
			app._current_snapshot = snapshot
			app._refresh_render()
			app._refresh_hud()
			app._fit_view()
			var hash_before: String = app._live_bridge.live_state_hash(int(chosen.dimension))
			var row := {"fixture": chosen.id, "fixture_kind": chosen.fixture_kind, "mode": mode, "layout": protocol.layouts[variant], "window": [root.size.x, root.size.y], "source_cells": chosen.locked_cells.size(), "off_ms": [], "on_ms": [], "cycles": []}
			for enabled in [false, true]:
				renderer.cancel_endgame()
				if enabled and not renderer.begin_endgame(snapshot):
					push_error("Release failed")
					quit(3)
					return
				var initial_count: int = renderer._release_state.cells.size() if enabled else 0
				for frame in int(protocol.warmup_frames): await process_frame
				var started := Time.get_ticks_usec()
				var previous := started
				var samples := 0
				while (samples < int(protocol.sample_frames) or float(previous - started) / 1000000.0 < float(protocol.sample_seconds)) and float(previous - started) / 1000000.0 < float(protocol.maximum_sample_seconds):
					if enabled: renderer.advance_endgame(float(protocol.step_seconds))
					await process_frame
					await RenderingServer.frame_post_draw
					var now := Time.get_ticks_usec()
					row["on_ms" if enabled else "off_ms"].append(float(now - previous) / 1000.0)
					previous = now
					samples += 1
				row["remaining_cells" if enabled else "ordinary_nodes"] = renderer._release_state.cells.size() if enabled else int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				if enabled:
					var state: Dictionary = renderer._release_state
					var ids: Array = state.cells.map(func(cell): return int(cell.id))
					row.identities_unique = ids.size() == _unique_ids(ids).size()
					row.identities_in_source = ids.all(func(id): return id >= 0 and id < chosen.locked_cells.size())
					row.source_count_unchanged = initial_count == chosen.locked_cells.size()
					row.release_batches = renderer._release_batches.size()
					row.rss_kib = _rss_kib()
					root.get_texture().get_image().save_png(output.get_basename() + "_" + str(variant) + "_" + str(mode) + ".png")
					row.peak_live_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			for cycle in int(protocol.lifecycle_cycles):
				renderer.cancel_endgame()
				await process_frame
				var before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				renderer.begin_endgame(snapshot)
				renderer.advance_endgame(float(protocol.step_seconds))
				renderer.cancel_endgame()
				await process_frame
				row.cycles.append({"before_nodes": before, "after_nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "retained_batches": renderer._release_batches.size(), "retained_cells": renderer._release_state.size()})
			row.native_hash_unchanged = app._live_bridge.live_state_hash(int(chosen.dimension)) == hash_before
			rows.append(row)
			var file := FileAccess.open(output, FileAccess.WRITE)
			file.store_string(JSON.stringify({"engine": Engine.get_version_info(), "protocol": protocol, "results": rows}, "  ") + "\n")
			file.close()
	scene.queue_free()
	for frame in int(protocol.cleanup_frames): await process_frame
	quit()

func _rss_kib() -> int:
	var lines: Array = []
	if OS.execute("ps", PackedStringArray(["-o", "rss=", "-p", str(OS.get_process_id())]), lines) != 0: return -1
	return int(str(lines[0]).strip_edges()) if not lines.is_empty() else -1

func _unique_ids(ids: Array) -> Dictionary:
	var result := {}
	for id in ids: result[id] = true
	return result
