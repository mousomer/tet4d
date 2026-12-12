extends RefCounted

const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")
const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/game_bootstrap.tscn") as PackedScene
	if tree == null or scene == null:
		return ["ordinary live entry test requires the game bootstrap scene"]
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	if app == null:
		root.queue_free()
		return ["game bootstrap must contain TraceReplayApp"]

	# A user's saved last-valid setup is intentionally honored by the product.
	# Establish the explicit no-previous-setup fixture before asserting the
	# canonical first-run 2D entry, without reading or changing user:// storage.
	app._hud._game_setup_model.set_mode(GameSetupSpecScript.MODE_2D)
	app._hud._game_setup_model.reset_to_standard(GameSetupSpecScript.MODE_2D)
	app._start_ordinary_live_mode(TraceReplayAppScript.MODE_LIVE_2D)
	await tree.process_frame
	_assert_ordinary_live_session(failures, app, TraceReplayAppScript.MODE_LIVE_2D, "canonical ordinary 2D entry")
	await _toggle_mode(app)
	_assert_ordinary_live_session(failures, app, TraceReplayAppScript.MODE_LIVE_3D, "Tab from Live 2D")
	await _toggle_mode(app)
	_assert_ordinary_live_session(failures, app, TraceReplayAppScript.MODE_LIVE_4D, "Tab from Live 3D")
	# Replay Demos is reached only from Advanced / Diagnostics, never by Tab from play.
	await _toggle_mode(app)
	_assert_ordinary_live_session(failures, app, TraceReplayAppScript.MODE_LIVE_2D, "Tab from Live 4D")

	var menu_setup: Dictionary = app._hud.configured_live_setup(TraceReplayAppScript.MODE_LIVE_3D)
	app._hud.live_game_start_requested.emit(menu_setup)
	await tree.process_frame
	_assert_ordinary_live_session(failures, app, TraceReplayAppScript.MODE_LIVE_3D, "menu Start")

	app.set_process(false)
	var model = app._hud._game_setup_model
	model.set_mode(GameSetupSpecScript.MODE_2D)
	model.select_progression(false, 3)
	app._start_ordinary_live_mode(TraceReplayAppScript.MODE_LIVE_2D)
	model.select_progression(true, 5)
	app._current_snapshot["lines"] = 60
	app._apply_live_progression(TraceReplayAppScript.MODE_LIVE_2D)
	if int(app._current_snapshot["speed_level"]) != 1:
		failures.append("active disabled progression must ignore later setup edits")
	app._start_new_random_game()
	if app._active_live_setup.get("progression", {}) != {"auto_speedup_enabled": false, "lines_per_level": 3}:
		failures.append("Restart must retain the frozen progression preferences")
	app._start_ordinary_live_mode(TraceReplayAppScript.MODE_LIVE_2D)
	app._current_snapshot["lines"] = 60
	app._apply_live_progression(TraceReplayAppScript.MODE_LIVE_2D)
	if int(app._current_snapshot["speed_level"]) != 13:
		failures.append("new play must apply custom clears and progress beyond level ten")
	if app._live_bridge.gravity_interval_ms(2, 1000, 80, 2) != 250:
		failures.append("Godot must route nonlinear gravity through the native curve function")

	# In the Explorer, Tab cycles Explore 2D -> 3D -> 4D -> 2D and never leaves
	# Explore for Play or Replay Demos.
	app._start_practice(2, false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await tree.process_frame
	if app._practice == null:
		failures.append("Explore 2D must start for the Tab check")
	else:
		for expected_dimension in [3, 4, 2]:
			await _toggle_mode(app)
			var entry := "Tab to Explore %dD" % expected_dimension
			if app._mode == TraceReplayAppScript.MODE_REPLAY:
				failures.append("%s must not open Replay Demos" % entry)
				break
			if app._practice == null or app._practice.dimension() != expected_dimension:
				failures.append("%s must stay in Explore at %dD, got mode %s" % [entry, expected_dimension, str(app._mode)])
				break

	app._enter_replay_mode()
	await tree.process_frame
	if app._mode != TraceReplayAppScript.MODE_REPLAY or app._current_document == null:
		failures.append("explicit replay entry must remain available after ordinary live entry")

	root.queue_free()
	await tree.process_frame
	return failures


func _toggle_mode(app) -> void:
	var event := InputEventAction.new()
	event.action = "mode_toggle_replay_live"
	event.pressed = true
	app._unhandled_input(event)
	await (Engine.get_main_loop() as SceneTree).process_frame


func _assert_ordinary_live_session(failures: Array, app, mode: String, entry: String) -> void:
	if app._mode != mode:
		failures.append("%s must enter %s, got %s" % [entry, mode, str(app._mode)])
		return
	if str(app._active_live_setup.get("mode", "")) != mode:
		failures.append("%s must retain the configured %s setup" % [entry, mode])
	var snapshot: Dictionary = app._current_snapshot
	if str(snapshot.get("trace_type", "")) != mode:
		failures.append("%s must expose a %s snapshot, got %s" % [entry, mode, str(snapshot.get("trace_type", ""))])
	var snapshot_shape: Array = []
	for extent in (snapshot.get("board_shape", []) as Array):
		snapshot_shape.append(int(extent))
	if mode == TraceReplayAppScript.MODE_LIVE_2D and (
		app._active_live_setup.get("board_shape", []) != [10, 20]
		or snapshot_shape != [10, 20]
	):
		failures.append("%s must start Live 2D on the canonical 10x20 board" % entry)
	if str(snapshot).find("TRACE_") != -1 or str(app._hud._summary_label.text).find("TRACE_") != -1:
		failures.append("%s must not expose TRACE_* fixture content to ordinary players" % entry)
