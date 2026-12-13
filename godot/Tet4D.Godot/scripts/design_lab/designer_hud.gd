extends "res://scripts/ui/replay_viewer_hud.gd"

signal design_laboratory_requested()
signal design_restoration_requested(profile)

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
			_layout_presentation_designer()
	super(delta)


func live_interaction_owns_input() -> bool:
	return (_design_laboratory != null and _design_laboratory.interaction_owns_input()) or super() or (
		_presentation_designer != null and _presentation_designer.full_editor_visible()
	)


func overlay_contains_global_point(point: Vector2) -> bool:
	return _presentation_designer != null and _presentation_designer.contains_global_point(point)


func configure_design_laboratory(callbacks: Dictionary) -> bool:
	if not _design_affordances_enabled or _presentation_designer == null:
		return false
	if _design_laboratory != null:
		return true
	_design_laboratory = laboratory_panel_script.new()
	_design_laboratory.z_index = 80
	_design_laboratory.visible = false
	add_child(_design_laboratory)
	_design_laboratory.minimum_size_changed.connect(func() -> void: call_deferred("_layout_design_laboratory"))
	_layout_design_laboratory()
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
	_apply_shell_options(not enabled, enabled)


func design_affordances_enabled() -> bool:
	return _design_affordances_enabled


func configure_product_ui() -> void:
	set_design_affordances_enabled(true)


func open_design_laboratory() -> void:
	if _design_laboratory == null:
		return
	show_screen(SCREEN_VIEWER)
	_design_laboratory.open()
	_layout_design_laboratory()
	call_deferred("_layout_design_laboratory")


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
	_presentation_designer = presentation_editor_script.new()
	_comparison_toggle_button = Button.new()
	_comparison_toggle_button.name = "ComparisonToggleAB"
	_comparison_toggle_button.text = "A | B · CURRENT"
	_comparison_toggle_button.tooltip_text = "Switch frozen A/B preview; CURRENT DESIGN stays unchanged"
	_comparison_toggle_button.pressed.connect(func() -> void: _presentation_designer.toggle_slots())
	_live_display_action_row.add_child(_comparison_toggle_button)
	_presentation_designer.z_index = 50
	add_child(_presentation_designer)
	_presentation_designer.controls_rebuilt.connect(func() -> void:
		_style_applier.apply_to_tree(_presentation_designer, _style_manager)
		call_deferred("_layout_presentation_designer")
	)
	if not _presentation_designer.configure(_settings_registry):
		push_error("Presentation Designer requires a valid presentation registry")
	_live_cockpit.designer_geometry_changed.connect(_presentation_designer.synchronize_panel_geometry)
	_presentation_designer.comparison.changed.connect(_update_live_view_action_labels)
	_presentation_designer.comparison_activate = func(side: String) -> bool:
		if _design_laboratory != null and _design_laboratory.comparison_active():
			return _design_laboratory.show_comparison_arm(side)
		return _presentation_designer.preview_comparison_snapshot(side)
	_presentation_designer.comparison_edit_requested = func() -> void:
		if _design_laboratory != null:
			_design_laboratory.end_comparison()
	_presentation_designer.panel_focus_requested.connect(_live_cockpit.raise_designer_panel)
	_presentation_designer.profile_preview_requested.connect(func(profile, restore_geometry: bool) -> void:
		if restore_geometry:
			design_restoration_requested.emit(profile)
		else:
			presentation_profile_changed.emit(profile)
	)
	_presentation_designer.state_changed.connect(func(_state: String) -> void:
		_live_cockpit.set_designer_layout_enabled(_state == _presentation_designer.STATE_FULL and _design_affordances_enabled, _game_area)
		if _state == _presentation_designer.STATE_FULL:
			var current_preview: bool = _presentation_designer.comparison.shown() == _presentation_designer.CURRENT
			var source = _presentation_designer.working_profile() if current_preview else presentation_profile()
			var metadata: Dictionary = source.design_state()
			_live_cockpit.restore_designer_geometry(metadata.get("panel_rects", {}))
			if current_preview and not metadata.has("panel_rects"):
				call_deferred("_capture_opening_designer_geometry", _live_cockpit.designer_session_revision())
		_update_live_view_action_labels()
		call_deferred("_layout_presentation_designer")
	)


func _capture_opening_designer_geometry(revision: int) -> void:
	if revision != _live_cockpit.designer_session_revision() or _live_cockpit.designer_panels().is_empty():
		return
	_live_cockpit.constrain_designer_panels()
	var rects: Dictionary = _live_cockpit.designer_geometry_snapshot()
	_presentation_designer.initialize_panel_geometry(rects)

func _open_presentation_designer() -> void:
	if _presentation_designer == null or _active_live_mode.is_empty() or not _design_affordances_enabled:
		return
	var active_profile = presentation_profile()
	if _presentation_designer.open_with_profile(active_profile, _active_live_mode):
		_layout_presentation_designer()


func _layout_presentation_designer() -> void:
	if _presentation_designer == null or _game_area == null or not _game_area.is_inside_tree():
		return
	var game_rect := _game_area.get_global_rect()
	# Detached board panels may be smaller than the full editor. Keep the
	# editor usable within the cockpit while its board is manipulated.
	var frames: Dictionary = _live_cockpit.designer_panels()
	if not frames.is_empty():
		game_rect = _live_cockpit.designer_surface_rect()
		if game_rect.size.x <= 0.0 or game_rect.size.y <= 0.0:
			return
	_presentation_designer_game_rect = _game_area.get_global_rect()
	var local_rect := ShellViewportLayout.local_rect(game_rect, get_global_transform())
	var inset := float(ShellDesignTokensScript.SPACE_2)
	# An editor is an overlay: fit it to the client area without changing the
	# detached board's geometry or collapsing the editor on a height-only resize.
	var usable := _usable_overlay_rect(inset)
	if _presentation_designer.state() == _presentation_designer.STATE_COMPACT:
		var preferred := Rect2(local_rect.position + Vector2(inset, inset), Vector2(ShellDesignTokensScript.DESIGNER_PREFERRED_WIDTH, _presentation_designer.get_combined_minimum_size().y))
		var fitted := ResponsivePanelPolicy.fit_rect(preferred, usable)
		_presentation_designer.position = fitted.position
		_presentation_designer.size = fitted.size
	else:
		var preferred := Rect2(local_rect.position + Vector2(inset, inset), Vector2(ShellDesignTokensScript.DESIGNER_PREFERRED_WIDTH, usable.size.y))
		var fitted := ResponsivePanelPolicy.fit_rect(preferred, usable)
		_presentation_designer.position = fitted.position
		_presentation_designer.size = fitted.size


func _layout_design_laboratory() -> void:
	if _design_laboratory == null:
		return
	var usable := _usable_overlay_rect(float(ShellDesignTokensScript.COMPACT_PADDING))
	var fitted := ResponsivePanelPolicy.fit_rect(Rect2(usable.position, Vector2(ShellDesignTokensScript.LABORATORY_PREFERRED_WIDTH, usable.size.y)), usable)
	_design_laboratory.position = fitted.position
	_design_laboratory.size = fitted.size


func _build_product_actions() -> void:
	_designer_button = Button.new()
	_designer_button.name = "PresentationDesignerButton"
	_designer_button.text = "Designer"
	_designer_button.custom_minimum_size = Vector2(92, 34)
	_designer_button.tooltip_text = "Open the detached live Presentation Designer; changes are not saved"
	_designer_button.set_meta("semantic_role", "action_button")
	_designer_button.pressed.connect(_open_presentation_designer)
	_live_display_action_row.add_child(_designer_button)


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
	if (mode.is_empty() or _active_live_mode != mode) and _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
	if not mode.is_empty() and _presentation_designer != null:
		_presentation_designer.set_runtime_context(mode)


func _layout_product_overlays() -> void:
	_layout_presentation_designer()
	_layout_design_laboratory()
	# Container allocation settles after this callback. Re-apply once against
	# the final game-area rect so an already-open Designer follows a resize
	# instead of retaining the previous viewport's height for one layout epoch.
	call_deferred("_layout_presentation_designer")


func _ready() -> void:
	super()
	_game_area.resized.connect(func() -> void:
		call_deferred("_layout_presentation_designer")
	)


func _apply_shell_style() -> void:
	super()
	call_deferred("_layout_presentation_designer")


# Tall boards (2D, and 3D's upright well) take the side rail. Live 4D keeps the
# deck below: its slice row is about 2.8:1, so a rail would shrink the boards,
# while a full-width deck holds the legend sections side by side. The rail
# drops VIEW: Fit View stays a header button, and mouse orbit is unlabelled
# muscle memory, so its rows would only push the key legend down.
func _uses_side_rail() -> bool:
	return _active_live_mode in [GameSetupSpecScript.MODE_2D, GameSetupSpecScript.MODE_3D]


func _piece_legend_layout() -> String:
	if _uses_side_rail():
		return LivePieceControlStripScript.LAYOUT_RAIL
	if _active_live_mode == GameSetupSpecScript.MODE_4D:
		return LivePieceControlStripScript.LAYOUT_WIDE
	return LivePieceControlStripScript.LAYOUT_DECK


func _show_view_legend(side_rail: bool) -> bool:
	return not side_rail or not _live_cockpit.designer_panels().is_empty()
