extends RefCounted

# Every cockpit layout, in every style, must come to rest. Once the helpers have
# fit, no control in the HUD and nothing about the board camera may change from
# one frame to the next. A fit whose own decision feeds back into its inputs
# (a host width that depends on the fit scale) alternates forever, and the
# player sees the helpers and the board flicker (owner playtest, 2026-12-02).
#
# Styles are every value the settings registry offers for the settings that
# change the cockpit's geometry, read from the registry so a new theme or
# scale is covered without editing this test. They vary one at a time from the
# defaults, under each cockpit layout; window sizes run from the standard
# capture window down to the small-window fallback.

const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const LAYOUT_SETTING := "display.cockpit_layout"
const STYLE_SETTINGS := ["theme.name", "display.ui_scale", "display.hud_density", "accessibility.high_contrast"]
const SIZES := [Vector2i(1440, 900), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(960, 600), Vector2i(800, 600), Vector2i(700, 480), Vector2i(640, 480), Vector2i(560, 420)]
# [context, dimension index]. Play opens the View panel closed and Explore open,
# so both panel states are covered.
const CONTEXTS := [["Play", 0], ["Play", 1], ["Play", 2], ["Explore", 0], ["Explore", 1], ["Explore", 2]]
# A layout pass, a fit search and its two-frame agreements finish well inside
# this; an oscillating fit never does.
const SETTLE_LIMIT := 150
# Consecutive identical frames that count as at rest. An oscillation seen in
# playtest repeated every three frames with two identical frames in a row.
const STABLE_FRAMES := 4


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var failures: Array = []
	# Later tests in the same process inherit the window; restore it.
	var original_size := tree.root.size
	var original_scale := tree.root.content_scale_size
	var original_minimum := tree.root.min_size
	var instance := (load("res://scenes/game_bootstrap.tscn") as PackedScene).instantiate()
	var app = instance.get_node("App")
	var hud = instance.get_node("ReplayHud")
	var settings_directory := DirAccess.create_temp("tet4d-layout-stability")
	app._launch_view_path = settings_directory.get_current_dir().path_join("launch.cfg")
	tree.root.add_child(instance)
	await _frames(tree, 10)
	hud._settings_store._storage_path = settings_directory.get_current_dir().path_join("settings.json")
	hud._set_onboarding_visible(false)
	tree.root.min_size = Vector2i.ZERO
	var panel = hud._settings_screen_panel
	var registry = hud._settings_registry
	var defaults := {}
	for setting_id in STYLE_SETTINGS:
		defaults[setting_id] = registry.get_spec(setting_id).default_value()
		panel._on_control_value_changed(setting_id, defaults[setting_id])
	var camera: Camera3D = app._camera_rig.get_node("Camera3D")
	var checked := 0
	for layout in _choices(registry, LAYOUT_SETTING):
		panel._on_control_value_changed(LAYOUT_SETTING, layout)
		for variant in _variants(registry, defaults):
			for setting_id in STYLE_SETTINGS:
				panel._on_control_value_changed(setting_id, variant.get(setting_id, defaults[setting_id]))
			if str(hud._settings_store.value(LAYOUT_SETTING)) != str(layout):
				failures.append("%s must stay selected while styles change" % layout)
			var style := _describe(variant)
			for context in CONTEXTS:
				await _enter(tree, app, hud, str(context[0]), int(context[1]))
				for size in SIZES:
					tree.root.size = size
					tree.root.content_scale_size = size
					var name := "%s %s %s %dD at %s" % [layout, style, context[0], int(context[1]) + 2, size]
					if not await _comes_to_rest(tree, app, hud, camera):
						failures.append("%s must come to rest instead of redrawing every frame (fit scale %.2f, settled %s)" % [name, hud._live_cockpit.deck_fit.fit_scale, hud._live_cockpit.fit_settled()])
					_check_viewport(tree, hud, failures, name)
					_check_board(hud, int(context[1]), failures, name)
					_check_preview_captions(hud, failures, name)
					checked += 1
	for setting_id in STYLE_SETTINGS:
		panel._on_control_value_changed(setting_id, defaults[setting_id])
	await _check_compact_five_slice(tree, app, hud, panel, camera, failures)
	var expected := _choices(registry, LAYOUT_SETTING).size() * _variants(registry, defaults).size() * CONTEXTS.size() * SIZES.size()
	if checked != expected or checked == 0:
		failures.append("the stability sweep must check every case: %d of %d" % [checked, expected])
	for setting_id in STYLE_SETTINGS + [LAYOUT_SETTING]:
		panel._on_control_value_changed(setting_id, registry.get_spec(setting_id).default_value())
	instance.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale
	tree.root.min_size = original_minimum
	return failures


# Defaults first, then each other value of one setting at a time.
func _variants(registry, defaults: Dictionary) -> Array:
	var variants: Array = [{}]
	for setting_id in STYLE_SETTINGS:
		for value in _choices(registry, setting_id):
			if value != defaults[setting_id]:
				variants.append({setting_id: value})
	return variants


func _choices(registry, setting_id: String) -> Array:
	var spec = registry.get_spec(setting_id)
	if spec.value_type() == "bool":
		return [false, true]
	var values: Array = []
	for option: Dictionary in spec.data.get("options", []):
		values.append(option["value"])
	return values


func _describe(variant: Dictionary) -> String:
	if variant.is_empty():
		return "defaults"
	var setting_id: String = variant.keys()[0]
	return "%s=%s" % [setting_id, variant[setting_id]]


func _enter(tree: SceneTree, app, hud, context: String, dimension: int) -> void:
	var setup: Dictionary = hud.configured_live_setup("live_%dd" % (dimension + 2))
	app._start_configured_live_game(setup)
	app._set_live_pause_states()
	await _frames(tree, 3)
	if context == "Explore":
		hud._cockpit_explore.pressed.emit()
		await _frames(tree, 3)
	await _frames(tree, 3)


# macOS retains this logical canvas at a 440 × 330 point client size.
func _check_compact_five_slice(tree: SceneTree, app, hud, panel, camera: Camera3D, failures: Array) -> void:
	tree.root.size = Vector2i(640, 480)
	tree.root.content_scale_size = tree.root.size
	panel._on_control_value_changed("interface.show_onboarding", false)
	for layout in ["concept_a", "concept_b"]:
		panel._on_control_value_changed(LAYOUT_SETTING, layout)
		var setup: Dictionary = hud.configured_live_setup("live_4d")
		var shape := [8, 16, 5, 5]
		setup["board_shape"] = shape
		setup["topology_profile"] = {"contract_version": 1, "rank": 4, "dimensions": shape, "seams": []}
		if not app._start_configured_live_game(setup):
			failures.append("%s must start the compact five-slice board" % layout)
			continue
		app._set_live_pause_states()
		var name := "%s compact five-slice Play" % layout
		if not await _comes_to_rest(tree, app, hud, camera):
			failures.append("%s must settle with the normal camera loop running" % name)
		_check_viewport(tree, hud, failures, name)
		var labels: Array[Label3D] = app._renderer._grid._slice_labels
		var expected := ["W1", "W2", "W3", "W4", "W5"] if layout == "concept_b" else ["W slice 1", "W slice 2", "W slice 3", "W slice 4", "W slice 5"]
		if labels.map(func(label: Label3D) -> String: return label.text) != expected:
			failures.append("%s must show all five slice identities" % name)
		if layout == "concept_b":
			if hud.board_viewport_size().y < 195.0 or labels.any(func(label: Label3D) -> bool: return label.pixel_size <= 0.025):
				failures.append("%s must retain more board height and larger slice labels" % name)
			if not hud._cockpit_details_button.is_visible_in_tree() or hud._cockpit_details_button.focus_mode == Control.FOCUS_NONE:
				failures.append("%s must offer a focusable Details button" % name)
			var tab := InputEventKey.new()
			tab.keycode = KEY_TAB
			tab.pressed = true
			tree.root.push_input(tab)
			await tree.process_frame
			if not hud._cockpit_details_button.has_focus():
				failures.append("%s keyboard Tab must reach Details" % name)
			var accept := InputEventKey.new()
			accept.keycode = KEY_ENTER
			accept.pressed = true
			tree.root.push_input(accept)
			accept = InputEventKey.new()
			accept.keycode = KEY_ENTER
			tree.root.push_input(accept)
			await tree.process_frame
			var details: String = hud._cockpit_details_dialog.dialog_text
			if not hud._cockpit_details_dialog.visible or not details.contains("8 × 16 × 5 × 5") or not details.contains("Objective: Clear hyperplanes"):
				failures.append("%s must disclose the complete dimensions and objective" % name)
			hud._cockpit_details_dialog.hide()


func _comes_to_rest(tree: SceneTree, app, hud, camera: Camera3D) -> bool:
	var previous := 0
	var same := 0
	for _frame in range(SETTLE_LIMIT):
		await tree.process_frame
		var signature := _signature(hud, camera)
		same = same + 1 if signature == previous else 0
		previous = signature
		# A camera fit still pending means the board never got a size it could
		# frame; that is a collapsed board, not a settled one.
		if same >= STABLE_FRAMES and hud._live_cockpit.fit_settled() and not app._pending_fit_view:
			return true
	return false


# Where every visible control is and how big, plus the board camera's framing.
func _signature(hud, camera: Camera3D) -> int:
	var values := PackedFloat32Array()
	for node in hud.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree():
			var rect := control.get_global_rect()
			values.append_array([rect.position.x, rect.position.y, rect.size.x, rect.size.y])
	var origin := camera.global_transform.origin
	var basis := camera.global_transform.basis
	values.append_array([origin.x, origin.y, origin.z, camera.size, camera.fov])
	for axis: Vector3 in [basis.x, basis.y, basis.z]:
		values.append_array([axis.x, axis.y, axis.z])
	return hash(values)


# The board comes first: whenever the logical canvas (the window divided by the
# UI scale) is at least the supported minimum, the board keeps its height
# floor, and helpers or the guide give way instead. Below that minimum the
# board may shrink to fit the chrome, but never to nothing.
func _check_board(hud, dimension: int, failures: Array, name: String) -> void:
	var floor_height := ReplayVisuals.LIVE_4D_BODY_MIN_HEIGHT if dimension == 2 else ReplayVisuals.LIVE_BODY_MIN_HEIGHT
	var logical: Vector2 = hud.size
	var supported := ReplayVisuals.supported_live_shell_minimum_size()
	var board: Vector2 = hud._body_container.size
	if logical.x >= supported.x and logical.y >= supported.y and board.y + 0.5 < floor_height:
		failures.append("%s must keep the board's %d px floor at a supported canvas %s, got %.0f px" % [name, floor_height, logical.round(), board.y])
	if hud.board_viewport_size().y <= 0.0:
		failures.append("%s collapses the board to nothing" % name)


# Captions follow the window, not the size it had when the mode was entered.
# Each context is entered at the previous context's smallest size and then
# resized upward, so a decision taken only on entry fails here.
func _check_preview_captions(hud, failures: Array, name: String) -> void:
	var wide: bool = hud.apparent_layout_size().x >= GraphicalLanguageConfigScript.number("cockpit.previews.inline_caption_min_width")
	var expected: bool = hud._uses_side_rail() and hud._piece_preview_row.columns == 2 and wide
	if hud._next_piece_panel._status_inline != expected or hud._hold_piece_panel._status_inline != expected:
		failures.append("%s must %s the NEXT/HOLD captions for its current width" % [name, "inline" if expected else "stack"])


func _check_viewport(tree: SceneTree, hud, failures: Array, name: String) -> void:
	var viewport := tree.root.get_visible_rect().grow(1.0)
	var controls := [hud._cockpit_nav, hud._cockpit_footer, hud._game_area, hud._live_cockpit.deck_scroll]
	for chrome: Control in [hud._cockpit_nav, hud._cockpit_footer]:
		controls.append_array(chrome.find_children("*", "Button", true, false))
	for control: Control in controls:
		if control.is_visible_in_tree() and not viewport.encloses(control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)):
			failures.append("%s clips %s outside %s" % [name, control.name, viewport])


func _frames(tree: SceneTree, count: int) -> void:
	for _frame in range(count):
		await tree.process_frame
