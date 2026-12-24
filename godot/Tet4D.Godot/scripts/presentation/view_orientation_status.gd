extends RefCounted

class_name ViewOrientationStatus

# The board-corner words for a turned board. Every line comes from directions
# measured on the drawn board in camera space (x right, y up, z toward the
# viewer), never from the angles alone; thresholds live in camera_tuning.json.
const CameraTuningScript = preload("res://scripts/presentation/camera_tuning.gd")
const COMPASS := ["→", "↗", "↑", "↖", "←", "↙", "↓", "↘"]


# down: the board's own downward direction as drawn.
static func upright_line(down: Vector3) -> String:
	if absf(down.y) <= CameraTuningScript.number("orientation_status.vertical_threshold"):
		return ""
	return "Upright" if down.y < 0.0 else "Inverted"


static func down_line(down: Vector3) -> String:
	if points_along_sight(down):
		return "Down toward you" if down.z > 0.0 else "Down away from you"
	return "Down %s" % arrow(down)


static func arrow(direction: Vector3) -> String:
	return COMPASS[posmod(roundi(Vector2(direction.x, direction.y).angle() / (PI * 0.25)), COMPASS.size())]


static func angle_lines(yaw: float, pitch: float) -> Array:
	return ["Yaw %d°" % _degrees(yaw), "Pitch %d°" % _degrees(pitch)]


# Edge-on to the screen: drawn with no length, so only depth tells it apart.
static func points_along_sight(direction: Vector3) -> bool:
	return Vector2(direction.x, direction.y).length() < CameraTuningScript.number("orientation_status.depth_threshold")


# Explore 3D and 4D. down_through_slices: down runs along the slice axis, so
# each step down is the next Y slice, drawn to the side. forward is where the
# Forward key moves the object.
static func describe_solid(down: Vector3, down_through_slices: bool, forward: Vector3, forward_key: String, yaw: float, pitch: float) -> String:
	var parts: Array = []
	if down_through_slices:
		parts.append("Down %s Y slice +1" % arrow(down))
	elif points_along_sight(down):
		parts.append("Plan" if down.z < 0.0 else "Bottom")
		parts.append(down_line(down))
	else:
		parts.append(upright_line(down))
		parts.append(down_line(down))
	if forward.z > CameraTuningScript.number("orientation_status.vertical_threshold"):
		parts.append("%s comes toward you" % forward_key)
	parts.append_array(angle_lines(yaw, pitch))
	return "\n".join(parts.filter(func(line): return not str(line).is_empty()))


# Half a turn reads 180, never -180.
static func _degrees(angle: float) -> int:
	var degrees := roundi(rad_to_deg(wrapf(angle, -PI, PI)))
	return 180 if degrees == -180 else degrees
