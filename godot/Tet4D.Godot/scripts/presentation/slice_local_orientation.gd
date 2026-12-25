extends RefCounted

class_name SliceLocalOrientation

# The actual fitted-view semantic-Forward proof includes the residual yaw
# between continuous L.local_yaw and its nearest-quarter resolver frame. Its
# strict all-yaw pitch interval is approximately (-42.480, +86.240) degrees.
# The asymmetric product range expands Top to +80 degrees and retains the round
# -40-degree lower limit, staying strictly inside the all-yaw safe interval.
# Only Play under Tilt Lock is bounded: Explore, and Play without it, turn freely through
# set_explore_angles().
const NORMAL_GAMEPLAY_MIN_PITCH_RAD := -PI * 2.0 / 9.0  # -40 degrees.
const NORMAL_GAMEPLAY_MAX_PITCH_RAD := PI * 4.0 / 9.0  # +80 degrees.

# Shared, presentation-only orientation for the centred contents of every 4D
# slice. This state is deliberately independent of exact SliceBasis4D state,
# layout anchors, CameraRig framing, and deterministic gameplay identity.
var local_yaw := 0.0
var local_pitch := 0.0
# The yaw of the level axis pitch turns about. Play keeps displayed-local
# Right (0). A free view uses the outer camera's own right axis, so a tilt goes
# straight up or down the screen and can reach a true view from above or below.
var tilt_axis_yaw := 0.0
const QuarterTurnAngleScript = preload("res://scripts/presentation/quarter_turn_angle.gd")
var _yaw_quarters := QuarterTurnAngleScript.new()
var _pitch_quarters := QuarterTurnAngleScript.new()


func _init(yaw_radians: float = 0.0, pitch_radians: float = 0.0) -> void:
	local_yaw = yaw_radians
	local_pitch = pitch_radians


func set_angles(yaw_radians: float, pitch_radians: float) -> void:
	local_yaw = yaw_radians
	local_pitch = pitch_radians


func set_normal_gameplay_angles(yaw_radians: float, pitch_radians: float) -> void:
	local_yaw = wrapf(yaw_radians, -PI, PI)
	local_pitch = clampf(
		pitch_radians,
		NORMAL_GAMEPLAY_MIN_PITCH_RAD,
		NORMAL_GAMEPLAY_MAX_PITCH_RAD
	)


# A free view goes through both poles: angles stay within one revolution, never
# within a limit.
func set_explore_angles(yaw_radians: float, pitch_radians: float) -> void:
	local_yaw = wrapf(yaw_radians, -PI, PI)
	local_pitch = wrapf(pitch_radians, -PI, PI)


# [yaw, pitch] exactly 90 degrees on. Four turns return exactly, which a
# Vector2's 32-bit parts would not.
func quarter_turned(yaw: bool, direction: int) -> Array:
	if yaw:
		return [_yaw_quarters.turned(local_yaw, direction), local_pitch]
	return [local_yaw, _pitch_quarters.turned(local_pitch, direction)]


func active_yaw_basis() -> Basis:
	# F(theta): continuous active orientation of the semantic displayed local
	# frame, expressed in pre-L coordinates.
	return Basis(Vector3.UP, -local_yaw)


func passive_yaw_basis() -> Basis:
	# R(theta) = F(theta)^-1: continuous passive transform from pre-L
	# coordinates into the fixed displayed local board frame.
	return Basis(Vector3.UP, local_yaw)


func pitch_basis() -> Basis:
	# Pitch is a visual tilt about the level tilt axis. It remains separate
	# from the yaw-only command frame.
	return Basis(Vector3.RIGHT.rotated(Vector3.UP, tilt_axis_yaw), local_pitch)


func passive_render_basis() -> Basis:
	# Coordinates are first transformed by passive yaw, then tilted about the
	# already selected displayed-local horizontal axis.
	return pitch_basis() * passive_yaw_basis()


func orient_local_point(centered_local_point: Vector3) -> Vector3:
	return passive_render_basis() * centered_local_point


static func normal_gameplay_extent_envelope(local_extent: Vector3) -> Vector3:
	# Yaw spans the full circle, so either local horizontal axis may contribute
	# to displayed X or Z. Pitch then mixes that horizontal diagonal with Y.
	# This conservative, shape-derived envelope is stable for a board shape and
	# never makes anchors breathe while the player drags.
	var extent := local_extent.abs()
	var horizontal_diagonal := Vector2(extent.x, extent.z).length()
	var height := _maximum_mixed_extent(
		extent.y,
		horizontal_diagonal,
		NORMAL_GAMEPLAY_MIN_PITCH_RAD,
		NORMAL_GAMEPLAY_MAX_PITCH_RAD
	)
	var depth := _maximum_mixed_extent(
		horizontal_diagonal,
		extent.y,
		NORMAL_GAMEPLAY_MIN_PITCH_RAD,
		NORMAL_GAMEPLAY_MAX_PITCH_RAD
	)
	return Vector3(horizontal_diagonal, height, depth)


static func _maximum_mixed_extent(cosine_extent: float, sine_extent: float, minimum_pitch: float, maximum_pitch: float) -> float:
	var candidates := [minimum_pitch, 0.0, maximum_pitch]
	var optimum := atan2(sine_extent, cosine_extent)
	for signed_optimum in [-optimum, optimum]:
		if signed_optimum >= minimum_pitch and signed_optimum <= maximum_pitch:
			candidates.append(signed_optimum)
	var maximum := 0.0
	for pitch in candidates:
		maximum = maxf(maximum, absf(cos(pitch)) * cosine_extent + absf(sin(pitch)) * sine_extent)
	return maximum


func snapshot() -> Dictionary:
	return {
		"local_yaw": local_yaw,
		"local_pitch": local_pitch,
	}
