extends RefCounted

# VIEW, Help and the real input path must agree with the VIEW action table in
# every Play and Explore mode: each applicable operation is shown in VIEW and
# in Help with its bound keys, nothing else is shown as a VIEW command, and a
# press of each bound action, pushed through the viewport like a key press,
# runs exactly that row's command without touching gameplay state. The VIEW
# panel offers exactly those commands, each as a control that a real mouse
# click runs, and shows the key that runs it.

const Contract = preload("res://scripts/input/live_input_contract.gd")
const Probe = preload("res://tests/fixtures/view_command_probe.gd")

const PLAY_SHAPES := {2: [6, 6], 3: [6, 10, 6], 4: [5, 10, 4, 4]}
const PLAY_PIECE_SETS := {2: "classic", 3: "native_3d", 4: "standard_4d_5"}

class HistoryProbe:
	var names: Array = []
	var doc := {}
	func action(name: String, _ok := true, _terminal := false, _automatic := false) -> void:
		names.append(name)
	func travel(_method: String, _amount: float) -> void:
		pass


var failures: Array = []


func run() -> Array:
	for context in Contract.VIEW_CONTEXTS:
		for dimension in [2, 3, 4]:
			_check_surfaces(context, dimension)
	for dimension in [2, 3, 4]:
		var dispatched: Array = Contract.explorer_profile(dimension).input_actions.filter(func(spec): return spec.kind == "view")
		_check(dispatched == Contract.view_input_actions("explore", dimension), "explore %dD key dispatch must be the VIEW table's actions" % dimension)
	await _check_real_input()
	return failures


func _check_surfaces(context: String, dimension: int) -> void:
	var mode := "live_%dd" % dimension
	var label := "%s %dD" % [context, dimension]
	var view_groups: Array = Contract.view_control_groups(mode) if context == "live" else Contract.practice_view_control_groups(mode)
	var help_groups: Array = Contract.full_help_groups(mode if context == "live" else "explore_%dd" % dimension, {}, {})
	var expected := {}
	for row in Contract.view_actions(context, dimension):
		for index in row.actions.size():
			expected[str(row.commands[index])] = str(row.actions[index])
	# Derive completeness independently of the presentation table.
	var board := Contract.board_context(mode, context == "explore")
	var required := {}
	for action in Contract.board_actions(board):
		var command := Contract.action_operation(action)
		if Contract.BOARD_OPERATIONS[command].kind in ["view", "basis"] and command != "inspect":
			required[command] = action
	_check(required == expected, "%s VIEW must cover K1 actions %s, got %s" % [label, required, expected])
	for surface in [["VIEW", view_groups], ["Help", help_groups]]:
		var shown := _shown_commands(surface[1])
		for command in expected:
			if not shown.has(command):
				_check(false, "%s %s must show %s" % [label, surface[0], command])
				continue
			_check(shown[command].action == expected[command], "%s %s %s must name %s, got %s" % [label, surface[0], command, expected[command], shown[command].action])
			_check(str(shown[command].binding).contains(Contract.display_key(expected[command])), "%s %s %s must show the %s key, got %s" % [label, surface[0], command, Contract.display_key(expected[command]), shown[command].binding])
		for command in shown:
			_check(expected.has(command), "%s %s shows %s, which no %s key dispatches" % [label, surface[0], command, context])


# command -> {action, binding text} for every item that carries VIEW metadata.
func _shown_commands(groups: Array) -> Dictionary:
	var shown := {}
	for group in groups:
		for item in group.get("items", []):
			var metadata: Dictionary = item[2] if item.size() > 2 and item[2] is Dictionary else {}
			for prefix in ["negative_", "positive_", ""]:
				if metadata.has(prefix + "command"):
					shown[str(metadata[prefix + "command"])] = {"action": str(metadata[prefix + "action"]), "binding": str(item[0])}
	return shown


func _check_real_input() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	# Replacing the script resets exported properties to their defaults.
	var product: String = app.product_id
	app.set_script(Probe)
	app.product_id = product
	tree.root.add_child(scene)
	app.set_process(false)
	var hud = scene.get_node("ReplayHud")
	for frame in 10:
		await tree.process_frame
	hud._set_onboarding_visible(false)
	for dimension in [2, 3, 4]:
		app._start_configured_live_game(_setup(dimension))
		for frame in 3:
			await tree.process_frame
		var hash_before := str(app._live_bridge.live_state_hash(dimension))
		_press_each(app, "live", dimension)
		await _click_each(app, hud, "live", dimension)
		await tree.process_frame
		_check(str(app._live_bridge.live_state_hash(dimension)) == hash_before, "live %dD VIEW commands must not change gameplay state" % dimension)
	for dimension in [2, 3, 4]:
		app._start_practice(dimension)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		for frame in 3:
			await tree.process_frame
		var cells_before: Array = app._practice.cells.duplicate(true)
		_press_each(app, "explore", dimension)
		await _click_each(app, hud, "explore", dimension)
		_check(app._practice.cells == cells_before, "explore %dD VIEW commands must not move the piece" % dimension)
	scene.queue_free()
	await tree.process_frame


# Names game_history_v6.schema.json accepts; the hosted database checks them too.
func _history_name(command: String) -> String:
	if command in ["view_front", "view_back", "view_plan", "view_bottom"]:
		return "camera_orbit"
	if command.begins_with("pan_"):
		return "camera_pan"
	if command.begins_with("quarter_"):
		return "camera_" + command.trim_prefix("quarter_")
	if command.begins_with("basis_"):
		return command.replace("basis_", "camera_turn_")
	if command.begins_with("slice_"):
		return command
	if command.begins_with("view_"):
		return "camera_" + command.trim_prefix("view_") + "_view"
	return "camera_" + command.trim_prefix("look_")


func _press_each(app, context: String, dimension: int) -> void:
	var real_history = app._history
	app._history = HistoryProbe.new()
	if context == "live" or dimension < 4:
		app._on_view_requested("slice_pos")
		_check(app._history.names.is_empty(), "Stale Slice must be ignored outside Explore 4D")
	for spec in Contract.view_input_actions(context, dimension):
		app.view_commands.clear()
		app._history.names.clear()
		for pressed in [true, false]:
			var event: InputEventKey = Contract.default_binding_events(spec.action)[0]
			event.pressed = pressed
			app.get_viewport().push_input(event)
		_check(app._history.names == [_history_name(spec.command)], "%s %dD %s history: %s" % [context, dimension, spec.command, app._history.names])
		_check(app.view_commands == [spec.command], "%s %dD %s must run %s once, ran %s" % [context, dimension, spec.action, spec.command, app.view_commands])
	app._history = real_history


func _click_each(app, hud, context: String, dimension: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var strip = hud._live_view_control_strip
	var label := "%s %dD panel" % [context, dimension]
	if not strip.is_expanded():
		_click(app, strip._toggle)
		for frame in 3:
			await tree.process_frame
	_check(strip.is_expanded(), "%s must open when its View header is clicked" % label)
	var expected: Array = Contract.view_input_actions(context, dimension)
	var buttons: Array = strip.controls()
	var real_history = app._history
	app._history = HistoryProbe.new()
	var shown: Array = buttons.map(func(button): return str(button.get_meta("view_command")))
	var commands: Array = expected.map(func(spec): return spec.command)
	shown.sort()
	commands.sort()
	_check(shown == commands, "%s must offer exactly %s, got %s" % [label, commands, shown])
	for spec in expected:
		var matches: Array = buttons.filter(func(button): return button.get_meta("view_command") == spec.command)
		if matches.size() != 1:
			continue
		var button: Button = matches[0]
		_check(button.is_visible_in_tree() and button.get_meta("binding_action") == spec.action, "%s %s must be visible and bound to %s" % [label, spec.command, spec.action])
		if not spec.command in strip.UNLABELLED_KEYS:
			var key := Contract.compact_key(spec.action)
			var row: Node = button.get_parent()
			var title := row.get_parent().get_node_or_null(str(row.name).replace("ViewRow__", "ViewRowTitle__")) as Label
			# A row may name its keys' shared modifier once, in its title.
			var modifier := Contract.key_modifiers(spec.action)
			if title != null and not modifier.is_empty() and title.text.ends_with(" " + modifier.trim_suffix("+")):
				key = key.trim_prefix(modifier)
			_check(button.text.contains(key), "%s %s must show its key %s, got %s" % [label, spec.command, key, button.text])
		app.view_commands.clear()
		app._history.names.clear()
		var check_look: bool = context == "live" and dimension == 4 and spec.command.begins_with("look_")
		var yaw: bool = spec.command.begins_with("look_yaw")
		var orientation = app._live_4d_local_orientation
		var before := 0.0
		if check_look:
			before = orientation.local_yaw if yaw else orientation.local_pitch
		_click(app, button)
		if check_look:
			var after: float = orientation.local_yaw if yaw else orientation.local_pitch
			_check(not is_equal_approx(before, after), "%s must rotate the 4D view" % spec.command)
		_check(app._history.names == [_history_name(spec.command)], "%s %dD %s history: %s" % [context, dimension, spec.command, app._history.names])
		_check(app.view_commands == [spec.command], "%s clicking %s must run it once, ran %s" % [label, spec.command, app.view_commands])
	app._history = real_history


# A real left click at the control's centre, through the viewport.
func _click(app, control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		app.get_viewport().push_input(event, true)


func _setup(dimension: int) -> Dictionary:
	var shape: Array = PLAY_SHAPES[dimension]
	return {
		"schema_version": 2,
		"contract_version": 1,
		"mode": "live_%dd" % dimension,
		"board_preset_id": "standard",
		"board_shape": shape,
		"piece_set_id": PLAY_PIECE_SETS[dimension],
		"random_mode": "fixed_seed",
		"seed": 1337,
		"initial_speed_level": 1,
		"topology_profile": {"contract_version": 1, "rank": shape.size(), "dimensions": shape.duplicate(), "seams": []},
	}


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append("VIEW agreement: " + message)
