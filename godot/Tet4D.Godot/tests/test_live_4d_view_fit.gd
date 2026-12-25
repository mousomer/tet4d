extends RefCounted

# Turning the slices must never push one, or its label, out of view, and every
# label must stay just under its own slice (owner report, rechecked 2026-12-25:
# one slice-axis turn and one tilt cut a slice off the edge). Measured on the
# drawn corners and label text, not on the boxes the fit itself uses.

const SHAPES := [[5, 10, 4, 4], [5, 10, 4, 7]]
const BASIS_TURNS := [["", 0], ["xw", 1], ["zw", 1], ["zw", -1]]
const PITCHES := [0.0, 40.0, 90.0, 150.0, -40.0, -90.0]
const YAWS := [0.0, 50.0]
const EDGE_TOLERANCE := 1.0
# World units between a slice's lowest drawn corner and the label's middle.
const LABEL_REACH := 1.5

var failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 5:
		await tree.process_frame
	for shape in SHAPES:
		var setup: Dictionary = app._hud.configured_live_setup("live_4d")
		setup["board_shape"] = shape
		setup["topology_profile"]["dimensions"] = shape
		if not app._start_configured_live_game(setup):
			failures.append("4D game %s should start" % [shape])
			continue
		for frame in 5:
			await tree.process_frame
		app._reset_view()
		var opening_scale: Vector3 = app._renderer.scale
		for turn in BASIS_TURNS:
			if turn[1] != 0:
				app._apply_live_4d_basis_turn(turn[0], turn[1])
				_settle(app)
				_check_view(app, "%s after %s%+d" % [shape, turn[0], turn[1]])
			for yaw in YAWS:
				for pitch in PITCHES:
					app._set_live_4d_local_orientation(deg_to_rad(yaw), deg_to_rad(pitch))
					_settle(app)
					_check_view(app, "%s turned %s, yaw %d, tilt %d" % [shape, turn[0], yaw, pitch])
			app._set_live_4d_local_orientation(0.0, 0.0)
		app._reset_view()
		_settle(app)
		if not app._renderer.scale.is_equal_approx(opening_scale):
			failures.append("%s: Reset View should bring back the opening size" % [shape])
		_check_fit_while_turned(app, shape)
	scene.queue_free()
	await tree.process_frame
	return failures


# Fitting a turned view and then turning back is a different path: the camera
# now holds an area measured around other slices.
func _check_fit_while_turned(app, shape: Array) -> void:
	app._apply_live_4d_basis_turn("xw", 1)
	app._fit_view()
	_settle(app)
	_check_view(app, "%s fitted while turned" % [shape])
	app._apply_live_4d_basis_turn("xw", -1)
	_settle(app)
	_check_view(app, "%s turned back after a fit" % [shape])


func _settle(app) -> void:
	app._renderer._process(1.0)
	app._renderer._grid._process(0.0)


func _check_view(app, situation: String) -> void:
	var camera: Camera3D = app._camera_rig._camera
	var view: Vector2 = camera.get_viewport().get_visible_rect().size
	var points_per_unit: float = view.y / camera.size
	var projection = app._renderer._presentation.projection
	var labels: Array = app._renderer._grid._slice_labels
	if labels.size() != projection.rendered_layer_count():
		failures.append("%s: every slice needs a label" % situation)
	for label in labels:
		var layer := int(label.get_meta("presentation_layer"))
		var slice := Rect2()
		for index in 8:
			var point := camera.unproject_position(app._renderer.to_global(projection.slice_corners(layer)[index]))
			slice = Rect2(point, Vector2.ZERO) if index == 0 else slice.expand(point)
		var font: Font = label.font if label.font != null else ThemeDB.fallback_font
		var text_size := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
		var drawn: Vector2 = Vector2(text_size.x, font.get_ascent(label.font_size)) * label.pixel_size * app._renderer.scale.x * points_per_unit
		var middle := camera.unproject_position(label.global_position)
		var visible := Rect2(Vector2.ZERO, view).grow(EDGE_TOLERANCE)
		if not visible.encloses(slice):
			failures.append("%s: %s is cut off (%s in %s)" % [situation, label.text, slice, view])
		if not visible.encloses(Rect2(middle - drawn * 0.5, drawn)):
			failures.append("%s: the label %s is cut off" % [situation, label.text])
		if middle.y < slice.end.y or middle.y - slice.end.y > LABEL_REACH * points_per_unit or absf(middle.x - slice.get_center().x) > 1.0:
			failures.append("%s: the label %s should hang just below its slice" % [situation, label.text])
