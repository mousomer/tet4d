extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Sync = preload("res://scripts/history/history_sync.gd")

class TransportApi extends "res://scripts/history/provider/provider_api.gd":
	var args := {}
	func request(route: String, data: Dictionary, bearer := "", _method := HTTPClient.METHOD_POST) -> Dictionary:
		if route != "/rest/v1/rpc/history_sync" or bearer != "synthetic": return {"code":403}
		args = data
		return {"code":200,"data":str(data.get("version_no",0))}

class Transport extends "res://scripts/history/account_session.gd":
	func _init() -> void:
		api = TransportApi.new()

func run() -> Array:
	var root := "user://test-"+Store.uuid()
	var store := Store.new(root)
	store.create("test")
	var sync := Sync.new()
	var auth := Transport.new()
	auth.setup(store)
	sync.setup(store,auth)
	auth.account_id = Store.uuid()
	auth.token = "synthetic"
	store.edit({"owner":auth.account_id})
	var path := root.path_join(store.active).path_join(Store.uuid()+".json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	Store.Safe.write_text(path,"{}")
	var failures := []
	sync.enable(false)
	if sync.index.size() != 1 or sync.index.values()[0].state != "local":
		sync.free()
		return ["old consent or missing local result"]
	sync.disable()
	sync.enable(true)
	if sync.status() != "Pending": failures.append("pending")
	var pending: Dictionary = sync.index.values()[0]
	var recorder := preload("res://scripts/history/activity_recorder.gd").new(store)
	for replacement in 2:
		var hud := preload("res://scripts/ui/replay_hud.gd").new()
		hud._profile_card = Button.new()
		hud.add_child(hud._profile_card)
		hud._account_card = Button.new()
		hud.add_child(hud._account_card)
		hud.bind_profiles(store,recorder,auth,sync)
		hud.free()
		if not auth.bound() or sync.status() != "Pending": failures.append("presentation lifetime")
	var session := auth.generation
	sync.handle_result(session,pending,{"code":503},"ack",false)
	if pending.retry != 1 or pending.next <= Time.get_unix_time_from_system(): failures.append("outage")
	sync.handle_result(session,pending,{"code":429},"ack",false)
	if pending.state != "pending" or sync.next_scan <= Time.get_ticks_msec() or not auth.bound():
		failures.append("rate cooldown")
	sync.handle_result(session,pending,{"code":413},"ack",false)
	if pending.state != "attention" or not auth.bound() or not FileAccess.file_exists(path):
		failures.append("quota preserves login and file")
	sync.disable()
	if session != auth.generation: failures.append("disable invalidated authentication")
	sync.enable(true)
	pending = sync.index.values()[0]
	var first := store.active
	store.create("other")
	sync.handle_result(session,pending,{"code":200,"data":"ack"},"ack",false)
	if pending.state != "pending": failures.append("late reply")
	store.remove_current()
	store.select(first)
	auth.account_id = store.current().owner
	auth.token = "synthetic"
	sync.handle_result(auth.generation,pending,{"code":200,"data":"ack"},"ack",false)
	if pending.state != "synced": failures.append("ack")
	var activity := preload("res://scripts/history/activity_recorder.gd").new(store)
	activity.completed.connect(sync.enqueue)
	activity.begin("play",{}, {})
	activity.advance(730)
	store.create("transition")
	var day := Time.get_date_string_from_system(true)
	var id := first+"/short-"+day
	if not sync.index.has(id): return ["missing prior profile"]
	store.remove_current()
	store.select(first)
	auth.account_id = store.current().owner
	auth.token = "synthetic"
	await sync.send(sync.index[id])
	if auth.api.args != {"profile_id":first,"operation":"totals","day_utc":day,"version_no":1,"games":1,"duration_ms":730} or sync.index[id].state != "synced":
		failures.append("daily RPC arguments")
	activity.begin("play",{}, {})
	activity.advance(200)
	Store.Safe.write_text(root.path_join(id+".json"),"{}",true)
	activity.finish("quit")
	if activity.error.is_empty() or sync.index[id].state != "synced": failures.append("failed persistence enqueued")
	sync.disable()
	if sync.status() != "Local only": failures.append("disabled")
	auth.sign_out()
	sync.remove()
	if not sync.status().begins_with("Pending remote deletion"): failures.append("offline delete")
	store.create("isolated")
	if sync.status().begins_with("Pending remote deletion"): failures.append("foreign status")
	store.remove_current()
	sync.forget_removed_profiles()
	if not sync.index.is_empty(): failures.append("explicit forget")
	auth.free()
	sync.free()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(root)): DirAccess.remove_absolute(root.path_join(file))
	DirAccess.remove_absolute(root)
	return failures
