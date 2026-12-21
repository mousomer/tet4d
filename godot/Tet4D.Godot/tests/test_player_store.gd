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
	store.remove_current()
	if not store.select(b) or not store.current().record or store.players.has(a):
		return ["delete isolation"]
	store.remove_current()
	DirAccess.remove_absolute(root.path_join("profiles.json"))
	DirAccess.remove_absolute(root)
	return []
