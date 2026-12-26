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
	app._finish_all_history()
	var daily := path.path_join(model.active).path_join("short-"+Time.get_date_string_from_system(true)+".json")
	if not FileAccess.file_exists(daily) or JSON.parse_string(FileAccess.get_file_as_string(daily)).count != 1:
		failures.append("menu quit finalization")
	failures.append_array(_check_menu_visits(app,hud,recorder,classic,daily))
	model.remove_current()
	DirAccess.remove_absolute(path.path_join("profiles.json"))
	DirAccess.remove_absolute(path)
	scene.queue_free()
	await tree.process_frame
	return failures


# A visit to the Main Menu is a pause in the record, not the end of it.
func _check_menu_visits(app, hud, recorder, setup: Dictionary, daily: String) -> Array:
	var failures := []
	var saved_games := func() -> int: return int(JSON.parse_string(FileAccess.get_file_as_string(daily)).count)
	_start_recorded(app,hud,setup)
	var record: String = recorder.doc.record_id
	var before: int = saved_games.call()
	app._live_command("live_2d","hard_drop")
	app._return_to_main_menu()
	if saved_games.call() != before: failures.append("a menu visit must not end the record")
	app._return_to_viewer_from_navigation()
	if recorder.doc.get("record_id","") != record: failures.append("the same game must keep its record after the menu")
	app._live_command("live_2d","hard_drop")
	if recorder.doc.get("locks",0) != 2: failures.append("locks after the menu must be recorded")
	# A new game from the menu ends the one left there, once.
	app._return_to_main_menu()
	app._start_configured_live_game(setup)
	if saved_games.call() != before+1 or recorder.doc.get("record_id",record) == record: failures.append("a new game must end the one left at the menu")
	# A handheld system may stop a paused app: save at once, and record the rest separately.
	_start_recorded(app,hud,setup)
	record = recorder.doc.record_id
	before = saved_games.call()
	app._return_to_main_menu()
	app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if saved_games.call() != before+1: failures.append("a system pause must save the game left at the menu")
	app._return_to_viewer_from_navigation()
	if recorder.doc.is_empty() or recorder.doc.record_id == record: failures.append("a game resumed after a system pause must be recorded")
	recorder.doc.clear()
	return failures


func _start_recorded(app, hud, setup: Dictionary) -> void:
	app._start_configured_live_game(setup)
	hud._set_onboarding_visible(false)
	app._history_tick()
	app._history.advance(1000)
