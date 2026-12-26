extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")

func run() -> Array:
	var root := "user://test-" + Store.uuid()
	var store := Store.new(root)
	if store.active != "" or not store.create("Alex"):
		return ["guest/create"]
	store.edit({"alias":"X".repeat(80)})
	if store.current().alias.length() != Store.MAX_ALIAS_LENGTH: return ["rename length"]
	if Store.valid_record("short-unrelated") or not Store.valid_record("short-2026-01-01"):
		return ["daily filename"]
	var a := store.active
	store.edit({"record":false})
	store.create("Alex")
	var b := store.active
	store.select(a)
	store = Store.new(root)
	if a == b or store.active != a or store.current().record or store.current().sync:
		return ["profile isolation"]
	var index := ProjectSettings.globalize_path(root.path_join(Store.PROFILE_INDEX))
	DirAccess.rename_absolute(index, index + Store.Safe.BACKUP_SUFFIX)
	store = Store.new(root)
	if store.active != a or not store.players.has(b):
		return ["interrupted save recovery"]
	# Copies of a record left by a damaged day or an interrupted save go with the player.
	var folder := root.path_join(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for suffix in ["", Store.DAMAGED_SUFFIX, Store.Safe.BACKUP_SUFFIX, Store.Safe.TEMPORARY_SUFFIX]:
		Store.Safe.write_text(folder.path_join("short-2026-01-01.json" + suffix), "{}")
	store.remove_current()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)):
		return ["set-aside history survived removal"]
	if not store.select(b) or not store.current().record or store.players.has(a):
		return ["delete isolation"]
	store.remove_current()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(root)):
		DirAccess.remove_absolute(root.path_join(file))
	DirAccess.remove_absolute(root)
	return []
