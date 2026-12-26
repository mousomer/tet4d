extends RefCounted

# The VIEW panel's first row and the 7/8 keys change locked-cell opacity in
# play, and that row previews the result on one cell. They share the Settings slider's persistent path, stay inside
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
	if not is_equal_approx(controls.stepped_value(controls.maximum, 1), controls.maximum) or not is_equal_approx(controls.stepped_value(controls.minimum, -1), controls.minimum):
		failures.append("stepping must stop at the registry minimum and maximum")
	if not is_equal_approx(controls.stepped_value(controls.maximum, -1), controls.maximum - controls.step):
		failures.append("one step down from the maximum must move by the registry step")


func _test_invalid_config(failures: Array, registry) -> void:
	for setting_id in ["display.grid_mode", "", "no.such.setting"]:
		var controls = ControlsScript.new()
		controls.configure({"schema_version": ControlsScript.SUPPORTED_SCHEMA_VERSION, "locked_cell_opacity": {"setting_id": setting_id}}, registry)
		if controls.is_usable() or controls.failures.is_empty():
			failures.append("'%s' is not a float setting and must leave the control unusable" % setting_id)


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
	var strip = hud._live_view_control_strip
	strip.set_expanded(true)
	await _frames(tree, 2)
	var row: Control = strip.find_child("ViewRow__locked_cells", true, false)
	if row == null or not row.is_visible_in_tree():
		failures.append("%s: VIEW must show the locked-cell row" % mode_name)
		return
	if row.get_index() != 0 or row.get_parent() != strip._body:
		failures.append("%s: the locked-cell row must be VIEW's first row" % mode_name)
	for child in hud._cockpit_actions.get_children():
		if child is Button and child.text.begins_with("Cells"):
			failures.append("%s: the footer must not keep a Cells button" % mode_name)
	var down: Button = row.find_child("LockedCells__down", true, false)
	var up: Button = row.find_child("LockedCells__up", true, false)
	if down.text != "− 7" or up.text != "+ 8":
		failures.append("%s: the row must show its keys, got %s and %s" % [mode_name, down.text, up.text])
	var up_x := up.global_position.x
	down.pressed.emit()
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " row −", controls.maximum - controls.step)
	if not is_equal_approx(up.global_position.x, up_x):
		failures.append("%s: the buttons must not move as the percentage changes" % mode_name)
	up.pressed.emit()
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " row +", controls.maximum)
	_press(app, KEY_7)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 7", controls.maximum - controls.step)
	var beyond_range := ceili((controls.maximum - controls.minimum) / controls.step) + 1
	for press in range(beyond_range):
		_press(app, KEY_7, KEY_NONE, true)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 7 held", controls.minimum)
	for press in range(beyond_range):
		_press(app, KEY_8, KEY_NONE, true)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " key 8 held", controls.maximum)
	# French layout: the 7 and 8 keys type characters the game does not bind.
	_press(app, "è".unicode_at(0) as Key, KEY_7)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " physical key 7", controls.maximum - controls.step)
	_press(app, KEY_UNDERSCORE, KEY_8)
	await _frames(tree, 2)
	_expect_everywhere(failures, app, hud, mode_name + " physical key 8", controls.maximum)
	if str(app._current_snapshot.get("state_hash", "")) != hash_before:
		failures.append("%s: changing opacity must not change gameplay state" % mode_name)


func _expect_everywhere(failures: Array, app, hud, context: String, expected: float) -> void:
	var stored := float(hud._settings_store.value(SETTING_ID))
	var shown := float(hud.presentation_profile().value(SETTING_ID))
	var rendered := float(app._renderer._locked_cell_opacity)
	if not (is_equal_approx(stored, expected) and is_equal_approx(shown, expected) and is_equal_approx(rendered, expected)):
		failures.append("%s: expected %s in store/profile/renderer, got %s/%s/%s" % [context, expected, stored, shown, rendered])
	var strip = hud._live_view_control_strip
	var percent := "%d%%" % roundi(expected * 100.0)
	if strip._locked_cell_label.text != percent or not is_equal_approx(strip._locked_cell_glyph.fill_color().a, expected):
		failures.append("%s: VIEW must read %s and preview it, got %s at %s" % [context, percent, strip._locked_cell_label.text, strip._locked_cell_glyph.fill_color().a])


func _press(app, keycode: Key, physical_keycode: Key = KEY_NONE, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = physical_keycode
	event.pressed = true
	event.echo = echo
	app._handle_live_input(event)


func _frames(tree: SceneTree, count: int) -> void:
	for frame in range(count):
		await tree.process_frame
