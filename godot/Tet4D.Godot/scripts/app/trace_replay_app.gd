extends Node

class_name TraceReplayApp

signal live_feedback_events(events: Array)

# Ignore transient undersized board areas while the HUD is laying out.
const MIN_BOARD_VIEWPORT := Vector2(240.0, 120.0)
const LiveFeedbackRouterScript = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
var _live_feedback_router = LiveFeedbackRouterScript.new()
const CompletionGeometry = preload("res://scripts/presentation/feedback/live_completion_geometry.gd")
var _live_completion_geometry = CompletionGeometry.new()
var _live_feedback_snapshot_valid := false
const LiveFeedbackAudioScript = preload("res://scripts/presentation/audio/live_feedback_audio.gd")
var _live_feedback_audio

const BUNDLE_ROOT := "res://assets/tet4d_bundle"
const RuntimeConfig = preload("res://scripts/bundle/runtime_config.gd")
const P4SliceInspectorScript = preload("res://scripts/ui/p4_slice_inspector.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const TraceSceneRendererScript = preload("res://scripts/rendering/trace_scene_renderer.gd")
const CameraRigScript = preload("res://scripts/rendering/camera_rig.gd")
const CameraTuningScript = preload("res://scripts/presentation/camera_tuning.gd")
const AnimatedBackgroundScript = preload("res://scripts/rendering/animated_background.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")
const Tet4DCoreBridgeScript = preload("res://scripts/native/tet4d_core_bridge.gd")
const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const LiveLockDelayScript = preload("res://scripts/app/live_lock_delay.gd")
const SliceBasis4DScript = preload("res://scripts/presentation/slice_basis_4d.gd")
const ViewOrientationStatusScript = preload("res://scripts/presentation/view_orientation_status.gd")
const SliceLocalOrientationScript = preload("res://scripts/presentation/slice_local_orientation.gd")
const ControlFrameMappingScript = preload("res://scripts/presentation/control_frame_mapping.gd")
const GhostPieceModelScript = preload("res://scripts/presentation/ghost_piece_model.gd")
const PresentationProfileScript = preload("res://scripts/presentation/presentation_profile.gd")
const ShellPresentationPreferencesScript = preload("res://scripts/ui/settings/shell_presentation_preferences.gd")
const PhysicalKeyFallbackScript = preload("res://scripts/input/physical_key_fallback.gd")
const PersistentFileReplacementScript = preload("res://scripts/persistence/persistent_file_replacement.gd")

const MODE_REPLAY := "replay"
const MODE_LIVE_2D := "live_2d"
const MODE_LIVE_3D := "live_3d"
const MODE_LIVE_4D := "live_4d"
const LIVE_GAMEPLAY_ACTIONS := {
	MODE_LIVE_2D: [
			"live_move_left",
			"live_2d_move_left",
			"live_move_right",
			"live_2d_move_right",
			"live_rotate_cw",
			"live_2d_rotate_cw",
			"live_rotate_ccw",
			"live_2d_rotate_ccw",
			"live_soft_drop",
			"live_2d_soft_drop",
			"live_hard_drop",
			"live_2d_hard_drop",
			"live_hold",
		],
	MODE_LIVE_3D: [
			"live_3d_move_x_neg",
			"live_3d_move_x_pos",
			"live_3d_move_z_neg",
			"live_3d_move_z_pos",
			"live_3d_soft_drop",
			"live_hard_drop",
			"live_3d_hard_drop",
			"live_hold",
			"live_3d_rotate_xy_neg",
			"live_3d_rotate_xy_pos",
			"live_3d_rotate_xz_neg",
			"live_3d_rotate_xz_pos",
			"live_3d_rotate_yz_neg",
			"live_3d_rotate_yz_pos",
		],
	MODE_LIVE_4D: [
			"live_4d_move_x_neg",
			"live_4d_move_x_pos",
			"live_4d_move_z_neg",
			"live_4d_move_z_pos",
			"live_4d_move_w_neg",
			"live_4d_move_w_pos",
			"live_4d_soft_drop",
			"live_hard_drop",
			"live_4d_hard_drop",
			"live_hold",
			"live_4d_rotate_xy_neg",
			"live_4d_rotate_xy_pos",
			"live_4d_rotate_xz_neg",
			"live_4d_rotate_xz_pos",
			"live_4d_rotate_yz_neg",
			"live_4d_rotate_yz_pos",
			"live_4d_rotate_xw_neg",
			"live_4d_rotate_xw_pos",
			"live_4d_rotate_yw_neg",
			"live_4d_rotate_yw_pos",
			"live_4d_rotate_zw_neg",
			"live_4d_rotate_zw_pos",
			"view_xw_neg",
			"view_xw_pos",
			"view_zw_neg",
			"view_zw_pos",
			"view_zx_neg",
			"view_zx_pos",
		],
}
const DEFAULT_LIVE_GRAVITY_INTERVAL_SECONDS := 0.5
const LIVE_GRAVITY_INTERVAL_SECONDS := DEFAULT_LIVE_GRAVITY_INTERVAL_SECONDS
const LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS := 0.22
const LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS := 0.08
const LIVE_SOFT_DROP_REPEAT_INITIAL_DELAY_SECONDS := 0.08
const LIVE_SOFT_DROP_REPEAT_INTERVAL_SECONDS := 0.055

var _bundle: Dictionary = {}
var _display_mode := ReplayVisuals.default_display_mode()
var _diagnostics_visible := true
var _current_snapshot: Dictionary = {}
const INDICATOR_DRAG_THRESHOLD := 4.0
var _indicator_press := ""
var _indicator_origin := Vector2.ZERO
var _mouse_orbiting := false
var _mouse_panning := false
var _inspection := {}
var _pending_fit_view := false
var _presentation_profile_revision := 0
var _presentation_layout_guard_revision := 0
var _presentation_layout_guard_active := false
var _mode := ""
var _retained_live_navigation_mode := ""
var _retained_live_navigation_paused := false
var _launch_view_path := "user://launch_view.cfg"
var _waiting_to_start := false
class LiveModeState:
	var paused := false
	var session_started := false
	# A game set aside by a change of dimension; empty when there is none.
	var parked := {}
	var last_rotation_label := "none"
	var last_rotation_status := "none"

var _live_modes := {
	MODE_LIVE_2D: LiveModeState.new(),
	MODE_LIVE_3D: LiveModeState.new(),
	MODE_LIVE_4D: LiveModeState.new(),
}
var _live_4d_basis = SliceBasis4DScript.identity()
var _live_4d_local_orientation = SliceLocalOrientationScript.new()
# Camera-relative translation is the default in 2D/3D/4D; absolute is an explicit setup preference.
var _translation_frame := ControlFrameMappingScript.FRAME_RELATIVE
var _rotation_frame := ControlFrameMappingScript.FRAME_RELATIVE
var _explore_frame_store = preload("res://scripts/persistence/explore_frame_store.gd").new()
var _published_legend_directions := {}
var _published_legend_depths := {}
var _control_frame_presentation_key := ""
var _live_tick_accumulator := 0.0
var _live_lock_delay = LiveLockDelayScript.load_config()
var _live_gravity_interval_seconds := DEFAULT_LIVE_GRAVITY_INTERVAL_SECONDS
var _active_live_setup: Dictionary = {}
var _practice
var _practice_neighbors := false
var _explorer_repeat_state: Dictionary = {}
# View keys held down: physical key -> {command, elapsed}.
var _held_view_keys := {}
var _view_status := ""
var _explorer_window_focused := true
# Movement keys pressed together with Alt or Cmd: their plain hold must not
# move the piece, whichever key is released first.
var _chorded_held: Dictionary = {}
# Inspected canonical coordinate on the hidden axis; -1 follows the object.
var _practice_slice := -1
var _live_repeat_elapsed := {
	"move_left": 0.0,
	"move_right": 0.0,
	"move_x_neg": 0.0,
	"move_x_pos": 0.0,
	"move_z_neg": 0.0,
	"move_z_pos": 0.0,
	"move_w_neg": 0.0,
	"move_w_pos": 0.0,
	"soft_drop": 0.0,
}
var _live_repeat_next := {
	"move_left": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_right": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_x_neg": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_x_pos": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_z_neg": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_z_pos": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_w_neg": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"move_w_pos": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS,
	"soft_drop": LIVE_SOFT_DROP_REPEAT_INITIAL_DELAY_SECONDS,
}
var _live_repeat_held := {
	"move_left": false,
	"move_right": false,
	"move_x_neg": false,
	"move_x_pos": false,
	"move_z_neg": false,
	"move_z_pos": false,
	"move_w_neg": false,
	"move_w_pos": false,
	"soft_drop": false,
}
# Keycodes the shell claims by printed character, plus the actions currently
# held through a positional fallback. Both exist so external keyboards on
# handheld targets drive the same action IDs as a desktop keyboard.
var _physical_fallback_bound: Dictionary = {}
var _physical_fallback_held: Dictionary = {}
var _live_bridge = Tet4DCoreBridgeScript.new()
var _ghost_model = GhostPieceModelScript.new()
var _ghost_enabled := true
var _ghost_semantic_revision := ""
var _ghost_query_count := 0
var _presentation_profile = PresentationProfileScript.canonical_defaults()

@export_enum("godot_game", "godot_designer") var product_id := "godot_game"

var _world_root: Node3D
var _live_4d_presentation_root: Node3D
var _p4_inspector: P4SliceInspectorScript
var _renderer: TraceSceneRenderer
var _camera_rig: CameraRig
var _world_environment: WorldEnvironment
var _last_layout_viewport_size := Vector2.ZERO
# Keep this dynamically typed and construct it through AnimatedBackgroundScript.
# `global_script_class_cache.cfg` is ignored generated state, so a checkout may
# legitimately have a stale cache that predates this component. A global-class
# annotation here would make the whole application controller fail to parse and
# leave the otherwise visible main menu inert until the editor refreshes metadata.
var _animated_background
@onready var _hud: ReplayHud = get_parent().get_node("ReplayHud") as ReplayHud


func _ready() -> void:
	# Input can arrive before deferred scene construction completes. Register the
	# action contract synchronously so every input callback sees a valid map.
	_ensure_input_map()
	call_deferred("_deferred_ready")


func _deferred_ready() -> void:
	var school := not _is_designer_product() and preload("res://scripts/history/tet4d_api.gd").pilot_enabled()
	_players = preload("res://scripts/history/player_store.gd").new("user://school-pilot" if school else "user://players")
	if school:
		_players.active = ""
		get_tree().auto_accept_quit = false
	_account = preload("res://scripts/history/account_session.gd").new()
	_sync = preload("res://scripts/history/history_sync.gd").new()
	add_child(_account)
	_account.school_mode = school
	_account.setup(_players)
	add_child(_sync)
	_sync.setup(_players,_account)
	_history = preload("res://scripts/history/activity_recorder.gd").new(_players)
	_history.completed.connect(_sync.enqueue)
	_wire_hud()
	_hud.configure_product_ui()
	_build_world_in_game_viewport()
	if not _is_designer_product() and "--p4-prototype" in OS.get_cmdline_user_args():
		_install_p4_inspector()
	_configure_product_tools()
	_renderer.set_slice_spacing(GraphicalLanguageConfigScript.number("cockpit.board.slice_gutter_scale"), GraphicalLanguageConfigScript.number("cockpit.board.slice_label_side_pad"))
	_renderer.set_display_mode(_display_mode)
	_apply_world_palette(_display_mode)
	_hud.set_display_mode(_display_mode)
	_hud.apply_shell_settings()
	_load_bundle()
	_live_completion_geometry.bind_router(_live_feedback_router)
	_initialize_live_audio()
	if not _is_designer_product():
		if _p4_inspector == null or "--p4-overlap-drill" not in OS.get_cmdline_user_args() or not _start_p4_overlap_drill():
			if school:
				_hud.profile_dialog.launch.connect(_open_launch_view)
				_hud.profile_dialog.open()
			else:
				_open_launch_view()


func _install_p4_inspector() -> void:
	_p4_inspector = P4SliceInspectorScript.new()
	_hud.install_p4_slice_inspector(_p4_inspector, _renderer, _camera_rig.get_node("Camera3D"))
	_p4_inspector.view_changed.connect(_set_p4_view)


func _start_p4_overlap_drill() -> bool:
	var shape := BoardExtentContractV1.canonical_default_shape(MODE_LIVE_4D)
	var setup := {
		"schema_version": 2, "contract_version": 1, "mode": MODE_LIVE_4D,
		"board_preset_id": "p4_overlap_drill", "board_shape": shape,
		"piece_set_id": "standard_4d_5", "random_mode": "fixed_seed", "seed": 1337,
		"initial_speed_level": 1,
		"topology_profile": {"contract_version": 1, "rank": 4, "dimensions": shape, "seams": []},
	}
	if not _start_configured_live_game(setup, false, true):
		return false
	# Prepare a real native board using the same legal commands as ordinary
	# Play. The final spawn waits at Ready until the player presses Start.
	for command in ["move_w_neg", "hard_drop", "move_w_pos", "hard_drop", "hard_drop"]:
		_live_command(MODE_LIVE_4D, command)
	_hud._set_onboarding_visible(false)
	return true


func _open_launch_view() -> void:
	var selection := ConfigFile.new()
	var view := "play"
	var mode_name := MODE_LIVE_2D
	if selection.load(_launch_view_path) == OK:
		var saved_view = selection.get_value("launch", "view", "")
		var saved_mode = selection.get_value("launch", "mode", "")
		if saved_view in ["play", "explore"] and _live_modes.has(saved_mode):
			view = saved_view
			mode_name = saved_mode
	if view == "explore":
		_start_practice(_live_dimension(mode_name), false)
		if _practice != null:
			return
		mode_name = MODE_LIVE_2D
	_start_ordinary_live_mode(mode_name, false, true)


func _remember_launch_view(view: String) -> void:
	if _is_designer_product():
		return
	var selection := ConfigFile.new()
	selection.set_value("launch", "view", view)
	selection.set_value("launch", "mode", _mode)
	var result := PersistentFileReplacementScript.write_text(_launch_view_path, selection.encode_to_text(), true)
	if not bool(result.get("ok", false)):
		push_warning("Could not save the last cockpit view: %s" % result.get("detail", ""))


func _is_designer_product() -> bool:
	return product_id == "godot_designer"


func _set_p4_view(view: int) -> void:
	_renderer.experimental_4d_view = view
	_refresh_live_4d_presentation(true)
	_fit_view()


func _update_p4_visibility() -> void:
	if _p4_inspector == null:
		return
	var show_prototype := _mode == MODE_LIVE_4D and _practice == null and _is_live_viewer_active()
	if not show_prototype and _p4_inspector.visible:
		_p4_inspector.reset()
		_renderer.experimental_4d_view = TraceCoordinateMapper.View4D.W_SLICES
		_renderer.reset_live_4d_fit_envelope()
	_p4_inspector.visible = show_prototype


func _process(delta: float) -> void:
	if _account != null and _account.school_mode and is_instance_valid(_hud.profile_dialog) and _hud.profile_dialog.visible: return
	_history_tick()
	if _hud != null and _hud.visiting_game_settings():
		if _renderer != null and _renderer.endgame_active():
			_renderer._release_suspended = true
		return
	if _renderer != null and _renderer.endgame_active():
		_renderer._release_suspended = not _is_live_mode() or _live_mode_paused() or not _explorer_window_focused or (_hud != null and _hud.live_interaction_owns_input())
	_update_p4_visibility()
	if _pending_fit_view:
		_fit_view()
	if _mode in [MODE_LIVE_2D, MODE_LIVE_3D, MODE_LIVE_4D]:
		_publish_legend_screen_directions()
	_process_held_view_keys(delta)
	_publish_view_status()
	if _practice != null:
		_process_explorer_input_repeat(delta)
		return
	_sync_live_feedback_suspension()
	if _is_live_mode():
		if not _live_mode_paused() and not _live_snapshot_game_over():
			if _hud != null and _hud.onboarding_suspends_live_gameplay():
				# Onboarding observes tutorial interaction outside this timing loop.
				# Preserve the current gravity phase; no elapsed guide time becomes a
				# native tick or a latent catch-up after dismissal.
				_reset_live_repeat_state()
				return
			if _hud != null and _hud.live_interaction_owns_input():
				_reset_live_repeat_state()
			else:
				_process_live_input_repeat(delta)
			_live_tick_accumulator += delta
			if _live_tick_accumulator >= _live_gravity_interval_seconds:
				_live_tick_accumulator = _time_past_due(_live_tick_accumulator, _live_gravity_interval_seconds, _live_gravity_interval_seconds)
				_live_command(_mode, "tick", "gravity")
		return
	_process_viewer(delta)


# A frame rarely ends exactly when a step is due. The time past it counts toward
# the next step, so speed does not depend on the frame rate. Whole steps missed
# in one long frame are dropped rather than played in a burst.
static func _time_past_due(elapsed: float, due: float, interval: float) -> float:
	return fmod(elapsed - due, interval)


func _begin_camera_action(event: InputEvent) -> bool:
	if not event is InputEventKey or not _explorer_window_focused or _camera_rig == null:
		return false
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return false
	if not _is_live_mode() or not event.is_action_pressed("live_inspect", false, true):
		return false
	if _inspection.is_empty():
		_inspection = _capture_view()
	return true


func _capture_view() -> Dictionary:
	return {
		"pose": _camera_rig.capture_inspection_pose(),
		"yaw": _live_4d_local_orientation.local_yaw,
		"pitch": _live_4d_local_orientation.local_pitch,
		"viewport": _hud.board_viewport_size(),
		"pending_fit": _pending_fit_view,
	}


func _end_inspection(restore: bool = true) -> void:
	_cancel_indicator()
	if _inspection.is_empty():
		return
	var saved := _inspection
	_inspection = {}
	_mouse_orbiting = false
	_mouse_panning = false
	if restore:
		_restore_view(saved)


func _restore_view(saved: Dictionary) -> void:
	if _mode == MODE_LIVE_4D:
		_set_live_4d_local_orientation(saved.yaw, saved.pitch)
	_camera_rig.restore_inspection_pose(saved.pose)
	_pending_fit_view = saved.pending_fit
	if saved.viewport != _hud.board_viewport_size():
		_fit_view()
	elif _mode == MODE_LIVE_4D and not _pending_fit_view:
		_renderer.set_live_4d_fit_frame(_camera_rig.fitted_view_frame())
	_refresh_control_frame_presentation()
	_refresh_camera_status()


func _cancel_indicator() -> void:
	_indicator_press = ""
	if _camera_rig != null:
		_camera_rig.highlight_indicator("")


func _route_indicator(event: InputEventMouse) -> bool:
	if _practice != null or _mode not in [MODE_LIVE_3D, MODE_LIVE_4D] or _camera_rig == null:
		return false
	var rect := _hud.game_viewport_global_rect()
	if not rect.has_point(event.position) or _hud.overlay_contains_global_point(event.position) or _hud.live_interaction_owns_input():
		_cancel_indicator()
		if event is InputEventMouseButton and not event.pressed and event.button_index == LiveInputContractScript.CAMERA_ORBIT_BUTTON:
			_mouse_orbiting = false
		return false
	if _mouse_orbiting or _mouse_panning:
		_cancel_indicator()
		return false
	var pixel := _hud.game_viewport_render_delta(event.position - rect.position)
	var view: String = _camera_rig.indicator_view_at(pixel)
	if event is InputEventMouseMotion:
		_camera_rig.highlight_indicator(view)
		if _indicator_press.is_empty():
			return false
		var delta := event.position - _indicator_origin
		if delta.length() > INDICATOR_DRAG_THRESHOLD:
			_cancel_indicator()
			_mouse_orbiting = true
			_note_guide_action("camera_orbit")
			var motion := InputEventMouseMotion.new()
			motion.relative = delta
			_handle_camera_input(motion)
		return true
	if not event is InputEventMouseButton or event.button_index != LiveInputContractScript.CAMERA_ORBIT_BUTTON or event.double_click:
		_cancel_indicator()
		return false
	if event.pressed:
		_indicator_press = view
		_indicator_origin = event.position
		return not view.is_empty()
	if _indicator_press.is_empty():
		return false
	var activate := _indicator_press == view and event.position.distance_to(_indicator_origin) <= INDICATOR_DRAG_THRESHOLD
	_cancel_indicator()
	if activate:
		_hud.camera_preset_requested.emit(view)
	return true


func _input(event: InputEvent) -> void:
	if _account != null and _account.school_mode and is_instance_valid(_hud.profile_dialog): _hud.profile_dialog.activity()
	if _account != null and _account.school_mode and is_instance_valid(_hud.profile_dialog) and _hud.profile_dialog.visible: return
	if not _inspection.is_empty() and event is InputEventKey and event.is_action_released("live_inspect"):
		_end_inspection()
		get_viewport().set_input_as_handled()
		return
	if _p4_inspector != null and _is_live_viewer_active() and _p4_inspector.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if _hud != null and _hud.handle_window_mode_shortcut(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_track_physical_fallback(event)
		_track_chorded_keys(event)
		_track_held_view_keys(event)
	if _hud != null and _hud.handle_main_menu_shortcut(event):
		get_viewport().set_input_as_handled()
		return
	if not _is_live_viewer_active():
		return
	if event is InputEventMouse and _route_indicator(event):
		get_viewport().set_input_as_handled()
		return
	if (
		_hud != null
		and (event is InputEventMouseButton or event is InputEventMouseMotion)
		and _hud.overlay_contains_global_point(event.position)
	):
		# Leave the event available to Godot GUI dispatch while preventing the
		# compact overlay from also orbiting, panning, zooming, or hard-dropping.
		return
	if _hud != null and _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return
	if _event_is_escape(event) and _hud != null and _hud.dismiss_controls_notice():
		get_viewport().set_input_as_handled()
		return
	if _hud != null and _event_action_pressed_once(event, ["shell_help"]):
		_hud.open_help()
		get_viewport().set_input_as_handled()
		return
	if _mode != MODE_LIVE_4D and _hud != null and _event_action_pressed_once(event, ["replay_toggle_help"]):
		# H is reserved on 2D and 3D boards; say once where Help and hints went.
		_hud.offer_controls_notice("help_key")
	if _begin_camera_action(event):
		get_viewport().set_input_as_handled()
		return
	if _claim_explorer_movement_input(event) or _claim_explorer_accept_input(event):
		return
	if _practice == null and _handle_live_view_input(event):
		get_viewport().set_input_as_handled()
		return
	if _is_live_mode() and _event_is_camera_mouse_input(event) and _mouse_event_in_game_viewport(event):
		_handle_camera_input(event)
		get_viewport().set_input_as_handled()
		return
	if _is_live_mode() and _practice == null and not _waiting_to_start and _event_is_space_pressed_once(event):
		_handle_live_space_hard_drop()
		get_viewport().set_input_as_handled()


# Reserve movement and rotation before GUI focus navigation (2D rotates with
# the arrows), including releases and OS echo.
# Fresh presses still use the same descriptor-driven dispatcher and held timers.
func _claim_explorer_movement_input(event: InputEvent) -> bool:
	if _practice == null or not _explorer_window_focused or not event is InputEventKey or _text_field_has_focus():
		return false
	var matching := event.duplicate() as InputEventKey
	matching.pressed = true
	matching.echo = false
	for spec in LiveInputContractScript.explorer_profile(_practice.dimension()).input_actions:
		# Alt+arrows pan; unclaimed, they would move keyboard focus instead.
		if (spec.kind in ["move", "rotate"] or str(spec.command).begins_with("pan_")) and _event_action_pressed(matching, [spec.action], spec.get("exact", false)):
			_handle_explorer_input(event)
			get_viewport().set_input_as_handled()
			return true
	return false


# Enter and Space press a control that shows keyboard focus. Otherwise the board
# owns them, so a button last clicked with the mouse is never pressed again.
func _claim_explorer_accept_input(event: InputEvent) -> bool:
	if _practice == null or not _explorer_window_focused or not _event_is_accept_key(event) or _control_shows_focus():
		return false
	_handle_explorer_input(event)
	get_viewport().set_input_as_handled()
	return true


func _event_is_accept_key(event: InputEvent) -> bool:
	return event is InputEventKey and event.is_pressed() and not _event_has_chord(event) and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]


func _control_shows_focus() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus != null and focus.has_focus(true)


func _text_field_has_focus() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


# One descriptor-driven dispatcher; movement, Enter and Space reserve pre-GUI ownership.
# Remaining actions reach it through unhandled input.
func _handle_explorer_input(event: InputEvent) -> bool:
	if not _explorer_window_focused or not _is_live_viewer_active() or _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return false
	if _event_is_accept_key(event) and _control_shows_focus():
		return false
	var profile: Dictionary = LiveInputContractScript.explorer_profile(_practice.dimension())
	for spec in profile.input_actions:
		if not _event_action_pressed_once(event, [spec.action], spec.get("exact", false)):
			continue
		if spec.get("repeat", false):
			_explorer_repeat_state[spec.action] = {"started": false, "elapsed": 0.0, "next": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS}
		_dispatch_explorer_intent(spec)
		if spec.get("held", false):
			_hold_view_key(event, spec.command)
		get_viewport().set_input_as_handled()
		return true
	if _event_action_pressed_once(event, ["mode_toggle_replay_live"]):
		_practice_action("dimension_%d" % _live_dimension(_next_play_mode(_mode)))
		return true
	if _event_is_escape(event):
		_return_to_main_menu()
		return true
	return false


func _dispatch_explorer_intent(spec: Dictionary) -> void:
	var command: String = spec.command
	if spec.kind == "rotate" and _inspection.is_empty():
		_flash_legend_plane(command.get_slice("_", 1), false)
	# Keys, panel buttons and glyphs all pass here, so a 2D turn keeps its board
	# direction on every route.
	if spec.get("relative", false) and (spec.kind != "rotate" or LiveInputContractScript.rotation_follows_view(_practice.dimension())):
		var mapping = _control_frame_mapping(_practice.dimension())
		if spec.kind == "rotate":
			command = mapping.rotation_command(command, _rotation_frame)
		else:
			command = mapping.translation_command(command, _translation_frame)
	_practice_action(command)


func _process_explorer_input_repeat(delta: float) -> void:
	if not _explorer_window_focused or not _is_live_viewer_active() or _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return
	if _explorer_repeat_state.is_empty(): return
	var profile: Dictionary = LiveInputContractScript.explorer_profile(_practice.dimension())
	for axis in profile.axes:
		if not axis.repeat: continue
		var negative := _any_action_pressed([axis.negative_action])
		var positive := _any_action_pressed([axis.positive_action])
		for prefix in ["negative_", "positive_"]:
			var action: String = axis[prefix + "action"]
			var held: bool = negative if prefix == "negative_" else positive
			if not held:
				_explorer_repeat_state.erase(action)
				continue
			if not _explorer_repeat_state.has(action): continue # A fresh handled press arms repeats.
			var state: Dictionary = _explorer_repeat_state[action]
			if negative and positive or not state.started:
				state.started = not (negative and positive)
				state.elapsed = 0.0
				state.next = LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS
				continue
			state.elapsed += delta
			if state.elapsed < state.next: continue
			state.elapsed = _time_past_due(state.elapsed, state.next, LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS)
			state.next = LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS
			_dispatch_explorer_intent({"command": axis[prefix + "command"], "kind": "move", "relative": axis.relative})


func _unhandled_input(event: InputEvent) -> void:
	if _account != null and _account.school_mode and is_instance_valid(_hud.profile_dialog) and _hud.profile_dialog.visible: return
	var leaves_help := _hud != null and _hud.current_screen() == ReplayHud.SCREEN_CONTROLS and _event_action_pressed_once(event, ["shell_help"])
	if _hud != null and (_event_is_escape(event) or leaves_help) and _hud.close_game_settings():
		get_viewport().set_input_as_handled()
		return
	if _hud != null and _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return
	if _is_live_mode() and not _is_live_viewer_active():
		if _event_action_pressed(event, ["quit", "replay_quit"]) or _event_is_escape(event):
			_return_to_main_menu()
		return
	if _practice != null:
		_handle_explorer_input(event)
		return
	if _is_live_mode():
		if not _handle_live_input(event):
			_handle_camera_input(event)
		return
	_handle_viewer_input(event)


func _handle_camera_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var camera_control := LiveInputContractScript.camera_control_for_button(event.button_index)
		if event.pressed and camera_control in ["camera_orbit", "camera_pan", "camera_zoom"]:
			_history.action(camera_control)
			if camera_control == "camera_zoom" and _camera_rig != null:
				_history.travel("zoom",log(_camera_rig.zoom_sensitivity))
			_note_guide_action(camera_control)
		if camera_control == "camera_orbit":
			if event.pressed and event.double_click:
				_mouse_orbiting = false
				_mouse_panning = false
				# 2D: a full reset to the flat view; 3D/4D: framing-only Fit.
				if _mode == MODE_LIVE_2D:
					_reset_view()
				else:
					_fit_view()
				return
			_mouse_orbiting = event.pressed
		elif camera_control == "camera_pan":
			_mouse_panning = event.pressed
		elif camera_control == "camera_zoom" and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			if _camera_rig != null:
				_camera_rig.zoom(-1.0)
				_refresh_camera_status()
		elif camera_control == "camera_zoom" and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			if _camera_rig != null:
				_camera_rig.zoom(1.0)
				_refresh_camera_status()
	elif event is InputEventMouseMotion:
		if _mouse_orbiting:
			if _camera_rig != null:
				var sensitivity := float(_camera_rig.presentation_snapshot().get("sensitivity_factor",1.0))
				var turned := rad_to_deg(event.relative.length()*_camera_rig.orbit_sensitivity*sensitivity)
				_history.travel("orbit",turned)
			if _mode == MODE_LIVE_4D:
				_apply_live_4d_orientation_drag(event.relative)
			elif _camera_rig != null:
				_camera_rig.orbit(event.relative)
				_refresh_camera_status()
		elif _mouse_panning:
			_history.travel("pan",(event.relative / get_viewport().get_visible_rect().size).length())
			if _camera_rig != null:
				# Input is in root-viewport units; the camera consumes render pixels.
				# Convert at the real surface boundary without changing pan signs.
				var render_delta: Vector2 = _hud.game_viewport_render_delta(event.relative) if _hud != null else event.relative
				_camera_rig.pan_screen(render_delta)
				_refresh_camera_status()


func _event_is_camera_mouse_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return _mouse_orbiting or _mouse_panning
	if event is InputEventMouseButton:
		return LiveInputContractScript.is_camera_button(event.button_index)
	return false


func _mouse_event_in_game_viewport(event: InputEvent) -> bool:
	if _hud == null:
		return false
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return false
	var rect := _hud.game_viewport_global_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return false
	return rect.has_point(event.position)


func _handle_live_input(event: InputEvent) -> bool:
	if _waiting_to_start and _event_action_pressed_once(event, ["ui_accept"]):
		_reset_playback()
		return true
	if _event_action_pressed_once(event, ["mode_toggle_replay_live"]):
		_select_play_dimension(_next_play_mode(_mode))
		return true
	# Presentation only: allowed while paused or over, never touches gameplay.
	# A held key repeats, one step at a time.
	if _event_action_pressed(event, ["live_locked_opacity_down", "live_locked_opacity_up"], false, true):
		_hud.step_locked_cell_opacity(1 if _event_action_pressed(event, ["live_locked_opacity_up"], false, true) else -1)
		return true
	if _event_action_pressed(event, ["live_pause", _mode + "_pause"]):
		_toggle_live_pause(_mode)
		return true
	var reset_action := "live_reset" if _mode == MODE_LIVE_2D else _mode + "_reset"
	if _event_action_pressed_once(event, [reset_action]):
		_reset_live(_mode)
		return true
	if _mode == MODE_LIVE_4D:
		if _event_is_escape(event):
			_return_to_main_menu()
			return true
	else:
		if event.is_action_pressed("quit"):
			_return_to_main_menu()
			return true
	var gameplay_actions: Array = LIVE_GAMEPLAY_ACTIONS[_mode]
	if _live_mode_paused() or _live_snapshot_game_over():
		return _event_action_pressed(event, gameplay_actions)
	for action: String in gameplay_actions:
		if not action.begins_with("live_") or not _event_action_pressed_once(event, [action]):
			continue
		var command := action.trim_prefix(_mode + "_") if action.begins_with(_mode + "_") else action.trim_prefix("live_")
		if command.begins_with("move_"):
			_dispatch_live_control_intent(_mode, command)
		elif _mode != MODE_LIVE_2D and command.begins_with("rotate_"):
			_dispatch_live_rotation_intent(_mode, command)
		else:
			_dispatch_live_command(_mode, command)
		return true
	return false


# Play's VIEW keys, read from the same VIEW rows as the VIEW panel and Help.
# Runs before GUI dispatch, so a focused control never swallows a view key;
# a focused text field keeps its typing.
func _handle_live_view_input(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventAction):
		return false
	if _text_field_has_focus():
		return false
	if event is InputEventKey and event.echo and _held_view_keys.has(_held_view_key(event)):
		return true
	for spec in LiveInputContractScript.view_input_actions("live", _live_dimension(_mode)):
		if spec.command == "zoom_in" and _event_is_shifted_main_row(event):
			continue
		if _event_action_pressed_once(event, [spec.action], spec.exact) or _event_is_typed_zoom(event, spec):
			if spec.held:
				_hold_view_key(event, spec.command)
			return _execute_view_command(spec.command)
	return false


func _held_view_key(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode


func _hold_view_key(event: InputEvent, command: String) -> void:
	if event is InputEventKey:
		_held_view_keys[_held_view_key(event)] = {"command": command, "elapsed": 0.0}


# Pressing or releasing Alt or Cmd changes which command a held key means, so
# it ends every hold, whichever key of the chord goes up first.
func _track_held_view_keys(event: InputEventKey) -> void:
	if event.keycode in [KEY_ALT, KEY_META]:
		_held_view_keys.clear()
	elif not event.pressed:
		_held_view_keys.erase(_held_view_key(event))


# A held view key moves the view by time, so its speed depends on neither the
# frame rate nor the system's key repeat. The press itself was the first step.
func _process_held_view_keys(delta: float) -> void:
	if _held_view_keys.is_empty():
		return
	if _camera_rig == null or not _is_live_viewer_active() or not _explorer_window_focused or _hud.live_interaction_owns_input():
		_held_view_keys.clear()
		return
	var delay := CameraTuningScript.number("hold.delay_s")
	for state in _held_view_keys.values():
		var before := maxf(state.elapsed - delay, 0.0)
		state.elapsed += delta
		var seconds := maxf(state.elapsed - delay, 0.0) - before
		if seconds > 0.0:
			_move_view(state.command, seconds)


# Continuous form of a view step. The step itself is _execute_view_command's.
func _move_view(command: String, seconds: float) -> void:
	if command.begins_with("look_"):
		var yaw := command.begins_with("look_yaw")
		_turn_view_look(yaw, CameraTuningScript.angle("hold.yaw_deg_per_s" if yaw else "hold.pitch_deg_per_s") * seconds * _look_direction(command))
	elif command.begins_with("pan_"):
		_pan_view(command, CameraTuningScript.number("hold.pan_viewport_per_s") * seconds)
	elif command.begins_with("zoom_"):
		_zoom_view(CameraTuningScript.number("hold.zoom_steps_per_s") * seconds * (1.0 if command == "zoom_out" else -1.0))


# History travel is what the view really moved: nothing at a pitch or zoom limit.
func _zoom_view(steps: float) -> void:
	var before := float(_camera_rig.presentation_snapshot().zoom_multiplier)
	_camera_rig.zoom(steps)
	_history.travel("zoom", log(float(_camera_rig.presentation_snapshot().zoom_multiplier) / before))
	_refresh_camera_status()


static func _look_direction(command: String) -> float:
	return 1.0 if command.ends_with("left") or command.ends_with("up") else -1.0


func _pan_view(command: String, share: float) -> void:
	_history.travel("pan", share)
	_camera_rig.pan_viewport({"pan_left": Vector2.LEFT, "pan_right": Vector2.RIGHT, "pan_up": Vector2.UP, "pan_down": Vector2.DOWN}[command] * share)
	_refresh_camera_status()


# Explore turns without limits; so does Play 3D and 4D unless Tilt Lock is on.
func _turns_freely() -> bool:
	return _practice != null or _play_tilts_freely()


func _play_tilts_freely() -> bool:
	return not LiveInputContractScript.play_tilt_locked and _practice == null and _mode in [MODE_LIVE_3D, MODE_LIVE_4D]


# Applies at once, also to a game waiting under Settings: locking brings a
# tilted board back inside Play's limits.
func _set_play_tilt_locked(locked: bool) -> void:
	if locked == LiveInputContractScript.play_tilt_locked:
		return
	LiveInputContractScript.play_tilt_locked = locked
	_held_view_keys.clear()
	_apply_view_freedom()
	if _mode == MODE_LIVE_4D:
		_refresh_live_4d_presentation(true)
	_refresh_control_frame_presentation()
	if _hud.visiting_game_settings() and _is_live_mode():
		_publish_preferred_context()


# Settings saves and recalls the view of the board underneath it.
func _publish_preferred_context() -> void:
	var pose: Dictionary = _camera_rig.presentation_snapshot()
	var angles := PackedFloat64Array([pose.target_yaw, pose.target_pitch])
	if _mode == MODE_LIVE_4D:
		angles = PackedFloat64Array([_live_4d_local_orientation.local_yaw, _live_4d_local_orientation.local_pitch])
	_hud.set_preferred_context(_live_dimension(_mode), angles, _practice != null, _play_tilts_freely())


# The board corner says how a turned board is seen: in 2D, and in a free 3D or
# 4D view, which can also be upside down.
func _publish_view_status() -> void:
	if _hud == null:
		return
	var solid := _turns_freely() and _mode in [MODE_LIVE_3D, MODE_LIVE_4D]
	var text := ""
	if _camera_rig != null and _is_live_viewer_active():
		if solid:
			text = _solid_view_status()
		elif _mode == MODE_LIVE_2D:
			text = _camera_rig.flat_view_status()
	if text != _view_status:
		_view_status = text
		_hud.set_view_status(text, CameraRigScript.indicator_top_share() if solid else 0.0, _mode == MODE_LIVE_4D)


# Empty in the opening view, whose axis arrows already say it all.
func _solid_view_status() -> String:
	var opening := Vector2(CameraRigScript.LIVE_3D_DISPLAY_YAW_RAD, CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD)
	var pose: Dictionary = _camera_rig.presentation_snapshot()
	var angles := Vector2(pose.current_yaw, pose.current_pitch)
	var basis = _camera_rig.board_basis()
	if _mode == MODE_LIVE_4D:
		opening = CameraRigScript.live_4d_angles(Vector2.ZERO)
		angles = CameraRigScript.live_4d_angles(Vector2(_live_4d_local_orientation.local_yaw, _live_4d_local_orientation.local_pitch))
		basis = _live_4d_basis
	var still := CameraTuningScript.angle("orientation_status.flat_deg")
	if basis.is_identity() and absf(angle_difference(angles.x, opening.x)) < still and absf(angle_difference(angles.y, opening.y)) < still:
		return ""
	var dimension := _live_dimension(_mode)
	var forward := str(_control_frame_mapping(dimension).translation_command("move_z_neg", _translation_frame))
	return ViewOrientationStatusScript.describe_solid(
		_shown_board_step("move_y_pos"),
		dimension == 4 and absi(int(basis.slots()[3])) == SliceBasis4DScript.AXIS_Y + 1,
		_shown_board_step(forward),
		LiveInputContractScript.display_key("explorer_move_z_neg"),
		angles.x,
		angles.y
	)


# Play accepts the typed zoom characters on layouts where = or - sit on
# other physical keys. Zoom in is never "+" on the main row: Shift is soft drop.
func _event_is_typed_zoom(event: InputEvent, spec: Dictionary) -> bool:
	var typed: String = {"zoom_in": "=", "zoom_out": "-"}.get(spec.command, "")
	if typed.is_empty() or _event_has_chord(event):
		return false
	return _event_key_pressed_once(event, LiveInputContractScript.ACTION_SPECS[spec.action]["keys"], [typed])


func _event_is_shifted_main_row(event: InputEvent) -> bool:
	return event is InputEventKey and event.shift_pressed and event.keycode != KEY_KP_ADD and event.physical_keycode != KEY_KP_ADD


# The one executor for every VIEW command, whichever surface asked: Play and
# Explorer keys, Explorer VIEW buttons and the HUD's Fit and Reset buttons.
# Returns false for a command that is not a VIEW command.
func _execute_view_command(command: String) -> bool:
	var context := "live" if _practice == null else "explore"
	var dimension: int = _live_dimension(_mode) if _practice == null else _practice.dimension()
	var rows := LiveInputContractScript.view_actions(context, dimension)
	if not rows.any(func(row): return command in row.commands):
		return false
	# Fit/Reset record via _note_guide_action and turns via _apply_live_4d_basis_turn.
	match command:
		"view_fit":
			_note_guide_action("fit_view")
			_fit_view()
		"view_reset":
			_note_guide_action("reset_view")
			_reset_view()
		"look_yaw_left", "look_yaw_right", "look_pitch_up", "look_pitch_down":
			_history.action("camera_" + command.trim_prefix("look_"))
			_nudge_view_look(command.begins_with("look_yaw"), _look_direction(command))
		"quarter_yaw_left", "quarter_yaw_right", "quarter_pitch_up", "quarter_pitch_down":
			# History records these under the look, orbit and pan names its schema
			# and the hosted database already accept.
			_history.action("camera_" + command.trim_prefix("quarter_"))
			_history.travel("orbit", 90.0)
			_quarter_turn_view(command.begins_with("quarter_yaw"), int(_look_direction(command)))
		"view_front", "view_back":
			_history.action("camera_orbit")
			if _camera_rig != null:
				_camera_rig.show_board_face(command == "view_back")
				_refresh_camera_status()
		"view_plan", "view_bottom":
			_history.action("camera_orbit")
			_show_board_pole(command == "view_bottom")
		"pan_left", "pan_right", "pan_up", "pan_down":
			_history.action("camera_pan")
			if _camera_rig != null:
				_pan_view(command, CameraTuningScript.number("pan.key_step_viewport"))
		"zoom_out", "zoom_in":
			_history.action("camera_" + command)
			if _camera_rig != null:
				_zoom_view(1.0 if command == "zoom_out" else -1.0)
		"slice_neg", "slice_pos":
			_history.action(command)
			_step_practice_slice(-1 if command == "slice_neg" else 1)
		_:
			if not command.begins_with("basis_"):
				return false
			_apply_live_4d_basis_turn(command.get_slice("_", 1), -1 if command.ends_with("neg") else 1)
	return true


# A VIEW panel press. Explorer commands also refresh the practice snapshot.
func _on_view_requested(command: String) -> void:
	if _practice != null:
		_practice_action(command)
	else:
		_execute_view_command(command)


# 90 degrees the way of the matching small step, in every dimension.
func _quarter_turn_view(yaw: bool, direction: int) -> void:
	if _camera_rig == null:
		return
	if _mode == MODE_LIVE_4D:
		var turn: float = CameraRigScript.passive_local_yaw_delta_for_camera_yaw(direction) if yaw else CameraRigScript.passive_local_pitch_delta_for_camera_pitch(direction)
		var step := signi(turn)
		if not yaw and bool(_camera_rig.presentation_snapshot().get("invert_y", false)):
			step = -step
		var angles: Array = _live_4d_local_orientation.quarter_turned(yaw, step)
		_set_live_4d_local_orientation(angles[0], angles[1])
		return
	_camera_rig.quarter_turn(yaw, direction)
	_refresh_camera_status()


func _show_board_pole(below: bool) -> void:
	if _camera_rig == null:
		return
	if _mode == MODE_LIVE_4D:
		var angles: Vector2 = CameraRigScript.live_4d_angles(Vector2(0.0, -PI * 0.5 if below else PI * 0.5))
		_set_live_4d_local_orientation(angles.x, angles.y)
		return
	_camera_rig.show_pole(below)
	_refresh_camera_status()


# One look step. 4D turns the local slice orientation: it is passive relative
# to the outer camera, so a positive step lowers local yaw for Yaw left (O) and
# raises it for Yaw right (L). 2D and 3D turn the outer camera.
func _nudge_view_look(yaw: bool, direction: float) -> void:
	_turn_view_look(yaw, (CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD if yaw else CameraRigScript.LIVE_4D_CAMERA_PITCH_STEP_RAD) * direction)


# A long stall can make one held step pass a whole turn. Quarter turns at most
# keep the travel read between wrapped angles exact.
func _turn_view_look(yaw: bool, step: float) -> void:
	var parts := maxi(ceili(absf(step) / (PI * 0.5)), 1)
	for part in parts:
		_turn_view_look_part(yaw, step / parts)


func _turn_view_look_part(yaw: bool, step: float) -> void:
	var dimension: int = _practice.dimension() if _practice != null else _live_dimension(_mode)
	var before := _view_look_angle(yaw, dimension)
	if dimension == 4:
		if yaw:
			_nudge_live_4d_local_yaw(step)
		else:
			_nudge_live_4d_local_pitch(step)
	elif _camera_rig != null:
		if yaw:
			_camera_rig.nudge_yaw(step)
		else:
			_camera_rig.nudge_pitch(step)
		_refresh_camera_status()
	_history.travel("orbit", rad_to_deg(wrapf(_view_look_angle(yaw, dimension) - before, -PI, PI)))


func _view_look_angle(yaw: bool, dimension: int) -> float:
	if dimension == 4:
		return _live_4d_local_orientation.local_yaw if yaw else _live_4d_local_orientation.local_pitch
	if _camera_rig == null:
		return 0.0
	return float(_camera_rig.presentation_snapshot()["target_yaw" if yaw else "target_pitch"])


func _apply_live_4d_orientation_drag(delta: Vector2) -> void:
	var sensitivity_factor := 1.0
	var invert_y := false
	var orbit_sensitivity := 0.01
	if _camera_rig != null:
		var preferences: Dictionary = _camera_rig.presentation_snapshot()
		sensitivity_factor = float(preferences.get("sensitivity_factor", 1.0))
		invert_y = bool(preferences.get("invert_y", false))
		orbit_sensitivity = _camera_rig.orbit_sensitivity
	var camera_delta := CameraRigScript.camera_orbit_delta(
		delta,
		orbit_sensitivity,
		sensitivity_factor,
		invert_y
	)
	var local_orientation_delta := CameraRigScript.passive_local_orientation_delta_for_camera_orbit(camera_delta)
	_set_live_4d_local_orientation(
		_live_4d_local_orientation.local_yaw + local_orientation_delta.x,
		_live_4d_local_orientation.local_pitch + local_orientation_delta.y
	)


func _nudge_live_4d_local_yaw(delta_radians: float) -> void:
	var sensitivity_factor := 1.0
	if _camera_rig != null:
		sensitivity_factor = float(_camera_rig.presentation_snapshot().get("sensitivity_factor", 1.0))
	_set_live_4d_local_orientation(
		_live_4d_local_orientation.local_yaw + CameraRigScript.passive_local_yaw_delta_for_camera_yaw(delta_radians * sensitivity_factor),
		_live_4d_local_orientation.local_pitch
	)


func _nudge_live_4d_local_pitch(delta_radians: float) -> void:
	var sensitivity_factor := 1.0
	var vertical_direction := 1.0
	if _camera_rig != null:
		var preferences: Dictionary = _camera_rig.presentation_snapshot()
		sensitivity_factor = float(preferences.get("sensitivity_factor", 1.0))
		vertical_direction = -1.0 if bool(preferences.get("invert_y", false)) else 1.0
	_set_live_4d_local_orientation(
		_live_4d_local_orientation.local_yaw,
		_live_4d_local_orientation.local_pitch + CameraRigScript.passive_local_pitch_delta_for_camera_pitch(delta_radians * sensitivity_factor * vertical_direction)
	)


# A free view turns past the poles; Play keeps its pitch limits, and leaving
# Explore always comes back through here.
func _apply_view_freedom() -> void:
	var free := _turns_freely()
	if _camera_rig != null:
		_camera_rig.set_unrestricted_orbit(_mode == MODE_LIVE_2D or (free and _mode == MODE_LIVE_3D))
	_live_4d_local_orientation.tilt_axis_yaw = CameraRigScript.live_4d_tilt_axis_yaw() if free else 0.0
	if not free:
		_live_4d_local_orientation.set_normal_gameplay_angles(_live_4d_local_orientation.local_yaw, _live_4d_local_orientation.local_pitch)


# Sole semantic boundary for mutable shared L. It keeps renderer
# geometry, oriented bounds, the renderer fit reference, and resolver/HUD
# consumers on the same orientation without invoking a native transition.
func _set_live_4d_local_orientation(yaw_radians: float, pitch_radians: float) -> bool:
	var before := _live_4d_local_orientation.snapshot()
	if _turns_freely():
		_live_4d_local_orientation.set_explore_angles(yaw_radians, pitch_radians)
	else:
		_live_4d_local_orientation.set_normal_gameplay_angles(yaw_radians, pitch_radians)
	var after := _live_4d_local_orientation.snapshot()
	if before == after:
		return false
	_refresh_live_4d_presentation(true)
	_refresh_camera_status()
	return true


func _refresh_live_4d_presentation(reset_fit_reference: bool = false) -> void:
	if _mode != MODE_LIVE_4D or _renderer == null:
		return
	if reset_fit_reference:
		_renderer.reset_live_4d_fit_envelope()
	_renderer.set_live_4d_local_orientation(_live_4d_local_orientation)
	_renderer.set_live_4d_fit_frame({} if _pending_fit_view else _camera_rig.fitted_view_frame())
	_refresh_render()
	_refresh_control_frame_presentation()


var _history
var _players
var _account
var _sync
var _quitting := false


func _history_start(kind := "play") -> void:
	if _history == null or _waiting_to_start or _is_designer_product():
		return
	var config := {
		"dimension":_live_dimension(_mode),
		"shape":_current_snapshot.get("board_shape",[]).duplicate(),
		"set":str(_current_snapshot.get("piece_set_id",_active_live_setup.get("piece_set_id",""))),
		"topology":"bounded" if _active_live_setup.get("topology_profile",{}).get("seams",[]).is_empty() else "custom",
		"initial_level":int(_active_live_setup.get("initial_speed_level",1)),
		"gravity_ms":roundi(_live_gravity_interval_seconds*1000) if kind == "play" else 0,
		"binding":str(_translation_frame),"actor":"human","rules":1,
		"view":str(_mode),"assistance":"none",
	}
	_history.begin(kind,config,_current_snapshot)


func _history_tick() -> void:
	if _history == null or not is_instance_valid(_hud) or _history.doc.is_empty():
		return
	var help := _hud.current_screen() == ReplayHud.SCREEN_CONTROLS or (_is_live_viewer_active() and _hud.onboarding_suspends_live_gameplay())
	var active := _is_live_viewer_active() and _explorer_window_focused and not _waiting_to_start and not _hud.visiting_game_settings()
	active = active and (_practice != null or not _live_mode_paused()) and not _hud.live_interaction_owns_input()
	_history.tick(active and not help,help and _explorer_window_focused)


func _finish_history(reason: String) -> void:
	if _history != null and not _history.doc.is_empty():
		_history_tick()
		_history.finish(reason)


func _finish_all_history() -> void:
	_finish_history("quit")
	if _history != null:
		_history.finish_parked("quit")


func _wire_hud() -> void:
	if not _is_designer_product(): _hud.bind_profiles(_players,_history,_account,_sync)
	_hud.audio_settings_changed.connect(_on_audio_settings_changed)
	_hud.onboarding_suspension_changed.connect(_sync_live_feedback_suspension)
	_hud.play_pause_requested.connect(_toggle_play_pause)
	_hud.reset_requested.connect(_reset_playback)
	_hud.presentation_profile_changed.connect(apply_presentation_profile)
	_hud.camera_preset_requested.connect(func(id: String) -> void:
		var applied := _apply_live_4d_view_action(id) if _mode == MODE_LIVE_4D else (_camera_rig != null and _camera_rig.apply_outer_view_action(id))
		if applied and _camera_rig != null:
			_refresh_camera_status()
	)
	_hud.diagnostics_visibility_changed.connect(func(visible: bool) -> void:
		_diagnostics_visible = visible
		_refresh_hud()
	)
	_hud.fit_view_requested.connect(_execute_view_command.bind("view_fit"))
	_hud.view_requested.connect(_on_view_requested)
	_hud.game_viewport_geometry_changed.connect(_on_game_viewport_geometry_changed)
	_hud.preferred_view_requested.connect(_recall_preferred_view)
	_hud.settings_visit_changed.connect(func() -> void:
		_cancel_indicator()
		_end_inspection()
		if _hud.visiting_game_settings() and _is_live_mode():
			_publish_preferred_context()
		_reset_live_repeat_state()
		_mouse_orbiting = false
		_mouse_panning = false
		if not _hud.visiting_game_settings():
			_clear_live_ui_focus()
		_sync_live_feedback_suspension()
	)
	_hud.control_frames_changed.connect(func() -> void:
		# Play's setting never reaches an open Explore board.
		if _practice == null and _mode in [MODE_LIVE_3D, MODE_LIVE_4D]:
			_sync_control_frames_from_setup(_mode)
			_refresh_control_frame_presentation()
	)
	_hud.reset_view_requested.connect(_execute_view_command.bind("view_reset"))
	_hud.quit_requested.connect(_quit_application)
	_hud.main_menu_requested.connect(_return_to_main_menu)
	_hud.live_2d_requested.connect(_select_play_dimension.bind(MODE_LIVE_2D))
	_hud.live_3d_requested.connect(_select_play_dimension.bind(MODE_LIVE_3D))
	_hud.live_4d_requested.connect(_select_play_dimension.bind(MODE_LIVE_4D))
	_hud.live_game_start_requested.connect(func(setup: Dictionary) -> void:
		if _start_configured_live_game(setup):
			_remember_launch_view("play")
	)
	_hud.change_setup_requested.connect(_change_live_setup)
	_hud.new_random_game_requested.connect(_start_new_random_game)
	_hud.viewer_requested.connect(_return_to_viewer_from_navigation)
	_hud.explore_frame_requested.connect(_choose_explore_frame)
	_hud.practice_requested.connect(func(action: String) -> void: _dispatch_explorer_intent({"command": action, "kind": "rotate" if action.begins_with("rotate_") else "move", "relative": action.begins_with("move_") or action.begins_with("rotate_")}))
	_hud.basis_turn_requested.connect(_apply_live_4d_basis_turn)


func _configure_product_tools() -> void:
	pass


# Android delivers a system Back gesture. Without this the engine default would
# quit the process, discarding an in-flight comparison session. Back instead
# follows the same deterministic ladder as Escape and is inert at the main menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish_all_history()
		if _account != null and _account.school_mode: _quit_application()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_save_history_left_at_menu()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_system_back_request()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_indicator()
		_mouse_orbiting = false
		_mouse_panning = false
		_end_inspection()
		_explorer_window_focused = false
		_chorded_held.clear()
		_held_view_keys.clear()
		_history_tick()
		_sync_live_feedback_suspension()
		_ensure_live_game_paused_for_focus_loss()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_explorer_window_focused = true
		_sync_live_feedback_suspension()


func _handle_system_back_request() -> bool:
	if _hud == null:
		return false
	if _hud.close_game_settings() or _hud.dismiss_controls_notice():
		return true
	if _is_live_mode():
		_return_to_main_menu()
		return true
	return false


# In the school pilot the last results are sent first. A second request does not wait.
func _quit_application() -> void:
	_finish_all_history()
	if _account != null and _account.school_mode and not _quitting:
		_quitting = true
		await _sync.flush()
	get_tree().quit(0)


func _load_bundle() -> void:
	var result := RuntimeConfig.load_config(BUNDLE_ROOT)
	if not result.get("ok", false):
		_hud.set_bundle_status("Configuration unavailable", str(result.get("error", "")))
		return
	_bundle = {"config": result.get("value", {})}


func _process_viewer(_delta: float) -> void:
	pass


func _handle_viewer_input(_event: InputEvent) -> void:
	pass


func _render_viewer() -> void:
	pass


func _refresh_viewer_labels() -> void:
	pass


func _pause_viewer() -> void:
	pass


func _on_live_entry() -> void:
	_pause_viewer()


func _apply_viewer_profile() -> void:
	pass


func _next_frame_index() -> int:
	return 0


func _toggle_play_pause() -> void:
	if _is_live_mode():
		_toggle_live_pause(_mode)


func _reset_playback() -> void:
	if _is_live_mode():
		if _waiting_to_start:
			_waiting_to_start = false
			_history_start()
			_set_live_pause_states(_mode)
			_clear_live_ui_focus()
			_reset_live_repeat_state()
			_refresh_hud()
		else:
			_reset_live(_mode)


func _refresh_render() -> void:
	if _renderer != null and _hud != null and _renderer.has_method("set_layout_viewport_size"):
		_route_layout_viewport_size(_hud.board_viewport_size())
	if _is_live_mode():
		if not _current_snapshot.is_empty():
			_renderer.render_snapshot(_presentation_snapshot_for_render())
		return
	_render_viewer()


# Every live mode refits. Gating this on Live 4D was masked only while the
# logical viewport was pinned to the design resolution: once the shell reflows,
# a 2D/3D aspect change that makes width the limiting axis leaves the camera
# solving for the previous aspect, which clips the board.
func _on_game_viewport_geometry_changed(viewport_size: Vector2) -> void:
	if viewport_size.x < MIN_BOARD_VIEWPORT.x or viewport_size.y < MIN_BOARD_VIEWPORT.y:
		return
	_route_layout_viewport_size(viewport_size)
	if _mode not in [MODE_LIVE_2D, MODE_LIVE_3D, MODE_LIVE_4D] or _current_snapshot.is_empty():
		return
	var framing_status := str(_camera_rig.presentation_snapshot().get("framing_status", "")) if _camera_rig != null else ""
	if _mode == MODE_LIVE_4D:
		_refresh_live_4d_presentation(true)
	if _pending_fit_view or (not _presentation_layout_guard_active and not framing_status.begins_with("manual")):
		_fit_view()


func _route_layout_viewport_size(viewport_size: Vector2) -> bool:
	if viewport_size.x < MIN_BOARD_VIEWPORT.x or viewport_size.y < MIN_BOARD_VIEWPORT.y or _renderer == null:
		return false
	if viewport_size.is_equal_approx(_last_layout_viewport_size):
		return false
	_last_layout_viewport_size = viewport_size
	_renderer.set_layout_viewport_size(viewport_size)
	return true


func _presentation_snapshot_for_render() -> Dictionary:
	var presentation_snapshot := _current_snapshot.duplicate(true)
	presentation_snapshot["ghost_cells"] = _ghost_model.render_cells(_current_snapshot.get("active_cells", [])) if _ghost_enabled else []
	if _mode == MODE_LIVE_4D and _hud != null:
		var onboarding: Dictionary = _hud.onboarding_snapshot()
		var target_coordinate: Array = onboarding.get("target_coordinate", [])
		if bool(onboarding.get("visible", false)) and str(onboarding.get("step_id", "")) == "find_coordinate" and target_coordinate.size() == 4:
			var probes: Array = presentation_snapshot.get("probe_markers", []).duplicate(true)
			probes.append({"kind": "probe_after", "presentation_role": "lesson_target", "position": target_coordinate.duplicate()})
			presentation_snapshot["probe_markers"] = probes
	return presentation_snapshot


func _refresh_ghost_cache() -> void:
	if _practice != null or not _ghost_enabled or not _is_live_mode() or _current_snapshot.is_empty():
		_clear_ghost_cache()
		return
	var revision := "%s|%s" % [_mode, str(_current_snapshot.get("state_hash", ""))]
	if revision == _ghost_semantic_revision:
		return
	_ghost_semantic_revision = revision
	if bool(_current_snapshot.get("game_over", false)) or _current_snapshot.get("active_cells", []).is_empty():
		_ghost_model.clear()
		return
	var payload: Dictionary = _live_bridge.live_hard_drop_destination(_live_dimension(_mode))
	_ghost_query_count += 1
	if not _ghost_model.configure(payload, revision):
		push_warning("Authoritative ghost destination unavailable; ghost hidden for revision %s." % revision)


func _clear_ghost_cache() -> void:
	_ghost_semantic_revision = ""
	_ghost_model.clear()


func ghost_cache_snapshot() -> Dictionary:
	var result: Dictionary = _ghost_model.deterministic_snapshot()
	result["enabled"] = _ghost_enabled
	result["query_count"] = _ghost_query_count
	return result


func _apply_live_4d_view_action(id: String) -> bool:
	if _mode != MODE_LIVE_4D or _camera_rig == null or not CameraPresetScript.is_known(id):
		return false
	var preset := CameraPresetScript.definition(id)
	var pitch := float(preset.get("pitch", _live_4d_local_orientation.local_pitch))
	if not is_zero_approx(pitch):
		# Iso, Opposite Iso and Top are heights above the board; the slices tip the
		# other way to show them. Front, Side and Back keep the opening height.
		pitch = CameraRigScript.live_4d_angles(Vector2(0.0, pitch)).y
	_set_live_4d_local_orientation(float(preset.get("yaw", _live_4d_local_orientation.local_yaw)), pitch)
	_camera_rig.restore_fitted_framing()
	return true


func _fit_view() -> void:
	_resolve_scene_nodes()
	if _camera_rig == null or _renderer == null:
		_pending_fit_view = true
		return
	var viewport_size := _hud.board_viewport_size() if _hud != null else Vector2.ZERO
	if viewport_size.x < MIN_BOARD_VIEWPORT.x or viewport_size.y < MIN_BOARD_VIEWPORT.y:
		_pending_fit_view = true
		return
	if _route_layout_viewport_size(viewport_size) and _mode == MODE_LIVE_4D:
		_refresh_live_4d_presentation(true)
	var compact_labels := _mode == MODE_LIVE_4D and _hud != null and _hud.uses_compact_slice_labels()
	var label_scale := GraphicalLanguageConfigScript.number("cockpit.small_window.slice_label_scale") if compact_labels else 1.0
	_renderer.set_compact_slice_label_scale(label_scale)
	if _mode == MODE_LIVE_4D:
		_renderer.set_live_4d_fit_frame({}) # Measure the slices at their natural size.
	var bounds := _renderer.current_bounds()
	if not bounds.get("ok", false):
		_pending_fit_view = true
		return
	var margin := 1.14
	var content_boxes := _renderer.current_content_boxes()
	if _mode in [MODE_LIVE_2D, MODE_LIVE_3D]:
		var margin_key := "cockpit.board.fit_margin_2d" if _mode == MODE_LIVE_2D else "cockpit.board.fit_margin_3d"
		margin = GraphicalLanguageConfigScript.number(margin_key)
		# The spawning piece is drawn above the board (world +Y is board-up), so
		# those rows are content too; fitting only the board would clip it.
		var headroom := Vector3(0.0, CameraRigScript.LIVE_2D_SPAWN_HEADROOM_ROWS, 0.0)
		bounds = {"ok": true, "min": bounds["min"], "max": (bounds["max"] as Vector3) + headroom}
		content_boxes = [{"min": bounds["min"], "max": bounds["max"]}]
	elif _mode == MODE_LIVE_4D:
		margin = CameraRigScript.LIVE_4D_FIT_MARGIN
	_camera_rig.set_fit_horizontal_anchor(0.0)
	_camera_rig.fit_current_bounds(bounds, margin, content_boxes)
	if _mode == MODE_LIVE_4D:
		_renderer.set_live_4d_fit_frame(_camera_rig.fitted_view_frame())
	if _hud != null:
		_hud.set_board_content_aspect(_camera_rig.fitted_board_aspect())
	_camera_rig.set_orientation_gizmo_visible(_mode in [MODE_LIVE_3D, MODE_LIVE_4D])
	_pending_fit_view = false
	_refresh_camera_status()


func _establish_canonical_view_and_fit(mode_name: String) -> void:
	_cancel_indicator()
	_end_inspection(false)
	_resolve_scene_nodes()
	if _camera_rig == null or _renderer == null:
		_pending_fit_view = true
		return
	if mode_name == MODE_LIVE_4D:
		_restore_live_4d_presentation_defaults()
		_refresh_live_4d_presentation(true)
	_camera_rig.establish_canonical_projection()
	_apply_view_freedom()
	_camera_rig.set_board_basis(SliceBasis4DScript.free_inspection())
	match mode_name:
		MODE_LIVE_2D:
			_camera_rig.establish_outer_view(0.0, 0.0, 0.0, false)
		MODE_LIVE_3D:
			_camera_rig.establish_outer_view(
				CameraRigScript.LIVE_3D_DISPLAY_YAW_RAD,
				CameraRigScript.LIVE_3D_DISPLAY_PITCH_RAD,
				0.0,
				false
			)
		MODE_LIVE_4D:
			_camera_rig.establish_outer_view(
				CameraRigScript.LIVE_4D_DISPLAY_YAW_RAD,
				CameraRigScript.LIVE_4D_DISPLAY_PITCH_RAD,
				0.0,
				true
			)
		_:
			_camera_rig.establish_outer_view(
				CameraRigScript.PYTHON_DISPLAY_YAW_RAD,
				CameraRigScript.PYTHON_DISPLAY_PITCH_RAD,
				0.0,
				false
			)
	# Fit now only when the render region is already visible and resolved.
	# Hidden entry remains pending; size/visibility changes use the same path.
	_fit_view()


func _recall_preferred_view(record: Dictionary) -> void:
	if not _hud.visiting_game_settings() or not _is_live_mode():
		return
	if not preload("res://scripts/persistence/preferred_view_store.gd").matches_camera_schema(record, _live_dimension(_mode), _turns_freely()):
		return
	_hud.close_game_settings()
	if _mode == MODE_LIVE_4D:
		_set_live_4d_local_orientation(record.yaw, record.pitch)
	else:
		_camera_rig.establish_outer_view(record.yaw, record.pitch, 0.0, false)
	_fit_view()
	_refresh_control_frame_presentation()


func _reset_view() -> void:
	_establish_canonical_view_and_fit(_mode)
	if _practice != null:
		_practice_slice = -1
		_refresh_practice_snapshot()
	_refresh_hud()


func _resolve_scene_nodes() -> void:
	if _world_root == null:
		_build_world_in_game_viewport()
	if _renderer == null:
		_renderer = _world_root.get_node_or_null("Live4DPresentationRoot/TraceSceneRenderer") as TraceSceneRenderer
	if _camera_rig == null:
		_camera_rig = _world_root.get_node_or_null("CameraRig") as CameraRig
	if _live_4d_presentation_root == null:
		_live_4d_presentation_root = _world_root.get_node_or_null("Live4DPresentationRoot") as Node3D
	if _animated_background == null:
		_animated_background = _world_root.get_node_or_null("CameraRig/Camera3D/AnimatedBackground")
	if _camera_rig != null:
		_camera_rig.set_world_presentation_root(_live_4d_presentation_root)
		_connect_camera_control_frame_signal()


func _build_world_in_game_viewport() -> void:
	if _world_root != null:
		return
	_world_root = Node3D.new()
	_world_root.name = "WorldRoot"
	_live_4d_presentation_root = Node3D.new()
	_live_4d_presentation_root.name = "Live4DPresentationRoot"
	_world_root.add_child(_live_4d_presentation_root)

	_renderer = TraceSceneRendererScript.new() as TraceSceneRenderer
	_renderer.name = "TraceSceneRenderer"
	_renderer.set_live_4d_basis(_live_4d_basis, false)
	_renderer.set_live_4d_local_orientation(_live_4d_local_orientation)
	_live_4d_presentation_root.add_child(_renderer)

	_camera_rig = CameraRigScript.new() as CameraRig
	_camera_rig.name = "CameraRig"
	_world_root.add_child(_camera_rig)

	var camera := Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 50.0
	_camera_rig.add_child(camera)
	_animated_background = AnimatedBackgroundScript.new()
	_animated_background.name = "AnimatedBackground"
	camera.add_child(_animated_background)
	_camera_rig.set_world_presentation_root(_live_4d_presentation_root)
	_connect_camera_control_frame_signal()

	var light := DirectionalLight3D.new()
	light.name = "DirectionalLight3D"
	light.rotation = Vector3(-0.785398, 0.523599, 0.0)
	light.light_energy = 2.2
	_world_root.add_child(light)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = ReplayVisuals.color_for_role(ReplayVisuals.ROLE_BACKGROUND, _display_mode)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.95, 0.98, 1, 1)
	environment.ambient_light_energy = 1.85
	environment.glow_enabled = false
	_world_environment = WorldEnvironment.new()
	_world_environment.name = "AmbientWorld"
	_world_environment.environment = environment
	_world_root.add_child(_world_environment)

	_hud.set_world_root(_world_root)
	_refresh_camera_status()


func _apply_world_palette(display_mode: String, intensity: float = -1.0) -> void:
	if _world_environment == null or _world_environment.environment == null:
		return
	if intensity < 0.0:
		intensity = float(_presentation_profile.value("environment.background_intensity"))
	var palette_color := ReplayVisuals.color_for_role(
		ReplayVisuals.ROLE_BACKGROUND,
		display_mode
	)
	var world_background := _scaled_background_color(palette_color, intensity)
	_world_environment.environment.background_color = world_background
	if _animated_background != null:
		_animated_background.set_display_mode(display_mode)
		_animated_background.set_base_color(world_background)


func _scaled_background_color(color: Color, intensity: float) -> Color:
	if intensity <= 1.0:
		return Color(color.r * intensity, color.g * intensity, color.b * intensity, color.a)
	return color.lerp(Color(1.0, 1.0, 1.0, color.a), minf((intensity - 1.0) * 0.35, 0.35))


# Built-in Apply Live composes appearance; full design and comparison
# restoration use apply_presentation_profile instead.
func apply_presentation_style(profile) -> bool:
	if profile == null or not profile.has_method("contract_conforms") or not profile.contract_conforms():
		return false
	return apply_presentation_profile(_presentation_profile.with_style_of(profile))


func restore_presentation_design(profile) -> bool:
	return apply_presentation_profile(profile, true)


func apply_presentation_profile(profile, restore_geometry: bool = false) -> bool:
	if profile == null or not profile.has_method("contract_conforms") or not profile.contract_conforms():
		return false
	if _hud != null:
		profile = profile.with_overrides(_hud.audio_profile_values())
	_presentation_profile_revision += 1
	var previous_ghost_enabled := _ghost_enabled
	# A complete design can restore real panel geometry. Let the existing
	# resolved-region lifecycle fit that change, as it does for handle edits.
	if restore_geometry and _hud != null and _hud.design_geometry_will_change(profile):
		_pending_fit_view = true
	if _mode == MODE_LIVE_4D and not _current_snapshot.is_empty():
		_begin_presentation_layout_guard()
	_presentation_profile = profile.detached_copy()
	if _live_feedback_audio != null:
		_live_feedback_audio.apply_settings(_hud.audio_preferences())
	_display_mode = ReplayVisuals.normalize_display_mode(str(_presentation_profile.value("theme.name")))
	_apply_viewer_profile()
	_ghost_enabled = bool(_presentation_profile.value("ghost.enabled"))
	if _hud != null:
		_hud.apply_presentation_profile(_presentation_profile, restore_geometry)
	if _renderer != null:
		_renderer.apply_presentation_profile(_presentation_profile)
	if _animated_background != null:
		_animated_background.apply_presentation_profile(_presentation_profile)
	if _camera_rig != null:
		_camera_rig.set_presentation_preferences(
			ShellPresentationPreferencesScript.camera_sensitivity_factor(str(_presentation_profile.value("camera.sensitivity"))),
			bool(_presentation_profile.value("camera.invert_y")),
			0.0 if bool(_presentation_profile.value("accessibility.reduced_motion")) else 1.0
		)
		_set_play_tilt_locked(bool(_presentation_profile.value("camera.keep_upright")))
		_refresh_camera_status()
	_apply_world_palette(_display_mode, float(_presentation_profile.value("environment.background_intensity")))
	if _ghost_enabled != previous_ghost_enabled:
		if _ghost_enabled:
			_ghost_semantic_revision = ""
			_refresh_ghost_cache()
		else:
			_clear_ghost_cache()
	if not _current_snapshot.is_empty():
		_refresh_render()
	if _hud != null:
		_refresh_hud()
	return true


func _begin_presentation_layout_guard() -> void:
	_presentation_layout_guard_revision += 1
	# Without a tree there is no frame that could ever release the guard, so
	# never latch it: a permanently active guard would suppress every later
	# fit-view recovery for the rest of the session.
	if not is_inside_tree() or get_tree() == null:
		_presentation_layout_guard_active = false
		return
	_presentation_layout_guard_active = true
	_release_presentation_layout_guard_after_settle(_presentation_layout_guard_revision)


func _release_presentation_layout_guard_after_settle(revision: int) -> void:
	for _settle_frame in 2:
		var tree := get_tree()
		if tree == null:
			break
		await tree.process_frame
		if not is_instance_valid(self):
			return
	if revision == _presentation_layout_guard_revision:
		_presentation_layout_guard_active = false


func _clear_practice() -> void:
	_practice = null
	_apply_view_freedom()
	_practice_neighbors = false
	_practice_slice = -1
	if _hud != null:
		_hud.set_practice_state(0)
		_hud.hide_controls_notice()


func _start_practice(dimension: int, remember_view: bool = true) -> void:
	var mode_name: String = {2: MODE_LIVE_2D, 3: MODE_LIVE_3D, 4: MODE_LIVE_4D}[dimension]
	var setup: Dictionary = _hud.configured_live_setup(mode_name).duplicate(true)
	if not _start_configured_live_game(setup, false, false, true):
		return
	var candidate = preload("res://scripts/presentation/practice_explorer.gd").new(_live_bridge)
	if not candidate.begin(_current_snapshot):
		push_error("Explorer could not initialize a bounded native piece pose")
		# The configured board stays live as ordinary play, so it is recorded as play.
		_history_start()
		_history_tick()
		return
	_live_feedback_router.cancel("explorer_entry")
	_hud.offer_controls_notice("explore_2d_keys" if dimension == 2 else "explore_replace_key")
	_practice = candidate
	_apply_view_freedom()
	# Explore has its own movement choice; its turns always follow the view.
	_translation_frame = _explore_frame_store.read()
	_rotation_frame = ControlFrameMappingScript.FRAME_RELATIVE
	_history_start("explorer")
	_sync_live_feedback_suspension()
	if dimension == 4:
		_live_4d_basis = SliceBasis4DScript.free_inspection()
		_renderer.set_live_4d_basis(_live_4d_basis, false)
	# Shown here because a board too small to fit ends the fit below early.
	_refresh_control_frame_presentation()
	_clear_ghost_cache()
	_reset_live_repeat_state()
	_refresh_practice_snapshot()
	_fit_view()
	if remember_view:
		_remember_launch_view("explore")


func _choose_explore_frame(frame: String) -> void:
	if _practice == null:
		return
	_translation_frame = ControlFrameMappingScript.normalize_frame(frame)
	if not _explore_frame_store.save(_translation_frame):
		push_warning("Explore's movement choice could not be saved")
	# A key held across the change must not carry on in another direction.
	_explorer_repeat_state.clear()
	_refresh_control_frame_presentation()
	_publish_legend_screen_directions()
	_publish_view_status()


func _practice_hidden_axis() -> int:
	return absi(int(_live_4d_basis.slots()[3])) - 1 if _mode == MODE_LIVE_4D else 2


func _practice_action(action: String) -> void:
	# Receives mapped board commands; UI movement enters through _dispatch_explorer_intent.
	if action in ["dimension_2", "dimension_3", "dimension_4"]:
		var dimension := int(action.get_slice("_", 1))
		if _practice != null and _practice.dimension() == dimension:
			if not _is_live_viewer_active():
				_return_to_viewer_from_navigation()
			return
		_start_practice(dimension)
		return
	if _practice == null:
		return
	if LiveInputContractScript.BOARD_OPERATIONS.get(action, {}).get("kind", "") in ["view", "basis"]:
		if _execute_view_command(action):
			_refresh_practice_snapshot()
		return
	elif not _inspection.is_empty() and action != "play":
		# Inspecting only looks: releasing the key restores the view, so nothing
		# else may have changed meanwhile. Leaving this board, for Play or for
		# another dimension, ends the inspection instead.
		return
	elif action.begins_with("piece_"):
		_history.action("replace")
	elif action.begins_with("board_"):
		_history.action("resize")
	elif action.begins_with("topology_"):
		_history.action("topology")
	else:
		_history.action(action)
	if action.begins_with("topology_"):
		var previous_shape: Array = _current_snapshot.board_shape.duplicate()
		var mode_spec: Dictionary = BoardExtentContractV1.mode_spec(MODE_LIVE_2D)
		_practice.select_topology(action.trim_prefix("topology_"), mode_spec.get("axis_minima", []), mode_spec.get("axis_maxima", []))
		_refresh_practice_snapshot()
		if _current_snapshot.board_shape != previous_shape:
			_fit_view()
		return
	if action.begins_with("board_"):
		_resize_practice_board(action)
		return
	match action:
		"play":
			_start_configured_live_game(_active_live_setup.duplicate(true))
			return
		"retry":
			_practice.retry()
		"replace":
			_practice.replace_next_piece()
		"target":
			_practice.place_target()
		_:
			if action.begins_with("piece_"):
				var piece_index := action.trim_prefix("piece_")
				_practice.replace_piece(piece_index.to_int() if piece_index.is_valid_int() else -1)
			else:
				_practice.command(action)
	_refresh_practice_snapshot()


# Explorer 4D steps the isolated slice along the hidden axis.
func _step_practice_slice(direction: int) -> void:
	if _practice == null or _practice.dimension() != 4:
		return
	var axis := _practice_hidden_axis()
	var start := _practice_slice
	if start < 0:
		# Leave the object's own slice span on the first step.
		var coordinates: Array = _practice.cells.map(func(cell): return int(cell[axis]))
		start = coordinates.min() if direction < 0 else coordinates.max()
	_practice_slice = posmod(start + direction, int(_current_snapshot.board_shape[axis]))


# board_<axis>_<neg|pos>: one cell smaller/larger along that axis, within the
# Live board contract. The Explorer restarts its piece on the new board; the
# configured Play setup is untouched.
func _resize_practice_board(action: String) -> void:
	var parts := action.split("_")
	var axis := "xyzw".find(parts[1]) if parts.size() == 3 else -1
	var shape: Array = _practice.board_shape()
	if axis < 0 or axis >= shape.size():
		return
	var mode_name: String = {2: MODE_LIVE_2D, 3: MODE_LIVE_3D, 4: MODE_LIVE_4D}[_practice.dimension()]
	var spec: Dictionary = BoardExtentContractV1.mode_spec(mode_name)
	var resized := shape.duplicate()
	resized[axis] = clampi(int(shape[axis]) + (1 if parts[2] == "pos" else -1), int(spec.axis_minima[axis]), int(spec.axis_maxima[axis]))
	if _practice.square_surface():
		var side := clampi(int(shape[0]) + (1 if parts[2] == "pos" else -1), maxi(int(spec.axis_minima[0]), int(spec.axis_minima[1])), mini(int(spec.axis_maxima[0]), int(spec.axis_maxima[1])))
		resized = [side, side]
	if resized != shape:
		_practice.resize_board(resized)
	_practice_slice = -1
	_refresh_practice_snapshot()
	_fit_view()


func _refresh_practice_snapshot() -> void:
	if _practice == null:
		return
	if _practice_slice >= 0:
		_practice_slice = mini(_practice_slice, int(_current_snapshot.board_shape[_practice_hidden_axis()]) - 1)
	_current_snapshot = _practice.snapshot(_practice_neighbors, _practice_hidden_axis(), _practice_slice)
	_refresh_render()
	_refresh_practice_panel()


func _refresh_practice_panel() -> void:
	if _practice.dimension() == 4:
		_hud.set_practice_view_basis(_live_4d_basis.indicator_snapshot())
	var mode_name: String = {2: MODE_LIVE_2D, 3: MODE_LIVE_3D, 4: MODE_LIVE_4D}[_practice.dimension()]
	var spec: Dictionary = BoardExtentContractV1.mode_spec(mode_name)
	_hud.set_practice_state(_practice.dimension(), _practice.feedback, _practice.piece_names(), _practice.selected_piece, _practice.topology, _practice.board_shape(), spec.get("axis_minima", []), spec.get("axis_maxima", []))


func _refresh_hud() -> void:
	_sync_live_feedback_suspension()
	if _practice != null:
		# Practice has its own readouts. Re-entering ordinary Live HUD setup
		# here restyles/reparents the side panel on every object command.
		_refresh_camera_status()
		return
	_hud.set_waiting_to_start(_waiting_to_start)
	_refresh_control_frame_presentation()
	var game_over := false
	if _is_live_mode():
		game_over = _live_snapshot_game_over()
		var dimension := _live_dimension(_mode)
		if not game_over:
			_hud.set_next_piece_preview(_live_bridge.live_next_piece_preview(dimension))
		_hud.set_hold_piece_state(_live_bridge.live_held_piece_preview(dimension), _live_bridge.live_hold_available(dimension))
	if _mode == MODE_LIVE_2D:
		_hud.set_live_2d_mode(
			_live_modes[MODE_LIVE_2D].paused,
			game_over,
			_live_snapshot_last_command(),
			_live_snapshot_game_over_reason(),
			_live_gravity_interval_seconds
		)
	elif _mode == MODE_LIVE_3D:
		_hud.set_live_3d_mode(
			_live_modes[MODE_LIVE_3D].paused,
			game_over,
			_live_snapshot_last_command(),
			_live_snapshot_game_over_reason(),
			_live_gravity_interval_seconds
		)
	elif _mode == MODE_LIVE_4D:
		_hud.set_live_4d_basis_snapshot(_live_4d_basis_hud_snapshot())
		_hud.set_live_4d_mode(
			_live_modes[MODE_LIVE_4D].paused,
			game_over,
			_live_snapshot_last_command(),
			_live_snapshot_game_over_reason(),
			_live_gravity_interval_seconds
		)
	else:
		_refresh_viewer_labels()
	if _current_snapshot.is_empty():
		return
	_refresh_camera_status()
	_hud.set_summary(
		str(_current_snapshot.get("trace_type", "")),
		str(_current_snapshot.get("case_id", "")),
		int(_current_snapshot.get("dimension", 0)),
		int(_current_snapshot.get("frame_index", 0)),
		_next_frame_index(),
		int(_current_snapshot.get("frame_count", 0)),
		str(_current_snapshot.get("state_hash", ""))
	)
	_hud.set_snapshot(_current_snapshot, _diagnostics_visible)


func _refresh_camera_status() -> void:
	if _hud == null:
		return
	_resolve_scene_nodes()
	if _camera_rig != null and _camera_rig.has_method("view_status_text"):
		_hud.set_camera_status(_camera_rig.view_status_text())
	_refresh_control_frame_presentation()
	if _practice != null:
		_refresh_practice_panel()


func _live_4d_basis_hud_snapshot() -> Dictionary:
	var result: Dictionary = _live_4d_basis.indicator_snapshot()
	var shape: Array = _current_snapshot.get("board_shape", [])
	result["visible_dimensions"] = _live_4d_basis.visible_dimensions(shape) if shape.size() == 4 else []
	result["layer_count"] = _live_4d_basis.layer_count(shape) if shape.size() == 4 else 1
	var active_layers := []
	if shape.size() == 4:
		for cell in _current_snapshot.get("active_cells", []):
			var mapped: Dictionary = _live_4d_basis.presentation_coordinate(cell.get("position", []), shape)
			if bool(mapped.get("ok", false)) and not active_layers.has(int(mapped.get("layer_index", -1))):
				active_layers.append(int(mapped.get("layer_index", -1)))
	active_layers.sort()
	result["active_layers"] = active_layers
	return result


func _sync_control_frames_from_setup(mode: String) -> void:
	if _hud == null or not _hud.has_method("live_control_frames"):
		return
	var frames: Dictionary = _hud.live_control_frames(mode)
	_translation_frame = ControlFrameMappingScript.normalize_frame(str(frames.get("translation_frame", _translation_frame)))
	_rotation_frame = ControlFrameMappingScript.normalize_frame(str(frames.get("rotation_frame", _rotation_frame)))


func _refresh_control_frame_presentation() -> bool:
	if _mode not in [MODE_LIVE_2D, MODE_LIVE_3D, MODE_LIVE_4D]:
		_control_frame_presentation_key = ""
		return false
	var dimension := 4 if _mode == MODE_LIVE_4D else (3 if _mode == MODE_LIVE_3D else 2)
	var mapping = _control_frame_mapping(dimension)
	var snapshot: Dictionary = mapping.effective_translation_snapshot(_translation_frame)
	snapshot["rotation_frame"] = _rotation_frame
	var presentation_key := "%s|%s" % [_mode, str(snapshot)]
	var changed := presentation_key != _control_frame_presentation_key
	_control_frame_presentation_key = presentation_key
	if _camera_rig != null:
		var live_4d_state_applied := false
		if dimension == 4 and _camera_rig.has_method("set_live_4d_orientation_state"):
			live_4d_state_applied = bool(_camera_rig.set_live_4d_orientation_state(
				_live_4d_basis,
				_live_4d_local_orientation,
				snapshot
			))
		# The combined 4D seam declines incomplete state (for example before the
		# basis and local orientation exist). Fall back rather than leave the rig
		# rendering the previous presentation's orientation.
		if not live_4d_state_applied and _camera_rig.has_method("set_control_frame_mapping"):
			_camera_rig.set_control_frame_mapping(snapshot)
	if _hud != null and _hud.has_method("set_control_frame_snapshot"):
		_hud.set_control_frame_snapshot(snapshot)
	return changed


func _connect_camera_control_frame_signal() -> void:
	if _camera_rig == null or not _camera_rig.has_signal("presented_orientation_changed"):
		return
	var callback := Callable(self, "_on_camera_presented_orientation_changed")
	if not _camera_rig.is_connected("presented_orientation_changed", callback):
		_camera_rig.connect("presented_orientation_changed", callback)


func _on_camera_presented_orientation_changed() -> void:
	if _mode in [MODE_LIVE_2D, MODE_LIVE_3D] and _refresh_control_frame_presentation():
		_refresh_hud()


func _start_configured_live_game(
	setup: Dictionary,
	preserve_current_view: bool = false,
	wait_for_start: bool = false,
	for_explorer: bool = false
) -> bool:
	var native_setup := setup.duplicate(true)
	native_setup.erase("progression")
	_clear_practice()
	var mode_name := str(setup.get("mode", ""))
	_sync_control_frames_from_setup(mode_name)
	if not _live_modes.has(mode_name):
		push_error("Unknown live mode: %s" % mode_name)
		return false
	_finish_history("switch" if for_explorer else "restart")
	_live_feedback_router.cancel("configuration")
	var validation: Dictionary = _live_bridge.live_configure_checked(_live_dimension(mode_name), native_setup)
	var configured := bool(validation.get("ok", false))
	_live_modes[mode_name].session_started = configured
	# The native session now holds another board, so a parked game is gone.
	_live_modes[mode_name].parked = {}
	if _history != null:
		if configured:
			_finish_history_left_at_menu()
		_history.finish_parked("restart", mode_name)
	if not configured:
		_live_feedback_router.cancel("configuration_failed")
		push_error("Native live session rejected setup: %s" % str(validation.get("errors", [])))
		return false
	_active_live_setup = setup.duplicate(true)
	_live_gravity_interval_seconds = _gravity_interval_for_setup(_active_live_setup)
	_enter_live_mode(mode_name, preserve_current_view, wait_for_start)
	if not for_explorer:
		_history_start()
		_history_tick()
	return true


# Changing dimension during Play sets the game aside and picks up the one left
# in the other dimension, if any. From the Main Menu, Play starts a new game.
func _select_play_dimension(mode_name: String) -> void:
	var switching := _is_live_viewer_active()
	if switching and mode_name != _mode:
		_park_live_game()
	if (switching and _resume_parked_game(mode_name)) or _start_ordinary_live_mode(mode_name, false, _waiting_to_start):
		_remember_launch_view("play")


# The native core keeps one session per dimension, so only what the app holds
# once for all of them is stored: pace, view, setup and history record.
func _park_live_game() -> void:
	if _practice != null or _waiting_to_start or _live_snapshot_game_over() or _camera_rig == null:
		return
	_end_inspection()
	_history_tick()
	_live_modes[_mode].parked = {
		"setup": _active_live_setup.duplicate(true),
		"interval": _live_gravity_interval_seconds,
		"elapsed": _live_tick_accumulator,
		"lock_delay": _live_lock_delay,
		"paused": _live_mode_paused(),
		"view": _capture_view(),
		"basis": _live_4d_basis if _mode == MODE_LIVE_4D else _camera_rig.board_basis(),
	}
	_live_lock_delay = LiveLockDelayScript.load_config()
	if _history != null:
		_history.park(_mode)


func _resume_parked_game(mode_name: String) -> bool:
	var live: LiveModeState = _live_modes[mode_name]
	if live.parked.is_empty():
		return false
	var parked := live.parked
	live.parked = {}
	_clear_practice()
	_finish_history("switch")
	_sync_control_frames_from_setup(mode_name)
	_live_feedback_router.cancel("configuration")
	_active_live_setup = parked.setup
	_enter_live_mode(mode_name)
	_set_live_pause_states(mode_name, parked.paused)
	_live_gravity_interval_seconds = parked.interval
	_live_tick_accumulator = parked.elapsed
	_live_lock_delay = parked.lock_delay
	if mode_name == MODE_LIVE_4D:
		_live_4d_basis = parked.basis
		_renderer.set_live_4d_basis(_live_4d_basis, false)
		_refresh_live_4d_presentation(true)
	else:
		_camera_rig.set_board_basis(parked.basis)
	_restore_view(parked.view)
	if _history != null:
		_history.resume(mode_name)
		_history_tick()
	_refresh_hud()
	return true


# Tab cycles 2D -> 3D -> 4D -> 2D within the current surface: Play in the
# cockpit, Explore in the Explorer. Replay Demos is a diagnostic reached only
# from Advanced / Diagnostics, never by Tab (owner, 2026-12-11).
func _next_play_mode(mode_name: String) -> String:
	if mode_name == MODE_LIVE_2D:
		return MODE_LIVE_3D
	if mode_name == MODE_LIVE_3D:
		return MODE_LIVE_4D
	return MODE_LIVE_2D


func _start_ordinary_live_mode(
	mode_name: String,
	preserve_current_view: bool = false,
	wait_for_start: bool = false
) -> bool:
	if _hud == null or not _hud.has_method("configured_live_setup"):
		push_error("Ordinary live entry requires the configured game setup provider")
		return false
	var setup = _hud.configured_live_setup(mode_name)
	if not (setup is Dictionary) or str(setup.get("mode", "")) != mode_name:
		push_error("Ordinary live entry has no valid setup for %s" % mode_name)
		return false
	return _start_configured_live_game((setup as Dictionary).duplicate(true), preserve_current_view, wait_for_start)


func _start_new_random_game() -> void:
	if _waiting_to_start:
		return
	if _practice != null:
		_practice_action("retry")
		return
	# Legacy internal name; the action now starts another game for either seed
	# policy. Checked native configuration owns seed selection from frozen setup.
	if _active_live_setup.is_empty():
		return
	_end_inspection()
	_start_configured_live_game(_active_live_setup.duplicate(true), true)


# tet4d-semantic-boundary: allow adapter-routing
func _gravity_interval_for_setup(setup: Dictionary) -> float:
	var config_bundle: Dictionary = _bundle.get("config", {})
	var source_files: Dictionary = config_bundle.get("source_files", {})
	var tuning_record: Dictionary = source_files.get("config/gameplay/tuning.json", {})
	var tuning: Dictionary = tuning_record.get("payload", {})
	var curves: Dictionary = tuning.get("speed_curve", {})
	var mode_name := str(setup.get("mode", ""))
	var curve_key := "2d" if mode_name == MODE_LIVE_2D else ("3d" if mode_name == MODE_LIVE_3D else "4d_plus")
	var curve: Dictionary = curves.get(curve_key, {})
	var speed := int(setup.get("initial_speed_level", 1))
	var base_ms := int(curve["base_ms"])
	var min_ms := int(curve["min_ms"])
	var interval_ms := _live_bridge.gravity_interval_ms(speed, base_ms, min_ms, float(curve["exponent"]))
	if not is_finite(interval_ms):
		push_error("Invalid gravity curve configuration for %s" % mode_name)
	return interval_ms / 1000.0


func _enter_live_mode(mode_name: String, preserve_current_view: bool = false, wait_for_start: bool = false) -> void:
	_prepare_live_mode_entry(mode_name, preserve_current_view)
	_waiting_to_start = wait_for_start
	_set_live_pause_states(mode_name, wait_for_start)
	if not _live_modes[mode_name].session_started:
		_reset_native_live_session(mode_name)
	_refresh_live_snapshot(mode_name)
	_begin_live_feedback_session(mode_name)
	if not preserve_current_view:
		_establish_canonical_view_and_fit(mode_name)
	_hud.show_replay_viewer()
	if not preserve_current_view:
		_fit_view()
	if mode_name != MODE_LIVE_2D:
		_refresh_live_snapshot(mode_name)


func _prepare_live_mode_entry(mode_name: String, preserve_current_view: bool = false) -> void:
	_cancel_indicator()
	_end_inspection(false)
	_waiting_to_start = false
	_clear_retained_live_navigation_state()
	if not preserve_current_view or _mode != mode_name:
		if _p4_inspector != null and _renderer.experimental_4d_view != TraceCoordinateMapper.View4D.W_SLICES:
			_p4_inspector.reset()
			_renderer.experimental_4d_view = TraceCoordinateMapper.View4D.W_SLICES
		if _mode == MODE_LIVE_4D:
			_clear_live_4d_presentation_state(false)
		elif _camera_rig != null:
			_camera_rig.clear_presentation_state()
	_mode = mode_name
	_on_live_entry()
	_hud.set_live_keyboard_capture(true)
	_clear_live_ui_focus()
	_live_tick_accumulator = 0.0
	_live_lock_delay.start_piece()
	_reset_live_repeat_state()


func _return_to_main_menu() -> void:
	_cancel_indicator()
	_end_inspection()
	_note_guide_action("main_menu")
	if _is_live_mode():
		_retained_live_navigation_mode = _mode
		_retained_live_navigation_paused = _live_mode_paused()
		# The same game can still come back, so its record waits with it.
		if _history != null:
			_history_tick()
			_history.park(_mode)
	else:
		_clear_retained_live_navigation_state()
	_pause_viewer()
	_set_live_pause_states()
	_reset_live_repeat_state()
	_hud.set_live_keyboard_capture(false)
	_clear_ghost_cache()
	if _mode == MODE_LIVE_4D:
		_clear_live_4d_presentation_state(true)
	else:
		if _camera_rig != null:
			_camera_rig.clear_presentation_state()
		_refresh_render()
	_hud.show_screen(ReplayHud.SCREEN_MAIN_MENU)


func _return_to_viewer_from_navigation() -> void:
	if not _is_live_mode():
		_hud.show_replay_viewer()
		return
	if _retained_live_navigation_mode != _mode:
		_hud.show_replay_viewer()
		return
	var retained_pause := _retained_live_navigation_paused
	_pause_viewer()
	_set_live_pause_states(_mode, retained_pause)
	_live_modes[_mode].session_started = true
	_live_tick_accumulator = 0.0
	_reset_live_repeat_state()
	_hud.set_live_keyboard_capture(true)
	_clear_live_ui_focus()
	_refresh_live_snapshot(_mode)
	_establish_canonical_view_and_fit(_mode)
	_hud.show_replay_viewer()
	_refresh_live_snapshot(_mode)
	_clear_live_ui_focus()
	if _history != null:
		_history.resume(_mode)
		_history_tick()
	_clear_retained_live_navigation_state()


# A game left at the Main Menu and not returned to ended there.
func _finish_history_left_at_menu() -> void:
	if _history != null and not _retained_live_navigation_mode.is_empty():
		_history.finish_parked("quit", _retained_live_navigation_mode)


# A handheld system may end a paused app without telling it, so the record is
# saved now. A game that is returned to continues in a record of its own.
func _save_history_left_at_menu() -> void:
	if _history == null or not _history.is_parked(_retained_live_navigation_mode):
		return
	_finish_history_left_at_menu()
	_history_start("explorer" if _practice != null else "play")
	_history.park(_retained_live_navigation_mode)


func _clear_retained_live_navigation_state() -> void:
	_finish_history_left_at_menu()
	_retained_live_navigation_mode = ""
	_retained_live_navigation_paused = false


func _change_live_setup(mode_name: String) -> void:
	_clear_retained_live_navigation_state()
	_pause_viewer()
	_set_live_pause_states()
	_reset_live_repeat_state()
	_hud.set_live_keyboard_capture(false)
	_clear_ghost_cache()
	if _mode == MODE_LIVE_4D:
		_clear_live_4d_presentation_state(true)
	else:
		if _camera_rig != null:
			_camera_rig.clear_presentation_state()
		_refresh_render()
	_hud.open_game_setup(mode_name)


func _clear_live_ui_focus() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var focus_owner := viewport.gui_get_focus_owner()
	if focus_owner != null:
		focus_owner.release_focus()


# Serial transaction: never dispatch twice to obtain a receipt. Presentation
# failure/empty tokens must not gate gameplay or replace its legacy result.
func _live_command(mode_name: String, command: String, origin: String = "direct", intent: String = "") -> void:
	_live_completion_geometry.begin_transaction()
	_sync_live_feedback_suspension()
	var before: int = _current_snapshot.get("speed_level", 0) if _live_feedback_snapshot_valid else 0
	var token: Dictionary = _live_feedback_router.begin_attempt(command, origin, intent)
	var result: String = _live_bridge.live_apply_command(_live_dimension(mode_name), command)
	var receipt: Dictionary = _live_feedback_receipt(mode_name)
	_update_live_drop_timing(command, result)
	_refresh_live_snapshot(mode_name)
	_apply_lock_delay(mode_name, command, receipt)
	if _history != null and not _history.doc.is_empty():
		_history_tick()
		if _history.doc.kind == "play":
			_history.observe(command,origin,receipt,_current_snapshot,_live_snapshot_game_over())
		elif command != "tick":
			_history.action(command,receipt.get("outcome") == "accepted")
	var observation := {"valid": _live_feedback_snapshot_valid}
	if _live_feedback_snapshot_valid and before > 0:
		var progression: Dictionary = _live_progression_settings(mode_name)
		observation["progression"] = {"enabled": bool(progression.get("auto_speedup_enabled", false)),
			"before": before, "after": int(_current_snapshot.get("speed_level", before))}
	var events: Array = _live_feedback_router.consume(token, receipt, observation)
	if command == "reset":
		_begin_live_feedback_session(mode_name)
	if not events.is_empty():
		_live_completion_geometry.consume(events, _current_snapshot.get("board_shape", []))
		var terminal := false
		var locked := false
		for event in events:
			terminal = terminal or event.kind == "game_over"
			locked = locked or event.kind == "piece_locked"
		var geometry: Dictionary = live_completion_geometry()
		if terminal:
			_renderer.cancel_completion()
			_renderer.begin_endgame(_current_snapshot)
		elif not geometry.is_empty():
			_renderer.begin_completion(geometry)
		elif locked:
			_renderer.cancel_completion()
		live_feedback_events.emit(events)


func live_completion_geometry() -> Dictionary:
	return _live_completion_geometry.snapshot(_live_4d_basis)


func _initialize_live_audio() -> void:
	if _live_feedback_audio != null:
		return
	_live_feedback_audio = LiveFeedbackAudioScript.new()
	add_child(_live_feedback_audio)
	_live_feedback_audio.bind_router(_live_feedback_router)
	var sources: Dictionary = _bundle.get("config", {}).get("source_files", {})
	var config: Dictionary = sources.get("config/audio/sfx.json", {}).get("payload", {})
	if not _live_feedback_audio.configure(config):
		push_warning("Gameplay audio disabled: %s" % _live_feedback_audio.diagnostic())
	_live_feedback_audio.apply_settings(_hud.audio_preferences())
	var feedback_config: Dictionary = sources.get("config/ui/gameplay_feedback.json", {}).get("payload", {})
	if not _renderer.configure_completion(feedback_config):
		push_warning("Completion animation disabled: invalid feedback configuration")
	_live_feedback_router.invalidated.connect(_renderer.cancel_completion)
	_live_feedback_router.invalidated.connect(_renderer.cancel_endgame)
	_renderer.completion_wave.connect(_live_feedback_audio.play_completion_wave)
	_renderer.completion_finished.connect(_live_feedback_audio.finish_completion)
	live_feedback_events.connect(func(events: Array): _live_feedback_audio.consume(events, -1, _renderer.completion_animated()))


func _on_audio_settings_changed(settings: Dictionary) -> void:
	if _live_feedback_audio != null:
		_live_feedback_audio.apply_settings(settings)
	if _presentation_profile != null:
		_presentation_profile = _presentation_profile.with_overrides(_hud.audio_profile_values())


func _live_feedback_receipt(mode_name: String) -> Dictionary:
	if _live_bridge == null or not _live_bridge.has_method("live_last_transition_receipt"):
		return {}
	return _live_bridge.live_last_transition_receipt(_live_dimension(mode_name))


func _begin_live_feedback_session(mode_name: String) -> void:
	var receipt: Dictionary = _live_feedback_receipt(mode_name)
	if typeof(receipt.get("revision")) == TYPE_INT:
		_live_feedback_router.begin_session(_live_dimension(mode_name), receipt.revision)
	else:
		_live_feedback_router.cancel("session_receipt_missing")
	_sync_live_feedback_suspension()


func _sync_live_feedback_suspension() -> void:
	var suspended := not _is_live_mode() or _practice != null or _live_mode_paused() or not _explorer_window_focused
	# The guide only freezes elapsed time (gravity). Moves the player makes
	# while it is open still run, so their pops, sounds and endgame release
	# play as usual; otherwise a game could end in the guide with no release.
	if _hud != null:
		suspended = suspended or _hud.visiting_game_settings() or _hud.live_interaction_owns_input()
	_live_feedback_router.set_suspended(suspended)


func _exit_tree() -> void:
	_finish_all_history()
	_live_completion_geometry.dispose()
	_live_feedback_router.dispose()


func _update_live_drop_timing(command: String, result: String) -> void:
	if command == "hard_drop" or (command == "soft_drop" and result.contains("last_command_status=accepted")):
		_live_tick_accumulator = 0.0


func _apply_lock_delay(mode_name: String, command: String, receipt: Dictionary) -> void:
	if receipt.get("outcome") != "accepted" or _live_snapshot_game_over():
		return
	# Only a hold that swaps the piece counts; a refused one must earn nothing.
	if command in ["reset", "hold"] or bool(receipt.get("lock", {}).get("completed", false)):
		_live_lock_delay.start_piece()
	_live_tick_accumulator = _live_lock_delay.elapsed_after(
		command, _live_piece_grounded(mode_name), _live_tick_accumulator, _live_gravity_interval_seconds)


# The native core owns collision: a piece rests when its own landing query
# returns the cells it already occupies.
# tet4d-semantic-boundary: allow adapter-routing
func _live_piece_grounded(mode_name: String) -> bool:
	var landing: Dictionary = _live_bridge.live_hard_drop_destination(_live_dimension(mode_name))
	var active: Array = _current_snapshot.get("active_cells", [])
	var cells: Array = landing.get("cells", [])
	if not bool(landing.get("ok", false)) or active.is_empty() or active.size() != cells.size():
		return false
	for index in active.size():
		var position: Array = active[index].get("position", [])
		if position.size() != cells[index].size():
			return false
		for axis in position.size():
			if int(position[axis]) != int(cells[index][axis]):
				return false
	return true


func _dispatch_live_command(mode_name: String, command: String, origin: String = "direct", intent: String = "") -> bool:
	if _live_modes[mode_name].paused or _live_snapshot_game_over():
		return false
	_live_command(mode_name, command, origin, intent)
	return true


func _dispatch_live_control_intent(mode_name: String, intent: String, origin: String = "direct") -> bool:
	var mapping = _control_frame_mapping(_live_dimension(mode_name))
	return _dispatch_live_command(mode_name, mapping.translation_command(intent, _translation_frame), origin, intent)


func _dispatch_live_rotation_intent(mode_name: String, intent: String) -> bool:
	_flash_legend_plane(intent.get_slice("_", 1), false)
	var mapping = _control_frame_mapping(_live_dimension(mode_name))
	return _dispatch_live_command(mode_name, mapping.rotation_command(intent, _rotation_frame), "direct", intent)


# Player-initiated shell actions that a guide step may teach. Only live play
# shows the guide; replay and explorer actions never advance it.
func _note_guide_action(action: String) -> void:
	if _history != null and action in ["fit_view","reset_view"]:
		_history.action("camera_"+action)
	if _hud != null and _is_live_mode() and _practice == null:
		_hud.note_onboarding_action(action)


func _live_dimension(mode_name: String) -> int:
	return 2 if mode_name == MODE_LIVE_2D else (3 if mode_name == MODE_LIVE_3D else 4)


func _control_frame_mapping(dimension: int):
	if dimension >= 4:
		return ControlFrameMappingScript.for_4d(
			_live_4d_basis,
			_live_4d_local_orientation.local_yaw
		)
	var yaw := _camera_rig.control_frame_yaw() if _camera_rig != null and _camera_rig.has_method("control_frame_yaw") else 0.0
	var basis = _camera_rig.board_basis() if _camera_rig != null and _camera_rig.has_method("board_basis") else null
	return ControlFrameMappingScript.for_3d(yaw, basis) if dimension == 3 else ControlFrameMappingScript.for_2d(yaw, basis)


# The shared legend draws where each movement key and rotation axis points on
# screen. Axis names cannot carry that: under view-relative controls the same
# key keeps its on-screen effect while its board axis changes with the view,
# so the old labels changed (X -> Z) exactly when nothing changed for the hand.
func _publish_legend_screen_directions() -> void:
	if _hud == null or not _hud.has_method("set_legend_screen_directions"):
		return
	var dimension: int = _renderer.presented_board_shape().size()
	var directions := _legend_screen_directions(dimension)
	var depths := _legend_screen_depths(dimension)
	if depths == _published_legend_depths and _legend_directions_close(directions, _published_legend_directions):
		return
	_published_legend_directions = directions
	_published_legend_depths = depths
	_hud.set_legend_screen_directions(directions, depths)


# A free view: the movement keys whose step now runs along the line of sight, as
# +1 toward the viewer or -1 away. They have no arrow to draw. Play's bounded
# views never get there.
func _legend_screen_depths(dimension: int) -> Dictionary:
	var result := {}
	if not _turns_freely() or _camera_rig == null or _renderer == null:
		return result
	var mapping = _control_frame_mapping(dimension)
	for intent in ["move_x_neg", "move_x_pos", "move_y_neg", "move_y_pos", "move_z_neg", "move_z_pos", "move_w_neg", "move_w_pos"].slice(0, dimension * 2):
		var command := str(mapping.translation_command(intent, _translation_frame))
		var step := _shown_board_step(command)
		if step != Vector3.ZERO and ViewOrientationStatusScript.points_along_sight(step):
			result[intent] = signi(roundi(step.z))
	return result


# Where a one-cell board move goes as drawn, in camera space: x right, y up, z
# toward the viewer. Zero when the board has no room to show it.
func _shown_board_step(command: String) -> Vector3:
	if _renderer == null or not _renderer.has_method("cell_global_position"):
		return Vector3.ZERO
	var cells := _board_step_cells(_renderer.presented_board_shape(), "xyzw".find(command.get_slice("_", 1)), 1 if command.ends_with("_pos") else -1)
	if cells.is_empty():
		return Vector3.ZERO
	var from: Vector3 = _camera_rig.camera_space_point(_renderer.cell_global_position(cells[0]))
	var to: Vector3 = _camera_rig.camera_space_point(_renderer.cell_global_position(cells[1]))
	return (to - from).normalized()


# The board's middle cell and its neighbour along an axis; empty past the edge.
# Slices may wrap into rows, where a step from the middle one can jump back to
# the start of the next: a free view measures them between the first two. A board
# one slice wide has no such step either way.
func _board_step_cells(shape: Array, axis: int, direction: int) -> Array:
	if axis < 0 or axis >= shape.size():
		return []
	var origin: Array = shape.map(func(extent): return floori(float(extent) * 0.5))
	if _turns_freely() and shape.size() == 4 and axis == _practice_hidden_axis():
		origin[axis] = 0 if direction > 0 else mini(1, int(shape[axis]) - 1)
	var neighbour := origin.duplicate()
	neighbour[axis] = int(neighbour[axis]) + direction
	# Samples an in-board point for the legend arrow, never movement legality.
	# tet4d-semantic-boundary: allow display-only
	if int(neighbour[axis]) < 0 or int(neighbour[axis]) >= int(shape[axis]):
		return []
	return [origin, neighbour]


func _legend_screen_directions(dimension: int) -> Dictionary:
	var result := {}
	if _renderer == null or _camera_rig == null or not _renderer.has_method("cell_global_position"):
		return result
	var shape: Array = _renderer.presented_board_shape()
	if shape.size() != dimension:
		return result
	var mapping = _control_frame_mapping(dimension)
	var intents := ["move_x_neg", "move_x_pos", "move_y_neg", "move_y_pos", "move_z_neg", "move_z_pos", "move_w_neg", "move_w_pos"].slice(0, dimension * 2)
	# Measure the command each key dispatches, exactly as input routing does.
	for intent in intents:
		var command := str(mapping.translation_command(intent, _translation_frame))
		result[intent] = _board_axis_screen_direction(shape, "xyzw".find(command.get_slice("_", 1)), 1 if command.ends_with("_pos") else -1)
	var relative := LiveInputContractScript.rotation_follows_view(dimension) and ControlFrameMappingScript.normalize_frame(_rotation_frame) == ControlFrameMappingScript.FRAME_RELATIVE
	for local_index in range(dimension):
		var label := "xyzw"[local_index]
		var mapped: Dictionary = mapping.axis_for_local(label) if relative else {"axis": local_index, "sign": 1}
		# Preserve the same signed axes used by rotation_command; glyph Up opposes +Y.
		result[label] = _board_axis_screen_direction(shape, int(mapped.axis), int(mapped.sign) * (-1 if label == "y" else 1))
	return result


func _board_axis_screen_direction(shape: Array, axis: int, direction: int) -> Vector2:
	var cells := _board_step_cells(shape, axis, direction)
	if cells.is_empty():
		return Vector2.ZERO
	var from := _camera_rig.project_world_point(_renderer.cell_global_position(cells[0]))
	var to := _camera_rig.project_world_point(_renderer.cell_global_position(cells[1]))
	var delta := to - from
	return delta.normalized() if delta.length() > 0.5 else Vector2.ZERO


# Lights the legend row of the plane just used, so the key, its glyph and the
# change on the board are seen together.
func _flash_legend_plane(plane: String, view: bool) -> void:
	if _hud == null or not _hud.has_method("flash_legend_plane"):
		return
	var letters := Array(plane.to_lower().split(""))
	letters.sort_custom(func(a, b): return "xyzw".find(str(a)) < "xyzw".find(str(b)))
	_hud.flash_legend_plane("".join(PackedStringArray(letters)).to_upper(), view)


static func _legend_directions_close(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key in a:
		if not b.has(key) or (a[key] as Vector2).distance_to(b[key] as Vector2) > 0.02:
			return false
	return true


func _apply_live_4d_basis_turn(plane: String, direction: int) -> void:
	if not _inspection.is_empty():
		return
	if _renderer == null or _camera_rig == null or _mode not in [MODE_LIVE_2D, MODE_LIVE_3D, MODE_LIVE_4D]:
		return
	if _history != null:
		_history.action("camera_turn_"+plane+("_pos" if direction > 0 else "_neg"))
		_history.travel("orbit",90.0)
	_flash_legend_plane(plane, true)
	if _mode != MODE_LIVE_4D:
		# 2D and 3D have no slices to re-cut: the camera takes the turn.
		_camera_rig.set_board_basis(_camera_rig.board_basis().turned(plane, direction))
		_refresh_camera_status()
		return
	_live_4d_basis = _live_4d_basis.turned(plane, direction)
	if _practice != null:
		_practice_slice = -1
	_renderer.set_live_4d_basis(_live_4d_basis, true)
	_refresh_live_4d_presentation()
	if _practice != null:
		_refresh_practice_snapshot()
	_refresh_hud()


# Internal semantic seam used by lifecycle tests and future non-public tooling.
# It changes only exact presentation basis B and dependent layout/bounds.
func _reset_live_4d_basis_only() -> void:
	if not _inspection.is_empty():
		return
	if _mode != MODE_LIVE_4D:
		return
	_live_4d_basis = SliceBasis4DScript.free_inspection() if _practice != null else SliceBasis4DScript.identity()
	if _renderer != null:
		_renderer.set_live_4d_basis(_live_4d_basis, false)
	_refresh_live_4d_presentation()
	_refresh_hud()


# Restores the complete ephemeral Live-4D presentation state. Native gameplay,
# the frozen setup, and persisted shell preferences are deliberately excluded.
func _restore_live_4d_presentation_defaults() -> void:
	_live_4d_basis = SliceBasis4DScript.free_inspection() if _practice != null else SliceBasis4DScript.identity()
	_live_4d_local_orientation.set_normal_gameplay_angles(0.0, 0.0)
	if _renderer != null:
		_renderer.clear_presentation()
		_renderer.set_live_4d_basis(_live_4d_basis, false)
		_renderer.set_live_4d_local_orientation(_live_4d_local_orientation)
	_pending_fit_view = false


# Tears down presentation authority at session/mode boundaries. Setting
# end_session marks the native session for reconstruction on its next entry;
# native deterministic state is otherwise untouched at teardown time.
func _clear_live_4d_presentation_state(end_session: bool) -> void:
	_restore_live_4d_presentation_defaults()
	if _camera_rig != null:
		_camera_rig.clear_presentation_state()
	_clear_ghost_cache()
	_live_modes[MODE_LIVE_4D].last_rotation_label = "none"
	_live_modes[MODE_LIVE_4D].last_rotation_status = "none"
	if end_session:
		_live_modes[MODE_LIVE_4D].session_started = false


func _reset_native_live_session(mode_name: String) -> void:
	_end_inspection(false)
	_finish_history("restart")
	_live_feedback_router.cancel("reset")
	_live_bridge.live_reset(_live_dimension(mode_name))
	_begin_live_feedback_session(mode_name)
	_live_modes[mode_name].session_started = true


func _reset_live(mode_name: String) -> void:
	if _waiting_to_start:
		return
	_note_guide_action("restart")
	# The new game keeps the player's view, not the one held for inspection.
	_end_inspection()
	var live: LiveModeState = _live_modes[mode_name]
	live.last_rotation_label = "none"
	live.last_rotation_status = "none"
	# A random game deals a new order on every Restart (owner, Stage 56H). The
	# native reset keeps the effective seed by contract, so draw a fresh one by
	# configuring the same frozen setup again, as New Random Game does. A
	# fixed-seed game keeps its order: that is what the seed is for.
	if _restart_deals_new_order(mode_name) and _start_configured_live_game(_active_live_setup.duplicate(true), true):
		_live_tick_accumulator = 0.0
		_reset_live_repeat_state()
		return
	_reset_native_live_session(mode_name)
	_live_tick_accumulator = 0.0
	live.paused = false
	_reset_live_repeat_state()
	_refresh_live_snapshot(mode_name)
	_history_start()


func _restart_deals_new_order(mode_name: String) -> bool:
	return (
		_practice == null
		and str(_active_live_setup.get("mode", "")) == mode_name
		and str(_active_live_setup.get("random_mode", "")) == GameSetupSpecScript.RANDOM_MODE_TRUE_RANDOM
	)


func _toggle_live_pause(mode_name: String) -> void:
	if _waiting_to_start:
		return
	_note_guide_action("pause")
	var live: LiveModeState = _live_modes[mode_name]
	live.paused = not live.paused
	_history_tick()
	_reset_live_repeat_state()
	_refresh_hud()


func _set_live_pause_states(active_mode: String = "", active_paused: bool = false) -> void:
	for mode_name in _live_modes:
		_live_modes[mode_name].paused = mode_name != active_mode or active_paused
	_sync_live_feedback_suspension()


func _ensure_live_game_paused_for_focus_loss() -> void:
	if _practice != null:
		_reset_live_repeat_state()
		return
	# Window focus loss is a one-way lifecycle event, not an invocation of the
	# player's toggle: a paused or game-over session must remain exactly so.
	# `NOTIFICATION_WM_WINDOW_FOCUS_OUT` is the cross-platform notification for
	# the interactive Godot window, which is the app-shell boundary that owns
	# these live pause flags. Focus-in deliberately does not resume gameplay.
	if not _is_live_mode() or _live_mode_paused() or _live_snapshot_game_over():
		return
	_live_modes[_mode].paused = true
	_reset_live_repeat_state()
	_refresh_hud()


func _process_live_input_repeat(delta: float) -> void:
	match _mode:
		MODE_LIVE_2D:
			_process_live_repeat_pair("move_left", "move_right", ["live_move_left", "live_2d_move_left"], ["live_move_right", "live_2d_move_right"], delta)
		_:
			for axis in (["x", "z", "w"] if _mode == MODE_LIVE_4D else ["x", "z"]):
				var negative := "move_%s_neg" % axis
				var positive := "move_%s_pos" % axis
				_process_live_repeat_pair(negative, positive, [_mode + "_" + negative], [_mode + "_" + positive], delta)
	var soft_drop_actions := ["live_soft_drop", "live_2d_soft_drop"] if _mode == MODE_LIVE_2D else [_mode + "_soft_drop"]
	_process_live_repeat_action("soft_drop", _any_action_pressed(soft_drop_actions), LIVE_SOFT_DROP_REPEAT_INITIAL_DELAY_SECONDS, LIVE_SOFT_DROP_REPEAT_INTERVAL_SECONDS, delta)


func _process_live_repeat_pair(negative: String, positive: String, negative_actions: Array, positive_actions: Array, delta: float) -> void:
	var negative_held := _any_action_pressed(negative_actions)
	var positive_held := _any_action_pressed(positive_actions)
	if negative_held and positive_held:
		_reset_live_repeat_action(negative)
		_reset_live_repeat_action(positive)
		return
	_process_live_repeat_action(negative, negative_held, LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS, LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS, delta)
	_process_live_repeat_action(positive, positive_held, LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS, LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS, delta)


func _process_live_repeat_action(
	key: String,
	held: bool,
	initial_delay: float,
	repeat_interval: float,
	delta: float
) -> void:
	if not held:
		_reset_live_repeat_action(key)
		return
	if not bool(_live_repeat_held.get(key, false)):
		_live_repeat_held[key] = true
		_live_repeat_elapsed[key] = 0.0
		_live_repeat_next[key] = initial_delay
		return
	_live_repeat_elapsed[key] = float(_live_repeat_elapsed.get(key, 0.0)) + delta
	if float(_live_repeat_elapsed[key]) < float(_live_repeat_next[key]):
		return
	_live_repeat_elapsed[key] = _time_past_due(_live_repeat_elapsed[key], _live_repeat_next[key], repeat_interval)
	_live_repeat_next[key] = repeat_interval
	if key == "soft_drop":
		_dispatch_live_command(_mode, key, "repeat", key)
	else:
		_dispatch_live_control_intent(_mode, key, "repeat")


func _reset_live_repeat_state() -> void:
	_explorer_repeat_state.clear()
	_held_view_keys.clear()
	_physical_fallback_held.clear()
	for key in _live_repeat_held.keys():
		_reset_live_repeat_action(str(key))


func _reset_live_repeat_action(key: String) -> void:
	_live_repeat_held[key] = false
	_live_repeat_elapsed[key] = 0.0
	_live_repeat_next[key] = LIVE_SOFT_DROP_REPEAT_INITIAL_DELAY_SECONDS if key == "soft_drop" else LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS


func _live_mode_paused() -> bool:
	return _is_live_mode() and _live_modes[_mode].paused


func _refresh_live_snapshot(mode_name: String) -> void:
	_live_feedback_snapshot_valid = false
	if _practice != null:
		_refresh_practice_snapshot()
		return
	var dimension := _live_dimension(mode_name)
	var parsed = JSON.parse_string(_live_bridge.live_snapshot_json(dimension))
	if parsed is Dictionary:
		_live_feedback_snapshot_valid = true
		_current_snapshot = parsed
		_apply_live_progression(mode_name)
		if mode_name != MODE_LIVE_2D:
			_update_live_rotation_feedback(_live_modes[mode_name], _current_snapshot)
	else:
		_live_feedback_router.cancel("snapshot_invalid")
		_current_snapshot = _live_snapshot_fallback(
			mode_name,
			_live_bridge.live_state_hash(dimension),
			_live_bridge.live_status(dimension)
		)
	_refresh_ghost_cache()
	_refresh_render()
	_refresh_hud()


func _live_progression_settings(mode_name: String) -> Dictionary:
	var source_files: Dictionary = _bundle.get("config", {}).get("source_files", {})
	var defaults: Dictionary = source_files["config/menu/defaults.json"]["payload"]
	var mode_key := str(_live_dimension(mode_name)) + "d"
	return _active_live_setup.get("progression", defaults["settings"][mode_key])


# tet4d-semantic-boundary: allow adapter-routing
func _apply_live_progression(mode_name: String) -> void:
	var progression: Dictionary = _live_progression_settings(mode_name)
	var speed := _live_bridge.compute_speed_level(
		int(_current_snapshot.get("initial_speed_level", 1)),
		int(_current_snapshot.get("lines", 0)),
		bool(progression["auto_speedup_enabled"]), int(progression["lines_per_level"]))
	_current_snapshot["speed_level"] = speed
	var cadence_setup := _active_live_setup.duplicate(true)
	cadence_setup["initial_speed_level"] = speed
	_live_gravity_interval_seconds = _gravity_interval_for_setup(cadence_setup)


func _live_snapshot_fallback(mode_name: String, state_hash: String, status: String) -> Dictionary:
	var dimension := _live_dimension(mode_name)
	var case_id := "live_plain_%dd" % dimension
	var shape := BoardExtentContractV1.canonical_default_shape(mode_name)
	if _active_live_setup.get("mode", mode_name) == mode_name:
		shape = _active_live_setup.get("board_shape", shape)
	var detail := "" if dimension == 2 else " %dD" % dimension
	var snapshot := {
		"trace_type": mode_name,
		"case_id": case_id,
		"dimension": dimension,
		"frame_index": 0,
		"frame_count": 1,
		"state_hash": state_hash,
		"board_shape": shape.duplicate(),
		"active_cells": [],
		"locked_cells": [],
		"probe_markers": [],
		"event_markers": [],
		"particles": [],
		"event_lines": [],
		"metadata_lines": ["Failed to parse native live%s snapshot." % detail],
		"diagnostics_lines": [status],
		"energy_lines": [],
		"game_over": false,
		"game_over_reason": "",
		"trace_name": case_id,
		"entity_count": 0,
		"frame_count_matches_metadata": true,
		"entity_count_matches_metadata": true,
	}
	if dimension == 4:
		snapshot["w_slice_count"] = int(shape[3])
		snapshot["active_w"] = 0
	return snapshot


func _update_live_rotation_feedback(live: LiveModeState, snapshot: Dictionary) -> void:
	var rotation_label := _rotation_label_for_command(str(snapshot.get("last_command", "")))
	if rotation_label != "":
		live.last_rotation_label = rotation_label
		live.last_rotation_status = str(snapshot.get("last_command_status", "unknown"))
	snapshot["last_rotation_label"] = live.last_rotation_label
	snapshot["last_rotation_status"] = live.last_rotation_status


func _rotation_label_for_command(command: String) -> String:
	match command:
		"rotate_xy_neg":
			return "XY-"
		"rotate_xy_pos":
			return "XY+"
		"rotate_xz_neg":
			return "XZ-"
		"rotate_xz_pos":
			return "XZ+"
		"rotate_yz_neg":
			return "YZ-"
		"rotate_yz_pos":
			return "YZ+"
		"rotate_xw_neg":
			return "XW-"
		"rotate_xw_pos":
			return "XW+"
		"rotate_yw_neg":
			return "YW-"
		"rotate_yw_pos":
			return "YW+"
		"rotate_zw_neg":
			return "ZW-"
		"rotate_zw_pos":
			return "ZW+"
		_:
			return ""


func _live_snapshot_last_command() -> String:
	var last_command := str(_current_snapshot.get("last_command", ""))
	if not last_command.is_empty():
		return last_command
	for line in _current_snapshot.get("diagnostics_lines", []):
		var text := str(line)
		if text.begins_with("last_command: "):
			return text.substr("last_command: ".length())
	return ""


func _live_snapshot_game_over() -> bool:
	if _current_snapshot.has("game_over"):
		return bool(_current_snapshot.get("game_over", false))
	for line in _current_snapshot.get("diagnostics_lines", []):
		if str(line) == "game_over: true":
			return true
	return false


func _live_snapshot_game_over_reason() -> String:
	var reason := str(_current_snapshot.get("game_over_reason", ""))
	if not reason.is_empty():
		return reason
	for line in _current_snapshot.get("diagnostics_lines", []):
		var text := str(line)
		if text.begins_with("game_over_reason: "):
			return text.substr("game_over_reason: ".length())
	return ""


# Alt or Cmd makes a different key: such a chord matches only a binding that
# names it, so Alt+0 cannot reset and Alt+1 cannot turn a Play view. Shift and
# Ctrl stay loose, because soft drop is held while moving and rotating.
func _event_has_chord(event: InputEvent) -> bool:
	return event is InputEventKey and (event.alt_pressed or event.meta_pressed)


func _event_action_pressed(event: InputEvent, action_names: Array, exact_match: bool = false, allow_echo: bool = false) -> bool:
	exact_match = exact_match or _event_has_chord(event)
	for action_name in action_names:
		if event.is_action_pressed(str(action_name), allow_echo, exact_match):
			return true
	var positional := PhysicalKeyFallbackScript.synthesize(event, _physical_fallback_bound)
	if positional == null:
		return false
	for action_name in action_names:
		if positional.is_action_pressed(str(action_name), allow_echo, exact_match):
			return true
	return false


func _event_action_pressed_once(event: InputEvent, action_names: Array, exact_match: bool = false) -> bool:
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	return _event_action_pressed(event, action_names, exact_match)


func _event_is_escape(event: InputEvent) -> bool:
	return event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_ESCAPE


func _event_is_space_pressed_once(event: InputEvent) -> bool:
	return (
		event is InputEventKey
		and event.is_pressed()
		and not (event as InputEventKey).echo
		and (event as InputEventKey).keycode == KEY_SPACE
		and not _event_has_chord(event)
	)


func _event_key_pressed_once(event: InputEvent, keycodes: Array, unicode_chars: Array) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event := event as InputEventKey
	if not key_event.is_pressed() or key_event.echo:
		return false
	for keycode in keycodes:
		if key_event.keycode == keycode or key_event.physical_keycode == keycode:
			return true
	var typed_char := char(key_event.unicode) if key_event.unicode > 0 else ""
	return not typed_char.is_empty() and unicode_chars.has(typed_char)


func _handle_live_space_hard_drop() -> bool:
	if _mode == MODE_LIVE_4D:
		_dispatch_live_command(MODE_LIVE_4D, "hard_drop")
	elif _mode == MODE_LIVE_3D:
		_dispatch_live_command(MODE_LIVE_3D, "hard_drop")
	else:
		_dispatch_live_command(MODE_LIVE_2D, "hard_drop")
	return true


func _any_action_pressed(action_names: Array) -> bool:
	for action_name in action_names:
		if _chorded_held.has(str(action_name)):
			continue
		if Input.is_action_pressed(str(action_name)) or _physical_fallback_held.has(str(action_name)):
			return true
	return false


# Auto-repeat polls `Input`, which only knows the registered logical bindings.
# Positional fallbacks are therefore tracked explicitly across press/release so
# held movement repeats identically on every keyboard layout.
func _track_physical_fallback(event: InputEvent) -> void:
	var positional := PhysicalKeyFallbackScript.synthesize(event, _physical_fallback_bound)
	if positional == null:
		return
	for action_name in _live_repeat_action_names():
		if positional.is_action_pressed(str(action_name)) and not _event_has_chord(event):
			_physical_fallback_held[str(action_name)] = true
		elif positional.is_action_released(str(action_name)):
			_physical_fallback_held.erase(str(action_name))


func _track_chorded_keys(event: InputEventKey) -> void:
	if event.echo:
		return
	for action_name in _live_repeat_action_names():
		if not event.is_action(str(action_name)):
			continue
		if event.pressed and _event_has_chord(event):
			_chorded_held[str(action_name)] = true
		else:
			_chorded_held.erase(str(action_name))


func _live_repeat_action_names() -> Array:
	if _practice != null:
		return LiveInputContractScript.explorer_profile(_practice.dimension()).input_actions.filter(func(spec): return spec.get("repeat", false)).map(func(spec): return spec.action)
	return LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_2D] + LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_3D] + LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_4D]


func _is_live_mode() -> bool:
	return _live_modes.has(_mode)


func _is_live_viewer_active() -> bool:
	return _is_live_mode() and _hud != null and _hud.current_screen() == ReplayHud.SCREEN_VIEWER


func _ensure_input_map() -> void:
	_remove_key_action("quit", KEY_Q)
	# These IDs were briefly registered during Stage 54E-2c. Normal gameplay
	# has no roll control; erase stale process-local registrations as well as
	# omitting them from the durable action contract.
	for obsolete_action in ["live_4d_camera_roll_left", "live_4d_camera_roll_right"]:
		if InputMap.has_action(obsolete_action):
			InputMap.erase_action(obsolete_action)
	# Legacy action names used by Help and menu navigation in both products.
	# The contract owns their keys; Godot owns its built-in actions.
	for shell_action: String in LiveInputContractScript.SHELL_ACTION_SPECS:
		var shell_spec: Dictionary = LiveInputContractScript.SHELL_ACTION_SPECS[shell_action]
		if bool(shell_spec.get("builtin", false)):
			continue
		for keycode in shell_spec.get("keys", []):
			_ensure_key_action(shell_action, int(keycode) as Key)
	var live_action_specs := LiveInputContractScript.action_specs()
	_physical_fallback_bound = PhysicalKeyFallbackScript.bound_keycodes(live_action_specs)
	for action_name in live_action_specs:
		if InputMap.has_action(action_name):
			continue
		var spec: Dictionary = live_action_specs.get(action_name, {})
		for forbidden_key in spec.get("forbidden_keys", []):
			_remove_key_action(str(action_name), int(forbidden_key) as Key)
		var default_events := LiveInputContractScript.binding_events(str(action_name))
		InputMap.add_action(action_name)
		for binding_event in default_events:
			InputMap.action_add_event(action_name, binding_event)
	_ensure_mouse_action("camera_orbit", LiveInputContractScript.CAMERA_ORBIT_BUTTON)
	_ensure_mouse_action("camera_pan", LiveInputContractScript.CAMERA_PAN_BUTTON)
	_ensure_mouse_action("camera_zoom", MOUSE_BUTTON_WHEEL_UP)


func _ensure_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.keycode = keycode
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)


func _remove_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		return
	for raw_event in InputMap.action_get_events(action_name):
		if raw_event is InputEventKey and (raw_event as InputEventKey).keycode == keycode:
			InputMap.action_erase_event(action_name, raw_event)


func _ensure_mouse_action(action_name: String, button_index: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)
