extends "res://tests/test_explore_pitch.gd"

# Unified controls K6b: the unlimited-tilt trial in Play 3D and 4D. Off, Play is
# as it was (test_explore_pitch covers its limits). On, Play goes over the top
# with true cues, its own saved views, and no effect on the game itself.

const LOG_PATH := "user://k6b_tilt_log.jsonl"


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
	app._tilt_log.path = LOG_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	_check(not Contract.play_tilt_trial, "the trial must be off without its launch argument")
	var plain := _bindings_and_help()
	var panels := {}
	var games := {}
	for dimension in [3, 4]:
		games[dimension] = _play_through(app, hud, dimension, [])
		panels[dimension] = hud._live_view_control_strip.deterministic_snapshot()
	Contract.play_tilt_trial = true
	_check_trial_keys(plain)
	for dimension in [3, 4]:
		_start(app, hud, dimension)
		_check(hud._live_view_control_strip.deterministic_snapshot().row_ids == panels[dimension].row_ids, "%dD must keep the locked cockpit's VIEW buttons" % dimension)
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
	_check_log(app, hud)
	_check_trial_views(app, hud)
	_check_turning_off(app, hud)
	Contract.play_tilt_trial = false
	_check(_bindings_and_help() == plain, "turning the trial off must restore every key and Help row")
	_check_play_stays_bounded(app, hud)
	scene.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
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


# The trial adds exactly four keys, to Play 3D and 4D only, without a clash.
func _check_trial_keys(plain: Array) -> void:
	for index in Contract.BOARD_CONTEXTS.size():
		var context: String = Contract.BOARD_CONTEXTS[index]
		var known: Array = plain[index]
		var added: Array = Contract.effective_bindings(context).filter(func(row): return row not in known).map(func(row): return [row.chord, row.id])
		added.sort()
		var expected: Array = [["Alt+0", "view_plan"], ["Alt+9", "view_bottom"], ["Alt+I", "quarter_pitch_up"], ["Alt+K", "quarter_pitch_down"]] if context in ["P3", "P4"] else []
		_check(added == expected, "%s must add %s, added %s" % [context, expected, added])
		_check(Contract.chord_conflicts(context).is_empty(), "%s must have no clashing keys: %s" % [context, Contract.chord_conflicts(context)])
	for groups in [Contract._live_3d_groups(), Contract._live_4d_groups()]:
		_check(groups[-1].group == "Tilt trial" and groups[-1].items.size() == 3 and not groups[-1].has("cockpit_role"), "Help alone must list the trial's keys")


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


func _check_log(app, hud) -> void:
	_start(app, hud, 3)
	_run(app, ["view_reset"])
	app._watch_tilt_trial(0.5)
	_run(app, ["quarter_pitch_up", "quarter_pitch_up"])
	app._watch_tilt_trial(0.5)
	app._live_command("live_3d", "move_x_neg")
	app._live_modes["live_3d"].paused = true
	app._watch_tilt_trial(9.0)
	app._live_modes["live_3d"].paused = false
	app._watch_tilt_trial(0.25)
	_run(app, ["view_reset"])
	app._watch_tilt_trial(0.5)
	var lines := FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n", false)
	var spell = JSON.parse_string(lines[-1]) if not lines.is_empty() else null
	_check(spell is Dictionary, "an upside-down spell must be logged")
	if spell is Dictionary:
		_check(spell.seconds == 0.75 and spell.end == "upright" and spell.dimension == 3, "the log must hold the spell without its pause, held %s" % spell)
		_check(int(spell.piece.get("move_x_neg", 0)) + int(spell.rejected.get("move_x_neg", 0)) == 1 and spell.view.has("view_reset"), "the log must hold what was pressed, held %s" % spell)


	_check_log_sees_holds_and_drags(app)
	_run(app, ["view_reset", "quarter_pitch_up", "quarter_pitch_up"])
	for drop in 200:
		app._watch_tilt_trial(0.1)
		if app._live_snapshot_game_over():
			break
		app._live_command("live_3d", "hard_drop")
	lines = FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n", false)
	_check(app._live_snapshot_game_over() and JSON.parse_string(lines[-1]).end == "game_over", "a game lost upside down must be logged as such, held %s" % lines[-1])


# Found in play: a key already down when the board tips over, and the mouse, must
# both show in the log.
func _check_log_sees_holds_and_drags(app) -> void:
	for source in ["key", "mouse"]:
		_run(app, ["view_reset"])
		app._watch_tilt_trial(0.0)
		if source == "key":
			_send(app, KEY_I)
		else:
			app._mouse_orbiting = true
		var tipped := false
		for frame in 2000:
			if source == "key":
				app._process_held_view_keys(0.02)
			else:
				var motion := InputEventMouseMotion.new()
				motion.relative = Vector2(0.0, 4.0)
				app._handle_camera_input(motion)
			app._camera_rig._snap_orientation_to_targets()
			app._watch_tilt_trial(0.02)
			tipped = tipped or not app._tilt_log._spell.is_empty()
			if tipped and app._tilt_log._spell.is_empty():
				break
		_send(app, KEY_I, {"pressed": false})
		app._mouse_orbiting = false
		var spell: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LOG_PATH).strip_edges().split("\n", false)[-1])
		_check(tipped and spell.entered_by == ("look_pitch_up" if source == "key" else "mouse"), "the log must say the %s tipped the board, held %s" % [source, spell])
		_check(float(spell.held.get("look_pitch_up", 0.0)) > 0.0 if source == "key" else spell.mouse_degrees > 0.0, "the log must hold the %s's turning, held %s" % [source, spell])


# The trial saves apart from Play and Explore, and only free Play may recall it.
func _check_trial_views(app, hud) -> void:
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
		_check(store.tilt_trial and "Tilt trial" in panel._preferred_status.text, "%dD Settings must offer the trial's own view" % dimension)
		_check(store.save(dimension, panel._angles[0], panel._angles[1], true), "%dD must save an upside-down trial view" % dimension)
		var record: Dictionary = store.read(dimension)
		hud.close_game_settings()
		_run(app, ["view_reset"])
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		app._recall_preferred_view(record)
		_check(absf(angle_difference(_angles(app).y, saved.y)) < 0.0001, "%dD must recall the trial view" % dimension)
		_check(play.read(dimension) == bounded, "%dD Play's own saved view must be untouched" % dimension)
		_check(not ViewStore.matches_camera_schema(record, dimension), "%dD bounded Play must refuse a trial view" % dimension)
		Contract.play_tilt_trial = false
		_start(app, hud, dimension)
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		_check(not store.tilt_trial and store.read(dimension) == bounded, "%dD must find Play's own view with the trial off" % dimension)
		hud.close_game_settings()
		Contract.play_tilt_trial = true
		store.tilt_trial = true
		_check(store.read(dimension) == record, "%dD must find the trial view when the trial returns" % dimension)
	panel.preferred_store.directory = previous
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)


func _check_turning_off(app, hud) -> void:
	for dimension in [3, 4]:
		Contract.play_tilt_trial = true
		_start(app, hud, dimension)
		_run(app, ["quarter_pitch_up", "quarter_pitch_up"])
		Contract.play_tilt_trial = false
		app._apply_view_freedom()
		_check(absf(app._camera_rig._target_pitch) <= CameraConfig.outer_pitch_limit_rad() and app._live_4d_local_orientation.local_pitch <= Orientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD, "%dD must be bounded again as soon as the trial is off" % dimension)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Play tilt trial: " + message)
