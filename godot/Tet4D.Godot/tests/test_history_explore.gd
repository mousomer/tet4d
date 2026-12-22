extends RefCounted

const Cases = preload("res://tests/test_configurable_live_sessions.gd")
const Store = preload("res://scripts/history/player_store.gd")


func run() -> Array:
	var failures := []
	var tree := Engine.get_main_loop() as SceneTree
	var bootstrap = load("res://scenes/game_bootstrap.tscn")
	# Scenes freed before they attach, or before deferred startup, must leave no orphan Nodes.
	await tree.process_frame
	var orphans := _orphans()
	bootstrap.instantiate().free()
	var early = bootstrap.instantiate()
	tree.root.add_child(early)
	early.free()
	await tree.process_frame
	if _orphans() != orphans:
		failures.append("orphan nodes after early teardown: %d" % (_orphans() - orphans))
	var scene = bootstrap.instantiate()
	tree.root.add_child(scene)
	await tree.process_frame
	await tree.process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var path := "user://test-"+Store.uuid()
	var model = Store.new(path)
	app._history = preload("res://scripts/history/activity_recorder.gd").new(model)
	for spec in [["live_2d",[10,20],"classic"],["live_3d",[8,16,8],"embedded_2d"],["live_4d",[8,16,5,8],"embedded_3d"]]:
		for count in [9,10,12]:
			model.create("Synthetic")
			var setup = Cases.new()._setup(spec[0],"",spec[1],spec[2],1337,3)
			if not app._start_configured_live_game(setup): return ["setup"]
			hud._set_onboarding_visible(false)
			app._history_tick()
			app._history.advance(120001)
			for i in count:
				var side := "move_left" if i%2 else "move_right"
				if spec[0] != "live_2d": side = "move_x_neg" if i%2 else "move_x_pos"
				for step in 4: app._live_command(spec[0],side)
				app._live_command(spec[0],"hard_drop")
			if app._history.doc.get("locks",-1) != count: return ["native locks "+str(spec)]
			var score: int = app._history.doc.score
			var folder: String = path.path_join(model.active)
			hud._cockpit_explore.pressed.emit()
			if app._practice == null: return ["cockpit transition"]
			var files := DirAccess.get_files_at(ProjectSettings.globalize_path(folder))
			if files.size() != 1: return ["missing or duplicate record"]
			var data = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(files[0])))
			print("CASE ",spec[0]," locks ",count," end ",data.get("end","daily")," rows ",files.size())
			if count == 9:
				if data.get("count") != 1: failures.append("daily")
			elif data.get("end") != "switch" or data.locks != count or data.score != score or data.windows.size()!=2 or data.windows.back().duration_ms <= 0:
				failures.append("switch "+spec[0])
			model.remove_current()
	# Top-out persists immediately. A later exit must not count that game twice.
	for explore in [true,false]:
		model.create("Terminal")
		var setup = Cases.new()._setup("live_2d","",[10,20],"classic",1337,3)
		app._start_configured_live_game(setup)
		hud._set_onboarding_visible(false)
		app._history.advance(120000)
		for i in 40:
			if app._history.doc.is_empty(): break
			app._live_command("live_2d","hard_drop")
		if not app._history.doc.is_empty(): return ["expected native top-out"]
		var folder: String = path.path_join(model.active)
		var files := DirAccess.get_files_at(ProjectSettings.globalize_path(folder))
		if files.size() != 1: return ["top-out persistence"]
		var file := folder.path_join(files[0])
		var before := FileAccess.get_file_as_string(file)
		if explore: hud._cockpit_explore.pressed.emit()
		else: app._reset_live("live_2d")
		if DirAccess.get_files_at(ProjectSettings.globalize_path(folder)).size()!=1 or FileAccess.get_file_as_string(file)!=before:
			failures.append("duplicate top-out")
		model.edit({"record":false})
		model.remove_current()
	# If Explorer cannot place its piece, the configured board stays live and is recorded as play.
	model.create("Fallback")
	var fallback = Cases.new()._setup("live_2d","",[10,20],"classic",1337,3)
	app._start_configured_live_game(fallback)
	hud._set_onboarding_visible(false)
	app._history.advance(30000)
	for i in 12:
		app._live_command("live_2d","hard_drop")
	var bridge = app._live_bridge
	var failing := FailingPose.new()
	failing._api_instance = bridge._api_instance
	app._live_bridge = failing
	hud._cockpit_explore.pressed.emit()
	app._live_bridge = bridge
	var fallback_files := DirAccess.get_files_at(ProjectSettings.globalize_path(path.path_join(model.active)))
	if app._practice != null or app._history.doc.get("kind","") != "play" or fallback_files.size() != 1:
		failures.append("explorer failure left live play unrecorded")
	model.edit({"record":false})
	model.remove_current()
	DirAccess.remove_absolute(path.path_join("profiles.json"))
	DirAccess.remove_absolute(path)
	scene.queue_free()
	await tree.process_frame
	return failures


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


class FailingPose extends "res://scripts/native/tet4d_core_bridge.gd":
	func native_piece_pose_diagnostic(_dims: Array, _piece_cells: Array, _occupied_cells: Array = []) -> Dictionary:
		return {"legal": false}
