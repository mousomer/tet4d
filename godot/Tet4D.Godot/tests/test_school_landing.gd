extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Landing = preload("res://scripts/history/school_landing.gd")
const Session = preload("res://scripts/history/account_session.gd")
const Api = preload("res://scripts/history/tet4d_api.gd")


func run() -> Array:
	var failures := []
	var store := Store.new(OS.get_temp_dir().path_join("school-" + Store.uuid()))
	var first := Store.uuid()
	var second := Store.uuid()
	if not store.create("Local"): return ["cannot create test profile"]
	var local := store.active
	if not store.open_for_owner(first): return ["cannot select school account"]
	var selected := store.active
	if not store.open_for_owner(second) or store.active == selected: failures.append("account isolation")
	if not store.open_for_owner(first) or store.active != selected: failures.append("conversion identity")
	if store.players[local].owner != "" or store.open_for_owner(""): failures.append("local claim")
	var auth := Session.new()
	auth.school_mode = true
	auth.setup(store)
	var page := Landing.new(store,auth,null)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(auth)
	# Headless Godot has a 0 x 0 screen and shrinks every window to it, but it still
	# centres the requested size. So check the position, inside a host of known size.
	var screen := SubViewport.new()
	screen.size = Vector2i(1280,720)
	screen.gui_embed_subwindows = true
	tree.root.add_child(screen)
	screen.add_child(page)
	if page.visible: failures.append("landing shown before it is opened")
	page.open()
	if page.position != (screen.size - Landing.OPEN_SIZE) / 2: failures.append("first open is not centred at its size: "+str(page.position))
	if page.fields.has("email") or not page.fields.has("username"): failures.append("class default")
	page.fields.password.text = "discard"
	page.choice.select(3)
	page.rebuild()
	if not page.fields.has("proof") or page.fields.password.text != "": failures.append("verification")
	page.account = {"state":"teacher"}
	page.last_action = -1000000
	page._process(0.0)
	if not page.account.is_empty(): failures.append("idle sign out")
	page.leave(true)
	if store.active != "" or auth.bound() or page.visible: failures.append("guest isolation")
	failures.append_array(check_lost_session(store,auth,page))
	failures.append_array(await check_leaving(store,auth,screen))
	screen.queue_free()
	auth.queue_free()
	await tree.process_frame
	for id in store.players.keys():
		store.select(id)
		store.remove_current()
	DirAccess.remove_absolute(store.root.path_join(Store.PROFILE_INDEX))
	DirAccess.remove_absolute(store.root)
	failures.append_array(check_address())
	failures.append_array(await check_startup(tree))
	return failures


# Whoever plays after a lost session must not play as the pupil before them.
func check_lost_session(store, auth, page) -> Array:
	var failures := []
	var recorder := preload("res://scripts/history/activity_recorder.gd").new(store)
	var pupil := Store.uuid()
	for loss in ["session ended","account window reopened","restart"]:
		store.open_for_owner(pupil)
		var folder: String = store.root.path_join(store.active)
		if loss != "restart":
			auth.accept_session({"player":pupil,"token":"synthetic","renewal":"synthetic","expires_in":3600})
			page.account = {"state":"active","uploads":true,"recovery":"teacher","progress":{"games":0,"level":0}}
			page.started = true
			recorder.begin("play",{},{})
			recorder.advance(500)
			# Offline, the pupil keeps playing as themselves.
			auth.token = ""
			page.open()
			if store.active == "" or page.account.is_empty(): failures.append("a dropped connection must keep the pupil")
			page.hide()
			auth.sign_out()
		if loss != "session ended": page.open()
		if store.active != "" or not page.account.is_empty(): failures.append(loss+" must release the pupil")
		page.close_requested.emit()
		if loss != "restart":
			if not page.visible: failures.append(loss+": the next player must choose an account or guest first")
			if not DirAccess.dir_exists_absolute(folder): failures.append(loss+" must keep the pupil's own game")
		var before := _saved(store.root)
		recorder.begin("play",{},{})
		recorder.advance(500)
		recorder.finish("quit")
		if _saved(store.root) != before: failures.append(loss+": the next game must not be saved for the pupil")
		page.leave(true)
	return failures


class LeavingApi extends "res://scripts/history/api_transport.gd":
	var code := 200
	var hangs := false
	var log := []
	func available() -> bool: return true
	func sign_out(_token: String) -> void: log.append("signed out")
	func run(_operation: String, data: Dictionary, _token: String, _attempt: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		return reply(200,{"state":"active","uploads":data.enabled,"recovery":"teacher","progress":{"games":0,"level":0}})
	func change_history(_operation: String, args: Dictionary, _token: String) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		while hangs: await (Engine.get_main_loop() as SceneTree).process_frame
		log.append("sent")
		return reply(code,args.body.sha256_text() if args.has("body") else str(args.revision))


# A pupil's last results go out while the pupil is still signed in, or stay queued.
func check_leaving(store, auth, screen) -> Array:
	var failures := []
	var tree := Engine.get_main_loop() as SceneTree
	var real = auth.api
	var api := LeavingApi.new()
	auth.add_child(api)
	auth.api = api
	var sync := preload("res://scripts/history/history_sync.gd").new()
	sync.setup(store,auth)
	tree.root.add_child(sync)
	sync.set_process(false)
	var recorder := preload("res://scripts/history/activity_recorder.gd").new(store)
	recorder.completed.connect(sync.enqueue)
	var page := Landing.new(store,auth,sync,recorder)
	screen.add_child(page)
	var limit: float = sync.policy.leave_seconds
	for case in ["online","refused","slow","offline"]:
		var pupil := Store.uuid()
		store.open_for_owner(pupil)
		var profile: String = store.active
		auth.accept_session({"player":pupil,"token":"synthetic","renewal":"synthetic","expires_in":3600})
		sync.enable(false)
		page.account = {"state":"active","uploads":true,"recovery":"teacher","progress":{"games":0,"level":0}}
		page.started = true
		api.log.clear()
		api.code = 503 if case == "refused" else 200
		api.hangs = case == "slow"
		if case == "slow": sync.policy.leave_seconds = 0.1
		if case == "offline": auth.token = ""
		recorder.begin("play",{},{})
		recorder.advance(500)
		page.leave(false)
		if case != "offline":
			if not page.leaving or not page.visible or not page.fields.is_empty() or page.choice.visible: failures.append(case+": the window must wait and offer nothing")
			page.leave(true)
			page.open()
			page.close_requested.emit()
			if not page.leaving or not page.visible: failures.append(case+": nothing may interrupt the sending")
			while page.leaving: await tree.process_frame
		if store.active != "" or auth.account_id != "" or not page.choice.visible: failures.append(case+": must end signed out at the sign-in window")
		var left: int = sync.waiting(profile)
		if left != (0 if case == "online" else 1): failures.append("%s: %d results left" % [case,left])
		if case == "online" and api.log != ["sent","signed out"]: failures.append("results must go before the session: "+str(api.log))
		if ("not sent yet" in page.info.text) != (case != "online"): failures.append(case+": notice: "+page.info.text)
		api.hangs = false
		while sync.busy: await tree.process_frame
		sync.policy.leave_seconds = limit
	failures.append_array(await check_upload_choice(store,auth,page,sync,recorder))
	page.queue_free()
	sync.queue_free()
	auth.api = real
	return failures


# Switching upload off cancels what was waiting, for good. A lost connection does not.
func check_upload_choice(store, auth, page, sync, recorder) -> Array:
	var failures := []
	var pupil := Store.uuid()
	store.open_for_owner(pupil)
	var profile: String = store.active
	auth.accept_session({"player":pupil,"token":"synthetic","renewal":"synthetic","expires_in":3600})
	sync.enable(false)
	page.account = {"state":"active","uploads":true,"recovery":"teacher","progress":{"games":0,"level":0}}
	page.started = true
	for id in ["waiting","after"]:
		var path: String = store.root.path_join(profile).path_join(Store.uuid()+".json")
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		Store.Safe.write_text(path,JSON.stringify({"result":id}))
		recorder.completed.emit(profile,path)
		if sync.waiting(profile) != 1: failures.append(id+": a new result must wait for upload")
		if id == "after": break
		auth.token = ""
		page.open()
		if page.UPLOAD_OFF in page.info.text or sync.waiting(profile) != 1: failures.append("a lost connection must not look like upload switched off")
		auth.token = "synthetic"
		await page.toggle_sync()
		if not page.info.text.ends_with(page.UPLOAD_OFF) or sync.waiting(profile) != 0: failures.append("switching off must cancel what waits and say so: "+page.info.text)
		await page.toggle_sync()
		if page.UPLOAD_OFF in page.info.text or sync.waiting(profile) != 0: failures.append("switching on must not bring back what was cancelled")
	page.leave(true)
	return failures


func _saved(root: String) -> String:
	var texts := ""
	for folder in DirAccess.get_directories_at(root):
		for file in DirAccess.get_files_at(root.path_join(folder)): texts += FileAccess.get_file_as_string(root.path_join(folder).path_join(file))
	return texts


func check_address() -> Array:
	var failures := []
	var had := OS.has_environment("TET4D_API_URL")
	var previous := OS.get_environment("TET4D_API_URL")
	for value in ["http://127.0.0.1:54321/functions/v1/tet4d","http://localhost:8080","http://127.0.0.1:8080/"]:
		OS.set_environment("TET4D_API_URL",value)
		if Api.configured_address() != value.trim_suffix("/"): failures.append("local address refused: "+value)
	for value in ["","http://example.org","https://example.org","http://127.0.0.1.example.org","http://user@127.0.0.1","ftp://localhost","http://localhost:1/?a=b"]:
		OS.set_environment("TET4D_API_URL",value)
		if Api.configured_address() != "": failures.append("unlisted address accepted: "+value)
	# A demonstration build lists one host. Everything else stays refused.
	var hosts: Array = Api.Policy.settings.api.hosts
	hosts.append("demo.example.org")
	for value in ["https://demo.example.org/functions/v1/tet4d/Ab_c-9","http://demo.example.org/","https://other.example.org/",
		"https://demo.example.org.evil.test/","https://x.demo.example.org/","https://user@demo.example.org/"]:
		OS.set_environment("TET4D_API_URL",value)
		var expected: String = value if value.begins_with("https://demo.example.org/") else ""
		if Api.configured_address() != expected: failures.append("demonstration address rule: "+value)
	hosts.clear()
	if had: OS.set_environment("TET4D_API_URL",previous)
	else: OS.unset_environment("TET4D_API_URL")
	var page := Landing.new(null,null,null)
	var first: String = page.attempt_key({"kind":"class","username":"a"})
	if page.attempt_key({"kind":"class","username":"a"}) != first or page.attempt_key({"kind":"class","username":"b"}) == first:
		failures.append("registration attempt key")
	page.free()
	return failures


func check_startup(tree: SceneTree) -> Array:
	var failures := []
	var previous := {}
	for key in ["TET4D_SYNTHETIC_SCHOOL","TET4D_API_URL"]:
		if OS.has_environment(key): previous[key] = OS.get_environment(key)
	OS.set_environment("TET4D_SYNTHETIC_SCHOOL","1")
	OS.set_environment("TET4D_API_URL","http://127.0.0.1:59999/any/prefix")
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(scene)
	for i in 6: await tree.process_frame
	var page = scene.get_node("ReplayHud").profile_dialog
	if not page.visible or not page.auth.school_mode: failures.append("pilot startup")
	page.leave(true)
	for i in 6: await tree.process_frame
	if page.visible or page.store.active != "": failures.append("pilot guest")
	scene.queue_free()
	await tree.process_frame
	for key in ["TET4D_SYNTHETIC_SCHOOL","TET4D_API_URL"]:
		if previous.has(key): OS.set_environment(key,previous[key])
		else: OS.unset_environment(key)
	return failures
