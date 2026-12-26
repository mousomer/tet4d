extends Node3D

class_name CameraRig

signal presented_orientation_changed

const MIN_ZOOM_DIVISOR := 0.001

# Camera tuning lives in config/camera_tuning.json. These names keep the
# existing call sites and are read once, when the script loads.
const CameraTuningScript = preload("res://scripts/presentation/camera_tuning.gd")
static var PYTHON_DISPLAY_YAW_RAD: float = CameraTuningScript.angle("views.replay.yaw_deg")
static var PYTHON_DISPLAY_PITCH_RAD: float = CameraTuningScript.angle("views.replay.pitch_deg")
# Live 3D opens on the Iso preset's angles.
static var LIVE_3D_DISPLAY_YAW_RAD: float = CameraTuningScript.angle("views.iso.yaw_deg")
static var LIVE_3D_DISPLAY_PITCH_RAD: float = CameraTuningScript.angle("views.iso.pitch_deg")
# The fitted gameplay mount sits past the board's far side. A fixed outer
# rendered-world reflection preserves board-frame +X as screen-right while
# board-frame +Z recedes into the scene.
static var LIVE_4D_DISPLAY_YAW_RAD: float = CameraTuningScript.angle("views.live_4d.yaw_deg")
static var LIVE_4D_DISPLAY_PITCH_RAD: float = CameraTuningScript.angle("views.live_4d.pitch_deg")
# Live 2D fits the board plus its spawn rows (see LIVE_2D_SPAWN_HEADROOM_ROWS),
# so the margin is clearance only. At 1.32 a quarter of the board's height went
# to empty space, on top of the shell already squeezing it.
static var LIVE_2D_FIT_MARGIN: float = CameraTuningScript.number("fit.live_2d_margin")
# Rows above the board where a new piece appears before it enters.
static var LIVE_2D_SPAWN_HEADROOM_ROWS: float = CameraTuningScript.number("fit.live_2d_spawn_headroom_rows")
# Live 3D fits board plus spawn rows; keep a small clearance around that
# complete silhouette after reclaiming cockpit space in Stage 58B.
static var LIVE_3D_FIT_MARGIN: float = CameraTuningScript.number("fit.live_3d_margin")
# The authoritative collection bounds already include W-label and spawn
# clearance. Add one modest projected safety margin without conservatively
# padding those required attachments a second time.
static var LIVE_4D_FIT_MARGIN: float = CameraTuningScript.number("fit.live_4d_margin")
static var DEFAULT_FIT_MARGIN: float = CameraTuningScript.number("fit.default_margin")
static var MIN_FIT_HEIGHT: float = CameraTuningScript.number("fit.min_height")
static var FALLBACK_ASPECT: float = CameraTuningScript.number("fit.fallback_aspect_width") / CameraTuningScript.number("fit.fallback_aspect_height")
static var MIN_ASPECT: float = CameraTuningScript.number("fit.min_aspect")
static var DEFAULT_ORTHOGRAPHIC_SIZE: float = CameraTuningScript.number("orthographic.initial_size")
static var MIN_ORTHOGRAPHIC_SIZE: float = CameraTuningScript.number("orthographic.min_size")
static var MAX_ORTHOGRAPHIC_SIZE: float = CameraTuningScript.number("orthographic.max_size")
static var INITIAL_DISTANCE: float = CameraTuningScript.number("distance.initial")
static var DISTANCE_PER_EXTENT: float = CameraTuningScript.number("distance.per_extent")
static var DISTANCE_PADDING: float = CameraTuningScript.number("distance.padding")
static var INTERPOLATION_RATE: float = CameraTuningScript.number("orbit.interpolation_rate")
static var LIVE_4D_CAMERA_YAW_STEP_RAD: float = CameraTuningScript.angle("live_4d_steps.yaw_deg")
static var LIVE_4D_MATRIX_SCROLL_STEP: float = CameraTuningScript.number("live_4d_steps.matrix_scroll")
static var LIVE_4D_CAMERA_PITCH_STEP_RAD: float = CameraTuningScript.angle("live_4d_steps.pitch_deg")
static var LIVE_4D_CAMERA_ROLL_STEP_RAD: float = CameraTuningScript.angle("live_4d_steps.roll_deg")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")
const ControlFrameMappingScript = preload("res://scripts/presentation/control_frame_mapping.gd")
const SliceBasis4DScript = preload("res://scripts/presentation/slice_basis_4d.gd")
const ViewOrientationStatusScript = preload("res://scripts/presentation/view_orientation_status.gd")
const QuarterTurnAngleScript = preload("res://scripts/presentation/quarter_turn_angle.gd")
static var ORIENTATION_GIZMO_SCREEN_SCALE: float = CameraTuningScript.number("orientation_gizmo.screen_scale")
static var ORIENTATION_GIZMO_EDGE_OFFSET: float = CameraTuningScript.number("orientation_gizmo.edge_offset")
static var ORIENTATION_GIZMO_CAMERA_DEPTH: float = CameraTuningScript.number("orientation_gizmo.camera_depth")
static var GIZMO_SHAFT_RADIUS: float = CameraTuningScript.number("orientation_gizmo.shaft_radius")
static var GIZMO_SHAFT_LENGTH: float = CameraTuningScript.number("orientation_gizmo.shaft_length")
static var GIZMO_SHAFT_OFFSET: float = CameraTuningScript.number("orientation_gizmo.shaft_offset")
static var GIZMO_HEAD_RADIUS: float = CameraTuningScript.number("orientation_gizmo.head_radius")
static var GIZMO_HEAD_LENGTH: float = CameraTuningScript.number("orientation_gizmo.head_length")
static var GIZMO_HEAD_OFFSET: float = CameraTuningScript.number("orientation_gizmo.head_offset")
static var GIZMO_LABEL_OFFSET: float = CameraTuningScript.number("orientation_gizmo.label_offset")
static var GIZMO_LABEL_PIXEL_SIZE: float = CameraTuningScript.number("orientation_gizmo.label_pixel_size")
static var GIZMO_LABEL_FONT_SIZE: int = CameraTuningScript.integer("orientation_gizmo.label_font_size")
static var GIZMO_LABEL_OUTLINE_SIZE: int = CameraTuningScript.integer("orientation_gizmo.label_outline_size")

var min_distance: float = CameraTuningScript.number("distance.min")
var max_distance: float = CameraTuningScript.number("distance.max")
var orbit_sensitivity: float = CameraTuningScript.number("orbit.sensitivity")
var zoom_sensitivity: float = CameraTuningScript.number("zoom.sensitivity")

var _target_focus := Vector3.ZERO
var _current_focus := Vector3.ZERO
var _fit_focus := Vector3.ZERO
var _target_distance := INITIAL_DISTANCE
var _current_distance := INITIAL_DISTANCE
var _target_yaw := PYTHON_DISPLAY_YAW_RAD
var _current_yaw := PYTHON_DISPLAY_YAW_RAD
var _target_pitch := PYTHON_DISPLAY_PITCH_RAD
var _current_pitch := PYTHON_DISPLAY_PITCH_RAD
var _target_roll := 0.0
var _current_roll := 0.0
var _base_distance := INITIAL_DISTANCE
var _base_orthographic_size := DEFAULT_ORTHOGRAPHIC_SIZE
var _zoom_multiplier := 1.0
# 0 centres fitted content; 1 slides it toward the viewport's right edge when
# the viewport is wider than the content needs. A side control rail sits
# there, and the Python client kept its panel beside the board, not across
# the screen from it.
var _fit_horizontal_anchor := 0.0
# Fitted content width in world units. The offset itself is derived every
# frame: the viewport often settles a frame after the fit (a mode switch
# resizes it), and an offset baked from the previous mode's aspect pushed the
# whole 2D board off-screen.
var _fit_content_width := 0.0
# Anchored content width per unit of visible height at a height-limited fit,
# clearance included. Span and margin alone set it, so unlike the fitted
# orthographic size it does not depend on the viewport aspect at fit time.
var _fit_board_aspect := 0.0
# Projected content span at the last fit, and whether its height set the fit.
var _fit_span := Vector2.ZERO
var _fit_height_limited := false
static var FIT_ANCHOR_CLEARANCE: float = CameraTuningScript.number("fit.anchor_clearance")
var _view_context := "replay view"
var _framing_status := "initial"
var _sensitivity_factor := 1.0
var _invert_y := false
var _interpolation_scale := 1.0
var _horizontal_reflection_active := false
# The 2D board and Explore 3D turn freely in yaw and pitch, through both poles.
# Play 3D bounds the pitch only under Tilt Lock. 4D turns its slices, not this camera.
var _unrestricted_orbit := false
var _yaw_quarters := QuarterTurnAngleScript.new()
var _pitch_quarters := QuarterTurnAngleScript.new()
# Explore 2D and 3D exact view turns. The world never moves: the camera takes
# the inverse turn, under the same signed axes 4D uses for its slices.
var _board_basis = SliceBasis4DScript.free_inspection()
var _board_turn := Basis.IDENTITY
var _world_presentation_root: Node3D
var _orientation_gizmo: Node3D
var _orientation_basis_snapshot := {
	"visible_axes": ["+X", "+Y", "+Z"],
	"gravity_axis": "+Y",
}
var _orientation_local_snapshot := {"local_yaw": 0.0, "local_pitch": 0.0}
var _orientation_local_render_basis := Basis.IDENTITY
var _orientation_control_frame_snapshot := {}
var _orientation_axis_snapshot := {}
var _orientation_state_source := "camera"

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = DEFAULT_ORTHOGRAPHIC_SIZE
	_base_orthographic_size = _camera.size
	_build_orientation_gizmo()
	_update_camera()


func _process(delta: float) -> void:
	var yaw_before := _current_yaw
	var t: float = 1.0 if _interpolation_scale <= 0.0 else clampf(delta * INTERPOLATION_RATE * _interpolation_scale, 0.0, 1.0)
	_current_focus = _current_focus.lerp(_target_focus, t)
	_current_distance = lerpf(_current_distance, _target_distance, t)
	_current_yaw = lerpf(_current_yaw, _target_yaw, t)
	_current_pitch = lerpf(_current_pitch, _target_pitch, t)
	_current_roll = lerpf(_current_roll, _target_roll, t)
	_update_camera()
	if not is_equal_approx(yaw_before, _current_yaw):
		presented_orientation_changed.emit()


func establish_canonical_projection() -> void:
	if _camera != null:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL


func establish_outer_view(
	yaw: float,
	pitch: float,
	roll_radians: float,
	horizontal_reflection_active: bool
) -> void:
	_target_yaw = yaw
	_target_pitch = pitch
	_target_roll = roll_radians
	_set_horizontal_reflection(horizontal_reflection_active)
	_view_context = "outer view"
	_snap_orientation_to_targets()


func fit_current_bounds(bounds: Dictionary, margin: float = DEFAULT_FIT_MARGIN, content_boxes: Array = []) -> void:
	if not bounds.get("ok", false):
		return
	# Owner decision: explicit Fit finishes the requested orbit before measuring.
	# No interpolation may carry the camera away from the fitted pose afterward.
	var yaw_before := _current_yaw
	_snap_orientation_to_targets()
	var min_pos: Vector3 = bounds.get("min", Vector3.ZERO)
	var max_pos: Vector3 = bounds.get("max", Vector3.ZERO)
	var size := max_pos - min_pos
	_target_focus = (min_pos + max_pos) * 0.5
	_fit_focus = _target_focus
	_framing_status = "fit OK"
	var max_extent := maxf(size.x, maxf(size.y, maxf(size.z, 1.0)))
	_base_distance = clampf(max_extent * DISTANCE_PER_EXTENT + DISTANCE_PADDING, min_distance, max_distance)
	_zoom_multiplier = 1.0
	_target_distance = _base_distance
	_base_orthographic_size = maxf(
		_projected_orthographic_size(min_pos, max_pos, _current_yaw, _current_pitch, margin, content_boxes),
		MIN_FIT_HEIGHT
	)
	if _camera != null and _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_camera.size = _base_orthographic_size
	_apply_fit_horizontal_anchor(min_pos, max_pos, content_boxes)
	var fit_span := _projected_span(min_pos, max_pos, _target_yaw, _target_pitch, content_boxes)
	_fit_board_aspect = (fit_span.x + 2.0 * FIT_ANCHOR_CLEARANCE) / maxf(fit_span.y * margin, 0.001) if _fit_horizontal_anchor > 0.0 else 0.0
	_fit_span = fit_span
	# The size is the larger of the height and width needs; equal to the height
	# need means nothing beside the board narrowed what it draws.
	var height_need := maxf(_projected_span(min_pos, max_pos, _current_yaw, _current_pitch, content_boxes).y * margin, MIN_FIT_HEIGHT)
	_fit_height_limited = _base_orthographic_size <= height_need * 1.0001
	_snap_framing_to_targets()
	# Finishing an orbit can cross a relative-control quadrant. Notify after all
	# fit values are coherent; the next process tick now has no yaw change.
	if not is_equal_approx(yaw_before, _current_yaw):
		presented_orientation_changed.emit()


# Logical on-screen size of the fitted board in a board viewport of the given
# logical height: its projected span at the orthographic scale. This is what
# the player sees, unlike the viewport rect around it; zoom is included.
func drawn_content_size(viewport_height: float) -> Vector2:
	if _camera == null or _camera.projection != Camera3D.PROJECTION_ORTHOGONAL or _camera.size <= 0.0:
		return Vector2.ZERO
	return _fit_span * viewport_height / _camera.size


# True when the last fit was set by the board's height alone. A height-limited
# board draws at the same size however much width surrounds it.
func fitted_height_limited() -> bool:
	return _fit_height_limited


func set_fit_horizontal_anchor(anchor: float) -> void:
	_fit_horizontal_anchor = clampf(anchor, 0.0, 1.0)


# How wide the anchored board draws per unit of board-viewport height; 0 when
# the fit is not anchored. A host can give the remaining width to a rail.
func fitted_board_aspect() -> float:
	return _fit_board_aspect


func _apply_fit_horizontal_anchor(min_pos: Vector3, max_pos: Vector3, content_boxes: Array) -> void:
	_fit_content_width = _projected_span(min_pos, max_pos, _target_yaw, _target_pitch, content_boxes).x if _fit_horizontal_anchor > 0.0 else 0.0
	_update_fit_horizontal_offset()


func _update_fit_horizontal_offset() -> void:
	if _camera == null:
		return
	if _fit_horizontal_anchor <= 0.0 or _fit_content_width <= 0.0 or _camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		_camera.h_offset = 0.0
		return
	var surplus := _camera.size * _viewport_aspect() - _fit_content_width - 2.0 * FIT_ANCHOR_CLEARANCE
	# A negative offset moves the camera left, so the content moves right.
	_camera.h_offset = -maxf(surplus * 0.5, 0.0) * _fit_horizontal_anchor


func restore_fitted_framing() -> void:
	_target_focus = _fit_focus
	_zoom_multiplier = 1.0
	_target_distance = _base_distance
	if _camera != null and _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_camera.size = _base_orthographic_size
	_framing_status = "fitted baseline"
	_snap_framing_to_targets()


# Clears mode-owned framing/reflection/interpolation state without touching
# persisted sensitivity, invert-Y, or reduced-motion preferences.
func clear_presentation_state() -> void:
	_target_focus = Vector3.ZERO
	_current_focus = Vector3.ZERO
	_fit_focus = Vector3.ZERO
	_target_distance = INITIAL_DISTANCE
	_current_distance = INITIAL_DISTANCE
	_base_distance = INITIAL_DISTANCE
	_target_yaw = PYTHON_DISPLAY_YAW_RAD
	_current_yaw = PYTHON_DISPLAY_YAW_RAD
	_target_pitch = PYTHON_DISPLAY_PITCH_RAD
	_current_pitch = PYTHON_DISPLAY_PITCH_RAD
	_target_roll = 0.0
	_current_roll = 0.0
	_zoom_multiplier = 1.0
	_base_orthographic_size = DEFAULT_ORTHOGRAPHIC_SIZE
	_unrestricted_orbit = false
	set_board_basis(SliceBasis4DScript.free_inspection())
	_view_context = "cleared"
	_framing_status = "cleared"
	_set_horizontal_reflection(false)
	_orientation_local_snapshot = {"local_yaw": 0.0, "local_pitch": 0.0}
	_orientation_local_render_basis = Basis.IDENTITY
	_orientation_control_frame_snapshot.clear()
	_orientation_axis_snapshot.clear()
	_orientation_state_source = "camera"
	set_orientation_gizmo_visible(false)
	if _camera != null:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = DEFAULT_ORTHOGRAPHIC_SIZE
		_fit_content_width = 0.0
		_fit_board_aspect = 0.0
		_fit_span = Vector2.ZERO
		_fit_height_limited = false
		_update_camera()


func orbit(delta: Vector2) -> void:
	var orbit_delta := camera_orbit_delta(delta, orbit_sensitivity, _sensitivity_factor, _invert_y)
	_target_yaw += orbit_delta.x
	_target_pitch = _allowed_pitch(_target_pitch + orbit_delta.y)
	_reduce_revolutions()
	_mark_manual_view("manual")


# Canonical physical-pointer convention for every camera owner. A positive
# horizontal pointer delta moves an outer camera toward negative yaw; invert-Y
# affects only the vertical component.
static func camera_orbit_delta(
	delta: Vector2,
	orbit_sensitivity_value: float,
	sensitivity_factor: float = 1.0,
	invert_y: bool = false
) -> Vector2:
	var scale := orbit_sensitivity_value * sensitivity_factor
	return Vector2(
		-delta.x * scale,
		delta.y * scale * (1.0 if invert_y else -1.0)
	)


# `L` is a passive object-space transform. It consumes the canonical camera
# delta through this sole adapter instead of choosing independent input signs.
static func passive_local_orientation_delta_for_camera_orbit(camera_delta: Vector2) -> Vector2:
	return Vector2(passive_local_yaw_delta_for_camera_yaw(camera_delta.x), passive_local_pitch_delta_for_camera_pitch(camera_delta.y))


# Turning the slices instead of the camera reverses yaw, and the 4D mount's
# horizontal reflection reverses it again, so the two signs agree.
static func passive_local_yaw_delta_for_camera_yaw(camera_yaw_delta: float) -> float:
	return camera_yaw_delta


# The reflection leaves up and down alone, so pitch stays reversed.
static func passive_local_pitch_delta_for_camera_pitch(camera_pitch_delta: float) -> float:
	return -camera_pitch_delta


# In the fixed Live-4D fitted mount, world-X has a screen-row component. This
# derived slope offsets each subsequent layout column so equal layout rows are
# level on screen. Reflection leaves the screen-up component unchanged.
static func live_4d_screen_row_y_per_world_x() -> float:
	var camera_up := Vector3(
		-sin(LIVE_4D_DISPLAY_YAW_RAD) * sin(LIVE_4D_DISPLAY_PITCH_RAD),
		cos(LIVE_4D_DISPLAY_PITCH_RAD),
		-cos(LIVE_4D_DISPLAY_YAW_RAD) * sin(LIVE_4D_DISPLAY_PITCH_RAD)
	)
	return -camera_up.x / maxf(camera_up.y, 0.001)


func nudge_yaw(delta_radians: float) -> void:
	_target_yaw += delta_radians * _sensitivity_factor
	_reduce_revolutions()
	_current_yaw = _target_yaw
	_mark_manual_view("manual")
	_update_camera()


func nudge_pitch(delta_radians: float) -> void:
	var vertical_direction := -1.0 if _invert_y else 1.0
	_target_pitch = _allowed_pitch(_target_pitch + delta_radians * _sensitivity_factor * vertical_direction)
	_reduce_revolutions()
	_current_pitch = _target_pitch
	_mark_manual_view("manual")
	_update_camera()


func set_unrestricted_orbit(enabled: bool) -> void:
	_unrestricted_orbit = enabled
	if not enabled:
		_target_pitch = _allowed_pitch(_target_pitch)
		_current_pitch = _allowed_pitch(_current_pitch)


func _allowed_pitch(pitch: float) -> float:
	return pitch if _unrestricted_orbit else CameraPresetScript.clamp_outer_pitch(pitch)


# Keeps free angles within one revolution. The drawn angle shifts with its
# target, so nothing on screen moves.
func _reduce_revolutions() -> void:
	if not _unrestricted_orbit:
		return
	var yaw := wrapf(_target_yaw, -PI, PI)
	var pitch := wrapf(_target_pitch, -PI, PI)
	_current_yaw += yaw - _target_yaw
	_current_pitch += pitch - _target_pitch
	_target_yaw = yaw
	_target_pitch = pitch


# Exactly 90 degrees from the requested angle, whatever that angle is, in the
# direction of the matching small step. Only the unrestricted view has these.
func quarter_turn(yaw: bool, direction: int) -> void:
	if not _unrestricted_orbit:
		return
	if yaw:
		_turn_to(_yaw_quarters.turned(_target_yaw, direction), _target_pitch)
	else:
		_turn_to(_target_yaw, _pitch_quarters.turned(_target_pitch, -direction if _invert_y else direction))
	_mark_manual_view("manual")


# The board face-on from the front or from behind. Pan, zoom and exact turns stay.
func show_board_face(back: bool) -> void:
	_turn_to(PI if back else 0.0, 0.0)
	_mark_manual_view("manual")


# Straight down on the board (Plan) or straight up at it (Bottom), always at
# the same yaw: Right stays right. Pan, zoom and exact turns stay.
func show_pole(below: bool) -> void:
	_turn_to(0.0, -PI * 0.5 if below else PI * 0.5)
	_mark_manual_view("manual")


# 4D turns the slices in front of a fixed camera. These are the same view given
# as slice angles and as the camera angles 3D uses, so that yaw 0 pitch 90 is
# Plan in both. The conversion is its own inverse.
static func live_4d_angles(angles: Vector2) -> Vector2:
	return Vector2(live_4d_tilt_axis_yaw() - angles.x, LIVE_4D_DISPLAY_PITCH_RAD - angles.y)


# The fitted 4D camera's level right axis, seen through its reflection.
static func live_4d_tilt_axis_yaw() -> float:
	return LIVE_4D_DISPLAY_YAW_RAD - PI


# Animates to the angles by the shorter way round.
func _turn_to(yaw: float, pitch: float) -> void:
	_target_yaw = yaw
	_target_pitch = pitch
	_current_yaw = yaw - wrapf(yaw - _current_yaw, -PI, PI)
	_current_pitch = pitch - wrapf(pitch - _current_pitch, -PI, PI)


func board_basis():
	return _board_basis


func set_board_basis(basis) -> void:
	_board_basis = basis
	# Column k is the world direction that slot k now shows. World Y points up
	# while the board's Y points down, which cancels only for the slot itself.
	var slots: Array = basis.slots()
	_board_turn = Basis(_slot_world_direction(int(slots[0])), -_slot_world_direction(int(slots[1])), _slot_world_direction(int(slots[2])))
	if _camera != null:
		_update_camera()


static func _slot_world_direction(signed_axis: int) -> Vector3:
	var direction: Vector3 = [Vector3.RIGHT, Vector3.DOWN, Vector3.BACK][absi(signed_axis) - 1]
	return direction * signf(signed_axis)


func nudge_roll(delta_radians: float) -> void:
	_target_roll += delta_radians * _sensitivity_factor
	_current_roll = _target_roll
	_mark_manual_view("manual")
	_update_camera()


func roll(delta: Vector2) -> void:
	_target_roll += delta.x * orbit_sensitivity * _sensitivity_factor
	_mark_manual_view("manual")


func pan_focus(offset: Vector3) -> void:
	_target_focus += offset
	_mark_manual_view("matrix scroll")
	if _camera != null:
		_update_camera()


# Moves the drawn board by a share of the viewport's height, like a right-drag
# in the same direction.
func pan_viewport(share: Vector2) -> void:
	if _camera != null and _camera.get_viewport() != null:
		pan_screen(share * _camera.get_viewport().get_visible_rect().size.y)


# delta is expressed in this camera viewport's render pixels.
func pan_screen(delta: Vector2) -> void:
	if _camera == null:
		return
	var viewport := _camera.get_viewport()
	var viewport_height := 1.0
	if viewport != null:
		viewport_height = maxf(viewport.get_visible_rect().size.y, 1.0)
	var world_units_per_pixel := _camera.size / viewport_height
	var effective_camera_basis := _camera.get_camera_transform().basis
	# The rendered volume follows the pointer. The presentation reflection
	# mirrors the rendered world across the camera's vertical plane, so while it
	# is active the focus must move with the pointer horizontally, not against it.
	var horizontal_sign := 1.0 if _horizontal_reflection_active else -1.0
	var offset := (
		effective_camera_basis.x * (horizontal_sign * delta.x)
		+ effective_camera_basis.y * delta.y
	) * world_units_per_pixel
	_target_focus += offset
	_current_focus = _target_focus
	_mark_manual_view("manual pan")
	_update_camera()


const INDICATOR_VIEWS := {
	"Horizontal": CameraPresetScript.SIDE,
	"Gravity": CameraPresetScript.TOP,
	"Depth": CameraPresetScript.FRONT,
}
var _hovered_view := ""


func indicator_view_at(pixel: Vector2) -> String:
	if _orientation_gizmo == null or not _orientation_gizmo.is_visible_in_tree():
		return ""
	# Project the rendered nodes so re-slicing, reflection and zoom use the
	# same transform as the visible arrows. Ignore empty space between axes.
	var span := _camera.get_viewport().get_visible_rect().size.y * ORIENTATION_GIZMO_SCREEN_SCALE
	var nearest := span * CameraPresetScript.indicator_pick_radius_ratio()
	var result := ""
	for slot in INDICATOR_VIEWS:
		var arrow := _orientation_gizmo.get_node(slot + "Arrow") as Node3D
		var label := _orientation_gizmo.get_node(slot + "Label") as Node3D
		if not arrow.visible or not label.visible:
			continue
		var shaft := _orientation_gizmo.get_node(slot + "Axis") as Node3D
		var start := project_world_point(shaft.global_position)
		var text_point := project_world_point(label.global_position)
		var closest := Geometry2D.get_closest_point_to_segment(pixel, start, text_point)
		var distance := pixel.distance_to(closest)
		if distance < nearest:
			nearest = distance
			result = INDICATOR_VIEWS[slot]
	return result


func highlight_indicator(view: String) -> void:
	if _hovered_view == view or _orientation_gizmo == null:
		return
	_hovered_view = view
	for slot in INDICATOR_VIEWS:
		var label := _orientation_gizmo.get_node(slot + "Label") as Label3D
		var highlighted: bool = INDICATOR_VIEWS[slot] == view
		label.outline_modulate = Color.WHITE if highlighted else Color("10151b")
		for suffix in ["Axis", "Arrow"]:
			var mesh := _orientation_gizmo.get_node(slot + suffix) as MeshInstance3D
			mesh.material_override.albedo_color = Color.WHITE if highlighted else label.modulate


func set_orientation_gizmo_visible(visible: bool) -> void:
	if _orientation_gizmo != null:
		if not visible:
			highlight_indicator("")
		_orientation_gizmo.visible = visible
		if visible:
			_update_orientation_gizmo()


func set_world_presentation_root(world_presentation_root: Node3D) -> void:
	_world_presentation_root = world_presentation_root
	_apply_world_presentation_transform()


func set_orientation_basis(basis) -> void:
	if basis == null or not basis.has_method("indicator_snapshot"):
		return
	_orientation_basis_snapshot = basis.indicator_snapshot()
	_update_gizmo_axes()


# Passive Live-4D consumer seam. The app supplies the exact basis, the shared
# continuous local orientation, and the already-resolved control frame as one
# coherent state. CameraRig snapshots those owners solely for rendering.
# Returns false when the supplied state is not a usable Live-4D triple, so the
# caller can fall back instead of leaving the rig on a stale orientation.
func set_live_4d_orientation_state(basis, local_orientation, control_frame: Dictionary) -> bool:
	if (
		basis == null
		or not basis.has_method("indicator_snapshot")
		or local_orientation == null
		or not local_orientation.has_method("snapshot")
		or not local_orientation.has_method("passive_render_basis")
		or control_frame.is_empty()
	):
		return false
	_orientation_basis_snapshot = basis.indicator_snapshot().duplicate(true)
	_orientation_local_snapshot = local_orientation.snapshot().duplicate(true)
	_orientation_local_render_basis = local_orientation.passive_render_basis()
	_orientation_control_frame_snapshot = control_frame.duplicate(true)
	_orientation_state_source = "live_4d_presentation"
	var vertical_axis := str(_orientation_basis_snapshot.get("visible_axes", ["+X", "+Y", "+Z"])[1])
	_orientation_basis_snapshot["visible_axes"] = [
		str(control_frame.get("horizontal_axis", "+X")),
		vertical_axis,
		str(control_frame.get("depth_axis", "+Z")),
	]
	_orientation_basis_snapshot["slice_axis"] = str(control_frame.get("slice_axis", "+W"))
	_orientation_basis_snapshot["control_frame_dimension"] = 4
	_orientation_basis_snapshot["translation_commands"] = control_frame.get("translation_commands", {}).duplicate(true)
	_update_gizmo_axes()
	return true


func set_control_frame_mapping(mapping: Dictionary) -> void:
	if mapping.is_empty():
		return
	var shown_axes: Array = [str(mapping.get("horizontal_axis", "+X")), "+Y", str(mapping.get("depth_axis", "+Z"))]
	# Gravity's own arrow is always Y. An exact turn can put Y across or into
	# the screen; that arrow then names the axis standing vertical instead.
	for slot in [0, 2]:
		if str(shown_axes[slot]).ends_with("Y"):
			shown_axes[slot] = str(mapping.get("vertical_axis", "+X"))
	_orientation_basis_snapshot["visible_axes"] = shown_axes
	_orientation_basis_snapshot["slice_axis"] = str(mapping.get("slice_axis", "+W"))
	_orientation_basis_snapshot["control_frame_dimension"] = int(mapping.get("dimension", 4))
	_orientation_basis_snapshot["translation_commands"] = mapping.get("translation_commands", {}).duplicate(true)
	_orientation_control_frame_snapshot = mapping.duplicate(true)
	_orientation_state_source = "camera" if int(mapping.get("dimension", 4)) < 4 else _orientation_state_source
	_update_gizmo_axes()


func orientation_indicator_snapshot() -> Dictionary:
	return {
		"source": _orientation_state_source,
		"basis_key": str(_orientation_basis_snapshot.get("key", "")),
		"basis_slots": _orientation_basis_snapshot.get("slots", []).duplicate(),
		"local_orientation": _orientation_local_snapshot.duplicate(true),
		"control_frame": _orientation_control_frame_snapshot.duplicate(true),
		"axes": _orientation_axis_snapshot.duplicate(true),
	}


func control_frame_yaw() -> float:
	return _current_yaw


func apply_outer_view_action(id: String) -> bool:
	if not CameraPresetScript.is_known(id):
		return false
	var preset := CameraPresetScript.definition(id)
	establish_outer_view(
		float(preset.get("yaw", _target_yaw)),
		float(preset.get("pitch", _target_pitch)),
		0.0,
		false
	)
	_view_context = "view action"
	restore_fitted_framing()
	return true


func zoom(step: float) -> void:
	var multiplier: float = pow(zoom_sensitivity, step)
	if _camera != null and _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var orthographic_multiplier: float = clampf(
			_camera.size * multiplier / maxf(_base_orthographic_size, MIN_ZOOM_DIVISOR),
			MIN_ORTHOGRAPHIC_SIZE / maxf(_base_orthographic_size, MIN_ZOOM_DIVISOR),
			MAX_ORTHOGRAPHIC_SIZE / maxf(_base_orthographic_size, MIN_ZOOM_DIVISOR)
		)
		_zoom_multiplier = orthographic_multiplier
		_camera.size = clampf(_base_orthographic_size * _zoom_multiplier, MIN_ORTHOGRAPHIC_SIZE, MAX_ORTHOGRAPHIC_SIZE)
	else:
		_zoom_multiplier = clampf(_zoom_multiplier * multiplier, min_distance / maxf(_base_distance, MIN_ZOOM_DIVISOR), max_distance / maxf(_base_distance, MIN_ZOOM_DIVISOR))
		_target_distance = clampf(_base_distance * _zoom_multiplier, min_distance, max_distance)
	_mark_manual_view("manual")


func view_status_text() -> String:
	if _camera == null:
		return "View: pending"
	var projection_label := "ortho" if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else "perspective"
	var yaw_degrees := rad_to_deg(_current_yaw)
	var pitch_degrees := rad_to_deg(_current_pitch)
	var roll_degrees := rad_to_deg(_current_roll)
	var pitch_label := "above %.0f deg" % pitch_degrees if pitch_degrees >= 0.0 else "below %.0f deg" % absf(pitch_degrees)
	return "View: %s · size %.2f · zoom %.2fx · %s · yaw %.0f deg · pitch %s · roll %.0f deg · %s" % [
		projection_label,
		_camera.size,
		_zoom_multiplier,
		_view_context,
		yaw_degrees,
		pitch_label,
		roll_degrees,
		_framing_status,
	]


func set_presentation_preferences(sensitivity_factor: float, invert_y: bool, interpolation_scale: float = 1.0) -> void:
	_sensitivity_factor = clampf(sensitivity_factor, 0.25, 2.0)
	_invert_y = invert_y
	_interpolation_scale = clampf(interpolation_scale, 0.0, 1.0)


# Only camera-owned pose and framing travel with an inspection. Preferences
# and the current control mapping remain owned by their normal producers.
const INSPECTION_FIELDS := [
	"_current_yaw", "_current_pitch", "_current_roll", "_current_focus", "_current_distance",
	"_target_yaw", "_target_pitch", "_target_roll", "_target_focus", "_target_distance",
	"_fit_focus", "_base_distance", "_base_orthographic_size", "_zoom_multiplier",
	"_fit_horizontal_anchor", "_fit_content_width", "_fit_board_aspect", "_fit_span",
	"_fit_height_limited", "_view_context", "_framing_status",
]


func capture_inspection_pose() -> Dictionary:
	var pose := {"size": _camera.size}
	for field in INSPECTION_FIELDS:
		pose[field] = get(field)
	return pose


func restore_inspection_pose(pose: Dictionary) -> void:
	for field in INSPECTION_FIELDS:
		set(field, pose[field])
	# The view may have been saved before the tilt limits applied.
	_current_pitch = _allowed_pitch(_current_pitch)
	_target_pitch = _allowed_pitch(_target_pitch)
	_camera.size = pose["size"]
	_update_camera()
	presented_orientation_changed.emit()


func presentation_snapshot() -> Dictionary:
	return {
		"sensitivity_factor": _sensitivity_factor,
		"invert_y": _invert_y,
		"interpolation_scale": _interpolation_scale,
		"target_yaw": _target_yaw,
		"target_pitch": _target_pitch,
		"target_roll": _target_roll,
		"current_yaw": _current_yaw,
		"current_pitch": _current_pitch,
		"current_roll": _current_roll,
		"target_focus": _target_focus,
		"current_focus": _current_focus,
		"fit_focus": _fit_focus,
		"target_distance": _target_distance,
		"current_distance": _current_distance,
		"zoom_multiplier": _zoom_multiplier,
		"projection": _camera.projection if _camera != null else -1,
		"orthographic_size": _camera.size if _camera != null else 0.0,
		"horizontal_reflection_active": _horizontal_reflection_active,
		"view_context": _view_context,
		"framing_status": _framing_status,
		"orientation_gizmo_visible": _orientation_gizmo != null and _orientation_gizmo.visible,
	}


func project_world_point(world_point: Vector3) -> Vector2:
	return Vector2.ZERO if _camera == null else _camera.unproject_position(world_point)


func camera_space_point(world_point: Vector3) -> Vector3:
	if _camera == null:
		return Vector3.ZERO
	return _camera.get_camera_transform().affine_inverse() * world_point


func is_world_point_behind(world_point: Vector3) -> bool:
	return true if _camera == null else _camera.is_position_behind(world_point)


static func live_4d_semantic_forward_residual_yaw(local_yaw: float) -> float:
	var quarter_turn := ControlFrameMappingScript.nearest_yaw_quarter_turn(local_yaw)
	var resolved_yaw := float(quarter_turn) * PI * 0.5
	return wrapf(local_yaw - resolved_yaw, -PI, PI)


static func live_4d_semantic_forward_direction(local_yaw: float, local_pitch: float) -> Vector3:
	# The resolver selects pre-L Forward at theta_q = Q(theta) * pi/2. The
	# passive continuous render yaw then leaves only delta = theta - theta_q;
	# pitch acts last about displayed-local Right.
	var residual_yaw := live_4d_semantic_forward_residual_yaw(local_yaw)
	return Basis(Vector3.RIGHT, local_pitch) * Basis(Vector3.UP, residual_yaw) * Vector3.BACK


static func live_4d_semantic_forward_away_depth(local_yaw: float, local_pitch: float) -> float:
	return -_live_4d_fitted_camera_outward().dot(
		live_4d_semantic_forward_direction(local_yaw, local_pitch)
	)


static func live_4d_all_yaw_safe_pitch_domain() -> Vector2:
	# Across nearest-quarter resolution, delta spans [-pi/4, +pi/4]. With the
	# accepted fitted mount, the lower away-depth endpoint is delta=-pi/4, so
	# safety reduces to b*sin(p) + c*cos(p) > a, where a/b/c are derived from
	# the actual camera outward vector below.
	var camera_outward := _live_4d_fitted_camera_outward()
	var residual_horizontal_coefficient := -camera_outward.x
	var vertical_coefficient := camera_outward.y
	var depth_coefficient := -camera_outward.z
	var pitch_magnitude := sqrt(
		vertical_coefficient * vertical_coefficient
		+ depth_coefficient * depth_coefficient
	)
	var safe_domain_center := atan2(vertical_coefficient, depth_coefficient)
	var safe_domain_half_width := acos(
		clampf(residual_horizontal_coefficient / pitch_magnitude, -1.0, 1.0)
	)
	return Vector2(
		safe_domain_center - safe_domain_half_width,
		safe_domain_center + safe_domain_half_width
	)


static func live_4d_worst_case_semantic_forward_away_depth(local_pitch: float) -> float:
	return minf(
		live_4d_semantic_forward_away_depth(-PI * 0.25, local_pitch),
		live_4d_semantic_forward_away_depth(PI * 0.25, local_pitch)
	)


static func _live_4d_fitted_camera_outward() -> Vector3:
	return Vector3(
		sin(LIVE_4D_DISPLAY_YAW_RAD) * cos(LIVE_4D_DISPLAY_PITCH_RAD),
		sin(LIVE_4D_DISPLAY_PITCH_RAD),
		cos(LIVE_4D_DISPLAY_YAW_RAD) * cos(LIVE_4D_DISPLAY_PITCH_RAD)
	)


func _snap_orientation_to_targets() -> void:
	_current_yaw = _target_yaw
	_current_pitch = _target_pitch
	_current_roll = _target_roll
	_update_camera()


# The screen area the last fit gave the board: what the camera shows when the
# player has not zoomed or panned. Empty until something has been fitted.
func fitted_view_frame() -> Dictionary:
	if _camera == null or _camera.projection != Camera3D.PROJECTION_ORTHOGONAL or _framing_status in ["initial", "cleared"]:
		return {}
	var view := _view_basis(_target_yaw, _target_pitch, _target_roll)
	return {
		"center": _fit_focus,
		"right": view.x,
		"up": view.y,
		"half_size": Vector2(_base_orthographic_size * _viewport_aspect(), _base_orthographic_size) * 0.5,
	}


func _snap_framing_to_targets() -> void:
	_current_focus = _target_focus
	_current_distance = _target_distance
	_update_camera()


func _mark_manual_view(framing_status: String) -> void:
	_view_context = "free view"
	_framing_status = framing_status


# The free view builds the camera's axes from the angles alone: yaw about the
# board's vertical, then pitch about the yawed right axis. Aiming with a fixed
# up vector, as the bounded view does, would flip the picture at the poles.
func _uses_turntable() -> bool:
	return _unrestricted_orbit or not _board_basis.is_identity()


func _view_basis(yaw: float, pitch: float, roll_radians: float) -> Basis:
	if not _uses_turntable():
		return _fit_camera_basis(yaw, pitch, roll_radians)
	return _board_turn * turntable_basis(yaw, pitch) * Basis(Vector3.FORWARD, roll_radians)


static func turntable_basis(yaw: float, pitch: float) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)


# How the flat board is turned, for the board-corner status: empty when it is
# face-on and upright. "Down" is the board's own downward direction as drawn.
func flat_view_status() -> String:
	var yaw := wrapf(_current_yaw, -PI, PI)
	var pitch := wrapf(_current_pitch, -PI, PI)
	var still := CameraTuningScript.angle("orientation_status.flat_deg")
	if _board_basis.is_identity() and absf(yaw) < still and absf(pitch) < still:
		return ""
	var to_view := _view_basis(_current_yaw, _current_pitch, _current_roll).inverse()
	var down := to_view * Vector3.DOWN
	var parts: Array = []
	if (to_view * Vector3.BACK).z < -CameraTuningScript.number("orientation_status.vertical_threshold"):
		parts.append("Back view")
	var upright := ViewOrientationStatusScript.upright_line(down)
	if not upright.is_empty():
		parts.append(upright)
	parts.append(ViewOrientationStatusScript.down_line(down))
	parts.append_array(ViewOrientationStatusScript.angle_lines(yaw, pitch))
	return "\n".join(parts)


# The axis indicator's top edge as a share of the view's height from its foot.
static func indicator_top_share() -> float:
	return 0.5 - ORIENTATION_GIZMO_EDGE_OFFSET + ORIENTATION_GIZMO_SCREEN_SCALE * (GIZMO_LABEL_OFFSET + GIZMO_HEAD_LENGTH)


func _update_camera() -> void:
	if _uses_turntable():
		var view := _view_basis(_current_yaw, _current_pitch, _current_roll)
		_camera.global_transform = Transform3D(view, _current_focus + view.z * _current_distance)
		_finish_camera_update()
		return
	var horizontal_radius: float = _current_distance * cos(_current_pitch)
	var offset: Vector3 = Vector3(
		sin(_current_yaw) * horizontal_radius,
		_current_distance * sin(_current_pitch),
		cos(_current_yaw) * horizontal_radius
	)
	_camera.global_position = _current_focus + offset
	var forward := (_current_focus - _camera.global_position).normalized()
	var rolled_up := Basis(forward, _current_roll) * Vector3.UP
	_camera.look_at(_current_focus, rolled_up)
	_finish_camera_update()


func _finish_camera_update() -> void:
	_update_fit_horizontal_offset()
	_apply_world_presentation_transform()
	_update_orientation_gizmo()


func _set_horizontal_reflection(active: bool) -> void:
	_horizontal_reflection_active = active
	_apply_world_presentation_transform()
	_update_gizmo_axes()


func _apply_world_presentation_transform() -> void:
	if _world_presentation_root == null:
		return
	if not _horizontal_reflection_active:
		_world_presentation_root.transform = Transform3D.IDENTITY
		return
	if _camera == null:
		return
	# Reflect across the fitted camera's vertical/depth plane. Its normal is
	# effective camera-right, so this reverses rendered screen X without
	# changing camera-space Y or Z.
	var screen_right := _camera.get_camera_transform().basis.x.normalized()
	var reflection_basis := Basis(
		_reflect_direction(Vector3.RIGHT, screen_right),
		_reflect_direction(Vector3.UP, screen_right),
		_reflect_direction(Vector3.BACK, screen_right)
	)
	_world_presentation_root.transform = Transform3D(
		reflection_basis,
		_current_focus - reflection_basis * _current_focus
	)


func _reflect_direction(direction: Vector3, plane_normal: Vector3) -> Vector3:
	return direction - plane_normal * (2.0 * plane_normal.dot(direction))


func _build_orientation_gizmo() -> void:
	_orientation_gizmo = Node3D.new()
	_orientation_gizmo.name = "OrientationGizmo"
	_orientation_gizmo.top_level = true
	_orientation_gizmo.visible = false
	add_child(_orientation_gizmo)

	_add_gizmo_axis("Horizontal", "+X", Vector3.RIGHT, ReplayVisuals.axis_color("+X"))
	_add_gizmo_axis("Gravity", "+Y", Vector3.DOWN, ReplayVisuals.axis_color("+Y"))
	_add_gizmo_axis("Depth", "+Z", Vector3.BACK, ReplayVisuals.axis_color("+Z"))
	_update_gizmo_axes()


func _add_gizmo_axis(slot: String, label_text: String, direction: Vector3, color: Color) -> void:
	var material := _gizmo_material(color)
	var shaft := MeshInstance3D.new()
	shaft.name = "%sAxis" % slot
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = GIZMO_SHAFT_RADIUS
	shaft_mesh.bottom_radius = GIZMO_SHAFT_RADIUS
	shaft_mesh.height = GIZMO_SHAFT_LENGTH
	shaft.mesh = shaft_mesh
	shaft.material_override = material
	shaft.position = direction * GIZMO_SHAFT_OFFSET
	shaft.quaternion = _axis_quaternion(direction)
	_orientation_gizmo.add_child(shaft)

	var arrow := MeshInstance3D.new()
	arrow.name = "%sArrow" % slot
	var arrow_mesh := CylinderMesh.new()
	arrow_mesh.top_radius = 0.0
	arrow_mesh.bottom_radius = GIZMO_HEAD_RADIUS
	arrow_mesh.height = GIZMO_HEAD_LENGTH
	arrow.mesh = arrow_mesh
	arrow.material_override = material
	arrow.position = direction * GIZMO_HEAD_OFFSET
	arrow.quaternion = _axis_quaternion(direction)
	_orientation_gizmo.add_child(arrow)

	var label := Label3D.new()
	label.name = "%sLabel" % slot
	label.text = label_text
	label.font_size = GIZMO_LABEL_FONT_SIZE
	label.pixel_size = GIZMO_LABEL_PIXEL_SIZE
	label.modulate = color
	label.outline_modulate = Color("10151b")
	label.outline_size = GIZMO_LABEL_OUTLINE_SIZE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = direction * GIZMO_LABEL_OFFSET
	_orientation_gizmo.add_child(label)


func _update_gizmo_axes() -> void:
	if _orientation_gizmo == null:
		return
	var visible_axes: Array = _orientation_basis_snapshot.get("visible_axes", ["+X", "+Y", "+Z"])
	var horizontal := str(visible_axes[0]) if visible_axes.size() > 0 else "+X"
	var depth := str(visible_axes[2]) if visible_axes.size() > 2 else "+Z"
	var control_frame_dimension := int(_orientation_basis_snapshot.get("control_frame_dimension", 4))
	var horizontal_direction := _canonical_axis_direction(horizontal)
	var depth_direction := _canonical_axis_direction(depth)
	var gravity_direction := Vector3.DOWN
	if control_frame_dimension == 4:
		horizontal_direction = _orientation_local_render_basis * _pre_local_direction(horizontal)
		depth_direction = _orientation_local_render_basis * _pre_local_direction(depth)
		gravity_direction = _orientation_local_render_basis * Vector3.DOWN
	_update_gizmo_axis("Horizontal", horizontal, _presented_direction(horizontal_direction))
	var vertical_label := str(_orientation_basis_snapshot.get("gravity_axis", "+Y"))
	if vertical_label.is_empty():
		vertical_label = str(visible_axes[1])
	_update_gizmo_axis("Gravity", vertical_label, _presented_direction(gravity_direction))
	_update_gizmo_axis("Depth", depth, _presented_direction(depth_direction))


func _pre_local_direction(signed_axis: String) -> Vector3:
	var exact_visible_axes: Array = _orientation_basis_snapshot.get("visible_axes", ["+X", "+Y", "+Z"])
	# The combined Live-4D setter replaces visible_axes with resolved labels, so
	# recover the exact pre-L slots from the authoritative signed slot snapshot.
	var slots: Array = _orientation_basis_snapshot.get("slots", [])
	if slots.size() == 4:
		exact_visible_axes = [
			_signed_slot_label(int(slots[0])),
			_signed_slot_label(int(slots[1])),
			_signed_slot_label(int(slots[2])),
		]
	var horizontal_axis := str(exact_visible_axes[0])
	var depth_axis := str(exact_visible_axes[2])
	if signed_axis == horizontal_axis:
		return Vector3.RIGHT
	if signed_axis == _opposite_signed_axis(horizontal_axis):
		return Vector3.LEFT
	if signed_axis == depth_axis:
		return Vector3.BACK
	if signed_axis == _opposite_signed_axis(depth_axis):
		return Vector3.FORWARD
	return Vector3.ZERO


func _presented_direction(direction: Vector3) -> Vector3:
	if not _horizontal_reflection_active or _world_presentation_root == null:
		return direction
	return _world_presentation_root.transform.basis * direction


func _update_gizmo_axis(slot: String, label_text: String, direction: Vector3) -> void:
	var shaft := _orientation_gizmo.get_node_or_null("%sAxis" % slot) as MeshInstance3D
	var arrow := _orientation_gizmo.get_node_or_null("%sArrow" % slot) as MeshInstance3D
	var label := _orientation_gizmo.get_node_or_null("%sLabel" % slot) as Label3D
	var available := direction.length_squared() > 0.000001
	if shaft != null:
		shaft.visible = available
	if arrow != null:
		arrow.visible = available
	if label != null:
		label.visible = available
	if not available:
		_orientation_axis_snapshot[slot.to_lower()] = {
			"signed_axis": label_text,
			"presented_direction": Vector3.ZERO,
			"available": false,
		}
		return
	var color := ReplayVisuals.axis_color(label_text)
	if shaft != null:
		shaft.position = direction * GIZMO_SHAFT_OFFSET
		shaft.quaternion = _axis_quaternion(direction)
		shaft.material_override = _gizmo_material(Color.WHITE if INDICATOR_VIEWS[slot] == _hovered_view else color)
		shaft.set_meta("signed_axis", label_text)
	if arrow != null:
		arrow.position = direction * GIZMO_HEAD_OFFSET
		arrow.quaternion = _axis_quaternion(direction)
		arrow.material_override = _gizmo_material(Color.WHITE if INDICATOR_VIEWS[slot] == _hovered_view else color)
		arrow.set_meta("signed_axis", label_text)
	if label != null:
		label.text = label_text
		label.modulate = color
		label.position = direction * GIZMO_LABEL_OFFSET
		label.set_meta("signed_axis", label_text)
	_orientation_axis_snapshot[slot.to_lower()] = {
		"signed_axis": label_text,
		"presented_direction": direction,
		"available": true,
	}


func _signed_slot_label(signed_slot: int) -> String:
	var names := ["X", "Y", "Z", "W"]
	var index := absi(signed_slot) - 1
	return "" if index < 0 or index >= names.size() else ("+" if signed_slot > 0 else "-") + names[index]


func _opposite_signed_axis(signed_axis: String) -> String:
	if signed_axis.begins_with("+"):
		return "-" + signed_axis.substr(1)
	if signed_axis.begins_with("-"):
		return "+" + signed_axis.substr(1)
	return signed_axis


func _canonical_axis_direction(signed_axis: String) -> Vector3:
	match signed_axis:
		"+X": return Vector3.RIGHT
		"-X": return Vector3.LEFT
		"+Y": return Vector3.UP
		"-Y": return Vector3.DOWN
		"+Z": return Vector3.BACK
		"-Z": return Vector3.FORWARD
		_: return Vector3.ZERO


func _axis_quaternion(direction: Vector3) -> Quaternion:
	return Quaternion(Vector3.RIGHT, PI) if direction.dot(Vector3.UP) < -0.999 else Quaternion(Vector3.UP, direction)


func _gizmo_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.no_depth_test = true
	return material


func _update_orientation_gizmo() -> void:
	if _orientation_gizmo == null or _camera == null or not _orientation_gizmo.visible:
		return
	var aspect := _viewport_aspect()
	var camera_transform := _camera.get_camera_transform()
	var right := camera_transform.basis.x
	var up := camera_transform.basis.y
	var forward := -camera_transform.basis.z
	_orientation_gizmo.global_position = (
		camera_transform.origin
		+ forward * ORIENTATION_GIZMO_CAMERA_DEPTH
		- right * _camera.size * aspect * ORIENTATION_GIZMO_EDGE_OFFSET
		- up * _camera.size * ORIENTATION_GIZMO_EDGE_OFFSET
	)
	_orientation_gizmo.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * _camera.size * ORIENTATION_GIZMO_SCREEN_SCALE)


# Fitting the collection AABB solves for a span the render never draws: the
# slice row is counter-rotated in world Y so it presents level, so the union's
# leftmost-X/topmost-Y corners are phantom. Projecting each drawn box and
# unioning in SCREEN space measures the geometry that actually exists. The AABB
# remains the fallback for callers that have no per-box geometry to offer.
func _projected_orthographic_size(
	min_pos: Vector3,
	max_pos: Vector3,
	yaw: float,
	pitch: float,
	margin: float,
	content_boxes: Array = []
) -> float:
	var span := _projected_span(min_pos, max_pos, yaw, pitch, content_boxes)
	var aspect := _viewport_aspect()
	return maxf(span.y, span.x / maxf(aspect, 0.001)) * margin


func _projected_span(min_pos: Vector3, max_pos: Vector3, yaw: float, pitch: float, content_boxes: Array = []) -> Vector2:
	var projected_min := Vector2(INF, INF)
	var projected_max := Vector2(-INF, -INF)
	var boxes: Array = []
	for box in content_boxes:
		var box_min = box.get("min", null)
		var box_max = box.get("max", null)
		if box_min is Vector3 and box_max is Vector3:
			boxes.append([box_min, box_max])
	if boxes.is_empty():
		boxes.append([min_pos, max_pos])
	for box in boxes:
		for corner in _box_corners(box[0], box[1]):
			var projected := _project_for_fit(corner, yaw, pitch, _current_roll)
			projected_min.x = minf(projected_min.x, projected.x)
			projected_min.y = minf(projected_min.y, projected.y)
			projected_max.x = maxf(projected_max.x, projected.x)
			projected_max.y = maxf(projected_max.y, projected.y)
	return projected_max - projected_min


func _box_corners(min_pos: Vector3, max_pos: Vector3) -> Array:
	return [
		Vector3(min_pos.x, min_pos.y, min_pos.z),
		Vector3(min_pos.x, min_pos.y, max_pos.z),
		Vector3(min_pos.x, max_pos.y, min_pos.z),
		Vector3(min_pos.x, max_pos.y, max_pos.z),
		Vector3(max_pos.x, min_pos.y, min_pos.z),
		Vector3(max_pos.x, min_pos.y, max_pos.z),
		Vector3(max_pos.x, max_pos.y, min_pos.z),
		Vector3(max_pos.x, max_pos.y, max_pos.z),
	]


# Screen-space projection for fitting, built from the same basis _update_camera
# installs. The previous hand-rolled yaw/pitch rotation dropped roll entirely,
# so the fit measured a different frame than the one that renders and solved
# for a span the camera never shows.
func _project_for_fit(point: Vector3, yaw: float, pitch: float, roll: float = 0.0) -> Vector2:
	var basis := _view_basis(yaw, pitch, roll)
	return Vector2(point.dot(basis.x), point.dot(basis.y))


static func _fit_camera_basis(yaw: float, pitch: float, roll: float) -> Basis:
	var horizontal_radius := cos(pitch)
	var offset := Vector3(sin(yaw) * horizontal_radius, sin(pitch), cos(yaw) * horizontal_radius)
	if offset.length_squared() < 0.000001:
		return Basis.IDENTITY
	# Camera sits at focus + offset and looks back at focus, as _update_camera does.
	var forward := (-offset).normalized()
	var rolled_up := (Basis(forward, roll) * Vector3.UP)
	# Godot cameras look down local -Z, so +Z is the reverse of the view direction.
	var basis_z := -forward
	if absf(rolled_up.dot(basis_z)) > 0.9999:
		rolled_up = Vector3.FORWARD if absf(basis_z.y) > 0.9 else Vector3.UP
	var basis_x := rolled_up.cross(basis_z).normalized()
	var basis_y := basis_z.cross(basis_x).normalized()
	return Basis(basis_x, basis_y, basis_z)


func _viewport_aspect() -> float:
	var viewport := _camera.get_viewport()
	if viewport == null:
		return FALLBACK_ASPECT
	var rect := viewport.get_visible_rect()
	if rect.size.y <= 0.0:
		return FALLBACK_ASPECT
	return maxf(rect.size.x / rect.size.y, MIN_ASPECT)
