extends SceneTree

const Store = preload("res://scripts/history/player_store.gd")
const Cases = preload("res://tests/test_configurable_live_sessions.gd")
const Inputs = preload("res://scripts/input/live_input_contract.gd")


func _initialize() -> void:
	call_deferred("produce")


func produce() -> void:
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var model = Store.new(OS.get_cmdline_user_args()[0])
	model.create("Synthetic")
	var recorder = preload("res://scripts/history/activity_recorder.gd").new(model)
	app._history = recorder
	for spec in [["live_2d",[10,20],"classic"],["live_3d",[8,16,8],"embedded_2d"],["live_4d",[8,16,5,8],"embedded_3d"]]:
		var setup = Cases.new()._setup(spec[0],"",spec[1],spec[2],1337,3)
		if not app._start_configured_live_game(setup): quit(1); return
		hud._set_onboarding_visible(false)
		app._history_tick()
		var config: Dictionary = recorder.doc.config.duplicate(true)
		# Native dispatch, then the actual Explorer command catalogue.
		recorder.advance(100)
		for i in 12:
			var side := "move_left" if i%2 else "move_right"
			if spec[0] != "live_2d": side = "move_x_neg" if i%2 else "move_x_pos"
			for step in 4: app._live_command(spec[0],side)
			app._live_command(spec[0],"hard_drop")
		hud._cockpit_explore.pressed.emit()
		recorder.advance(120001)
		var profile := Inputs.explorer_profile(spec[1].size())
		for entry in profile.input_actions:
			app._practice_action(entry.command)
		for cmd in ["target","piece_0","view_reset","view_fit","board_x_pos","topology_bounded"]:
			app._practice_action(cmd)
		recorder.finish("switch")
		# Controlled active clock and native receipt shape for analytical oracles.
		recorder.begin("play",config,{})
		recorder.advance(100)
		recorder.action("move_left")
		recorder.advance(200)
		recorder.action("move_right")
		recorder.advance(50)
		recorder.action("move_right",false)
		recorder.action("move_left",true,false,true)
		recorder.action("camera_orbit")
		recorder.travel("orbit",-90)
		recorder.action("camera_pan")
		recorder.travel("pan",0.5)
		recorder.action("camera_zoom")
		recorder.travel("zoom",0.25)
		recorder.advance(240000)
		for i in 10:
			recorder.observe("tick","gravity",{"revision":i+1,"outcome":"accepted","lock":{"completed":true},"completion":{"layers":[1,2] if i==0 else []}},{"score":17},false)
		recorder.finish("quit")
		recorder.begin("play",config,{})
		recorder.advance(700)
		recorder.finish("quit")
	scene.queue_free()
	await process_frame
	quit()
