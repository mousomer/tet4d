extends RefCounted

const Replacement = preload("res://scripts/persistence/persistent_file_replacement.gd")
const LocalOrientation = preload("res://scripts/presentation/slice_local_orientation.gd")
const CameraConfig = preload("res://scripts/presentation/camera_preset.gd")
const VERSION := 1
# A view that turns freely (2D's, every Explore view and the Play tilt trial's)
# stores pitch over the whole revolution as version 2. Version 1 records keep
# the pitch range they were saved under.
const FREE_VIEW_VERSION := 2

var directory := "user://"
# Explore keeps its own records: an upside-down view must never open in Play,
# whose 3D and 4D pitch is bounded.
var explore := false
# The Play tilt trial's 3D and 4D views, kept apart for the same reason: turning
# the trial off finds Play's own saved views as they were.
var tilt_trial := false


func path(dimension: int) -> String:
	return directory.path_join("preferred_view_%s%dd.json" % [_scope(), dimension])


func _scope() -> String:
	return "explore_" if explore else ("tilt_trial_" if tilt_trial else "")


func exists(dimension: int) -> bool:
	return FileAccess.file_exists(path(dimension))


func read(dimension: int) -> Dictionary:
	if not exists(dimension):
		return {}
	var file := FileAccess.open(path(dimension), FileAccess.READ)
	if file == null or file.get_length() > CameraConfig.preferred_view_max_bytes():
		return {}
	var data = JSON.parse_string(file.get_as_text())
	return data if matches_camera_schema(data, dimension, explore or tilt_trial) else {}


static func matches_camera_schema(data: Variant, dimension: int, turns_freely: bool = false) -> bool:
	if dimension not in [2, 3, 4] or not data is Dictionary or data.size() != 4:
		return false
	for key in ["version", "dimension", "yaw", "pitch"]:
		if typeof(data.get(key)) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(data[key]):
			return false
	var free: bool = (dimension == 2 or turns_freely) and data.version == FREE_VIEW_VERSION
	if not free and (data.version != VERSION or turns_freely):
		return false
	if data.dimension != dimension or absf(data.yaw) > PI:
		return false
	if free:
		return absf(data.pitch) <= PI
	if dimension == 4:
		return data.pitch >= LocalOrientation.NORMAL_GAMEPLAY_MIN_PITCH_RAD and data.pitch <= LocalOrientation.NORMAL_GAMEPLAY_MAX_PITCH_RAD
	return absf(data.pitch) <= CameraConfig.outer_pitch_limit_rad()


func save(dimension: int, yaw: float, pitch: float, replace: bool) -> bool:
	var data := {"version": VERSION, "dimension": dimension, "yaw": wrapf(yaw, -PI, PI), "pitch": pitch}
	if dimension == 2 or explore or tilt_trial:
		data["version"] = FREE_VIEW_VERSION
		data["pitch"] = wrapf(pitch, -PI, PI)
	if not matches_camera_schema(data, dimension, explore or tilt_trial):
		return false
	# read() rejects files over the byte budget, so never write one: check before
	# replacement leaves the previous file and creates no temporary file.
	var text := JSON.stringify(data, "", true, true)
	if text.to_utf8_buffer().size() > CameraConfig.preferred_view_max_bytes():
		return false
	return Replacement.write_text(path(dimension), text, replace).get("ok", false)


func clear(dimension: int) -> bool:
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path(dimension))) == OK
