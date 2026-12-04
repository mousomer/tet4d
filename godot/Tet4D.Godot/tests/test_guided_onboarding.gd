extends RefCounted

const Model = preload("res://scripts/ui/onboarding/live_onboarding_model.gd")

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
	for action in ["camera_orbit", "camera_pan", "camera_zoom", "fit_view", "reset_view"]:
		var camera_model = Model.new()
		camera_model.select_mode("live_3d")
		camera_model.consume_command_result("move_x_pos", "accepted")
		camera_model.consume_command_result("rotate_xy_pos", "accepted")
		if str(camera_model.snapshot().get("step_id")) != "camera": failures.append("3D movement and rotation should reach the view step")
		if camera_model.consume_action("pause"): failures.append("pause must not finish the 3D view step")
		if not camera_model.consume_action(action): failures.append("%s should finish the 3D view step" % action)
		if camera_model.is_visible(): failures.append("finishing the last 3D step should close the guide after %s" % action)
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
	return failures
