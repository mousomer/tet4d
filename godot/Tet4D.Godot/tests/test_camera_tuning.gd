extends RefCounted

# config/camera_tuning.json holds every camera tuning value; code holds none.
# The shipped file must validate, the validator must catch broken documents,
# and the camera rig, presets and preferred-view store must use the configured
# values.

const TuningScript = preload("res://scripts/presentation/camera_tuning.gd")
const CameraRigScript = preload("res://scripts/rendering/camera_rig.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")


func run() -> Array:
	var failures: Array = []
	failures.append_array(TuningScript.validate())
	_check_broken_documents(failures)
	_check_consumers(failures)
	return failures


func _check_broken_documents(failures: Array) -> void:
	for broken in [
		["drop an angle", func(doc: Dictionary) -> void: doc["views"]["iso"].erase("yaw_deg"), "views.iso.yaw_deg"],
		["number as text", func(doc: Dictionary) -> void: doc["orbit"]["sensitivity"] = "fast", "orbit.sensitivity"],
		["negative size", func(doc: Dictionary) -> void: doc["distance"]["min"] = -doc["distance"]["min"], "distance.min"],
		["min above initial", func(doc: Dictionary) -> void: doc["orthographic"]["min_size"] = doc["orthographic"]["initial_size"] + doc["orthographic"]["min_size"], "orthographic.min_size"],
		["pitch reaches the pole", func(doc: Dictionary) -> void: doc["orbit"]["outer_pitch_limit_rad"] = PI * 0.5, "vertical poles"],
		["pick radius beyond span", func(doc: Dictionary) -> void: doc["orientation_gizmo"]["pick_radius_ratio"] = doc["orientation_gizmo"]["pick_radius_ratio"] + 1.0, "pick_radius_ratio"],
		["fractional font size", func(doc: Dictionary) -> void: doc["orientation_gizmo"]["label_font_size"] = doc["orientation_gizmo"]["label_font_size"] + 0.5, "label_font_size"],
		["unknown schema", func(doc: Dictionary) -> void: doc["schema_version"] = TuningScript.SUPPORTED_SCHEMA_VERSION + 1, "schema_version"],
	]:
		var document := TuningScript.shipped_document()
		(broken[1] as Callable).call(document)
		var found := TuningScript.validate(document)
		if not found.any(func(message: String) -> bool: return message.contains(str(broken[2]))):
			failures.append("validate() should report '%s' (%s), got %s" % [broken[2], broken[0], found])


func _check_consumers(failures: Array) -> void:
	var expected_angles := {
		"replay yaw": [CameraRigScript.PYTHON_DISPLAY_YAW_RAD, "views.replay.yaw_deg"],
		"replay pitch": [CameraRigScript.PYTHON_DISPLAY_PITCH_RAD, "views.replay.pitch_deg"],
		"live 3D yaw": [CameraRigScript.LIVE_3D_DISPLAY_YAW_RAD, "views.iso.yaw_deg"],
		"live 3D pitch": [CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD, "views.iso.pitch_deg"],
		"live 4D yaw": [CameraRigScript.LIVE_4D_DISPLAY_YAW_RAD, "views.live_4d.yaw_deg"],
		"live 4D pitch": [CameraRigScript.LIVE_4D_DISPLAY_PITCH_RAD, "views.live_4d.pitch_deg"],
		"4D yaw step": [CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD, "live_4d_steps.yaw_deg"],
		"Iso preset yaw": [float(CameraPresetScript.definition(CameraPresetScript.ISO).yaw), "views.iso.yaw_deg"],
		"Top preset pitch": [float(CameraPresetScript.definition(CameraPresetScript.TOP).pitch), "views.top.pitch_deg"],
		"Opposite Iso yaw": [float(CameraPresetScript.definition(CameraPresetScript.OPPOSITE_ISO).yaw), "views.opposite_iso.yaw_deg"],
	}
	for name in expected_angles:
		var pair: Array = expected_angles[name]
		if pair[0] != TuningScript.angle(pair[1]):
			failures.append("%s should come from %s" % [name, pair[1]])
	var expected_numbers := {
		"live 4D fit margin": [CameraRigScript.LIVE_4D_FIT_MARGIN, "fit.live_4d_margin"],
		"default fit margin": [CameraRigScript.DEFAULT_FIT_MARGIN, "fit.default_margin"],
		"initial orthographic size": [CameraRigScript.DEFAULT_ORTHOGRAPHIC_SIZE, "orthographic.initial_size"],
		"gizmo screen scale": [CameraRigScript.ORIENTATION_GIZMO_SCREEN_SCALE, "orientation_gizmo.screen_scale"],
		"pick radius": [CameraPresetScript.indicator_pick_radius_ratio(), "orientation_gizmo.pick_radius_ratio"],
		"outer pitch limit": [CameraPresetScript.outer_pitch_limit_rad(), "orbit.outer_pitch_limit_rad"],
	}
	for name in expected_numbers:
		var pair: Array = expected_numbers[name]
		if pair[0] != TuningScript.number(pair[1]):
			failures.append("%s should come from %s" % [name, pair[1]])
	if CameraPresetScript.preferred_view_max_bytes() != TuningScript.integer("persistence.preferred_view_max_bytes"):
		failures.append("preferred-view byte budget should come from persistence.preferred_view_max_bytes")
	if CameraRigScript.FALLBACK_ASPECT != TuningScript.number("fit.fallback_aspect_width") / TuningScript.number("fit.fallback_aspect_height"):
		failures.append("fallback aspect should come from fit.fallback_aspect_width and _height")
	var rig := CameraRigScript.new()
	for property in [["min_distance", "distance.min"], ["max_distance", "distance.max"], ["orbit_sensitivity", "orbit.sensitivity"], ["zoom_sensitivity", "zoom.sensitivity"], ["_target_distance", "distance.initial"]]:
		if rig.get(property[0]) != TuningScript.number(property[1]):
			failures.append("camera rig %s should come from %s" % property)
	rig.free()
