extends RefCounted

# Changing dimension during Play keeps every game (owner, 2026-12-25): the
# board, pace, view, pause state and history record come back as they were left.

const DirectionProbe = preload("res://tests/support/legend_direction_probe.gd")
const MODES := ["live_2d", "live_3d", "live_4d"]
const ELAPSED := 0.21

var failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 5:
		await tree.process_frame
	app._players.create("Switcher")
	app._start_ordinary_live_mode("live_2d")
	_make_playable(app)
	await _check_games_survive_tab(app, tree)
	_check_paused_game_stays_paused(app)
	_check_finished_game_is_not_kept(app)
	_check_menu_starts_new_game(app)
	await _check_3d_turn(app, tree)
	_check_exit_saves_parked_records(app)
	# Tests in one run share saved data, and a later one may need a guest.
	_check(app._players.remove_current(), "the test must remove the player it created")
	scene.queue_free()
	await tree.process_frame
	return failures


func _check_games_survive_tab(app, tree: SceneTree) -> void:
	var left := {}
	for mode in MODES:
		_check(app._mode == mode, "Tab must reach %s, got %s" % [mode, app._mode])
		_make_playable(app)
		app._live_command(mode, "hard_drop")
		app._live_command(mode, "move_x_neg")
		app._execute_view_command("look_yaw_left")
		if mode != "live_2d":
			app._execute_view_command("basis_xz_pos")
		app._live_tick_accumulator = ELAPSED
		app._live_lock_delay._extensions = 3
		left[mode] = _state(app)
		_tab(app)
		await tree.process_frame
	for mode in MODES:
		_make_playable(app)
		var now := _state(app)
		for key in left[mode]:
			_check(now[key] == left[mode][key], "%s must come back with its %s: left %s, got %s" % [mode, key, left[mode][key], now[key]])
		_check(app._live_command(mode, "hard_drop") != "" and app._history.doc.locks == 2, "%s must play on in the same record" % mode)
		_tab(app)
		await tree.process_frame


func _check_paused_game_stays_paused(app) -> void:
	app._toggle_live_pause("live_2d")
	_tab(app)
	_check(not app._live_mode_paused(), "a pause must not follow the player into another game")
	_tab(app)
	_tab(app)
	_check(app._mode == "live_2d" and app._live_mode_paused(), "a paused game must come back paused")
	app._toggle_live_pause("live_2d")


func _check_finished_game_is_not_kept(app) -> void:
	for drop in 200:
		if app._live_snapshot_game_over():
			break
		app._live_command("live_2d", "hard_drop")
	_check(app._live_snapshot_game_over(), "stacking hard drops must end the game")
	for step in 3:
		_tab(app)
	_check(app._mode == "live_2d" and not app._live_snapshot_game_over(), "Tab back to a finished game must deal a new one")


func _check_menu_starts_new_game(app) -> void:
	app._live_command("live_2d", "hard_drop")
	_tab(app)
	_check(not app._live_modes["live_2d"].parked.is_empty(), "leaving a running game must keep it")
	app._return_to_main_menu()
	app._select_play_dimension("live_2d")
	_check(app._current_snapshot.locked_cells.is_empty(), "Play from the Main Menu must start a new game")
	_check(app._live_modes["live_2d"].parked.is_empty(), "a new game must replace the kept one")


func _check_3d_turn(app, tree: SceneTree) -> void:
	app._start_ordinary_live_mode("live_3d")
	_make_playable(app)
	var before := str(app._live_bridge.live_state_hash(3))
	var slots: Array = app._camera_rig.board_basis().slots()
	_press(app, KEY_2)
	_check(app._camera_rig.board_basis().slots() != slots, "2 must turn the 3D board")
	_press(app, KEY_1)
	_check(app._camera_rig.board_basis().slots() == slots, "1 must turn the 3D board back")
	for turn in 4:
		_press(app, KEY_2)
		app._publish_legend_screen_directions()
		failures.append_array(await DirectionProbe.check_compass_matches_moves(app, app._hud, tree, 3, "3D after %d turns:" % (turn + 1)))
	_check(str(app._live_bridge.live_state_hash(3)) == before, "turning the view and moving back must leave the game unchanged")


func _check_exit_saves_parked_records(app) -> void:
	app._history.advance(1000)
	_tab(app)
	_check(app._history._parked.has("live_3d"), "the 3D record must be set aside")
	app._history.advance(1000)
	app._finish_all_history()
	_check(app._history.doc.is_empty() and app._history._parked.is_empty(), "closing the game must save every record")


func _state(app) -> Dictionary:
	var rig: Dictionary = app._camera_rig.presentation_snapshot()
	return {
		"game": str(app._live_bridge.live_state_hash(app._live_dimension(app._mode))),
		"elapsed time": app._live_tick_accumulator,
		"lock allowance": app._live_lock_delay._extensions,
		"speed": app._live_gravity_interval_seconds,
		"setup": app._active_live_setup.duplicate(true),
		"view": [rig.target_yaw, rig.target_pitch, rig.zoom_multiplier, app._live_4d_local_orientation.snapshot()],
		"view turn": app._live_4d_basis.slots() if app._mode == "live_4d" else app._camera_rig.board_basis().slots(),
		"record": app._history.doc.record_id,
	}


func _tab(app) -> void:
	_press(app, KEY_TAB)


func _press(app, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	if not app._handle_live_input(event):
		app._handle_live_view_input(event)


func _make_playable(app) -> void:
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._hud._set_onboarding_visible(false)
	app._hud._live_interaction_owns_input = false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
