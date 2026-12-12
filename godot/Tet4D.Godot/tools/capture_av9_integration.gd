extends SceneTree

const Registry = preload("res://scripts/ui/settings/settings_registry.gd")
const Store = preload("res://scripts/ui/settings/settings_store.gd")
const Spec = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const PROTOCOL := "res://tests/fixtures/av9/integration_protocol.json"
var failures: Array = []
var events: Array = []
var protocol: Dictionary
var lifecycle: Dictionary
var peak_nodes := 0
var peak_audio := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func _frames(count: int) -> void:
	for frame in count: await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		printerr("Expected cases JSON, case ID and output path")
		quit(2)
		return
	var owner := OS.get_environment("TET4D_AV9_STATE_ROOT").replace("\\", "/").simplify_path().trim_suffix("/")
	var user_directory := OS.get_user_data_dir().replace("\\", "/").simplify_path()
	if owner.is_empty() or not user_directory.begins_with(owner + "/"):
		printerr("AV9 refuses profile writes outside the case-owned state root")
		quit(2)
		return
	protocol = JSON.parse_string(FileAccess.get_file_as_string(PROTOCOL))
	lifecycle = JSON.parse_string(FileAccess.get_file_as_string(protocol.lifecycle_fixture))
	var selected: Dictionary = {}
	for item in JSON.parse_string(FileAccess.get_file_as_string(args[0])):
		if item.id == args[1]: selected = item
	if selected.is_empty():
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(int(selected.window[0]), int(selected.window[1]))
	root.content_scale_size = root.size
	var requested: Dictionary = selected.settings
	var row := {"case": selected, "rendered": DisplayServer.get_name() != "headless", "requested_values": requested}
	row.effects_off = await _phase(selected, requested, false)
	row.effects_on = await _phase(selected, requested, true)
	row.failures = failures
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	if file == null:
		quit(3)
		return
	file.store_string(JSON.stringify(row, "\t") + "\n")
	file.close()
	file = null
	for failure in failures: printerr(failure)
	quit(0 if failures.is_empty() else 1)

func _phase(selected: Dictionary, requested: Dictionary, enabled: bool) -> Dictionary:
	var path := ProjectSettings.globalize_path(Store.DEFAULT_PATH)
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	var registry = Registry.new()
	registry.load_from_path(Registry.REGISTRY_PATH)
	if selected.profile == "saved":
		var saved = Store.new(registry)
		for key in requested:
			saved.set_value(key, requested[key])
			_check(saved.value(key) == requested[key], "saved preference value: " + key)
		_check(saved._save_persistent_values(), "serialize saved profile")
	var fresh_before_boot := not FileAccess.file_exists(path)
	var before := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _frames(int(protocol.warmup_frames))
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	app._renderer.set_process(false)
	if selected.profile == "saved":
		for key in requested: _check(hud._settings_store.value(key) == requested[key], "saved preference bootstrap: " + key)
	else:
		_check(fresh_before_boot, "fresh Settings must boot without file")
	_check(app.apply_presentation_profile(Profile.canonical_defaults().with_overrides(requested)), "apply scenario profile")
	var values := {}
	for key in requested: values[key] = app._presentation_profile.value(key)
	var dimension := int(selected.dimension)
	var shape: Array = []
	for extent in lifecycle.shapes[str(dimension)]: shape.append(int(extent))
	var mode := "live_%dd" % dimension
	var setup := {"schema_version": Spec.SCHEMA_VERSION, "contract_version": 1,
		"mode": mode, "board_preset_id": "custom", "board_shape": shape,
		"piece_set_id": Spec.default_piece_set_id(mode), "random_mode": "fixed_seed",
		"seed": int(lifecycle.seed), "initial_speed_level": int(lifecycle.initial_speed_level),
		"topology_profile": Spec.bounded_topology_profile(shape)}
	_check(app._start_configured_live_game(setup), "native fixture configure")
	# Bootstrap may restore a scaled default window; establish this fixture's
	# actual window through the owning controller after startup/configuration.
	var window_size := Vector2i(int(selected.window[0]), int(selected.window[1]))
	hud._settings_store.set_value("display.windowed_size", [window_size.x, window_size.y])
	hud._apply_window_mode("windowed")
	root.min_size = Vector2i.ZERO
	root.size = window_size
	root.content_scale_size = window_size
	await _frames(int(protocol.warmup_frames))
	app._fit_view()
	hud._set_onboarding_visible(bool(requested["interface.show_onboarding"]))
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	if not enabled: app._live_feedback_router.dispose()
	events.clear()
	app.live_feedback_events.connect(_capture_events)
	peak_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	peak_audio = app._live_feedback_audio._voices.size()
	var hashes: Array = [app._live_bridge.live_state_hash(dimension)]
	var commands: Array = []
	for command in lifecycle.commands:
		var actual: String = lifecycle.nd_aliases.get(command, command) if dimension != 2 else str(command)
		_command(app, mode, actual, dimension, hashes, commands)
	for attempt in int(lifecycle.terminal_attempt_limit):
		if app._live_snapshot_game_over(): break
		_command(app, mode, str(lifecycle.terminal_command), dimension, hashes, commands)
	_check(app._live_snapshot_game_over(), "bounded command trace must reach terminal")
	var count := events.size()
	for read in int(lifecycle.snapshot_reads): app._refresh_live_snapshot(mode)
	_check(events.size() == count, "snapshot reads must not replay effects")
	for command in lifecycle.post_terminal_commands:
		_command(app, mode, str(command), dimension, hashes, commands)
	_check(events.slice(count).all(func(event): return event.kind == "action_rejected"), "post-terminal attempts may reject but must not replay prior transitions")
	var initial_release: int = app._renderer._release_state.get("cells", []).size()
	var source_count: int = app._current_snapshot.locked_cells.size()
	var terminal: bool = app._live_snapshot_game_over()
	var board_shape: Array = []
	for extent in app._current_snapshot.board_shape: board_shape.append(int(extent))
	_check(board_shape == shape, "native board shape matches fixture")
	var initial_cells: Array = app._renderer._release_state.get("cells", []).duplicate(true)
	var repeat_cells: Array = []
	if not initial_cells.is_empty():
		app._renderer.cancel_endgame()
		_check(app._renderer.begin_endgame(app._current_snapshot), "repeat terminal initialization")
		repeat_cells = app._renderer._release_state.get("cells", []).duplicate(true)
	await _frames(int(protocol.warmup_frames))
	var intervals: Array = []
	var start := Time.get_ticks_usec()
	var previous := start
	var step: float = app._renderer._release_policy.fixed_step_seconds
	while (intervals.size() < int(protocol.sample_frames) or float(previous - start) / 1000000.0 < float(protocol.sample_seconds)) and float(previous - start) / 1000000.0 < float(protocol.maximum_sample_seconds):
		app._renderer.advance_endgame(step)
		await process_frame
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append(float(now - previous) / 1000.0)
		previous = now
		_observe(app)
	_check(app._live_bridge.live_state_hash(dimension) == hashes.back(), "presentation sampling must not mutate native state")
	var final_cells: Array = app._renderer._release_state.get("cells", []).duplicate(true)
	var audio_limit: int = app._live_feedback_audio._policy.voice_limit
	var delivered := events.duplicate(true)
	app._live_command(mode, "reset")
	var after_reset := {"field": app._renderer._release_state.size(),
		"release_batches": app._renderer._release_batches.size(),
		"completion_instances": app._renderer.completion_visible_instances(), "voices": 0}
	for voice in app._live_feedback_audio._voices:
		if voice.player.playing: after_reset.voices += 1
	scene.queue_free()
	await _frames(int(protocol.cleanup_frames))
	return {"hashes": hashes, "commands": commands, "terminal": terminal, "events": delivered, "window": [root.size.x, root.size.y],
		"loaded_values": values, "source_cells": source_count, "initial_release_cells": initial_release,
		"initial_cells": initial_cells, "repeat_initial_cells": repeat_cells, "final_cells": final_cells, "board_shape": board_shape,
		"frame_ms": intervals, "observed_peak_nodes": peak_nodes, "peak_audio_players": peak_audio,
		"audio_player_limit": audio_limit, "after_reset": after_reset,
		"profile_isolated": true, "fresh_before_boot": fresh_before_boot,
		"nodes_before": before, "nodes_after": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))}

func _command(app, mode: String, command: String, dimension: int, hashes: Array, commands: Array) -> void:
	commands.append(command)
	app._live_command(mode, command)
	hashes.append(app._live_bridge.live_state_hash(dimension))
	_observe(app)

func _observe(app) -> void:
	peak_nodes = maxi(peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	peak_audio = maxi(peak_audio, app._live_feedback_audio._voices.size())

func _capture_events(batch: Array) -> void:
	for event in batch:
		events.append({"identity": "%s:%s:%s:%s" % [event.owner, event.generation, event.attempt, event.ordinal], "kind": event.kind})
