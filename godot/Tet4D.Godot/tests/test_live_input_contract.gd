extends RefCounted

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const ReplayHudScript = preload("res://scripts/ui/replay_hud.gd")


func run() -> Array:
	var failures: Array = []
	var specs := LiveInputContractScript.action_specs()
	var hold_spec: Dictionary = specs.get("live_hold", {})
	if hold_spec.get("keys", []) != [KEY_C] or int(hold_spec.get("display_key", KEY_NONE)) != KEY_C:
		failures.append("Hold must have exactly one semantic C binding in the public input authority")
	for roll_action in ["live_4d_camera_roll_left", "live_4d_camera_roll_right"]:
		if specs.has(roll_action):
			failures.append("normal Live 4D must not register %s" % roll_action)
	for action_id in ["live_3d_soft_drop", "live_4d_soft_drop"]:
		var spec: Dictionary = specs.get(action_id, {})
		if spec.is_empty() or int(spec.get("display_key", KEY_NONE)) != KEY_SHIFT:
			failures.append("%s must display Shift as its canonical soft drop binding" % action_id)
		if not KEY_SHIFT in spec.get("keys", []) or not KEY_CTRL in spec.get("keys", []):
			failures.append("%s must accept Shift with undisplayed Ctrl compatibility" % action_id)
		if not spec.get("forbidden_keys", []).is_empty():
			failures.append("%s must not forbid its canonical Shift binding" % action_id)
		for candidate_action in specs:
			if candidate_action == action_id:
				continue
			var same_mode := str(candidate_action).begins_with("live_3d_") if action_id.begins_with("live_3d_") else str(candidate_action).begins_with("live_4d_")
			if same_mode and KEY_SHIFT in specs.get(candidate_action, {}).get("keys", []):
				failures.append("%s must be the only %s action that claims Shift, found %s" % [action_id, "3D" if action_id.begins_with("live_3d_") else "4D", candidate_action])
	var explorer_groups := LiveInputContractScript.practice_view_control_groups("live_4d")
	var explorer_exact: Array = explorer_groups.filter(func(group): return group.cockpit_role == "view_exact")[0].items
	if explorer_exact.size() != 6 or LiveInputContractScript.exact_camera_rotation_specs().size() != 3:
		failures.append("Explorer must expose all six planes while ordinary Play retains three exact camera pairs")
	for plane in ["xy", "yz", "yw"]:
		for direction in ["neg", "pos"]:
			var action := "explorer_view_%s_%s" % [plane, direction]
			var defaults := LiveInputContractScript.binding_events(action)
			# Shift is soft drop in 3D/4D; a Shift chord would also drop the piece.
			if defaults.size() != 1 or not defaults[0].alt_pressed or defaults[0].shift_pressed:
				failures.append("%s must register and display an Option (Alt) Explorer-only binding without Shift" % action)
	var camera_specs := LiveInputContractScript.camera_control_specs()
	for control_id in ["camera_orbit", "camera_pan", "camera_zoom"]:
		if not camera_specs.has(control_id) or not bool(camera_specs[control_id].get("public", false)):
			failures.append("public camera control %s must have one descriptor" % control_id)
	if LiveInputContractScript.camera_control_for_button(MOUSE_BUTTON_LEFT) != "camera_orbit":
		failures.append("left drag must retain the shared primary-orientation binding id")
	if LiveInputContractScript.camera_control_for_button(MOUSE_BUTTON_RIGHT) != "camera_pan":
		failures.append("right drag must resolve to camera translation")
	if LiveInputContractScript.camera_control_for_button(MOUSE_BUTTON_WHEEL_UP) != "camera_zoom":
		failures.append("ordinary wheel must resolve to zoom")
	if not LiveInputContractScript.camera_control_for_button(MOUSE_BUTTON_MIDDLE).is_empty():
		failures.append("middle drag must not retain an undocumented pan binding")
	var helper := ReplayHudScript.live_4d_hint_text()
	for required in ["Shift Soft Drop", "C Hold", "Reset View (basis, slice orientation, framing)", "Fit View (framing only)", "Left Drag Orient slices", "Right Drag Translate framing", "Wheel Zoom"]:
		if not helper.contains(required):
			failures.append("helper must render the authoritative control: %s" % required)
	var group_names: Array = []
	for group in LiveInputContractScript.control_hint_groups("live_4d"):
		group_names.append(str(group.get("group", "")))
	for required_group in ["Piece movement", "Piece rotation", "Exact camera rotation", "Slice orientation", "Framing", "Drop", "Session", "Navigation"]:
		if required_group not in group_names:
			failures.append("Live 4D help must retain the %s category" % required_group)
	for forbidden in ["Roll left / right", "Rotate camera"]:
		if helper.contains(forbidden):
			failures.append("normal Live 4D helper must not advertise %s" % forbidden)
	# Tab cycles within the surface; Replay Demos is reached only from Diagnostics.
	var tab_targets := {"live_2d": "Play 3D", "live_3d": "Play 4D", "live_4d": "Play 2D"}
	for mode in tab_targets:
		var navigation := _group_items(LiveInputContractScript.control_hint_groups(mode), "Navigation")
		if not navigation.has(["Tab", tab_targets[mode]]):
			failures.append("%s help must show Tab as %s, got %s" % [mode, tab_targets[mode], str(navigation)])
	for obsolete in ["Shift +", "Middle / Right", "Shift-wheel"]:
		if helper.to_lower().contains(obsolete.to_lower()):
			failures.append("helper must not advertise obsolete control: %s" % obsolete)
	var expected_basis_keys := {
		"view_zx_neg": KEY_1,
		"view_zx_pos": KEY_2,
		"view_xw_neg": KEY_3,
		"view_xw_pos": KEY_4,
		"view_zw_neg": KEY_5,
		"view_zw_pos": KEY_6,
	}
	var expected_camera_planes := ["XZ", "XW", "ZW"]
	var expected_piece_planes := ["XY", "XZ", "YZ", "XW", "YW", "ZW"]
	var camera_rotation_specs := LiveInputContractScript.exact_camera_rotation_specs()
	var piece_specs := LiveInputContractScript.rotation_control_specs("piece")
	if camera_rotation_specs.map(func(spec: Dictionary) -> String: return str(spec.get("plane", ""))) != expected_camera_planes:
		failures.append("exact camera rotation descriptors must preserve XZ, XW, ZW presentation order")
	if piece_specs.map(func(spec: Dictionary) -> String: return str(spec.get("plane", ""))) != expected_piece_planes:
		failures.append("piece rotation descriptors must cover every canonical plane in one source")
	for spec in camera_rotation_specs:
		if str(spec.get("owner", "")) != "camera" or not LiveInputContractScript.ACTION_SPECS.has(str(spec.get("negative_action", ""))) or not LiveInputContractScript.ACTION_SPECS.has(str(spec.get("positive_action", ""))):
			failures.append("camera rotation descriptors must resolve to public action bindings")
	var reserved_keys := []
	for action_id in ["live_4d_rotate_xw_neg", "live_4d_rotate_xw_pos", "live_4d_rotate_zw_neg", "live_4d_rotate_zw_pos", "live_4d_soft_drop", "live_4d_hard_drop", "live_4d_camera_yaw_left", "live_4d_camera_yaw_right", "live_4d_camera_pitch_up", "live_4d_camera_pitch_down"]:
		reserved_keys.append_array(specs.get(action_id, {}).get("keys", []))
	for action_id in expected_basis_keys:
		var keycode := int(expected_basis_keys[action_id])
		if specs.get(action_id, {}).get("keys", []) != [keycode]:
			failures.append("%s must reuse the canonical repository basis binding" % action_id)
		if keycode in reserved_keys:
			failures.append("%s must not collide with piece rotation, drop, or camera actions" % action_id)
	for dimension in [2, 3, 4]:
		var profile: Dictionary = LiveInputContractScript.explorer_profile(dimension)
		if profile.axes.size() != dimension or profile.rotation_planes.size() != dimension * (dimension - 1) / 2:
			failures.append("Explorer descriptor must expose exactly its dimension's axes and planes")
		var commands: Array = []
		for record in profile.axes + profile.rotation_planes:
			for sign_name in ["negative", "positive"]:
				var command: String = record[sign_name + "_command"]
				if command in commands or not LiveInputContractScript.ACTION_SPECS.has(record[sign_name + "_action"]):
					failures.append("Explorer descriptor commands must be unique and bind existing action IDs")
				commands.append(command)
		if profile.topologies.size() != 8 or profile.topologies[1].disabled != (dimension != 2) or profile.topologies[4].disabled != (dimension != 2):
			failures.append("Explorer topology availability must respect native dimension support")
		profile.axes.clear()
		profile.session.retry.label = "mutated fixture"
		var fresh: Dictionary = LiveInputContractScript.explorer_profile(dimension)
		if fresh.axes.size() != dimension or fresh.session.retry.label != "Retry object":
			failures.append("Explorer profiles must not share mutable returned data")
	return failures


func _group_items(groups: Array, group_name: String) -> Array:
	for group in groups:
		if str(group.get("group", "")) == group_name:
			return group.get("items", [])
	return []
