extends "res://tests/test_explore_pitch.gd"

# Play 3D and 4D tilt without limits by default (owner, 2026-12-25): the board
# goes over the top with true cues and no effect on the game itself. The Tilt
# Lock setting brings back the limits, with the saved views made under them.

const LOCK := "camera.keep_upright"


func run() -> Array:
	_turned_aside = "look_yaw_left" # Play has no 90-degree yaw.
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 10: await tree.process_frame
	var hud = scene.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_check(not Contract.play_tilt_locked, "tilt must be free by default")
	var free := _bindings_and_help()
	var games := {}
	for dimension in [3, 4]:
		games[dimension] = _play_through(app, hud, dimension, [])
	_set_lock(hud, true)
	var locked := _bindings_and_help()
	_set_lock(hud, false)
	_check(_bindings_and_help() == free, "unlocking must restore every key and Help row")
	_check_free_tilt_keys(free, locked)
	for dimension in [3, 4]:
		_start(app, hud, dimension)
		await tree.process_frame
		_check_poles(app, dimension)
		_check_pitch_quarters(app, dimension)
		_check_plan_and_bottom(app, dimension)
		_check_play_cues(app, dimension)
		_check_play_status(app, hud, dimension)
		_check_inspection(app, dimension)
		_check_pitch_keeps_key_meaning(app, dimension)
		_check(_play_through(app, hud, dimension, ["quarter_pitch_up", "look_pitch_up", "view_bottom", "quarter_pitch_down", "view_plan"]) == games[dimension], "%dD game must be the same whatever the view did" % dimension)
	_start(app, hud, 4)
	_check_slices_stay_apart(app)
	_check_saved_play_views(app, hud)
	_check_locking(app, hud)
	_check_lock_under_settings(app, hud)
	_check_lock_while_parked(app, hud)
	_set_lock(hud, true)
	_check_play_stays_bounded(app, hud)
	_set_lock(hud, false)
	scene.queue_free()
	await tree.process_frame
	return _failures


func _start(app, hud, dimension: int) -> void:
	var setup: Dictionary = hud.configured_live_setup("live_%dd" % dimension).duplicate(true)
	setup["random_mode"] = "fixed_seed"
	setup["seed"] = 1337
	_check(app._start_configured_live_game(setup), "Play %dD must start" % dimension)
	if app._waiting_to_start:
		app._reset_playback()


func _bindings_and_help() -> Array:
	var result: Array = []
	for context in Contract.BOARD_CONTEXTS:
		result.append(Contract.effective_bindings(context))
	for dimension in [2, 3, 4]:
		result.append(Contract.view_actions("live", dimension))
	result.append(Contract._live_3d_groups())
	result.append(Contract._live_4d_groups())
	return result


func _set_lock(hud, locked: bool) -> void:
	hud._settings_screen_panel._on_control_value_changed(LOCK, locked)
	_check(Contract.play_tilt_locked == locked, "the Tilt Lock setting must apply at once")


# The lock takes exactly four keys away, from Play 3D and 4D only.
func _check_free_tilt_keys(free: Array, locked: Array) -> void:
	for index in Contract.BOARD_CONTEXTS.size():
		var context: String = Contract.BOARD_CONTEXTS[index]
		var kept: Array = locked[index]
		var added: Array = free[index].filter(func(row): return row not in kept).map(func(row): return [row.chord, row.id])
		added.sort()
		var expected: Array = [["Alt+0", "view_plan"], ["Alt+9", "view_bottom"], ["Alt+I", "quarter_pitch_up"], ["Alt+K", "quarter_pitch_down"]] if context in ["P3", "P4"] else []
		_check(added == expected, "%s must add %s, added %s" % [context, expected, added])
		_check(Contract.chord_conflicts(context).is_empty(), "%s must have no clashing keys: %s" % [context, Contract.chord_conflicts(context)])


# Pitch only: Play has no 90-degree yaw. Real key events, both ways round.
func _check_pitch_quarters(app, dimension: int) -> void:
	for code in [KEY_I, KEY_K]:
		_run(app, ["view_reset", "look_yaw_left", "look_pitch_up", "look_pitch_up"])
		var start: Array = [app._live_4d_local_orientation.snapshot(), _angles(app)]
		for press in 4:
			var before := _angles(app)
			_send(app, code, {"alt": true})
			_send(app, code, {"alt": true, "pressed": false})
			_check(is_equal_approx(absf(angle_difference(before.y, _angles(app).y)), PI * 0.5), "%dD Alt+%s must tilt exactly 90°" % [dimension, OS.get_keycode_string(code)])
		_check([app._live_4d_local_orientation.snapshot(), _angles(app)] == start, "%dD four Alt+%s must return exactly" % [dimension, OS.get_keycode_string(code)])


# Press each movement key in a running game and require the legend to say where
# the piece really went as drawn.
func _check_play_cues(app, dimension: int) -> void:
	var poses := {"opening": [], "Plan": ["view_plan"], "Bottom": ["view_bottom"], "inverted": ["quarter_pitch_up", "quarter_pitch_up"], "inverted, turned": ["quarter_pitch_up", "quarter_pitch_up"]}
	for step in 20: poses["inverted, turned"].append("look_yaw_left")
	var keys := [KEY_A, KEY_D, KEY_W, KEY_S] + ([KEY_Q, KEY_E] if dimension == 4 else [])
	var intents := STEPS.merged({KEY_Q: "move_w_neg", KEY_E: "move_w_pos"})
	# A new piece waits above the board, where its cells have no drawn position.
	while app._current_snapshot.active_cells.any(func(cell): return cell.position[1] < 0):
		app._live_command("live_%dd" % dimension, "soft_drop")
	for pose in poses:
		_run(app, ["view_reset"] + poses[pose])
		var directions: Dictionary = app._legend_screen_directions(dimension)
		var depths: Dictionary = app._legend_screen_depths(dimension)
		var moves := 0
		for code in keys:
			var intent: String = intents[code]
			var cells: Array = app._current_snapshot.active_cells.duplicate(true)
			var before := _piece_centre(app)
			_send(app, code)
			_send(app, code, {"pressed": false})
			if app._current_snapshot.active_cells == cells or code in [KEY_Q, KEY_E]:
				continue
			moves += 1
			var moved := (_piece_centre(app) - before).normalized()
			var label := "%dD Play %s: %s" % [dimension, pose, OS.get_keycode_string(code)]
			if depths.has(intent):
				_check(signf(moved.z) == depths[intent] and Vector2(moved.x, moved.y).length() < 0.1, "%s is marked %d in depth but moved %s" % [label, depths[intent], moved])
			else:
				_check(directions[intent].dot(Vector2(moved.x, -moved.y).normalized()) > 0.99, "%s points %s but moved %s" % [label, directions[intent], moved])
		_check(moves >= 3, "%dD Play %s must really move the piece, moved %d times" % [dimension, pose, moves])


func _piece_centre(app) -> Vector3:
	var sum := Vector3.ZERO
	var cells: Array = app._current_snapshot.active_cells
	for cell in cells:
		sum += app._camera_rig.camera_space_point(app._renderer.cell_global_position(cell.position))
	return sum / cells.size()


func _check_play_status(app, hud, dimension: int) -> void:
	_run(app, ["view_reset"])
	app._publish_view_status()
	_check(not hud._view_status.visible, "%dD Play's opening view needs no status" % dimension)
	var poses := {"Plan": ["view_plan"], "Bottom": ["view_bottom"], "Inverted": ["quarter_pitch_up", "quarter_pitch_up"]}
	for pose in poses:
		_run(app, ["view_reset"] + poses[pose])
		app._publish_view_status()
		_check(hud._view_status.visible and pose in hud._view_status.text, "%dD Play must say %s, said %s" % [dimension, pose, hud._view_status.text.c_escape()])


# Either side of the 45-degree switch, pitch never changes what a key does.
func _check_pitch_keeps_key_meaning(app, dimension: int) -> void:
	for degrees in [0.0, 44.0, 46.0, 134.0, 136.0, -46.0]:
		_run(app, ["view_reset"])
		if dimension == 4:
			app._set_live_4d_local_orientation(deg_to_rad(degrees), 0.0)
		else:
			app._camera_rig._turn_to(deg_to_rad(degrees), 0.0)
		app._camera_rig._snap_orientation_to_targets()
		var keys: Dictionary = app._control_frame_mapping(dimension).effective_translation_snapshot("relative")
		for command in ["quarter_pitch_up", "quarter_pitch_up", "look_pitch_up", "quarter_pitch_up"]:
			_run(app, [command])
			_check(app._control_frame_mapping(dimension).effective_translation_snapshot("relative") == keys, "%dD yaw %d: %s must not change what a key does" % [dimension, degrees, command])


# The same seed, commands and ticks, with or without camera work in between.
func _play_through(app, hud, dimension: int, views: Array) -> Array:
	_start(app, hud, dimension)
	var states: Array = []
	for step in 40:
		if not views.is_empty():
			_run(app, [views[step % views.size()]])
		app._live_command("live_%dd" % dimension, ["move_x_neg", "rotate_xz_pos", "tick", "move_z_pos", "soft_drop", "tick", "move_x_pos", "hard_drop"][step % 8])
		states.append(app._live_bridge.live_snapshot_json(dimension))
	return states


# Free and locked Play keep their own saved views, apart from Explore's.
func _check_saved_play_views(app, hud) -> void:
	var directory := "user://k6b_saved_views_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	var panel = hud._settings_screen_panel
	var previous: String = panel.preferred_store.directory
	panel.preferred_store.directory = directory
	for dimension in [3, 4]:
		var play = ViewStore.new()
		play.directory = directory
		_check(play.save(dimension, 0.5, 0.5, true), "Play %dD must still save its own view" % dimension)
		var bounded: Dictionary = play.read(dimension)
		_start(app, hud, dimension)
		_run(app, ["view_reset", "quarter_pitch_up", "quarter_pitch_up"])
		var saved := _angles(app)
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		var store = panel.preferred_store
		_check(store.free_play and not "Tilt-locked" in panel._preferred_status.text, "%dD Settings must offer the free view" % dimension)
		_check(store.save(dimension, panel._angles[0], panel._angles[1], true), "%dD must save an upside-down view" % dimension)
		var record: Dictionary = store.read(dimension)
		hud.close_game_settings()
		_run(app, ["view_reset"])
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		app._recall_preferred_view(record)
		_check(absf(angle_difference(_angles(app).y, saved.y)) < 0.0001, "%dD must recall the upside-down view" % dimension)
		_check(play.read(dimension) == bounded, "%dD locked Play's saved view must be untouched" % dimension)
		_check(not ViewStore.matches_camera_schema(record, dimension), "%dD bounded Play must refuse a free view" % dimension)
		_set_lock(hud, true)
		_start(app, hud, dimension)
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		_check(not store.free_play and store.read(dimension) == bounded, "%dD must find the locked view with the lock on" % dimension)
		hud.close_game_settings()
		_set_lock(hud, false)
		store.free_play = true
		_check(store.read(dimension) == record, "%dD must find the free view when the lock is off again" % dimension)
	panel.preferred_store.directory = previous
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)


func _check_locking(app, hud) -> void:
	for dimension in [3, 4]:
		_start(app, hud, dimension)
		_run(app, ["quarter_pitch_up", "quarter_pitch_up"])
		var game := str(app._live_bridge.live_state_hash(dimension))
		_set_lock(hud, true)
		_check(_is_bounded(app), "%dD must be bounded again as soon as the lock is on" % dimension)
		_check(str(app._live_bridge.live_state_hash(dimension)) == game, "%dD locking must not touch the game" % dimension)
		_set_lock(hud, false)


# The lock is chosen while the game waits underneath Settings.
func _check_lock_under_settings(app, hud) -> void:
	_start(app, hud, 3)
	_run(app, ["quarter_pitch_up", "quarter_pitch_up"])
	hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
	var panel = hud._settings_screen_panel
	_set_lock(hud, true)
	_check(not panel.preferred_store.free_play and is_equal_approx(panel._angles[1], app._camera_rig._target_pitch), "Settings must offer the view as the lock leaves it")
	hud.close_game_settings()
	_check(_is_bounded(app), "the board under Settings must come back upright")
	_set_lock(hud, false)
	app._start_practice(3)
	_set_lock(hud, true)
	_run(app, ["view_plan"])
	_check(not _is_bounded(app), "the lock must leave Explore free")
	_set_lock(hud, false)


# The lock is chosen while the tilted game waits in another dimension.
func _check_lock_while_parked(app, hud) -> void:
	for dimension in [3, 4]:
		for view in ["view_plan", "quarter_pitch_up"]:
			_start(app, hud, dimension)
			_run(app, [view, "quarter_pitch_up"] if view == "quarter_pitch_up" else [view])
			_check(not _is_bounded(app), "%dD %s must start outside the lock's limits" % [dimension, view])
			var game := str(app._live_bridge.live_state_hash(dimension))
			app._select_play_dimension("live_2d")
			_set_lock(hud, true)
			app._select_play_dimension("live_%dd" % dimension)
			_check(str(app._live_bridge.live_state_hash(dimension)) == game, "%dD must be the game that was left" % dimension)
			_check(_is_bounded(app) and absf(app._camera_rig._current_pitch) <= CameraConfig.outer_pitch_limit_rad(), "%dD left at %s must come back within the lock's limits" % [dimension, view])
			_set_lock(hud, false)


func _is_bounded(app) -> bool:
	var slice_pitch: float = app._live_4d_local_orientation.local_pitch
	return absf(app._camera_rig._target_pitch) <= CameraConfig.outer_pitch_limit_rad() and slice_pitch >= Orientation.NORMAL_GAMEPLAY_MIN_PITCH_RAD and slice_pitch <= Orientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Play free tilt: " + message)
