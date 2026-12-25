extends RefCounted

# I and dragging up raise the view, K and dragging down lower it, and Iso,
# Opposite Iso and Top look down on the board. O turns the board's front left, L
# and dragging right turn it right. All alike in 3D and 4D, Play and Explore alike. Measured from the drawn board, not from stored
# angles: 4D turns its slices instead of the camera, so equal angles there are
# opposite views.

const Orientation = preload("res://scripts/presentation/slice_local_orientation.gd")
var _failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 10: await tree.process_frame
	var hud = scene.get_node("ReplayHud")
	for explore in [false, true]:
		for dimension in [3, 4]:
			if explore:
				app._start_practice(dimension)
			else:
				app._start_configured_live_game(hud.configured_live_setup("live_%dd" % dimension))
			var label := "%s %dD" % ["Explore" if explore else "Play", dimension]
			var opening := _elevation(app, [])
			_check(opening > 0.0, "%s must open above the board" % label)
			_check(_elevation(app, ["look_pitch_up"]) > opening, "%s I must raise the view" % label)
			_check(_elevation(app, ["look_pitch_down"]) < opening, "%s K must lower the view" % label)
			_check(is_equal_approx(_elevation(app, ["look_pitch_up", "look_pitch_down"]), opening), "%s K must undo I" % label)
			if explore:
				_check(_elevation(app, ["quarter_pitch_down"]) < 0.0, "%s Alt+K must go under the board" % label)
			_check_sideways(app, dimension, explore, label)
			_check_key_screen_directions(app, dimension, label)
			_check(_dragged_elevation(app, -20.0) > opening, "%s dragging up must raise the view" % label)
			_check(_dragged_elevation(app, 20.0) < opening, "%s dragging down must lower the view" % label)
			var heights := {"iso": 20.0, "opposite_iso": 20.0, "top": opening + 30.0}
			for id in heights:
				app._reset_view()
				_check(app._apply_live_4d_view_action(id) if dimension == 4 else app._camera_rig.apply_outer_view_action(id), "%s must have a %s view" % [label, id])
				_check(_shown_elevation(app) > heights[id], "%s %s must look down on the board, not %.1f°" % [label, id, _shown_elevation(app)])
		if not explore:
			app._set_play_tilt_locked(true)
			_check_play_limits(app)
			app._set_play_tilt_locked(false)
	_check_invert(app)
	scene.queue_free()
	await tree.process_frame
	return _failures


# Under Tilt Lock, Play 4D's limits stay where they were; only the key that reaches each changed.
func _check_play_limits(app) -> void:
	for command in ["look_pitch_up", "look_pitch_down"]:
		app._reset_view()
		for press in 60: app._execute_view_command(command)
		var limit := Orientation.NORMAL_GAMEPLAY_MIN_PITCH_RAD if command == "look_pitch_up" else Orientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD
		_check(is_equal_approx(app._live_4d_local_orientation.local_pitch, limit), "Play 4D %s must stop at its limit" % command)


func _check_invert(app) -> void:
	var opening := _elevation(app, [])
	app._camera_rig.set_presentation_preferences(1.0, true)
	_check(_elevation(app, ["look_pitch_up"]) < opening, "Invert Y must still reverse I in 4D")
	_check(_elevation(app, ["quarter_pitch_up"]) < 0.0, "Invert Y must still reverse Alt+I in 4D")
	_check(_dragged_elevation(app, -20.0) < opening, "Invert Y must still reverse dragging in 4D")
	app._camera_rig.set_presentation_preferences(1.0, false)


func _check_sideways(app, dimension: int, explore: bool, label: String) -> void:
	var turns := {"look_yaw_left": -1.0, "look_yaw_right": 1.0}
	if explore:
		turns.merge({"quarter_yaw_left": -1.0, "quarter_yaw_right": 1.0})
	for command in turns:
		app._reset_view()
		var before := _floor_corners(app, dimension)
		_check(app._execute_view_command(command), "%s must have %s" % [label, command])
		_check(_front_travel(before, _floor_corners(app, dimension)) * turns[command] > 0.0, "%s %s must turn the front %s" % [label, command, "left" if turns[command] < 0.0 else "right"])
	for pixels in [-5.0, 5.0]:
		app._reset_view()
		var before := _floor_corners(app, dimension)
		_drag(app, Vector2(pixels, 0.0))
		_check(_front_travel(before, _floor_corners(app, dimension)) * pixels > 0.0, "%s the front must follow a sideways drag" % label)


# All the way round both ways, D still goes right on screen and W away.
func _check_key_screen_directions(app, dimension: int, label: String) -> void:
	for command in ["look_yaw_left", "look_yaw_right"]:
		app._reset_view()
		for press in 72:
			app._execute_view_command(command)
			app._camera_rig._snap_orientation_to_targets()
			var mapping = app._control_frame_mapping(dimension)
			var right: Vector3 = app._shown_board_step(mapping.translation_command("move_x_pos", "relative"))
			var away: Vector3 = app._shown_board_step(mapping.translation_command("move_z_neg", "relative"))
			_check(right.x > 0.0 and away.z < 0.0, "%s %s press %d: D moves %s, W moves %s" % [label, command, press + 1, right, away])


# Camera-space offsets of one slice's floor corners from their centre.
func _floor_corners(app, dimension: int) -> Array:
	app._camera_rig._snap_orientation_to_targets()
	var shape: Array = app._current_snapshot.board_shape
	var corners: Array = []
	var centre := Vector3.ZERO
	for x in [0, shape[0] - 1]:
		for z in [0, shape[2] - 1]:
			var cell: Array = [x, shape[1] - 1, z] + ([0] if dimension == 4 else [])
			corners.append(app._camera_rig.camera_space_point(app._renderer.cell_global_position(cell)))
			centre += corners[-1] / 4.0
	return corners.map(func(corner): return corner - centre)


# How far right the corner nearest the viewer went.
func _front_travel(before: Array, after: Array) -> float:
	var front := 0
	for index in before.size():
		if before[index].z > before[front].z:
			front = index
	return after[front].x - before[front].x


func _drag(app, pixels: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = pixels
	app._mouse_orbiting = true
	app._handle_camera_input(motion)
	app._mouse_orbiting = false


func _dragged_elevation(app, pixels: float) -> float:
	app._reset_view()
	_drag(app, Vector2(0.0, pixels))
	return _shown_elevation(app)


func _elevation(app, commands: Array) -> float:
	app._reset_view()
	for command in commands:
		_check(app._execute_view_command(command), "%s must be a view command" % command)
	return _shown_elevation(app)


# Degrees above the board: its down direction leads away from a viewer above it.
func _shown_elevation(app) -> float:
	app._camera_rig._snap_orientation_to_targets()
	return rad_to_deg(asin(clampf(-app._shown_board_step("move_y_pos").z, -1.0, 1.0)))


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Tilt direction: " + message)
