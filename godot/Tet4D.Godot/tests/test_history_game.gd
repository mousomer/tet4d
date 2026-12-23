extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Cases = preload("res://tests/test_configurable_live_sessions.gd")

func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(scene)
	await tree.process_frame
	await tree.process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var path := "user://test-"+Store.uuid()
	var model = Store.new(path)
	var recorder = preload("res://scripts/history/activity_recorder.gd").new(model)
	app._history = recorder
	model.create("Synthetic")
	var failures := []
	var cases = Cases.new()
	for spec in [["live_2d",[10,20],"classic"],["live_3d",[8,16,8],"embedded_2d"],["live_4d",[8,16,5,8],"embedded_3d"]]:
		var setup = cases._setup(spec[0],"",spec[1],spec[2],1337,3)
		if not app._start_configured_live_game(setup):
			failures.append("native setup "+spec[0])
			continue
		hud._set_onboarding_visible(false)
		app._history_tick()
		if recorder.doc.config.set != spec[2] or "seed" in JSON.stringify(recorder.doc):
			failures.append("effective configuration")
		recorder.doc.clear()
	var hashes := []
	var classic = cases._setup("live_2d","",[10,20],"classic",1337,3)
	for recording in [false,true]:
		model.edit({"record":recording})
		app._start_configured_live_game(classic)
		hud._set_onboarding_visible(false)
		app._history_tick()
		for i in 6:
			app._live_command("live_2d","hard_drop")
		hashes.append(app._live_bridge.live_state_hash(2))
	if hashes[0] != hashes[1]: failures.append("gameplay parity")
	recorder.advance(40000)
	app._return_to_main_menu()
	app._finish_history("quit")
	var daily := path.path_join(model.active).path_join("short-"+Time.get_date_string_from_system(true)+".json")
	if not FileAccess.file_exists(daily) or JSON.parse_string(FileAccess.get_file_as_string(daily)).count != 1:
		failures.append("menu quit finalization")
	model.remove_current()
	DirAccess.remove_absolute(path.path_join("profiles.json"))
	DirAccess.remove_absolute(path)
	scene.queue_free()
	await tree.process_frame
	return failures
