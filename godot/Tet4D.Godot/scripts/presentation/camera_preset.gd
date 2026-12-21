extends RefCounted

class_name CameraPreset

# Presentation-only camera shortcuts.  These values deliberately contain no
# signed 4D basis or gameplay state; ControlFrameMapping quantizes the yaw.
const ISO := "iso"
const FRONT := "front"
const SIDE := "side"
const BACK := "back"
const TOP := "top"
const OPPOSITE_ISO := "opposite_iso"
const CameraTuningScript = preload("res://scripts/presentation/camera_tuning.gd")

# Front, Side and Back are the cardinal directions. Iso, Top and Opposite Iso
# are tuning and come from config/camera_tuning.json.
static var PRESETS := {
	ISO: {"id": ISO, "label": "Iso", "yaw": CameraTuningScript.angle("views.iso.yaw_deg"), "pitch": CameraTuningScript.angle("views.iso.pitch_deg")},
	FRONT: {"id": FRONT, "label": "Front", "yaw": 0.0, "pitch": 0.0},
	SIDE: {"id": SIDE, "label": "Side", "yaw": PI * 0.5, "pitch": 0.0},
	BACK: {"id": BACK, "label": "Back", "yaw": PI, "pitch": 0.0},
	TOP: {"id": TOP, "label": "Top", "yaw": 0.0, "pitch": CameraTuningScript.angle("views.top.pitch_deg")},
	OPPOSITE_ISO: {"id": OPPOSITE_ISO, "label": "Opposite Iso", "yaw": CameraTuningScript.angle("views.opposite_iso.yaw_deg"), "pitch": CameraTuningScript.angle("views.opposite_iso.pitch_deg")},
}


static func outer_pitch_limit_rad() -> float:
	return CameraTuningScript.number("orbit.outer_pitch_limit_rad")


static func clamp_outer_pitch(pitch: float) -> float:
	var limit := outer_pitch_limit_rad()
	return clampf(pitch, -limit, limit)


static func indicator_pick_radius_ratio() -> float:
	return CameraTuningScript.number("orientation_gizmo.pick_radius_ratio")


static func preferred_view_max_bytes() -> int:
	return CameraTuningScript.integer("persistence.preferred_view_max_bytes")


static func ids() -> Array:
	return [ISO, FRONT, SIDE, BACK, TOP, OPPOSITE_ISO]


static func definition(id: String) -> Dictionary:
	return PRESETS.get(id, {}).duplicate(true)


static func label(id: String) -> String:
	return str(definition(id).get("label", id))


static func is_known(id: String) -> bool:
	return PRESETS.has(id)
