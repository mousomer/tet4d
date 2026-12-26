extends Node

const Policy = preload("res://scripts/history/history_policy.gd")
static var policy: Dictionary = Policy.settings.sync
const Store = preload("res://scripts/history/player_store.gd")
const Session = preload("res://scripts/history/account_session.gd")
signal updated
var store
var auth: Session
var message := ""

const Safe = preload("res://scripts/persistence/persistent_file_replacement.gd")
const QUEUE_INDEX := "sync.json"
var index := {}
var busy := false
var locked := false
var next_scan := 0
var rebuild_required := {}


func setup(model, session: Session) -> void:
	auth = session
	store = model
	var path: String = Safe.readable_path(store.root.path_join(QUEUE_INDEX))
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and valid_index(parsed):
			index = parsed
		else:
			locked = true
			message = "Needs attention · unreadable sync index"
	else:
		# Never infer consent from a missing index. Preserve future-only exclusions.
		for id in store.players:
			if store.players[id].sync:
				rebuild_required[id] = true
	auth.signed_in.connect(_resume_queue)


# Each sign-in tries everything once more. A game refused earlier may be accepted
# by now, for example after the server learned its piece set.
func _resume_queue() -> void:
	for item in index.values():
		if item.owner != auth.account_id or item.state in ["synced","local"]: continue
		if item.state == "attention": item.state = "pending"
		item.erase("await_login")
		item.next = 0


func erase_local_account(subject: String) -> bool:
	for id in index.keys():
		if index[id].owner == subject: index.erase(id)
	var saved := persist()
	return store.remove_owner(subject) and saved


func valid_index(entries: Dictionary) -> bool:
	for id in entries:
		if id.count("/") != 1 or not Store.valid_id(id.get_slice("/",0)): return false
		var record: String = id.get_slice("/",1)
		var row = entries[id]
		if not row is Dictionary or not row.has_all(["owner","id","digest","retry","next","state"]): return false
		if row.id != id or not row.owner is String or not Store.valid_id(row.owner): return false
		if row.state not in ["pending","synced","local","attention","delete_record","delete_profile"]: return false
		if (record == "") != (row.state == "delete_profile"): return false
		if record != "" and not Store.valid_record(record): return false
		if typeof(row.retry) not in [TYPE_INT,TYPE_FLOAT] or typeof(row.next) not in [TYPE_INT,TYPE_FLOAT]: return false
	return true


func persist() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(store.root))
	if locked or not Safe.write_text(store.root.path_join(QUEUE_INDEX),JSON.stringify(index)).ok:
		message = "Needs attention · cannot save sync state"
		locked = true
		return false
	updated.emit()
	return true


func upload_enabled() -> bool:
	return auth.bound() and not rebuild_required.has(store.active) and store.current().get("sync",false)


func files() -> PackedStringArray:
	var folder: String = store.root.path_join(store.active)
	var result := PackedStringArray()
	if store.active == "" or not DirAccess.dir_exists_absolute(folder): return result
	# A user:// path given to DirAccess can list the project root instead; globalize it.
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(folder)):
		if file.ends_with(".json") and Store.valid_record(file.get_basename()):
			result.append(file)
	return result


func entry(id: String,digest: String,state: String,account: String) -> Dictionary:
	return {"owner":account,"id":id,"digest":digest,"state":state,"retry":0,"next":0}


func enqueue(player: String, path: String) -> void:
	var profile: Dictionary = store.players.get(player,{})
	if rebuild_required.has(player) or index.has(player+"/"): return
	if not profile.get("sync",false) or profile.owner == "" or path.get_base_dir().get_file() != player:
		return
	var id: String = player+"/"+path.get_file().get_basename()
	var digest := FileAccess.get_file_as_string(path).sha256_text()
	var previous: Dictionary = index.get(id,{})
	# A cumulative day may include games predating opt-in. Keep that day local.
	if previous.get("state") == "local" and path.get_file().begins_with(Store.DAILY_PREFIX): return
	if previous.get("state","").begins_with("delete") or previous.get("digest") == digest:
		return
	# A day restarted after its file was damaged counts fewer games than the server may hold.
	var restarted: bool = not previous.is_empty() and FileAccess.file_exists(path+Store.DAMAGED_SUFFIX)
	index[id] = entry(id,digest,"local" if restarted else "pending",profile.owner)
	persist()


func enable(include_old: bool) -> void:
	if locked or not auth.bound(): return
	for file in files():
		var id: String = store.active+"/"+file.get_basename()
		var previous: Dictionary = index.get(id,{})
		if previous.get("state","") == "delete_record": continue
		var path: String = store.root.path_join(store.active).path_join(file)
		var digest := FileAccess.get_file_as_string(path).sha256_text()
		if previous.get("state","") == "synced" and previous.digest == digest: continue
		index[id] = entry(id,digest,"pending" if include_old else "local",auth.account_id)
	if persist() and store.edit({"sync":true}):
		rebuild_required.erase(store.active)
		updated.emit()


func disable() -> void:
	if not store.edit({"sync":false}): return
	rebuild_required.erase(store.active)
	for id in index:
		if id.begins_with(store.active+"/") and index[id].state in ["pending","attention"]:
			index[id].state = "local"
	persist()


func remove(record := "") -> bool:
	var profile: Dictionary = store.current()
	if profile.is_empty() or (record != "" and not Store.valid_id(record)): return false
	var id: String = profile.id+"/"+record
	if record == "":
		for existing in index.keys():
			if existing.begins_with(id): index.erase(existing)
	if profile.owner != "":
		index[id] = entry(id,"","delete_profile" if record == "" else "delete_record",profile.owner)
		if not persist(): return false
	if record == "":
		var removed: bool = store.remove_current()
		if not removed and store.players.has(profile.id):
			index.erase(id)
			persist()
		return removed
	var path: String = store.root.path_join(profile.id).path_join(record+".json")
	return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK


# Only a signed-out Guest may explicitly abandon a removed profile tombstone.
func forget_removed_profiles() -> void:
	if store.active != "" or auth.account_id != "" or busy or locked: return
	for id in index.keys():
		if index[id].state == "delete_profile" and not store.players.has(id.get_slice("/",0)):
			index.erase(id)
	persist()


func status() -> String:
	if rebuild_required.has(store.active): return "Needs attention · disable and re-enable to review existing files"
	var pending := false
	for id in index:
		if index[id].state.begins_with("delete") and (id.begins_with(store.active+"/") or (store.active=="" and (auth.account_id=="" or index[id].owner==auth.account_id))):
			return "Pending remote deletion · sign in as owner"
		if id.begins_with(store.active+"/"):
			if index[id].state == "attention": return "Needs attention"
			if index[id].state == "pending": pending = true
	if pending: return "Pending"
	if not store.current().get("sync",false): return "Local only"
	return "Synced" if auth.bound() else "Sign in to sync"


func _process(_delta: float) -> void:
	if auth.refreshing or locked or busy or auth.token == "" or Time.get_ticks_msec() < next_scan: return
	next_scan = Time.get_ticks_msec()+int(policy.submission_ms)
	if upload_enabled():
		for file in files():
			var id: String = store.active+"/"+file.get_basename()
			if not index.has(id) or file.begins_with(Store.DAILY_PREFIX):
				enqueue(store.active,store.root.path_join(store.active).path_join(file))
	for id in index.keys():
		var item: Dictionary = index[id]
		if item.get("await_login",false) or item.owner != auth.account_id or item.next > Time.get_unix_time_from_system(): continue
		if item.state.begins_with("delete") or (item.state == "pending" and upload_enabled() and id.begins_with(store.active+"/")):
			send(item)
			return


func waiting(player: String) -> int:
	var count := 0
	for id in index:
		if id.begins_with(player+"/") and index[id].state in ["pending","attention"]: count += 1
	return count


# Sends what the player who is about to leave still has queued, and returns how
# much stays on this computer. It ends at the first failure or at the time limit.
func flush() -> int:
	var player: String = store.active
	var deadline := Time.get_ticks_msec()+int(policy.leave_seconds*1000)
	var last := {}
	while upload_enabled() and store.active == player and Time.get_ticks_msec() < deadline:
		if not busy:
			if last.get("state") == "pending": break
			last = {}
			for id in index:
				if id.begins_with(player+"/") and index[id].state == "pending":
					last = index[id]
					break
			if last.is_empty(): break
			send(last)
		if busy: await get_tree().process_frame
	return waiting(player)


func send(item: Dictionary) -> void:
	var session := auth.generation
	var profile: String = item.id.get_slice("/",0)
	var record: String = item.id.get_slice("/",1)
	var deleting: bool = item.state.begins_with("delete")
	if item.owner != auth.account_id or auth.token == "" or (not deleting and (not upload_enabled() or profile != store.active)): return
	var operation: String = item.state
	var args := {"profile_id":profile}
	if Store.valid_id(record): args.record_id = record
	var expected := "deleted"
	if not deleting:
		var path: String = store.root.path_join(item.id+".json")
		var body := FileAccess.get_file_as_string(path)
		if body.sha256_text() != item.digest:
			item.state = "attention"
			persist()
			return
		if record.begins_with(Store.DAILY_PREFIX):
			var totals = JSON.parse_string(body)
			if not totals is Dictionary or not totals.has_all(["day","revision","count","active_ms"]):
				item.state = "attention"
				persist()
				return
			args.merge({"day":totals.day,"revision":int(totals.revision),"games":int(totals.count),"active_ms":int(totals.active_ms)})
			operation = "totals"
			expected = str(int(totals.revision))
		else:
			operation = "upload"
			args.body = body
			expected = item.digest
	busy = true
	var result: Dictionary = await auth.api.change_history(operation,args,auth.token)
	busy = false
	handle_result(session,item,result,expected,deleting)


func handle_result(session: int,item: Dictionary,result: Dictionary,expected: String,deleting: bool) -> void:
	if not deleting and (not upload_enabled() or store.active != item.id.get_slice("/",0)): return
	if auth.generation != session or auth.account_id != item.owner or not is_same(index.get(item.id),item): return
	if result.code == 200 and result.data == expected:
		if deleting: index.erase(item.id)
		else: item.state = "synced"
	elif result.code == 0 or result.code in [408,429] or result.code >= 500:
		if result.code == 429:
			next_scan = Time.get_ticks_msec()+int(policy.cooldown_ms)
		item.retry += 1
		item.next = Time.get_unix_time_from_system()+minf(policy.backoff_seconds,pow(2,item.retry))
	elif result.code in [400,409,413,422]:
		# A rejected record must not stall unrelated offline work or erase the session.
		if not deleting:
			item.state = "attention"
			message = "Storage limit reached · kept locally" if result.code == 413 else "Upload rejected · kept locally"
		elif result.code == 413 and item.state == "delete_record":
			# Deleting a stored record never grows the account, so the server never had this one.
			index.erase(item.id)
		else:
			item.retry += 1
			item.next = Time.get_unix_time_from_system()+policy.backoff_seconds
			message = "Deletion rejected · will retry"
	elif not deleting and result.code != 401:
		# Refused for now, or the service is off. The session is not the reason.
		item.retry += 1
		item.next = Time.get_unix_time_from_system()+policy.backoff_seconds
		message = "Upload refused · will retry"
	else:
		# An upload stays pending and continues after the next sign-in.
		if deleting: item.await_login = true
		auth.sign_out()
		message = "Needs attention · sign in again"
	persist()


func delete_account() -> void:
	if auth.token == "" or busy or auth.refreshing:
		auth.inform("Sign in and wait for sync to finish.")
		return
	var subject := auth.account_id
	var session := auth.generation
	busy = true
	var deleted: bool = await auth.api.delete_account(auth.token)
	busy = false
	if deleted:
		if auth.account_id == subject:
			auth.sign_out()
		var removed := erase_local_account(subject)
		auth.inform("Account and history deleted." if removed else "Account deleted. Local cleanup needs attention.")
	elif session == auth.generation:
		auth.inform("Deletion not confirmed. Check connectivity and sign in again.")
