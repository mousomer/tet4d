extends RefCounted

# VIEW, Help and the real input path must agree with the VIEW action table in
# every Play and Explore mode: each applicable operation is shown in VIEW and
# in Help with its bound keys, nothing else is shown as a VIEW command, and a
# press of each bound action, pushed through the viewport like a key press,
# runs exactly that row's command without touching gameplay state.

const Contract = preload("res://scripts/input/live_input_contract.gd")
const Probe = preload("res://tests/fixtures/view_command_probe.gd")

const PLAY_SHAPES := {2: [6, 6], 3: [6, 10, 6], 4: [5, 10, 4, 4]}
const PLAY_PIECE_SETS := {2: "classic", 3: "native_3d", 4: "standard_4d_5"}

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
	for frame in 10:
		await tree.process_frame
	for dimension in [2, 3, 4]:
		app._start_configured_live_game(_setup(dimension))
		for frame in 3:
			await tree.process_frame
		var hash_before := str(app._live_bridge.live_state_hash(dimension))
		_press_each(app, "live", dimension)
		await tree.process_frame
		_check(str(app._live_bridge.live_state_hash(dimension)) == hash_before, "live %dD VIEW commands must not change gameplay state" % dimension)
	for dimension in [2, 3, 4]:
		app._start_practice(dimension)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		for frame in 3:
			await tree.process_frame
		var cells_before: Array = app._practice.cells.duplicate(true)
		_press_each(app, "explore", dimension)
		_check(app._practice.cells == cells_before, "explore %dD VIEW commands must not move the piece" % dimension)
	scene.queue_free()
	await tree.process_frame


func _press_each(app, context: String, dimension: int) -> void:
	for spec in Contract.view_input_actions(context, dimension):
		app.view_commands.clear()
		for pressed in [true, false]:
			var event := InputEventAction.new()
			event.action = spec.action
			event.pressed = pressed
			app.get_viewport().push_input(event)
		_check(app.view_commands == [spec.command], "%s %dD %s must run %s once, ran %s" % [context, dimension, spec.action, spec.command, app.view_commands])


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
