extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Sync = preload("res://scripts/history/history_sync.gd")

func run() -> Array:
	var root := "user://test-"+Store.uuid()
	var store := Store.new(root)
	store.create("test")
	var sync := Sync.new()
	sync.setup(store)
	sync.account_id = Store.uuid()
	sync.token = "synthetic"
	store.edit({"owner":sync.account_id})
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
	var session := sync.generation
	sync.handle_result(session,pending,{"code":503},"ack",false)
	if pending.retry != 1 or pending.next <= Time.get_unix_time_from_system(): failures.append("outage")
	sync.handle_result(session,pending,{"code":429},"ack",false)
	if pending.state != "pending" or sync.next_scan <= Time.get_ticks_msec() or not sync.bound():
		failures.append("rate cooldown")
	sync.handle_result(session,pending,{"code":413},"ack",false)
	if pending.state != "attention" or not sync.bound() or not FileAccess.file_exists(path):
		failures.append("quota preserves login and file")
	sync.disable()
	if session != sync.generation: failures.append("disable invalidated authentication")
	sync.enable(true)
	pending = sync.index.values()[0]
	var first := store.active
	store.create("other")
	sync.handle_result(session,pending,{"code":200,"data":"ack"},"ack",false)
	if pending.state != "pending": failures.append("late reply")
	store.remove_current()
	store.select(first)
	sync.account_id = store.current().owner
	sync.token = "synthetic"
	sync.handle_result(sync.generation,pending,{"code":200,"data":"ack"},"ack",false)
	if pending.state != "synced": failures.append("ack")
	sync.disable()
	if sync.status() != "Local only": failures.append("disabled")
	sync.sign_out()
	sync.remove()
	if not sync.status().begins_with("Pending remote deletion"): failures.append("offline delete")
	sync.free()
	for file in DirAccess.get_files_at(root): DirAccess.remove_absolute(root.path_join(file))
	DirAccess.remove_absolute(root)
	return failures
