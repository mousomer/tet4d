extends "res://scripts/ui/replay_viewer_hud.gd"

const Workspace = preload("res://scripts/design_lab/configuration_workspace.gd")
var workspace: Workspace

const PanelHost = preload("res://scripts/design_lab/designer_panel_host.gd")

signal design_laboratory_requested()
signal design_restoration_requested(profile)

var _panel_host: PanelHost
var _design_affordances_enabled := false
var _comparison_toggle_button: Button
var _designer_button: Button
var _design_menu_header: Control
var _design_lab_button: Button
# Only the Designer scene supplies authoring resources.
@export var presentation_editor_script: GDScript
@export var laboratory_panel_script: GDScript
var _presentation_designer
var _presentation_designer_game_rect := Rect2()
var _design_laboratory


func _process(delta: float) -> void:
	# Container sorting can move the game area without emitting a usable resize
	# epoch (Linux font metrics exercise this path). Track only the visible
	# Designer's owning rectangle so its overlay follows the final sorted frame.
	if (
		_presentation_designer != null
		and _presentation_designer.visible
		and _game_area != null
		and _game_area.is_inside_tree()
	):
		var game_rect := _game_area.get_global_rect()
		if game_rect != _presentation_designer_game_rect:
			_layout_product_overlays()
	super(delta)


func live_interaction_owns_input() -> bool:
	return (_design_laboratory != null and _design_laboratory.interaction_owns_input()) or super() or (
		_presentation_designer != null and _presentation_designer.full_editor_visible()
	)


func overlay_contains_global_point(point: Vector2) -> bool:
	return super(point) or (_panel_host != null and _panel_host.contains_point(point))


func configure_design_laboratory(callbacks: Dictionary) -> bool:
	if not _design_affordances_enabled or _presentation_designer == null:
		return false
	if _design_laboratory != null:
		return true
	_design_laboratory = laboratory_panel_script.new()
	_design_laboratory.z_index = 80
	_design_laboratory.visible = false
	_panel_host.install_laboratory(_design_laboratory)
	_design_laboratory.minimum_size_changed.connect(func() -> void: call_deferred("_layout_product_overlays"))
	_layout_product_overlays()
	_design_laboratory.close_requested.connect(func() -> void:
		_design_laboratory.close()
		main_menu_requested.emit()
	)
	callbacks["edit_candidate"] = Callable(self, "_open_design_candidate")
	callbacks["comparison"] = _presentation_designer.comparison
	callbacks["ensure_current"] = Callable(self, "_ensure_current_design")
	callbacks["apply_selection"] = Callable(self, "_apply_lab_selection")
	callbacks["apply_style"] = callbacks.get("apply_style", callbacks.get("apply_profile"))
	var configured: bool = _design_laboratory.configure(_settings_registry, callbacks)
	if configured:
		_apply_shell_style()
	return configured


func set_design_affordances_enabled(enabled: bool) -> void:
	if enabled and (presentation_editor_script == null or laboratory_panel_script == null):
		push_error("Designer requires both authoring scripts")
		return
	_design_affordances_enabled = enabled
	if enabled and _presentation_designer == null:
		_build_presentation_designer()
	for control in [_design_menu_header, _design_lab_button, _designer_button]:
		if control != null:
			(control as Control).visible = enabled
	if not enabled and _presentation_designer != null and _presentation_designer.state() != "hidden":
		_presentation_designer.hide_preserving_preview()
	_apply_shell_options(enabled)
	_layout_product_overlays()


func design_affordances_enabled() -> bool:
	return _design_affordances_enabled


func configure_product_ui() -> void:
	set_design_affordances_enabled(true)


func open_design_laboratory() -> void:
	if _design_laboratory == null:
		return
	show_screen(SCREEN_VIEWER)
	_design_laboratory.open()
	_layout_product_overlays()
	call_deferred("_layout_product_overlays")


func _ensure_current_design() -> void:
	var context := _active_live_mode if not _active_live_mode.is_empty() else "live_2d"
	_presentation_designer.initialize_current_design(presentation_profile(), context)


func _apply_lab_selection(resolved: Dictionary) -> bool:
	_ensure_current_design()
	var descriptor: Dictionary = resolved.get("descriptor", {})
	if descriptor.get("source_kind") == "built_in":
		return bool(_presentation_designer.apply_built_in_style(str(descriptor.get("preset_id", ""))).get("ok", false))
	return bool(_presentation_designer.load_saved_profile(str(descriptor.get("preset_id", ""))).get("ok", false))


func _open_design_candidate(profile_id: String) -> void:
	if _design_laboratory != null:
		_design_laboratory.close()
	_open_presentation_designer()
	if _presentation_designer != null:
		_presentation_designer.load_saved_profile(profile_id)


func design_laboratory_snapshot() -> Dictionary:
	return _design_laboratory.deterministic_snapshot() if _design_laboratory != null else {}


func design_laboratory_visible() -> bool:
	return _design_laboratory != null and _design_laboratory.visible


# Closes the Design Laboratory exactly as its own Close control does, so a
# system Back gesture cannot reach a state the Close button cannot.
func close_design_laboratory() -> void:
	if _design_laboratory == null or not _design_laboratory.visible:
		return
	_design_laboratory.close()
	main_menu_requested.emit()


func _build_presentation_designer() -> void:
	_build_product_actions()
	_presentation_designer = presentation_editor_script.new()
	_comparison_toggle_button = Button.new()
	_comparison_toggle_button.name = "ComparisonToggleAB"
	_comparison_toggle_button.text = "A | B · CURRENT"
	_comparison_toggle_button.tooltip_text = "Switch frozen A/B preview; CURRENT DESIGN stays unchanged"
	_comparison_toggle_button.pressed.connect(func() -> void: _presentation_designer.toggle_slots())
	_panel_host.install(_presentation_designer, _designer_button, _comparison_toggle_button)
	_presentation_designer.controls_rebuilt.connect(func() -> void:
		_style_applier.apply_to_tree(_presentation_designer, _style_manager)
		call_deferred("_layout_product_overlays")
	)
	if not _presentation_designer.configure(_settings_registry):
		push_error("Presentation Designer requires a valid presentation registry")
	_panel_host.session.geometry_changed.connect(_presentation_designer.synchronize_panel_geometry)
	workspace = Workspace.new()
	workspace.install(self, _presentation_designer)
	_presentation_designer.comparison.changed.connect(_update_live_view_action_labels)
	_presentation_designer.comparison_activate = func(side: String) -> bool:
		if _design_laboratory != null and _design_laboratory.comparison_active():
			return _design_laboratory.show_comparison_arm(side)
		return _presentation_designer.preview_comparison_snapshot(side)
	_presentation_designer.comparison_edit_requested = func() -> void:
		if _design_laboratory != null:
			_design_laboratory.end_comparison()
	_presentation_designer.panel_focus_requested.connect(_panel_host.session.raise_panel)
	_presentation_designer.profile_preview_requested.connect(func(profile, restore_geometry: bool) -> void:
		if restore_geometry:
			design_restoration_requested.emit(profile)
		else:
			presentation_profile_changed.emit(profile)
	)
	_presentation_designer.state_changed.connect(func(_state: String) -> void:
		if _state != _presentation_designer.STATE_FULL:
			_set_arranging(false)
		_update_live_view_action_labels()
		call_deferred("_layout_product_overlays")
	)


func _set_arranging(enabled: bool) -> void:
	var session = _panel_host.session
	if enabled == session.active():
		return
	if enabled:
		if not _presentation_designer.full_editor_visible():
			return
		_live_cockpit.suspend_layout(true)
		session.open(_live_cockpit, _live_cockpit.board_stage, _live_cockpit.control_deck, [
			["Board", _game_area, false], ["Piece controls", _live_cockpit.piece_controls, true],
			["View controls", _live_cockpit.view_controls, true], ["NEXT / HOLD", _live_cockpit.piece_state, true]])
		var current: bool = _presentation_designer.comparison.shown() == _presentation_designer.CURRENT
		var source = _presentation_designer.working_profile() if current else presentation_profile()
		_restore_panel_geometry(source)
		if current and not source.design_state().has("panel_rects"):
			call_deferred("_capture_opening_designer_geometry", session.revision())
	else:
		session.close()
		_live_cockpit.suspend_layout(false)
		_apply_responsive_layout()
	_layout_product_overlays()


func design_geometry_will_change(profile) -> bool:
	return _panel_host.session.active() and _panel_host.session.geometry_snapshot() != profile.design_state().get("panel_rects", {})


func _restore_panel_geometry(profile) -> void:
	if _panel_host.session.active():
		_panel_host.session.restore_geometry(profile.design_state().get("panel_rects", {}))


func _capture_opening_designer_geometry(revision: int) -> void:
	var session = _panel_host.session
	if revision != session.revision() or not session.active():
		return
	session.constrain()
	_presentation_designer.initialize_panel_geometry(session.geometry_snapshot())


func _open_presentation_designer() -> void:
	if _presentation_designer == null or _active_live_mode.is_empty() or not _design_affordances_enabled:
		return
	var active_profile = presentation_profile()
	if _presentation_designer.open_with_profile(active_profile, _active_live_mode):
		_layout_product_overlays()


func _layout_product_overlays() -> void:
	if _presentation_designer == null or _game_area == null or not _game_area.is_inside_tree():
		return
	_presentation_designer_game_rect = _game_area.get_global_rect()
	var board := _panel_host.session.surface_rect() if _panel_host.session.active() else _presentation_designer_game_rect
	var local := ShellViewportLayout.local_rect(board, get_global_transform())
	var usable := _usable_overlay_rect(float(ShellDesignTokensScript.SPACE_2))
	var live := _design_affordances_enabled and _current_screen == SCREEN_VIEWER and not _active_live_mode.is_empty()
	_panel_host.layout(usable, local, live, ReplayVisuals.supported_live_shell_minimum_size().x)


func _build_product_actions() -> void:
	_designer_button = Button.new()
	_designer_button.name = "PresentationDesignerButton"
	_designer_button.text = "Designer"
	_designer_button.custom_minimum_size = Vector2(92, 34)
	_designer_button.tooltip_text = "Edit the running cockpit. F8 toggles Play Preview."
	_designer_button.set_meta("semantic_role", "action_button")
	_designer_button.pressed.connect(_open_presentation_designer)


func _build_product_menu(layout: VBoxContainer) -> Array[Control]:
	_design_menu_header = _menu_group_header("DESIGN")
	layout.add_child(_design_menu_header)
	var design_lab_button := _make_command_card("Design Laboratory", "Deterministic A/B style evaluation, evidence, capture, and nomination", "L")
	design_lab_button.pressed.connect(func() -> void:
		design_laboratory_requested.emit()
	)
	_design_lab_button = design_lab_button
	layout.add_child(design_lab_button)
	return [design_lab_button]


func _handle_product_shortcut(key: Key) -> bool:
	if key != KEY_L or not _design_affordances_enabled:
		return false
	design_laboratory_requested.emit()
	return true


func _update_live_view_action_labels() -> void:
	super()
	if _comparison_toggle_button != null and _presentation_designer != null:
		_comparison_toggle_button.visible = _design_affordances_enabled and _presentation_designer.comparison.ready()
		_comparison_toggle_button.disabled = not _presentation_designer.comparison.ready()
		_comparison_toggle_button.text = "A | B · %s" % _presentation_designer.comparison.shown()
	if _designer_button != null:
		var designer_state: String = _presentation_designer.state() if _presentation_designer != null else "hidden"
		_designer_button.text = "Designer: %s" % ("Open" if designer_state == "hidden" else designer_state.capitalize())


func _emit_runtime_parameter_change(setting_id: String, value) -> void:
	if _presentation_designer != null and _presentation_designer.working_profile() != null:
		_presentation_designer.synchronize_runtime_parameter(setting_id, value)
	else:
		super(setting_id, value)


func layout_contract_snapshot() -> Dictionary:
	var snapshot := super()
	snapshot.merge({
		"designer_button_rect": _control_rect(_designer_button),
		"presentation_designer": _presentation_designer.deterministic_snapshot() if _presentation_designer != null else {},
		"design_laboratory": design_laboratory_snapshot(),
	})
	return snapshot


func _on_screen_changed() -> void:
	if _current_screen != SCREEN_VIEWER and _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
	if _current_screen != SCREEN_VIEWER and _design_laboratory != null:
		_design_laboratory.close()


func _on_play_context_changed(mode: String) -> void:
	call_deferred("_layout_product_overlays")
	if (mode.is_empty() or _active_live_mode != mode) and _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
	if not mode.is_empty() and _presentation_designer != null:
		_presentation_designer.set_runtime_context(mode)


func _ready() -> void:
	# Off-tree scene inspection must not allocate an unparented host.
	_panel_host = PanelHost.new()
	super()
	add_child(_panel_host)
	_panel_host.layout_requested.connect(_layout_product_overlays)
	_panel_host.reservation_changed.connect(reserve_right_column)
	_panel_host.arrange_requested.connect(_set_arranging)
	_game_area.resized.connect(func() -> void:
		call_deferred("_layout_product_overlays")
	)


func _apply_shell_style() -> void:
	super()
	call_deferred("_layout_product_overlays")
