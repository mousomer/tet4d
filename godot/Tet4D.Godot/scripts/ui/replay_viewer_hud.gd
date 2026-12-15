extends "res://scripts/ui/replay_hud.gd"

signal trace_family_selected(trace_type: String)
signal case_selected(case_id: String)
signal replay_mode_requested()
const SCREEN_BROWSER := "browser"

const CaseBrowserScript = preload("res://scripts/ui/case_browser.gd")
var _case_browser: CaseBrowser
var _viewer_case_browser: CaseBrowser
var _browser_screen: Control


func set_trace_families(families: Array, selected: String) -> void:
	if _case_browser != null:
		_case_browser.set_trace_families(families, selected)
	if _viewer_case_browser != null:
		_viewer_case_browser.set_trace_families(families, selected)


func set_cases(cases: Array, selected_case_id: String) -> void:
	if _case_browser != null:
		_case_browser.set_cases(cases, selected_case_id)
	if _viewer_case_browser != null:
		_viewer_case_browser.set_cases(cases, selected_case_id)


func _build_viewer_screens(screen_stack: Control) -> void:
	_browser_screen = _make_screen()
	screen_stack.add_child(_browser_screen)
	_build_browser_screen(_browser_screen)


func _register_viewer_screens() -> void:
	_screens[SCREEN_BROWSER] = _browser_screen


func _build_viewer_navigation(nav_row_a: HBoxContainer, nav_row_b: HBoxContainer) -> void:
	var browser_button := Button.new()
	browser_button.text = "Browser"
	browser_button.pressed.connect(func() -> void:
		show_screen(SCREEN_BROWSER)
	)
	nav_row_a.add_child(browser_button)
	_replay_navigation_controls.append(browser_button)
	var replay_button := Button.new()
	replay_button.text = "Replay"
	replay_button.pressed.connect(func() -> void:
		replay_mode_requested.emit()
	)
	nav_row_b.add_child(replay_button)
	_replay_navigation_controls.append(replay_button)


func _build_viewer_sidebar() -> void:
	_viewer_case_browser = CaseBrowserScript.new()
	_viewer_case_browser.name = "ViewerCaseBrowser"
	_viewer_case_browser.trace_family_selected.connect(func(trace_type: String) -> void:
		trace_family_selected.emit(trace_type)
	)
	_viewer_case_browser.case_selected.connect(func(case_id: String) -> void:
		case_selected.emit(case_id)
	)
	_left_panel.add_child(_viewer_case_browser)


func _build_advanced_viewer_card(layout: VBoxContainer) -> Button:
	var browser_button := _make_command_card("Replay Demos", "Inspect exported gameplay, topology, and endgame traces", "Enter")
	browser_button.pressed.connect(func() -> void:
		show_screen(SCREEN_BROWSER)
	)
	layout.add_child(browser_button)
	return browser_button


func _build_browser_screen(screen: Control) -> void:
	var layout := VBoxContainer.new()
	_fill_parent(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	screen.add_child(layout)
	var nav := _screen_nav("Replay Demos")
	layout.add_child(nav)
	_case_browser = CaseBrowserScript.new()
	_case_browser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_case_browser.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_case_browser.trace_family_selected.connect(func(trace_type: String) -> void:
		trace_family_selected.emit(trace_type)
	)
	_case_browser.case_selected.connect(func(case_id: String) -> void:
		case_selected.emit(case_id)
	)
	layout.add_child(_case_browser)
	# The standalone browser can spend its full width on rows; the replay
	# sidebar's preferred height must not force this screen below the viewport.
	_case_browser.custom_minimum_size = Vector2.ZERO


func set_playback_state(is_playing: bool, speed: float, diagnostics_visible: bool) -> void:
	_play_button.text = "Pause Replay" if is_playing else "Play Replay"
	_settings_panel.set_playback_speed(speed)
	if _settings_screen_panel != null:
		_settings_screen_panel.set_playback_speed(speed)
	_select_speed_no_signal(speed)
	_speed_value.text = "%s Replay" % ("Playing" if is_playing else "Paused")


func set_replay_mode_labels(is_playing: bool, speed: float, diagnostics_visible: bool) -> void:
	_set_live_4d_deck_active(false)
	if _summary_title != null:
		_summary_title.text = "Replay"
	_set_live_declutter_mode(false)
	if _next_piece_panel != null:
		_next_piece_panel.visible = false
	if _hold_piece_panel != null:
		_hold_piece_panel.visible = false
	if _piece_preview_row != null:
		_piece_preview_row.visible = false
	if _piece_control_strip != null:
		_piece_control_strip.visible = false
	if _live_view_actions != null:
		_live_view_actions.visible = false
	if _camera_view_action_menu != null:
		_move_view_action_menu(_camera_box)
		_camera_view_action_menu.visible = true
	_live_interaction_owns_input = false
	_on_play_context_changed("")
	set_playback_state(is_playing, speed, diagnostics_visible)
	if _authority_label != null:
		_authority_label.text = ReplayVisuals.authority_label(_current_display_mode)
	if _top_state_badge_label != null:
		_top_state_badge_label.text = "[ PAUSED ]" if not is_playing else "[ RUNNING ]"
		_top_state_badge_label.theme_type_variation = "StatusAccentLabel"
		_style_applier.apply_to_tree(_top_state_badge_label, _style_manager)
	if _reset_button != null:
		_reset_button.text = "Reset Replay"
	if _viewport_title != null:
		_viewport_title.text = "Trace Replay View"
	if _viewport_hint != null:
		_viewport_hint.text = "Replay-only viewport with diagnostic-first 4D W slices"
	if _mode_hint_strip != null:
		_update_control_hint_panel(_mode_hint_strip, "replay")
	if _replay_note != null:
		_replay_note.text = "Replay shell only. Luminous is the product display default; Godot does not implement gameplay."
	if _hint_label != null:
		_update_control_hint_panel(_hint_label, "replay")
	if _inspector_hint_panel != null:
		_update_control_hint_panel(_inspector_hint_panel, "replay")
	if _help_label != null:
		_help_label.text = REPLAY_HELP_TEXT


func _make_settings_panel(layout: VBoxContainer) -> SettingsPanel:
	var navigation := _screen_nav("Settings")
	navigation.get_child(0).name = "SettingsScreenTitle"
	layout.add_child(navigation)
	return SettingsPanelScript.new()
