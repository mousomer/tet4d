extends RefCounted

const CameraRigScript = preload("res://scripts/rendering/camera_rig.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")
const ControlFrameMappingScript = preload("res://scripts/presentation/control_frame_mapping.gd")
const SliceBasis4DScript = preload("res://scripts/presentation/slice_basis_4d.gd")
const SliceLocalOrientationScript = preload("res://scripts/presentation/slice_local_orientation.gd")
const TraceCoordinateMapperScript = preload("res://scripts/rendering/trace_coordinate_mapper.gd")

const LIVE_4D_DIMENSIONS := [5, 7, 3, 2]
const LIVE_4D_INTERIOR_POINT := [2, 3, 1, 0]
const SCREEN_RIGHT_TOLERANCE_PX := 0.5
const AWAY_DEPTH_TOLERANCE := 0.0001
const ANALYTICAL_DEPTH_TOLERANCE := 0.000005
const REJECTED_COUNTEREXAMPLE_AWAY_DEPTH := -0.1826245
const EXPECTED_SAFE_PITCH_MIN_DEG := -42.479647
const EXPECTED_SAFE_PITCH_MAX_DEG := 86.240113


func run() -> Array:
	var failures: Array = []
	if CameraRigScript.LIVE_3D_FIT_MARGIN < 1.04 or CameraRigScript.LIVE_3D_FIT_MARGIN > 1.2:
		failures.append("live 3D entry fit must cover board + spawn rows with only modest clearance")
	# Live 2D fits board + spawn rows explicitly, so its margin is clearance only;
	# the old 1.32 floor kept the 2D board a quarter smaller than it needs to be.
	if CameraRigScript.LIVE_2D_FIT_MARGIN < 1.02 or CameraRigScript.LIVE_2D_FIT_MARGIN > 1.12 or CameraRigScript.LIVE_2D_SPAWN_HEADROOM_ROWS < 1.0:
		failures.append("live 2D entry fit must cover the spawn rows with only modest clearance")
	if CameraRigScript.LIVE_4D_FIT_MARGIN < 1.04 or CameraRigScript.LIVE_4D_FIT_MARGIN > 1.10:
		failures.append("live 4D entry fit must add only modest clearance beyond required padded bounds")
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return ["camera rig test requires SceneTree"]
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var world_root := Node3D.new()
	viewport.add_child(world_root)
	var presentation_root := Node3D.new()
	presentation_root.name = "Live4DPresentationRoot"
	world_root.add_child(presentation_root)
	var rig := CameraRigScript.new()
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	rig.add_child(camera)
	world_root.add_child(rig)
	rig.set_world_presentation_root(presentation_root)
	await tree.process_frame

	rig.fit_current_bounds({"ok": true, "min": Vector3(-2.0, -2.5, -1.5), "max": Vector3(8.0, 2.5, 1.5)}, 1.14)
	_assert_vector(failures, rig._current_focus, Vector3(3.0, 0.0, 0.0), "fit snaps current focus")
	_assert_float(failures, rig._current_yaw, CameraRigScript.PYTHON_DISPLAY_YAW_RAD, "fit uses Python display yaw")
	_assert_float(failures, rig._current_pitch, CameraRigScript.PYTHON_DISPLAY_PITCH_RAD, "fit uses Python display pitch")
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		failures.append("camera should use orthographic projection")
	if camera.size <= 5.0 or camera.size >= 10.5:
		failures.append("camera fit should use projected bounds with margin, got size %.3f" % camera.size)
	if bool(rig.presentation_snapshot().get("horizontal_reflection_active", false)) or presentation_root.transform != Transform3D.IDENTITY:
		failures.append("generic replay fit must leave the world presentation unreflected")
	_assert_fit_finishes_pending_orbit(failures, rig, camera)

	rig.establish_outer_view(CameraRigScript.LIVE_3D_DISPLAY_YAW_RAD, CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD, 0.0, false)
	rig.fit_current_bounds(
		{"ok": true, "min": Vector3(-2.0, -2.5, -1.5), "max": Vector3(8.0, 2.5, 1.5)},
		1.2
	)
	_assert_float(failures, rig._current_yaw, CameraRigScript.LIVE_3D_DISPLAY_YAW_RAD, "live 3D fit uses canonical yaw")
	_assert_float(failures, rig._current_pitch, CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD, "live 3D fit uses above-board pitch")
	if rig._current_pitch <= 0.0:
		failures.append("live 3D canonical pitch should be above the board, got %.4f" % rig._current_pitch)
	if camera.global_position.y <= rig._current_focus.y:
		failures.append("live 3D camera should sit above the fit focus")
	var status := rig.view_status_text()
	if status.find("Iso") != -1 or status.find("Custom") != -1:
		failures.append("live 3D view status must not claim persistent action identity")
	if status.find("above") == -1 or status.find("fit OK") == -1 or status.find("ortho") == -1 or not status.begins_with("View:"):
		failures.append("live 3D camera status should show orthographic above-board fit state: %s" % status)
	_assert_live_2d_3d_relative_projection(failures, rig)

	rig.establish_outer_view(CameraRigScript.LIVE_4D_DISPLAY_YAW_RAD, CameraRigScript.LIVE_4D_DISPLAY_PITCH_RAD, 0.0, true)
	rig.fit_current_bounds(
		{"ok": true, "min": Vector3(-2.5, -5.0, -2.0), "max": Vector3(23.5, 6.72, 2.0)},
		1.34
	)
	_assert_float(failures, rig._current_yaw, CameraRigScript.LIVE_4D_DISPLAY_YAW_RAD, "live 4D fit uses W-slice yaw")
	_assert_float(failures, rig._current_pitch, CameraRigScript.LIVE_4D_DISPLAY_PITCH_RAD, "live 4D fit uses W-slice pitch")
	if camera.size <= 20.0:
		failures.append("live 4D camera fit should frame the full W-slice layout, got size %.3f" % camera.size)
	if not bool(rig.presentation_snapshot().get("horizontal_reflection_active", false)):
		failures.append("live 4D fixed far-side mount should activate the rendered-world reflection")
	if camera.scale != Vector3.ONE:
		failures.append("Camera3D scale must remain identity; reflection belongs to the rendered-world V path")
	if presentation_root.transform.basis.determinant() >= 0.0:
		failures.append("Live-4D presentation root must carry an actual orientation-reversing world transform")
	_assert_reflected_fit_enclosure(failures, rig, presentation_root, {"min": Vector3(-2.5, -5.0, -2.0), "max": Vector3(23.5, 6.72, 2.0)})
	_assert_rejected_pitch_only_counterexample(failures, rig, presentation_root)
	_assert_live_4d_fitted_view_contract(failures, rig, presentation_root)
	_assert_live_4d_signed_correspondence(failures, rig, presentation_root)
	_assert_shared_orbit_input_contract(failures)
	_assert_live_4d_screen_level_slice_rows(failures, rig, presentation_root)
	status = rig.view_status_text()
	if status.find("Iso") != -1 or status.find("Custom") != -1 or status.find("size") == -1 or status.find("zoom") == -1:
		failures.append("live 4D view status should expose framing diagnostics without action identity: %s" % status)
	var fitted_size := camera.size
	rig.zoom(-1.0)
	if camera.size >= fitted_size:
		failures.append("live 4D zoom in should reduce orthographic size, got %.3f from %.3f" % [camera.size, fitted_size])
	if rig.view_status_text().find("manual") == -1 or rig.view_status_text().find("zoom") == -1:
		failures.append("live 4D zoom should mark manual view and expose zoom status")
	var zoomed_in_size := camera.size
	rig.zoom(1.0)
	if camera.size <= zoomed_in_size:
		failures.append("live 4D zoom out should increase orthographic size, got %.3f from %.3f" % [camera.size, zoomed_in_size])
	var yaw_before := rig._current_yaw
	rig.nudge_yaw(CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD)
	if rig._current_yaw <= yaw_before:
		failures.append("generic camera yaw nudge should remain available for non-Live/free inspection")
	if rig.view_status_text().find("manual") == -1:
		failures.append("live 4D camera nudge should mark the view as manual")
	var roll_before := rig._current_roll
	rig.nudge_roll(CameraRigScript.LIVE_4D_CAMERA_ROLL_STEP_RAD)
	if rig._current_roll <= roll_before:
		failures.append("generic camera roll nudge should remain available for free inspection")
	if rig.view_status_text().find("roll") == -1:
		failures.append("live 4D camera status should expose roll diagnostics")
	_assert_pan_and_framing_reflection_contract(failures, rig, presentation_root)
	var orientation_before_fit := rig.presentation_snapshot()
	rig.fit_current_bounds(
		{"ok": true, "min": Vector3(-2.5, -5.0, -2.0), "max": Vector3(23.5, 6.72, 2.0)},
		1.34
	)
	if not is_equal_approx(float(rig.presentation_snapshot().get("zoom_multiplier", 0.0)), 1.0):
		failures.append("live 4D Fit View should restore neutral fitted zoom")
	for key in ["current_yaw", "current_pitch", "current_roll", "projection", "horizontal_reflection_active"]:
		if rig.presentation_snapshot().get(key) != orientation_before_fit.get(key):
			failures.append("live 4D Fit View must preserve %s" % key)
	if rig.view_status_text().find("fit OK") == -1:
		failures.append("live 4D Fit View should restore fitted state")
	var focus_before: Vector3 = rig._target_focus
	rig.pan_focus(Vector3.DOWN * CameraRigScript.LIVE_4D_MATRIX_SCROLL_STEP)
	if rig._target_focus == focus_before or rig.view_status_text().find("matrix scroll") == -1:
		failures.append("4D matrix scrolling should pan presentation focus and report its view state")
	var yaw_before_preset := rig._current_yaw
	if not rig.apply_outer_view_action(CameraPresetScript.BACK):
		failures.append("generic Back view action should be accepted")
	elif absf(rig._current_yaw - PI) > 0.001:
		failures.append("generic Back view action should establish reusable non-Live outer yaw")
	if bool(rig.presentation_snapshot().get("horizontal_reflection_active", false)) or presentation_root.transform != Transform3D.IDENTITY:
		failures.append("generic camera presets must not retain Live-4D presentation reflection")
	if rig.apply_outer_view_action("unknown"):
		failures.append("unknown view action should be rejected")
	if absf(yaw_before_preset - rig._current_yaw) < 0.001:
		failures.append("Back camera preset should be meaningfully distinct from the fitted view")
	rig.set_presentation_preferences(1.5, true, 0.0)
	rig.establish_outer_view(CameraRigScript.LIVE_4D_DISPLAY_YAW_RAD, CameraRigScript.LIVE_4D_DISPLAY_PITCH_RAD, 0.0, true)
	rig.fit_current_bounds(
		{"ok": true, "min": Vector3(-2.5, -5.0, -2.0), "max": Vector3(23.5, 6.72, 2.0)},
		1.34
	)
	rig.pan_focus(Vector3(2.0, -1.0, 0.0))
	rig.zoom(-1.0)
	rig.nudge_roll(0.25)
	rig.clear_presentation_state()
	var cleared := rig.presentation_snapshot()
	if bool(cleared.get("horizontal_reflection_active", true)) or presentation_root.transform != Transform3D.IDENTITY:
		failures.append("presentation teardown must remove reflection authority immediately")
	if cleared.get("target_focus") != Vector3.ZERO or not is_equal_approx(float(cleared.get("zoom_multiplier", 0.0)), 1.0) or not is_equal_approx(float(cleared.get("target_roll", 1.0)), 0.0):
		failures.append("presentation teardown must clear focus, zoom, and roll state")
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL or not is_equal_approx(camera.size, CameraRigScript.DEFAULT_ORTHOGRAPHIC_SIZE):
		failures.append("presentation teardown must restore the canonical orthographic projection")
	if not is_equal_approx(float(cleared.get("sensitivity_factor", 0.0)), 1.5) or not bool(cleared.get("invert_y", false)) or not is_equal_approx(float(cleared.get("interpolation_scale", 1.0)), 0.0):
		failures.append("presentation teardown must preserve camera and reduced-motion preferences")
	_assert_state_ownership_seams(failures, rig, camera)
	_assert_retired_identity_machinery(failures)
	_assert_orientation_gizmo_visible_axes_only(failures, rig)

	viewport.queue_free()
	await tree.process_frame
	return failures


func _assert_fit_finishes_pending_orbit(failures: Array, rig, camera: Camera3D) -> void:
	# Use actual projected cuboid corners after the easing period, independently
	# of the fit's cached span. A transient-pose-only repair cannot pass this.
	rig.establish_outer_view(0.0, 0.0, 0.0, false)
	rig.set_presentation_preferences(1.0, false, 1.0)
	rig.orbit(Vector2(-120.0, 40.0))
	var requested: Dictionary = rig.presentation_snapshot()
	if is_equal_approx(float(requested["current_yaw"]), float(requested["target_yaw"])):
		failures.append("Fit regression requires an unsettled pointer orbit")
	var presented_yaws: Array = []
	var observe := func() -> void: presented_yaws.append(rig.presentation_snapshot()["current_yaw"])
	rig.presented_orientation_changed.connect(observe)
	rig.set_fit_horizontal_anchor(1.0)
	var low := Vector3(-2, -6, -8)
	var high := Vector3(2, 6, 8)
	rig.fit_current_bounds({"ok": true, "min": low, "max": high}, 1.04)
	var fitted: Dictionary = rig.presentation_snapshot()
	for axis in ["yaw", "pitch", "roll"]:
		_assert_float(failures, float(fitted["current_" + axis]), float(requested["target_" + axis]), "Fit finishes pending " + axis)
		_assert_float(failures, float(fitted["target_" + axis]), float(requested["target_" + axis]), "Fit keeps requested " + axis)
	if presented_yaws.is_empty():
		failures.append("Fit must notify relative-control consumers when it finishes an orbit")
	var fitted_size := camera.size
	# Explicit engine callback advancement is deterministic and uses no sleep.
	rig._process(10.0)
	_assert_float(failures, camera.size, fitted_size, "Fit size remains stable after easing")
	var settled: Dictionary = rig.presentation_snapshot()
	for axis in ["yaw", "pitch", "roll"]:
		_assert_float(failures, float(settled["current_" + axis]), float(requested["target_" + axis]), "Fitted pose remains settled for " + axis)
	var region := Rect2(Vector2.ZERO, camera.get_viewport().get_visible_rect().size).grow(0.5)
	for x in [low.x, high.x]:
		for y in [low.y, high.y]:
			for z in [low.z, high.z]:
				var corner := Vector3(x, y, z)
				if not region.has_point(camera.unproject_position(corner)):
					failures.append("Fit clips cuboid corner after easing: %s" % corner)
	rig.presented_orientation_changed.disconnect(observe)
	rig.set_fit_horizontal_anchor(0.0)


func _assert_shared_orbit_input_contract(failures: Array) -> void:
	var camera_delta := CameraRigScript.camera_orbit_delta(Vector2(12.0, -7.0), 0.01, 1.5, false)
	_assert_vector2(failures, camera_delta, Vector2(-0.18, 0.105), "shared camera pointer delta")
	var local_delta := CameraRigScript.passive_local_orientation_delta_for_camera_orbit(camera_delta)
	_assert_vector2(failures, local_delta, Vector2(-0.18, -0.105), "passive Live-4D pointer adapter")
	var inverted_delta := CameraRigScript.camera_orbit_delta(Vector2(12.0, -7.0), 0.01, 1.5, true)
	if not is_equal_approx(inverted_delta.x, camera_delta.x) or not is_equal_approx(inverted_delta.y, -camera_delta.y):
		failures.append("invert-Y must reverse only the canonical camera vertical pointer delta")
	if not is_equal_approx(CameraRigScript.passive_local_yaw_delta_for_camera_yaw(0.25), 0.25):
		failures.append("Live-4D keyboard yaw must adapt the shared camera direction exactly once")


func _assert_live_4d_screen_level_slice_rows(failures: Array, rig, presentation_root: Node3D) -> void:
	var mapper := TraceCoordinateMapperScript.new()
	mapper.configure(
		[8, 16, 5, 6],
		SliceBasis4DScript.identity(),
		1.0,
		CameraRigScript.live_4d_screen_row_y_per_world_x()
	)
	if mapper.layer_layout.columns < 2:
		failures.append("six Live-4D slices must exercise adjacent same-row anchors, got %dx%d" % [mapper.layer_layout.columns, mapper.layer_layout.rows])
		return
	var left_anchor := mapper.slice_anchor(0)
	var right_anchor := mapper.slice_anchor(1)
	if is_equal_approx(left_anchor.y, right_anchor.y):
		failures.append("oblique Live-4D row compensation must not leave same-row anchors world-Y aligned")
		return
	var left_screen: Vector2 = rig.project_world_point(presentation_root.to_global(left_anchor))
	var right_screen: Vector2 = rig.project_world_point(presentation_root.to_global(right_anchor))
	if absf(left_screen.y - right_screen.y) > SCREEN_RIGHT_TOLERANCE_PX:
		failures.append("same-row Live-4D slices must be level in the fitted screen plane")


func _assert_rejected_pitch_only_counterexample(failures: Array, rig, presentation_root: Node3D) -> void:
	var basis = SliceBasis4DScript.identity()
	var mapper = TraceCoordinateMapperScript.new()
	mapper.configure(LIVE_4D_DIMENSIONS, basis)
	var yaw := deg_to_rad(46.0)
	var pitch := deg_to_rad(-60.0)
	var mapping = ControlFrameMappingScript.for_4d(basis, yaw)
	if mapping.yaw_quarter_turn != 1:
		failures.append("46-degree defect reproduction must resolve Forward through q=1")
		return
	var orientation = SliceLocalOrientationScript.new(yaw, pitch)
	var command: String = mapping.translation_command("move_z_neg", "relative")
	var displayed_points := _mapped_displayed_points(mapper, orientation, command)
	var origin_world: Vector3 = presentation_root.to_global(displayed_points[0])
	var destination_world: Vector3 = presentation_root.to_global(displayed_points[1])
	var origin_view: Vector3 = rig.camera_space_point(origin_world)
	var destination_view: Vector3 = rig.camera_space_point(destination_world)
	var away_depth := (origin_view.z - destination_view.z) / origin_world.distance_to(destination_world)
	if away_depth >= -0.000001:
		failures.append(
			"rejected pitch-only policy counterexample must have negative away depth: "
			+ "theta=46deg q=1 pitch=-60deg away_depth=%.9f" % away_depth
		)
	var analytical_depth := CameraRigScript.live_4d_semantic_forward_away_depth(yaw, pitch)
	if absf(away_depth - analytical_depth) > ANALYTICAL_DEPTH_TOLERANCE:
		failures.append(
			"counterexample production depth %.9f must match residual-yaw helper %.9f"
			% [away_depth, analytical_depth]
		)
	if absf(away_depth - REJECTED_COUNTEREXAMPLE_AWAY_DEPTH) > ANALYTICAL_DEPTH_TOLERANCE:
		failures.append(
			"counterexample corrected production depth %.9f must retain expected %.7f"
			% [away_depth, REJECTED_COUNTEREXAMPLE_AWAY_DEPTH]
		)


func _assert_live_4d_fitted_view_contract(failures: Array, rig, presentation_root: Node3D) -> void:
	var focus_view: Vector3 = rig._camera.to_local(rig._current_focus)
	if focus_view.z >= 0.0:
		failures.append("actual fitted Live 4D collection must remain in front of the camera")
	var representative_origin := presentation_root.to_global(Vector3(3.0, 0.0, 0.0))
	var representative_right := presentation_root.to_global(Vector3(4.0, 0.0, 0.0))
	if rig.is_world_point_behind(representative_origin) or rig.is_world_point_behind(representative_right):
		failures.append("screen-right projection probes must be in front of the fitted camera")
	else:
		var origin_screen: Vector2 = rig.project_world_point(representative_origin)
		var right_screen: Vector2 = rig.project_world_point(representative_right)
		if right_screen.x - origin_screen.x <= SCREEN_RIGHT_TOLERANCE_PX:
			failures.append("actual fitted Camera3D projection must place reflected board-frame +X screen-right")
	var safe_domain := CameraRigScript.live_4d_all_yaw_safe_pitch_domain()
	var product_min := SliceLocalOrientationScript.NORMAL_GAMEPLAY_MIN_PITCH_RAD
	var product_max := SliceLocalOrientationScript.NORMAL_GAMEPLAY_MAX_PITCH_RAD
	if absf(rad_to_deg(safe_domain.x) - EXPECTED_SAFE_PITCH_MIN_DEG) > 0.0005 or absf(rad_to_deg(safe_domain.y) - EXPECTED_SAFE_PITCH_MAX_DEG) > 0.0005:
		failures.append("corrected production camera must retain the derived strict pitch interval, got %s" % safe_domain)
	if product_min <= safe_domain.x or product_max >= safe_domain.y:
		failures.append("normal gameplay pitch range must remain strictly inside all-yaw fitted-view boundaries %s" % safe_domain)
	for pitch_case in [
		0.0,
		product_min,
		product_max,
		PI / 6.0,
		-PI / 6.0,
	]:
		if CameraRigScript.live_4d_worst_case_semantic_forward_away_depth(pitch_case) <= 0.0:
			failures.append("all-yaw fitted-view away depth must stay positive at pitch %.3f" % pitch_case)
	var epsilon := deg_to_rad(0.1)
	if CameraRigScript.live_4d_worst_case_semantic_forward_away_depth(safe_domain.x + epsilon) <= 0.0:
		failures.append("pitch immediately inside the all-yaw lower boundary should retain away depth")
	if CameraRigScript.live_4d_worst_case_semantic_forward_away_depth(safe_domain.x - epsilon) >= 0.0:
		failures.append("pitch immediately outside the all-yaw lower boundary should invert away depth")
	if CameraRigScript.live_4d_worst_case_semantic_forward_away_depth(safe_domain.y - epsilon) <= 0.0:
		failures.append("pitch immediately inside the all-yaw upper boundary should retain away depth")
	if CameraRigScript.live_4d_worst_case_semantic_forward_away_depth(safe_domain.y + epsilon) >= 0.0:
		failures.append("pitch immediately outside the all-yaw upper boundary should invert away depth")
	if rad_to_deg(product_min - safe_domain.x) < 2.4:
		failures.append("selected lower pitch policy must retain its documented non-trivial angular margin")


func _assert_live_4d_signed_correspondence(failures: Array, rig, presentation_root: Node3D) -> void:
	var yaw_cases := [
		{"degrees": 0.0, "turn": 0},
		{"degrees": 44.0, "turn": 0},
		{"degrees": 45.0, "turn": 0},
		{"degrees": 46.0, "turn": 1},
		{"degrees": 90.0, "turn": 1},
		{"degrees": 134.0, "turn": 1},
		{"degrees": 135.0, "turn": 2},
		{"degrees": 136.0, "turn": 2},
		{"degrees": 180.0, "turn": 2},
		{"degrees": -44.0, "turn": 0},
		{"degrees": -45.0, "turn": 0},
		{"degrees": -46.0, "turn": 3},
		{"degrees": -90.0, "turn": 3},
		{"degrees": -134.0, "turn": 3},
		{"degrees": -135.0, "turn": 2},
		{"degrees": -136.0, "turn": 2},
	]
	var pitch_cases := [
		SliceLocalOrientationScript.NORMAL_GAMEPLAY_MIN_PITCH_RAD,
		SliceLocalOrientationScript.NORMAL_GAMEPLAY_MAX_PITCH_RAD,
		0.0,
		deg_to_rad(-20.0),
		deg_to_rad(30.0),
	]
	for basis in [
		SliceBasis4DScript.identity(),
		SliceBasis4DScript.from_slots([-3, 2, 1, 4]),
	]:
		var mapper = TraceCoordinateMapperScript.new()
		mapper.configure(LIVE_4D_DIMENSIONS, basis)
		for yaw_case in yaw_cases:
			var yaw := deg_to_rad(float(yaw_case["degrees"]))
			var mapping = ControlFrameMappingScript.for_4d(basis, yaw)
			if mapping.yaw_quarter_turn != int(yaw_case["turn"]):
				failures.append("yaw %.0f must retain ties-to-even q=%d" % [yaw_case["degrees"], yaw_case["turn"]])
			for pitch in pitch_cases:
				var orientation = SliceLocalOrientationScript.new(yaw, pitch)
				var right_points := _mapped_displayed_points(
					mapper,
					orientation,
					mapping.translation_command("move_x_pos", "relative")
				)
				var forward_points := _mapped_displayed_points(
					mapper,
					orientation,
					mapping.translation_command("move_z_neg", "relative")
				)
				var right_origin_world: Vector3 = presentation_root.to_global(right_points[0])
				var right_destination_world: Vector3 = presentation_root.to_global(right_points[1])
				var forward_origin_world: Vector3 = presentation_root.to_global(forward_points[0])
				var forward_destination_world: Vector3 = presentation_root.to_global(forward_points[1])
				var label := "signed B %s yaw %.0f pitch %.0f" % [basis.key(), yaw_case["degrees"], rad_to_deg(pitch)]
				if rig.is_world_point_behind(right_origin_world) or rig.is_world_point_behind(right_destination_world):
					failures.append("%s Right projection points must be in front of Camera3D" % label)
				else:
					var right_origin_screen: Vector2 = rig.project_world_point(right_origin_world)
					var right_destination_screen: Vector2 = rig.project_world_point(right_destination_world)
					if right_destination_screen.x - right_origin_screen.x <= SCREEN_RIGHT_TOLERANCE_PX:
						failures.append("%s Right must increase actual Camera3D screen X" % label)
				var forward_origin_view: Vector3 = rig.camera_space_point(forward_origin_world)
				var forward_destination_view: Vector3 = rig.camera_space_point(forward_destination_world)
				var forward_distance := forward_origin_world.distance_to(forward_destination_world)
				var away_depth := (forward_origin_view.z - forward_destination_view.z) / forward_distance
				if away_depth <= AWAY_DEPTH_TOLERANCE:
					failures.append("%s Forward must remain strictly receding in actual fitted view" % label)
				var analytical_depth := CameraRigScript.live_4d_semantic_forward_away_depth(yaw, pitch)
				if absf(away_depth - analytical_depth) > ANALYTICAL_DEPTH_TOLERANCE:
					failures.append("%s production away depth %.9f must match residual-yaw helper %.9f" % [label, away_depth, analytical_depth])


func _assert_live_2d_3d_relative_projection(failures: Array, rig) -> void:
	var focus: Vector3 = rig._current_focus
	for yaw in [0.0, deg_to_rad(100.0), PI, deg_to_rad(-100.0)]:
		rig.establish_outer_view(yaw, 0.0, 0.0, false)
		var mapping_2d = ControlFrameMappingScript.for_2d(rig.control_frame_yaw())
		rig.set_control_frame_mapping(mapping_2d.effective_translation_snapshot("relative"))
		var orientation_2d: Dictionary = rig.orientation_indicator_snapshot()
		if orientation_2d.get("axes", {}).get("depth", {}).get("available", true):
			failures.append("2D orientation state must mark its unavailable depth axis without constructing a zero-vector arrow")
		var right_command_2d: String = mapping_2d.translation_command("move_right", "relative")
		var right_delta_2d := Vector3.RIGHT if right_command_2d == "move_right" else Vector3.LEFT
		var origin_screen_2d: Vector2 = rig.project_world_point(focus)
		var destination_screen_2d: Vector2 = rig.project_world_point(focus + right_delta_2d)
		if destination_screen_2d.x - origin_screen_2d.x <= SCREEN_RIGHT_TOLERANCE_PX:
			failures.append("2D Relative Right must increase actual screen X at yaw %.0f" % rad_to_deg(yaw))
		if mapping_2d.translation_command("move_right", "absolute") != "move_right":
			failures.append("2D Absolute Right must remain canonical at yaw %.0f" % rad_to_deg(yaw))
	for yaw in [0.0, PI * 0.5, PI, -PI * 0.5]:
		for pitch in [0.0, CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD, deg_to_rad(60.0)]:
			rig.establish_outer_view(yaw, pitch, 0.0, false)
			var mapping_3d = ControlFrameMappingScript.for_3d(rig.control_frame_yaw())
			var effective: Dictionary = mapping_3d.effective_translation_snapshot("relative")
			var commands: Dictionary = effective.get("translation_commands", {})
			var right_command := str(commands.get("right", ""))
			var forward_command := str(commands.get("forward", ""))
			var right_delta := _canonical_world_delta(right_command)
			var forward_delta := _canonical_world_delta(forward_command)
			var origin_screen: Vector2 = rig.project_world_point(focus)
			var right_screen: Vector2 = rig.project_world_point(focus + right_delta)
			if right_screen.x - origin_screen.x <= SCREEN_RIGHT_TOLERANCE_PX:
				failures.append("3D Relative Right must increase actual screen X at yaw %.0f pitch %.0f" % [rad_to_deg(yaw), rad_to_deg(pitch)])
			var forward_origin_view: Vector3 = rig.camera_space_point(focus)
			var forward_destination_view: Vector3 = rig.camera_space_point(focus + forward_delta)
			if forward_origin_view.z - forward_destination_view.z <= AWAY_DEPTH_TOLERANCE:
				failures.append("3D Relative Forward must recede at yaw %.0f pitch %.0f" % [rad_to_deg(yaw), rad_to_deg(pitch)])
			rig.set_control_frame_mapping(effective)
			var gizmo := rig.get_node_or_null("OrientationGizmo") as Node3D
			var horizontal_arrow: MeshInstance3D = gizmo.get_node_or_null("HorizontalArrow") as MeshInstance3D if gizmo != null else null
			var depth_arrow: MeshInstance3D = gizmo.get_node_or_null("DepthArrow") as MeshInstance3D if gizmo != null else null
			if horizontal_arrow == null or horizontal_arrow.position.normalized().distance_to(right_delta) > 0.001 or str(horizontal_arrow.get_meta("signed_axis", "")) != str(effective.get("horizontal_axis", "")):
				failures.append("3D horizontal gizmo must share the effective Right mapping at yaw %.0f" % rad_to_deg(yaw))
			if depth_arrow == null or depth_arrow.position.normalized().distance_to(forward_delta) > 0.001 or str(depth_arrow.get_meta("signed_axis", "")) != str(effective.get("depth_axis", "")):
				failures.append("3D depth gizmo must share the effective Forward mapping at yaw %.0f" % rad_to_deg(yaw))
	var current_yaw_before: float = rig._current_yaw
	var target_yaw_before: float = rig._target_yaw
	rig._current_yaw = 0.0
	rig._target_yaw = PI
	if not is_equal_approx(rig.control_frame_yaw(), 0.0):
		failures.append("control-frame resolution must consume rendered current yaw during interpolation")
	rig._current_yaw = current_yaw_before
	rig._target_yaw = target_yaw_before
	rig._update_camera()


func _mapped_displayed_points(mapper, orientation, command: String) -> Array:
	var delta := _canonical_delta(command)
	var destination := LIVE_4D_INTERIOR_POINT.duplicate()
	for axis in range(4):
		destination[axis] = int(destination[axis]) + int(delta[axis])
	var origin_decomposition: Dictionary = mapper.decompose_position(LIVE_4D_INTERIOR_POINT, 4)
	var destination_decomposition: Dictionary = mapper.decompose_position(destination, 4)
	var origin_local: Vector3 = orientation.passive_render_basis() * origin_decomposition.get("centered_local_point", Vector3.ZERO)
	var destination_local: Vector3 = orientation.passive_render_basis() * destination_decomposition.get("centered_local_point", Vector3.ZERO)
	return [
		origin_local + origin_decomposition.get("anchor", Vector3.ZERO),
		destination_local + destination_decomposition.get("anchor", Vector3.ZERO),
	]


func _assert_reflected_fit_enclosure(failures: Array, rig, presentation_root: Node3D, bounds: Dictionary) -> void:
	var min_pos: Vector3 = bounds.get("min", Vector3.ZERO)
	var max_pos: Vector3 = bounds.get("max", Vector3.ZERO)
	var viewport_size: Vector2 = rig._camera.get_viewport().get_visible_rect().size
	for x in [min_pos.x, max_pos.x]:
		for y in [min_pos.y, max_pos.y]:
			for z in [min_pos.z, max_pos.z]:
				var reflected := presentation_root.to_global(Vector3(x, y, z))
				if rig.is_world_point_behind(reflected):
					failures.append("reflected fitted-bounds corner must remain in front of Camera3D")
					return
				var screen: Vector2 = rig.project_world_point(reflected)
				if screen.x < 0.0 or screen.x > viewport_size.x or screen.y < 0.0 or screen.y > viewport_size.y:
					failures.append("fixed presentation reflection must preserve projected fit enclosure")
					return


func _assert_pan_and_framing_reflection_contract(failures: Array, rig, presentation_root: Node3D) -> void:
	# The probe is a point of the rendered collection. The reflection plane moves
	# with the focus, so its rendered position is recomputed after the pan;
	# reusing the pre-pan position would measure the camera, not the collection.
	var probe_local := Vector3(3.0, 0.0, 0.0)
	var before_pan: Vector2 = rig.project_world_point(presentation_root.to_global(probe_local))
	rig.pan_screen(Vector2(12.0, 0.0))
	var after_pan: Vector2 = rig.project_world_point(presentation_root.to_global(probe_local))
	if after_pan.x - before_pan.x <= SCREEN_RIGHT_TOLERANCE_PX:
		failures.append("right-drag-right pan must continue translating the collection screen-right")
	rig.restore_fitted_framing()
	if not bool(rig.presentation_snapshot().get("horizontal_reflection_active", false)) or presentation_root.transform.basis.determinant() >= 0.0:
		failures.append("ID-independent framing restoration must retain the fixed presentation reflection")


func _assert_state_ownership_seams(failures: Array, rig, camera: Camera3D) -> void:
	rig.pan_focus(Vector3(3.0, -2.0, 1.0))
	rig.zoom(-1.0)
	var framing_before: Dictionary = rig.presentation_snapshot()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	rig.establish_outer_view(1.1, 0.2, -0.3, true)
	for key in ["target_focus", "current_focus", "fit_focus", "target_distance", "current_distance", "zoom_multiplier", "orthographic_size"]:
		if rig.presentation_snapshot().get(key) != framing_before.get(key):
			failures.append("establish_outer_view must not change framing field %s" % key)
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		failures.append("establish_outer_view must not change projection")
	var orientation_before: Dictionary = rig.presentation_snapshot()
	rig.fit_current_bounds({"ok": true, "min": Vector3(-4.0, -3.0, -2.0), "max": Vector3(6.0, 7.0, 2.0)}, 1.2)
	for key in ["current_yaw", "current_pitch", "current_roll", "projection", "horizontal_reflection_active"]:
		if rig.presentation_snapshot().get(key) != orientation_before.get(key):
			failures.append("fit_current_bounds must not change orientation field %s" % key)


func _assert_retired_identity_machinery(failures: Array) -> void:
	var rig_source := FileAccess.get_file_as_string("res://scripts/rendering/camera_rig.gd")
	var test_source := FileAccess.get_file_as_string("res://tests/test_camera_rig.gd")
	for forbidden in ["frame_" + "board(", "_current_view_" + "preset", "_mark_custom_" + "view", "current_" + "preset_id", "apply_framing_" + "preset"]:
		if rig_source.find(forbidden) != -1 or test_source.find(forbidden) != -1:
			failures.append("retired camera identity/framing machinery remains: %s" % forbidden)


func _canonical_delta(command: String) -> Array:
	match command:
		"move_x_neg": return [-1, 0, 0, 0]
		"move_x_pos": return [1, 0, 0, 0]
		"move_z_neg": return [0, 0, -1, 0]
		"move_z_pos": return [0, 0, 1, 0]
		_: return [0, 0, 0, 0]


func _canonical_world_delta(command: String) -> Vector3:
	match command:
		"move_x_neg": return Vector3.LEFT
		"move_x_pos": return Vector3.RIGHT
		"move_z_neg": return Vector3.FORWARD
		"move_z_pos": return Vector3.BACK
		_: return Vector3.ZERO


func _assert_vector(failures: Array, actual: Vector3, expected: Vector3, label: String) -> void:
	if actual.distance_to(expected) > 0.001:
		failures.append("%s: expected %s, got %s" % [label, expected, actual])


func _assert_vector2(failures: Array, actual: Vector2, expected: Vector2, label: String) -> void:
	if actual.distance_to(expected) > 0.001:
		failures.append("%s: expected %s, got %s" % [label, expected, actual])


func _assert_float(failures: Array, actual: float, expected: float, label: String) -> void:
	if absf(actual - expected) > 0.001:
		failures.append("%s: expected %.4f, got %.4f" % [label, expected, actual])


func _assert_orientation_gizmo_visible_axes_only(failures: Array, rig) -> void:
	var bases := _reachable_bases()
	if bases.size() != 24:
		failures.append("4D orientation regression must cover all 24 reachable basis states")
		return
	for basis in bases:
		rig.set_orientation_basis(basis)
		var gizmo := rig.get_node_or_null("OrientationGizmo") as Node3D
		if gizmo == null:
			failures.append("orientation gizmo missing for basis %s" % basis.key())
			return
		var arrows := []
		for child in gizmo.get_children():
			if child.name.ends_with("Arrow"):
				arrows.append(child)
		if arrows.size() != 3 or gizmo.get_node_or_null("SliceArrow") != null:
			failures.append("basis %s must render exactly three visible-axis arrows and no slice arrow" % basis.key())
			return
		var visible_axes: Array = basis.indicator_snapshot().get("visible_axes", [])
		var labels := []
		for arrow in arrows:
			labels.append(str(arrow.get_meta("signed_axis", "")))
		for axis in visible_axes:
			if not labels.has(axis):
				failures.append("basis %s gizmo omitted visible axis %s" % [basis.key(), axis])
				return
		if labels.has(basis.slice_axis_label()):
			failures.append("basis %s gizmo must exclude slice axis %s" % [basis.key(), basis.slice_axis_label()])
			return


func _reachable_bases() -> Array:
	var result := []
	var queue := [SliceBasis4DScript.identity()]
	var seen := {}
	while not queue.is_empty():
		var basis = queue.pop_front()
		if seen.has(basis.key()):
			continue
		seen[basis.key()] = true
		result.append(basis)
		for plane in ["xw", "zw", "zx"]:
			for direction in [-1, 1]:
				queue.append(basis.turned(plane, direction))
	return result
