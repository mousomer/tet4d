extends RefCounted

# Which one-time notices the player has closed. This is history, not a
# preference, so it stays out of the settings registry: every registry setting
# is part of each design preset and its export.

const Replacement = preload("res://scripts/persistence/persistent_file_replacement.gd")
const FILE_NAME := "seen_controls_notices.json"

var directory := "user://"
var _seen: Array = []
var _loaded := false


func path() -> String:
	return directory.path_join(FILE_NAME)


# A missing or damaged file means nothing was seen: the notice shows again.
func seen() -> Array:
	if not _loaded:
		_loaded = true
		var data = JSON.parse_string(FileAccess.get_file_as_string(path())) if FileAccess.file_exists(path()) else null
		if data is Array:
			_seen = data.filter(func(id): return id is String)
	return _seen.duplicate()


# A failed write still counts for this run.
func remember(id: String) -> bool:
	if id not in seen():
		_seen.append(id)
	return Replacement.write_text(path(), JSON.stringify(_seen), true).get("ok", false)
