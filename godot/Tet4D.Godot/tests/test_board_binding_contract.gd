extends RefCounted

# Unified controls K1: one board binding contract. Every legacy action name is
# a compatibility adapter onto a canonical operation with explicit board
# contexts; each context's effective table is derived from that contract alone.
# The golden fixture is the reviewed binding snapshot: change it only together
# with an intended binding change, so every such change shows as a diff.

const Contract = preload("res://scripts/input/live_input_contract.gd")
const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")
const GOLDEN_PATH := "res://tests/fixtures/board_effective_bindings.json"
# Legacy names that keep a registered binding but dispatch in no board context.
const UNBOUND_ADAPTERS := ["replay_quit"]
const REPEAT_POLICIES := ["repeat", "hold", "edge"]


func run() -> Array:
	var failures: Array = []
	failures.append_array(_check_specs())
	failures.append_array(_check_conflicts())
	failures.append_array(_check_keyboard_defaults())
	failures.append_array(_check_golden())
	failures.append_array(_check_play_availability())
	failures.append_array(_check_explore_availability())
	failures.append_array(_check_glyphs())
	return failures


func _check_specs() -> Array:
	var failures: Array = []
	for operation in Contract.BOARD_OPERATIONS:
		var record: Dictionary = Contract.BOARD_OPERATIONS[operation]
		if str(record.get("repeat", "")) not in REPEAT_POLICIES or str(record.get("label", "")).is_empty():
			failures.append("operation %s needs a label and a repeat policy in %s" % [operation, str(REPEAT_POLICIES)])
	for table in [Contract.ACTION_SPECS, Contract.SHELL_ACTION_SPECS]:
		for action_name in table:
			var spec: Dictionary = table[action_name]
			var operation := str(spec.get("id", ""))
			if not Contract.BOARD_OPERATIONS.has(operation):
				failures.append("%s must name a canonical operation, got '%s'" % [action_name, operation])
			var contexts: Array = spec.get("board_contexts", [])
			for context in contexts:
				if context not in Contract.BOARD_CONTEXTS:
					failures.append("%s names unknown board context %s" % [action_name, context])
			if contexts.is_empty() != (action_name in UNBOUND_ADAPTERS):
				failures.append("%s board contexts %s disagree with the unbound adapter list" % [action_name, str(contexts)])
	for action_name in Contract.BOARD_REPEAT_EXCEPTIONS:
		for context in Contract.BOARD_REPEAT_EXCEPTIONS[action_name]:
			if not Contract.is_board_action_available(action_name, context):
				failures.append("repeat exception %s/%s names a context the action does not dispatch in" % [action_name, context])
	if Contract.board_context("live_3d", false) != "P3" or Contract.board_context("live_2d", true) != "E2":
		failures.append("board_context must name Play/Explore and the dimension")
	return failures


func _check_conflicts() -> Array:
	var failures: Array = []
	for context in Contract.BOARD_CONTEXTS:
		for conflict in Contract.chord_conflicts(context):
			failures.append("%s: chord %s has more than one owner: %s" % [context, conflict[0], str(conflict[1])])
	return failures


# Pre-K1 keyboard semantics (26e7a03), independent of the contract tables and
# generated fixture. Count legacy aliases as one operation per chord and state.
func _check_keyboard_defaults() -> Array:
	var failures: Array = []
	for context in ["P2", "E2", "P3", "E3", "P4", "E4"]:
		var expected := _expected_keys(context)
		var rows := Contract.effective_bindings(context)
		for row in rows:
			var key := "%s/%s" % [row.chord, row.when]
			var actual := [row.id, row.repeat]
			if expected.get(key) != actual:
				failures.append("%s %s expected %s, got %s" % [context, key, str(expected.get(key)), str(actual)])
		for row in rows:
			expected.erase("%s/%s" % [row.chord, row.when])
		if not expected.is_empty():
			failures.append("%s missing keyboard defaults %s" % [context, str(expected)])
	return failures


func _expected_keys(context: String) -> Dictionary:
	var explore := context.begins_with("E")
	var flat := context.ends_with("2")
	var four := context.ends_with("4")
	var keys := {
		"move_x_neg": ["A", "Left"], "move_x_pos": ["D", "Right"],
		"rotate_xy_neg": ["R"], "rotate_xy_pos": ["T"],
		"view_reset": ["0"], "view_fit": ["9"], "fullscreen": ["F11", "Alt+Enter"],
		"main_menu": ["Escape"], "next_dimension": ["Tab"],
	}
	if explore:
		keys.merge({"replace": ["Space"], "retry": ["Backspace"], "move_y_neg": ["Z"], "move_y_pos": ["X"]})
	else:
		keys.merge({"start": ["Enter", "Space"], "hard_drop": ["Space"], "restart": ["Backspace"],
			"pause": ["P"], "opacity_down": ["7"], "opacity_up": ["8"]})
		if not flat:
			keys.inspect = ["Backtick"]
	if not explore or not flat:
		keys.merge({"hold": ["C"], "soft_drop": ["Ctrl", "Shift"]})
	if flat:
		keys["move_y_neg" if explore else "rotate_xy_pos"].append_array(["W", "Up"])
		keys["move_y_pos" if explore else "rotate_xy_neg"].append_array(["S", "Down"])
	else:
		keys.merge({"move_z_neg": ["W", "Up"], "move_z_pos": ["S", "Down"],
			"rotate_xz_neg": ["F"], "rotate_xz_pos": ["G"], "rotate_yz_neg": ["V"], "rotate_yz_pos": ["B"]})
	if four:
		keys.merge({"move_w_neg": ["Q"], "move_w_pos": ["E"], "rotate_xw_neg": ["Y"], "rotate_xw_pos": ["U"],
			"rotate_yw_neg": ["H"], "rotate_yw_pos": ["J"], "rotate_zw_neg": ["N"], "rotate_zw_pos": ["M"],
			"basis_xz_neg": ["1"], "basis_xz_pos": ["2"], "basis_xw_neg": ["3"], "basis_xw_pos": ["4"],
			"basis_zw_neg": ["5"], "basis_zw_pos": ["6"]})
		if explore:
			keys.merge({"basis_xy_neg": ["Alt+1"], "basis_xy_pos": ["Alt+2"], "basis_yz_neg": ["Alt+3"],
				"basis_yz_pos": ["Alt+4"], "basis_yw_neg": ["Alt+5"], "basis_yw_pos": ["Alt+6"],
				"slice_neg": ["["], "slice_pos": ["]"]})
	else:
		keys.help = ["H"]
	if explore or not flat:
		keys.merge({"zoom_in": ["+", "="], "zoom_out": ["-"]})
		# Live 3D gained look and zoom in #277; pre-K1 only 4D and Explorer had them.
		if not flat:
			keys.merge({"look_yaw_left": ["O"], "look_yaw_right": ["L"], "look_pitch_up": ["I"], "look_pitch_down": ["K"]})
	var expected := {}
	for operation: String in keys:
		var policy := "edge"
		if operation.begins_with("move_") and (flat or not operation.begins_with("move_y_")):
			policy = "repeat"
		elif not explore and operation in ["inspect", "soft_drop"]:
			policy = "hold"
		for chord in keys[operation]:
			expected["%s/%s" % [chord, "waiting" if operation == "start" else ""]] = [operation, policy]
	return expected


func _check_golden() -> Array:
	var file := FileAccess.open(GOLDEN_PATH, FileAccess.READ)
	if file == null:
		return ["missing golden binding snapshot %s" % GOLDEN_PATH]
	var golden: Variant = JSON.parse_string(file.get_as_text())
	if not golden is Dictionary:
		return ["golden binding snapshot must be a JSON object"]
	var failures: Array = []
	for context in Contract.BOARD_CONTEXTS:
		var actual: Array = Contract.effective_bindings(context).map(func(row: Dictionary) -> Array: return [row.chord, row.id, row.repeat, row.when])
		var expected: Array = golden.get(context, [])
		if JSON.stringify(actual) != JSON.stringify(expected):
			var missing := expected.filter(func(row) -> bool: return not actual.has(row))
			var added := actual.filter(func(row) -> bool: return not expected.has(row))
			failures.append("%s effective bindings drifted from the golden snapshot: missing %s, added %s" % [context, str(missing), str(added)])
	return failures


func _check_play_availability() -> Array:
	var failures: Array = []
	for mode in TraceReplayAppScript.LIVE_GAMEPLAY_ACTIONS:
		var context := Contract.board_context(mode, false)
		for action_name in TraceReplayAppScript.LIVE_GAMEPLAY_ACTIONS[mode]:
			if not Contract.is_board_action_available(action_name, context):
				failures.append("%s dispatches %s but the contract does not admit it in %s" % [mode, action_name, context])
		# Every contract gameplay binding of the context is routed by Play.
		for action_name in Contract.board_actions(context):
			var kind := str(Contract.BOARD_OPERATIONS[Contract.action_operation(action_name)].kind)
			if kind in ["move", "rotate", "drop", "piece"] and action_name not in TraceReplayAppScript.LIVE_GAMEPLAY_ACTIONS[mode]:
				failures.append("%s admits gameplay action %s that Play %s never routes" % [context, action_name, mode])
	return failures


func _check_explore_availability() -> Array:
	var failures: Array = []
	for dimension in [2, 3, 4]:
		var context := "E%d" % dimension
		var profile: Dictionary = Contract.explorer_profile(dimension)
		var routed := {}
		for spec in profile.input_actions:
			routed[spec.action] = true
			if not Contract.is_board_action_available(spec.action, context):
				failures.append("Explore %dD routes %s outside its contract context" % [dimension, spec.action])
		for action_name in Contract.board_actions(context):
			if action_name.begins_with("explorer_") and not routed.has(action_name):
				failures.append("%s admits %s but Explore does not route it" % [context, action_name])
		# Panels consume availability: every VIEW row names an available action.
		for group in profile.view_groups:
			for item in group.items:
				var metadata: Dictionary = item[2] if item.size() > 2 else {}
				for key in ["negative_action", "positive_action", "action"]:
					var action_name := str(metadata.get(key, ""))
					if not action_name.is_empty() and not Contract.is_board_action_available(action_name, context):
						failures.append("Explore %dD VIEW shows %s outside its contract context" % [dimension, action_name])
		var capabilities: Dictionary = profile.capabilities
		if capabilities.camera_orbit != (dimension > 2) or capabilities.basis_turns != (dimension == 4) or capabilities.slice != (dimension == 4):
			failures.append("Explore %dD capabilities must follow the contract: %s" % [dimension, str(capabilities)])
		for axis in profile.axes:
			var expected_repeat: bool = Contract.repeat_policy(axis.negative_action, context) == "repeat"
			if axis.repeat != expected_repeat:
				failures.append("Explore %dD axis %s repeat must follow the contract" % [dimension, axis.label])
	return failures


func _check_glyphs() -> Array:
	var failures: Array = []
	var event := InputEventKey.new()
	event.keycode = KEY_1
	event.alt_pressed = true
	if Contract.chord_glyph(event, "macOS") != "⌥1":
		failures.append("macOS glyph for Alt+1 must be ⌥1, got %s" % Contract.chord_glyph(event, "macOS"))
	for platform in ["Windows", "Linux"]:
		if Contract.chord_glyph(event, platform) != "Alt+1":
			failures.append("%s glyph for Alt+1 must spell Alt, got %s" % [platform, Contract.chord_glyph(event, platform)])
	return failures
