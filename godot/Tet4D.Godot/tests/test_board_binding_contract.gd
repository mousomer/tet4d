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
const UNBOUND_ADAPTERS := ["explorer_move_up", "explorer_move_down", "replay_quit"]
const REPEAT_POLICIES := ["repeat", "hold", "edge"]


func run() -> Array:
	var failures: Array = []
	failures.append_array(_check_specs())
	failures.append_array(_check_conflicts())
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
