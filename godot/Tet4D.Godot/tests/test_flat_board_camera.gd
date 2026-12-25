extends RefCounted

# Unified controls K4: the 2D camera turns freely, and Explore 2D and 3D gain
# exact view turns. Every command runs through the app, as a key would.

const CameraRig = preload("res://scripts/rendering/camera_rig.gd")
const CameraTuning = preload("res://scripts/presentation/camera_tuning.gd")
const Contract = preload("res://scripts/input/live_input_contract.gd")
const ViewStore = preload("res://scripts/persistence/preferred_view_store.gd")
const CameraConfig = preload("res://scripts/presentation/camera_preset.gd")
const FRAME := 1.0 / 60.0

var _failures: Array = []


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
	_check_turntable_basis()
	for explore in [false, true]:
		_enter(app, hud, 2, explore)
		await tree.process_frame
		var name := "Explore 2D" if explore else "Play 2D"
		_check_poles(app, name)
		_check_quarter_turns(app, name)
		_check_faces(app, name)
		_check_pan(app, name)
		_check_holding(app, name)
		_check_inspection(app, name)
		_check_status(app, hud, name)
	await _check_exact_turns(tree, app, hud)
	_check_explore_inspection(app, hud)
	_check_leaving_while_inspecting(app, hud)
	_check_restart_while_inspecting(app, hud)
	_check_look_history(app, hud)
	_check_other_views_keep_their_limits(app, hud)
	_check_saved_views()
	scene.queue_free()
	await tree.process_frame
	return _failures


func _enter(app, hud, dimension: int, explore: bool) -> void:
	if explore:
		app._start_practice(dimension)
		hud.dismiss_controls_notice()
	else:
		app._start_configured_live_game(hud.configured_live_setup("live_%dd" % dimension))
		if app._waiting_to_start:
			app._reset_playback()


# Inside the bounded pitch the free basis is the aimed camera's own; at and
# past the poles it stays continuous, which an aimed camera cannot.
func _check_turntable_basis() -> void:
	var rig := CameraRig.new()
	for yaw in [-2.5, -0.4, 0.0, 1.2, PI]:
		for pitch in [-1.0, 0.0, 0.45, 1.0]:
			_check(CameraRig.turntable_basis(yaw, pitch).is_equal_approx(rig._fit_camera_basis(yaw, pitch, 0.0)), "free basis must equal the aimed one at yaw %.2f pitch %.2f" % [yaw, pitch])
		var previous := CameraRig.turntable_basis(yaw, -PI)
		for step in range(1, 181):
			var next := CameraRig.turntable_basis(yaw, -PI + step * TAU / 180.0)
			_check(next.x.is_equal_approx(previous.x) and next.z.angle_to(previous.z) < 0.04 and is_equal_approx(next.determinant(), 1.0), "yaw %.2f: pitch must pass the poles without a flip" % yaw)
			previous = next
	rig.free()


# Small steps go right over the top and on to the start, never stopping.
func _check_poles(app, name: String) -> void:
	var rig = app._camera_rig
	app._execute_view_command("view_reset")
	var step: float = CameraRig.LIVE_4D_CAMERA_PITCH_STEP_RAD
	var last: Vector3 = rig._camera.global_basis.z
	for press in roundi(TAU / step):
		app._execute_view_command("look_pitch_up")
		var now: Vector3 = rig._camera.global_basis.z
		_check(absf(now.angle_to(last) - step) < 0.001, "%s press %d must pitch one full step" % [name, press + 1])
		last = now
	_check(absf(wrapf(rig._target_pitch, -PI, PI)) < 0.001 and absf(rig._target_pitch) <= PI, "%s must pitch through a whole revolution, got %.4f" % [name, rig._target_pitch])


func _check_quarter_turns(app, name: String) -> void:
	var rig = app._camera_rig
	app._execute_view_command("view_reset")
	app._execute_view_command("look_yaw_left")
	app._execute_view_command("look_pitch_up")
	for command in ["quarter_yaw_left", "quarter_yaw_right", "quarter_pitch_up", "quarter_pitch_down"]:
		var start := Vector2(rig._target_yaw, rig._target_pitch)
		for press in 4:
			var before := Vector2(rig._target_yaw, rig._target_pitch)
			app._execute_view_command(command)
			var moved := Vector2(rig._target_yaw, rig._target_pitch) - before
			_check(is_equal_approx(absf(wrapf(moved.x + moved.y, -PI, PI)), PI / 2.0), "%s %s must turn exactly 90°" % [name, command])
			_check(absf(rig._target_yaw - rig._current_yaw) < PI + 0.001 and absf(rig._target_pitch - rig._current_pitch) < PI + 0.001, "%s %s must take the short way" % [name, command])
			rig._snap_orientation_to_targets()
		_check(Vector2(rig._target_yaw, rig._target_pitch) == start, "%s four %s must return exactly, %s was %s" % [name, command, Vector2(rig._target_yaw, rig._target_pitch), start])
	# The 90° turn goes the way of the small step beside it.
	for axis in ["yaw_left", "yaw_right", "pitch_up", "pitch_down"]:
		app._execute_view_command("view_reset")
		app._execute_view_command("look_" + axis)
		var small := Vector2(rig._target_yaw, rig._target_pitch)
		app._execute_view_command("view_reset")
		app._execute_view_command("quarter_" + axis)
		_check(small.dot(Vector2(wrapf(rig._target_yaw, -PI, PI), wrapf(rig._target_pitch, -PI, PI))) > 0.0, "%s 90° %s must follow its small step" % [name, axis])


func _check_faces(app, name: String) -> void:
	var rig = app._camera_rig
	app._execute_view_command("view_reset")
	app._execute_view_command("pan_left")
	app._execute_view_command("zoom_in")
	app._execute_view_command("look_yaw_left")
	app._execute_view_command("look_pitch_up")
	var focus: Vector3 = rig._target_focus
	var distance: float = rig._target_distance
	for back in [true, false]:
		app._execute_view_command("view_back" if back else "view_front")
		rig._snap_orientation_to_targets()
		_check(rig._camera.global_basis.z.is_equal_approx(Vector3.FORWARD if back else Vector3.BACK) and rig._camera.global_basis.y.is_equal_approx(Vector3.UP), "%s %s must face the board upright" % [name, "Back" if back else "Front"])
		_check(rig._target_focus.is_equal_approx(focus) and rig._target_distance == distance, "%s Front and Back must keep pan and zoom" % name)
	app._execute_view_command("quarter_pitch_up")
	rig._snap_orientation_to_targets()
	app._execute_view_command("view_fit")
	_check(is_equal_approx(rig._target_pitch, PI / 2.0), "%s Fit must keep the angles" % name)
	app._execute_view_command("view_reset")
	_check(rig._current_yaw == 0.0 and rig._current_pitch == 0.0 and rig.flat_view_status().is_empty(), "%s Reset must be flat at once" % name)


# Each arrow moves the drawn board its own way, from the front and from behind.
func _check_pan(app, name: String) -> void:
	var rig = app._camera_rig
	for face in ["view_front", "view_back"]:
		for direction in {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}:
			app._execute_view_command("view_reset")
			app._execute_view_command(face)
			rig._snap_orientation_to_targets()
			var point: Vector3 = rig._current_focus
			var before: Vector2 = rig._camera.unproject_position(point)
			app._execute_view_command("pan_" + direction)
			rig._snap_framing_to_targets()
			var moved: Vector2 = rig._camera.unproject_position(point) - before
			var expected: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}[direction]
			_check(moved.normalized().dot(expected) > 0.999, "%s %s pan %s moved the board %s" % [name, face, direction, moved])


# A held key moves by time: the same total at any frame rate, and nothing once
# it is released, its Alt changes, or the window loses focus.
func _check_holding(app, name: String) -> void:
	var rig = app._camera_rig
	var delay: float = CameraTuning.number("hold.delay_s")
	var totals: Array = []
	for frames in [30, 240]:
		app._execute_view_command("view_reset")
		_send(app, KEY_O)
		var pressed: float = rig._target_yaw
		_send(app, KEY_O, {"echo": true})
		_check(rig._target_yaw == pressed, "%s must ignore the system's own key repeat" % name)
		app._process_held_view_keys(delay)
		_check(rig._target_yaw == pressed, "%s must wait before a held key moves on" % name)
		for frame in frames:
			app._process_held_view_keys(1.0 / frames)
		totals.append(rig._target_yaw - pressed)
		_send(app, KEY_O, {"pressed": false})
		var released: float = rig._target_yaw
		app._process_held_view_keys(1.0)
		_check(rig._target_yaw == released, "%s must stop when the key goes up" % name)
	_check(absf(totals[0] - totals[1]) < 0.001 and is_equal_approx(totals[0], CameraTuning.angle("hold.yaw_deg_per_s") * rig._sensitivity_factor), "%s held yaw must not depend on the frame rate: %s" % [name, totals])
	for stop in ["alt", "focus", "help", "reset"]:
		app._execute_view_command("view_reset")
		_send(app, KEY_LEFT, {"alt": true})
		_check(app._held_view_keys.size() == 1, "%s Alt+Left must hold a pan" % name)
		match stop:
			"alt": _send(app, KEY_ALT, {"pressed": false})
			"focus": app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
			"help": app._hud.show_screen("help")
			"reset": app._reset_live_repeat_state()
		var focus: Vector3 = rig._target_focus
		app._process_held_view_keys(delay + 1.0)
		_check(rig._target_focus == focus and app._held_view_keys.is_empty(), "%s a held pan must end on %s" % [name, stop])
		_send(app, KEY_LEFT, {"pressed": false})
		if stop == "focus":
			app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
			if app._practice == null and app._live_mode_paused():
				app._live_command("live_2d", "pause")
		elif stop == "help":
			app._return_to_viewer_from_navigation()
	# 90° turns are one per press.
	app._execute_view_command("view_reset")
	_send(app, KEY_O, {"alt": true})
	app._process_held_view_keys(delay + 1.0)
	_check(is_equal_approx(absf(rig._target_yaw), PI / 2.0), "%s a held 90° key must turn once" % name)
	_send(app, KEY_O, {"pressed": false})


func _check_inspection(app, name: String) -> void:
	var rig = app._camera_rig
	app._execute_view_command("view_reset")
	app._execute_view_command("quarter_pitch_up")
	app._execute_view_command("quarter_pitch_up")
	app._execute_view_command("pan_up")
	rig._snap_orientation_to_targets()
	var pose := Vector2(rig._target_yaw, rig._target_pitch)
	var focus: Vector3 = rig._target_focus
	_send(app, KEY_QUOTELEFT)
	_check(not app._inspection.is_empty(), "%s Backtick must start inspecting" % name)
	rig.orbit(Vector2(40, 25))
	rig.pan_screen(Vector2(30, 10))
	_check(Vector2(rig._target_yaw, rig._target_pitch) != pose, "%s must turn while inspecting" % name)
	_send(app, KEY_QUOTELEFT, {"pressed": false})
	_check(app._inspection.is_empty() and Vector2(rig._target_yaw, rig._target_pitch) == pose and rig._target_focus == focus, "%s releasing Backtick must restore the exact view" % name)


func _check_status(app, hud, name: String) -> void:
	var rig = app._camera_rig
	var expected := {
		"view_reset": "",
		"view_front": "",
		"view_back": "Back view\nUpright\nDown ↓\nYaw 180°\nPitch 0°",
		"quarter_pitch_up": "Down away from you\nYaw 0°\nPitch 90°",
		"quarter_pitch_down": "Down toward you\nYaw 0°\nPitch -90°",
	}
	for command in expected:
		app._execute_view_command("view_reset")
		app._execute_view_command(command)
		rig._snap_orientation_to_targets()
		app._publish_view_status()
		_check(hud._view_status.text == expected[command] and hud._view_status.visible == not expected[command].is_empty(), "%s %s must say %s, said %s" % [name, command, expected[command].c_escape(), hud._view_status.text.c_escape()])
	app._execute_view_command("view_reset")
	for press in 2: app._execute_view_command("quarter_pitch_up")
	rig._snap_orientation_to_targets()
	_check(rig.flat_view_status().contains("Inverted\nDown ↑"), "%s pitched right over must read Inverted" % name)
	app._execute_view_command("view_reset")


# An exact turn moves the camera, not the object, and every movement key then
# acts along the axis the screen now shows its way.
func _check_exact_turns(tree: SceneTree, app, hud) -> void:
	for dimension in [2, 3]:
		_enter(app, hud, dimension, true)
		await tree.process_frame
		var rig = app._camera_rig
		for plane in ["XY"] if dimension == 2 else ["XZ", "XY", "YZ"]:
			for direction in ["neg", "pos"]:
				app._execute_view_command("view_reset")
				var flat: Basis = rig._camera.global_basis
				var cells: Array = app._current_snapshot.active_cells.duplicate(true)
				for press in 4:
					app._execute_view_command("basis_%s_%s" % [plane.to_lower(), direction])
					_check_shown_axes(app, dimension, "Explore %dD %s %s turn %d" % [dimension, plane, direction, press + 1])
					_check_key_directions(app, dimension, "Explore %dD %s %s turn %d" % [dimension, plane, direction, press + 1])
				_check(rig._camera.global_basis.is_equal_approx(flat) and rig.board_basis().is_identity(), "Explore %dD four %s %s turns must return" % [dimension, plane, direction])
				_check(app._current_snapshot.active_cells == cells, "Explore %dD view turns must not move the object" % dimension)
		app._execute_view_command("basis_xy_pos")
		app._execute_view_command("view_reset")
		_check(rig.board_basis().is_identity(), "Explore %dD Reset must undo exact turns" % dimension)
		app._execute_view_command("basis_xy_pos")
		_enter(app, hud, dimension, false)
		_check(rig.board_basis().is_identity(), "Play %dD must start without Explore's turns" % dimension)


func _check_shown_axes(app, dimension: int, label: String) -> void:
	var view: Basis = app._camera_rig._camera.global_basis.inverse()
	var mapping: Dictionary = app._control_frame_mapping(dimension).snapshot()
	var world := {"X": Vector3.RIGHT, "Y": Vector3.DOWN, "Z": Vector3.BACK}
	var shown := func(axis: String) -> Vector3: return view * (world[axis.right(1)] * (-1.0 if axis.begins_with("-") else 1.0))
	_check(shown.call(mapping.horizontal_axis).x > 0.5, "%s: right must follow %s" % [label, mapping.horizontal_axis])
	_check(shown.call(mapping.vertical_axis).y < -0.5, "%s: down must follow %s" % [label, mapping.vertical_axis])
	if dimension == 3:
		_check(shown.call(mapping.depth_axis).z < -0.5, "%s: farther must follow %s" % [label, mapping.depth_axis])


# Explore 3D and 4D inspect like Play: exact turns wait until it ends.
func _check_explore_inspection(app, hud) -> void:
	for dimension in [3, 4]:
		_enter(app, hud, dimension, true)
		app._execute_view_command("basis_xy_pos")
		var state := func() -> Array: return [app._camera_rig.capture_inspection_pose(), app._camera_rig.board_basis().slots(), app._live_4d_basis.slots(), app._live_4d_local_orientation.snapshot()]
		var before: Array = state.call()
		_send(app, KEY_QUOTELEFT)
		var cells: Array = app._practice.cells.duplicate(true)
		for code in [KEY_A, KEY_D, KEY_Z, KEY_X, KEY_W, KEY_S, KEY_R, KEY_T, KEY_ENTER, KEY_DELETE, KEY_BACKSPACE]:
			_send(app, code)
			_send(app, code, {"pressed": false})
		for command in ["replace", "target", "board_x_neg", "piece_1"]:
			hud.practice_requested.emit(command)
		_check(app._practice.cells == cells, "Explore %dD must not change the object while inspecting" % dimension)
		app._execute_view_command("basis_xz_pos")
		_check(state.call() == before, "Explore %dD must not turn planes while inspecting" % dimension)
		app._execute_view_command("look_yaw_left")
		_check(state.call() != before, "Explore %dD must look around while inspecting" % dimension)
		_send(app, KEY_QUOTELEFT, {"pressed": false})
		_check(state.call() == before, "Explore %dD releasing Backtick must restore the view" % dimension)


# Every movement key pair keeps a board axis of its own and moves the object
# the way the screen shows: A/D sideways, Z/X up and down, W/S in depth.
func _check_key_directions(app, dimension: int, label: String) -> void:
	var view: Basis = app._camera_rig._camera.global_basis.inverse()
	var world := [Vector3.RIGHT, Vector3.DOWN, Vector3.BACK]
	var keys := {KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT, KEY_Z: Vector3.UP, KEY_X: Vector3.DOWN}
	if dimension == 3:
		keys.merge({KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK})
	var used := {}
	for code in keys:
		app._practice.retry()
		var before: Array = app._practice.cells.duplicate(true)
		_send(app, code)
		_send(app, code, {"pressed": false})
		var moved := Vector3.ZERO
		for axis in dimension:
			var step := int(app._practice.cells[0][axis]) - int(before[0][axis])
			moved += view * world[axis] * step
			if step != 0:
				used[axis] = true
		_check(moved.dot(keys[code]) > 0.5, "%s: %s must move the object %s on screen, moved %s" % [label, OS.get_keycode_string(code), keys[code], moved])
	_check(used.size() == dimension, "%s: the movement keys must reach every axis, reached %s" % [label, used.keys()])
	app._practice.retry()
	app._refresh_practice_snapshot()
	_check_vertical_label(app, dimension, label)


# The MOVE row names the axis Z/X really move along.
func _check_vertical_label(app, dimension: int, label: String) -> void:
	var mapping = app._control_frame_mapping(dimension)
	for frame in ["relative", "absolute"]:
		var snapshot: Dictionary = mapping.effective_translation_snapshot(frame)
		var command: String = mapping.translation_command("move_y_pos", frame)
		var expected := ("+" if command.ends_with("_pos") else "-") + command.get_slice("_", 1).to_upper()
		for group in Contract.explorer_profile(dimension, {}, snapshot).piece_groups:
			for item in group.items:
				if item.size() > 2 and item[2].get("cockpit_direction") == "vertical":
					_check(item[2].signed_axis == expected and expected.right(1) in item[1], "%s: the %s Z/X row must name %s, got %s" % [label, frame, expected, item])


# Another dimension is another board: it opens in its own view, inspection over.
func _check_leaving_while_inspecting(app, hud) -> void:
	_enter(app, hud, 3, true)
	_send(app, KEY_QUOTELEFT)
	app._execute_view_command("look_yaw_left")
	hud.practice_requested.emit("dimension_2")
	_check(app._practice.dimension() == 2 and app._inspection.is_empty(), "choosing another dimension must leave the inspected board")
	var pose: Dictionary = app._camera_rig.capture_inspection_pose()
	_send(app, KEY_QUOTELEFT, {"pressed": false})
	_check(app._camera_rig.capture_inspection_pose() == pose, "Backtick released on the next board must change nothing")


# Restarting ends inspection on the player's own view, whichever the seed policy.
func _check_restart_while_inspecting(app, hud) -> void:
	for policy in ["fixed_seed", "true_random"]:
		for restart in [app._reset_live.bind("live_2d"), app._start_new_random_game]:
			_enter(app, hud, 2, false)
			app._active_live_setup["random_mode"] = policy
			app._execute_view_command("look_yaw_left")
			var pose: Dictionary = app._camera_rig.capture_inspection_pose()
			_send(app, KEY_QUOTELEFT)
			app._execute_view_command("quarter_pitch_up")
			app._execute_view_command("zoom_in")
			restart.call()
			_check(app._inspection.is_empty() and app._camera_rig.capture_inspection_pose() == pose, "%s: a restart while inspecting must keep the player's own view" % policy)
			_send(app, KEY_QUOTELEFT, {"pressed": false})
			_check(app._camera_rig.capture_inspection_pose() == pose, "%s: Backtick released after a restart must change nothing" % policy)


class TravelProbe:
	var doc := {}
	var actions := 0
	var totals := {}
	func action(_name: String, _ok := true, _terminal := false, _automatic := false) -> void:
		actions += 1
	func travel(method: String, amount: float) -> void:
		totals[method] = totals.get(method, 0.0) + absf(amount)


# A hold is one action whose travel grows with the view, and stops at a limit.
func _check_look_history(app, hud) -> void:
	for dimension in [2, 3, 4]:
		_enter(app, hud, dimension, false)
		var recorder = app._history
		for keys in [KEY_O, KEY_I, KEY_EQUAL]:
			var method := "zoom" if keys == KEY_EQUAL else "orbit"
			# Before the press: locking lets go of every held view key.
			app._set_play_tilt_locked(keys == KEY_I and dimension == 3)
			app._execute_view_command("view_reset")
			var probe := TravelProbe.new()
			app._history = probe
			_send(app, keys)
			var tap: float = probe.totals.get(method, 0.0)
			app._process_held_view_keys(CameraTuning.number("hold.delay_s") + 0.25)
			_check(tap > 0.0 and probe.totals[method] > tap and probe.actions == 1, "%dD holding %s must record more %s than a tap, as one action: %s then %s, %d actions" % [dimension, OS.get_keycode_string(keys), method, tap, probe.totals, probe.actions])
			if keys == KEY_I and dimension == 3:
				for frame in 600: app._process_held_view_keys(FRAME)
				var limit: float = probe.totals.orbit
				app._process_held_view_keys(1.0)
				_check(probe.totals.orbit == limit, "3D pitch must record no travel at its limit")
				_check(absf(app._camera_rig._target_pitch) == CameraConfig.outer_pitch_limit_rad(), "a held key must reach the 3D limit")
			# One update after a stall longer than half a turn loses no travel.
			if keys == KEY_O:
				var stalled: float = probe.totals.orbit
				app._process_held_view_keys(6.0)
				var turned := rad_to_deg(CameraTuning.angle("hold.yaw_deg_per_s") * 6.0 * app._camera_rig._sensitivity_factor)
				_check(absf(probe.totals.orbit - stalled - turned) < 0.01, "%dD a long stall must record its whole %.1f° turn, got %.1f°" % [dimension, turned, probe.totals.orbit - stalled])
			_send(app, keys, {"pressed": false})
			app._set_play_tilt_locked(false)
			app._history = recorder


# Under Tilt Lock, 3D keeps its pitch limit. It has no 90° steps, faces or status.
func _check_other_views_keep_their_limits(app, hud) -> void:
	_enter(app, hud, 3, false)
	app._set_play_tilt_locked(true)
	for press in 40: app._execute_view_command("look_pitch_up")
	_check(app._camera_rig._target_pitch == CameraConfig.outer_pitch_limit_rad(), "3D pitch must stay bounded")
	var yaw: float = app._camera_rig._target_yaw
	app._execute_view_command("quarter_yaw_left")
	_check(app._camera_rig._target_yaw == yaw, "3D has no 90° yaw step")
	app._publish_view_status()
	_check(not hud._view_status.visible, "3D must not show the 2D status")
	app._set_play_tilt_locked(false)


func _check_saved_views() -> void:
	var directory := "user://k4_saved_views_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(directory)
	var store = ViewStore.new()
	store.directory = directory
	_check(store.save(2, 3.0, 2.8, true), "a 2D view past the poles must save")
	var loaded: Dictionary = store.read(2)
	_check(loaded.get("version") == ViewStore.FREE_VIEW_VERSION and is_equal_approx(loaded.get("pitch", 0.0), 2.8) and is_equal_approx(loaded.get("yaw", 0.0), 3.0), "a 2D view past the poles must load: %s" % loaded)
	_check(not store.save(3, 0.0, 2.8, true), "3D must refuse a pitch past its limit")
	_check(not store.save(2, 0.0, NAN, true) and not store.save(2, INF, 0.0, true), "2D must refuse unusable angles")
	var old := {"version": ViewStore.VERSION, "dimension": 2, "yaw": 0.5, "pitch": 0.5}
	_check(ViewStore.matches_camera_schema(old, 2), "2D views saved before K4 must still load")
	old["dimension"] = 3
	old["version"] = ViewStore.FREE_VIEW_VERSION
	_check(not ViewStore.matches_camera_schema(old, 3), "only 2D has the free version")
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)


# The viewport's order: _input first, then _unhandled_input if nobody took it.
func _send(app, code: int, options: Dictionary = {}) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = options.get("pressed", true)
	event.echo = options.get("echo", false)
	event.alt_pressed = options.get("alt", false)
	app.get_viewport().push_input(event)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Flat board camera: " + message)
