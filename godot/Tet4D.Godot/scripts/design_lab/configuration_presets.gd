extends RefCounted

# Local, typed records preserve integer seeds and the editor's Rect2 metadata.
# This is separate from the portable, appearance-only JSON profile library.
const Model = preload("res://scripts/ui/game_setup/game_setup_model.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const VERSION := 1
const MAX_BYTES := 1048576

var directory := "user://designer_configurations"


func _path(mode: String, title: String) -> String:
	return directory.path_join((mode + "/" + title).sha256_text() + ".cfg")


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES or file.get_length() < 4:
		return {}
	if file.get_32() != file.get_length() - 4:
		return {}
	file.seek(0)
	var record = file.get_var(false)
	return record if record is Dictionary else {}


func titles(mode: String) -> Array[String]:
	var result: Array[String] = []
	# A user:// path given to DirAccess can open the project root instead; globalize it.
	var folder := DirAccess.open(ProjectSettings.globalize_path(directory))
	if folder == null:
		return result
	for filename in folder.get_files():
		if filename.ends_with(".cfg"):
			var record := _read(directory.path_join(filename))
			if record.get("mode") == mode and record.get("title") is String:
				result.append(record.title)
	result.sort()
	return result


func save_new(title: String, state: Dictionary) -> Error:
	title = title.strip_edges()
	if title.is_empty() or title.length() > 80:
		return ERR_INVALID_PARAMETER
	var path := _path(state.mode, title)
	if FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	if error != OK:
		return error
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var record := state.duplicate(true)
	record.merge({"version": VERSION, "title": title}, true)
	file.store_var(record, false)
	file.flush()
	error = file.get_error()
	file.close()
	if error != OK or _read(path + ".tmp") != record:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))


# GameSetupModel delegates board validation to the native bridge.
# tet4d-semantic-boundary: allow adapter-routing
func load_validated(mode: String, title: String, registry) -> Dictionary:
	var record := _read(_path(mode, title))
	if record.get("version") != VERSION or record.get("mode") != mode or record.get("title") != title:
		return {}
	if not record.get("setup") is Dictionary or not record.get("profile") is Dictionary:
		return {}
	var model := Model.new()
	if not model.set_mode(mode):
		return {}
	for key in ["translation_frame", "rotation_frame"]:
		if record.setup.get(key) not in ["relative", "absolute"]:
			return {}
	# Store migration can silently repair invalid drafts. Reject any repair.
	model.apply_last_selected({mode: record.setup})
	if not model.validate_current_draft() or model.last_valid_entries()[mode] != record.setup:
		return {}
	var profile = Profile.from_snapshot(registry, record.profile)
	if not profile.contract_conforms() or not _keeps_saved_values(record.profile, profile.snapshot()):
		return {}
	return {"mode": mode, "setup": record.setup, "profile": profile.snapshot()}


# Settings added since the preset was saved take their defaults. Everything the
# preset did save must come through unchanged.
static func _keeps_saved_values(saved: Dictionary, loaded: Dictionary) -> bool:
	if not saved.get("values") is Dictionary:
		return false
	var comparable := loaded.duplicate(true)
	for setting_id in loaded.values:
		if not saved.values.has(setting_id):
			comparable.values.erase(setting_id)
	return comparable == saved
