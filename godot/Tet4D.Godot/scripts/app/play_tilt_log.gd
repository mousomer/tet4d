extends RefCounted

# Play tilt trial (unified controls K6b): one line per upside-down spell, so
# recovery time and what was pressed meanwhile come from the game, not from a
# stopwatch. Only the trial writes it.

var path := "user://play_tilt_trial.jsonl"
var _spell := {}
var _last_turn := ""


# Called every frame of running play; a pause adds no time.
func watch(dimension: int, upside_down: bool, seconds: float) -> void:
	if not upside_down:
		finish("upright")
		return
	if _spell.is_empty():
		_spell = {"at": Time.get_datetime_string_from_system(true) + "Z", "dimension": dimension, "seconds": 0.0, "entered_by": _last_turn, "piece": {}, "rejected": {}, "view": {}, "held": {}, "mouse_degrees": 0.0}
	_spell.seconds += seconds


# kind is "piece" (accepted), "rejected" (a piece command that did nothing) or "view".
func count(kind: String, command: String) -> void:
	if kind == "view":
		_last_turn = command
	if not _spell.is_empty():
		_spell[kind][command] = int(_spell[kind].get(command, 0)) + 1


# A view key kept down: its press may predate the spell, so time it as well.
func hold(command: String, seconds: float) -> void:
	_last_turn = command
	if not _spell.is_empty():
		_spell.held[command] = float(_spell.held.get(command, 0.0)) + seconds


func drag(degrees: float) -> void:
	_last_turn = "mouse"
	if not _spell.is_empty():
		_spell.mouse_degrees += degrees


func finish(end: String) -> void:
	if _spell.is_empty():
		return
	var spell := _spell
	_spell = {}
	spell["end"] = end
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		push_warning("The tilt trial log could not be written: %s" % error_string(FileAccess.get_open_error()))
		return
	file.seek_end()
	file.store_line(JSON.stringify(spell))
