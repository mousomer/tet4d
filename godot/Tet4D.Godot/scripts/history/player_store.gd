extends RefCounted

const DAILY_PREFIX := "short-"
const PROFILE_INDEX := "profiles.json"
# An unreadable daily file is set aside under this suffix, and its day restarts.
const DAMAGED_SUFFIX := ".damaged"
const Safe = preload("res://scripts/persistence/persistent_file_replacement.gd")
const MAX_ALIAS_LENGTH := 40
signal changing(previous: Dictionary, discard: bool)
signal changed
var root: String
var players := {}
var active := ""
var error := ""
var blocked := false


static func uuid() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var s := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [s.left(8), s.substr(8,4), s.substr(12,4), s.substr(16,4), s.right(12)]


static func valid_id(id: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
	return regex.search(id) != null


static func valid_record(stem: String) -> bool:
	if not stem.begins_with(DAILY_PREFIX): return valid_id(stem)
	var daily := RegEx.new()
	daily.compile("^"+DAILY_PREFIX+"[0-9]{4}-[0-9]{2}-[0-9]{2}$")
	return daily.search(stem) != null


func _init(path := "user://players") -> void:
	root = path
	var index := Safe.readable_path(root.path_join(PROFILE_INDEX))
	if not FileAccess.file_exists(index):
		return
	var parsed := JSON.new()
	blocked = true
	error = "Unable to load profiles. Restore profiles.json and reopen."
	if parsed.parse(FileAccess.get_file_as_string(index)) != OK or not parsed.data is Dictionary:
		return
	var data: Dictionary = parsed.data
	if not data.get("players") is Dictionary or not data.get("active") is String:
		return
	for id in data.players:
		var row = data.players[id]
		if not valid_id(id) or not row is Dictionary or row.get("id") != id or not row.get("alias") is String or not row.get("record") is bool or not row.get("sync") is bool or not row.get("owner") is String:
			return
	if data.active != "" and not data.players.has(data.active):
		return
	players = data.players
	active = data.active
	blocked = false
	error = ""


func current() -> Dictionary:
	return players.get(active, {}).duplicate(true)


func _save(rows: Dictionary, selected: String) -> bool:
	if blocked:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	var result := Safe.write_text(root.path_join(PROFILE_INDEX), JSON.stringify({"players":rows,"active":selected}))
	if not result.ok:
		error = "Could not save profiles. Check available space and retry."
		return false
	var discard: bool = active == selected and active != "" and players[active].record and not rows[selected].record
	if active != selected or discard:
		changing.emit(current(), discard)
	players = rows
	active = selected
	error = ""
	changed.emit()
	return true


func create(alias: String) -> bool:
	if alias.strip_edges().is_empty():
		error = "Enter a display name."
		return false
	var id := uuid()
	var rows := players.duplicate(true)
	rows[id] = {"id":id, "alias":alias.strip_edges().left(MAX_ALIAS_LENGTH), "created":Time.get_datetime_string_from_system(true)+"Z", "record":true, "sync":false, "owner":""}
	return _save(rows,id)


func select(id: String) -> bool:
	return (id == "" or players.has(id)) and _save(players,id)


func edit(fields: Dictionary) -> bool:
	if active == "":
		return false
	var rows := players.duplicate(true)
	for key in fields:
		if key not in ["alias","record","sync","owner"]:
			return false
		if key == "alias":
			var alias := str(fields[key]).strip_edges().left(MAX_ALIAS_LENGTH)
			if alias.is_empty():
				error = "Enter a display name."
				return false
			rows[active].alias = alias
			continue
		if key == "owner" and (not valid_id(fields.owner) or rows[active].owner not in ["",fields.owner]):
			error = "This profile belongs to another account."
			return false
		rows[active][key] = fields[key]
	return _save(rows,active)


func remove_current() -> bool:
	var id := active
	if id.is_empty():
		return false
	var rows := players.duplicate(true)
	rows.erase(id)
	if not _save(rows,""):
		return false
	return _remove_history(id)


func remove_owner(subject: String) -> bool:
	if not valid_id(subject): return false
	var rows := players.duplicate(true)
	var ids := []
	for id in players:
		if players[id].owner == subject:
			ids.append(id)
			rows.erase(id)
	if not _save(rows,"" if active in ids else active): return false
	var ok := true
	for id in ids:
		if not _remove_history(id): ok = false
	return ok


func _remove_history(id: String) -> bool:
	var path := root.path_join(id)
	# A user:// path given to DirAccess can list the project root instead; globalize it.
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(path)) if DirAccess.dir_exists_absolute(path) else []:
		var record: String = file
		# Copies left by an interrupted save or a damaged day hold history too.
		for suffix in [DAMAGED_SUFFIX, Safe.TEMPORARY_SUFFIX, Safe.BACKUP_SUFFIX]:
			record = record.trim_suffix(suffix)
		if not record.ends_with(".json") or not valid_record(record.get_basename()):
			continue
		if DirAccess.remove_absolute(path.path_join(file)) != OK:
			error = "Could not remove all local files."
			return false
	if DirAccess.dir_exists_absolute(path):
		DirAccess.remove_absolute(path)
	return true


# Classroom sign-in must never claim a local or guest profile.
func open_for_owner(subject: String) -> bool:
	if not valid_id(subject):
		return false
	for id in players:
		if players[id].owner == subject:
			return select(id)
	var id := uuid()
	var rows := players.duplicate(true)
	rows[id] = {"id":id, "alias":"Student", "created":Time.get_datetime_string_from_system(true)+"Z",
		"record":true, "sync":false, "owner":subject}
	return _save(rows,id)
