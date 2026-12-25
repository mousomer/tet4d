extends RefCounted

# Unified controls K5: Explore 3D and 4D turn right over the top, with 90-degree
# steps, Plan and Bottom, and say truthfully what every key now does. Play 3D
# and 4D keep their limits under Tilt Lock. Every command runs through the app, as a key would.

const CameraRig = preload("res://scripts/rendering/camera_rig.gd")
const CameraConfig = preload("res://scripts/presentation/camera_preset.gd")
const Contract = preload("res://scripts/input/live_input_contract.gd")
const Orientation = preload("res://scripts/presentation/slice_local_orientation.gd")
const ViewStore = preload("res://scripts/persistence/preferred_view_store.gd")
const STEPS := {KEY_A: "move_x_neg", KEY_D: "move_x_pos", KEY_W: "move_z_neg", KEY_S: "move_z_pos", KEY_Z: "move_y_neg", KEY_X: "move_y_pos"}

var _failures: Array = []
var _turned_aside := "quarter_yaw_left"


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 10: await tree.process_frame
	var hud = scene.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for dimension in [3, 4]:
		app._start_practice(dimension)
		hud.dismiss_controls_notice()
		await tree.process_frame
		_check_poles(app, dimension)
		_check_quarter_turns(app, dimension)
		_check_plan_and_bottom(app, dimension)
		_check_cues(app, dimension)
		_check_status(app, hud, dimension)
		_check_inspection(app, dimension)
		_check_object_untouched(app, dimension)
	app._start_practice(4)
	_check_slices_stay_apart(app)
	_check_single_slice_has_no_step(app)
	_check_any_angle_returns_exactly()
	Contract.play_tilt_locked = true
	_check_play_stays_bounded(app, hud)
	Contract.play_tilt_locked = false
	_check_saved_views(app, hud)
	scene.queue_free()
	await tree.process_frame
	return _failures


# The view as camera angles, the same in 3D and 4D.
func _angles(app) -> Vector2:
	if app._mode == "live_4d":
		return CameraRig.live_4d_angles(Vector2(app._live_4d_local_orientation.local_yaw, app._live_4d_local_orientation.local_pitch))
	return Vector2(app._camera_rig._target_yaw, app._camera_rig._target_pitch)


func _run(app, commands: Array) -> void:
	for command in commands:
		_check(app._execute_view_command(command), "%s must be a view command" % command)
	app._camera_rig._snap_orientation_to_targets()
	app._refresh_control_frame_presentation()


# Small steps pass over the top without a stop or a jump, and come back round.
func _check_poles(app, dimension: int) -> void:
	for direction in ["up", "down"]:
		_run(app, ["view_reset"])
		var opening := _angles(app)
		var step: float = CameraRig.LIVE_4D_CAMERA_PITCH_STEP_RAD
		var down: Vector3 = app._shown_board_step("move_y_pos")
		for press in roundi(TAU / step):
			_run(app, ["look_pitch_" + direction])
			var now: Vector3 = app._shown_board_step("move_y_pos")
			_check(absf(now.angle_to(down) - step) < 0.002, "%dD pitch %s press %d must turn the board one step, turned %.4f" % [dimension, direction, press + 1, now.angle_to(down)])
			down = now
		_check(absf(angle_difference(_angles(app).y, opening.y)) < 0.001, "%dD pitch %s must come right round" % [dimension, direction])


func _check_quarter_turns(app, dimension: int) -> void:
	for axis in ["yaw_left", "yaw_right", "pitch_up", "pitch_down"]:
		_run(app, ["view_reset", "look_yaw_left", "look_pitch_up", "look_pitch_up"])
		var start: Array = [app._live_4d_local_orientation.snapshot(), _angles(app)]
		var before := _angles(app)
		_run(app, ["look_" + axis])
		var small := _angles(app) - before
		_run(app, ["view_reset", "look_yaw_left", "look_pitch_up", "look_pitch_up"])
		for press in 4:
			before = _angles(app)
			_run(app, ["quarter_" + axis])
			var turned := Vector2(angle_difference(before.x, _angles(app).x), angle_difference(before.y, _angles(app).y))
			_check(is_equal_approx(turned.length(), PI * 0.5) and turned.dot(small) > 0.0, "%dD 90° %s must go exactly 90° the way of its small step, went %s" % [dimension, axis, turned])
		_check([app._live_4d_local_orientation.snapshot(), _angles(app)] == start, "%dD four 90° %s must return exactly" % [dimension, axis])


# Plan looks straight down and Bottom straight up, whatever came before; Right
# stays right, and pan and zoom stay as they were.
func _check_plan_and_bottom(app, dimension: int) -> void:
	for below in [false, true]:
		var name: String = "view_bottom" if below else "view_plan"
		var seen: Array = []
		for before in [["view_reset"], ["view_reset", _turned_aside, "look_pitch_up", "zoom_in"], ["view_reset", "quarter_pitch_up", "quarter_pitch_up"]]:
			_run(app, before)
			var focus: Vector3 = app._camera_rig._target_focus
			var zoom: float = app._camera_rig._zoom_multiplier
			_run(app, [name])
			var down: Vector3 = app._shown_board_step("move_y_pos")
			_check(down.is_equal_approx(Vector3.BACK if below else Vector3.FORWARD), "%dD %s must look straight along Y, down is drawn %s" % [dimension, name, down])
			_check(app._shown_board_step("move_x_pos").is_equal_approx(Vector3.RIGHT), "%dD %s must keep X+ to the right" % [dimension, name])
			_check(app._camera_rig._target_focus == focus and app._camera_rig._zoom_multiplier == zoom, "%dD %s must keep pan and zoom" % [dimension, name])
			seen.append(_angles(app))
		_check(seen[0].is_equal_approx(seen[1]) and seen[0].is_equal_approx(seen[2]), "%dD %s must always be the same view: %s" % [dimension, name, seen])
		_run(app, ["view_fit"])
		_check(_angles(app).is_equal_approx(seen[0]), "%dD Fit must keep the angles" % dimension)
	var pose := _angles(app)
	_run(app, ["view_reset"])
	_check(not _angles(app).is_equal_approx(pose), "%dD Reset must restore the opening view" % dimension)


# Press each movement key, watch where the object really goes, and require the
# legend to say the same: an arrow across the screen, or a depth mark.
func _check_cues(app, dimension: int) -> void:
	var poses := {
		"opening": [], "Plan": ["view_plan"], "Bottom": ["view_bottom"],
		"inverted": ["quarter_pitch_up", "quarter_pitch_up"],
		"inverted from behind": ["quarter_pitch_up", "quarter_pitch_up", "quarter_yaw_left", "quarter_yaw_left"],
		"level": ["view_plan", "quarter_pitch_down"],
		"exact turn": ["basis_yz_pos"], "exact turn inverted": ["basis_xy_pos", "quarter_pitch_down", "quarter_pitch_down"],
	}
	if dimension == 4:
		poses["Y through the slices"] = ["basis_yw_pos", "look_pitch_up"]
	for pose in poses:
		_run(app, ["view_reset"] + poses[pose])
		var directions: Dictionary = app._legend_screen_directions(dimension)
		var depths: Dictionary = app._legend_screen_depths(dimension)
		for code in STEPS:
			var label := "%dD %s: %s" % [dimension, pose, OS.get_keycode_string(code)]
			app._practice.retry()
			app._refresh_practice_snapshot()
			var before := _object_centre(app)
			_send(app, code)
			_send(app, code, {"pressed": false})
			var moved := (_object_centre(app) - before).normalized()
			var intent: String = STEPS[code]
			_check(moved != Vector3.ZERO, "%s must move the object" % label)
			if depths.has(intent):
				_check(signf(moved.z) == depths[intent] and Vector2(moved.x, moved.y).length() < 0.1, "%s is marked %d in depth but moved %s" % [label, depths[intent], moved])
			else:
				_check(directions[intent].dot(Vector2(moved.x, -moved.y).normalized()) > 0.99, "%s points %s but moved %s" % [label, directions[intent], moved])
		var marked: bool = pose in ["Plan", "Bottom", "level"]
		_check(depths.size() == (2 if marked else 0), "%dD %s must mark exactly the pair along the line of sight, marked %s" % [dimension, pose, depths])
		app._publish_legend_screen_directions()
		for glyph in app._hud._piece_control_strip._glyphs:
			_check(glyph.depths() == depths, "%dD %s: every legend glyph must share the measured depths" % [dimension, pose])
	app._practice.retry()
	app._refresh_practice_snapshot()


func _object_centre(app) -> Vector3:
	var sum := Vector3.ZERO
	for cell in app._practice.cells:
		sum += app._camera_rig.camera_space_point(app._renderer.cell_global_position(cell))
	return sum / app._practice.cells.size()


func _check_status(app, hud, dimension: int) -> void:
	var expected := {
		"": [],
		"view_plan": ["Plan", "Down away from you", "Yaw 0°", "Pitch 90°"],
		"view_bottom": ["Bottom", "Down toward you", "Yaw 0°", "Pitch -90°"],
	}
	if dimension == 4:
		expected["basis_yw_pos"] = ["Down ← Y slice +1", "Yaw 25°", "Pitch 20°"]
	for command in expected:
		_run(app, ["view_reset"] + ([command] if command else []))
		app._publish_view_status()
		var text := (" · " if dimension == 4 else "\n").join(PackedStringArray(expected[command]))
		_check(hud._view_status.text == text and hud._view_status.visible == not text.is_empty(), "%dD %s must say %s, said %s" % [dimension, command, text.c_escape(), hud._view_status.text.c_escape()])
	_run(app, ["view_reset", "quarter_pitch_up", "quarter_pitch_up"])
	app._publish_view_status()
	for words in ["Inverted", "Down ↑", "W comes toward you"]:
		_check(words in hud._view_status.text, "%dD upside down must say %s, said %s" % [dimension, words, hud._view_status.text.c_escape()])
	_run(app, ["quarter_yaw_left"])
	app._publish_view_status()
	_check("W comes toward you" in hud._view_status.text, "%dD W must still come closer after a yaw quarter turn upside down" % dimension)


func _check_inspection(app, dimension: int) -> void:
	_run(app, ["view_reset", "quarter_pitch_up", "quarter_pitch_up", "look_yaw_left"])
	var state := func() -> Array: return [app._camera_rig.capture_inspection_pose(), app._live_4d_local_orientation.snapshot()]
	var before: Array = state.call()
	_send(app, KEY_QUOTELEFT)
	app._execute_view_command("quarter_pitch_up")
	app._execute_view_command("look_yaw_right")
	_check(state.call() != before, "%dD must turn while inspecting upside down" % dimension)
	_send(app, KEY_QUOTELEFT, {"pressed": false})
	_check(state.call() == before, "%dD releasing Backtick must restore the upside-down view exactly" % dimension)


# Looking changes nothing but the view, and pitch never changes what a key does.
func _check_object_untouched(app, dimension: int) -> void:
	_run(app, ["view_reset"])
	var cells: Array = app._practice.cells.duplicate(true)
	var basis: Array = app._live_4d_basis.slots()
	var keys: Dictionary = app._control_frame_mapping(dimension).effective_translation_snapshot("relative")
	for command in ["look_pitch_up", "quarter_pitch_up", "quarter_pitch_up", "look_pitch_down", "quarter_pitch_down", "view_plan", "view_bottom"]:
		_run(app, [command])
		_check(app._practice.cells == cells and app._live_4d_basis.slots() == basis, "%dD %s must not touch the object or the slices" % [dimension, command])
		_check(app._control_frame_mapping(dimension).effective_translation_snapshot("relative") == keys, "%dD %s must not change what a key does" % [dimension, command])


# The tilt goes round the screen's own right axis: no pitch runs one slice into
# the next, although the slices keep their places.
func _check_slices_stay_apart(app) -> void:
	for yaw in [0, 45, 90]:
		for pitch in range(-180, 180, 15):
			app._set_live_4d_local_orientation(deg_to_rad(yaw), deg_to_rad(pitch))
			var boxes: Array = []
			for layer in 4:
				var box := Rect2()
				for index in 8:
					var shape: Array = app._current_snapshot.board_shape
					var cell := [0 if index & 1 else shape[0] - 1, 0 if index & 2 else shape[1] - 1, 0 if index & 4 else shape[2] - 1, layer]
					var point: Vector3 = app._camera_rig.camera_space_point(app._renderer.cell_global_position(cell))
					box = Rect2(point.x, point.y, 0, 0) if index == 0 else box.expand(Vector2(point.x, point.y))
				for other in boxes:
					_check(not box.intersects(other), "slices must stay apart at yaw %d pitch %d" % [yaw, pitch])
				boxes.append(box)


# A board one slice wide has no neighbouring slice, so neither key gets a cue.
func _check_single_slice_has_no_step(app) -> void:
	_run(app, ["view_reset"])
	var shape: Array = app._renderer.presented_board_shape().duplicate()
	var axis: int = app._practice_hidden_axis()
	for direction in [1, -1]:
		_check(not app._board_step_cells(shape, axis, direction).is_empty(), "a step %+d between slices must be measured" % direction)
	shape[axis] = 1
	for direction in [1, -1]:
		_check(app._board_step_cells(shape, axis, direction).is_empty(), "one slice must have no step %+d" % direction)


# Turns cross the half-revolution seam from angles that are no quarter turn.
func _check_any_angle_returns_exactly() -> void:
	for start in [0.1, -0.1, 1.0, 3.0, -3.0]:
		for yaw in [true, false]:
			for direction in [1, -1]:
				var orientation = Orientation.new()
				orientation.set_explore_angles(start, start)
				for press in 4:
					var angles: Array = orientation.quarter_turned(yaw, direction)
					orientation.set_explore_angles(angles[0], angles[1])
				_check(orientation.local_yaw == start and orientation.local_pitch == start, "four turns from %s must return exactly" % start)


func _check_play_stays_bounded(app, hud) -> void:
	for dimension in [3, 4]:
		app._start_practice(dimension)
		_run(app, ["quarter_pitch_up", "quarter_pitch_up"])
		# The limit returns with Explore itself, before any new view is set.
		app._clear_practice()
		var rig = app._camera_rig
		var limit_3d: float = CameraConfig.outer_pitch_limit_rad()
		_check(dimension == 4 or (absf(rig._target_pitch) <= limit_3d and absf(rig._current_pitch) <= limit_3d), "leaving Explore 3D must bound the asked and the drawn pitch")
		_check(app._live_4d_local_orientation.local_pitch <= Orientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD, "leaving Explore 4D must bound the pitch")
		app._start_configured_live_game(hud.configured_live_setup("live_%dd" % dimension))
		if app._waiting_to_start:
			app._reset_playback()
		var canonical := _angles(app)
		_run(app, ["view_reset"])
		_check(_angles(app).is_equal_approx(canonical), "Play %dD must not open in Explore's view" % dimension)
		_check(app._live_4d_local_orientation.tilt_axis_yaw == 0.0, "Play 4D must keep its own tilt")
		for command in ["quarter_pitch_up", "quarter_yaw_left", "view_plan", "view_bottom"]:
			_check(not app._execute_view_command(command) and _angles(app).is_equal_approx(canonical), "Play %dD has no %s" % [dimension, command])
		for direction in ["up", "down"]:
			for press in 60: app._execute_view_command("look_pitch_" + direction)
			if dimension == 3:
				_check(absf(app._camera_rig._target_pitch) == CameraConfig.outer_pitch_limit_rad(), "Play 3D pitch must stop at its limit")
			else:
				var limit: float = Orientation.NORMAL_GAMEPLAY_MIN_PITCH_RAD if direction == "up" else Orientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD
				_check(app._live_4d_local_orientation.local_pitch == limit, "Play 4D pitch %s must stop at its limit" % direction)
		app._publish_view_status()
		_check(not hud._view_status.visible and app._legend_screen_depths(dimension).is_empty(), "Play %dD must look as before" % dimension)


# Explore keeps its own saved view, upside down or not; Play never sees it.
func _check_saved_views(app, hud) -> void:
	var directory := "user://k5_saved_views_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	var panel = hud._settings_screen_panel
	var previous: String = panel.preferred_store.directory
	panel.preferred_store.directory = directory
	for dimension in [2, 3, 4]:
		app._start_practice(dimension)
		_run(app, ["view_reset", "quarter_pitch_up", "quarter_pitch_up", "look_yaw_left"])
		var saved := _angles(app)
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		_check(panel.preferred_store.explore and "Explore" in panel._preferred_status.text, "Explore %dD Settings must offer Explore's own view" % dimension)
		var store = panel.preferred_store
		_check(store.save(dimension, panel._angles[0], panel._angles[1], true), "Explore %dD must save an upside-down view" % dimension)
		var record: Dictionary = store.read(dimension)
		hud.close_game_settings()
		_run(app, ["view_reset"])
		hud._open_cockpit_screen(hud.SCREEN_SETTINGS)
		app._recall_preferred_view(record)
		var now := _angles(app)
		_check(absf(angle_difference(now.x, saved.x)) < 0.0001 and absf(angle_difference(now.y, saved.y)) < 0.0001, "Explore %dD must recall the view it saved: %s, was %s" % [dimension, now, saved])
		var play = ViewStore.new()
		play.directory = directory
		_check(not play.exists(dimension), "Play %dD must not find Explore's view" % dimension)
		_check(dimension == 2 or not ViewStore.matches_camera_schema(record, dimension), "Play %dD must refuse Explore's view" % dimension)
		_check(not ViewStore.matches_camera_schema({"version": ViewStore.FREE_VIEW_VERSION, "dimension": dimension, "yaw": 0.0, "pitch": NAN}, dimension, true), "Explore %dD must refuse unusable angles" % dimension)
		_check(ViewStore.matches_camera_schema({"version": ViewStore.VERSION, "dimension": dimension, "yaw": 0.5, "pitch": 0.5}, dimension), "%dD views saved before must still load in Play" % dimension)
	panel.preferred_store.directory = previous
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)


func _send(app, code: int, options: Dictionary = {}) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = options.get("pressed", true)
	event.alt_pressed = options.get("alt", false)
	app.get_viewport().push_input(event)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Explore pitch: " + message)
