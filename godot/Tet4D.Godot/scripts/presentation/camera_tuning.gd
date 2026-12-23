extends RefCounted

class_name CameraTuning

# Reads camera tuning from config/camera_tuning.json: view angles, orbit, zoom,
# framing, 4D steps, the orientation indicator and preferred-view persistence.
# Code never carries its own copy of a value: a missing or invalid entry is
# reported loudly and yields NAN, and test_camera_tuning.gd validates the
# shipped file. Keys ending in _deg are degrees; angle() returns radians.

const CONFIG_PATH := "res://config/camera_tuning.json"
const SUPPORTED_SCHEMA_VERSION := 1
const REQUIRED_NUMBERS := [
	"views.replay.yaw_deg",
	"views.replay.pitch_deg",
	"views.iso.yaw_deg",
	"views.iso.pitch_deg",
	"views.opposite_iso.yaw_deg",
	"views.opposite_iso.pitch_deg",
	"views.top.pitch_deg",
	"views.live_4d.yaw_deg",
	"views.live_4d.pitch_deg",
	"orbit.outer_pitch_limit_rad",
	"orbit.sensitivity",
	"orbit.interpolation_rate",
	"zoom.sensitivity",
	"pan.key_step_viewport",
	"hold.delay_s",
	"hold.yaw_deg_per_s",
	"hold.pitch_deg_per_s",
	"hold.pan_viewport_per_s",
	"hold.zoom_steps_per_s",
	"orientation_status.flat_deg",
	"orientation_status.vertical_threshold",
	"orientation_status.depth_threshold",
	"distance.min",
	"distance.initial",
	"distance.max",
	"distance.per_extent",
	"distance.padding",
	"orthographic.min_size",
	"orthographic.initial_size",
	"orthographic.max_size",
	"fit.default_margin",
	"fit.live_2d_margin",
	"fit.live_3d_margin",
	"fit.live_4d_margin",
	"fit.live_2d_spawn_headroom_rows",
	"fit.anchor_clearance",
	"fit.min_height",
	"fit.fallback_aspect_width",
	"fit.fallback_aspect_height",
	"fit.min_aspect",
	"live_4d_steps.yaw_deg",
	"live_4d_steps.pitch_deg",
	"live_4d_steps.roll_deg",
	"live_4d_steps.matrix_scroll",
	"orientation_gizmo.screen_scale",
	"orientation_gizmo.edge_offset",
	"orientation_gizmo.camera_depth",
	"orientation_gizmo.pick_radius_ratio",
	"orientation_gizmo.shaft_radius",
	"orientation_gizmo.shaft_length",
	"orientation_gizmo.shaft_offset",
	"orientation_gizmo.head_radius",
	"orientation_gizmo.head_length",
	"orientation_gizmo.head_offset",
	"orientation_gizmo.label_offset",
	"orientation_gizmo.label_pixel_size",
	"orientation_gizmo.label_font_size",
	"orientation_gizmo.label_outline_size",
	"persistence.preferred_view_max_bytes",
]
# Values that must be strictly positive for the camera to work at all.
const POSITIVE_NUMBERS := [
	"orbit.outer_pitch_limit_rad",
	"orbit.sensitivity",
	"orbit.interpolation_rate",
	"zoom.sensitivity",
	"pan.key_step_viewport",
	"hold.delay_s",
	"hold.yaw_deg_per_s",
	"hold.pitch_deg_per_s",
	"hold.pan_viewport_per_s",
	"hold.zoom_steps_per_s",
	"orientation_status.flat_deg",
	"orientation_status.vertical_threshold",
	"orientation_status.depth_threshold",
	"distance.min",
	"distance.per_extent",
	"orthographic.min_size",
	"fit.default_margin",
	"fit.live_2d_margin",
	"fit.live_3d_margin",
	"fit.live_4d_margin",
	"fit.min_height",
	"fit.fallback_aspect_width",
	"fit.fallback_aspect_height",
	"fit.min_aspect",
	"live_4d_steps.yaw_deg",
	"live_4d_steps.pitch_deg",
	"live_4d_steps.roll_deg",
	"live_4d_steps.matrix_scroll",
	"orientation_gizmo.screen_scale",
	"orientation_gizmo.camera_depth",
	"orientation_gizmo.pick_radius_ratio",
	"orientation_gizmo.shaft_radius",
	"orientation_gizmo.shaft_length",
	"orientation_gizmo.head_radius",
	"orientation_gizmo.head_length",
	"orientation_gizmo.label_pixel_size",
	"orientation_gizmo.label_font_size",
	"persistence.preferred_view_max_bytes",
]
# Each pair must satisfy first <= second.
const ORDERED_PAIRS := [
	["distance.min", "distance.initial"],
	["distance.initial", "distance.max"],
	["orthographic.min_size", "orthographic.initial_size"],
	["orthographic.initial_size", "orthographic.max_size"],
]
# Counts and sizes that Godot takes as integers.
const WHOLE_NUMBERS := [
	"orientation_gizmo.label_font_size",
	"orientation_gizmo.label_outline_size",
	"persistence.preferred_view_max_bytes",
]

static var _data = null


static func number(path: String) -> float:
	var found = _lookup(_config(), path)
	if typeof(found) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(found)):
		push_error("%s: %s is missing or not a finite number" % [CONFIG_PATH, path])
		return NAN
	return float(found)


static func integer(path: String) -> int:
	return int(number(path))


# A configured angle in radians. The file holds degrees.
static func angle(path: String) -> float:
	return deg_to_rad(number(path))


# Every failure in the given document (the shipped file when data is null).
static func validate(data = null) -> Array:
	var document = _config() if data == null else data
	if not (document is Dictionary) or (document as Dictionary).is_empty():
		return ["%s did not load as a JSON object" % CONFIG_PATH]
	var failures: Array = []
	var version = _lookup(document, "schema_version")
	if typeof(version) not in [TYPE_FLOAT, TYPE_INT] or int(version) != SUPPORTED_SCHEMA_VERSION:
		failures.append("schema_version must be %d" % SUPPORTED_SCHEMA_VERSION)
	var values := {}
	for path in REQUIRED_NUMBERS:
		var found = _lookup(document, path)
		if typeof(found) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(found)):
			failures.append("%s must be a finite number" % path)
			continue
		values[path] = float(found)
	for path in POSITIVE_NUMBERS:
		if values.has(path) and values[path] <= 0.0:
			failures.append("%s must be greater than zero" % path)
	for path in WHOLE_NUMBERS:
		if values.has(path) and values[path] != floorf(values[path]):
			failures.append("%s must be a whole number" % path)
	for pair in ORDERED_PAIRS:
		if values.has(pair[0]) and values.has(pair[1]) and values[pair[0]] > values[pair[1]]:
			failures.append("%s must not exceed %s" % pair)
	# The orbit must stop short of the poles, where yaw stops meaning anything.
	if values.has("orbit.outer_pitch_limit_rad") and values["orbit.outer_pitch_limit_rad"] >= PI * 0.5:
		failures.append("orbit.outer_pitch_limit_rad must stay below the vertical poles")
	for path in ["orientation_status.vertical_threshold", "orientation_status.depth_threshold"]:
		if values.has(path) and values[path] >= 1.0:
			failures.append("%s must stay below a unit direction's length" % path)
	if values.has("orientation_gizmo.pick_radius_ratio") and values["orientation_gizmo.pick_radius_ratio"] > 1.0:
		failures.append("orientation_gizmo.pick_radius_ratio must be a fraction of the indicator span")
	return failures


# Tests swap in an edited copy of the shipped document, then call reload().
static func use_document(document: Dictionary) -> void:
	_data = document


static func reload() -> void:
	_data = null


static func shipped_document() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	return parsed if parsed is Dictionary else {}


static func _config() -> Dictionary:
	if _data == null:
		_data = shipped_document()
		if (_data as Dictionary).is_empty():
			push_error("%s could not be read as a JSON object" % CONFIG_PATH)
	return _data


static func _lookup(document, path: String):
	var node = document
	for key in path.split("."):
		if not (node is Dictionary) or not (node as Dictionary).has(key):
			return null
		node = (node as Dictionary)[key]
	return node
