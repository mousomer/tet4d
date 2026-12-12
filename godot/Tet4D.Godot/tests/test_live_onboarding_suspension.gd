extends RefCounted

func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if tree == null or scene == null:
		return ["onboarding suspension requires replay scene"]
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	var hud = root.get_node_or_null("ReplayHud")
	for mode in ["live_2d", "live_4d"]:
		app._start_configured_live_game(_setup(mode))
		await tree.process_frame
		hud._set_onboarding_visible(true)
		var before := str(app._current_snapshot.get("state_hash", ""))
		app._process(45.0)
		if str(app._current_snapshot.get("state_hash", "")) != before:
			failures.append("%s onboarding must suspend unattended gravity, lock, spawn, and game-over progression" % mode)
		hud._set_onboarding_visible(false)
		app._process(app._live_gravity_interval_seconds + 0.001)
		if str(app._current_snapshot.get("state_hash", "")) == before:
			failures.append("%s dismissal must restore running gameplay" % mode)
	app._start_configured_live_game(_setup("live_2d"))
	await tree.process_frame
	app._unhandled_input(_pause_event())
	hud._set_onboarding_visible(true)
	hud._set_onboarding_visible(false)
	if not app._live_mode_paused():
		failures.append("manual pause must survive onboarding visibility changes")
	app._unhandled_input(_pause_event())
	if app._live_mode_paused():
		failures.append("one ordinary resume must resume after onboarding dismissal")
	app._start_configured_live_game(_setup("live_2d"))
	await tree.process_frame
	hud._set_onboarding_visible(true)
	var step_before := str(hud.onboarding_snapshot().get("step_id", ""))
	app._live_command("live_2d", "move_left")
	if step_before == str(hud.onboarding_snapshot().get("step_id", "")):
		failures.append("accepted tutorial command must still advance 2D onboarding")
	app._start_configured_live_game(_setup("live_4d"))
	await tree.process_frame
	hud._set_onboarding_visible(true)
	var hash_before_view := str(app._current_snapshot.get("state_hash", ""))
	var view_step_before := str(hud.onboarding_snapshot().get("step_id", ""))
	app._apply_live_4d_basis_turn("xw", 1)
	if str(app._current_snapshot.get("state_hash", "")) != hash_before_view:
		failures.append("4D onboarding view instruction must not mutate native gameplay")
	if view_step_before == str(hud.onboarding_snapshot().get("step_id", "")):
		failures.append("4D presentation-only instruction must advance onboarding")
	app._start_configured_live_game(_setup("live_2d"))
	await tree.process_frame
	hud._set_onboarding_visible(false)
	Input.action_press("live_move_right")
	app._process(0.0)
	app._process(app.LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS + 0.001)
	hud._set_onboarding_visible(true)
	app._process(app.LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS + 0.001)
	hud._set_onboarding_visible(false)
	var repeat_before := str(app._current_snapshot.get("state_hash", ""))
	app._process(0.0)
	app._process(0.1)
	if str(app._current_snapshot.get("state_hash", "")) != repeat_before:
		failures.append("onboarding suspension must reset an already-active held repeat")
	app._process(0.13)
	if str(app._current_snapshot.get("state_hash", "")) == repeat_before:
		failures.append("held movement must re-arm and repeat after the normal initial delay")
	Input.action_release("live_move_right")
	app._start_configured_live_game(_setup("live_2d"))
	hud._set_onboarding_visible(true)
	await tree.process_frame
	hud._set_onboarding_visible(false)
	var gravity_interval: float = app._live_gravity_interval_seconds
	app._process(gravity_interval * 0.60)
	var phase_hash := str(app._current_snapshot.get("state_hash", ""))
	hud._set_onboarding_visible(true)
	app._process(gravity_interval * 10.0)
	if str(app._current_snapshot.get("state_hash", "")) != phase_hash:
		failures.append("onboarding must not accumulate a latent gravity catch-up")
	hud._set_onboarding_visible(false)
	app._process(gravity_interval * 0.30)
	if str(app._current_snapshot.get("state_hash", "")) != phase_hash:
		failures.append("onboarding must preserve, not advance, the gravity phase")
	app._process(gravity_interval * 0.11)
	if str(app._current_snapshot.get("state_hash", "")) == phase_hash:
		failures.append("dismissal must resume from the preserved gravity phase")
	hud._set_onboarding_visible(true)
	if not hud.onboarding_suspends_live_gameplay():
		failures.append("visible guide step in an active live mode must suspend gameplay")
	hud._onboarding_panel.visible = false
	if hud.onboarding_suspends_live_gameplay():
		failures.append("hidden onboarding panel must not suspend live gameplay")
	hud._onboarding_panel.visible = true
	await _assert_final_steps_finish(failures, tree, app, hud)
	root.queue_free()
	await tree.process_frame
	return failures

# The last 2D and 3D steps teach shell actions, not native commands. Using the
# taught action must finish the guide and release suspended play; otherwise the
# guide holds the game frozen until it is hidden by hand.
func _assert_final_steps_finish(failures: Array, tree: SceneTree, app, hud) -> void:
	app._start_configured_live_game(_setup("live_2d"))
	await tree.process_frame
	hud._set_onboarding_visible(true)
	for command in ["move_left", "rotate_cw", "hard_drop"]:
		if str(hud.onboarding_snapshot().get("step_id", "")) != "system":
			app._live_command("live_2d", command)
	if str(hud.onboarding_snapshot().get("step_id", "")) != "system":
		failures.append("2D tutorial commands must reach the System controls step")
	app._unhandled_input(_pause_event())
	if bool(hud.onboarding_snapshot().get("visible", true)) or hud.onboarding_suspends_live_gameplay():
		failures.append("pausing on the 2D System controls step must finish the guide and release suspended play")
	if not app._live_mode_paused():
		failures.append("the pause that finishes the 2D guide must still pause the game")
	app._unhandled_input(_pause_event())
	var resumed_hash := str(app._current_snapshot.get("state_hash", ""))
	app._process(app._live_gravity_interval_seconds + 0.001)
	if str(app._current_snapshot.get("state_hash", "")) == resumed_hash:
		failures.append("gravity must run after the 2D guide finishes and play resumes")
	app._start_ordinary_live_mode("live_3d")
	await tree.process_frame
	hud._set_onboarding_visible(true)
	for command in ["move_x_neg", "move_x_pos", "move_z_neg", "move_z_pos", "rotate_xy_neg", "rotate_xy_pos", "rotate_xz_neg", "rotate_xz_pos", "rotate_yz_neg", "rotate_yz_pos", "soft_drop", "hold", "hard_drop"]:
		if str(hud.onboarding_snapshot().get("step_id", "")) != "camera":
			app._live_command("live_3d", command)
	if str(hud.onboarding_snapshot().get("step_id", "")) != "camera":
		failures.append("3D tutorial commands must reach the Move the view step, got %s" % hud.onboarding_snapshot().get("step_id", ""))
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP]:
		var press := InputEventMouseButton.new()
		press.button_index = button
		press.pressed = true
		app._handle_camera_input(press)
		var release := press.duplicate() as InputEventMouseButton
		release.pressed = false
		app._handle_camera_input(release)
	if str(hud.onboarding_snapshot().get("step_id", "")) != "system":
		failures.append("orbit, pan and zoom on the 3D Move the view step must reach System controls")
	app._unhandled_input(_pause_event())
	if bool(hud.onboarding_snapshot().get("visible", true)) or hud.onboarding_suspends_live_gameplay():
		failures.append("pausing on the 3D System controls step must finish the guide and release suspended play")


func _setup(mode: String) -> Dictionary:
	var shape := [6, 6] if mode == "live_2d" else [5, 10, 4, 4]
	return {"schema_version": 2, "contract_version": 1, "mode": mode, "board_preset_id": "standard", "board_shape": shape, "piece_set_id": "classic" if mode == "live_2d" else "standard_4d_5", "random_mode": "fixed_seed", "seed": 1337, "initial_speed_level": 1, "topology_profile": {"contract_version": 1, "rank": shape.size(), "dimensions": shape.duplicate(), "seams": []}}

func _pause_event() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_P
	event.pressed = true
	return event
