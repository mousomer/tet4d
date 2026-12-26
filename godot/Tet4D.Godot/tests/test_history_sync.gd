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
	# The damaged day is set aside and restarts. Its smaller count must not replace the server's.
	var restarted = JSON.parse_string(FileAccess.get_file_as_string(root.path_join(id+".json")))
	if not activity.error.is_empty() or not restarted is Dictionary or restarted.get("count") != 1 or restarted.get("active_ms") != 200 or restarted.size() != 4:
		failures.append("damaged day must restart and keep the game")
	if FileAccess.get_file_as_string(root.path_join(id+".json"+Store.DAMAGED_SUFFIX)) != "{}": failures.append("damaged day must be set aside")
	if sync.index[id].state != "local": failures.append("restarted day must not replace the server total")
	activity.begin("play",{}, {})
	activity.advance(300)
	activity.finish("quit")
	restarted = JSON.parse_string(FileAccess.get_file_as_string(root.path_join(id+".json")))
	if not restarted is Dictionary or restarted.get("count") != 2 or sync.index[id].state != "local":
		failures.append("later games of a restarted day must still be saved")
	failures.append_array(_refused_uploads(sync,auth))
	failures.append_array(_rejected_deletions(sync,auth))
	failures.append_array(await _sync_prompt(store,activity,auth,sync))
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
	Store.Safe.write_text(root.path_join(Sync.QUEUE_INDEX+Store.Safe.BACKUP_SUFFIX),JSON.stringify({id:sync.entry(id,"","pending",Store.uuid())}))
	DirAccess.remove_absolute(root.path_join(Sync.QUEUE_INDEX))
	var recovered := Sync.new()
	recovered.setup(store,auth)
	if not recovered.index.has(id): failures.append("interrupted queue save recovery")
	recovered.free()
	auth.free()
	sync.free()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(root)): DirAccess.remove_absolute(root.path_join(file))
	DirAccess.remove_absolute(root)
	return failures


# No refusal may keep a finished game from the server for good.
func _refused_uploads(sync, auth) -> Array:
	var failures := []
	var account: String = auth.account_id
	for code in [400,401,403,404,409,413,422]:
		var item: Dictionary = sync.entry(sync.store.active+"/"+Store.uuid(),"","pending",account)
		sync.index[item.id] = item
		sync.handle_result(auth.generation,item,{"code":code},"ack",false)
		var label := "upload refused with %d" % code
		if auth.bound() == (code == 401): failures.append(label+": only an ended session may sign the player out")
		if code in [403,404] and (item.state != "pending" or item.next <= Time.get_unix_time_from_system()): failures.append(label+" must retry later")
		auth.account_id = account
		auth.token = "synthetic"
		auth.signed_in.emit()
		if item.state != "pending" or item.next > Time.get_unix_time_from_system(): failures.append(label+" must be retried after sign-in")
		sync.index.erase(item.id)
	var other: Dictionary = sync.entry(sync.store.active+"/"+Store.uuid(),"","attention",Store.uuid())
	var kept: Dictionary = sync.entry(sync.store.active+"/"+Store.uuid(),"","local",account)
	for item in [other,kept]: sync.index[item.id] = item
	auth.signed_in.emit()
	if other.state != "attention" or kept.state != "local": failures.append("sign-in must not queue another account's games or games kept local")
	for item in [other,kept]: sync.index.erase(item.id)
	return failures


# The server refusing a deletion says nothing about the player's sign-in.
func _rejected_deletions(sync, auth) -> Array:
	var failures := []
	var session: int = auth.generation
	var profile: String = sync.store.active
	for state in ["delete_record","delete_profile"]:
		for code in [400,409,413,422]:
			var id: String = profile+"/"+(Store.uuid() if state == "delete_record" else "")
			var item: Dictionary = sync.entry(id,"",state,auth.account_id)
			sync.index[id] = item
			sync.handle_result(session,item,{"code":code},"deleted",true)
			var label := "%s %d" % [state,code]
			if not auth.bound() or auth.generation != session: failures.append(label+" signed the player out")
			# Only a record the server never stored can fail to fit when deleted.
			var dropped: bool = state == "delete_record" and code == 413
			if sync.index.has(id) == dropped: failures.append(label+(" must be dropped" if dropped else " must stay queued"))
			if not dropped and (item.next <= Time.get_unix_time_from_system() or item.has("await_login")): failures.append(label+" must retry later")
			sync.index.erase(id)
	var refused: Dictionary = sync.entry(profile+"/"+Store.uuid(),"","delete_record",auth.account_id)
	sync.index[refused.id] = refused
	var account: String = auth.account_id
	sync.handle_result(session,refused,{"code":401},"deleted",true)
	if auth.token != "" or not refused.get("await_login",false): failures.append("a rejected sign-in must still ask for a new one")
	sync.index.erase(refused.id)
	auth.account_id = account
	auth.token = "synthetic"
	return failures


# Only an explicit answer to the upload prompt may turn sync on.
func _sync_prompt(store, activity, auth, sync) -> Array:
	var failures := []
	var tree := Engine.get_main_loop() as SceneTree
	auth.api.key = "sb_publishable_synthetic"
	var dialog = preload("res://scripts/history/profile_dialog.gd").new(store,activity,auth,sync)
	tree.root.add_child(dialog)
	sync.disable()
	dialog.refresh()
	for answer in ["dismiss","future","existing"]:
		dialog.sync_toggle.button_pressed = true
		await tree.process_frame
		if store.current().sync: failures.append("sync was on before the prompt was answered")
		match answer:
			"dismiss": dialog.previous_files.canceled.emit()
			"future": dialog.previous_files.custom_action.emit("future")
			"existing": dialog.previous_files.confirmed.emit()
		if store.current().sync != (answer != "dismiss"): failures.append("prompt answer "+answer)
		if dialog.sync_toggle.button_pressed != store.current().sync: failures.append("toggle after "+answer)
		if answer == "future" and dialog.previous_files.visible: failures.append("the prompt must close after Future only")
		dialog.previous_files.hide()
		sync.disable()
		dialog.refresh()
	dialog.queue_free()
	auth.api.key = ""
	await tree.process_frame
	return failures
