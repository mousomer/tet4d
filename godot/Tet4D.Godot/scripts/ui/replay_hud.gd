extends Control

class_name ReplayHud

const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const CaseBrowserScript = preload("res://scripts/ui/case_browser.gd")
const DiagnosticsPanelScript = preload("res://scripts/ui/diagnostics_panel.gd")
const EventListPanelScript = preload("res://scripts/ui/event_list_panel.gd")
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")
const ShellStyleManagerScript = preload("res://scripts/ui/style/shell_style_manager.gd")
const ShellControlStyleApplierScript = preload("res://scripts/ui/style/shell_control_style_applier.gd")
const ShellDesignTokensScript = preload("res://scripts/ui/style/shell_design_tokens.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const ShellStyleRolesScript = preload("res://scripts/ui/style/shell_style_roles.gd")
const LiveOnboardingModelScript = preload("res://scripts/ui/onboarding/live_onboarding_model.gd")
const LiveOnboardingPanelScript = preload("res://scripts/ui/onboarding/live_onboarding_panel.gd")
const LiveGameOverBannerScript = preload("res://scripts/ui/live_game_over_banner.gd")
const NextPiecePanelScript = preload("res://scripts/ui/pieces/next_piece_panel.gd")
const HoldPiecePanelScript = preload("res://scripts/ui/pieces/hold_piece_panel.gd")
const LivePieceControlStripScript = preload("res://scripts/ui/live_piece_control_strip.gd")
const LiveViewControlStripScript = preload("res://scripts/ui/live_view_control_strip.gd")
const ExplorerCockpitScript = preload("res://scripts/ui/explorer_cockpit.gd")
const LiveCockpitScript = preload("res://scripts/ui/live_cockpit.gd")
const SettingsRegistryScript = preload("res://scripts/ui/settings/settings_registry.gd")
const SettingsStoreScript = preload("res://scripts/ui/settings/settings_store.gd")
const ShellPresentationPreferencesScript = preload("res://scripts/ui/settings/shell_presentation_preferences.gd")
const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const AccessibilityPolicyScript = preload("res://scripts/ui/accessibility/accessibility_policy.gd")
const GameSetupModelScript = preload("res://scripts/ui/game_setup/game_setup_model.gd")
const GameSetupStoreScript = preload("res://scripts/ui/game_setup/game_setup_store.gd")
const GameSetupPanelScript = preload("res://scripts/ui/game_setup/game_setup_panel.gd")
const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")
const PresentationProfileScript = preload("res://scripts/presentation/presentation_profile.gd")
const GridDisplayMode = preload("res://scripts/presentation/grid_display_mode.gd")
const PresentationDesignerScript = preload("res://scripts/ui/presentation_designer.gd")
const DesignLaboratoryPanelScript = preload("res://scripts/ui/design_laboratory_panel.gd")
const ShellViewportLayout = preload("res://scripts/ui/shell_viewport_layout.gd")
const SafeAreaInsetsScript = preload("res://scripts/ui/safe_area_insets.gd")
const ResponsivePanelPolicy = preload("res://scripts/ui/responsive_panel_policy.gd")
const FitScaleContainerScript = preload("res://scripts/ui/fit_scale_container.gd")

signal audio_settings_changed(settings: Dictionary)
signal onboarding_suspension_changed()
signal trace_family_selected(trace_type: String)
signal case_selected(case_id: String)
signal previous_frame_requested()
signal next_frame_requested()
signal play_pause_requested()
signal reset_requested()
signal frame_scrub_requested(frame_index: int)
signal playback_speed_changed(value: float)
signal diagnostics_visibility_changed(visible: bool)
signal display_mode_changed(mode: String)
signal replay_loop_changed(enabled: bool)
signal display_w_labels_changed(visible: bool)
signal projection_strength_changed(value: float)
signal board_detail_changed(detail: String)
signal ghost_visibility_changed(visible: bool)
signal locked_cell_opacity_changed(opacity: float)
signal grid_mode_changed(mode: int)
signal accessibility_policy_changed(policy: Dictionary)
signal camera_preferences_changed(sensitivity_factor: float, invert_y: bool, interpolation_scale: float)
signal camera_preset_requested(id: String)
signal fit_view_requested()
signal game_viewport_geometry_changed(size: Vector2)
signal reset_view_requested()
var profile_dialog
var _profile_card: Button

signal quit_requested()
signal replay_mode_requested()
signal viewer_requested()
signal live_2d_requested()
signal live_3d_requested()
signal live_4d_requested()
signal live_game_start_requested(setup: Dictionary)
signal change_setup_requested(mode: String)
signal new_random_game_requested()
signal main_menu_requested()
signal basis_turn_requested(plane: String, direction: int)
signal design_restoration_requested(profile)
signal presentation_profile_changed(profile)
signal design_laboratory_requested()
signal practice_requested(action: String)

const SCREEN_MAIN_MENU := "main_menu"
const SCREEN_BROWSER := "browser"
const SCREEN_VIEWER := "viewer"
const SCREEN_SETTINGS := "settings"
const SCREEN_CONTROLS := "controls"
const SCREEN_DIAGNOSTICS := "diagnostics"
const SCREEN_ABOUT := "about"
const SCREEN_ADVANCED := "advanced"
const SCREEN_GAME_SETUP := "game_setup"
const CONTROLS_HELP_TITLE := "Controls / Keyboard Hints"
const CONTROLS_HELP_MODE_NAMES := {"live_2d": "Play 2D", "live_3d": "Play 3D", "live_4d": "Play 4D", "explore_4d": "Explore 4D"}
const REPLAY_HELP_TEXT := "Replay controls only: Space toggles replay playback, arrows browse exported frames/cases, 1/2/3 switch trace families, F fits the current trace bounds, Q quits the replay shell. These controls do not move gameplay pieces."
const LIVE_2D_HELP_TEXT := "Move, rotate, and drop the piece with the controls shown here. Camera controls change the view; movement controls move the piece. Use the View Options buttons above the board to restore Quick Settings or toggle grid detail. Esc returns to the Main Menu."
const LIVE_3D_HELP_TEXT := "Move on X and Z, drop separately, and rotate in the XY, XZ, or YZ plane. Camera controls change the view; movement controls move the piece. Use the View Options buttons above the board to restore Quick Settings or toggle grid detail. Esc returns to the Main Menu."
const LIVE_4D_HELP_TEXT := "The same 4D board can be re-sliced through X, Z, or W. Exact 90° view controls change the presentation basis; slice orientation changes shared yaw/pitch; framing controls pan, zoom, and Fit without changing either. Y remains down. Reset View restores basis, slice orientation, layout, outer view, and framing. Restart Game reconstructs gameplay from the frozen setup while preserving the current view. Q/E moves along the current slice axis. Esc returns to the Main Menu."
const ABOUT_DEMO_TEXT := """Tet4D is a 2D/3D/4D Tetris project. This Godot front end lets you inspect replay demos and play the plain-board 2D, 3D, and 4D modes.

Choose a mode:
Live Plain 2D - the easiest first play mode.
Live Plain 3D - direct plane rotations on a readable 3D board.
Live Plain 4D - side-by-side W slices with camera recovery.
Advanced / Diagnostics - inspect Replay Demos and development diagnostics.
Topology Playground - still launches from the Python tools, not this Godot shell.

Demo tour:
1. Open Advanced / Diagnostics, then Replay Demos, and scrub a gameplay or topology case.
2. Return to Main Menu and play Live Plain 2D.
3. Try Live Plain 3D for direct XY/XZ/YZ rotations.
4. Inspect Live Plain 4D with Q/E W movement and Fit View.

Known limitations:
- The Python version currently contains the full topology tools.
- Topology Playground and broader topology editing are not yet available in this front end.
- Keybinding editing is not available yet."""
# The game product has no Replay Demos: replay is a Designer diagnostic only
# (owner, 2026-12-08 and 2026-12-12). The Designer keeps ABOUT_DEMO_TEXT.
const ABOUT_GAME_TEXT := """Tet4D is a 2D/3D/4D Tetris project. Play the plain-board 2D, 3D, and 4D modes, or practise in the Explorer without gravity.

Choose a mode:
Live Plain 2D - the easiest first play mode.
Live Plain 3D - direct plane rotations on a readable 3D board.
Live Plain 4D - side-by-side W slices with camera recovery.
Explorer - free 2D/3D/4D practice with no gravity.
Topology Playground - still launches from the Python tools, not this Godot shell.

Tour:
1. Play Live Plain 2D.
2. Try Live Plain 3D for direct XY/XZ/YZ rotations.
3. Play Live Plain 4D with Q/E W movement and Fit View.
4. Press Tab during play to switch between 2D, 3D, and 4D.

Known limitations:
- The Python version currently contains the full topology tools.
- Topology Playground and broader topology editing are not yet available in this front end.
- Keybinding editing is not available yet."""
const ADVANCED_MENU_DESCRIPTION_DESIGNER := "Replay traces and inspect development diagnostics"
const ADVANCED_MENU_DESCRIPTION_GAME := "Inspect development diagnostics"

var _bundle_status_label: Label
var _summary_label: Label
var _authority_label: Label
var _case_browser: CaseBrowser
var _diagnostics_panel: DiagnosticsPanel
var _event_panel: EventListPanel
var _diagnostics_screen_panel: DiagnosticsPanel
var _event_screen_panel: EventListPanel
var _settings_panel: SettingsPanel
var _settings_screen_panel: SettingsPanel
var _play_button: Button
var _reset_button: Button
var _restart_game_button: Button
var _waiting_to_start := false
var _new_random_game_button: Button
var _change_setup_button: Button
var _quit_button: Button
var _hint_label: VBoxContainer
var _mode_hint_strip: VBoxContainer
var _viewport_title: Label
var _viewport_hint: Label
var _top_bar: BoxContainer
var _cockpit_nav: PanelContainer
var _cockpit_footer: PanelContainer
var _cockpit_status: Label
var _cockpit_details_button: Button
var _cockpit_details_dialog: AcceptDialog
var _cockpit_stat_cells: Array[BoxContainer] = []
var _cockpit_actions: HFlowContainer
var _compact_cockpit_legend := false
var _legacy_actions: HFlowContainer
var _cockpit_play: Button
var _cockpit_explore: Button
var _cockpit_dimensions: Array[Button] = []
var _cockpit_stats: PanelContainer
var _cockpit_stat_row: BoxContainer
var _cockpit_layout := "concept_a"
var _cockpit_stat_labels: Array[Label] = []
var _cockpit_clears_title: Label
var _cockpit_mode_title: Label
var _cockpit_stat_dividers: Array[ColorRect] = []
# The game's View panel remembers whether it is open separately for Play
# (closed by default) and Explore (open by default).
var _view_expanded := {"play": false, "explore": true}
var _viewport_inner: MarginContainer
var _viewer_nav: VBoxContainer
var _viewer_nav_label: Label
var _replay_navigation_controls: Array[Control] = []
var _live_view_actions: VBoxContainer
var _live_view_action_row: HFlowContainer
var _live_display_action_row: HFlowContainer
var _live_fit_view_button: Button
var _live_reset_view_button: Button
var _quick_settings_button: Button
var _grid_toggle_button: Button
var _cells_opacity_button: Button
var _display_controls: InGameDisplayControls
var _comparison_toggle_button: Button
var _designer_button: Button
var _design_menu_header: Control
var _design_lab_button: Button
var _main_menu_focus_order: Array[Control] = []
var _explorer_cockpit := ExplorerCockpitScript.new()
# The main menu's fit-to-window box and its last decision inputs.
var _main_menu_fit
var _main_menu_fit_room := Vector2.ZERO
var _main_menu_overflow_scale := 2.0
# The game product hides Designer and Design Laboratory affordances (R3.3);
# the Designer product keeps them. Defaults to the Designer shell.
var _design_affordances_enabled := true
var _main_menu_advanced_button: Button
var _advanced_replay_button: Button
var _advanced_diagnostics_button: Button
var _advanced_back_button: Button
var _about_label: Label
var _presentation_designer: PresentationDesigner
var _presentation_designer_game_rect := Rect2()
var _design_laboratory
var _frame_slider: HSlider
var _frame_label: Label
var _hash_label: Label
var _speed_select: OptionButton
var _speed_value: Label
var _viewport_frame: PanelContainer
var _body_container: HBoxContainer
var _left_panel: PanelContainer
var _viewer_case_browser: CaseBrowser
var _game_area: PanelContainer
var _game_viewport_container: TextureRect
var _game_over_banner: PanelContainer
var _game_viewport: SubViewport
var _right_scroll: ScrollContainer
var _right_column: VBoxContainer
var _bottom_panel: PanelContainer
var _top_status_panel: PanelContainer
var _authority_panel: PanelContainer
var _background_rect: ColorRect
var _main_menu_screen: Control
var _browser_screen: Control
var _viewer_screen: Control
var _settings_screen: Control
var _controls_screen: Control
var _diagnostics_screen: Control
var _about_screen: Control
var _advanced_screen: Control
var _game_setup_screen: Control
var _screens: Dictionary = {}
var _replay_note: Label
var _summary_title: Label
var _help_panel: PanelContainer
var _trace_integrity_label: Label
var _bundle_detail_label: Label
var _camera_status_label: Label
var _camera_view_action_menu: MenuButton
var _camera_box: VBoxContainer
var _help_label: Label
var _top_state_badge_label: Label
var _inspector_hint_panel: VBoxContainer
var _inspector_header: Label
var _view_header: Label
var _controls_header: Label
var _diagnostics_header: Label
var _quick_settings_header: Label
var _integrity_panel: PanelContainer
var _bundle_detail_panel: PanelContainer
var _camera_panel: PanelContainer
var _current_display_mode := ReplayVisuals.default_display_mode()
var _style_manager = ShellStyleManagerScript.new()
var _style_applier = ShellControlStyleApplierScript.new()
# Theme, UI scale and contrast as last fully applied from a profile. Any other
# path that changes one of them clears it, so the next profile restyles.
var _applied_presentation_style_key := ""
var _current_screen := SCREEN_MAIN_MENU
var _geometry_diagnostics_enabled := false
var _keyboard_hints_visible := true
var _accessibility_policy = AccessibilityPolicyScript.new()
var _hud_density := "standard"
var _live_binding_signature := ""
var _grid_mode := GridDisplayMode.Mode.BORDER
var _ui_scale_factor := 1.0
var _camera_sensitivity_factor := 1.0
var _camera_invert_y := false
var _applying_window_change := false
var _applying_initial_settings := false
# Until the stored settings are applied, Window.size is the project viewport
# default, not a player choice. Remembering it first would persist that raw
# size and hide the fresh-profile Retina scaling in _restore_windowed_size().
var _shell_settings_applied := false
var _live_game_over_reason := ""
var _last_live_summary_snapshot := {}
var _last_live_mode_label := ""
var _observed_window_mode := -1
var _window_mode_poll_accumulator := 0.0
var _bundle_status_text := ""
var _bundle_status_detail := ""
var _live_2d_paused := false
var _live_2d_game_over := false
var _live_3d_paused := false
var _live_3d_game_over := false
var _live_4d_paused := false
var _live_4d_game_over := false
var _onboarding_model = LiveOnboardingModelScript.new()
var _onboarding_panel: PanelContainer
var _next_piece_panel: PanelContainer
var _hold_piece_panel: PanelContainer
var _inline_preview_details := false
var _piece_preview_row: GridContainer
var _piece_control_strip: PanelContainer
var _live_view_control_strip: PanelContainer
var _live_cockpit
# Menus scale with their opening size on both axes; live/replay preserves the
# taller reference canvas required by the gameplay rails and Designer chrome.
const MENU_REFERENCE_SIZE := ShellViewportLayout.MENU_REFERENCE
const DESIGN_REFERENCE_SIZE := ShellViewportLayout.LIVE_REFERENCE
# Menu text may shrink with a smaller window only down to the RDS 18 px
# readable-body target; below it the logical canvas grows and menus reflow.
const MENU_READABLE_BODY_POINTS := 18.0
const MIN_MENU_WINDOW_SCALE := MENU_READABLE_BODY_POINTS / ShellDesignTokensScript.FONT_BODY

var _live_4d_deck: VBoxContainer
var _live_4d_piece_module: VBoxContainer
var _live_4d_view_module: VBoxContainer
var _piece_state_module: VBoxContainer
var _basis_panel: PanelContainer
var _basis_indicator_label: Label
var _live_4d_basis_snapshot: Dictionary = {
	"key": "1,2,3,4",
	"visible_axes": ["+X", "+Y", "+Z"],
	"slice_axis": "+W",
	"gravity_axis": "+Y",
	"text": "View: +X · +Y · +Z\nSlice: +W · Gravity: Y down",
}
var _control_frame_snapshot: Dictionary = {}
var _camera_guidance_flow: HFlowContainer
var _last_onboarding_result_signature := ""
var _screen_focus_targets := {}
var _screen_last_focus := {}
var _main_menu_scroll: ScrollContainer
var _main_menu_subtitle: Label
var _controls_scroll: ScrollContainer
var _controls_grid: GridContainer
var _controls_title: Label
var _control_mode_cards := {}
# Help opened from a game lists that game's dimension only; set just before
# the screen shows and consumed by it, so every other way in shows them all.
var _controls_help_scope_next := ""
var _controls_help_scope := ""
var _about_scroll: ScrollContainer
var _settings_registry = SettingsRegistryScript.new()
var _settings_store
var _game_setup_model = GameSetupModelScript.new()
var _game_setup_store = GameSetupStoreScript.new()
var _game_setup_panel
var _active_live_mode := ""
var _live_interaction_owns_input := false
var _shell_root_margin: MarginContainer
var _active_presentation_profile


static func replay_hint_text() -> String:
	return _control_groups_text(replay_control_hint_groups())


static func live_2d_hint_text() -> String:
	return _control_groups_text(live_2d_control_hint_groups())


static func live_3d_hint_text() -> String:
	return _control_groups_text(live_3d_control_hint_groups())


static func live_4d_hint_text() -> String:
	return _control_groups_text(live_4d_control_hint_groups())


static func replay_control_hint_groups() -> Array:
	return [
		{"group": "Replay", "items": [["Space", "Play / Pause"], ["Left/Right", "Previous / Next frame"], ["Up/Down", "Previous / Next case"], ["1/2/3", "Trace family"]]},
		{"group": "Navigation", "items": [["F", "Fit View"], ["H", "How to Play"], ["Tab", "Play 2D"], ["Esc", "Main Menu"]]},
	]


static func live_2d_control_hint_groups() -> Array:
	return LiveInputContractScript.control_hint_groups("live_2d")


static func live_3d_control_hint_groups() -> Array:
	return LiveInputContractScript.control_hint_groups("live_3d")


static func live_4d_control_hint_groups() -> Array:
	return LiveInputContractScript.control_hint_groups("live_4d")


func live_control_frames() -> Dictionary:
	if _game_setup_model == null or not _game_setup_model.has_method("selected_control_frames"):
		return {"translation_frame": "relative", "rotation_frame": "relative"}
	return _game_setup_model.selected_control_frames()


func configured_live_setup(mode: String) -> Dictionary:
	if (
		_game_setup_model == null
		or not _game_setup_model.has_method("is_valid")
		or not _game_setup_model.has_method("launch_setup")
		or not _game_setup_model.is_valid(mode)
	):
		return {}
	return _game_setup_model.launch_setup(mode).duplicate(true)


# tet4d-semantic-boundary: allow adapter-routing
func start_current_validated_setup(mode: String = "") -> bool:
	var target_mode: String = _game_setup_model.current_mode if mode.is_empty() else mode
	if not _game_setup_model.set_mode(target_mode):
		return false
	var setup := configured_live_setup(target_mode)
	if setup.is_empty():
		return false
	live_game_start_requested.emit(setup)
	return true


func set_control_frame_snapshot(snapshot: Dictionary) -> void:
	if _control_frame_snapshot == snapshot:
		return
	_control_frame_snapshot = snapshot.duplicate(true)
	_refresh_piece_control_strip()


# The fitted board's width per unit of board-viewport height. The cockpit gives
# the width a right-anchored 2D/3D board leaves unused to the side rail.
func set_board_content_aspect(aspect: float) -> void:
	if _live_cockpit != null:
		_live_cockpit.set_board_demand(aspect, _game_viewport_container)


# Measured screen directions of each movement key and rotation axis; the 3D/4D
# legend draws them so it shows where a key moves the piece, not an axis name.
func set_legend_screen_directions(directions: Dictionary) -> void:
	if _piece_control_strip != null:
		_piece_control_strip.set_screen_directions(directions)
	if _live_view_control_strip != null:
		_live_view_control_strip.set_screen_directions(directions)


func flash_legend_plane(plane: String, view: bool) -> void:
	var strip = _live_view_control_strip if view else _piece_control_strip
	if strip != null and strip.is_visible_in_tree():
		strip.flash_plane(plane)


static func quick_control_hint_groups(mode: String) -> Array:
	match mode:
		"live_2d", "live_3d", "live_4d":
			return []
		_:
			return [{"group": "Quick", "items": [["Space", "Play / Pause"], ["Left/Right", "Frame"], ["Up/Down", "Case"], ["1/2/3", "Family"], ["F", "Fit View"], ["Tab", "Play 2D"], ["Esc", "Main Menu"]]}]


static func _control_groups_text(groups: Array) -> String:
	var parts: Array = []
	for group in groups:
		for item in group.get("items", []):
			parts.append("%s %s" % [str(item[0]), str(item[1])])
	return " · ".join(parts)


func bind_profiles(store, recorder, account, queue) -> void:
	if is_instance_valid(profile_dialog): profile_dialog.free()
	profile_dialog = preload("res://scripts/history/profile_dialog.gd").new(store,recorder,account,queue)
	add_child(profile_dialog)
	_profile_card.pressed.connect(profile_dialog.open)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_settings_registry.load_from_path(SettingsRegistryScript.REGISTRY_PATH)
	_settings_store = SettingsStoreScript.new(_settings_registry)
	_display_controls = InGameDisplayControls.load_for(_settings_registry)
	var initial_window := get_window()
	if initial_window != null:
		_observed_window_mode = initial_window.mode
	_game_setup_model.apply_last_selected(_game_setup_store.load_last_selected())
	_style_manager.set_theme(_current_display_mode)
	_style_manager.theme_changed.connect(func(theme_id: String) -> void:
		_apply_shell_style()
	)
	theme = ReplayVisuals.build_theme(_current_display_mode)
	_install_shell_layout_contract()
	_build_layout()
	_build_presentation_designer()
	_apply_shell_style()
	call_deferred("_apply_responsive_layout")
	call_deferred("_log_geometry_diagnostics", "ready")
	# Under canvas_items stretch a same-aspect window resize never changes this
	# Control's size, so NOTIFICATION_RESIZED does not fire. The window's own
	# size_changed signal is the only reliable trigger for a responsive
	# recompute when the shell is resized without changing aspect.
	var window := get_window()
	if window != null and not window.size_changed.is_connected(_on_shell_window_size_changed):
		window.size_changed.connect(_on_shell_window_size_changed)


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
	_window_mode_poll_accumulator += delta
	if _window_mode_poll_accumulator < 0.2:
		return
	_window_mode_poll_accumulator = 0.0
	_sync_observed_window_mode()
	_refresh_configured_control_reference()


func _refresh_configured_control_reference() -> void:
	if _active_live_mode.is_empty():
		return
	var signature := LiveInputContractScript.binding_signature()
	if signature == _live_binding_signature:
		return
	_live_binding_signature = signature
	_configure_live_cockpit_mode(_active_live_mode)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_inside_tree():
		call_deferred("_apply_safe_area_insets")
		call_deferred("_apply_responsive_layout")
		call_deferred("_log_geometry_diagnostics", "resize")
		call_deferred("_remember_current_windowed_size")
		call_deferred("_sync_observed_window_mode")


func set_bundle_status(text: String, detail: String = "") -> void:
	_bundle_status_text = text
	_bundle_status_detail = detail if detail != "" else text
	_bundle_status_label.text = text
	if _bundle_detail_label != null:
		_bundle_detail_label.text = _bundle_status_detail


func set_camera_status(text: String) -> void:
	if _camera_status_label != null:
		_camera_status_label.text = text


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


func set_summary(trace_type: String, case_id: String, dimension: int, frame_index: int, next_frame_index: int, frame_count: int, state_hash: String) -> void:
	_summary_label.text = "%s  •  %s  •  %dD  •  next %d" % [
		trace_type,
		case_id,
		dimension,
		next_frame_index,
	]
	_frame_label.text = "Frame %d / %d" % [frame_index, max(frame_count - 1, 0)]
	_hash_label.text = "state %s" % state_hash.left(16)
	# Lowering max_value below the current value makes Range clamp the value
	# and emit value_changed, which reads as a player scrub. Park the value at
	# the minimum silently first, so the new range never has to clamp it.
	_frame_slider.set_value_no_signal(_frame_slider.min_value)
	_frame_slider.max_value = max(frame_count - 1, 0)
	_frame_slider.set_value_no_signal(frame_index)


func set_snapshot(snapshot: Dictionary, diagnostics_visible: bool) -> void:
	# Replay may honor its diagnostics toggle. Ordinary live play never promotes
	# raw snapshots back into the cockpit, even when that replay preference was
	# persisted before entering a live session.
	_diagnostics_panel.visible = diagnostics_visible and _active_live_mode.is_empty()
	_diagnostics_panel.set_snapshot(snapshot)
	_event_panel.set_events(snapshot.get("event_lines", []))
	if _diagnostics_screen_panel != null:
		_diagnostics_screen_panel.set_snapshot(snapshot)
	if _event_screen_panel != null:
		_event_screen_panel.set_events(snapshot.get("event_lines", []))
	if _trace_integrity_label != null:
		var trace_type := str(snapshot.get("trace_type", ""))
		if trace_type == "live_2d" or trace_type == "live_3d" or trace_type == "live_4d":
			_onboarding_model.select_mode(trace_type)
			var result_signature := "%s|%s|%s|%s" % [trace_type, str(snapshot.get("last_command", "")), str(snapshot.get("last_command_status", "")), str(snapshot.get("state_hash", ""))]
			if result_signature != _last_onboarding_result_signature:
				_last_onboarding_result_signature = result_signature
				_onboarding_model.consume_command_result(str(snapshot.get("last_command", "")), str(snapshot.get("last_command_status", "")))
			_render_onboarding()
			var mode_label := "Live Plain 4D" if trace_type == "live_4d" else ("Live Plain 3D" if trace_type == "live_3d" else "Live Plain 2D")
			var game_over := bool(snapshot.get("game_over", false))
			# Pause comes from set_live_*_mode(); the native snapshot's "paused" is always false.
			var paused := _live_4d_paused if trace_type == "live_4d" else (_live_3d_paused if trace_type == "live_3d" else _live_2d_paused)
			var state_label := _live_state_label(game_over, paused)
			var reason := str(snapshot.get("game_over_reason", ""))
			var last_input := "%s / %s" % [str(snapshot.get("last_command", "none")), str(snapshot.get("last_command_status", "unknown"))]
			var rotation_text := "Last rotation %s / %s" % [
				str(snapshot.get("last_rotation_label", "none")),
				str(snapshot.get("last_rotation_status", "none")),
			]
			if trace_type == "live_3d" or trace_type == "live_4d":
				rotation_text = "Last rotation %s / %s · plane %s" % [
					str(snapshot.get("last_rotation_label", "none")),
					str(snapshot.get("last_rotation_status", "none")),
					str(snapshot.get("last_rotation_plane", "none")),
				]
			var layout_text := "Board view"
			if trace_type == "live_4d":
				layout_text = "%s · %d slices · visible %s" % [
					str(_live_4d_basis_snapshot.get("text", "4D basis")).replace("\n", " · "),
					int(_live_4d_basis_snapshot.get("layer_count", 1)),
					str(_live_4d_basis_snapshot.get("visible_dimensions", [])),
				]
			_update_live_status_strip(mode_label, state_label, reason, trace_type)
			_update_live_gameplay_summary(snapshot, mode_label, paused)
			if _new_random_game_button != null:
				_new_random_game_button.visible = not _waiting_to_start
				_new_random_game_button.text = "New Random Game" if str(snapshot.get("random_mode", "")) == GameSetupSpecScript.RANDOM_MODE_TRUE_RANDOM else "New Game"
			_trace_integrity_label.text = _format_live_inspector_text(
				mode_label,
				state_label,
				reason,
				last_input,
				layout_text,
				rotation_text
			)
			return
		_trace_integrity_label.text = "Trace %s · frame %d/%d · entities %d · frame metadata %s · entity metadata %s" % [
			str(snapshot.get("trace_name", snapshot.get("case_id", ""))),
			int(snapshot.get("frame_index", 0)),
			max(int(snapshot.get("frame_count", 0)) - 1, 0),
			int(snapshot.get("entity_count", 0)),
			"OK" if bool(snapshot.get("frame_count_matches_metadata", false)) else "MISMATCH",
			"OK" if bool(snapshot.get("entity_count_matches_metadata", true)) else "MISMATCH",
		]


func set_playback_state(is_playing: bool, speed: float, diagnostics_visible: bool) -> void:
	_play_button.text = "Pause Replay" if is_playing else "Play Replay"
	_settings_panel.set_playback_speed(speed)
	if _settings_screen_panel != null:
		_settings_screen_panel.set_playback_speed(speed)
	_select_speed_no_signal(speed)
	_speed_value.text = "%s Replay" % ("Playing" if is_playing else "Paused")


func set_live_2d_mode(
	paused: bool,
	game_over: bool,
	last_command: String,
	game_over_reason: String = "",
	gravity_interval_seconds: float = 0.5
) -> void:
	_live_2d_paused = paused
	_active_live_mode = GameSetupSpecScript.MODE_2D
	_live_2d_game_over = game_over
	_onboarding_model.select_mode("live_2d")
	if _basis_panel != null:
		_basis_panel.visible = false
	_render_onboarding()
	_set_live_declutter_mode(true)
	_configure_live_cockpit_mode(GameSetupSpecScript.MODE_2D)
	_play_button.text = "Resume Live" if paused else "Pause Live"
	if _reset_button != null:
		_reset_button.text = "Restart Game"
	_speed_value.text = "Game Over" if game_over else ("Paused Live" if paused else "Running Live")
	if _summary_title != null:
		_summary_title.text = "Live Session"
	var state_text := _live_state_label(game_over, paused)
	_update_live_status_strip("Live Plain 2D", state_text, game_over_reason, "live_2d")
	if _viewport_title != null:
		_viewport_title.text = "Live Plain 2D"
	if _viewport_hint != null:
		_viewport_hint.text = "C++ PlainNDSession · Godot command/render shell · gravity %.2fs" % gravity_interval_seconds
	if _mode_hint_strip != null:
		_mode_hint_strip.visible = false
	if _replay_note != null:
		_replay_note.text = "GAME OVER · %s. %s restarts Live 2D." % [_game_over_reason_label(game_over_reason), LiveInputContractScript.display_key("live_reset")] if game_over else "Play 2D. Camera controls change the view; movement controls move the piece. %s pauses; Esc opens the Main Menu." % LiveInputContractScript.display_key("live_pause")
	if _hint_label != null:
		_hint_label.visible = false
	if _inspector_hint_panel != null:
		_update_control_hint_panel(_inspector_hint_panel, "live_2d", game_over, game_over_reason)
	if _help_label != null:
		_help_label.text = LIVE_2D_HELP_TEXT
	if _trace_integrity_label != null:
		_trace_integrity_label.text = _format_live_inspector_text(
			"Live Plain 2D",
			state_text,
			game_over_reason,
			last_command,
			"Flat board",
			"Rotation XY"
		)


func set_live_3d_mode(
	paused: bool,
	game_over: bool,
	last_command: String,
	game_over_reason: String = "",
	gravity_interval_seconds: float = 0.5
) -> void:
	_live_3d_paused = paused
	_active_live_mode = GameSetupSpecScript.MODE_3D
	_live_3d_game_over = game_over
	_onboarding_model.select_mode("live_3d")
	if _basis_panel != null:
		_basis_panel.visible = false
	_render_onboarding()
	_set_live_declutter_mode(true)
	_configure_live_cockpit_mode(GameSetupSpecScript.MODE_3D)
	_play_button.text = "Resume Live" if paused else "Pause Live"
	if _reset_button != null:
		_reset_button.text = "Restart Game"
	_speed_value.text = "Game Over" if game_over else ("Paused Live 3D" if paused else "Running Live 3D")
	if _summary_title != null:
		_summary_title.text = "Live Session"
	var state_text := _live_state_label(game_over, paused)
	_update_live_status_strip("Live Plain 3D", state_text, game_over_reason, "live_3d")
	if _viewport_title != null:
		_viewport_title.text = "Live Plain 3D"
	if _viewport_hint != null:
		_viewport_hint.text = "C++ PlainNDSession · Godot command/render shell · gravity %.2fs" % gravity_interval_seconds
	if _mode_hint_strip != null:
		_mode_hint_strip.visible = false
	if _replay_note != null:
		_replay_note.text = "GAME OVER · %s. %s restarts Live 3D." % [_game_over_reason_label(game_over_reason), LiveInputContractScript.display_key("live_3d_reset")] if game_over else "Play 3D. Movement uses X/Z while falling remains separate. Camera controls change only the view."
	if _hint_label != null:
		_hint_label.visible = false
	if _inspector_hint_panel != null:
		_update_control_hint_panel(_inspector_hint_panel, "live_3d", game_over, game_over_reason)
	if _help_label != null:
		_help_label.text = LIVE_3D_HELP_TEXT
	if _trace_integrity_label != null:
		_trace_integrity_label.text = _format_live_inspector_text(
			"Live Plain 3D",
			state_text,
			game_over_reason,
			last_command,
			"External diagram board",
			"Last rotation pending snapshot"
		)


func set_live_4d_mode(
	paused: bool,
	game_over: bool,
	last_command: String,
	game_over_reason: String = "",
	gravity_interval_seconds: float = 0.5
) -> void:
	_live_4d_paused = paused
	_active_live_mode = GameSetupSpecScript.MODE_4D
	_live_4d_game_over = game_over
	_onboarding_model.select_mode("live_4d")
	if _basis_panel != null:
		_basis_panel.visible = true
	_render_onboarding()
	_set_live_declutter_mode(true)
	_configure_live_cockpit_mode(GameSetupSpecScript.MODE_4D)
	_play_button.text = "Resume Live" if paused else "Pause Live"
	if _reset_button != null:
		_reset_button.text = "Restart Game"
	_speed_value.text = "Game Over" if game_over else ("Paused Live 4D" if paused else "Running Live 4D")
	if _summary_title != null:
		_summary_title.text = "Live Session"
	var state_text := _live_state_label(game_over, paused)
	_update_live_status_strip("Live Plain 4D", state_text, game_over_reason, "live_4d")
	if _viewport_title != null:
		_viewport_title.text = "Live Plain 4D"
	if _viewport_hint != null:
		_viewport_hint.text = "C++ PlainNDSession · exact Godot slice basis · gravity %.2fs" % gravity_interval_seconds
	if _mode_hint_strip != null:
		_mode_hint_strip.visible = false
	if _replay_note != null:
		_replay_note.text = "GAME OVER · %s. %s restarts Live 4D." % [_game_over_reason_label(game_over_reason), LiveInputContractScript.display_key("live_4d_reset")] if game_over else "Use exact 90° XW, ZW, or ZX view rotations. Y remains down; camera and piece rotations stay independent."
	if _hint_label != null:
		_hint_label.visible = false
	if _inspector_hint_panel != null:
		_update_control_hint_panel(_inspector_hint_panel, "live_4d", game_over, game_over_reason)
	if _help_label != null:
		_help_label.text = LIVE_4D_HELP_TEXT
	if _trace_integrity_label != null:
		_trace_integrity_label.text = _format_live_inspector_text(
			"Live Plain 4D",
			state_text,
			game_over_reason,
			last_command,
			str(_live_4d_basis_snapshot.get("text", "4D basis")),
			"Last rotation pending snapshot"
		)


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
	if _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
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


func _configure_live_cockpit_mode(mode: String) -> void:
	if _active_live_mode != mode and _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
	_active_live_mode = mode
	if _presentation_designer != null:
		_presentation_designer.set_runtime_context(mode)
	if _live_view_actions != null:
		_live_view_actions.visible = true
	if _camera_view_action_menu != null:
		_move_view_action_menu(_camera_box)
		_camera_view_action_menu.visible = mode != GameSetupSpecScript.MODE_2D
		_camera_view_action_menu.text = "View Actions"
		_camera_view_action_menu.tooltip_text = "Apply a stateless named view action"
	if _live_reset_view_button != null and _camera_box != null and _live_reset_view_button.get_parent() != _camera_box:
		_live_reset_view_button.reparent(_camera_box, false)
	if _basis_panel != null:
		_basis_panel.visible = mode == GameSetupSpecScript.MODE_4D
	_refresh_piece_control_strip()
	if _live_view_control_strip != null:
		var view_strip_rebuilt: bool = _live_view_control_strip.configure(
			_live_4d_basis_snapshot if mode == GameSetupSpecScript.MODE_4D else {},
			_control_frame_snapshot,
			_hud_density,
			mode,
			LiveInputContractScript,
			LiveViewControlStripScript.LAYOUT_WIDE if mode == GameSetupSpecScript.MODE_4D and not _explorer_cockpit.active else LiveViewControlStripScript.LAYOUT_GRID,
			_explorer_cockpit.active
		)
		_live_view_control_strip.set_detached_layout(_explorer_cockpit.active)
		_live_view_control_strip.set_fit_to_content(_explorer_cockpit.active)
		if view_strip_rebuilt:
			_style_applier.apply_to_tree(_live_view_control_strip, _style_manager)
		_refresh_view_disclosure()
	_update_camera_guidance(mode)
	if _inspector_hint_panel != null:
		_update_control_hint_panel(_inspector_hint_panel, mode)
	_set_live_4d_deck_active(mode in [GameSetupSpecScript.MODE_2D, GameSetupSpecScript.MODE_3D, GameSetupSpecScript.MODE_4D])
	_set_live_inspector_density(true)


func set_practice_view_basis(snapshot: Dictionary) -> void:
	if _live_4d_basis_snapshot == snapshot:
		return
	_live_4d_basis_snapshot = snapshot.duplicate(true)
	if _basis_indicator_label != null and _basis_indicator_label.text != str(snapshot.get("text", "")):
		_basis_indicator_label.text = str(snapshot.get("text", ""))
	_refresh_piece_control_strip()


func set_practice_state(dimension: int, feedback: String = "", pieces: Array = [], selected_piece: int = -1, topology: String = "bounded", board: Array = [], board_minima: Array = [], board_maxima: Array = []) -> void:
	if not _explorer_cockpit.update_panel(
		_piece_state_module, dimension, feedback, pieces, selected_piece,
		topology, board, board_minima, board_maxima, _prepare_explorer_panel
	):
		return
	var active := _explorer_cockpit.active
	_apply_cockpit_brightness()
	_apply_cockpit_padding(not _active_live_mode.is_empty())
	# The lower helper deck stays in Explorer: its piece half carries the
	# practice-specific translation, rotation, Z/X and Retry rows.
	_live_4d_piece_module.visible = true
	if active:
		_live_4d_view_module.visible = false
		_refresh_piece_control_strip()
		_live_view_control_strip.configure(_live_4d_basis_snapshot, _control_frame_snapshot, _hud_density, _active_live_mode, LiveInputContractScript, LiveViewControlStripScript.LAYOUT_GRID, true)
		_explorer_cockpit.place_view_helper(_live_view_control_strip, _live_4d_view_module)
		_style_applier.apply_to_tree(_piece_control_strip, _style_manager)
		_style_applier.apply_to_tree(_live_view_control_strip, _style_manager)
	else:
		_explorer_cockpit.place_view_helper(_live_view_control_strip, _live_4d_view_module)
	_piece_control_strip.visible = true
	_piece_preview_row.visible = not active
	_play_button.disabled = active
	_change_setup_button.disabled = active
	_new_random_game_button.visible = not active
	_restart_game_button.text = "Retry Object" if active else "Restart Game"
	if active:
		_set_onboarding_visible(false)
		_summary_label.text = "Explorer · %dD Sandbox · no gravity · Play starts a fresh game" % dimension
		_top_state_badge_label.text = "PRACTICE"
	_update_cockpit_navigation()
	if active:
		_cockpit_status.text = "Active: Explore %dD · Sandbox · No gravity" % dimension


func _prepare_explorer_panel(panel: Control) -> void:
	# New Explorer controls use the viewer's keyboard capture policy.
	_set_focus_mode_recursive(panel, Control.FOCUS_NONE)
	_style_applier.apply_to_tree(panel, _style_manager)


func _refresh_piece_control_strip() -> void:
	if _piece_control_strip == null or _active_live_mode.is_empty():
		return
	var rebuilt: bool = _piece_control_strip.configure(
		_active_live_mode,
		_live_4d_basis_snapshot if _active_live_mode == GameSetupSpecScript.MODE_4D else {},
		_control_frame_snapshot,
		_hud_density,
		LiveInputContractScript,
		_piece_legend_layout(),
		_explorer_cockpit.active
	)
	if rebuilt and is_inside_tree():
		_style_applier.apply_to_tree(_piece_control_strip, _style_manager)


func _apply_shell_minimums(live: bool, side_rail := false) -> void:
	var minimum := ReplayVisuals.supported_live_shell_minimum_size() if live else ReplayVisuals.supported_shell_minimum_size()
	custom_minimum_size = minimum
	if _viewer_screen != null:
		_viewer_screen.custom_minimum_size = minimum
	if _viewer_screen != null and _viewer_screen.get_child_count() > 0:
		var outer := _viewer_screen.get_child(0) as Control
		if outer != null:
			outer.custom_minimum_size = minimum
	if _body_container != null:
		# The 2D rail sits beside the body inside the same shell width, so the
		# body gives up the rail's share or the rail is pushed off-screen.
		var rail_share := (LiveCockpitScript.SIDE_RAIL_MIN_WIDTH + LiveCockpitScript.SIDE_RAIL_GAP) if side_rail else 0.0
		_body_container.custom_minimum_size = Vector2(
			minimum.x - (ReplayVisuals.OUTER_MARGIN * 2) - rail_share,
			(ReplayVisuals.LIVE_4D_BODY_MIN_HEIGHT if _active_live_mode == GameSetupSpecScript.MODE_4D else ReplayVisuals.LIVE_BODY_MIN_HEIGHT) if live else ReplayVisuals.BODY_MIN_HEIGHT
		)
	# These are desktop floors; a smaller window clamps them again.
	_apply_shell_extents()


# Tall boards (2D, and 3D's upright well) take the side rail. Live 4D keeps the
# deck below: its slice row is about 2.8:1, so a rail would shrink the boards,
# while a full-width deck holds the legend sections side by side. The rail
# drops VIEW: Fit View stays a header button, and mouse orbit is unlabelled
# muscle memory, so its rows would only push the key legend down.
func _uses_side_rail() -> bool:
	if not _design_affordances_enabled:
		return _cockpit_layout == "concept_b"
	return _active_live_mode in [GameSetupSpecScript.MODE_2D, GameSetupSpecScript.MODE_3D]


func _piece_legend_layout() -> String:
	if _uses_side_rail():
		return LivePieceControlStripScript.LAYOUT_RAIL
	if not _design_affordances_enabled and not _explorer_cockpit.active:
		return LivePieceControlStripScript.LAYOUT_WIDE if _compact_cockpit_legend else LivePieceControlStripScript.LAYOUT_COMPACT
	if not _design_affordances_enabled:
		return LivePieceControlStripScript.LAYOUT_WIDE
	if _active_live_mode == GameSetupSpecScript.MODE_4D:
		return LivePieceControlStripScript.LAYOUT_WIDE
	return LivePieceControlStripScript.LAYOUT_DECK


# NEXT/HOLD put their captions beside the piece name only in the game's side
# rail, with the previews paired, in a window wide enough for both. Called on
# mode entry and on every resize, so it depends on the current window alone.
func _refresh_preview_details(side_rail: bool) -> void:
	var inline_details := side_rail and not _design_affordances_enabled and _piece_preview_row.columns == 2 \
		and apparent_layout_size().x >= GraphicalLanguageConfigScript.number("cockpit.previews.inline_caption_min_width")
	_next_piece_panel.set_status_inline(inline_details)
	_hold_piece_panel.set_status_inline(inline_details)
	if inline_details != _inline_preview_details:
		_inline_preview_details = inline_details
		_style_applier.apply_to_tree(_piece_preview_row, _style_manager)


func _set_live_4d_deck_active(active: bool) -> void:
	var side_rail := active and _uses_side_rail()
	var split := active and not side_rail and (not _design_affordances_enabled or _active_live_mode == GameSetupSpecScript.MODE_4D)
	if _piece_preview_row != null:
		var stack_previews := not _compact_cockpit_legend and (split or (not _design_affordances_enabled and _active_live_mode == GameSetupSpecScript.MODE_2D))
		_piece_preview_row.columns = 1 if stack_previews else 2
		_refresh_preview_details(side_rail)
	_apply_shell_minimums(active, side_rail or split)
	if _live_4d_deck == null:
		return
	var legends := _cockpit_legends_visible()
	_live_4d_piece_module.visible = legends
	_live_4d_view_module.visible = legends and not _explorer_cockpit.active and (
		(not side_rail or not _live_cockpit.designer_panels().is_empty()) if _design_affordances_enabled
		else _active_live_mode in [GameSetupSpecScript.MODE_3D, GameSetupSpecScript.MODE_4D]
	)
	var placement := LiveCockpitScript.PLACEMENT_BELOW
	if side_rail:
		placement = LiveCockpitScript.PLACEMENT_SIDE
	elif split:
		placement = LiveCockpitScript.PLACEMENT_SPLIT
	_live_cockpit.set_deck_placement(placement, not _design_affordances_enabled)
	if active:
		_piece_control_strip.reparent(_live_4d_piece_module, false)
		var view_host := _explorer_cockpit.view_host(_live_4d_view_module)
		if _live_view_control_strip.get_parent() != view_host:
			_live_view_control_strip.reparent(view_host, false)
		if _piece_preview_row.get_parent() != _piece_state_module:
			_piece_preview_row.reparent(_piece_state_module, false)
			_piece_state_module.move_child(_piece_preview_row, 0)
		if _onboarding_panel != null and _onboarding_panel.get_parent() != _live_cockpit.header_slot:
			_onboarding_panel.reparent(_live_cockpit.header_slot, false)
		_right_scroll.visible = false
		_live_cockpit.set_control_deck_visible(true, _hud_density)
		if _cockpit_details_button.visible != uses_compact_slice_labels():
			call_deferred("_apply_responsive_layout")
		return
	if _piece_control_strip.get_parent() != _right_column:
		_piece_control_strip.reparent(_right_column, false)
	if _piece_preview_row.get_parent() != _right_column:
		_piece_preview_row.reparent(_right_column, false)
	if _live_view_control_strip.get_parent() != _right_column:
		_live_view_control_strip.reparent(_right_column, false)
	if _onboarding_panel != null and _onboarding_panel.get_parent() != _right_column:
		_onboarding_panel.reparent(_right_column, false)
	_live_cockpit.set_control_deck_visible(false, _hud_density)
	_right_scroll.visible = true


func _update_camera_guidance(mode: String) -> void:
	if _camera_guidance_flow == null:
		return
	var items: Array = [] if mode == GameSetupSpecScript.MODE_2D else LiveInputContractScript.camera_helper_items()
	var guidance_key := JSON.stringify(items)
	if _camera_guidance_flow.has_meta("guidance_key") and str(_camera_guidance_flow.get_meta("guidance_key")) == guidance_key:
		return
	_camera_guidance_flow.set_meta("guidance_key", guidance_key)
	for child in _camera_guidance_flow.get_children():
		_camera_guidance_flow.remove_child(child)
		child.queue_free()
	for item in items:
		var label := Label.new()
		label.name = "CameraGuidanceItem"
		label.text = "%s · %s" % [str(item[0]), str(item[1])]
		label.theme_type_variation = "DimLabel"
		label.add_theme_font_size_override("font_size", 11)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(112, 0)
		_camera_guidance_flow.add_child(label)
	if is_inside_tree():
		_style_applier.apply_to_tree(_camera_guidance_flow, _style_manager)


func _move_view_action_menu(parent: Control) -> void:
	if _camera_view_action_menu == null or parent == null:
		return
	if _camera_view_action_menu.get_parent() != parent:
		_camera_view_action_menu.reparent(parent, false)


func live_interaction_owns_input() -> bool:
	return (_design_laboratory != null and _design_laboratory.interaction_owns_input()) or _live_interaction_owns_input or (
		_presentation_designer != null and _presentation_designer.full_editor_visible()
	)


func presentation_designer_contains_global_point(point: Vector2) -> bool:
	return _presentation_designer != null and _presentation_designer.contains_global_point(point)


func configure_design_laboratory(callbacks: Dictionary) -> bool:
	if _design_laboratory != null:
		return true
	_design_laboratory = DesignLaboratoryPanelScript.new()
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
	_design_affordances_enabled = enabled
	if _profile_card != null:
		_profile_card.visible = not enabled
	_piece_control_strip.set_meta("shell_chrome", not enabled)
	_next_piece_panel.set_show_piece_id(enabled)
	_hold_piece_panel.set_show_piece_id(enabled)
	for control in [_design_menu_header, _design_lab_button, _designer_button]:
		if control != null:
			(control as Control).visible = enabled
	if not enabled and _presentation_designer != null and _presentation_designer.state() != "hidden":
		_presentation_designer.hide_preserving_preview()
	_configure_main_menu_focus()
	_apply_replay_demo_availability()


# Replay Demos belongs to the Designer. The game keeps Advanced / Diagnostics
# but hides the replay browser card, the Replay help card and replay copy.
func _apply_replay_demo_availability() -> void:
	var replay_demos := _design_affordances_enabled
	if _main_menu_advanced_button != null:
		_main_menu_advanced_button.tooltip_text = "Advanced / Diagnostics - %s" % (ADVANCED_MENU_DESCRIPTION_DESIGNER if replay_demos else ADVANCED_MENU_DESCRIPTION_GAME)
	if _about_label != null:
		_about_label.text = ABOUT_DEMO_TEXT if replay_demos else ABOUT_GAME_TEXT
	if _advanced_replay_button != null:
		_advanced_replay_button.visible = replay_demos
		var focus_order: Array[Control] = [_advanced_diagnostics_button, _advanced_back_button]
		if replay_demos:
			focus_order.push_front(_advanced_replay_button)
		_configure_linear_focus(focus_order)
		_screen_focus_targets[SCREEN_ADVANCED] = focus_order[0]
	_apply_controls_help_scope(_controls_help_scope)


func design_affordances_enabled() -> bool:
	return _design_affordances_enabled


func _configure_main_menu_focus() -> void:
	var focus_order: Array[Control] = []
	for control in _main_menu_focus_order:
		if control != null and control.visible:
			focus_order.append(control)
	_configure_linear_focus(focus_order)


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


# Handheld adaptation is expressed only as outer margin. The cockpit hierarchy
# is identical on every platform, so a tablet never gains its own layout.
func _uses_stacked_footer() -> bool:
	return _cockpit_nav != null and _cockpit_nav.visible and _cockpit_layout == "concept_a" and not _explorer_cockpit.active and _active_live_mode in ["live_3d", "live_4d"]


# Every Concept A Play dimension shares one shell margin, so switching
# dimension never moves the navigation bar.
func _uses_compact_play_shell() -> bool:
	return _cockpit_nav != null and _cockpit_nav.visible and _cockpit_layout == "concept_a" and not _explorer_cockpit.active and not _active_live_mode.is_empty()


func _apply_safe_area_insets() -> void:
	if _shell_root_margin == null:
		return
	var compact_play := _current_screen == SCREEN_VIEWER and _uses_compact_play_shell()
	var insets := ShellViewportLayout.local_insets(safe_area_insets(), _ui_scale_factor)
	# Margins are in this HUD's local units, which the UI scale magnifies.
	for side in ["left", "top", "right", "bottom"]:
		var margin := ShellDesignTokensScript.SPACE_1 if compact_play and side in ["top", "bottom"] else ReplayVisuals.OUTER_MARGIN
		_shell_root_margin.add_theme_constant_override(
			"margin_%s" % side,
			margin + int(ceilf(float(insets.get(side, 0))))
		)


# Safe-area insets in canvas units, the space layout runs in.
func safe_area_insets() -> Dictionary:
	return SafeAreaInsetsScript.current_in_canvas(get_viewport_rect().size)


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
	_presentation_designer = PresentationDesignerScript.new()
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
		_live_cockpit.set_designer_layout_enabled(_state == PresentationDesignerScript.STATE_FULL and _design_affordances_enabled, _game_area)
		if _state == PresentationDesignerScript.STATE_FULL:
			var current_preview: bool = _presentation_designer.comparison.shown() == PresentationDesignerScript.CURRENT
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
	if _presentation_designer.state() == PresentationDesignerScript.STATE_COMPACT:
		var preferred := Rect2(local_rect.position + Vector2(inset, inset), Vector2(ShellDesignTokensScript.DESIGNER_PREFERRED_WIDTH, _presentation_designer.get_combined_minimum_size().y))
		var fitted := ResponsivePanelPolicy.fit_rect(preferred, usable)
		_presentation_designer.position = fitted.position
		_presentation_designer.size = fitted.size
	else:
		var preferred := Rect2(local_rect.position + Vector2(inset, inset), Vector2(ShellDesignTokensScript.DESIGNER_PREFERRED_WIDTH, usable.size.y))
		var fitted := ResponsivePanelPolicy.fit_rect(preferred, usable)
		_presentation_designer.position = fitted.position
		_presentation_designer.size = fitted.size


func _usable_overlay_rect(inset: float) -> Rect2:
	# Overlays use the shell's usable client area independently of board sizing.
	return ShellViewportLayout.usable_rect(get_viewport_rect().size, safe_area_insets(), _ui_scale_factor, inset)


func _layout_design_laboratory() -> void:
	if _design_laboratory == null:
		return
	var usable := _usable_overlay_rect(float(ShellDesignTokensScript.COMPACT_PADDING))
	var fitted := ResponsivePanelPolicy.fit_rect(Rect2(usable.position, Vector2(ShellDesignTokensScript.LABORATORY_PREFERRED_WIDTH, usable.size.y)), usable)
	_design_laboratory.position = fitted.position
	_design_laboratory.size = fitted.size


func set_display_mode(mode: String) -> void:
	_applied_presentation_style_key = ""
	_current_display_mode = ReplayVisuals.normalize_display_mode(mode)
	_style_manager.set_theme(_current_display_mode)
	theme = ReplayVisuals.build_theme(_current_display_mode)
	theme.default_base_scale = _ui_scale_factor
	if _authority_label != null:
		_authority_label.text = ReplayVisuals.authority_label(_current_display_mode)
	if _replay_note != null:
		_replay_note.text = "Replay shell only. Luminous is the product display default; Godot does not implement gameplay."
	if _settings_panel != null:
		_settings_panel.set_display_mode(_current_display_mode)
	if _settings_screen_panel != null:
		_settings_screen_panel.set_display_mode(_current_display_mode)
	_apply_shell_style()


func show_screen(screen_name: String) -> void:
	var viewport := get_viewport()
	var previous_screen := _screens.get(_current_screen) as Control
	var focus_owner := viewport.gui_get_focus_owner() if viewport != null else null
	if (
		focus_owner is Control
		and previous_screen != null
		and previous_screen.is_ancestor_of(focus_owner)
		and (focus_owner as Control).is_visible_in_tree()
	):
		_screen_last_focus[_current_screen] = focus_owner
	_current_screen = screen_name if _screens.has(screen_name) else SCREEN_MAIN_MENU
	if _current_screen == SCREEN_CONTROLS:
		_apply_controls_help_scope(_controls_help_scope_next)
	_controls_help_scope_next = ""
	_apply_safe_area_insets()
	for key in _screens.keys():
		var screen := _screens.get(key) as Control
		if screen != null:
			screen.visible = key == _current_screen
	if _current_screen != SCREEN_VIEWER and _presentation_designer != null:
		_presentation_designer.hide_preserving_preview()
	if _current_screen != SCREEN_VIEWER and _design_laboratory != null:
		_design_laboratory.close()
	_apply_responsive_layout()
	call_deferred("_log_geometry_diagnostics", "screen:%s" % _current_screen)
	call_deferred("_focus_current_screen")


func handle_main_menu_shortcut(event: InputEvent) -> bool:
	if _current_screen != SCREEN_MAIN_MENU or not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	if not key_event.is_pressed() or key_event.echo or key_event.alt_pressed or key_event.ctrl_pressed or key_event.meta_pressed:
		return false
	match key_event.keycode:
		KEY_P:
			if _design_affordances_enabled or profile_dialog == null: return false
			profile_dialog.open()
		KEY_E:
			practice_requested.emit("dimension_4")
		KEY_2:
			start_current_validated_setup(GameSetupSpecScript.MODE_2D)
		KEY_3:
			start_current_validated_setup(GameSetupSpecScript.MODE_3D)
		KEY_4:
			start_current_validated_setup(GameSetupSpecScript.MODE_4D)
		KEY_C:
			open_game_setup(_game_setup_model.current_mode)
		KEY_L:
			if not _design_affordances_enabled:
				return false
			design_laboratory_requested.emit()
		KEY_H:
			show_screen(SCREEN_CONTROLS)
		KEY_A:
			show_screen(SCREEN_ABOUT)
		KEY_S:
			show_screen(SCREEN_SETTINGS)
		KEY_D:
			show_screen(SCREEN_ADVANCED)
		KEY_ESCAPE:
			_emit_quit_requested()
		_:
			return false
	return true


func open_game_setup(mode: String) -> void:
	if not _game_setup_model.set_mode(mode):
		return
	if _game_setup_panel != null:
		_game_setup_panel.configure(_game_setup_model)
		_screen_focus_targets[SCREEN_GAME_SETUP] = _game_setup_panel.first_focus_control()
		_apply_shell_style()
	show_screen(SCREEN_GAME_SETUP)


func _focus_current_screen() -> void:
	var screen_node := _screens.get(_current_screen) as Control
	var viewport := get_viewport()
	var current_owner := viewport.gui_get_focus_owner() if viewport != null else null
	if screen_node != null and current_owner != null and screen_node.is_ancestor_of(current_owner) and _valid_focus_target(current_owner):
		# A restyle or rescale re-runs this on the same screen (every Settings
		# change re-applies the profile). The player's control keeps focus and
		# stays in view; jumping to the screen's default target scrolled the
		# list away from the option just changed.
		var owner_scroll := _menu_scroll_for_current_screen()
		if owner_scroll != null:
			call_deferred("_ensure_menu_focus_visible", owner_scroll)
		return
	var target = _screen_last_focus.get(_current_screen)
	if not _valid_focus_target(target):
		target = _screen_focus_targets.get(_current_screen)
	if not (target is Control):
		var screen := _screens.get(_current_screen) as Control
		var buttons := screen.find_children("*", "Button", true, false) if screen != null else []
		target = buttons[0] if not buttons.is_empty() else null
	if _valid_focus_target(target):
		(target as Control).grab_focus()
		var scroll := _menu_scroll_for_current_screen()
		if scroll != null:
			call_deferred("_ensure_menu_focus_visible", scroll)


func _menu_scroll_for_current_screen() -> ScrollContainer:
	if _current_screen == SCREEN_MAIN_MENU:
		return _main_menu_scroll
	if _current_screen == SCREEN_ADVANCED:
		return find_child("AdvancedMenuScroll", true, false) as ScrollContainer
	return null


func _ensure_menu_focus_visible(scroll: ScrollContainer) -> void:
	# follow_focus runs when focus changes, which can precede container sorting
	# at startup. Reconcile only on layout/focus changes, so wheel scrolling stays
	# under the player's control. The first action also keeps the title in view.
	var owner := get_viewport().gui_get_focus_owner()
	if owner == null or not scroll.is_visible_in_tree() or not scroll.is_ancestor_of(owner):
		return
	if owner == _screen_focus_targets.get(_current_screen):
		scroll.scroll_vertical = 0
	else:
		scroll.ensure_control_visible(owner)


func _valid_focus_target(target) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if not (
		target is Control
		and (target as Control).is_visible_in_tree()
		and (target as Control).focus_mode != Control.FOCUS_NONE
	):
		return false
	return not (target is BaseButton and (target as BaseButton).disabled)


func set_world_root(world_root: Node3D) -> void:
	if _game_viewport == null or world_root == null:
		return
	if world_root.get_parent() != _game_viewport:
		_game_viewport.add_child(world_root)
	call_deferred("_log_geometry_diagnostics", "world-installed")


func game_viewport() -> SubViewport:
	return _game_viewport


func _publish_game_viewport_geometry() -> void:
	game_viewport_geometry_changed.emit(board_viewport_size())


func board_viewport_size() -> Vector2:
	# Logical allocation remains independent of render pixel density.
	if _game_viewport_container == null or _game_viewport == null or not _game_viewport_container.is_visible_in_tree():
		return Vector2.ZERO
	return _game_viewport_container.size


func layout_contract_snapshot() -> Dictionary:
	var root_rect := Rect2(global_position, size)
	var left_rect := _control_rect(_left_panel)
	var body_rect := _control_rect(_body_container)
	var game_rect := _control_rect(_game_area)
	var viewport_rect := _control_rect(_game_viewport_container)
	var inspector_rect := _control_rect(_right_scroll)
	var settings_rect := _control_rect(_settings_panel)
	var bottom_rect := _control_rect(_bottom_panel)
	var cockpit_deck_rect := _control_rect(_live_4d_deck)
	return {
		"root": root_rect,
		"left_panel": left_rect,
		"left_panel_visible": _left_panel.visible if _left_panel != null else false,
		"left_panel_text": _collect_label_text(_left_panel),
		"body": body_rect,
		"game_area": game_rect,
		"game_viewport": viewport_rect,
		"right_inspector": inspector_rect,
		"settings_panel": settings_rect,
		"bottom_bar": bottom_rect,
		"live_4d_deck": cockpit_deck_rect,
		"live_4d_deck_visible": _live_4d_deck.visible if _live_4d_deck != null else false,
		"live_cockpit": _live_cockpit.deterministic_snapshot() if _live_cockpit != null else {},
		"piece_module_rect": _control_rect(_live_4d_piece_module),
		"view_module_rect": _control_rect(_live_4d_view_module),
		"piece_state_module_rect": _control_rect(_piece_state_module),
		"view_control_strip": _live_view_control_strip.deterministic_snapshot() if _live_view_control_strip != null else {},
		"current_screen": _current_screen,
		"bottom_bar_visible": _bottom_panel.visible if _bottom_panel != null else false,
		"viewport_hints_visible": _mode_hint_strip.visible if _mode_hint_strip != null else false,
		"bottom_hints_visible": _hint_label.visible if _hint_label != null else false,
		"viewport_size": get_viewport_rect().size,
		"supported_minimum_size": ReplayVisuals.supported_shell_minimum_size(),
		"world_parent": _game_viewport.get_node_or_null("WorldRoot") if _game_viewport != null else null,
		"bundle_status_text": _bundle_status_label.text if _bundle_status_label != null else "",
		"top_summary_text": _summary_label.text if _summary_label != null else "",
		"top_summary_title": _summary_title.text if _summary_title != null else "",
		"bundle_detail_text": _bundle_detail_label.text if _bundle_detail_label != null else "",
		"camera_status_text": _camera_status_label.text if _camera_status_label != null else "",
		"top_detail_text": _hash_label.text if _hash_label != null and _hash_label.visible else "",
		"viewport_detail_text": _viewport_hint.text if _viewport_hint != null and _viewport_hint.visible else "",
		"viewport_hint_text": _collect_label_text(_mode_hint_strip),
		"bottom_hint_text": _collect_label_text(_hint_label),
		"inspector_hint_text": _collect_label_text(_inspector_hint_panel),
		"onboarding": _onboarding_model.snapshot(),
		"onboarding_panel": _onboarding_panel.deterministic_snapshot() if _onboarding_panel != null else {},
		"next_piece_panel": _next_piece_panel.deterministic_snapshot() if _next_piece_panel != null else {},
		"hold_piece_panel": _hold_piece_panel.deterministic_snapshot() if _hold_piece_panel != null else {},
		"piece_preview_row_rect": _control_rect(_piece_preview_row),
		"piece_preview_row_visible": _piece_preview_row.visible if _piece_preview_row != null else false,
		"piece_control_strip": _piece_control_strip.deterministic_snapshot() if _piece_control_strip != null else {},
		"piece_control_strip_rect": _control_rect(_piece_control_strip),
		"camera_guidance_rect": _control_rect(_camera_panel),
		"basis": _live_4d_basis_snapshot.duplicate(true),
		"basis_indicator_text": _basis_indicator_label.text if _basis_indicator_label != null else "",
		"basis_panel_visible": _basis_panel.visible if _basis_panel != null else false,
		"top_bundle_panel_visible": _top_status_panel.visible if _top_status_panel != null else false,
		"top_authority_panel_visible": _authority_panel.visible if _authority_panel != null else false,
		"live_view_actions_visible": _live_view_actions.visible if _live_view_actions != null else false,
		"live_fit_view_button_visible": _live_fit_view_button.visible if _live_fit_view_button != null else false,
		"live_fit_view_button_rect": _control_rect(_live_fit_view_button),
		"live_reset_view_button_visible": _live_reset_view_button.visible if _live_reset_view_button != null else false,
		"live_reset_view_button_rect": _control_rect(_live_reset_view_button),
		"live_view_actions_rect": _control_rect(_live_view_actions),
		"quick_settings_button_rect": _control_rect(_quick_settings_button),
		"grid_toggle_button_rect": _control_rect(_grid_toggle_button),
		"cells_opacity_button_rect": _control_rect(_cells_opacity_button),
		"designer_button_rect": _control_rect(_designer_button),
		"top_summary_panel_rect": _control_rect(_summary_label.get_parent().get_parent() if _summary_label != null else null),
		"view_action_menu_visible": _camera_view_action_menu.visible if _camera_view_action_menu != null else false,
		"view_action_menu_text": _camera_view_action_menu.text if _camera_view_action_menu != null else "",
		"view_action_menu_parent": str(_camera_view_action_menu.get_parent().name) if _camera_view_action_menu != null and _camera_view_action_menu.get_parent() != null else "",
		"camera_panel_visible": _camera_panel.visible if _camera_panel != null else false,
		"camera_status_visible": _camera_status_label.visible if _camera_status_label != null else false,
		"integrity_panel_visible": _integrity_panel.visible if _integrity_panel != null else false,
		"bundle_detail_panel_visible": _bundle_detail_panel.visible if _bundle_detail_panel != null else false,
		"controls_panel_visible": _inspector_hint_panel.visible if _inspector_hint_panel != null else false,
		"live_interaction_owns_input": live_interaction_owns_input(),
		"presentation_designer": _presentation_designer.deterministic_snapshot() if _presentation_designer != null else {},
		"design_laboratory": design_laboratory_snapshot(),
		"focused_control": get_viewport().gui_get_focus_owner().name if get_viewport() != null and get_viewport().gui_get_focus_owner() != null else "",
		"main_menu_scroll": _scroll_contract(_main_menu_scroll),
		"controls_scroll": _scroll_contract(_controls_scroll),
		"about_scroll": _scroll_contract(_about_scroll),
		"right_inspector_order": _visible_direct_child_names(_right_column),
		"top_status_badge_text": _top_state_badge_label.text if _top_state_badge_label != null else "",
		"top_status_badge_color": _top_state_badge_label.get_theme_color("font_color") if _top_state_badge_label != null else Color.TRANSPARENT,
		"top_status_badge_border_color": _label_style_border_color(_top_state_badge_label),
		"restart_game_button_visible": _restart_game_button.visible if _restart_game_button != null else false,
		"restart_game_button_text": _restart_game_button.text if _restart_game_button != null else "",
		"restart_game_button_rect": _control_rect(_restart_game_button),
		"new_random_game_button_visible": _new_random_game_button.visible if _new_random_game_button != null else false,
		"new_random_game_button_rect": _control_rect(_new_random_game_button),
		"change_setup_button_visible": _change_setup_button.visible if _change_setup_button != null else false,
		"change_setup_button_rect": _control_rect(_change_setup_button),
		"authority_text": _authority_label.text if _authority_label != null else "",
		"inspector_status_text": _trace_integrity_label.text if _trace_integrity_label != null else "",
		"main_menu_text": _collect_label_text(_main_menu_screen),
		"advanced_text": _collect_label_text(_advanced_screen),
		"about_text": _collect_label_text(_about_screen),
		"style_theme_id": _style_manager.get_theme_id(),
		"background_color": _style_manager.get_color(ShellStyleRolesScript.BACKGROUND_PRIMARY),
		"board_background_color": _style_manager.get_color(ShellStyleRolesScript.BACKGROUND_BOARD),
		"hint_color": _style_manager.get_color(ShellStyleRolesScript.LABEL_HINT),
		"game_area_panel_color": _panel_style_color(_game_area),
		"game_area_border_color": _panel_style_border_color(_game_area),
		"bottom_bar_border_color": _panel_style_border_color(_bottom_panel),
	}


func style_manager():
	return _style_manager


func show_replay_viewer() -> void:
	show_screen(SCREEN_VIEWER)


func current_screen() -> String:
	return _current_screen


func capture_layout_observation() -> Dictionary:
	var viewport := game_viewport()
	return {
		"ready": viewport != null and viewport.size.x > 0 and viewport.size.y > 0 and (_live_cockpit == null or _live_cockpit.fit_settled()),
		"screen": _current_screen,
		"canvas": get_viewport_rect(),
		"ui_scale": _ui_scale_factor,
		"safe_area": safe_area_insets(),
		"surface": game_viewport_global_rect(),
		"render_size": viewport.size if viewport != null else Vector2i.ZERO,
		"generation": _live_cockpit.layout_generation() if _live_cockpit != null else 0,
		"cockpit": _live_cockpit.deterministic_snapshot() if _live_cockpit != null else {},
	}


func install_p4_slice_inspector(inspector: Control, renderer: TraceSceneRenderer, camera: Camera3D) -> void:
	inspector.attach(_game_viewport_container, renderer, camera)


func game_viewport_render_delta(root_delta: Vector2) -> Vector2:
	if _game_viewport_container == null:
		return Vector2.ZERO
	return _game_viewport_container.root_delta_to_render(root_delta)


func game_viewport_global_rect() -> Rect2:
	if (
		_current_screen != SCREEN_VIEWER
		or _game_viewport_container == null
		or not _game_viewport_container.is_inside_tree()
		or not _game_viewport_container.is_visible_in_tree()
	):
		return Rect2()
	return _game_viewport_container.get_global_rect()


func set_live_keyboard_capture(enabled: bool) -> void:
	_set_focus_mode_recursive(_viewer_screen, Control.FOCUS_NONE if enabled else Control.FOCUS_ALL)
	# The compact disclosure is the only keyboard route to the full details
	# while gameplay owns the other cockpit controls.
	if _cockpit_details_button != null:
		_cockpit_details_button.focus_mode = Control.FOCUS_ALL
	var viewport := get_viewport()
	if enabled and viewport != null:
		var focus_owner := viewport.gui_get_focus_owner()
		if focus_owner != null and _viewer_screen != null and _viewer_screen.is_ancestor_of(focus_owner):
			focus_owner.release_focus()


func apply_shell_settings() -> void:
	if _settings_panel == null:
		_shell_settings_applied = true
		return
	_applying_initial_settings = true
	_settings_panel.apply_initial_settings()
	_apply_cockpit_layout(str(_settings_store.value("display.cockpit_layout")))
	_applying_initial_settings = false
	_shell_settings_applied = true
	presentation_profile_changed.emit(_profile_from_store())


func windowed_size_persistence_ready() -> bool:
	return _shell_settings_applied


func presentation_profile():
	if _active_presentation_profile != null:
		return _active_presentation_profile.detached_copy()
	return _profile_from_store()


func _profile_from_store():
	return PresentationProfileScript.from_store(_settings_registry, _settings_store)


func design_geometry_will_change(profile) -> bool:
	return (
		not _live_cockpit.designer_panels().is_empty()
		and _live_cockpit.designer_geometry_snapshot() != profile.design_state().get("panel_rects", {})
	)


func apply_presentation_profile(profile, restore_geometry: bool = false) -> bool:
	if profile == null or not profile.has_method("contract_conforms") or not profile.contract_conforms():
		return false
	_active_presentation_profile = profile.detached_copy()
	if restore_geometry:
		_live_cockpit.restore_designer_geometry(profile.design_state().get("panel_rects", {}))
	_accessibility_policy.configure(
		bool(profile.value("accessibility.high_contrast")),
		bool(profile.value("accessibility.reduced_motion")),
		bool(profile.value("accessibility.show_help_hints"))
	)
	_keyboard_hints_visible = _accessibility_policy.should_show_help_hints()
	_camera_sensitivity_factor = ShellPresentationPreferencesScript.camera_sensitivity_factor(
		str(profile.value("camera.sensitivity"))
	)
	_camera_invert_y = bool(profile.value("camera.invert_y"))
	_grid_mode = GridDisplayMode.from_value(profile.value("display.grid_mode"))
	# Restyling the whole shell costs hundreds of milliseconds, and every
	# Settings slider tick arrives here. Only the theme, UI scale and contrast
	# change the shell's styling, so skip the restyle when none of them moved.
	var style_key := "%s|%s|%s" % [
		ReplayVisuals.normalize_display_mode(str(profile.value("theme.name"))),
		str(profile.value("display.ui_scale")),
		_accessibility_policy.is_high_contrast_enabled(),
	]
	var restyle := style_key != _applied_presentation_style_key
	if restyle:
		set_display_mode(str(profile.value("theme.name")))
		_apply_ui_scale(str(profile.value("display.ui_scale")))
	_apply_hud_density(str(profile.value("display.hud_density")))
	_style_manager.set_high_contrast_enabled(_accessibility_policy.is_high_contrast_enabled())
	_apply_cockpit_brightness()
	if restyle:
		_apply_shell_style()
		_applied_presentation_style_key = style_key
	_set_keyboard_hints_visible(_keyboard_hints_visible)
	_set_onboarding_visible(bool(profile.value("interface.show_onboarding")))
	_set_layout_bounds_visible(bool(profile.value("diagnostics.show_layout_bounds")))
	_update_live_view_action_labels()
	return true


func presentation_preferences_snapshot() -> Dictionary:
	return {
		"window_mode": str(_settings_store.value("display.window_mode")),
		"windowed_size": _settings_store.value("display.windowed_size"),
		"ui_scale_factor": _ui_scale_factor,
		"hud_density": _hud_density,
		"camera_sensitivity_factor": _camera_sensitivity_factor,
		"camera_invert_y": _camera_invert_y,
		"accessibility": _accessibility_policy.deterministic_snapshot(),
	}


func _wire_settings_panel(panel: SettingsPanel) -> void:
	panel.setting_changed.connect(func(setting_id: String, value) -> void:
		_sync_setting_controls(panel, setting_id)
		if setting_id == "display.cockpit_layout":
			_apply_cockpit_layout(str(value))
			return
		if not _applying_initial_settings:
			_emit_runtime_parameter_change(setting_id, value)
	)
	panel.playback_speed_changed.connect(func(value: float) -> void:
		playback_speed_changed.emit(value)
	)
	panel.replay_loop_changed.connect(func(enabled: bool) -> void:
		replay_loop_changed.emit(enabled)
	)
	panel.display_w_labels_changed.connect(func(visible: bool) -> void:
		display_w_labels_changed.emit(visible)
	)
	panel.projection_strength_changed.connect(func(value: float) -> void:
		projection_strength_changed.emit(value)
	)
	panel.window_mode_changed.connect(_apply_window_mode)
	panel.windowed_size_changed.connect(func(_size_value: Array) -> void:
		if str(_settings_store.value("display.window_mode")) == ShellPresentationPreferencesScript.WINDOWED:
			_restore_windowed_size()
	)
	panel.ui_scale_changed.connect(_apply_ui_scale)
	panel.hud_density_changed.connect(_apply_hud_density)
	panel.board_detail_changed.connect(func(detail: String) -> void:
		board_detail_changed.emit(detail)
	)
	panel.ghost_visibility_changed.connect(func(visible: bool) -> void:
		ghost_visibility_changed.emit(visible)
	)
	panel.locked_cell_opacity_changed.connect(func(opacity: float) -> void:
		locked_cell_opacity_changed.emit(opacity)
	)
	panel.high_contrast_changed.connect(func(_enabled: bool) -> void:
		_apply_accessibility_settings()
	)
	panel.reduced_motion_changed.connect(func(_enabled: bool) -> void:
		_apply_accessibility_settings()
	)
	panel.help_hints_visibility_changed.connect(func(_visible: bool) -> void:
		_apply_accessibility_settings()
	)
	panel.camera_sensitivity_changed.connect(func(sensitivity: String) -> void:
		_camera_sensitivity_factor = ShellPresentationPreferencesScript.camera_sensitivity_factor(sensitivity)
		_emit_camera_preferences()
	)
	panel.camera_invert_y_changed.connect(func(inverted: bool) -> void:
		_camera_invert_y = inverted
		_emit_camera_preferences()
	)
	panel.display_mode_changed.connect(func(mode: String) -> void:
		display_mode_changed.emit(mode)
	)
	panel.layout_bounds_visibility_changed.connect(func(visible: bool) -> void:
		_set_layout_bounds_visible(visible)
	)
	panel.onboarding_visibility_changed.connect(func(visible: bool) -> void:
		_set_onboarding_visible(visible)
	)
	panel.settings_reset.connect(func() -> void:
		_sync_all_setting_controls(panel)
		_apply_cockpit_layout(str(_settings_store.value("display.cockpit_layout")))
		presentation_profile_changed.emit(_profile_from_store())
	)


func _sync_setting_controls(source: SettingsPanel, setting_id: String) -> void:
	for panel in [_settings_panel, _settings_screen_panel]:
		if panel != null and panel != source:
			panel.refresh_setting_value(setting_id)


func _sync_all_setting_controls(source: SettingsPanel = null) -> void:
	for panel in [_settings_panel, _settings_screen_panel]:
		if panel != null and panel != source:
			panel.refresh_all_controls()


func _set_persistent_setting(setting_id: String, value) -> void:
	var changed: bool = _settings_store != null and _settings_store.set_value(setting_id, value)
	if changed:
		_sync_all_setting_controls()
	if setting_id.begins_with("audio."):
		if changed:
			_active_presentation_profile = _active_presentation_profile.with_overrides(audio_profile_values()) if _active_presentation_profile != null else _profile_from_store()
			audio_settings_changed.emit(audio_preferences())
		return
	if setting_id == "interface.show_onboarding":
		_set_onboarding_visible(bool(_settings_store.value(setting_id)))
	if changed or presentation_profile().value(setting_id) != value:
		_emit_runtime_parameter_change(setting_id, value)


func audio_preferences() -> Dictionary:
	if _settings_store == null: return {}
	return {"master_volume": _settings_store.value("audio.master_volume"),
		"sfx_volume": _settings_store.value("audio.sfx_volume"),
		"mute": _settings_store.value("audio.mute")}


func audio_profile_values() -> Dictionary:
	var values: Dictionary = {}
	for key in audio_preferences():
		values["audio." + key] = audio_preferences()[key]
	return values


func _emit_runtime_parameter_change(setting_id: String, value) -> void:
	if _presentation_designer != null and _presentation_designer.working_profile() != null:
		_presentation_designer.synchronize_runtime_parameter(setting_id, value)
	else:
		presentation_profile_changed.emit(presentation_profile().with_overrides({setting_id: value}))


func set_waiting_to_start(waiting: bool) -> void:
	if _waiting_to_start == waiting:
		return
	_waiting_to_start = waiting
	_restart_game_button.set_meta("semantic_role", "action_button" if waiting else "")
	_style_applier.apply_to_tree(_restart_game_button, _style_manager)


func _update_live_status_strip(mode_label: String, state_label: String, reason: String, mode: String) -> void:
	if _bundle_status_label != null:
		_bundle_status_label.text = "TET4D"
	if _summary_label != null:
		var state_part := "GAME OVER · %s" % _game_over_reason_label(reason) if state_label == "Game Over" else state_label.to_upper()
		_summary_label.text = "%s | %s" % [mode_label, state_part]
	if _authority_label != null:
		_authority_label.text = "%s | C++ PlainNDSession | Godot shell" % mode_label
	_live_game_over_reason = reason
	_apply_live_state_badge(state_label, reason)
	if _restart_game_button != null:
		_restart_game_button.visible = not _active_live_mode.is_empty()
		_restart_game_button.text = "Play Again" if state_label == "Game Over" else "Restart Game"
		_restart_game_button.tooltip_text = "Start the same setup again immediately" if state_label == "Game Over" else "Restart the current game with the same setup"
		if _waiting_to_start:
			_restart_game_button.text = "Start · Enter"
			_restart_game_button.tooltip_text = "Start the game"


# Pause flags come from the app; the guide is HUD-owned and suspends elapsed
# time (onboarding_suspends_live_gameplay), so "Running" must exclude it too.
func _live_state_label(game_over: bool, paused: bool) -> String:
	if _waiting_to_start:
		return "Ready"
	if game_over:
		return "Game Over"
	if paused:
		return "Paused"
	if onboarding_suspends_live_gameplay():
		return "Guide"
	return "Running"


func _apply_live_state_badge(state_label: String, reason: String) -> void:
	_update_game_over_banner(state_label, reason)
	if _top_state_badge_label == null:
		return
	_top_state_badge_label.text = _status_badge_text(state_label, reason)
	match state_label:
		"Game Over":
			_top_state_badge_label.theme_type_variation = "StatusGameOverLabel"
		"Paused", "Guide":
			_top_state_badge_label.theme_type_variation = "StatusPausedLabel"
		_:
			_top_state_badge_label.theme_type_variation = "StatusAccentLabel"
	_style_applier.apply_to_tree(_top_state_badge_label, _style_manager)


func _update_game_over_banner(state_label: String, reason: String) -> void:
	if _game_over_banner == null:
		return
	if state_label != "Game Over" or _active_live_mode.is_empty():
		_game_over_banner.hide_banner()
		return
	var reset_action := "live_reset"
	if _active_live_mode == GameSetupSpecScript.MODE_3D:
		reset_action = "live_3d_reset"
	elif _active_live_mode == GameSetupSpecScript.MODE_4D:
		reset_action = "live_4d_reset"
	_game_over_banner.show_game_over(
		_game_over_summary(_last_live_summary_snapshot),
		"%s or Play Again starts a new game" % LiveInputContractScript.display_key(reset_action))


func _game_over_summary(snapshot: Dictionary) -> String:
	return "Score %d · %s %d" % [int(snapshot.get("score", 0)), _clear_name(int(snapshot.get("dimension", 2))), int(snapshot.get("lines", 0))]


# What a completed layer is called in each mode; shared by the cockpit stat and the banner.
static func _clear_name(dimension: int) -> String:
	return {2: "Lines", 3: "Planes", 4: "Hyperplanes"}.get(dimension, "Clears")


# Showing or hiding the guide changes whether gravity advances without any
# native command, so no snapshot arrives to repaint the status. Re-derive it
# from the flags already held for the active mode.
func _refresh_live_state_display() -> void:
	if _active_live_mode.is_empty():
		return
	var game_over := _live_2d_game_over
	var paused := _live_2d_paused
	if _active_live_mode == GameSetupSpecScript.MODE_3D:
		game_over = _live_3d_game_over
		paused = _live_3d_paused
	elif _active_live_mode == GameSetupSpecScript.MODE_4D:
		game_over = _live_4d_game_over
		paused = _live_4d_paused
	_apply_live_state_badge(_live_state_label(game_over, paused), _live_game_over_reason)
	if not _last_live_summary_snapshot.is_empty():
		_update_live_gameplay_summary(_last_live_summary_snapshot, _last_live_mode_label, paused)


func _update_live_gameplay_summary(snapshot: Dictionary, mode_label: String, paused: bool) -> void:
	if _cockpit_footer.visible and not _explorer_cockpit.active:
		var dimension := int(snapshot.get("dimension", 2))
		var clear_name: String = _clear_name(dimension)
		var state := _live_state_label(bool(snapshot.get("game_over", false)), paused)
		_cockpit_status.text = "Active: Play %dD · %s · Objective: Clear %s" % [dimension, state, clear_name.to_lower()]
		_cockpit_stat_labels[0].text = str(int(snapshot.get("score", 0)))
		_cockpit_clears_title.text = clear_name
		_cockpit_stat_labels[1].text = str(int(snapshot.get("lines", 0)))
		_cockpit_stat_labels[2].text = str(int(snapshot.get("speed_level", snapshot.get("initial_speed_level", 1))))
		_cockpit_mode_title.text = "%dD · %s" % [dimension, GameSetupSpecScript.format_shape(snapshot.get("board_shape", []))]
	_last_live_summary_snapshot = snapshot
	_last_live_mode_label = mode_label
	# The status strip shows the banner before this summary lands; keep its
	# score on the snapshot that ended the game.
	if _game_over_banner != null and _game_over_banner.visible:
		_game_over_banner.set_summary(_game_over_summary(snapshot))
	if _summary_label != null:
		if _waiting_to_start:
			_summary_label.text = "Play · %dD" % int(snapshot.get("dimension", 2))
			return
		_summary_label.text = live_gameplay_summary_text(
			snapshot,
			mode_label,
			_live_4d_basis_snapshot,
			_hud_density == "detailed",
			paused,
			onboarding_suspends_live_gameplay()
		)


# The primary line carries only player state (R3.2): mode, score, clears,
# speed, and play state. Piece identifiers and setup detail are opt-in through
# the detailed HUD density; raw command names are never echoed.
static func live_gameplay_summary_text(
	snapshot: Dictionary,
	mode_label: String,
	basis_snapshot: Dictionary = {},
	detailed: bool = false,
	paused: bool = false,
	guide_open: bool = false
) -> String:
	var current_piece := str(snapshot.get("current_piece", "-")).strip_edges()
	var shape: Array = snapshot.get("board_shape", [])
	var board_text := GameSetupSpecScript.format_shape(shape)
	var dimension := int(snapshot.get("dimension", 2))
	var setup_mode := GameSetupSpecScript.MODE_2D if dimension == 2 else (GameSetupSpecScript.MODE_3D if dimension == 3 else GameSetupSpecScript.MODE_4D)
	var piece_text := GameSetupSpecScript.piece_set_label(setup_mode, str(snapshot.get("piece_set_id", "")))
	var speed_text := "Speed %d" % int(snapshot.get("speed_level", snapshot.get("initial_speed_level", 1)))
	var seed_text := "Seed %d" % int(snapshot.get("effective_seed", 0))
	var layer_text := ""
	if int(snapshot.get("dimension", 0)) == 4:
		var active_layers: Array = basis_snapshot.get("active_layers", [])
		if active_layers.is_empty():
			for cell in snapshot.get("active_cells", []):
				var position: Array = cell.get("position", [])
				if position.size() > 3 and not active_layers.has(int(position[3])):
					active_layers.append(int(position[3]))
			active_layers.sort()
		var active_labels := []
		for layer in active_layers:
			active_labels.append(str(int(layer) + 1))
		layer_text = " | Slices %s · %d | Active %s" % [
			str(basis_snapshot.get("slice_axis", "+W")),
			int(basis_snapshot.get("layer_count", snapshot.get("w_slice_count", shape[3] if shape.size() > 3 else 1))),
			",".join(active_labels),
		]
	var primary := "%s | SCORE %d | CLEARS %d | %s | %s" % [
		mode_label,
		int(snapshot.get("score", 0)),
		int(snapshot.get("lines", 0)),
		speed_text,
		_live_feedback_short(snapshot, paused, guide_open),
	]
	if not detailed:
		return primary
	return "%s | Active %s | Board %s%s | %s | %s" % [
		primary,
		current_piece if not current_piece.is_empty() else "-",
		board_text,
		layer_text,
		piece_text,
		seed_text,
	]


static func live_command_feedback_text(snapshot: Dictionary, paused: bool = false) -> String:
	if bool(snapshot.get("game_over", false)):
		return "Game over · %s · Play Again or Main Menu" % _game_over_reason_label(str(snapshot.get("game_over_reason", "")))
	if paused:
		return "Paused · P — Resume · Esc — Main Menu"
	var command := str(snapshot.get("last_command", "none"))
	var status := str(snapshot.get("last_command_status", "unknown"))
	if command == "hard_drop" and status == "accepted":
		return "Piece locked"
	if status not in ["accepted", "reset"]:
		return _blocked_command_feedback(command)
	return "%s · %s" % [_command_display_name(command), status.to_upper()]


static func _command_display_name(command: String) -> String:
	var normalized := command.strip_edges()
	if normalized.is_empty() or normalized == "none":
		return "READY"
	return normalized.replace("_", " ").to_upper()


static func _blocked_command_feedback(command: String) -> String:
	if command.begins_with("rotate"):
		return "Cannot rotate there"
	if command in ["soft_drop", "hard_drop", "tick"]:
		return "Piece cannot drop further"
	return "Cannot move there"


static func _live_feedback_short(snapshot: Dictionary, paused: bool, guide_open: bool = false) -> String:
	if bool(snapshot.get("game_over", false)):
		return "GAME OVER"
	if paused:
		return "PAUSED"
	var command := str(snapshot.get("last_command", "none"))
	var status := str(snapshot.get("last_command_status", "unknown"))
	if command == "hard_drop" and status == "accepted":
		return "LOCKED"
	if status not in ["accepted", "reset"]:
		return "BLOCKED"
	if status == "reset":
		return "READY"
	# The guide still accepts tutorial input, so lock/blocked feedback above
	# stays visible; only the idle word reflects that gravity is held.
	return "GUIDE" if guide_open else "PLAYING"


func _apply_cockpit_padding(live_mode: bool) -> void:
	_apply_safe_area_insets()
	if _viewport_inner != null:
		var padding := ReplayVisuals.LIVE_VIEWPORT_FRAME_PADDING if live_mode else ReplayVisuals.VIEWPORT_FRAME_PADDING
		# The game frame already supplies the well padding.
		if _uses_stacked_footer():
			padding = 0
		for edge in ["left", "top", "right", "bottom"]:
			_viewport_inner.add_theme_constant_override("margin_" + edge, padding)


func _set_live_declutter_mode(live_mode: bool) -> void:
	_set_game_cockpit_visible(live_mode and not _design_affordances_enabled)
	_apply_cockpit_padding(live_mode)
	if _top_bar != null:
		_top_bar.custom_minimum_size.y = ReplayVisuals.LIVE_TOP_BAR_HEIGHT if live_mode else ReplayVisuals.TOP_BAR_HEIGHT
	if _viewer_nav != null:
		_viewer_nav.custom_minimum_size = Vector2(430 if live_mode else 270, ReplayVisuals.LIVE_TOP_BAR_HEIGHT if live_mode else ReplayVisuals.TOP_BAR_HEIGHT)
	if _viewer_nav_label != null:
		_viewer_nav_label.text = "SESSION" if live_mode else "NAVIGATION"
	for control in _replay_navigation_controls:
		if control != null:
			control.visible = not live_mode
	if _summary_title != null:
		_summary_title.visible = not live_mode
	if _top_status_panel != null:
		_top_status_panel.visible = not live_mode
	if _authority_panel != null:
		_authority_panel.visible = not live_mode
	if _left_panel != null:
		_left_panel.visible = not live_mode
		_left_panel.custom_minimum_size = Vector2(0, 0) if live_mode else Vector2(ReplayVisuals.LEFT_PANEL_WIDTH, 0)
	if _bottom_panel != null:
		_bottom_panel.visible = not live_mode
	if _restart_game_button != null:
		_restart_game_button.visible = live_mode
	if _new_random_game_button != null and not live_mode:
		_new_random_game_button.visible = false
	if _change_setup_button != null:
		_change_setup_button.visible = live_mode
	if _live_view_actions != null:
		_live_view_actions.visible = live_mode
		for caption in _live_view_action_row.get_children():
			if caption.get_meta("allocation_caption", false):
				caption.visible = not live_mode
	# Reset View is reparented into a camera container shared with replay
	# diagnostics, so its mode scope must never depend on parent visibility.
	if _live_reset_view_button != null:
		_live_reset_view_button.visible = live_mode
	if _mode_hint_strip != null:
		_mode_hint_strip.visible = (not live_mode) and _keyboard_hints_visible
	if _hint_label != null:
		_hint_label.visible = (not live_mode) and _keyboard_hints_visible
	if not live_mode and _bundle_status_label != null:
		_bundle_status_label.text = _bundle_status_text if _bundle_status_text != "" else "Bundle"
	if not live_mode and _bundle_detail_label != null:
		_bundle_detail_label.text = _bundle_status_detail if _bundle_status_detail != "" else _bundle_status_text
	if _viewport_hint != null:
		_viewport_hint.visible = not live_mode
		if live_mode:
			_viewport_hint.text = ""
	if _viewport_title != null:
		_viewport_title.visible = not live_mode
	if _hash_label != null:
		_hash_label.visible = not live_mode
		if live_mode:
			_hash_label.text = ""
	if _quit_button != null:
		_quit_button.text = "Quit Application"
	if _diagnostics_panel != null:
		_diagnostics_panel.set_title("Diagnostics" if live_mode else "Replay Diagnostics")
	if _settings_panel != null:
		_settings_panel.set_presentation_context(_active_live_mode if live_mode else "replay")
	_set_live_inspector_density(live_mode)
	if not live_mode and _onboarding_panel != null:
		_onboarding_panel.visible = false
	if not live_mode and _basis_panel != null:
		_basis_panel.visible = false
	if _next_piece_panel != null:
		_next_piece_panel.visible = live_mode
	if _hold_piece_panel != null:
		_hold_piece_panel.visible = live_mode
	if _piece_preview_row != null:
		_piece_preview_row.visible = live_mode
	if _piece_control_strip != null:
		_piece_control_strip.visible = live_mode
	if not live_mode:
		_active_live_mode = ""
		_live_interaction_owns_input = false
		if _game_over_banner != null:
			_game_over_banner.hide_banner()


func set_next_piece_preview(preview: Dictionary) -> bool:
	if _next_piece_panel == null:
		return false
	return _next_piece_panel.set_preview(preview)


func set_hold_piece_state(preview: Dictionary, available: bool) -> bool:
	if _hold_piece_panel == null:
		return false
	return _hold_piece_panel.set_hold_state(preview, available)


func set_live_4d_basis_snapshot(snapshot: Dictionary) -> void:
	_live_4d_basis_snapshot = snapshot.duplicate(true)
	_onboarding_model.select_mode("live_4d")
	_onboarding_model.consume_basis_state(_live_4d_basis_snapshot)
	if _basis_indicator_label != null:
		_basis_indicator_label.text = str(snapshot.get("text", "View: +X · +Y · +Z\nSlice: +W · Gravity: Y down"))
	if _inspector_hint_panel != null and _active_live_mode == GameSetupSpecScript.MODE_4D:
		_update_control_hint_panel(_inspector_hint_panel, "live_4d", _live_4d_game_over, "")
	_refresh_piece_control_strip()
	_render_onboarding()


func _render_onboarding() -> void:
	if _onboarding_panel != null:
		_onboarding_panel.render(_onboarding_model.snapshot())
		if _waiting_to_start:
			_onboarding_panel.hide()
	_refresh_live_state_display()
	onboarding_suspension_changed.emit()


func onboarding_snapshot() -> Dictionary:
	return _onboarding_model.snapshot()


# The app reports player-initiated shell actions here; a guide step that
# teaches them advances, and finishing the last step releases suspended play.
func note_onboarding_action(action: String) -> void:
	if _onboarding_model.consume_action(action):
		_render_onboarding()


func onboarding_suspends_live_gameplay() -> bool:
	# The guide continues to observe accepted tutorial commands and presentation
	# actions, but elapsed time cannot advance a live session while it is visible.
	return _onboarding_model.is_visible() and not _active_live_mode.is_empty() and _onboarding_panel != null and _onboarding_panel.visible


func _set_onboarding_visible(visible: bool) -> void:
	_onboarding_model.set_enabled(visible)
	_render_onboarding()


func _set_live_inspector_density(live_mode: bool) -> void:
	if _right_column == null:
		return
	if live_mode:
		var detailed := _hud_density == "detailed"
		var compact := _hud_density == "compact"
		var show_controls := not compact and _keyboard_hints_visible
		_inspector_header.visible = false
		_integrity_panel.visible = false
		_bundle_detail_panel.visible = false
		_view_header.visible = true
		_camera_panel.visible = true
		if _camera_status_label != null:
			_camera_status_label.visible = detailed
		_diagnostics_header.visible = false
		_diagnostics_panel.visible = false
		_event_panel.visible = false
		_controls_header.visible = show_controls
		_inspector_hint_panel.visible = show_controls
		_quick_settings_header.visible = detailed
		_settings_panel.visible = detailed
		_move_right_column_child(_onboarding_panel, 0)
		_move_right_column_child(_piece_preview_row, 1)
		_move_right_column_child(_piece_control_strip, 2)
		_move_right_column_child(_basis_panel, 3)
		_move_right_column_child(_view_header, 4)
		_move_right_column_child(_camera_panel, 5)
		_move_right_column_child(_controls_header, 6)
		_move_right_column_child(_inspector_hint_panel, 7)
		_move_right_column_child(_quick_settings_header, 8)
		_move_right_column_child(_settings_panel, 9)
		_move_right_column_child(_inspector_header, 10)
		_move_right_column_child(_integrity_panel, 11)
		_move_right_column_child(_bundle_detail_panel, 12)
		_move_right_column_child(_diagnostics_header, 13)
		_move_right_column_child(_diagnostics_panel, 14)
		_move_right_column_child(_event_panel, 15)
		return
	_bundle_detail_panel.visible = true
	_camera_panel.visible = true
	_diagnostics_header.visible = true
	_diagnostics_panel.visible = true
	_event_panel.visible = true
	_quick_settings_header.visible = true
	_settings_panel.visible = true
	_move_right_column_child(_inspector_header, 0)
	_move_right_column_child(_integrity_panel, 1)
	_move_right_column_child(_bundle_detail_panel, 2)
	_move_right_column_child(_view_header, 3)
	_move_right_column_child(_camera_panel, 4)
	_move_right_column_child(_controls_header, 5)
	_move_right_column_child(_inspector_hint_panel, 6)
	_move_right_column_child(_onboarding_panel, 7)
	_move_right_column_child(_diagnostics_header, 8)
	_move_right_column_child(_diagnostics_panel, 9)
	_move_right_column_child(_event_panel, 10)
	_move_right_column_child(_quick_settings_header, 11)
	_move_right_column_child(_settings_panel, 12)
	_move_right_column_child(_piece_preview_row, 13)
	_move_right_column_child(_piece_control_strip, 14)
	_move_right_column_child(_basis_panel, 15)


func _move_right_column_child(node: Node, index: int) -> void:
	if node != null and node.get_parent() == _right_column:
		# Live-4D temporarily reparents deck modules out of this column. Clamp the
		# historical ordering slot against the current child count so returning to
		# the inspector cannot request an index that no longer exists.
		_right_column.move_child(node, mini(index, _right_column.get_child_count() - 1))


func _status_badge_text(state_label: String, reason: String) -> String:
	if state_label == "Game Over":
		return "[ GAME OVER ] %s" % _game_over_reason_label(reason)
	if state_label == "Ready":
		return "[ READY ]"
	if state_label == "Paused":
		return "[ PAUSED ]"
	if state_label == "Guide":
		return "[ GUIDE ] Gravity paused"
	return "[ RUNNING ]"


static func _game_over_reason_label(reason: String) -> String:
	var normalized := reason.strip_edges()
	match normalized:
		"", "stopped":
			return "Stopped"
		"out_of_bounds":
			return "Piece out of bounds"
		"spawn_blocked":
			return "Spawn blocked"
		"locked_above_top":
			return "Locked above board"
		_:
			var words := normalized.replace("_", " ")
			return words.capitalize() if not words.is_empty() else "Stopped"


func _format_live_inspector_text(
	mode_label: String,
	state_label: String,
	reason: String,
	last_input: String,
	layout_text: String,
	camera_text: String
) -> String:
	return "\n".join([
		"SESSION",
		"Mode        %s" % mode_label,
		"Engine      C++ PlainNDSession",
		"Shell       Godot command/render",
		"Topology    Plain bounded",
		"",
		"STATUS",
		"State       %s" % _status_badge_text(state_label, reason),
		"Reason      %s" % _game_over_reason_label(reason),
		"Last input  %s" % (last_input if last_input != "" else "none"),
		"",
		"VIEW",
		"Layout      %s" % layout_text,
		"Fit         Restored / Manual",
		"Camera      %s" % camera_text,
	])


func _set_layout_bounds_visible(visible: bool) -> void:
	_geometry_diagnostics_enabled = visible
	_log_geometry_diagnostics("settings")


func _set_keyboard_hints_visible(visible: bool) -> void:
	_keyboard_hints_visible = visible
	if _mode_hint_strip != null:
		_mode_hint_strip.visible = visible and (_bottom_panel == null or _bottom_panel.visible)
	if _hint_label != null:
		_hint_label.visible = visible and (_bottom_panel == null or _bottom_panel.visible)
	if _inspector_hint_panel != null:
		_inspector_hint_panel.visible = visible and (_active_live_mode.is_empty() or _hud_density != "compact")
	if _controls_header != null:
		_controls_header.visible = visible and (_active_live_mode.is_empty() or _hud_density != "compact")
	if _help_panel != null and not visible:
		_help_panel.visible = false
	# The game's key and view legends live in the cockpit deck; re-apply the deck
	# so they follow the switch and the board takes or returns their room.
	if _live_4d_deck != null and not _active_live_mode.is_empty():
		_set_live_4d_deck_active(true)
		_apply_responsive_layout()


# Show Help and Control Hints owns the optional key and view legends of a game
# (accessibility spec, section 15). NEXT/HOLD, buttons and navigation never depend on it,
# and the Explorer keeps its panel: there the view helper holds its action buttons.
func _cockpit_legends_visible() -> bool:
	return _keyboard_hints_visible or _explorer_cockpit.active


func _apply_accessibility_settings() -> void:
	if _settings_store == null:
		return
	_accessibility_policy.configure(
		bool(_settings_store.value("accessibility.high_contrast")),
		bool(_settings_store.value("accessibility.reduced_motion")),
		bool(_settings_store.value("accessibility.show_help_hints"))
	)
	_keyboard_hints_visible = _accessibility_policy.should_show_help_hints()
	_applied_presentation_style_key = ""
	_style_manager.set_high_contrast_enabled(_accessibility_policy.is_high_contrast_enabled())
	_apply_cockpit_brightness()
	_apply_shell_style()
	_set_keyboard_hints_visible(_keyboard_hints_visible)
	var snapshot := _accessibility_policy.deterministic_snapshot()
	accessibility_policy_changed.emit(snapshot)
	_emit_camera_preferences()


func _apply_ui_scale(scale_id: String) -> void:
	_applied_presentation_style_key = ""
	_ui_scale_factor = ShellPresentationPreferencesScript.ui_scale_factor(scale_id)
	ThemeDB.fallback_base_scale = _ui_scale_factor
	if theme != null:
		# Rebuild the Theme resource so Godot invalidates cached control metrics.
		# Mutating default_base_scale in place updates the stored preference but
		# does not reliably relayout an already-rendered live shell.
		theme = ReplayVisuals.build_theme(_current_display_mode)
		# A zero resource scale delegates to ThemeDB's runtime fallback scale.
		theme.default_base_scale = 0.0
	set_anchor(SIDE_LEFT, 0.0)
	set_anchor(SIDE_TOP, 0.0)
	set_anchor(SIDE_RIGHT, 0.0)
	set_anchor(SIDE_BOTTOM, 0.0)
	_apply_shell_extents()
	scale = Vector2(_ui_scale_factor, _ui_scale_factor)
	_apply_shell_style()
	call_deferred("_focus_current_screen")


func _apply_hud_density(density: String) -> void:
	_hud_density = density if density in ShellPresentationPreferencesScript.HUD_DENSITIES else "standard"
	_refresh_piece_control_strip()
	if _live_view_control_strip != null and not _active_live_mode.is_empty():
		_live_view_control_strip.configure(
			_live_4d_basis_snapshot if _active_live_mode == GameSetupSpecScript.MODE_4D else {},
			_control_frame_snapshot,
			_hud_density,
			_active_live_mode,
			LiveInputContractScript,
			LiveViewControlStripScript.LAYOUT_WIDE if _active_live_mode == GameSetupSpecScript.MODE_4D and not _explorer_cockpit.active else LiveViewControlStripScript.LAYOUT_GRID,
			_explorer_cockpit.active
		)
		_live_view_control_strip.set_detached_layout(_explorer_cockpit.active)
		_live_view_control_strip.set_fit_to_content(_explorer_cockpit.active)
		_style_applier.apply_to_tree(_live_view_control_strip, _style_manager)
	_set_live_inspector_density(_bottom_panel != null and not _bottom_panel.visible)
	_update_live_view_action_labels()
	_apply_responsive_layout()


func _toggle_quick_settings() -> void:
	var next_density := "standard" if _hud_density == "detailed" else "detailed"
	_set_persistent_setting("display.hud_density", next_density)
	_apply_hud_density(next_density)


func _toggle_grid_visibility() -> void:
	_grid_mode = GridDisplayMode.next(_grid_mode)
	var value := GridDisplayMode.to_value(_grid_mode)
	# Preserve detached runtime style instead of rebuilding persisted defaults.
	if _settings_store != null:
		_settings_store.set_value("display.grid_mode", value)
	if _presentation_designer != null and _presentation_designer.working_profile() != null:
		_presentation_designer.synchronize_runtime_parameter("display.grid_mode", value)
	else:
		presentation_profile_changed.emit(presentation_profile().with_overrides({"display.grid_mode": value}))
	_update_live_view_action_labels()
	grid_mode_changed.emit(_grid_mode)


func locked_cell_opacity() -> float:
	return float(presentation_profile().value(_display_controls.setting_id))


# The DISPLAY row's Cells button walks the configured presets from most to
# least opaque; the live keys nudge by the registry step. Both go through the
# same persistent-setting path as the Settings slider, so Settings, the
# Designer and the renderer all see one value. Gameplay state is untouched.
func cycle_locked_cell_opacity() -> void:
	if _display_controls == null or not _display_controls.is_usable():
		return
	_apply_locked_cell_opacity(_display_controls.next_preset_value(locked_cell_opacity()))


func step_locked_cell_opacity(direction: int) -> bool:
	if _display_controls == null or not _display_controls.is_usable():
		return false
	var current := locked_cell_opacity()
	var target := _display_controls.stepped_value(current, direction)
	if is_equal_approx(target, current):
		return false
	_apply_locked_cell_opacity(target)
	return true


func _apply_locked_cell_opacity(value: float) -> void:
	_set_persistent_setting(_display_controls.setting_id, value)
	_update_live_view_action_labels()


func _locked_cell_opacity_tooltip() -> String:
	if _display_controls == null or not _display_controls.is_usable():
		return ""
	var names: Array = _display_controls.presets.map(func(preset): return str(preset.label))
	return "Locked-cell opacity: cycle %s · %s make locked cells more / less see-through" % [
		" → ".join(names),
		LiveInputContractScript.pair_display("live_locked_opacity_down", "live_locked_opacity_up")]


func _update_live_view_action_labels() -> void:
	if _comparison_toggle_button != null and _presentation_designer != null:
		_comparison_toggle_button.visible = _design_affordances_enabled and _presentation_designer.comparison.ready()
		_comparison_toggle_button.disabled = not _presentation_designer.comparison.ready()
		_comparison_toggle_button.text = "A | B · %s" % _presentation_designer.comparison.shown()
	if _quick_settings_button != null:
		_quick_settings_button.text = "Hide Quick Settings" if _hud_density == "detailed" else "Show Quick Settings"
	if _grid_toggle_button != null:
		_grid_toggle_button.text = "Grid: %s" % GridDisplayMode.to_value(_grid_mode).capitalize()
	if _cells_opacity_button != null and _display_controls != null and _display_controls.is_usable():
		_cells_opacity_button.text = _display_controls.button_text(locked_cell_opacity())
	if _designer_button != null:
		var designer_state := _presentation_designer.state() if _presentation_designer != null else "hidden"
		_designer_button.text = "Designer: %s" % ("Open" if designer_state == "hidden" else designer_state.capitalize())


func _emit_camera_preferences() -> void:
	camera_preferences_changed.emit(
		_camera_sensitivity_factor,
		_camera_invert_y,
		_accessibility_policy.camera_interpolation_scale()
	)


# Global shell input precedes GUI focus and gameplay routing.
func handle_window_mode_shortcut(event: InputEvent) -> bool:
	if event.is_echo() or not event.is_action_pressed("shell_toggle_fullscreen") or _settings_store == null:
		return false
	var current := str(_settings_store.value("display.window_mode"))
	var window := get_window()
	if window != null and DisplayServer.get_name() != "headless":
		current = ShellPresentationPreferencesScript.window_mode_value(window.mode)
	var target := ShellPresentationPreferencesScript.WINDOWED if current == ShellPresentationPreferencesScript.FULLSCREEN else ShellPresentationPreferencesScript.FULLSCREEN
	_apply_window_mode(target)
	_settings_store.set_value("display.window_mode", target)
	_sync_all_setting_controls()
	return true


func _apply_window_mode(mode: String) -> void:
	var window := get_window()
	if window == null or DisplayServer.get_name() == "headless":
		return
	_applying_window_change = true
	if mode == ShellPresentationPreferencesScript.FULLSCREEN:
		if window.mode == Window.MODE_WINDOWED and not _applying_initial_settings:
			_remember_current_windowed_size()
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		_restore_windowed_size()
	_observed_window_mode = window.mode
	_applying_window_change = false


func _sync_observed_window_mode() -> void:
	var window := get_window()
	if (
		_settings_store == null
		or window == null
		or DisplayServer.get_name() == "headless"
		or _applying_initial_settings
		or _applying_window_change
	):
		return
	if _observed_window_mode == window.mode:
		return
	_observed_window_mode = window.mode
	var canonical_mode := ShellPresentationPreferencesScript.window_mode_value(window.mode)
	if _settings_store.set_value("display.window_mode", canonical_mode):
		_sync_all_setting_controls()
	if canonical_mode == ShellPresentationPreferencesScript.WINDOWED:
		_remember_current_windowed_size()


func _restore_windowed_size() -> void:
	var window := get_window()
	if _settings_store == null or window == null or DisplayServer.get_name() == "headless" or window.mode != Window.MODE_WINDOWED:
		return
	var requested := ShellPresentationPreferencesScript.size_from_value(_settings_store.value("display.windowed_size"))
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	var safe_size: Vector2i
	if _settings_store.uses_unstored_defaults():
		var live_minimum := Vector2i(int(ReplayVisuals.LIVE_SHELL_MIN_WIDTH), int(ReplayVisuals.LIVE_SHELL_MIN_HEIGHT))
		safe_size = ShellPresentationPreferencesScript.fresh_windowed_size(
			requested,
			live_minimum,
			DisplayServer.screen_get_scale(),
			usable
		)
	else:
		var minimum := Vector2i(int(ReplayVisuals.SHELL_MIN_WIDTH), int(ReplayVisuals.SHELL_MIN_HEIGHT))
		safe_size = ShellPresentationPreferencesScript.clamp_windowed_size(requested, minimum, usable)
	window.size = safe_size
	window.position = usable.position + (usable.size - safe_size) / 2
	if safe_size != requested:
		_settings_store.set_value("display.windowed_size", ShellPresentationPreferencesScript.size_value(safe_size))
		_sync_all_setting_controls()


func _remember_current_windowed_size() -> void:
	var window := get_window()
	if _settings_store == null or not _shell_settings_applied or _applying_window_change or window == null or DisplayServer.get_name() == "headless" or window.mode != Window.MODE_WINDOWED:
		return
	var minimum := Vector2i(int(ReplayVisuals.SHELL_MIN_WIDTH), int(ReplayVisuals.SHELL_MIN_HEIGHT))
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	var safe_size := ShellPresentationPreferencesScript.clamp_windowed_size(window.size, minimum, usable)
	if _settings_store.set_value("display.windowed_size", ShellPresentationPreferencesScript.size_value(safe_size)):
		_sync_all_setting_controls()


func _install_shell_layout_contract() -> void:
	var minimum_size := ReplayVisuals.supported_shell_minimum_size()
	custom_minimum_size = minimum_size
	var parent_control := get_parent() as Control
	if parent_control != null:
		parent_control.custom_minimum_size = minimum_size
	var window := get_window()
	if window != null:
		window.min_size = Vector2i(int(minimum_size.x), int(minimum_size.y))


func _build_layout() -> void:
	_background_rect = ColorRect.new()
	_background_rect.name = "ShellBackground"
	_background_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_parent(_background_rect)
	add_child(_background_rect)

	var root := MarginContainer.new()
	_fill_parent(root)
	root.custom_minimum_size = ReplayVisuals.supported_shell_minimum_size()
	add_child(root)
	_shell_root_margin = root
	_apply_safe_area_insets()

	var screen_stack := Control.new()
	_fill_parent(screen_stack)
	screen_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(screen_stack)

	_main_menu_screen = _make_screen()
	screen_stack.add_child(_main_menu_screen)
	_build_main_menu_screen(_main_menu_screen)

	_browser_screen = _make_screen()
	screen_stack.add_child(_browser_screen)
	_build_browser_screen(_browser_screen)

	_viewer_screen = _make_screen()
	_viewer_screen.custom_minimum_size = ReplayVisuals.supported_shell_minimum_size()
	screen_stack.add_child(_viewer_screen)
	var outer := VBoxContainer.new()
	_fill_parent(outer)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.custom_minimum_size = ReplayVisuals.supported_shell_minimum_size()
	# The cockpit and its status row stack here. A theme's own box spacing must
	# not take height from the board, so the gap is fixed across themes.
	outer.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	_viewer_screen.add_child(outer)
	_live_cockpit = LiveCockpitScript.new()
	outer.add_child(_live_cockpit)

	var top_bar := BoxContainer.new()
	_top_bar = top_bar
	top_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_bar.custom_minimum_size = Vector2(0, ReplayVisuals.TOP_BAR_HEIGHT)
	top_bar.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	_live_cockpit.header_slot.add_child(top_bar)
	_build_game_cockpit_chrome(outer)
	top_bar.minimum_size_changed.connect(func() -> void: call_deferred("_apply_responsive_layout"))

	var viewer_nav := VBoxContainer.new()
	_viewer_nav = viewer_nav
	viewer_nav.custom_minimum_size = Vector2(270, ReplayVisuals.TOP_BAR_HEIGHT)
	viewer_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewer_nav.add_theme_constant_override("separation", 4)
	top_bar.add_child(viewer_nav)
	var nav_row_a := HBoxContainer.new()
	nav_row_a.add_theme_constant_override("separation", 6)
	viewer_nav.add_child(nav_row_a)
	_viewer_nav_label = Label.new()
	_viewer_nav_label.text = "NAVIGATION"
	_viewer_nav_label.theme_type_variation = "SecondaryLabel"
	nav_row_a.add_child(_viewer_nav_label)
	var nav_row_b := HBoxContainer.new()
	nav_row_b.add_theme_constant_override("separation", 6)
	viewer_nav.add_child(nav_row_b)
	var menu_button := Button.new()
	menu_button.text = "Main Menu"
	menu_button.pressed.connect(func() -> void:
		main_menu_requested.emit()
	)
	nav_row_a.add_child(menu_button)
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
	var live_button := Button.new()
	live_button.text = "Live 2D"
	live_button.pressed.connect(func() -> void:
		live_2d_requested.emit()
	)
	nav_row_b.add_child(live_button)
	_replay_navigation_controls.append(live_button)
	var live_3d_button := Button.new()
	live_3d_button.text = "Live 3D"
	live_3d_button.pressed.connect(func() -> void:
		live_3d_requested.emit()
	)
	nav_row_b.add_child(live_3d_button)
	_replay_navigation_controls.append(live_3d_button)
	var live_4d_button := Button.new()
	live_4d_button.text = "Live 4D"
	live_4d_button.pressed.connect(func() -> void:
		live_4d_requested.emit()
	)
	nav_row_b.add_child(live_4d_button)
	_replay_navigation_controls.append(live_4d_button)
	_live_view_actions = VBoxContainer.new()
	_live_view_actions.name = "CockpitButtonPanel"
	_live_view_actions.set_meta("semantic_role", "interactive_button_panel")
	_live_view_actions.visible = false
	_live_view_actions.add_theme_constant_override("separation", 4)
	viewer_nav.add_child(_live_view_actions)
	# These actions are part of the supported live shell, so their minimum
	# widths must not force the fixed navigation column beyond the window.
	# Flow preserves reading order while making every action reachable at the
	# narrow and small profiles.
	_live_view_action_row = HFlowContainer.new()
	_live_view_action_row.name = "LiveViewActions"
	_live_view_action_row.add_theme_constant_override("separation", 6)
	_live_view_actions.add_child(_live_view_action_row)
	var view_label := Label.new()
	view_label.text = "RECOVER"
	view_label.set_meta("allocation_caption", true)
	view_label.theme_type_variation = "SecondaryLabel"
	_live_view_action_row.add_child(view_label)
	_live_fit_view_button = Button.new()
	_live_fit_view_button.name = "LiveFitViewButton"
	_live_fit_view_button.text = "Fit View"
	_live_fit_view_button.tooltip_text = "Refit the board without changing orientation"
	_live_fit_view_button.set_meta("semantic_role", "action_button")
	_live_fit_view_button.pressed.connect(func() -> void: fit_view_requested.emit())
	_live_view_action_row.add_child(_live_fit_view_button)
	_live_reset_view_button = Button.new()
	_live_reset_view_button.name = "LiveResetViewButton"
	_live_reset_view_button.visible = false
	_live_reset_view_button.text = "Reset View · %s" % LiveInputContractScript.display_key("reset")
	_live_reset_view_button.tooltip_text = "Restore the complete canonical view without restarting gameplay"
	_live_reset_view_button.set_meta("semantic_role", "action_button")
	_live_reset_view_button.pressed.connect(func() -> void: reset_view_requested.emit())
	_live_view_action_row.add_child(_live_reset_view_button)
	# Fit remains a top-level recovery action. Secondary view actions and Reset
	# move into the inspector, allowing display disclosure to share this one
	# compact row and returning vertical space to the gameplay viewport.
	_live_display_action_row = _live_view_action_row
	var display_label := Label.new()
	display_label.text = "DISPLAY"
	display_label.set_meta("allocation_caption", true)
	display_label.theme_type_variation = "SecondaryLabel"
	_live_display_action_row.add_child(display_label)
	_quick_settings_button = Button.new()
	_quick_settings_button.name = "QuickSettingsToggle"
	_quick_settings_button.custom_minimum_size = Vector2(168, 34)
	_quick_settings_button.tooltip_text = "Show or hide Quick Settings in the right inspector"
	_quick_settings_button.set_meta("semantic_role", "action_button")
	_quick_settings_button.pressed.connect(_toggle_quick_settings)
	_live_display_action_row.add_child(_quick_settings_button)
	_grid_toggle_button = Button.new()
	_grid_toggle_button.name = "GridVisibilityToggle"
	_grid_toggle_button.custom_minimum_size = Vector2(84, 34)
	_grid_toggle_button.tooltip_text = "Cycle Full grid → Border only → None"
	_grid_toggle_button.set_meta("semantic_role", "action_button")
	_grid_toggle_button.pressed.connect(_toggle_grid_visibility)
	_live_display_action_row.add_child(_grid_toggle_button)
	_designer_button = Button.new()
	_designer_button.name = "PresentationDesignerButton"
	_designer_button.text = "Designer"
	_designer_button.custom_minimum_size = Vector2(92, 34)
	_designer_button.tooltip_text = "Open the detached live Presentation Designer; changes are not saved"
	_designer_button.set_meta("semantic_role", "action_button")
	_designer_button.pressed.connect(_open_presentation_designer)
	_live_display_action_row.add_child(_designer_button)
	_comparison_toggle_button = Button.new()
	_comparison_toggle_button.name = "ComparisonToggleAB"
	_comparison_toggle_button.text = "A | B · CURRENT"
	_comparison_toggle_button.tooltip_text = "Switch frozen A/B preview; CURRENT DESIGN stays unchanged"
	_comparison_toggle_button.pressed.connect(func() -> void: _presentation_designer.toggle_slots())
	_live_display_action_row.add_child(_comparison_toggle_button)
	_update_live_view_action_labels()

	_top_status_panel = PanelContainer.new()
	_top_status_panel.name = "TopStatusPanel"
	_top_status_panel.custom_minimum_size = Vector2(ReplayVisuals.TOP_STATUS_PANEL_WIDTH, ReplayVisuals.TOP_BAR_HEIGHT)
	_top_status_panel.size_flags_horizontal = Control.SIZE_FILL
	top_bar.add_child(_top_status_panel)
	var top_status_root := Control.new()
	_fill_parent(top_status_root)
	_top_status_panel.add_child(top_status_root)
	var top_status_box := VBoxContainer.new()
	_fill_parent(top_status_box)
	top_status_root.add_child(top_status_box)
	var status_title := Label.new()
	status_title.text = "Bundle"
	status_title.theme_type_variation = "SecondaryLabel"
	top_status_box.add_child(status_title)
	_bundle_status_label = Label.new()
	_bundle_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bundle_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bundle_status_label.text = "Bundle status: loading"
	top_status_box.add_child(_bundle_status_label)

	var top_summary_panel := PanelContainer.new()
	top_summary_panel.name = "TopReplaySummaryPanel"
	top_summary_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_summary_panel)
	var top_summary_box := VBoxContainer.new()
	top_summary_box.add_theme_constant_override("separation", 4)
	top_summary_panel.add_child(top_summary_box)
	var summary_title := Label.new()
	summary_title.text = "Replay"
	_summary_title = summary_title
	summary_title.theme_type_variation = "SecondaryLabel"
	top_summary_box.add_child(summary_title)
	_summary_label = Label.new()
	_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_summary_box.add_child(_summary_label)
	_hash_label = Label.new()
	_hash_label.theme_type_variation = "DimLabel"
	_hash_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_summary_box.add_child(_hash_label)
	_top_state_badge_label = Label.new()
	_top_state_badge_label.name = "TopStatusBadgeLabel"
	_top_state_badge_label.text = "[ PAUSED ]"
	_top_state_badge_label.theme_type_variation = "StatusAccentLabel"
	_top_state_badge_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_state_badge_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var live_actions := HFlowContainer.new()
	live_actions.name = "LiveActions"
	live_actions.add_theme_constant_override("separation", 8)
	live_actions.add_child(_top_state_badge_label)
	_restart_game_button = Button.new()
	_restart_game_button.name = "RestartGameButton"
	_restart_game_button.text = "Restart Game"
	_restart_game_button.visible = false
	_restart_game_button.pressed.connect(func() -> void:
		reset_requested.emit()
	)
	live_actions.add_child(_restart_game_button)
	_new_random_game_button = Button.new()
	_new_random_game_button.name = "NewRandomGameButton"
	_new_random_game_button.text = "New Random Game"
	_new_random_game_button.visible = false
	_new_random_game_button.pressed.connect(func() -> void:
		new_random_game_requested.emit()
	)
	live_actions.add_child(_new_random_game_button)
	_change_setup_button = Button.new()
	_change_setup_button.name = "ChangeSetupButton"
	_change_setup_button.text = "Change Setup"
	_change_setup_button.visible = false
	_change_setup_button.pressed.connect(func() -> void:
		if not _active_live_mode.is_empty():
			change_setup_requested.emit(_active_live_mode)
	)
	live_actions.add_child(_change_setup_button)
	top_summary_box.add_child(live_actions)
	_legacy_actions = live_actions

	_authority_panel = PanelContainer.new()
	_authority_panel.name = "AuthorityPanel"
	_authority_panel.custom_minimum_size = Vector2(ReplayVisuals.AUTHORITY_PANEL_WIDTH, ReplayVisuals.TOP_BAR_HEIGHT)
	top_bar.add_child(_authority_panel)
	var authority_root := Control.new()
	_fill_parent(authority_root)
	_authority_panel.add_child(authority_root)
	var authority_box := VBoxContainer.new()
	_fill_parent(authority_box)
	authority_root.add_child(authority_box)
	var authority_title := Label.new()
	authority_title.text = "Authority"
	authority_title.theme_type_variation = "SecondaryLabel"
	authority_box.add_child(authority_title)
	_authority_label = Label.new()
	_authority_label.text = ReplayVisuals.authority_label(_current_display_mode)
	_authority_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_authority_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_authority_label.theme_type_variation = "AccentLabel"
	authority_box.add_child(_authority_label)

	var body := HBoxContainer.new()
	_body_container = body
	_live_cockpit.set_game_chrome(body, _cockpit_footer)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(ReplayVisuals.BODY_MIN_WIDTH, ReplayVisuals.BODY_MIN_HEIGHT)
	body.add_theme_constant_override("separation", ReplayVisuals.BODY_GAP)
	_live_cockpit.primary_board_surface.add_child(body)

	_left_panel = PanelContainer.new()
	_left_panel.name = "LeftCaseBrowserSlot"
	_left_panel.custom_minimum_size = Vector2(ReplayVisuals.LEFT_PANEL_WIDTH, 0)
	_left_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_left_panel)

	_viewer_case_browser = CaseBrowserScript.new()
	_viewer_case_browser.name = "ViewerCaseBrowser"
	_viewer_case_browser.trace_family_selected.connect(func(trace_type: String) -> void:
		trace_family_selected.emit(trace_type)
	)
	_viewer_case_browser.case_selected.connect(func(case_id: String) -> void:
		case_selected.emit(case_id)
	)
	_left_panel.add_child(_viewer_case_browser)

	_game_area = PanelContainer.new()
	_game_area.name = "GameArea"
	_game_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_area.custom_minimum_size = Vector2(ReplayVisuals.GAME_AREA_MIN_WIDTH, 0)
	_game_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_area.theme_type_variation = "ViewportFrame"
	_game_area.resized.connect(func() -> void:
		call_deferred("_layout_presentation_designer")
	)
	body.add_child(_game_area)
	_viewport_frame = _game_area
	var viewport_inner := MarginContainer.new()
	_viewport_inner = viewport_inner
	viewport_inner.add_theme_constant_override("margin_left", ReplayVisuals.VIEWPORT_FRAME_PADDING)
	viewport_inner.add_theme_constant_override("margin_top", ReplayVisuals.VIEWPORT_FRAME_PADDING)
	viewport_inner.add_theme_constant_override("margin_right", ReplayVisuals.VIEWPORT_FRAME_PADDING)
	viewport_inner.add_theme_constant_override("margin_bottom", ReplayVisuals.VIEWPORT_FRAME_PADDING)
	_game_area.add_child(viewport_inner)
	var viewport_box := VBoxContainer.new()
	viewport_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	viewport_inner.add_child(viewport_box)
	_viewport_title = Label.new()
	_viewport_title.text = "Trace Replay View"
	viewport_box.add_child(_viewport_title)
	_viewport_hint = Label.new()
	_viewport_hint.text = "Replay-only viewport with diagnostic-first 4D W slices"
	_viewport_hint.theme_type_variation = "SecondaryLabel"
	_viewport_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_viewport_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_box.add_child(_viewport_hint)
	_mode_hint_strip = _make_control_hint_panel("replay", true)
	_mode_hint_strip.name = "ViewportControlHints"
	_mode_hint_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewport_box.add_child(_mode_hint_strip)
	_game_viewport_container = preload("res://scripts/ui/gameplay_viewport_surface.gd").new()
	_game_viewport_container.name = "GameViewportContainer"
	_game_viewport_container.custom_minimum_size = Vector2(ReplayVisuals.GAME_AREA_MIN_WIDTH, 0)
	_game_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game_viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_box.add_child(_game_viewport_container)
	_game_viewport = SubViewport.new()
	_game_viewport.name = "GameViewport"
	_game_viewport.size = Vector2i(ReplayVisuals.GAME_AREA_MIN_WIDTH, 240)
	_game_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game_viewport_container.attach(_game_viewport)
	_game_over_banner = LiveGameOverBannerScript.new()
	_game_viewport_container.add_child(_game_over_banner)
	_game_viewport.size_changed.connect(_publish_game_viewport_geometry, CONNECT_DEFERRED)
	_game_viewport_container.visibility_changed.connect(_publish_game_viewport_geometry, CONNECT_DEFERRED)

	_right_scroll = ScrollContainer.new()
	_right_scroll.name = "RightInspectorSlot"
	_right_scroll.size_flags_horizontal = Control.SIZE_SHRINK_END
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.custom_minimum_size = Vector2(ReplayVisuals.RIGHT_PANEL_MIN_WIDTH, 0)
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_right_scroll)

	_right_column = VBoxContainer.new()
	_right_column.name = "RightInspectorContent"
	_right_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_column.custom_minimum_size = Vector2(ReplayVisuals.RIGHT_PANEL_MIN_WIDTH, 0)
	_right_column.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	_right_scroll.add_child(_right_column)

	_inspector_header = _inspector_section_header("INSPECTOR")
	_right_column.add_child(_inspector_header)
	_integrity_panel = PanelContainer.new()
	_integrity_panel.name = "InspectorTracePanel"
	_integrity_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_column.add_child(_integrity_panel)
	_trace_integrity_label = Label.new()
	_trace_integrity_label.name = "InspectorTraceValueLabel"
	_trace_integrity_label.text = "Trace metadata pending"
	_trace_integrity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trace_integrity_label.theme_type_variation = "AccentLabel"
	_integrity_panel.add_child(_trace_integrity_label)

	_bundle_detail_panel = PanelContainer.new()
	_bundle_detail_panel.name = "InspectorBundlePanel"
	_bundle_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_column.add_child(_bundle_detail_panel)
	var bundle_detail_box := VBoxContainer.new()
	_bundle_detail_panel.add_child(bundle_detail_box)
	var bundle_detail_title := Label.new()
	bundle_detail_title.name = "InspectorSectionHeader__Bundle"
	bundle_detail_title.text = "Bundle Detail"
	bundle_detail_title.theme_type_variation = "SecondaryLabel"
	bundle_detail_box.add_child(bundle_detail_title)
	_bundle_detail_label = Label.new()
	_bundle_detail_label.name = "InspectorMetadataValueLabel"
	_bundle_detail_label.text = "Bundle detail pending"
	_bundle_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bundle_detail_label.theme_type_variation = "DimLabel"
	bundle_detail_box.add_child(_bundle_detail_label)

	_view_header = _inspector_section_header("VIEW")
	_right_column.add_child(_view_header)
	_camera_panel = PanelContainer.new()
	_camera_panel.name = "InspectorCameraPanel"
	_camera_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_column.add_child(_camera_panel)
	var camera_box := VBoxContainer.new()
	_camera_box = camera_box
	camera_box.name = "SecondaryViewControls"
	_camera_panel.add_child(camera_box)
	var camera_title := Label.new()
	camera_title.name = "InspectorSectionHeader__Camera"
	camera_title.text = "VIEW · SECONDARY"
	camera_title.theme_type_variation = "SecondaryLabel"
	camera_box.add_child(camera_title)
	_camera_view_action_menu = MenuButton.new()
	_camera_view_action_menu.name = "CameraViewActionMenu"
	_camera_view_action_menu.text = "View Actions"
	_camera_view_action_menu.tooltip_text = "Apply a named view action; this does not select a persistent camera mode"
	var view_action_popup := _camera_view_action_menu.get_popup()
	ResponsivePanelPolicy.bind_popup(view_action_popup, self)
	view_action_popup.about_to_popup.connect(func() -> void:
		_live_interaction_owns_input = not _active_live_mode.is_empty()
	)
	view_action_popup.popup_hide.connect(func() -> void:
		_live_interaction_owns_input = false
	)
	for id in CameraPresetScript.ids():
		view_action_popup.add_item(CameraPresetScript.label(str(id)))
		view_action_popup.set_item_metadata(view_action_popup.item_count - 1, id)
	view_action_popup.id_pressed.connect(func(item_id: int) -> void:
		var index := view_action_popup.get_item_index(item_id)
		if index >= 0:
			camera_preset_requested.emit(str(view_action_popup.get_item_metadata(index)))
	)
	camera_box.add_child(_camera_view_action_menu)
	if _live_reset_view_button != null:
		_live_reset_view_button.reparent(camera_box, false)
	_camera_guidance_flow = HFlowContainer.new()
	_camera_guidance_flow.name = "CameraGuidanceFlow"
	_camera_guidance_flow.add_theme_constant_override("h_separation", 7)
	_camera_guidance_flow.add_theme_constant_override("v_separation", 3)
	camera_box.add_child(_camera_guidance_flow)
	_camera_status_label = Label.new()
	_camera_status_label.name = "InspectorCameraValueLabel"
	_camera_status_label.text = "View: pending"
	_camera_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_camera_status_label.theme_type_variation = "AccentLabel"
	camera_box.add_child(_camera_status_label)

	_controls_header = _inspector_section_header("CONTROLS")
	_right_column.add_child(_controls_header)
	_inspector_hint_panel = _make_control_hint_panel("replay", false)
	_inspector_hint_panel.name = "InspectorControlHints"
	_right_column.add_child(_inspector_hint_panel)
	_onboarding_panel = LiveOnboardingPanelScript.new()
	_onboarding_panel.visible = false
	_live_cockpit.set_game_guide(_onboarding_panel)
	_onboarding_panel.dismiss_requested.connect(func() -> void:
		_set_persistent_setting("interface.show_onboarding", false)
	)
	_right_column.add_child(_onboarding_panel)
	_piece_preview_row = GridContainer.new()
	_piece_preview_row.columns = 2
	_piece_preview_row.name = "PiecePreviewRow"
	_piece_preview_row.visible = false
	_piece_preview_row.add_theme_constant_override("h_separation", 8)
	_piece_preview_row.add_theme_constant_override("v_separation", 8)
	_piece_preview_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_column.add_child(_piece_preview_row)
	_next_piece_panel = NextPiecePanelScript.new()
	_next_piece_panel.visible = false
	_next_piece_panel.set_style_manager(_style_manager)
	_piece_preview_row.add_child(_next_piece_panel)
	_hold_piece_panel = HoldPiecePanelScript.new()
	_hold_piece_panel.visible = false
	_hold_piece_panel.set_style_manager(_style_manager)
	_piece_preview_row.add_child(_hold_piece_panel)
	_piece_control_strip = LivePieceControlStripScript.new()
	_piece_control_strip.rebuilt.connect(func() -> void:
		_style_applier.apply_to_tree(_piece_control_strip, _style_manager)
	)
	_piece_control_strip.visible = false
	_right_column.add_child(_piece_control_strip)
	_live_view_control_strip = LiveViewControlStripScript.new()
	_live_view_control_strip.requested.connect(func(action: String) -> void: practice_requested.emit(action))
	_live_view_control_strip.expanded_changed.connect(func(expanded: bool) -> void:
		_view_expanded[_view_disclosure_context()] = expanded)
	_right_column.add_child(_live_view_control_strip)
	_basis_panel = _build_basis_panel()
	_basis_panel.visible = false
	_right_column.add_child(_basis_panel)
	_diagnostics_header = _inspector_section_header("DIAGNOSTICS")
	_right_column.add_child(_diagnostics_header)
	_diagnostics_panel = DiagnosticsPanelScript.new()
	_diagnostics_panel.custom_minimum_size = Vector2(ReplayVisuals.RIGHT_PANEL_WIDTH, ReplayVisuals.DIAGNOSTICS_MIN_HEIGHT)
	_right_column.add_child(_diagnostics_panel)
	_event_panel = EventListPanelScript.new()
	_event_panel.custom_minimum_size = Vector2(ReplayVisuals.RIGHT_PANEL_WIDTH, ReplayVisuals.EVENTS_MIN_HEIGHT)
	_right_column.add_child(_event_panel)
	_settings_panel = SettingsPanelScript.new()
	_settings_panel.custom_minimum_size = Vector2(ReplayVisuals.RIGHT_PANEL_WIDTH, ReplayVisuals.SETTINGS_MIN_HEIGHT)
	_settings_panel.registry = _settings_registry
	_settings_panel.set_store(_settings_store)
	_settings_panel.set_style_manager(_style_manager)
	_settings_panel.set_presentation_context("replay")
	_wire_settings_panel(_settings_panel)
	_quick_settings_header = _inspector_section_header("QUICK SETTINGS")
	_right_column.add_child(_quick_settings_header)
	_right_column.add_child(_settings_panel)

	_live_4d_deck = _live_cockpit.control_deck
	_live_4d_piece_module = _live_cockpit.piece_controls
	_live_4d_view_module = _live_cockpit.view_controls
	_piece_state_module = _live_cockpit.piece_state
	_explorer_cockpit.requested.connect(func(action: String) -> void: practice_requested.emit(action))

	var bottom_panel := PanelContainer.new()
	_bottom_panel = bottom_panel
	bottom_panel.name = "BottomReplayControls"
	bottom_panel.custom_minimum_size = Vector2(0, ReplayVisuals.TIMELINE_HEIGHT)
	outer.add_child(bottom_panel)
	var bottom_content_root := Control.new()
	_fill_parent(bottom_content_root)
	bottom_panel.add_child(bottom_content_root)
	var bottom_stack := VBoxContainer.new()
	_fill_parent(bottom_stack)
	bottom_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_content_root.add_child(bottom_stack)
	var bottom := HBoxContainer.new()
	bottom.custom_minimum_size = Vector2(0, ReplayVisuals.TIMELINE_HEIGHT)
	bottom.add_theme_constant_override("separation", ReplayVisuals.CONTROL_GAP)
	bottom_stack.add_child(bottom)

	var control_group := HBoxContainer.new()
	control_group.add_theme_constant_override("separation", ReplayVisuals.CONTROL_GAP)
	bottom.add_child(control_group)

	var prev_button := Button.new()
	prev_button.text = "Prev"
	prev_button.pressed.connect(func() -> void:
		previous_frame_requested.emit()
	)
	control_group.add_child(prev_button)

	_play_button = Button.new()
	_play_button.text = "Play Replay"
	_play_button.pressed.connect(func() -> void:
		play_pause_requested.emit()
	)
	control_group.add_child(_play_button)

	var next_button := Button.new()
	next_button.text = "Next"
	next_button.pressed.connect(func() -> void:
		next_frame_requested.emit()
	)
	control_group.add_child(next_button)

	_reset_button = Button.new()
	_reset_button.text = "Reset Replay"
	_reset_button.pressed.connect(func() -> void:
		reset_requested.emit()
	)
	control_group.add_child(_reset_button)
	var reset_view_button := Button.new()
	reset_view_button.name = "ResetViewButton"
	reset_view_button.text = "Reset View"
	reset_view_button.tooltip_text = "Restore the canonical view without changing gameplay or preferences"
	reset_view_button.pressed.connect(func() -> void:
		reset_view_requested.emit()
	)
	control_group.add_child(reset_view_button)
	var fit_button := Button.new()
	fit_button.text = "Fit View"
	fit_button.pressed.connect(func() -> void:
		fit_view_requested.emit()
	)
	control_group.add_child(fit_button)
	var footer_menu_button := Button.new()
	footer_menu_button.text = "Main Menu"
	footer_menu_button.pressed.connect(func() -> void:
		main_menu_requested.emit()
	)
	control_group.add_child(footer_menu_button)
	_quit_button = _make_quit_button("Quit Application")
	control_group.add_child(_quit_button)
	var geometry_toggle := CheckBox.new()
	geometry_toggle.text = "Geom"
	geometry_toggle.tooltip_text = "Print viewer layout rectangles"
	geometry_toggle.toggled.connect(func(visible: bool) -> void:
		_geometry_diagnostics_enabled = visible
		_log_geometry_diagnostics("toggle")
	)
	control_group.add_child(geometry_toggle)

	_replay_note = Label.new()
	_replay_note.text = "Replay shell only. Luminous is the product display default; Godot does not implement gameplay."
	_replay_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_replay_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replay_note.theme_type_variation = "SecondaryLabel"

	_frame_slider = HSlider.new()
	_frame_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame_slider.step = 1.0
	_frame_slider.value_changed.connect(func(value: float) -> void:
		frame_scrub_requested.emit(int(value))
	)
	bottom.add_child(_frame_slider)
	bottom_stack.add_child(_replay_note)

	var speed_group := HBoxContainer.new()
	speed_group.add_theme_constant_override("separation", ReplayVisuals.SPEED_GROUP_GAP)
	bottom.add_child(speed_group)
	var speed_label := Label.new()
	speed_label.text = "Speed"
	speed_label.theme_type_variation = "SecondaryLabel"
	speed_group.add_child(speed_label)
	_speed_select = OptionButton.new()
	_speed_select.custom_minimum_size = Vector2(ReplayVisuals.SPEED_SLIDER_WIDTH, 0)
	for speed in [0.25, 0.5, 1.0, 2.0, 3.0]:
		_speed_select.add_item("%sx" % speed)
		_speed_select.set_item_metadata(_speed_select.item_count - 1, speed)
	_speed_select.item_selected.connect(func(index: int) -> void:
		playback_speed_changed.emit(float(_speed_select.get_item_metadata(index)))
	)
	speed_group.add_child(_speed_select)
	_speed_value = Label.new()
	_speed_value.name = "PlaybackStateValueLabel"
	_speed_value.text = "Paused Replay"
	speed_group.add_child(_speed_value)

	_frame_label = Label.new()
	_frame_label.name = "FrameValueLabel"
	_frame_label.text = "Frame 0 / 0"
	_frame_label.theme_type_variation = "AccentLabel"
	bottom.add_child(_frame_label)
	_hint_label = _make_control_hint_panel("replay", true)
	_hint_label.name = "BottomControlHints"
	bottom_stack.add_child(_hint_label)
	_help_panel = PanelContainer.new()
	_help_panel.visible = false
	_help_label = Label.new()
	_help_label.text = REPLAY_HELP_TEXT
	_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help_label.theme_type_variation = "SecondaryLabel"
	_help_panel.add_child(_help_label)
	bottom_stack.add_child(_help_panel)
	_settings_panel.set_display_mode(_current_display_mode)

	_settings_screen = _make_screen()
	screen_stack.add_child(_settings_screen)
	_build_settings_screen(_settings_screen)
	_controls_screen = _make_screen()
	screen_stack.add_child(_controls_screen)
	_build_controls_screen(_controls_screen)
	_diagnostics_screen = _make_screen()
	screen_stack.add_child(_diagnostics_screen)
	_build_diagnostics_screen(_diagnostics_screen)
	_about_screen = _make_screen()
	screen_stack.add_child(_about_screen)
	_build_about_screen(_about_screen)
	_advanced_screen = _make_screen()
	screen_stack.add_child(_advanced_screen)
	_build_advanced_screen(_advanced_screen)
	_game_setup_screen = _make_screen()
	screen_stack.add_child(_game_setup_screen)
	_build_game_setup_screen(_game_setup_screen)
	_screens = {
		SCREEN_MAIN_MENU: _main_menu_screen,
		SCREEN_BROWSER: _browser_screen,
		SCREEN_VIEWER: _viewer_screen,
		SCREEN_SETTINGS: _settings_screen,
		SCREEN_CONTROLS: _controls_screen,
		SCREEN_DIAGNOSTICS: _diagnostics_screen,
		SCREEN_ABOUT: _about_screen,
		SCREEN_ADVANCED: _advanced_screen,
		SCREEN_GAME_SETUP: _game_setup_screen,
	}
	show_screen(SCREEN_MAIN_MENU)


func _make_screen() -> Control:
	var screen := Control.new()
	screen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fill_parent(screen)
	return screen


func _make_menu_surface(screen: Control, scroll_name: String) -> PanelContainer:
	var scroll := ScrollContainer.new()
	scroll.name = scroll_name
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.follow_focus = true
	ResponsivePanelPolicy.configure_scroll(scroll)
	_fill_parent(scroll)
	screen.add_child(scroll)
	# The main menu keeps its list, spacing and font sizes, and shrinks as a
	# whole to fit the window instead; other menus compact their padding.
	var main_menu := scroll_name == "MainMenuScroll"
	var host: Container = scroll
	if main_menu:
		_main_menu_fit = FitScaleContainerScript.new()
		_main_menu_fit.name = "MainMenuFit"
		_main_menu_fit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_main_menu_fit.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(_main_menu_fit)
		host = _main_menu_fit
	var surround := MarginContainer.new()
	surround.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surround.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surround.add_theme_constant_override("margin_top", ShellDesignTokensScript.SPACE_4)
	surround.add_theme_constant_override("margin_bottom", ShellDesignTokensScript.SPACE_4)
	host.add_child(surround)
	surround.resized.connect(func() -> void: call_deferred("_ensure_menu_focus_visible", scroll))
	scroll.resized.connect(func() -> void: call_deferred("_ensure_menu_focus_visible", scroll))
	# Side margins follow the width the content is laid out at, which a fitted
	# main menu widens by its scale.
	surround.resized.connect(func() -> void:
		var side_margin := maxi(ShellDesignTokensScript.SPACE_4, int(minf(
			surround.size.x * ShellDesignTokensScript.MENU_SIDE_MARGIN_SHARE,
			(surround.size.x - ShellDesignTokensScript.MENU_MIN_WIDTH) * 0.5
		)))
		if surround.get_theme_constant("margin_left") != side_margin:
			surround.add_theme_constant_override("margin_left", side_margin)
			surround.add_theme_constant_override("margin_right", side_margin)
	)
	var panel := PanelContainer.new()
	panel.name = "%sPanel" % scroll_name
	surround.add_child(panel)
	if main_menu:
		# The main menu card is as wide as its widest line and as tall as its
		# list, centred in the window, rather than stretched to fill it.
		panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		scroll.resized.connect(func() -> void: call_deferred("_fit_main_menu"))
		# Showing the menu resizes nothing, so it must fit when it appears.
		scroll.visibility_changed.connect(func() -> void: call_deferred("_fit_main_menu"))
		surround.minimum_size_changed.connect(func() -> void: call_deferred("_fit_main_menu"))
		return panel
	scroll.resized.connect(func() -> void:
		var padding := ShellDesignTokensScript.COMPACT_PADDING if ResponsivePanelPolicy.is_compact(scroll.size) else ShellDesignTokensScript.PANEL_PADDING
		surround.add_theme_constant_override("margin_top", padding)
		surround.add_theme_constant_override("margin_bottom", padding)
		for child in panel.get_children():
			if child is MarginContainer:
				for side in ["left", "right", "top", "bottom"]:
					child.add_theme_constant_override("margin_%s" % side, padding)
	)
	return panel


func _build_game_cockpit_chrome(outer: VBoxContainer) -> void:
	_cockpit_nav = PanelContainer.new()
	_cockpit_nav.name = "CockpitNavigation"
	_cockpit_nav.theme_type_variation = "ViewportFrame"
	_cockpit_nav.set_meta("shell_chrome", true)
	_cockpit_nav.hide()
	_live_cockpit.header_slot.add_child(_cockpit_nav)
	var nav := HFlowContainer.new()
	nav.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_2)
	_cockpit_nav.add_child(nav)
	var brand := Label.new()
	brand.name = "CockpitBrandTitle"
	brand.text = "Tet4D"
	brand.theme_type_variation = "AccentLabel"
	nav.add_child(brand)
	_cockpit_play = _cockpit_button(nav, "Play", func() -> void:
		if _explorer_cockpit.active:
			_request_cockpit_dimension(_active_live_mode.trim_prefix("live_").trim_suffix("d").to_int(), false))
	_cockpit_explore = _cockpit_button(nav, "Explore", func() -> void:
		if not _explorer_cockpit.active:
			_request_cockpit_dimension(_active_live_mode.trim_prefix("live_").trim_suffix("d").to_int(), true))
	_cockpit_button(nav, "Settings", _open_cockpit_screen.bind(SCREEN_SETTINGS))
	_cockpit_button(nav, "Help", _open_cockpit_screen.bind(SCREEN_CONTROLS))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(gap)
	var dimensions := HBoxContainer.new()
	nav.add_child(dimensions)
	for dimension in [2, 3, 4]:
		var button := _cockpit_button(dimensions, "%dD" % dimension, func() -> void:
			_request_cockpit_dimension(dimension, _explorer_cockpit.active))
		_cockpit_dimensions.append(button)
	dimensions.size_flags_horizontal = Control.SIZE_SHRINK_END
	for button in [_cockpit_play, _cockpit_explore] + _cockpit_dimensions:
		button.toggle_mode = true

	_cockpit_stats = PanelContainer.new()
	_cockpit_stats.name = "CockpitStats"
	_cockpit_stats.theme_type_variation = "ViewportFrame"
	var stats := BoxContainer.new()
	stats.vertical = true
	_cockpit_stat_row = stats
	stats.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_2)
	_cockpit_stats.add_child(stats)
	_cockpit_mode_title = Label.new()
	_cockpit_mode_title.name = "CockpitModeTitle"
	_cockpit_mode_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cockpit_mode_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cockpit_mode_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cockpit_mode_title.hide()
	stats.add_child(_cockpit_mode_title)
	for title in ["Score", "Lines", "Level"]:
		if title != "Score":
			var divider := ColorRect.new()
			divider.name = "CockpitStatDivider"
			divider.custom_minimum_size = Vector2.ONE * GraphicalLanguageConfigScript.number("cockpit.stat_divider_thickness")
			divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stats.add_child(divider)
			_cockpit_stat_dividers.append(divider)
		var stat := BoxContainer.new()
		stat.vertical = true
		_cockpit_stat_cells.append(stat)
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.add_theme_constant_override("separation", 0)
		stats.add_child(stat)
		var caption := Label.new()
		caption.text = title
		caption.theme_type_variation = "SecondaryLabel"
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stat.add_child(caption)
		if title == "Lines":
			_cockpit_clears_title = caption
		var value := Label.new()
		value.name = "CockpitStatTitle"
		value.text = "0"
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stat.add_child(value)
		_cockpit_stat_labels.append(value)
	_live_cockpit.piece_state.add_child(_cockpit_stats)
	_cockpit_stats.hide()

	_cockpit_footer = PanelContainer.new()
	_cockpit_footer.name = "CockpitStatusFooter"
	_cockpit_footer.theme_type_variation = "ViewportFrame"
	_cockpit_footer.set_meta("shell_chrome", true)
	_cockpit_footer.hide()
	outer.add_child(_cockpit_footer)
	var footer := HFlowContainer.new()
	_cockpit_footer.add_child(footer)
	_cockpit_status = Label.new()
	_cockpit_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cockpit_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(_cockpit_status)
	_cockpit_details_dialog = AcceptDialog.new()
	_cockpit_details_dialog.title = "Game Details"
	add_child(_cockpit_details_dialog)
	_cockpit_details_button = _cockpit_button(footer, "Details", _show_cockpit_details)
	_cockpit_details_button.hide()
	# Locked-cell opacity applies only in live play, so its button lives only
	# in the game footer, which is hidden wherever the game cockpit is. It keeps
	# the footer's plain button style: the taller action-button style, or a
	# copy in the Replay/Designer DISPLAY row, costs the board its accepted
	# allocation (Stage 58B, Stage 56G guided 4D).
	_cells_opacity_button = _cockpit_button(footer, "", cycle_locked_cell_opacity)
	_cells_opacity_button.name = "LockedCellOpacityToggle"
	_cells_opacity_button.tooltip_text = _locked_cell_opacity_tooltip()
	_cockpit_actions = footer


func _show_cockpit_details() -> void:
	_cockpit_details_dialog.dialog_text = "%s\n%s" % [_cockpit_mode_title.text, _cockpit_status.text]
	_cockpit_details_dialog.popup_centered()


func uses_compact_slice_labels() -> bool:
	return _cockpit_nav != null and _cockpit_nav.visible and _cockpit_layout == "concept_b" \
		and _active_live_mode == GameSetupSpecScript.MODE_4D and not _explorer_cockpit.active \
		and apparent_layout_size().x < LiveCockpitScript.NARROW_MIN_WIDTH


func _cockpit_button(parent: Container, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _open_cockpit_screen(screen: String) -> void:
	# Read the game before main_menu_requested lets the app leave it.
	var game_mode := _active_live_mode if _current_screen == SCREEN_VIEWER and not _explorer_cockpit.active else ""
	if _current_screen == SCREEN_VIEWER and _explorer_cockpit.active and _active_live_mode == "live_4d":
		game_mode = "explore_4d"
	main_menu_requested.emit()
	if screen == SCREEN_CONTROLS:
		_controls_help_scope_next = game_mode
	show_screen(screen)


func _request_cockpit_dimension(dimension: int, explore: bool) -> void:
	if explore:
		practice_requested.emit("dimension_%d" % dimension)
	elif _explorer_cockpit.active or _active_live_mode != "live_%dd" % dimension:
		var play_signals := {2: live_2d_requested, 3: live_3d_requested, 4: live_4d_requested}
		play_signals[dimension].emit()
	_update_cockpit_navigation()


func _apply_cockpit_brightness() -> void:
	if _cockpit_nav == null:
		return
	var live_play := _cockpit_nav.visible and not _explorer_cockpit.active and not _accessibility_policy.is_high_contrast_enabled()
	var tiers := {
		"helper": [_piece_control_strip],
		"preview": [_piece_preview_row],
		"chrome": [_cockpit_nav, _cockpit_stats, _cockpit_footer],
	}
	for tier in tiers:
		var value := GraphicalLanguageConfigScript.number("cockpit.brightness.%s" % tier) if live_play else 1.0
		for surface in tiers[tier]:
			surface.modulate = Color(value, value, value)
		if tier == "preview":
			for panel in [_next_piece_panel, _hold_piece_panel]:
				panel.set_caption_gain(1.0 / value)


func _set_game_cockpit_visible(visible_in_game: bool) -> void:
	_cockpit_nav.visible = visible_in_game
	_cockpit_footer.visible = visible_in_game
	_apply_cockpit_brightness()
	_top_bar.visible = not visible_in_game
	if visible_in_game != _game_area.has_meta("cockpit_frame_padding"):
		if visible_in_game:
			_game_area.set_meta("cockpit_frame_padding", GraphicalLanguageConfigScript.integer("cockpit.board.frame_padding"))
		else:
			_game_area.remove_meta("cockpit_frame_padding")
		if _style_manager != null:
			_style_applier.apply_panel(_game_area, _style_manager)
	var host: Container = _cockpit_actions if visible_in_game else _legacy_actions
	for button in [_restart_game_button, _new_random_game_button, _change_setup_button]:
		if button.get_parent() != host:
			button.reparent(host, false)
	_update_cockpit_navigation()


func _apply_cockpit_layout(layout: String) -> void:
	var chosen := "concept_b" if layout == "concept_b" else "concept_a"
	if chosen == _cockpit_layout:
		return
	_cockpit_layout = chosen
	_apply_cockpit_padding(not _active_live_mode.is_empty())
	var header_stats := chosen == "concept_b" and not _design_affordances_enabled
	var target: Control = _live_cockpit.header_slot if header_stats else _piece_state_module
	if _cockpit_stats.get_parent() != target:
		_cockpit_stats.reparent(target, false)
		if header_stats:
			target.move_child(_cockpit_stats, _cockpit_nav.get_index() + 1)
	_cockpit_stat_row.vertical = not header_stats and not _compact_cockpit_legend
	_cockpit_mode_title.visible = header_stats
	if not _active_live_mode.is_empty():
		_refresh_piece_control_strip()
		_set_live_4d_deck_active(true)
		_apply_responsive_layout()


func _update_cockpit_navigation() -> void:
	for divider in _cockpit_stat_dividers:
		divider.color = _style_manager.get_color(ShellStyleRolesScript.GRID_MINOR)
	_hold_piece_panel.set_show_empty_slot(_cockpit_nav.visible)
	_cockpit_stats.visible = _cockpit_nav.visible and not _explorer_cockpit.active
	_refresh_view_disclosure()
	_cockpit_play.set_pressed_no_signal(not _explorer_cockpit.active)
	_cockpit_explore.set_pressed_no_signal(_explorer_cockpit.active)
	for index in range(_cockpit_dimensions.size()):
		_cockpit_dimensions[index].set_pressed_no_signal(_active_live_mode == "live_%dd" % (index + 2))


# The game shows the View toggle in the view panel's header wherever camera
# controls exist: 3D and 4D, in Play and Explore. The Designer keeps its
# always-open authoring deck.
func _refresh_view_disclosure() -> void:
	if _live_view_control_strip == null:
		return
	var collapsible := not _design_affordances_enabled and _active_live_mode in [GameSetupSpecScript.MODE_3D, GameSetupSpecScript.MODE_4D]
	_live_view_control_strip.set_collapsible(collapsible)
	_live_view_control_strip.set_expanded(bool(_view_expanded[_view_disclosure_context()]) if collapsible else true)


func _view_disclosure_context() -> String:
	return "explore" if _explorer_cockpit != null and _explorer_cockpit.active else "play"


func _build_main_menu_screen(screen: Control) -> void:
	var panel := _make_menu_surface(screen, "MainMenuScroll")
	# panel -> surround -> fit box -> scroll
	_main_menu_scroll = panel.get_parent().get_parent().get_parent() as ScrollContainer
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", ShellDesignTokensScript.SPACE_6)
	margin.add_theme_constant_override("margin_top", ShellDesignTokensScript.SPACE_2)
	margin.add_theme_constant_override("margin_right", ShellDesignTokensScript.SPACE_6)
	margin.add_theme_constant_override("margin_bottom", ShellDesignTokensScript.SPACE_2)
	panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	# The explicit secondary setup action adds one menu row; compact spacing keeps
	# every primary command, including Quit, reachable in the supported viewport.
	layout.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_2)
	margin.add_child(layout)
	var title := Label.new()
	title.name = "MainMenuTitle"
	title.text = "Tet4D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = "AccentLabel"
	title.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_DISPLAY)
	layout.add_child(title)
	var subtitle := Label.new()
	subtitle.name = "MainMenuSubtitle"
	_main_menu_subtitle = subtitle
	subtitle.text = "A geometry instrument across two, three, and four dimensions."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.theme_type_variation = "SecondaryLabel"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_BODY)
	layout.add_child(subtitle)
	layout.add_child(_menu_group_header("PLAY"))
	var live_button := _make_command_card("Play", "Start the current setup immediately · defaults to 2D Standard 10 × 20", "Enter")
	live_button.pressed.connect(func() -> void:
		start_current_validated_setup()
	)
	layout.add_child(live_button)
	var live_2d_button := _make_command_card("Play 2D", "Plain bounded board · the best place to start", "2")
	live_2d_button.pressed.connect(func() -> void:
		start_current_validated_setup(GameSetupSpecScript.MODE_2D)
	)
	layout.add_child(live_2d_button)
	var live_3d_button := _make_command_card("Play 3D", "Plain bounded board · direct XY, XZ, and YZ rotations", "3")
	live_3d_button.pressed.connect(func() -> void:
		start_current_validated_setup(GameSetupSpecScript.MODE_3D)
	)
	layout.add_child(live_3d_button)
	var live_4d_button := _make_command_card("Play 4D", "Plain bounded board · W-slice view and camera recovery", "4")
	live_4d_button.pressed.connect(func() -> void:
		start_current_validated_setup(GameSetupSpecScript.MODE_4D)
	)
	layout.add_child(live_4d_button)
	var change_setup_button := _make_command_card("Change Setup", "Choose board, pieces, seed, speed, and controls for the next game", "C")
	change_setup_button.pressed.connect(func() -> void:
		open_game_setup(_game_setup_model.current_mode)
	)
	layout.add_child(change_setup_button)
	_design_menu_header = _menu_group_header("DESIGN")
	layout.add_child(_design_menu_header)
	var design_lab_button := _make_command_card("Design Laboratory", "Deterministic A/B style evaluation, evidence, capture, and nomination", "L")
	design_lab_button.pressed.connect(func() -> void:
		design_laboratory_requested.emit()
	)
	_design_lab_button = design_lab_button
	layout.add_child(design_lab_button)
	layout.add_child(_menu_group_header("LEARN"))
	var explorer_button := _make_command_card("Explorer", "Free 2D/3D/4D practice · no gravity", "E")
	explorer_button.pressed.connect(func() -> void: practice_requested.emit("dimension_4"))
	layout.add_child(explorer_button)
	var controls_button := _make_command_card("How to Play", "Mode-specific piece, camera, session, and navigation controls", "H")
	controls_button.pressed.connect(func() -> void:
		show_screen(SCREEN_CONTROLS)
	)
	layout.add_child(controls_button)
	var about_button := _make_command_card("About Tet4D", "What is playable, where topology lives, and current limits", "A")
	about_button.pressed.connect(func() -> void:
		show_screen(SCREEN_ABOUT)
	)
	layout.add_child(about_button)
	layout.add_child(_menu_group_header("SYSTEM"))
	var profiles := _make_command_card("Player profiles", "Guest, local history and optional sync", "P")
	_profile_card = profiles
	profiles.visible = not _design_affordances_enabled
	layout.add_child(profiles)
	var settings_button := _make_command_card("Settings", "Display, replay, diagnostics, and shell options", "S")
	settings_button.pressed.connect(func() -> void:
		show_screen(SCREEN_SETTINGS)
	)
	layout.add_child(settings_button)
	var advanced_button := _make_command_card("Advanced / Diagnostics", ADVANCED_MENU_DESCRIPTION_DESIGNER, "D")
	advanced_button.pressed.connect(func() -> void:
		show_screen(SCREEN_ADVANCED)
	)
	layout.add_child(advanced_button)
	_main_menu_advanced_button = advanced_button
	var quit_button := _make_command_card("Quit", "Close the Godot product shell", "Esc")
	quit_button.pressed.connect(_emit_quit_requested)
	layout.add_child(quit_button)
	_main_menu_focus_order = [live_button, live_2d_button, live_3d_button, live_4d_button, change_setup_button, design_lab_button, explorer_button, controls_button, about_button, profiles, settings_button, advanced_button, quit_button]
	# Keep the primary list readable without needing a tiny whole-menu scale.
	# Every command retains its full description in the existing tooltip.
	for command in _main_menu_focus_order:
		command.text = command.text.get_slice("\n", 0)
		# One line each, so a card is exactly as wide as its own text.
		command.autowrap_mode = TextServer.AUTOWRAP_OFF
		# Natural height too: a tall window centres the list instead of
		# stretching every card far past its text.
		command.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		command.custom_minimum_size.y = ShellDesignTokensScript.MENU_PRIMARY_COMMAND_MIN_HEIGHT
	_configure_main_menu_focus()
	_screen_focus_targets[SCREEN_MAIN_MENU] = live_button


func _build_advanced_screen(screen: Control) -> void:
	var panel := _make_menu_surface(screen, "AdvancedMenuScroll")
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 44)
	panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 18)
	margin.add_child(layout)
	var title := Label.new()
	title.name = "AdvancedMenuTitle"
	title.text = "Advanced / Diagnostics"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = "AccentLabel"
	title.add_theme_font_size_override("font_size", 30)
	layout.add_child(title)
	var description := Label.new()
	description.text = "Development inspection surfaces. Live play does not require these tools."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.theme_type_variation = "SecondaryLabel"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(description)
	var browser_button := _make_command_card("Replay Demos", "Inspect exported gameplay, topology, and endgame traces", "Enter")
	browser_button.pressed.connect(func() -> void:
		show_screen(SCREEN_BROWSER)
	)
	layout.add_child(browser_button)
	var diagnostics_button := _make_command_card("Diagnostics", "Inspect trace metadata, events, and shell state", "Down")
	diagnostics_button.pressed.connect(func() -> void:
		show_screen(SCREEN_DIAGNOSTICS)
	)
	layout.add_child(diagnostics_button)
	var back_button := _make_command_card("Back to Main Menu", "Return to primary play and learning actions", "Esc")
	back_button.pressed.connect(func() -> void:
		show_screen(SCREEN_MAIN_MENU)
	)
	layout.add_child(back_button)
	_advanced_replay_button = browser_button
	_advanced_diagnostics_button = diagnostics_button
	_advanced_back_button = back_button
	_apply_replay_demo_availability()


func _build_game_setup_screen(screen: Control) -> void:
	_game_setup_panel = GameSetupPanelScript.new()
	_fill_parent(_game_setup_panel)
	screen.add_child(_game_setup_panel)
	_game_setup_panel.visual_style_changed.connect(_apply_shell_style)
	_game_setup_panel.configure(_game_setup_model)
	_screen_focus_targets[SCREEN_GAME_SETUP] = _game_setup_panel.first_focus_control()
	_game_setup_panel.last_valid_changed.connect(func() -> void:
		_game_setup_store.save_last_validated(_game_setup_model)
	)
	_game_setup_panel.start_requested.connect(func(setup: Dictionary) -> void:
		_game_setup_store.save_last_validated(_game_setup_model)
		live_game_start_requested.emit(setup)
	)
	_game_setup_panel.back_requested.connect(func() -> void:
		show_screen(SCREEN_MAIN_MENU)
	)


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


func _build_settings_screen(screen: Control) -> void:
	var layout := VBoxContainer.new()
	_fill_parent(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	screen.add_child(layout)
	var navigation := _screen_nav("Settings")
	navigation.get_child(0).name = "SettingsScreenTitle"
	layout.add_child(navigation)
	_settings_screen_panel = SettingsPanelScript.new()
	_settings_screen_panel.compact_typography = false
	_settings_screen_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_screen_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_screen_panel.registry = _settings_registry
	_settings_screen_panel.set_store(_settings_store)
	_settings_screen_panel.set_style_manager(_style_manager)
	_wire_settings_panel(_settings_screen_panel)
	layout.add_child(_settings_screen_panel)
	_screen_focus_targets[SCREEN_SETTINGS] = _settings_screen_panel.first_focus_control()


func _build_controls_screen(screen: Control) -> void:
	var layout := VBoxContainer.new()
	_fill_parent(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	screen.add_child(layout)
	var nav := _screen_nav(CONTROLS_HELP_TITLE)
	_controls_title = nav.get_child(0) as Label
	layout.add_child(nav)
	_controls_scroll = ScrollContainer.new()
	_controls_scroll.name = "ControlsHelpScroll"
	_controls_scroll.focus_mode = Control.FOCUS_ALL
	ResponsivePanelPolicy.configure_scroll(_controls_scroll)
	layout.add_child(_controls_scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_theme_constant_override("h_separation", ReplayVisuals.PANEL_GAP)
	grid.add_theme_constant_override("v_separation", ReplayVisuals.PANEL_GAP)
	_controls_scroll.add_child(grid)
	_controls_grid = grid
	_controls_scroll.follow_focus = true
	_controls_scroll.resized.connect(_fit_controls_help_columns)
	grid.add_child(_control_mode_card("Replay", "Inspect exported traces frame by frame without moving pieces.", "replay"))
	grid.add_child(_control_mode_card("Live Plain 2D", "Best first play mode with classic movement, rotation, and drop.", "live_2d"))
	grid.add_child(_control_mode_card("Live Plain 3D", "Playable plain 3D with direct XY, XZ, and YZ plane rotations.", "live_3d"))
	grid.add_child(_control_mode_card("Live Plain 4D", "Playable plain 4D with W movement, six rotation planes, and camera recovery.", "live_4d"))
	grid.add_child(_control_mode_card("Explore 4D", "Practice 4D without gravity: the view turns in all six planes.", "explore_4d"))
	_screen_focus_targets[SCREEN_CONTROLS] = _controls_scroll


# One card fills the width when Help shows a single dimension; the full list
# keeps two columns when the screen is wide enough.
func _fit_controls_help_columns() -> void:
	if _controls_grid == null or _controls_scroll == null:
		return
	var narrow := _controls_scroll.size.x < ShellDesignTokensScript.MENU_MIN_WIDTH
	_controls_grid.columns = 1 if narrow or not _controls_help_scope.is_empty() else 2


func _apply_controls_help_scope(game_mode: String) -> void:
	_controls_help_scope = game_mode if _control_mode_cards.has(game_mode) else ""
	for mode in _control_mode_cards:
		var available: bool = str(mode) != "replay" or _design_affordances_enabled
		(_control_mode_cards[mode] as Control).visible = available and (_controls_help_scope.is_empty() or mode == _controls_help_scope)
	if _controls_title != null:
		_controls_title.text = CONTROLS_HELP_TITLE if _controls_help_scope.is_empty() else "%s · %s" % [CONTROLS_HELP_TITLE, CONTROLS_HELP_MODE_NAMES.get(_controls_help_scope, _controls_help_scope)]
	_fit_controls_help_columns()
	if _controls_scroll != null:
		_controls_scroll.scroll_vertical = 0


func controls_help_visible_modes() -> Array:
	var visible_modes: Array = []
	for mode in _control_mode_cards:
		if (_control_mode_cards[mode] as Control).visible:
			visible_modes.append(mode)
	return visible_modes


func _build_diagnostics_screen(screen: Control) -> void:
	var layout := VBoxContainer.new()
	_fill_parent(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	screen.add_child(layout)
	layout.add_child(_screen_nav("Diagnostics"))
	var scroll := ScrollContainer.new()
	scroll.name = "DiagnosticsContentScroll"
	ResponsivePanelPolicy.configure_scroll(scroll)
	layout.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	scroll.add_child(content)
	_diagnostics_screen_panel = DiagnosticsPanelScript.new()
	_diagnostics_screen_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diagnostics_screen_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_diagnostics_screen_panel)
	_event_screen_panel = EventListPanelScript.new()
	_event_screen_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_event_screen_panel.size_flags_vertical = Control.SIZE_FILL
	content.add_child(_event_screen_panel)


func _build_about_screen(screen: Control) -> void:
	var layout := VBoxContainer.new()
	_fill_parent(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", ReplayVisuals.PANEL_GAP)
	screen.add_child(layout)
	layout.add_child(_screen_nav("About / Demo Path"))
	_about_scroll = ScrollContainer.new()
	_about_scroll.name = "AboutScroll"
	_about_scroll.focus_mode = Control.FOCUS_ALL
	ResponsivePanelPolicy.configure_scroll(_about_scroll)
	layout.add_child(_about_scroll)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_about_scroll.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var label := Label.new()
	label.name = "AboutDemoLabel"
	label.text = ABOUT_DEMO_TEXT if _design_affordances_enabled else ABOUT_GAME_TEXT
	_about_label = label
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(label)
	_screen_focus_targets[SCREEN_ABOUT] = _about_scroll


func _screen_nav(title_text: String) -> HFlowContainer:
	var nav := HFlowContainer.new()
	nav.add_theme_constant_override("h_separation", ReplayVisuals.CONTROL_GAP)
	nav.add_theme_constant_override("v_separation", ReplayVisuals.CONTROL_GAP)
	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.theme_type_variation = "AccentLabel"
	nav.add_child(title)
	var menu_button := Button.new()
	menu_button.text = "Back to Main Menu"
	menu_button.pressed.connect(func() -> void:
		show_screen(SCREEN_MAIN_MENU)
	)
	nav.add_child(menu_button)
	var viewer_button := Button.new()
	viewer_button.text = "Viewer"
	viewer_button.pressed.connect(func() -> void:
		viewer_requested.emit()
	)
	nav.add_child(viewer_button)
	var diagnostics_button := Button.new()
	diagnostics_button.text = "Diagnostics"
	diagnostics_button.pressed.connect(func() -> void:
		show_screen(SCREEN_DIAGNOSTICS)
	)
	nav.add_child(diagnostics_button)
	var about_button := Button.new()
	about_button.text = "About"
	about_button.pressed.connect(func() -> void:
		show_screen(SCREEN_ABOUT)
	)
	nav.add_child(about_button)
	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.pressed.connect(func() -> void:
		show_screen(SCREEN_SETTINGS)
	)
	nav.add_child(settings_button)
	nav.add_child(_make_quit_button("Quit Application"))
	return nav


func _make_command_card(label_text: String, description: String, shortcut: String) -> Button:
	var button := Button.new()
	button.name = "CommandCard__%s" % label_text.replace(" ", "_").replace("/", "_")
	button.text = "%s        %s\n%s" % [label_text, shortcut, description]
	button.custom_minimum_size = Vector2(0, ShellDesignTokensScript.MENU_COMMAND_MIN_HEIGHT)
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_BODY)
	button.tooltip_text = "%s - %s" % [label_text, description]
	return button


func _make_quit_button(label_text: String) -> Button:
	var button := Button.new()
	button.name = "QuitApplicationButton"
	button.text = label_text
	button.pressed.connect(_emit_quit_requested)
	return button


func _emit_quit_requested() -> void:
	quit_requested.emit()


func _menu_group_header(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "SecondaryLabel"
	label.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_SECTION)
	return label


func _configure_linear_focus(controls: Array[Control]) -> void:
	if controls.is_empty():
		return
	for index in range(controls.size()):
		var control := controls[index]
		var previous := controls[(index - 1 + controls.size()) % controls.size()]
		var next := controls[(index + 1) % controls.size()]
		control.focus_mode = Control.FOCUS_ALL
		control.focus_neighbor_top = control.get_path_to(previous)
		control.focus_neighbor_left = control.get_path_to(previous)
		control.focus_neighbor_bottom = control.get_path_to(next)
		control.focus_neighbor_right = control.get_path_to(next)


func _inspector_section_header(label_text: String) -> Label:
	var label := Label.new()
	label.name = "InspectorSectionHeader__%s" % label_text.replace(" ", "_")
	label.text = label_text
	label.theme_type_variation = "AccentLabel"
	label.add_theme_font_size_override("font_size", 13)
	return label


func _build_basis_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Live4DBasisPanel"
	panel.theme_type_variation = "ViewportFrame"
	panel.set_meta("semantic_role", "interactive_button_panel")
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	var title := Label.new()
	title.text = "4D VIEW ACTIONS"
	title.theme_type_variation = "AccentLabel"
	content.add_child(title)
	_basis_indicator_label = Label.new()
	_basis_indicator_label.name = "Live4DBasisIndicator"
	_basis_indicator_label.text = str(_live_4d_basis_snapshot.get("text", ""))
	_basis_indicator_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_basis_indicator_label.theme_type_variation = "SecondaryLabel"
	content.add_child(_basis_indicator_label)
	var controls := HFlowContainer.new()
	controls.name = "Live4DBasisControls"
	controls.add_theme_constant_override("h_separation", 6)
	controls.add_theme_constant_override("v_separation", 6)
	content.add_child(controls)
	for spec in LiveInputContractScript.exact_camera_rotation_specs():
		for direction_key in [["negative_action", -1], ["positive_action", 1]]:
			var action_id := str(spec[direction_key[0]])
			var direction := int(direction_key[1])
			var plane := str(spec["plane"]).to_lower()
			var turn_label := "%s %s" % [str(spec["plane"]), "CCW" if direction < 0 else "CW"]
			var button := Button.new()
			button.name = "BasisButton__%s" % action_id
			button.text = "%s  %s" % [LiveInputContractScript.display_key(action_id), turn_label]
			button.tooltip_text = "Rotate the 4D presentation frame by an exact 90°; does not rotate the piece"
			button.set_meta("semantic_role", "action_button")
			button.pressed.connect(func() -> void: basis_turn_requested.emit(plane, direction))
			controls.add_child(button)
	return panel


func _control_mode_card(title_text: String, subtitle: String, mode: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "ControlModeCard__%s" % mode
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_FILL
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", ReplayVisuals.CONTROL_GAP)
	panel.add_child(content)
	var title := Label.new()
	title.text = title_text
	title.theme_type_variation = "AccentLabel"
	content.add_child(title)
	var description := Label.new()
	description.text = subtitle
	description.theme_type_variation = "SecondaryLabel"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(description)
	content.add_child(_make_control_hint_panel(mode, false, true))
	_control_mode_cards[mode] = panel
	return panel


func _make_control_hint_panel(mode: String, compact: bool = false, full_help: bool = false) -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.name = "ControlHintPanel__%s" % mode
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", ReplayVisuals.SPEED_GROUP_GAP)
	panel.set_meta("hint_compact", compact)
	panel.set_meta("hint_full_help", full_help)
	_update_control_hint_panel(panel, mode, false, "", compact)
	return panel


func _update_control_hint_panel(
	panel: VBoxContainer,
	mode: String,
	warning: bool = false,
	warning_text: String = "",
	compact: bool = false
) -> void:
	if panel == null:
		return
	compact = bool(panel.get_meta("hint_compact", compact))
	var groups := quick_control_hint_groups(mode) if compact else _control_hint_groups_for_mode(mode)
	if bool(panel.get_meta("hint_full_help", false)):
		groups = _full_control_hint_groups(mode)
	# The key is the rendered content, so a view turn, control-frame change or
	# rebinding rebuilds the panel and an unchanged gameplay refresh does not.
	var cache_key := JSON.stringify([mode, warning, warning_text, compact, groups])
	if str(panel.get_meta("hint_cache_key", "")) == cache_key:
		return
	panel.set_meta("hint_cache_key", cache_key)
	panel.set_meta("hint_mode", mode)
	panel.set_meta("hint_warning", warning)
	panel.set_meta("hint_compact", compact)
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	if warning and warning_text != "":
		var warning_label := Label.new()
		warning_label.name = "ControlHintWarning"
		warning_label.text = "GAME OVER · %s" % _game_over_reason_label(warning_text)
		warning_label.theme_type_variation = "WarningLabel"
		panel.add_child(warning_label)
	for group in groups:
		panel.add_child(_control_hint_group(group, compact))
	if is_inside_tree():
		_style_applier.apply_to_tree(panel, _style_manager)


# How to Play lists every control of a mode: the cockpit's passive help drops
# Fit/Reset View, Restart, navigation and the exact 4D view turns because
# buttons own them there, but the Help screen is where a player looks them up.
func _full_control_hint_groups(mode: String) -> Array:
	match mode:
		"live_2d", "live_3d":
			return LiveInputContractScript.control_hint_groups(mode, {}, _control_frame_snapshot)
		"live_4d":
			return LiveInputContractScript.control_hint_groups(mode, _live_4d_basis_snapshot, _control_frame_snapshot)
		"explore_4d":
			return LiveInputContractScript.explorer_help_groups(4)
		_:
			return replay_control_hint_groups()


func _control_hint_groups_for_mode(mode: String) -> Array:
	match mode:
		"live_2d":
			return LiveInputContractScript.cockpit_hint_groups("live_2d", {}, _control_frame_snapshot)
		"live_3d":
			return LiveInputContractScript.cockpit_hint_groups("live_3d", {}, _control_frame_snapshot)
		"live_4d":
			return LiveInputContractScript.cockpit_hint_groups("live_4d", _live_4d_basis_snapshot, _control_frame_snapshot)
		_:
			return replay_control_hint_groups()


func _control_hint_group(group: Dictionary, compact: bool) -> Control:
	if compact:
		var compact_row := HFlowContainer.new()
		compact_row.name = "ControlHintGroup__%s" % str(group.get("group", "")).replace(" ", "_")
		compact_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		compact_row.add_theme_constant_override("h_separation", 6)
		compact_row.add_theme_constant_override("v_separation", 4)
		var compact_title := Label.new()
		compact_title.name = "ControlHintSectionHeader"
		compact_title.text = str(group.get("group", ""))
		compact_title.theme_type_variation = "SecondaryLabel"
		compact_title.custom_minimum_size = Vector2(56, 20)
		compact_row.add_child(compact_title)
		for item in group.get("items", []):
			var keycap := Label.new()
			keycap.name = "ControlHintKeycap"
			keycap.text = str(item[0])
			keycap.custom_minimum_size = Vector2(52, 20)
			keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			keycap.theme_type_variation = "KeycapLabel"
			compact_row.add_child(keycap)
			var action := Label.new()
			action.name = "ControlHintAction"
			action.text = str(item[1])
			action.theme_type_variation = "DimLabel"
			compact_row.add_child(action)
		return compact_row
	var box := VBoxContainer.new()
	box.name = "ControlHintGroup__%s" % str(group.get("group", "")).replace(" ", "_")
	box.add_theme_constant_override("separation", 3)
	var title := Label.new()
	title.name = "ControlHintSectionHeader"
	title.text = str(group.get("group", ""))
	title.theme_type_variation = "SecondaryLabel"
	title.add_theme_font_size_override("font_size", 12 if compact else 13)
	box.add_child(title)
	if group.has("note"):
		var note := Label.new()
		note.name = "ControlHintNote"
		note.text = str(group.get("note", ""))
		note.theme_type_variation = "DimLabel"
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(note)
	for item in group.get("items", []):
		var row := HBoxContainer.new()
		row.name = "ControlHintRow"
		row.add_theme_constant_override("separation", 6)
		var keycap := Label.new()
		keycap.name = "ControlHintKeycap"
		keycap.text = str(item[0])
		keycap.custom_minimum_size = Vector2(70 if compact else 82, 20)
		keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		keycap.theme_type_variation = "KeycapLabel"
		row.add_child(keycap)
		var action := Label.new()
		action.name = "ControlHintAction"
		action.text = str(item[1])
		action.theme_type_variation = "DimLabel" if compact else "SecondaryLabel"
		action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(action)
		box.add_child(row)
	return box


func _fill_parent(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _apply_shell_style() -> void:
	if _background_rect != null:
		_background_rect.color = _style_manager.get_color(ShellStyleRolesScript.BACKGROUND_PRIMARY)
	if _game_viewport != null:
		_game_viewport.transparent_bg = false
		_game_viewport.get_world_3d()
	_style_applier.apply_to_tree(self, _style_manager)
	if _next_piece_panel != null:
		_next_piece_panel.set_style_manager(_style_manager)
	if _hold_piece_panel != null:
		_hold_piece_panel.set_style_manager(_style_manager)
	if _settings_panel != null:
		_settings_panel.apply_shell_style()
	if _settings_screen_panel != null:
		_settings_screen_panel.apply_shell_style()
	call_deferred("_layout_presentation_designer")


func _on_shell_window_size_changed() -> void:
	if not is_inside_tree():
		return
	call_deferred("_apply_responsive_layout")
	call_deferred("_remember_current_windowed_size")


func _apply_responsive_layout() -> void:
	_sync_design_resolution()
	_apply_shell_extents()
	_apply_safe_area_insets()
	call_deferred("_fit_main_menu")
	if _top_bar != null and _top_bar.visible:
		var available_width := maxf(0.0, _usable_overlay_rect(float(ReplayVisuals.OUTER_MARGIN)).size.x)
		_top_bar.custom_minimum_size.x = available_width
		ResponsivePanelPolicy.reflow_row(_top_bar, available_width)
	if _live_cockpit != null:
		var apparent := apparent_layout_size()
		if _cockpit_nav.visible:
			_apply_game_cockpit_constraints(apparent)
		else:
			_onboarding_panel.set_header_constraint(Vector2(INF, INF))
			_live_cockpit.set_available_size(size, apparent, _hud_density)
	_layout_presentation_designer()
	_layout_design_laboratory()
	# Container allocation settles after this callback. Re-apply once against
	# the final game-area rect so an already-open Designer follows a resize
	# instead of retaining the previous viewport's height for one layout epoch.
	call_deferred("_layout_presentation_designer")
	_log_geometry_diagnostics("responsive-compat")


func _apply_game_cockpit_constraints(apparent: Vector2) -> void:
	var compact_a := _cockpit_layout == "concept_a" and apparent.x < LiveCockpitScript.STANDARD_MIN_WIDTH
	if compact_a != _compact_cockpit_legend:
		_compact_cockpit_legend = compact_a
		_refresh_piece_control_strip()
	var compact_details := uses_compact_slice_labels()
	_cockpit_details_button.visible = compact_details
	_cockpit_status.visible = not compact_details
	for stat in _cockpit_stat_cells:
		if stat.vertical == compact_details:
			stat.vertical = not compact_details
			stat.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_2 if compact_details else 0)
	_cockpit_stat_row.vertical = _cockpit_layout == "concept_a" and not compact_a
	_piece_preview_row.columns = 2 if compact_a or (_uses_side_rail() and _active_live_mode != "live_2d") else 1
	_refresh_preview_details(_uses_side_rail() and not _active_live_mode.is_empty())

	var minimum := ReplayVisuals.supported_live_shell_minimum_size()
	var board_floor := ReplayVisuals.LIVE_4D_BODY_MIN_HEIGHT if _active_live_mode == "live_4d" else ReplayVisuals.LIVE_BODY_MIN_HEIGHT
	if compact_details:
		board_floor = maxi(board_floor, roundi(size.y * GraphicalLanguageConfigScript.number("cockpit.small_window.concept_b_4d_board_height_share")))
	var width := minf(minimum.x, size.x) - ReplayVisuals.OUTER_MARGIN * 2.0
	# Board allocation depends on the window constraint, never on a fitted
	# rail's current width. Leave room for an unscaled legend at the floor.
	width = minf(width - LiveCockpitScript.SIDE_RAIL_MIN_WIDTH - LiveCockpitScript.SIDE_RAIL_GAP, size.x * GraphicalLanguageConfigScript.number("cockpit.small_window.board_min_width_share"))
	_body_container.custom_minimum_size.x = maxf(width, 0.0)
	# The guide's height cap comes from the cockpit, which knows the board's
	# floor; only its width is bounded here.
	_onboarding_panel.set_header_constraint(Vector2(size.x - ReplayVisuals.OUTER_MARGIN * 2.0, INF))
	_live_cockpit.set_available_size(size, apparent, _hud_density, compact_a, board_floor)


# Shows the main menu at the largest scale that fits the window, never above
# its designed size and never below MENU_FIT_SCALE_FLOOR, under
# which it scrolls. Laid out wider when scaled down, its descriptions wrap
# less, so growing back is checked against the last scale that overflowed at
# this size, which keeps a wrap threshold from flipping it back and forth.
func _fit_main_menu() -> void:
	if _main_menu_fit == null or _main_menu_scroll == null or not _main_menu_scroll.is_visible_in_tree():
		return
	var content: Control = _main_menu_fit.content()
	var room := _main_menu_scroll.size
	if content == null or room.y <= 1.0:
		return
	if not room.is_equal_approx(_main_menu_fit_room):
		_main_menu_fit_room = room
		_main_menu_overflow_scale = 2.0
	if _fit_main_menu_subtitle(room.x / maxf(_main_menu_fit.fit_scale, 0.01)):
		call_deferred("_fit_main_menu")
		return
	var window_factor := 1.0
	if DisplayServer.get_name() != "headless":
		window_factor = menu_window_scale(Vector2(DisplayServer.window_get_size()) / maxf(DisplayServer.screen_get_scale(), 0.01))
	var readable_floor := clampf(MENU_READABLE_BODY_POINTS / (ShellDesignTokensScript.FONT_BODY * _ui_scale_factor * window_factor), ShellDesignTokensScript.MENU_FIT_SCALE_FLOOR, 1.0)
	var current: float = _main_menu_fit.fit_scale
	# Preserve readable text by reducing vertical gaps before shrinking the list.
	if ResponsivePanelPolicy.compact_vertical_gaps(content, true) > 0:
		call_deferred("_fit_main_menu")
		return
	var natural := content.get_combined_minimum_size().y
	# With room to spare the list magnifies to fill the window (up to the
	# configured factor) rather than sitting small in the middle; it stops
	# where its widest command would no longer fit across (the subtitle may
	# wrap).
	var fill_limit := float(ShellViewportLayout.text_scaling().get("main_menu", {}).get("maximum_fill_scale", 1.0))
	var upper := maxf(1.0, minf(fill_limit, floorf(room.x / maxf(_main_menu_command_width(), 1.0) * 100.0) / 100.0))
	_main_menu_fit.max_fit_scale = upper
	if current > upper:
		_main_menu_fit.fit_scale = upper
		call_deferred("_fit_main_menu")
		return
	var wanted := clampf(floorf(room.y / maxf(natural, 1.0) * 100.0) / 100.0, readable_floor, upper)
	if current < readable_floor:
		wanted = readable_floor
	elif natural * current > room.y:
		_main_menu_overflow_scale = minf(_main_menu_overflow_scale, current)
		wanted = minf(wanted, current - 0.01)
	elif wanted <= current or wanted >= _main_menu_overflow_scale:
		return
	wanted = maxf(wanted, readable_floor)
	if not is_equal_approx(wanted, current):
		_main_menu_fit.fit_scale = wanted
		call_deferred("_fit_main_menu")


# Menu and gameplay canvases magnify above their respective reference sizes.
# Compact windows reflow; both paths recompute explicit shell offsets
# because the persisted UI-scale transform changes the available logical extent.
func _apply_shell_extents() -> void:
	var viewport_size := get_viewport_rect().size
	var ui_scale := maxf(_ui_scale_factor, 0.01)
	var available := ShellViewportLayout.available_size(viewport_size, ui_scale)
	# Window.min_size owns the physical window floor. Reapplying that floor to
	# transformed Controls makes large text push the menu's scroll viewport
	# outside the real window instead of letting the content scroll within it.
	var minimum := ReplayVisuals.supported_live_shell_minimum_size() if not _active_live_mode.is_empty() else ReplayVisuals.supported_shell_minimum_size()
	custom_minimum_size = minimum.min(available)
	# The scene root also carries the desktop minimum. In an externally
	# constrained viewport its centered growth would otherwise shift every
	# child above the client area even though the HUD itself already fits.
	var parent_control := get_parent() as Control
	if parent_control != null:
		parent_control.custom_minimum_size = minimum.min(viewport_size)
	if _shell_root_margin != null:
		_shell_root_margin.custom_minimum_size = custom_minimum_size
	# The viewer screen and its outer column carry the same desktop minimum.
	# Left unclamped, the column stays 520 units tall in a shorter window and
	# runs the board and every helper panel off the bottom edge.
	var inner := available
	if _shell_root_margin != null:
		inner -= Vector2(
			_shell_root_margin.get_theme_constant("margin_left") + _shell_root_margin.get_theme_constant("margin_right"),
			_shell_root_margin.get_theme_constant("margin_top") + _shell_root_margin.get_theme_constant("margin_bottom")
		)
	inner = inner.max(Vector2.ZERO)
	if _viewer_screen != null:
		_viewer_screen.custom_minimum_size = _viewer_screen.custom_minimum_size.min(inner)
		if _viewer_screen.get_child_count() > 0 and _viewer_screen.get_child(0) is Control:
			var outer := _viewer_screen.get_child(0) as Control
			outer.custom_minimum_size = outer.custom_minimum_size.min(inner)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = available.x
	offset_bottom = available.y


func _sync_design_resolution() -> void:
	# Headless and child-SubViewport tests own their logical root size directly.
	# Importing the headless DisplayServer's synthetic window size would erase
	# the fixture constraint and make structural tests non-deterministic.
	if DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if window == null:
		return
	var window_pixels := Vector2(DisplayServer.window_get_size())
	if window_pixels.x <= 0.0 or window_pixels.y <= 0.0:
		return
	var target := ShellViewportLayout.design_resolution(window_pixels, DisplayServer.screen_get_scale(),
		_current_screen != SCREEN_VIEWER, MIN_MENU_WINDOW_SCALE)
	if window.content_scale_size != target:
		window.content_scale_size = target


# The single menu typography policy: logical font tokens are fixed, and this
# window-to-canvas factor follows whichever axis is tighter in both directions,
# so a shorter window shrinks menu text as surely as a narrower one. It is
# recomputed from the reference on every resize, never from the prior scale.
# Above the reference it grows sublinearly (config/shell_text_scaling.json).
static func menu_window_scale(window_points: Vector2) -> float:
	return ShellViewportLayout.menu_scale(window_points, MIN_MENU_WINDOW_SCALE)


# How much the shell is magnified for a window of this size in points: 1.0 up
# to the reference window, then proportional to whichever axis is tighter.
static func window_ui_scale(window_points: Vector2) -> float:
	return ShellViewportLayout.window_scale(window_points, DESIGN_REFERENCE_SIZE, 1.0)


# The responsive breakpoint domain is what the player actually sees, not the
# logical viewport. Under canvas_items stretch the logical extent is pinned to
# the design resolution, so `size` is constant across every window size and
# only moves with the UI-scale preference, which inverts the intent. Window
# client pixels are divided by the display scale so a HiDPI backing store does
# not read as a larger shell, then by the UI scale so a larger requested text
# size reaches constrained profiles earlier.
func apparent_layout_size() -> Vector2:
	if DisplayServer.get_name() == "headless":
		return size
	var window_pixels := Vector2(DisplayServer.window_get_size())
	if window_pixels.x <= 0.0 or window_pixels.y <= 0.0:
		return size
	return ShellViewportLayout.apparent_size(window_pixels, DisplayServer.screen_get_scale(),
		_ui_scale_factor, _current_screen != SCREEN_VIEWER, MIN_MENU_WINDOW_SCALE)


func _log_geometry_diagnostics(reason: String) -> void:
	if not _geometry_diagnostics_enabled and reason != "toggle":
		return
	var viewport_size := get_viewport_rect().size
	var parts := [
		"[ReplayHud geometry:%s]" % reason,
		"root=%s" % str(Rect2(global_position, size)),
		"left_panel=%s" % _rect_text(_left_panel),
		"body=%s" % _rect_text(_body_container),
		"game_area=%s" % _rect_text(_game_area),
		"right_inspector=%s" % _rect_text(_right_scroll),
		"bottom_bar=%s" % _rect_text(_bottom_panel),
		"viewport=%s" % str(viewport_size),
	]
	print(" ".join(parts))


func _rect_text(node: Control) -> String:
	if node == null:
		return "<null>"
	return str(_control_rect(node))


func _control_rect(node: Control) -> Rect2:
	if node == null:
		return Rect2()
	# Sizes stay in HUD units, as before, but include any scale applied inside
	# the HUD: a cockpit helper scaled to fit shows its size times that scale.
	var inner_scale := node.get_global_transform().get_scale() / get_global_transform().get_scale()
	return Rect2(node.global_position, node.size * inner_scale)


func _scroll_contract(scroll: ScrollContainer) -> Dictionary:
	if scroll == null:
		return {}
	var content := scroll.get_child(0) as Control if scroll.get_child_count() > 0 else null
	return {
		"visible": scroll.visible,
		"rect": _control_rect(scroll),
		"content_height": content.size.y if content != null else 0.0,
		"viewport_height": scroll.size.y,
		"vertical_scroll_enabled": scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED,
	}


func _panel_style_color(node: Control) -> Color:
	var style := _panel_style_box(node)
	return style.bg_color if style != null else Color.TRANSPARENT


func _panel_style_border_color(node: Control) -> Color:
	var style := _panel_style_box(node)
	return style.border_color if style != null else Color.TRANSPARENT


func _label_style_border_color(node: Control) -> Color:
	var style := node.get_theme_stylebox("normal") as StyleBoxFlat if node != null else null
	return style.border_color if style != null else Color.TRANSPARENT


func _panel_style_box(node: Control) -> StyleBoxFlat:
	if node == null:
		return null
	return node.get_theme_stylebox("panel") as StyleBoxFlat


func _collect_label_text(node: Node) -> String:
	if node == null:
		return ""
	var parts: Array = []
	_collect_label_text_into(node, parts)
	return " ".join(parts)


func _visible_direct_child_names(node: Node) -> Array:
	var names: Array = []
	if node == null:
		return names
	for child in node.get_children():
		if child is CanvasItem and not (child as CanvasItem).visible:
			continue
		names.append(str(child.name))
	return names


func _collect_label_text_into(node: Node, parts: Array) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label:
		parts.append((node as Label).text)
	for child in node.get_children():
		_collect_label_text_into(child, parts)


func _select_speed_no_signal(speed: float) -> void:
	if _speed_select == null:
		return
	for index in range(_speed_select.item_count):
		if absf(float(_speed_select.get_item_metadata(index)) - speed) < 0.01:
			_speed_select.select(index)
			return


func toggle_help() -> void:
	if _help_panel != null and _accessibility_policy.should_show_help_hints():
		_help_panel.visible = not _help_panel.visible


func _set_focus_mode_recursive(node: Node, focus_mode: FocusMode) -> void:
	if node == null:
		return
	if node is Button or node is OptionButton or node is HSlider:
		(node as Control).focus_mode = focus_mode
	for child in node.get_children():
		_set_focus_mode_recursive(child, focus_mode)


# The subtitle sets the card's width to its own one-line width when that fits
# the room, and wraps only in a window too narrow for it. Returns true when its
# width changed, so the caller lets layout settle before fitting the height.
func _fit_main_menu_subtitle(room_width: float) -> bool:
	if _main_menu_subtitle == null:
		return false
	var chrome := _main_menu_horizontal_chrome()
	var natural := _main_menu_natural_width() - chrome
	var wanted := ceilf(clampf(natural, 0.0, maxf(room_width - chrome, 0.0)))
	if is_equal_approx(_main_menu_subtitle.custom_minimum_size.x, wanted):
		return false
	_main_menu_subtitle.custom_minimum_size.x = wanted
	return true


# Padding and margins around the main menu list, in its unscaled units.
func _main_menu_horizontal_chrome() -> float:
	var chrome := ShellDesignTokensScript.SPACE_6 * 2.0
	var surround := _main_menu_fit.content() as MarginContainer
	var panel := _main_menu_subtitle.get_parent().get_parent().get_parent() as Control if _main_menu_subtitle != null else null
	if panel != null:
		chrome += panel.get_theme_stylebox("panel").get_minimum_size().x
	if surround != null:
		chrome += surround.get_theme_constant("margin_left") + surround.get_theme_constant("margin_right")
	return chrome


# The width the main menu needs with its subtitle on one line, unscaled.
func _main_menu_natural_width() -> float:
	if _main_menu_subtitle == null:
		return 0.0
	var font := _main_menu_subtitle.get_theme_font("font")
	var font_size := _main_menu_subtitle.get_theme_font_size("font_size")
	return font.get_string_size(_main_menu_subtitle.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + _main_menu_horizontal_chrome()


# The width the widest one-line command card needs, with the list's chrome.
func _main_menu_command_width() -> float:
	var widest := 0.0
	for command in _main_menu_focus_order:
		if command is Control and (command as Control).visible:
			widest = maxf(widest, (command as Control).get_combined_minimum_size().x)
	return widest + _main_menu_horizontal_chrome()
