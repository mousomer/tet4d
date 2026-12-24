extends RefCounted

# Whether Explore's movement keys follow the view or the board. It exists only
# once the player has chosen, and is separate from Play's own setting.

const Replacement = preload("res://scripts/persistence/persistent_file_replacement.gd")
const Mapping = preload("res://scripts/presentation/control_frame_mapping.gd")
const FILE_NAME := "explore_movement_frame.json"
const VERSION := 1

var directory := "user://"


func path() -> String:
	return directory.path_join(FILE_NAME)


# A missing, damaged or unknown record means the player has not chosen: View.
func read() -> String:
	if not FileAccess.file_exists(path()):
		return Mapping.FRAME_RELATIVE
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path())) != OK:
		return Mapping.FRAME_RELATIVE
	var data = parser.data
	if not data is Dictionary or data.size() != 2 or not data.get("version") is float or data.version != VERSION or not data.get("frame") is String:
		return Mapping.FRAME_RELATIVE
	return Mapping.normalize_frame(data.frame)


func save(frame: String) -> bool:
	if frame not in [Mapping.FRAME_RELATIVE, Mapping.FRAME_ABSOLUTE]:
		return false
	return Replacement.write_text(path(), JSON.stringify({"version": VERSION, "frame": frame}), true).get("ok", false)
