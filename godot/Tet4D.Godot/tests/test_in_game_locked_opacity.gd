extends RefCounted

# The live DISPLAY row's Cells button and the 7/8 keys change locked-cell
# opacity in play. They share the Settings slider's persistent path, stay inside
# the registry range, keep Settings and the renderer in step, and never touch
# gameplay state.

const ControlsScript = preload("res://scripts/ui/settings/in_game_display_controls.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const RegistryScript = preload("res://scripts/ui/settings/settings_registry.gd")
const Contract = preload("res://scripts/input/live_input_contract.gd")

const SETTING_ID := "settled_cells.opacity"
const LIVE_MODES := ["live_2d", "live_3d", "live_4d"]


func run() -> Array:
	var failures: Array = []
	var registry = RegistryScript.new()
	registry.load_from_path(RegistryScript.REGISTRY_PATH)
	_test_shipped_config(failures, registry)
	_test_invalid_config(failures, registry)
	_test_bindings(failures)

	var tree := Engine.get_main_loop() as SceneTree
	var root := (load("res://scenes/game_bootstrap.tscn") as PackedScene).instantiate()
	tree.root.add_child(root)
	await _frames(tree, 10)
	var app = root.get_node("App")
	var hud = app._hud
	hud._settings_store._storage_path = "user://test_in_game_locked_opacity_%s.json" % OS.get_process_id()
	for mode_name in LIVE_MODES:
		await _test_mode(failures, tree, app, hud, mode_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(hud._settings_store._storage_path))
	root.queue_free()
	await tree.process_frame
	return failures


func _test_shipped_config(failures: Array, registry) -> void:
	var controls = ControlsScript.load_for(registry)
	if not controls.failures.is_empty() or not controls.is_usable():
		failures.append("shipped in-game display config must load cleanly: %s" % [controls.failures])
		return
	var spec = registry.get_spec(SETTING_ID)
	if controls.setting_id != SETTING_ID or controls.minimum != float(spec.data.min) or controls.maximum != float(spec.data.max) or controls.step != float(spec.data.step):
		failures.append("range and step must come from the %s registry spec" % SETTING_ID)
	if ReplayVisuals.presentation_parameter_default(SETTING_ID) != float(spec.data.default) or ReplayVisuals.presentation_parameter_minimum(SETTING_ID) != controls.minimum or ReplayVisuals.presentation_parameter_maximum(SETTING_ID) != controls.maximum:
		failures.append("renderer opacity default and bounds must match the registry")
	# The ladder walks down through every preset, then wraps to the top.
	var value := float(controls.presets[0].value)
	for index in range(1, controls.presets.size() + 1):
		value = controls.next_preset_value(value)
		var expected := float(controls.presets[index % controls.presets.size()].value)
		if not is_equal_approx(value, expected):
			failures.append("preset cycle step %d expected %s, got %s" % [index, expected, value])
	if not is_equal_approx(controls.stepped_value(controls.maximum, 1), controls.maximum) or not is_equal_approx(controls.stepped_value(controls.minimum, -1), controls.minimum):
		failures.append("stepping must stop at the registry minimum and maximum")
	if not is_equal_approx(controls.stepped_value(controls.maximum, -1), controls.maximum - controls.step):
		failures.append("one step down from the maximum must move by the registry step")


# Each validation gets its own case, built from the registry spec, so a range
# change cannot turn one rejection into another and still satisfy the test.
func _test_invalid_config(failures: Array, registry) -> void:
	var spec = registry.get_spec(SETTING_ID)
	var minimum := float(spec.data.min)
	var maximum := float(spec.data.max)
	var step := float(spec.data.step)
	if not (step > 0.0 and minimum < maximum):
		failures.append("%s needs a positive step and a minimum below its maximum" % SETTING_ID)
		return
	var controls = ControlsScript.new()
	# Range: a legal top preset, then one step below the minimum.
	controls.configure(_config(SETTING_ID, [{"label": "Top", "value": maximum}, {"label": "Below range", "value": minimum - step}]), registry)
	if controls.failures.size() != 1 or not "Below range" in str(controls.failures[0]) or not "outside" in str(controls.failures[0]):
		failures.append("a preset below the registry minimum must be rejected by name: %s" % [controls.failures])
	if _preset_values(controls) != [maximum]:
		failures.append("only the in-range preset may remain after a range rejection: %s" % [controls.presets])
	# Order: both values are legal, but the ladder must run downward.
	controls.configure(_config(SETTING_ID, [{"label": "Bottom", "value": minimum}, {"label": "Top", "value": maximum}]), registry)
	if controls.failures.size() != 1 or not "most to least opaque" in str(controls.failures[0]):
		failures.append("an ascending preset must be rejected for its order: %s" % [controls.failures])
	if _preset_values(controls) != [minimum]:
		failures.append("only the first preset may remain after an order rejection: %s" % [controls.presets])
	controls.configure(_config("display.grid_mode", []), registry)
	if controls.is_usable():
		failures.append("a non-float setting must leave the control unusable")


func _config(setting_id: String, presets: Array) -> Dictionary:
	return {"schema_version": ControlsScript.SUPPORTED_SCHEMA_VERSION, "locked_cell_opacity": {"setting_id": setting_id, "button_label": "Cells", "presets": presets}}


func _preset_values(controls) -> Array:
	var values: Array = []
	for preset in controls.presets:
		values.append(float(preset.value))
	return values


func _test_bindings(failures: Array) -> void:
	var opacity_keys: Array = []
	for action in ["live_locked_opacity_down", "live_locked_opacity_up"]:
		opacity_keys.append_array(Contract.action_specs().get(action, {}).get("keys", []))
	if opacity_keys != [KEY_7, KEY_8]:
		failures.append("opacity actions must bind 7 (down) and 8 (up), got %s" % [opacity_keys])
	var specs: Dictionary = Contract.action_specs()
	for action in specs:
		if str(action).begins_with("live_locked_opacity_"):
			continue
		for key in specs[action].get("keys", []) + specs[action].get("alt_keys", []):
			if key in opacity_keys:
				failures.append("%s already uses an opacity key" % action)
	for mode_name in LIVE_MODES:
		var found := false
		for group in Contract.control_hint_groups(mode_name):
			if str(group.get("group", "")) == "Display":
				found = not group.has("cockpit_role")
		if not found:
			failures.append("%s help must list a Display group outside the locked cockpit" % mode_name)


func _test_mode(failures: Array, tree: SceneTree, app, hud, mode_name: String) -> void:
	app._enter_live_mode(mode_name)
	for name in LIVE_MODES:
		app._live_modes[name].paused = true
	await _frames(tree, 6)
	var controls = hud._display_controls
	hud._set_persistent_setting(SETTING_ID, controls.maximum)
	await _frames(tree, 2)
	var hash_before := str(app._current_snapshot.get("state_hash", ""))
	var button: Button = hud._cells_opacity_button
	if button == null or not button.is_visible_in_tree():
		failures.append("%s: the Cells button must be visible in the DISPLAY row" % mode_name)
		return
	# Live-only setting: the button exists only in the game footer, never in
	# the Replay/Designer DISPLAY row, whose width the guided 4D layout needs.
	if button.get_parent() != hud._cockpit_actions:
		failures.append("%s: the Cells button must live in the game cockpit footer" % mode_name)
	# Any extra footer height is taken from the board's accepted allocation.
	if button.get_combined_minimum_size().y > hud._restart_game_button.get_combined_minimum_size().y:
		failures.append("%s: the Cells button must be no taller than the footer's Restart Game button" % mode_name)
	for index in range(1, controls.presets.size() + 1):
		button.pressed.emit()
		await _frames(tree, 2)
		var expected := float(controls.presets[index % controls.presets.size()].value)
		_expect_everywhere(failures, app, hud, mode_name + " button %d" % index, expected)
		if button.text != controls.button_text(expected):
			failures.append("%s: button label must read %s, got %s" % [mode_name, controls.button_text(expected), button.text])
	_press(app, KEY_7)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 7", controls.maximum - controls.step)
	var beyond_range := ceili((controls.maximum - controls.minimum) / controls.step) + 1
	for press in range(beyond_range):
		_press(app, KEY_7)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 7 held", controls.minimum)
	for press in range(beyond_range):
		_press(app, KEY_8)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 8 held", controls.maximum)
	if str(app._current_snapshot.get("state_hash", "")) != hash_before:
		failures.append("%s: changing opacity must not change gameplay state" % mode_name)


func _expect_everywhere(failures: Array, app, hud, context: String, expected: float) -> void:
	var stored := float(hud._settings_store.value(SETTING_ID))
	var shown := float(hud.presentation_profile().value(SETTING_ID))
	var rendered := float(app._renderer._locked_cell_opacity)
	if not (is_equal_approx(stored, expected) and is_equal_approx(shown, expected) and is_equal_approx(rendered, expected)):
		failures.append("%s: expected %s in store/profile/renderer, got %s/%s/%s" % [context, expected, stored, shown, rendered])


func _press(app, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	app._handle_live_input(event)


func _frames(tree: SceneTree, count: int) -> void:
	for frame in range(count):
		await tree.process_frame
