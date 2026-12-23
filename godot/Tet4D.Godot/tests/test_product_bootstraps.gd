extends RefCounted

const GAME_SCENE := preload("res://scenes/game_bootstrap.tscn")
const DESIGNER_SCENE := preload("res://scenes/designer_bootstrap.tscn")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const TraceCoordinateMapperScript = preload("res://scripts/rendering/trace_coordinate_mapper.gd")


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return ["product bootstrap test requires a SceneTree"]
	var game_hashes := {}
	var launch_path := "user://test_product_bootstrap_launch_%d.cfg" % Time.get_ticks_usec()
	var game_root := GAME_SCENE.instantiate()
	game_root.get_node("App")._launch_view_path = launch_path
	tree.root.add_child(game_root)
	for _index in range(4):
		await tree.process_frame
	var game_app = game_root.get_node_or_null("App")
	if game_app == null:
		failures.append("game bootstrap must retain the shared application controller")
	elif game_app.has_method("_design_laboratory_fingerprint") or game_app.has_method("_load_design_laboratory_scenario"):
		failures.append("Game must exclude the laboratory controller")
	elif game_app._is_designer_product() or game_app._mode != game_app.MODE_LIVE_2D:
		failures.append("game bootstrap must enter playable Live 2D without Designer initialization")
	var game_hud = game_root.get_node_or_null("ReplayHud")
	if game_app != null and game_hud != null:
		_assert_p3_cockpit(game_hud, 2, failures)
		var hash_before: String = game_app._live_bridge.live_state_hash(2)
		game_app._process(60.0)
		game_app._dispatch_live_command(game_app.MODE_LIVE_2D, "hard_drop")
		if not game_app._live_mode_paused() or game_hud._restart_game_button.text != "Start · Enter" or game_hud._restart_game_button.get_meta("semantic_role", "") != "action_button":
			failures.append("fresh Play must show Start on the ready board")
		if game_app._live_bridge.live_state_hash(2) != hash_before:
			failures.append("gravity and piece actions must wait for Start")
		if not game_hud._restart_game_button.is_visible_in_tree():
			failures.append("Start must be visible in the cockpit")
		game_hud._cockpit_dimensions[1].pressed.emit()
		_assert_p3_cockpit(game_hud, 3, failures)
		if not game_app._waiting_to_start or not game_app._live_mode_paused():
			failures.append("changing dimension must preserve the initial Start gate")
		game_hud._restart_game_button.pressed.emit()
		if game_app._live_mode_paused() or game_app._waiting_to_start:
			failures.append("Start must release the launch gate")
		_assert_game_excludes_design_affordances(game_hud, failures)
		if game_app.has_method("_enter_replay_mode") or game_app._bundle.has("cases_by_type") or game_hud._screens.has("browser"):
			failures.append("Game must not load replay cases, playback or the browser")
		if game_hud._screen_focus_targets[game_hud.SCREEN_ADVANCED] != game_hud._advanced_diagnostics_button:
			failures.append("Game Advanced must focus Diagnostics without a replay card")
		game_hud._advanced_diagnostics_button.pressed.emit()
		if game_hud.current_screen() != game_hud.SCREEN_DIAGNOSTICS:
			failures.append("Live diagnostics must remain available without playback")
	game_root.queue_free()
	await tree.process_frame

	# Exercise replay-to-Game gutter restoration with the optional viewer installed.
	game_root = preload("res://tests/fixtures/replay_game.tscn").instantiate()
	game_root.get_node("App")._launch_view_path = launch_path
	tree.root.add_child(game_root)
	for _index in range(4):
		await tree.process_frame
	game_app = game_root.get_node("App")
	if game_app._mode != game_app.MODE_LIVE_3D or not game_app._waiting_to_start:
		failures.append("a returning Play profile must restore its dimension and wait for Start")
	var accept := InputEventAction.new()
	accept.action = "ui_accept"
	accept.pressed = true
	if not game_app._handle_live_input(accept) or game_app._waiting_to_start:
		failures.append("the standard keyboard/controller accept action must Start Play")
	game_hud = game_root.get_node("ReplayHud")
	game_hud._cockpit_dimensions[2].pressed.emit()
	_assert_p3_cockpit(game_hud, 4, failures)
	var live_gap: float = game_app._renderer._presentation.projection.mapper.layer_layout.horizontal_gap
	var canonical_live_mapper := TraceCoordinateMapperScript.new()
	canonical_live_mapper.configure(game_app._renderer.presented_board_shape())
	var gutter_scale := GraphicalLanguageConfigScript.number("cockpit.board.slice_gutter_scale")
	if not is_equal_approx(live_gap, canonical_live_mapper.layer_layout.horizontal_gap * gutter_scale):
		failures.append("live 4D must apply its tighter gutter to its own board geometry")
	game_app._enter_replay_mode()
	var replay_gap: float = game_app._renderer._presentation.projection.mapper.layer_layout.horizontal_gap
	# Replay and live Play can have different board extents. A fresh mapper is
	# the canonical baseline for each host; their raw gaps need not match.
	var canonical_replay_mapper := TraceCoordinateMapperScript.new()
	canonical_replay_mapper.configure(game_app._renderer.presented_board_shape())
	var replay_side_pad: float = game_app._renderer._presentation.projection.mapper.label_side_pad
	if game_app._renderer.presented_board_shape().size() != 4 or not is_equal_approx(replay_gap, canonical_replay_mapper.layer_layout.horizontal_gap):
		failures.append("4D replay must restore the canonical slice gutter after live Play")
	if not is_equal_approx(replay_side_pad, ReplayVisuals.W_SLICE_LABEL_BOUNDS_PAD):
		failures.append("4D replay must restore canonical fit clearance beside the slices")
	game_hud.live_4d_requested.emit()
	var reopened_gap: float = game_app._renderer._presentation.projection.mapper.layer_layout.horizontal_gap
	if not is_equal_approx(live_gap, reopened_gap):
		failures.append("returning to live 4D must restore the tighter slice gutter")
	game_hud._cockpit_explore.pressed.emit()
	if not game_hud._cockpit_explore.button_pressed or game_hud._cockpit_stats.visible:
		failures.append("Explorer must reuse cockpit navigation and replace the Play stats")
	if not game_hud._cockpit_status.text.begins_with("Active: Explore 4D"):
		failures.append("Explorer must report the active view in the shared status footer")
	var explore_view = game_hud._live_view_control_strip
	if not game_hud._explorer_cockpit.panel.view_controls_host.is_ancestor_of(explore_view) or explore_view._toggle.visible or not explore_view._body.is_visible_in_tree():
		failures.append("4D Explore must keep its view controls open under the View tab, without a second View header")
	if not game_hud._explorer_cockpit.panel._tabs.get_theme_stylebox("panel") is StyleBoxEmpty:
		failures.append("Explorer pages must not show an empty backing strip below their content")
	if not game_hud._live_view_control_strip.is_expanded():
		failures.append("Explore must open its View controls by default, separately from Play")
	game_root.queue_free()
	await tree.process_frame

	game_root = GAME_SCENE.instantiate()
	game_root.get_node("App")._launch_view_path = launch_path
	tree.root.add_child(game_root)
	for _index in range(4):
		await tree.process_frame
	game_app = game_root.get_node("App")
	if game_app._practice == null or game_app._practice.dimension() != 4 or game_app._waiting_to_start:
		failures.append("a returning Explore profile must open its dimension ready to explore")
	game_hashes = _play_seeded_modes(game_app, game_root.get_node("ReplayHud"), failures)
	game_root.queue_free()
	await tree.process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(launch_path))

	var designer_root := DESIGNER_SCENE.instantiate()
	tree.root.add_child(designer_root)
	for _index in range(4):
		await tree.process_frame
	var designer_app = designer_root.get_node_or_null("App")
	var designer_hud = designer_root.get_node_or_null("ReplayHud")
	if designer_app == null or designer_hud == null:
		failures.append("Designer bootstrap must retain the shared application and HUD")
	elif not designer_app._is_designer_product() or designer_hud._design_laboratory == null:
		failures.append("Designer bootstrap must configure the Design Laboratory")
	elif not designer_hud.design_affordances_enabled() or not designer_hud._design_lab_button.visible or not designer_hud._designer_button.visible:
		failures.append("Designer bootstrap must keep its Design Laboratory and Presentation Designer entries")
	else:
		var editor = designer_hud._presentation_designer
		designer_hud.set_design_affordances_enabled(true)
		if editor == null or designer_hud._presentation_designer != editor or designer_hud._comparison_toggle_button == null:
			failures.append("Designer must install its editor and comparison control once")
		elif _play_seeded_modes(designer_app, designer_hud, failures) != game_hashes:
			failures.append("Designer must play the same seeded games as Game")
		else:
			var before: String = designer_app._live_bridge.live_state_hash(4)
			designer_hud._open_presentation_designer()
			if not editor.full_editor_visible() or not editor.set_parameter_value("ghost.opacity", 1.25):
				failures.append("Designer must edit the active 4D game")
			if designer_app._live_bridge.live_state_hash(4) != before:
				failures.append("A presentation edit must preserve the live native state")
		await _check_panel_host(tree, designer_app, designer_hud, failures)
		await _check_workspace(tree, designer_app, designer_hud, failures)
		designer_hud.show_screen(designer_hud.SCREEN_MAIN_MENU)
		var shortcut := InputEventKey.new()
		shortcut.keycode = KEY_L
		shortcut.pressed = true
		if not designer_hud.handle_main_menu_shortcut(shortcut) or not designer_hud.design_laboratory_visible():
			failures.append("Designer main-menu L must open the laboratory")
		if designer_hud._main_menu_focus_order.count(designer_hud._design_lab_button) != 1:
			failures.append("Designer must include the laboratory exactly once in menu focus order")
	designer_root.queue_free()
	await tree.process_frame
	return failures


func _play_seeded_modes(app, hud, failures: Array) -> Dictionary:
	var hashes := {}
	hud._set_onboarding_visible(false)
	for dimension in [2, 3, 4]:
		var mode := "live_%dd" % dimension
		var setup: Dictionary = hud.configured_live_setup(mode)
		if setup.is_empty():
			failures.append("Missing configured setup for %s" % mode)
			continue
		setup["random_mode"] = "fixed_seed"
		setup["seed"] = 1337
		if not app._start_configured_live_game(setup):
			failures.append("Failed to start %s" % mode)
			continue
		var initial: String = app._live_bridge.live_state_hash(dimension)
		if not app._dispatch_live_command(mode, "hard_drop"):
			failures.append("Hard drop rejected in %s" % mode)
		var dropped: String = app._live_bridge.live_state_hash(dimension)
		if initial.is_empty() or dropped.is_empty() or initial == dropped:
			failures.append("Hard drop must advance native state in %s" % mode)
		hashes[mode] = [initial, dropped]
	return hashes


func _assert_p3_cockpit(hud, dimension: int, failures: Array) -> void:
	if not hud._cockpit_nav.visible or hud._top_bar.visible:
		failures.append("%dD Play must use the P3 navigation" % dimension)
	if not hud._cockpit_dimensions[dimension - 2].button_pressed:
		failures.append("%dD Play must show its selected dimension" % dimension)
	if hud._next_piece_panel._piece_label.visible or hud._hold_piece_panel._piece_label.visible:
		failures.append("%dD Play must hide internal piece IDs" % dimension)
	if not hud._cockpit_stats.visible or hud._piece_preview_row.columns != 1:
		failures.append("%dD Play must share stacked previews and stats" % dimension)
	if not hud._cockpit_footer.visible or not hud._cockpit_status.text.begins_with("Active: Play %dD" % dimension):
		failures.append("%dD Play must publish status in the shared footer" % dimension)
	_assert_view_toggle(hud, dimension, "Play", hud._live_4d_view_module, failures)


# In Play the View toggle heads the panel whose view controls it shows. In
# Explore the View tab already does that.
func _assert_view_toggle(hud, dimension: int, context: String, host: Control, failures: Array) -> void:
	var strip = hud._live_view_control_strip
	var toggle: Button = strip._toggle
	var name := "%dD %s" % [dimension, context]
	if hud._cockpit_footer.find_child("ViewControlToggle", true, false) != null or hud._cockpit_actions.get_children().any(func(child) -> bool: return child is Button and (child as Button).text == "View"):
		failures.append("%s must not keep a View button in the status footer" % name)
	if not toggle.is_visible_in_tree() or not host.is_ancestor_of(toggle) or not strip.is_ancestor_of(toggle):
		failures.append("%s must show the View toggle inside the view-controls panel" % name)
	var before: bool = strip.is_expanded()
	toggle.button_pressed = not before
	if strip.is_expanded() == before or strip._body.visible != strip.is_expanded():
		failures.append("%s View toggle must show and hide its camera controls" % name)
	toggle.button_pressed = before


# Stage 56H-R3.3: the game product exposes only connected player actions. Its
# Design Laboratory card and L shortcut were wired to nothing, and the live
# Designer button opened an authoring tool inside ordinary play.
func _assert_game_excludes_design_affordances(hud, failures: Array) -> void:
	if hud.has_signal("design_laboratory_requested") or hud.has_method("configure_design_laboratory") or hud.has_method("_open_presentation_designer"):
		failures.append("Game HUD must exclude laboratory and editor integration")
	if hud.design_affordances_enabled():
		failures.append("Game bootstrap must disable Designer affordances")
	for name in ["PresentationDesignerButton", "ComparisonToggleAB"]:
		if hud.find_child(name, true, false) != null:
			failures.append("Game must not construct %s" % name)
	for control in hud._main_menu_focus_order:
		if control == null or not control.visible or "Design Laboratory" in hud._collect_label_text(control):
			failures.append("Game focus order must contain only available Game cards")
	hud.show_screen(hud.SCREEN_MAIN_MENU)
	var key := InputEventKey.new()
	key.keycode = KEY_L
	key.pressed = true
	if hud.handle_main_menu_shortcut(key):
		failures.append("Game main-menu L must not request the Design Laboratory")


func _check_panel_host(tree: SceneTree, app, hud, failures: Array) -> void:
	var original_size := tree.root.size
	var original_scale := tree.root.content_scale_size
	var original_minimum := tree.root.min_size
	tree.root.min_size = Vector2i.ZERO
	tree.root.size = Vector2i(1440, 900)
	tree.root.content_scale_size = tree.root.size
	app.set_process(false)
	hud._apply_ui_scale("standard")
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var host = hud._panel_host
	var editor = hud._presentation_designer
	for frame in range(12):
		await tree.process_frame
	var board: Rect2 = hud._game_area.get_global_rect()
	var initial: String = app._live_bridge.live_state_hash(4)
	if not host.is_ancestor_of(editor) or not host.is_ancestor_of(hud._design_laboratory) or host.session.active():
		failures.append("Opening the editor must use the panel host without detaching the board")
	var title := editor.find_child("DesignerTitle", true, false) as Label
	var start: Vector2 = host.toolbar.position
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.global_position = title.get_global_rect().get_center()
	title.gui_input.emit(down)
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.global_position = down.global_position + Vector2(32, 12)
	title.gui_input.emit(move)
	down.pressed = false
	title.gui_input.emit(down)
	await tree.process_frame
	await tree.process_frame
	if host.toolbar.position == start or hud._game_area.get_global_rect() != board:
		failures.append("Dragging the editor must move the overlay alone")
	host.dock.pressed.emit()
	for frame in range(12):
		await tree.process_frame
	if host.reserved_width <= 0 or hud._shell_root_margin.get_global_rect().intersects(editor.get_global_rect()):
		failures.append("Dock must reserve a separate column for the editor")
	host.preview.pressed.emit()
	for frame in range(12):
		await tree.process_frame
	if host.toolbar.is_visible_in_tree() or editor.visible or hud.live_interaction_owns_input() or hud._game_area.get_global_rect() != board:
		failures.append("Play Preview must return the entire cockpit and release input")
	if initial != app._live_bridge.live_state_hash(4):
		failures.append("Panel placement must preserve the live session")
	app._sync_live_feedback_suspension()
	if app._live_feedback_router._suspended:
		failures.append("Play Preview must release ordinary live feedback")
	var drop := InputEventAction.new()
	drop.action = "live_4d_hard_drop"
	drop.pressed = true
	app._unhandled_input(drop)
	if app._live_bridge.live_state_hash(4) == initial:
		failures.append("Play Preview must accept ordinary play input in the running session")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F8
	host._input(key)
	for frame in range(6):
		await tree.process_frame
	if not editor.full_editor_visible() or host.reserved_width <= 0:
		failures.append("F8 must restore the docked editor")
	tree.root.size = Vector2i(800, 500)
	tree.root.content_scale_size = tree.root.size
	for frame in range(10):
		await tree.process_frame
	if host.reserved_width != 0 or not editor.visible:
		failures.append("Narrow screens must float the editor instead of crowding the cockpit")
	editor.collapse_to_compact()
	await tree.process_frame
	if not editor.visible or hud.live_interaction_owns_input() or host.session.active():
		failures.append("Compact must keep tools available and release play input")
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale
	tree.root.min_size = original_minimum


func _check_workspace(tree: SceneTree, app, hud, failures: Array) -> void:
	var workspace = hud.workspace
	var editor = hud._presentation_designer
	var folder := DirAccess.create_temp("tet4d-combined")
	workspace.presets.directory = folder.get_current_dir()
	editor.expand_to_full()
	var before: String = app._live_bridge.live_state_hash(4)
	var original: Dictionary = workspace.current.duplicate(true)
	if original.setup.seed != 1337:
		failures.append("Draft must reflect the running seed")
	for index in range(1, 6):
		workspace.show_page(index)
		if not workspace.scroll.is_visible_in_tree() or workspace.page.get_child_count() < 2:
			failures.append("Missing configuration page %d" % index)
	workspace.show_page(1)
	var layout: String = hud._cockpit_layout
	var changed := "concept_b" if layout == "concept_a" else "concept_a"
	var picker = workspace.page.find_child("SettingControl__display__cockpit_layout", true, false)
	picker.item_selected.emit(1 if changed == "concept_b" else 0)
	if hud._cockpit_layout != changed:
		failures.append("Workspace must preview the other cockpit")
	workspace.undo()
	if hud._cockpit_layout != layout:
		failures.append("Undo must restore the opening layout")
	workspace.redo()
	if hud._cockpit_layout != changed:
		failures.append("Redo must restore the changed layout")
	workspace.show_page(2)
	var opacity = workspace.page.find_child("SettingControl__ghost__opacity", true, false)
	opacity.get_node("Slider").value = 0.75
	if not is_equal_approx(editor.working_profile().value("ghost.opacity"), 0.75):
		failures.append("Appearance slider must edit the active profile")
	workspace.show_page(3)
	var invert = workspace.page.find_child("SettingControl__camera__invert_y", true, false)
	invert.button_pressed = not invert.button_pressed
	if hud._camera_invert_y != invert.button_pressed:
		failures.append("Camera preview must reach the running cockpit")
	workspace.show_page(4)
	workspace.edit_gameplay()
	await tree.process_frame
	var panel = workspace.dialog.get_child(0)
	panel._model.select_speed_level(2)
	panel.find_child("StartGameButton", true, false).pressed.emit()
	await tree.process_frame
	workspace.show_page(5)
	var staged: Dictionary = workspace.current.duplicate(true)
	workspace.page.get_child(1).text = "Test"
	workspace.page.get_child(2).pressed.emit()
	if staged.setup.initial_speed_level != 2 or not workspace.presets.titles("live_4d").has("Test"):
		failures.append("Combined preset must save the accepted setup")
	if workspace.presets.save_new("Test", staged) != ERR_ALREADY_EXISTS:
		failures.append("Existing presets must not be overwritten")
	workspace.reset()
	if workspace.current != workspace.baseline:
		failures.append("Reset must restore both configuration parts")
	if not workspace.load_preset("Test") or workspace.current != staged:
		failures.append("Preset must round-trip gameplay and appearance")
	var invalid := staged.duplicate(true)
	invalid.setup.board_shape = [0]
	workspace.presets.save_new("Invalid", invalid)
	if workspace.load_preset("Invalid") or workspace.current != staged:
		failures.append("Invalid preset must leave the entire draft unchanged")
	if app._live_bridge.live_state_hash(4) != before:
		failures.append("Preview, history and preset operations must preserve the session")
	workspace.show_page(4)
	workspace.start_game()
	if app._active_live_setup.initial_speed_level != 2 or editor.visible or not workspace.past.is_empty():
		failures.append("Only explicit start commits the draft and clears history")

	for dim in [2, 3]:
		var mode := "live_%dd" % dim
		app._start_configured_live_game(hud.configured_live_setup(mode))
		hud._open_presentation_designer()
		for frame in range(10):
			await tree.process_frame
		var game_hash: String = app._live_bridge.live_state_hash(dim)
		for index in range(6):
			workspace.show_page(index)
			await tree.process_frame
			if workspace.current.mode != mode or workspace.scroll.get_h_scroll_bar().visible:
				failures.append("Task page failed %s %d" % [mode, index])
		workspace.page.get_child(1).text = "Trial"
		workspace.page.get_child(2).pressed.emit()
		if not workspace.load_preset("Trial") or workspace.load_preset("Test"):
			failures.append("Wrong preset validation %s" % mode)
		if app._live_bridge.live_state_hash(dim) != game_hash:
			failures.append("Draft changed state %s" % mode)
		editor.hide_preserving_preview()
