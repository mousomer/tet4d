extends RefCounted

const Model = preload("res://scripts/ui/onboarding/live_onboarding_model.gd")
const Contract = preload("res://scripts/input/live_input_contract.gd")

func run() -> Array:
	var failures: Array = []
	var model = Model.new()
	model.select_mode("live_2d")
	if str(model.snapshot().get("step_id")) != "move": failures.append("2D onboarding should begin with movement")
	if model.consume_command_result("move_left", "blocked"): failures.append("rejected movement must not advance onboarding")
	if not model.consume_command_result("move_left", "accepted"): failures.append("accepted movement should advance onboarding")
	if str(model.snapshot().get("step_id")) != "rotate": failures.append("2D movement should advance to rotation")
	model.consume_command_result("rotate_cw", "accepted")
	model.consume_command_result("hard_drop", "accepted")
	if str(model.snapshot().get("step_id")) != "system": failures.append("accepted rotation and drop should reach system guidance")
	if model.consume_action("camera_zoom"): failures.append("an action the System controls step does not teach must not finish it")
	if model.consume_command_result("move_left", "accepted"): failures.append("gameplay commands must not finish the System controls step")
	for action in ["pause", "restart", "main_menu"]:
		var system_model = Model.new()
		system_model.select_mode("live_2d")
		for command in ["move_left", "rotate_cw", "hard_drop"]:
			system_model.consume_command_result(command, "accepted")
		if not system_model.consume_action(action): failures.append("%s should finish the 2D System controls step" % action)
		if system_model.is_visible(): failures.append("finishing the last 2D step should close the guide after %s" % action)
	# Owner, 56H round 2: the 3D guide has the player use every relevant key.
	var guide_3d = Model.new()
	guide_3d.select_mode("live_3d")
	var steps_3d := [
		["move", ["move_x_neg", "move_x_pos", "move_z_neg", "move_z_pos"], []],
		["rotate", ["rotate_xy_neg", "rotate_xy_pos", "rotate_xz_neg", "rotate_xz_pos", "rotate_yz_neg", "rotate_yz_pos"], []],
		["drop", ["soft_drop", "hold", "hard_drop"], []],
		["camera", [], ["camera_orbit", "camera_pan", "camera_zoom"]],
	]
	for entry in steps_3d:
		var items: Array = entry[1] + entry[2]
		for index in items.size():
			var item := str(items[index])
			if str(guide_3d.snapshot().get("step_id")) != str(entry[0]):
				failures.append("3D guide must stay on %s until every key is used; left before %s" % [entry[0], item])
				break
			if index > 0 and not str(guide_3d.snapshot().get("body")).contains("Still to try"):
				failures.append("3D guide step %s must name the keys still to try" % entry[0])
			# A repeat of a used key never counts as a new one.
			if index > 0:
				var repeat := str(items[0])
				if repeat in entry[1]: guide_3d.consume_command_result(repeat, "accepted")
				else: guide_3d.consume_action(repeat)
			if item in entry[1]: guide_3d.consume_command_result(item, "accepted")
			else: guide_3d.consume_action(item)
	if str(guide_3d.snapshot().get("step_id")) != "system": failures.append("every 3D key should reach the System controls step")
	if guide_3d.consume_action("camera_zoom"): failures.append("a camera gesture must not finish the 3D System controls step")
	if not guide_3d.consume_action("pause") or guide_3d.is_visible(): failures.append("pause should finish and close the 3D guide")
	for mode in Model.MODE_STEPS:
		for step: Dictionary in Model.MODE_STEPS[mode]:
			if step.get("accepted_commands", []).is_empty() and step.get("accepted_actions", []).is_empty() and str(step.get("predicate", "")).is_empty():
				failures.append("%s guide step %s has no way to finish" % [mode, step.get("id")])
	model.select_mode("live_4d")
	if str(model.snapshot().get("step_id")) != "same_object": failures.append("4D basis instruction should begin with object invariance")
	model.consume_basis_state({"key": "1,2,3,4", "slots": [1, 2, 3, 4], "slice_axis": "+W"})
	if not model.consume_basis_state({"key": "4,2,3,-1", "slots": [4, 2, 3, -1], "slice_axis": "-X"}): failures.append("a basis turn should complete object invariance")
	if str(model.snapshot().get("step_id")) != "useful_slice": failures.append("object invariance should advance to useful slicing")
	if not model.consume_basis_state({"key": "-4,2,3,1", "slots": [-4, 2, 3, 1], "slice_axis": "+X"}): failures.append("a non-W slice should complete useful slicing")
	if model.consume_command_result("move_w_pos", "accepted"): failures.append("coordinate guidance must require navigation along the current signed slice axis")
	if not model.consume_command_result("move_x_pos", "accepted"): failures.append("accepted current-slice navigation should find the coordinate")
	if str(model.snapshot().get("step_id")) != "match_basis": failures.append("coordinate navigation should advance to exact basis matching")
	if not model.consume_basis_state({"key": "4,2,3,-1", "slots": [4, 2, 3, -1], "slice_axis": "-X"}): failures.append("exact target basis should complete target matching")
	if str(model.snapshot().get("step_id")) != "inspect_placement": failures.append("basis match should advance to placement inspection")
	if not model.consume_basis_state({"key": "1,2,3,4", "slots": [1, 2, 3, 4], "slice_axis": "+W"}): failures.append("another exact basis turn should complete placement inspection")
	model.dismiss()
	if model.is_visible(): failures.append("dismissal should hide guidance for the current launch")
	failures.append_array(_check_taught_keys())
	return failures


# What the guides say with the default keys, word for word, and that a rebound
# key is the one taught.
func _check_taught_keys() -> Array:
	var failures: Array = []
	var saved := {}
	for action in Contract.ACTION_SPECS:
		if InputMap.has_action(action):
			saved[action] = InputMap.action_get_events(action)
			InputMap.erase_action(action)
	var expected := {
		"live_2d/move": "Move with A/D or Left/Right. They follow the view horizontally.",
		"live_2d/rotate": "Rotate clockwise with T, W or Up, and counter-clockwise with R, S or Down. T and R are the same XY keys as in 3D and 4D. XY turns stay fixed to the board and look reversed from behind.",
		"live_2d/drop": "Hold Shift for Soft Drop. Space locks the piece immediately.",
		"live_2d/system": "P pauses. Backspace restarts. Esc returns to the Main Menu. Use one to finish the guide.",
		"live_3d/move": "Movement uses X and Z; falling is separate. Move along X with A/D or Left/Right and along Z with W/S or Up/Down. Try all four directions.",
		"live_3d/rotate": "Rotate in the XY, XZ, and YZ planes, both ways: R/T turn XY, F/G turn XZ, V/B turn YZ.",
		"live_3d/drop": "Hold Shift for Soft Drop, press C to put the piece in HOLD, and Space to lock it immediately.",
		"live_3d/camera": "Camera movement changes only the view, not the piece. Orbit, pan, and zoom the view once each. Double-click fits the board again; 0 restores the canonical view.",
		"live_3d/system": "P pauses and resumes. Backspace restarts. Esc returns to the Main Menu. Use one to finish the guide.",
		"live_4d/same_object": "Turn the view with 1/2. The board looks different, but the falling piece stays the same.",
		"live_4d/useful_slice": "Slice the board another way with 3/4 or 5/6. W then runs inside each board.",
		"live_4d/find_coordinate": "The marked cell never moves in 4D. Use Q/E to move the piece from slice to slice towards it.",
		"live_4d/match_basis": "Turn the view until it reads View: +W · +Y · +Z / Slice: -X. 1/2, 3/4 and 5/6 each turn it a quarter.",
	}
	for mode in Model.MODE_STEPS:
		for step: Dictionary in Model.MODE_STEPS[mode]:
			var name := "%s/%s" % [mode, step.id]
			var text := Model._with_keys(step.body)
			if text != expected.get(name, step.body):
				failures.append("%s guide must teach: %s; got: %s" % [name, expected.get(name, step.body), text])
	var rebound := InputEventKey.new()
	rebound.keycode = KEY_J
	InputMap.add_action("live_hold")
	InputMap.action_add_event("live_hold", rebound)
	if not Model._with_keys(Model.MODE_STEPS.live_3d[2].body).contains("press J to put"):
		failures.append("the 3D guide must teach a rebound Hold key")
	InputMap.erase_action("live_hold")
	for action in saved:
		InputMap.add_action(action)
		for event in saved[action]:
			InputMap.action_add_event(action, event)
	return failures
