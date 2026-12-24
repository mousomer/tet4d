extends RefCounted

# Explore's View/Board movement choice (unified controls K6a): View until the
# player chooses, saved apart from Play, and Board keys keep to the board.

const Store = preload("res://scripts/persistence/explore_frame_store.gd")
const Contract = preload("res://scripts/input/live_input_contract.gd")
const KEYS := {KEY_A: "move_x_neg", KEY_D: "move_x_pos", KEY_Z: "move_y_neg", KEY_X: "move_y_pos", KEY_W: "move_z_neg", KEY_S: "move_z_pos", KEY_Q: "move_w_neg", KEY_E: "move_w_pos"}
const DIRECTORY := "user://test_explore_frame"
const PARITY_TICKS := 400

var _failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY))
	_forget()
	_check_store()
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	app._explore_frame_store.directory = DIRECTORY
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 10: await tree.process_frame
	var hud = scene.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await _check_choice(app, hud, tree)
	for dimension in [2, 3, 4]:
		_check_board_keys(app, hud, dimension)
	_check_choice_shown_without_a_fit(app, hud)
	await _check_keyboard_choice(app, hud, tree)
	_check_play_is_separate(app, hud)
	_check_help(app, hud)
	for dimension in [2, 3, 4]:
		_check_view_commands_leave_play_alone(app, dimension)
	scene.queue_free()
	await tree.process_frame
	_forget()
	return _failures


func _forget() -> void:
	var store = _store()
	if FileAccess.file_exists(store.path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))


func _store():
	var store = Store.new()
	store.directory = DIRECTORY
	return store


func _check_store() -> void:
	var store = _store()
	_check(store.read() == "relative", "no saved choice must mean View")
	_check(store.save("absolute") and _store().read() == "absolute", "a saved Board must be read back")
	_check(not store.save("sideways") and store.read() == "absolute", "an unknown choice must not replace a good one")
	for text in ["", "{", "[]", "\"absolute\"", "{}", "{\"frame\":\"absolute\"}", "{\"version\":2,\"frame\":\"absolute\"}", "{\"version\":\"1\",\"frame\":\"absolute\"}", "{\"version\":1,\"frame\":7}", "{\"version\":1,\"frame\":\"sideways\"}", "{\"version\":1,\"frame\":\"absolute\",\"extra\":1}"]:
		var file := FileAccess.open(store.path(), FileAccess.WRITE)
		file.store_string(text)
		file.close()
		_check(store.read() == "relative", "a damaged choice must mean View: %s" % text)
	_forget()


# Entering never writes; a click does, and every later entry keeps it.
func _check_choice(app, hud, tree: SceneTree) -> void:
	for dimension in [2, 3, 4]:
		app._start_practice(dimension)
		await tree.process_frame
		_check(app._translation_frame == "relative" and _pressed(hud) == ["View"], "%dD must first open in View, got %s %s" % [dimension, app._translation_frame, _pressed(hud)])
	_check(not FileAccess.file_exists(app._explore_frame_store.path()), "opening Explore must not save a choice")
	app._explorer_repeat_state["explorer_move_x_pos"] = {"started": true, "elapsed": 0.0, "next": 1.0}
	_button(hud, "Board").pressed.emit()
	_check(app._translation_frame == "absolute" and _pressed(hud) == ["Board"], "Board must take effect at once")
	_check(app._explorer_repeat_state.is_empty(), "a key held across the choice must stop")
	_check(_store().read() == "absolute", "the choice must be saved")
	_check(app._rotation_frame == "relative", "turns must still follow the view")
	for dimension in [3, 2, 4]:
		app._start_practice(dimension)
		await tree.process_frame
		_check(app._translation_frame == "absolute" and _pressed(hud) == ["Board"], "%dD must reopen in Board" % dimension)
	_button(hud, "Board").pressed.emit()
	_check(_pressed(hud) == ["Board"], "choosing the choice in force must change nothing")


# In Board each key moves the same signed board axis in every view, and its
# legend arrow or depth mark says where that goes on screen.
func _check_board_keys(app, hud, dimension: int) -> void:
	var poses: Array = [[], ["view_back"], ["basis_xy_pos"]] if dimension == 2 else [[], ["quarter_yaw_left"], ["quarter_yaw_left", "quarter_yaw_left"], ["view_plan"], ["quarter_pitch_up", "quarter_pitch_up"], ["basis_xz_pos"], ["basis_yz_pos"]]
	if dimension == 4:
		# The later ones bring W onto the slices and then along the line of sight.
		poses.append_array([["basis_xw_pos"], ["basis_yw_neg", "quarter_yaw_left"], ["basis_yw_neg", "view_plan"], ["basis_zw_pos"], ["basis_xw_pos", "quarter_yaw_left"]])
	app._start_practice(dimension)
	var view_differs := false
	var w_along_sight := false
	for pose in poses:
		for frame in ["absolute", "relative"]:
			app._execute_view_command("view_reset")
			for command in pose: app._practice_action(command)
			app._camera_rig._snap_orientation_to_targets()
			hud.explore_frame_requested.emit(frame)
			var directions: Dictionary = app._legend_screen_directions(dimension)
			var depths: Dictionary = app._legend_screen_depths(dimension)
			if frame == "absolute":
				w_along_sight = w_along_sight or (depths.has("move_w_neg") and depths.has("move_w_pos"))
			else:
				_check(not depths.has("move_w_neg") and not depths.has("move_w_pos"), "%dD %s: View's slice keys never run along the line of sight" % [dimension, pose])
			for code in KEYS:
				var intent: String = KEYS[code]
				var axis := "xyzw".find(intent.get_slice("_", 1))
				if axis >= dimension: continue
				app._practice.retry()
				app._refresh_practice_snapshot()
				var before := _first_cell(app)
				_send(app, code)
				var after := _first_cell(app)
				var moved: Array = range(dimension).map(func(index): return int(after[index]) - int(before[index]))
				var fixed: Array = range(dimension).map(func(index): return 0 if index != axis else (1 if intent.ends_with("_pos") else -1))
				var label := "%dD %s %s %s" % [dimension, pose, frame, intent]
				if frame == "relative":
					view_differs = view_differs or moved != fixed
					continue
				_check(moved == fixed, "%s must keep to its board axis, moved %s" % [label, moved])
				var from: Vector3 = app._camera_rig.camera_space_point(app._renderer.cell_global_position(before))
				var step: Vector3 = (app._camera_rig.camera_space_point(app._renderer.cell_global_position(after)) - from).normalized()
				# Slices wrap into rows; the cue shows the step along a row.
				if dimension == 4 and axis == app._practice_hidden_axis() and absf(step.y) > 0.1:
					_check(absf(directions[intent].x) > 0.99, "%s must point across the slices" % label)
				elif depths.has(intent):
					_check(signf(step.z) == depths[intent], "%s has the wrong depth mark" % label)
				elif directions[intent] != Vector2.ZERO:
					_check(directions[intent].dot(Vector2(step.x, -step.y).normalized()) > 0.99, "%s points %s but moved %s" % [label, directions[intent], step])
				else:
					_check(false, "%s has no cue" % label)
	_check(view_differs, "%dD View must differ from Board in a turned view" % dimension)
	if dimension == 4:
		_check(w_along_sight, "a view must bring W along the line of sight")
		hud.explore_frame_requested.emit("absolute")
		_check(hud._piece_control_strip.find_children("LegendSliceRow", "", true, false).is_empty(), "Board must not promise that W crosses the slices")
		hud.explore_frame_requested.emit("relative")
		_check(hud._piece_control_strip.find_children("LegendSliceRow", "", true, false).size() == 1, "View must keep the slice row")


# A board too small to fit still shows Explore's choice, not Play's.
func _check_choice_shown_without_a_fit(app, hud) -> void:
	for dimension in [2, 3, 4]:
		app._start_practice(dimension)
		hud.explore_frame_requested.emit("absolute")
		app._start_configured_live_game(hud.configured_live_setup("live_%dd" % dimension))
		hud._game_viewport_container.visible = false
		app._start_practice(dimension)
		_check(app._pending_fit_view, "%dD must not have fitted" % dimension)
		_check(_pressed(hud) == ["Board"], "%dD must show its choice without a fit, got %s" % [dimension, _pressed(hud)])
		_check(hud._full_control_hint_groups("explore_%dd" % dimension)[0].note.contains(Contract.EXPLORE_FRAME_NOTE) and not hud._full_control_hint_groups("explore_%dd" % dimension)[0].note.contains("follow the current view"), "%dD Help must describe Board without a fit" % dimension)
		hud._game_viewport_container.visible = true
		app._fit_view()


# With the keyboard: Enter presses the focused choice, keeps focus there, and
# movement keys still move the object.
func _check_keyboard_choice(app, hud, tree: SceneTree) -> void:
	app._start_practice(3)
	hud.explore_frame_requested.emit("relative")
	hud.dismiss_controls_notice()
	await tree.process_frame
	var cells: Array = app._practice.cells.duplicate(true)
	_button(hud, "Board").grab_focus()
	for pressed in [true, false]: _send(app, KEY_ENTER, pressed)
	await tree.process_frame
	_check(app._translation_frame == "absolute", "Enter must press the focused choice")
	_check(app._practice.cells == cells, "Enter on the choice must not replace the object")
	_check(_button(hud, "Board").has_focus(), "the new choice must keep the focus")
	_send(app, KEY_RIGHT)
	_send(app, KEY_RIGHT, false)
	_check(app._practice.cells != cells and _button(hud, "Board").has_focus(), "an arrow key must move the object, not the focus")
	_button(hud, "Board").release_focus()


func _check_play_is_separate(app, hud) -> void:
	for play in ["relative", "absolute"]:
		var explore := "absolute" if play == "relative" else "relative"
		for dimension in [2, 3, 4]:
			var mode := "live_%dd" % dimension
			hud._game_setup_model.current_mode = mode
			hud._game_setup_model.select_control_frame("translation_frame", play)
			app._start_practice(dimension)
			hud.explore_frame_requested.emit(explore)
			hud.control_frames_changed.emit()
			_check(app._translation_frame == explore, "%s: Play's %s must not reach Explore" % [mode, play])
			_check(hud.live_control_frames(mode).translation_frame == play, "%s: Explore's %s must not reach Play's setting" % [mode, explore])
			app._start_configured_live_game(hud.configured_live_setup(mode))
			_check(app._translation_frame == play, "%s must play in its own %s, got %s" % [mode, play, app._translation_frame])
			_check(hud._piece_control_strip.find_children("MoveFrame__*", "", true, false).is_empty(), "%s must show no choice in Play" % mode)
			hud.explore_frame_requested.emit(explore)
			_check(app._translation_frame == play and _store().read() == explore, "%s: the choice must do nothing outside Explore" % mode)
			hud._game_setup_model.select_control_frame("translation_frame", "relative")


func _check_help(app, hud) -> void:
	app._start_practice(4)
	for frame in ["relative", "absolute"]:
		hud.explore_frame_requested.emit(frame)
		var note: String = hud._full_control_hint_groups("explore_4d")[0].note
		_check(note.contains(Contract.EXPLORE_FRAME_NOTE), "Help must name the choice")
		_check(note.contains("follow the current view") == (frame == "relative"), "Help must describe the choice in force, said %s" % note)
	hud.explore_frame_requested.emit("relative")


# Looking around must not change a Play run: the same seed and commands give
# the same state at every tick, gravity, scoring and queue included.
func _check_view_commands_leave_play_alone(app, dimension: int) -> void:
	var mode := "live_%dd" % dimension
	var shape: Array = {2: [10, 20], 3: [6, 18, 6], 4: [5, 14, 4, 4]}[dimension]
	var setup := {
		"schema_version": 2, "contract_version": 1, "mode": mode, "board_preset_id": "standard", "board_shape": shape,
		"piece_set_id": {2: "classic", 3: "native_3d", 4: "standard_4d_5"}[dimension], "random_mode": "fixed_seed", "seed": 1337, "initial_speed_level": 5,
		"topology_profile": {"contract_version": 1, "rank": dimension, "dimensions": shape.duplicate(), "seams": []},
	}
	var views: Array = Contract.view_input_actions("live", dimension).map(func(spec): return spec.command)
	var commands: Array = ["move_left", "rotate_xy_pos", "soft_drop", "move_right", "hard_drop"] if dimension == 2 else ["move_x_neg", "rotate_xz_pos", "soft_drop", "move_z_pos", "rotate_xy_neg", "hard_drop"]
	var runs: Array = []
	for looking in [false, true]:
		app._start_configured_live_game(setup.duplicate(true))
		app._live_modes[mode].paused = false
		var states: Array = []
		for tick in PARITY_TICKS:
			if looking and tick % 3 == 0:
				_check(app._execute_view_command(views[floori(tick / 3.0) % views.size()]), "%s must accept its view commands" % mode)
			if tick % 11 == 0:
				app._dispatch_live_command(mode, commands[floori(tick / 11.0) % commands.size()])
			app._process(1.0 / 60.0)
			states.append(app._live_bridge.live_snapshot_json(dimension) + app._live_bridge.live_state_hash(dimension))
		runs.append(states)
	_check(runs[0][0] != runs[0][-1], "%s must really play" % mode)
	_check(runs[0] == runs[1], "%s view commands must not change the run" % mode)


func _button(hud, choice: String) -> Button:
	return hud._piece_control_strip.find_child("MoveFrame__%s" % choice, true, false)


func _pressed(hud) -> Array:
	return hud._piece_control_strip.find_children("MoveFrame__*", "Button", true, false).filter(func(button): return button.button_pressed).map(func(button): return button.text)


func _first_cell(app) -> Array:
	return app._current_snapshot.active_cells[0].position.duplicate()


func _send(app, code: int, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	app.get_viewport().push_input(event)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Explore frame: " + message)
