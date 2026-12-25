extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Sync = preload("res://scripts/history/history_sync.gd")


class MemoryVault:
	var values := {}

	func save_refresh(slot: String, value: String) -> bool:
		values[slot] = value
		return true

	func load_refresh(slot: String) -> String:
		return values.get(slot,"")

	func forget(slot: String) -> bool:
		values.erase(slot)
		return true


class OfflineApi extends "res://scripts/history/provider/provider_api.gd":
	var response := {"code":0,"data":null}

	func exchange(_url: String, _method: int, _headers: PackedStringArray, _data: Variant) -> Dictionary:
		return response


class Offline extends "res://scripts/history/account_session.gd":
	func _init() -> void:
		api = OfflineApi.new()


func run() -> Array:
	var failures := []
	var root := "user://account-test-"+Store.uuid()
	var model := Store.new(root)
	model.create("One")
	var first := model.active
	var subject := Store.uuid()
	var client := Offline.new()
	client.setup(model)
	var vault := MemoryVault.new()
	client.vault = vault
	var session := {"user":{"id":subject},"access_token":Store.uuid(),"refresh_token":Store.uuid()}
	client.accept_session(client.api.session_of(session))
	if not client.bound() or model.current().sync:
		failures.append("Signed-in ownership must not enable upload")
	var path := root.path_join("profiles.json")
	var stored := FileAccess.get_file_as_string(path)
	if session.access_token in stored or session.refresh_token in stored:
		failures.append("Profile store must not contain credentials")
	client.free()
	client = Offline.new()
	client.setup(Store.new(root))
	client.vault = vault
	await client.restore()
	if client.bound() or client.reconnect_after <= 0 or vault.values.is_empty():
		failures.append("Offline startup must preserve a retryable session")
	session.refresh_token = Store.uuid()
	client.api.response = {"code":200,"data":session}
	await client.renew()
	if not client.bound() or vault.load_refresh(client.slot()) != session.refresh_token:
		failures.append("Restore must persist rotated refresh token")
	client.sign_out()
	if client.bound() or not vault.values.is_empty():
		failures.append("Sign-out must forget the session")
	var other := Store.uuid()
	session.user.id = other
	client.accept_session(client.api.session_of(session))
	if client.bound() or client.store.current().owner != subject:
		failures.append("Wrong subject must not rebind profile")
	client.store.create("Two")
	client.accept_session(client.api.session_of(session))
	var second: String = client.store.active
	var queue := Sync.new()
	queue.setup(client.store,client)
	if not queue.erase_local_account(subject) or client.store.players.has(first) or not client.store.players.has(second):
		failures.append("Deletion must affect the requested owner only")
	queue.free()
	client.store.remove_current()
	client.free()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(root)): DirAccess.remove_absolute(root.path_join(file))
	DirAccess.remove_absolute(root)
	return failures
