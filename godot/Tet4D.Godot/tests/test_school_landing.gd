extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Landing = preload("res://scripts/history/school_landing.gd")
const Session = preload("res://scripts/history/account_session.gd")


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
	tree.root.add_child(page)
	page.open()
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
	page.queue_free()
	auth.queue_free()
	await tree.process_frame
	for id in store.players.keys():
		store.select(id)
		store.remove_current()
	DirAccess.remove_absolute(store.root.path_join(Store.PROFILE_INDEX))
	DirAccess.remove_absolute(store.root)
	failures.append_array(await check_startup(tree))
	return failures


func check_startup(tree: SceneTree) -> Array:
	var failures := []
	var previous := {}
	for key in ["TET4D_SYNTHETIC_SCHOOL","TET4D_DEV_URL"]:
		if OS.has_environment(key): previous[key] = OS.get_environment(key)
	OS.set_environment("TET4D_SYNTHETIC_SCHOOL","1")
	OS.set_environment("TET4D_DEV_URL","http://127.0.0.1:54321")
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
	for key in ["TET4D_SYNTHETIC_SCHOOL","TET4D_DEV_URL"]:
		if previous.has(key): OS.set_environment(key,previous[key])
		else: OS.unset_environment(key)
	return failures
