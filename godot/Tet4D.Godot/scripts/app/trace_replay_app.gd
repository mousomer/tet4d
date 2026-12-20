extends Node

class_name TraceReplayApp

signal live_feedback_events(events: Array)

const LiveFeedbackRouterScript = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
var _live_feedback_router = LiveFeedbackRouterScript.new()
const CompletionGeometry = preload("res://scripts/presentation/feedback/live_completion_geometry.gd")
var _live_completion_geometry = CompletionGeometry.new()
var _live_feedback_snapshot_valid := false
const LiveFeedbackAudioScript = preload("res://scripts/presentation/audio/live_feedback_audio.gd")
var _live_feedback_audio

const BUNDLE_ROOT := "res://assets/tet4d_bundle"
const TRACE_FAMILIES := ["topology", "gameplay", "endgame"]
const STARTUP_TRACE_TYPE := "endgame"
const STARTUP_CASE_CANDIDATES := [
	"endgame_4d_wrap_all",
	"endgame_4d_elastic_if_stable",
	"endgame_4d_no_collision",
]
const REPLAY_BASE_FPS := 4.0
const P4SliceInspectorScript = preload("res://scripts/ui/p4_slice_inspector.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const TraceSceneRendererScript = preload("res://scripts/rendering/trace_scene_renderer.gd")
const CameraRigScript = preload("res://scripts/rendering/camera_rig.gd")
const AnimatedBackgroundScript = preload("res://scripts/rendering/animated_background.gd")
const CameraPresetScript = preload("res://scripts/presentation/camera_preset.gd")
const Tet4DCoreBridgeScript = preload("res://scripts/native/tet4d_core_bridge.gd")
const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const SliceBasis4DScript = preload("res://scripts/presentation/slice_basis_4d.gd")
const SliceLocalOrientationScript = preload("res://scripts/presentation/slice_local_orientation.gd")
const ControlFrameMappingScript = preload("res://scripts/presentation/control_frame_mapping.gd")
const GhostPieceModelScript = preload("res://scripts/presentation/ghost_piece_model.gd")
const PresentationProfileScript = preload("res://scripts/presentation/presentation_profile.gd")
const ShellPresentationPreferencesScript = preload("res://scripts/ui/settings/shell_presentation_preferences.gd")
const DesignValueScript = preload("res://scripts/design_lab/design_value.gd")
const PhysicalKeyFallbackScript = preload("res://scripts/input/physical_key_fallback.gd")
const DesignPlatformProfileScript = preload("res://scripts/platform/design_platform_profile.gd")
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
var _state := TracePlaybackState.new()
var _current_cases: Array = []
var _current_document: TraceDocument
var _current_snapshot: Dictionary = {}
var _playback_accumulator := 0.0
var _mouse_orbiting := false
var _mouse_panning := false
var _pending_fit_view := false
var _presentation_profile_revision := 0
var _presentation_layout_guard_revision := 0
var _presentation_layout_guard_active := false
var _mode := MODE_REPLAY
var _retained_live_navigation_mode := ""
var _retained_live_navigation_paused := false
var _launch_view_path := "user://launch_view.cfg"
var _waiting_to_start := false
class LiveModeState:
	var paused := false
	var session_started := false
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
var _published_legend_directions := {}
var _control_frame_presentation_key := ""
var _live_tick_accumulator := 0.0
var _live_gravity_interval_seconds := DEFAULT_LIVE_GRAVITY_INTERVAL_SECONDS
var _active_live_setup: Dictionary = {}
var _practice
var _practice_neighbors := false
var _explorer_repeat_state: Dictionary = {}
var _explorer_window_focused := true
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
var _platform_profile = DesignPlatformProfileScript.new()
var _live_bridge = Tet4DCoreBridgeScript.new()
var _ghost_model = GhostPieceModelScript.new()
var _ghost_enabled := true
var _ghost_semantic_revision := ""
var _ghost_query_count := 0
var _presentation_profile = PresentationProfileScript.canonical_defaults()

@export_enum("godot_game", "godot_designer") var product_id := "godot_designer"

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
	_players = preload("res://scripts/history/player_store.gd").new()
	_account = preload("res://scripts/history/account_session.gd").new()
	_sync = preload("res://scripts/history/history_sync.gd").new()
	add_child(_account)
	_account.setup(_players)
	add_child(_sync)
	_sync.setup(_players,_account)
	_history = preload("res://scripts/history/activity_recorder.gd").new(_players)
	_history.completed.connect(_sync.enqueue)
	_wire_hud()
	_hud.set_design_affordances_enabled(_is_designer_product())
	_build_world_in_game_viewport()
	if not _is_designer_product() and "--p4-prototype" in OS.get_cmdline_user_args():
		_install_p4_inspector()
	if _is_designer_product() and not _hud.configure_design_laboratory({
		"load_scenario": Callable(self, "_load_design_laboratory_scenario"),
		"apply_profile": Callable(self, "restore_presentation_design"),
		"apply_style": Callable(self, "apply_presentation_style"),
		"current_fingerprint": Callable(self, "_design_laboratory_fingerprint"),
		"capture_image": Callable(self, "_capture_design_laboratory_image"),
		"capture_readiness": Callable(self, "_design_capture_readiness"),
		"build_identity": Callable(self, "_design_laboratory_build_identity"),
	}):
		push_error("Design Laboratory could not be configured")
	if not _is_designer_product():
		_renderer.set_slice_spacing(GraphicalLanguageConfigScript.number("cockpit.board.slice_gutter_scale"), GraphicalLanguageConfigScript.number("cockpit.board.slice_label_side_pad"))
	_renderer.set_display_mode(_state.display_mode)
	_apply_world_palette(_state.display_mode)
	_hud.set_display_mode(_state.display_mode)
	_hud.apply_shell_settings()
	_load_bundle()
	_live_completion_geometry.bind_router(_live_feedback_router)
	_initialize_live_audio()
	if not _is_designer_product():
		if _p4_inspector == null or "--p4-overlap-drill" not in OS.get_cmdline_user_args() or not _start_p4_overlap_drill():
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
	_history_tick()
	if _renderer != null and _renderer.endgame_active():
		_renderer._release_suspended = not _is_live_mode() or _live_mode_paused() or not _explorer_window_focused or (_hud != null and _hud.live_interaction_owns_input())
	_update_p4_visibility()
	if _pending_fit_view:
		_fit_view()
	if _mode in [MODE_LIVE_2D, MODE_LIVE_3D, MODE_LIVE_4D]:
		_publish_legend_screen_directions()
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
				_live_tick_accumulator = 0.0
				_live_command(_mode, "tick", "gravity")
		return
	if _current_document == null or not _state.is_playing:
		return
	_playback_accumulator += delta * REPLAY_BASE_FPS * _state.playback_speed
	while _playback_accumulator >= 1.0:
		_playback_accumulator -= 1.0
		if not _advance_frame(1):
			if not _state.loop_enabled:
				_state.is_playing = false
				_playback_accumulator = 0.0
				_refresh_hud()
				break
			_state.current_frame_index = 0
			_playback_accumulator = 0.0
			_refresh_snapshot()
			break
	_state.interpolation_alpha = clampf(_playback_accumulator, 0.0, 1.0)
	_refresh_render()
	_refresh_hud()


func _input(event: InputEvent) -> void:
	if _p4_inspector != null and _is_live_viewer_active() and _p4_inspector.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if _hud != null and _hud.handle_window_mode_shortcut(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_track_physical_fallback(event)
	if _hud != null and _hud.handle_main_menu_shortcut(event):
		get_viewport().set_input_as_handled()
		return
	if not _is_live_viewer_active():
		return
	if (
		_hud != null
		and (event is InputEventMouseButton or event is InputEventMouseMotion)
		and _hud.presentation_designer_contains_global_point(event.position)
	):
		# Leave the event available to Godot GUI dispatch while preventing the
		# compact overlay from also orbiting, panning, zooming, or hard-dropping.
		return
	if _hud != null and _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return
	if _claim_explorer_movement_input(event):
		return
	if _practice == null and _mode == MODE_LIVE_4D and _handle_live_4d_camera_input(event):
		get_viewport().set_input_as_handled()
		return
	if _is_live_mode() and _event_is_camera_mouse_input(event) and _mouse_event_in_game_viewport(event):
		_handle_camera_input(event)
		get_viewport().set_input_as_handled()
		return
	if _is_live_mode() and not _waiting_to_start and _event_is_space_pressed_once(event):
		if _practice != null:
			if _explorer_window_focused and _event_action_pressed_once(event, ["explorer_replace_piece"]):
				_practice_action("replace")
		else:
			_handle_live_space_hard_drop()
		get_viewport().set_input_as_handled()


# Reserve movement before GUI focus navigation, including releases and OS echo.
# Fresh presses still use the same descriptor-driven dispatcher and held timers.
func _claim_explorer_movement_input(event: InputEvent) -> bool:
	if _practice == null or not _explorer_window_focused or not event is InputEventKey:
		return false
	var matching := event.duplicate() as InputEventKey
	matching.pressed = true
	matching.echo = false
	for spec in LiveInputContractScript.explorer_profile(_practice.dimension()).input_actions:
		if spec.kind == "move" and _event_action_pressed(matching, [spec.action], spec.get("exact", false)):
			_handle_explorer_input(event)
			get_viewport().set_input_as_handled()
			return true
	return false


# One descriptor-driven dispatcher; movement and Space reserve pre-GUI ownership.
# Remaining actions reach it through unhandled input.
func _handle_explorer_input(event: InputEvent) -> bool:
	if not _explorer_window_focused or not _is_live_viewer_active() or _hud.live_interaction_owns_input():
		_explorer_repeat_state.clear()
		return false
	var profile: Dictionary = LiveInputContractScript.explorer_profile(_practice.dimension())
	for spec in profile.input_actions:
		if not _event_action_pressed_once(event, [spec.action], spec.get("exact", false)):
			continue
		if spec.get("repeat", false):
			_explorer_repeat_state[spec.get("repeat_action", spec.action)] = {"started": false, "elapsed": 0.0, "next": LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS}
		_dispatch_explorer_intent(spec)
		get_viewport().set_input_as_handled()
		return true
	if _event_action_pressed_once(event, ["mode_toggle_replay_live"]):
		_practice_action("dimension_%d" % _live_dimension(_next_play_mode(_mode)))
		return true
	if _event_is_escape(event):
		_return_to_main_menu()
		return true
	if _mode != MODE_LIVE_4D and _event_action_pressed_once(event, ["replay_toggle_help"]):
		_hud.toggle_help()
		return true
	return false


func _dispatch_explorer_intent(spec: Dictionary) -> void:
	var command: String = spec.command
	if spec.get("relative", false):
		var mapping = _control_frame_mapping(_practice.dimension())
		if spec.kind == "rotate":
			_flash_legend_plane(command.get_slice("_", 1), false)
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
		var aliases: Array = axis.get("alias_actions", [])
		var negative := _any_action_pressed([axis.negative_action] + aliases.slice(0, 1))
		var positive := _any_action_pressed([axis.positive_action] + aliases.slice(1, 2))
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
			state.elapsed = 0.0
			state.next = LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS
			_dispatch_explorer_intent({"command": axis[prefix + "command"], "kind": "move", "relative": axis.relative})


func _unhandled_input(event: InputEvent) -> void:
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
	if event.is_action_pressed("mode_toggle_replay_live"):
		_enter_live_mode(MODE_LIVE_2D)
		_remember_launch_view("play")
		return
	if event.is_action_pressed("replay_prev_frame"):
		_step_frame(-1)
	elif event.is_action_pressed("replay_next_frame"):
		_step_frame(1)
	elif event.is_action_pressed("replay_play_pause"):
		_toggle_play_pause()
	elif event.is_action_pressed("replay_reset"):
		_reset_playback()
	elif event.is_action_pressed("replay_prev_case"):
		_select_case_relative(-1)
	elif event.is_action_pressed("replay_next_case"):
		_select_case_relative(1)
	elif event.is_action_pressed("replay_topology_family"):
		_select_trace_family("topology")
	elif event.is_action_pressed("replay_gameplay_family"):
		_select_trace_family("gameplay")
	elif event.is_action_pressed("replay_endgame_family"):
		_select_trace_family("endgame")
	elif event.is_action_pressed("replay_fit_view"):
		_fit_view()
	elif event.is_action_pressed("replay_toggle_help"):
		_hud.toggle_help()
	elif _event_action_pressed(event, ["quit", "replay_quit"]):
		if _hud.current_screen() == ReplayHud.SCREEN_MAIN_MENU:
			get_tree().quit()
		else:
			_return_to_main_menu()

	_handle_camera_input(event)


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
				_history.travel("orbit",rad_to_deg(event.relative.length()*_camera_rig.orbit_sensitivity*sensitivity))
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
	if event.is_action_pressed("mode_toggle_replay_live"):
		_select_play_dimension(_next_play_mode(_mode))
		return true
	if _mode == MODE_LIVE_4D and _practice == null:
		if _handle_live_4d_camera_input(event) or _handle_live_4d_basis_input(event):
			return true
	# Presentation only: allowed while paused or over, never touches gameplay.
	if _event_action_pressed(event, ["live_locked_opacity_down", "live_locked_opacity_up"]):
		_hud.step_locked_cell_opacity(1 if event.is_action_pressed("live_locked_opacity_up") else -1)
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
		# F rotates XZ in 3D/4D, so 2D fits the view by double-click like them.
		if _event_action_pressed_once(event, ["reset"]):
			_note_guide_action("reset_view")
			_reset_view()
			return true
		if event.is_action_pressed("replay_toggle_help"):
			_hud.toggle_help()
			return true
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


func _handle_live_4d_camera_input(event: InputEvent) -> bool:
	if _event_action_pressed_once(event, ["live_4d_camera_yaw_left"]):
		_history.action("camera_yaw_left")
		# `L` is passive relative to the outer camera, so its adapter inverts
		# a camera-space delta. Pass the inverse here to retain the public
		# local-orientation contract: O lowers L.local_yaw and L raises it.
		_nudge_live_4d_local_yaw(CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD)
		return true
	if _event_action_pressed_once(event, ["live_4d_camera_yaw_right"]):
		_history.action("camera_yaw_right")
		_nudge_live_4d_local_yaw(-CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD)
		return true
	if _event_action_pressed_once(event, ["live_4d_camera_pitch_up"]):
		_history.action("camera_pitch_up")
		_nudge_live_4d_local_pitch(CameraRigScript.LIVE_4D_CAMERA_PITCH_STEP_RAD)
		return true
	if _event_action_pressed_once(event, ["live_4d_camera_pitch_down"]):
		_history.action("camera_pitch_down")
		_nudge_live_4d_local_pitch(-CameraRigScript.LIVE_4D_CAMERA_PITCH_STEP_RAD)
		return true
	if _event_is_live_4d_zoom_in(event):
		_history.action("camera_zoom_in")
		if _camera_rig != null:
			_camera_rig.zoom(-1.0)
			_refresh_camera_status()
		return true
	if _event_is_live_4d_zoom_out(event):
		_history.action("camera_zoom_out")
		if _camera_rig != null:
			_camera_rig.zoom(1.0)
			_refresh_camera_status()
		return true
	return false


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
		_live_4d_local_orientation.local_pitch + delta_radians * sensitivity_factor * vertical_direction
	)


# Sole normal-game semantic boundary for mutable shared L. It keeps renderer
# geometry, oriented bounds, the renderer fit reference, and resolver/HUD
# consumers on the same orientation without invoking a native transition.
func _set_live_4d_local_orientation(yaw_radians: float, pitch_radians: float) -> bool:
	var before := _live_4d_local_orientation.snapshot()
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
	_refresh_render()
	_refresh_control_frame_presentation()


func _handle_live_4d_basis_input(event: InputEvent) -> bool:
	for spec in LiveInputContractScript.exact_camera_rotation_specs():
		# Public descriptors are passed through verbatim. SliceBasis4D owns the
		# XZ/zx compatibility normalization at its own boundary.
		var plane := str(spec.get("plane", "")).to_lower()
		if _event_action_pressed_once(event, [str(spec["negative_action"])]):
			_apply_live_4d_basis_turn(plane, -1)
			return true
		if _event_action_pressed_once(event, [str(spec["positive_action"])]):
			_apply_live_4d_basis_turn(plane, 1)
			return true
	if _event_action_pressed_once(event, ["reset"]):
		_reset_view()
		return true
	return false


var _history
var _players
var _account
var _sync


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
	var active := _is_live_viewer_active() and _explorer_window_focused and not _waiting_to_start
	active = active and (_practice != null or not _live_mode_paused()) and not _hud.live_interaction_owns_input()
	_history.tick(active and not help,help and _explorer_window_focused)


func _finish_history(reason: String) -> void:
	if _history != null and not _history.doc.is_empty():
		_history_tick()
		_history.finish(reason)


func _wire_hud() -> void:
	_hud.bind_profiles(_players,_history,_account,_sync)
	_hud.trace_family_selected.connect(func(trace_type: String) -> void:
		_select_trace_family(trace_type, "", false, false)
	)
	_hud.case_selected.connect(_select_case)
	_hud.previous_frame_requested.connect(func() -> void:
		_step_frame(-1)
	)
	_hud.next_frame_requested.connect(func() -> void:
		_step_frame(1)
	)
	_hud.audio_settings_changed.connect(_on_audio_settings_changed)
	_hud.onboarding_suspension_changed.connect(_sync_live_feedback_suspension)
	_hud.play_pause_requested.connect(_toggle_play_pause)
	_hud.reset_requested.connect(_reset_playback)
	_hud.frame_scrub_requested.connect(func(frame_index: int) -> void:
		_set_frame(frame_index)
	)
	_hud.playback_speed_changed.connect(func(value: float) -> void:
		_state.playback_speed = value
		_refresh_hud()
	)
	_hud.replay_loop_changed.connect(func(enabled: bool) -> void:
		_state.loop_enabled = enabled
	)
	_hud.presentation_profile_changed.connect(apply_presentation_profile)
	_hud.design_restoration_requested.connect(restore_presentation_design)
	_hud.camera_preset_requested.connect(func(id: String) -> void:
		var applied := _apply_live_4d_view_action(id) if _mode == MODE_LIVE_4D else (_camera_rig != null and _camera_rig.apply_outer_view_action(id))
		if applied and _camera_rig != null:
			_refresh_camera_status()
	)
	_hud.diagnostics_visibility_changed.connect(func(visible: bool) -> void:
		_state.diagnostics_visible = visible
		_refresh_hud()
	)
	_hud.fit_view_requested.connect(func() -> void:
		_note_guide_action("fit_view")
		_fit_view()
	)
	_hud.game_viewport_geometry_changed.connect(_on_game_viewport_geometry_changed)
	_hud.reset_view_requested.connect(func() -> void:
		_note_guide_action("reset_view")
		_reset_view()
	)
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
	_hud.replay_mode_requested.connect(_enter_replay_mode)
	_hud.viewer_requested.connect(_return_to_viewer_from_navigation)
	_hud.practice_requested.connect(func(action: String) -> void: _dispatch_explorer_intent({"command": action, "kind": "rotate" if action.begins_with("rotate_") else "move", "relative": action.begins_with("move_") or action.begins_with("rotate_")}))
	_hud.basis_turn_requested.connect(_apply_live_4d_basis_turn)
	if _is_designer_product():
		_hud.design_laboratory_requested.connect(_open_design_laboratory)


func _open_design_laboratory() -> void:
	if not _is_designer_product():
		return
	_state.is_playing = false
	_hud.open_design_laboratory()


func _load_design_laboratory_scenario(scenario: Dictionary) -> Dictionary:
	if str(scenario.get("scenario_kind", "replay_fixture")) == "live_session":
		var setup = scenario.get("live_setup")
		if not (setup is Dictionary):
			return {"ok": false, "error": "Live design scenario setup is invalid."}
		_start_configured_live_game(setup.duplicate(true))
		if _mode != str(setup.get("mode", "")):
			return {"ok": false, "error": "Live design scenario could not start."}
		for command in scenario.get("commands", []):
			_live_command(_mode, str(command))
		_set_live_pause_states()
		_refresh_hud()
		var live_fingerprint := _design_laboratory_fingerprint()
		return {
			"ok": true,
			"error": "",
			"fingerprint": live_fingerprint,
			"fingerprint_hash": DesignValueScript.canonical_hash(live_fingerprint),
		}
	var family := str(scenario.get("trace_family", ""))
	var case_id := str(scenario.get("trace_case_id", ""))
	var frame_index := int(scenario.get("frame_index", -1))
	if not TRACE_FAMILIES.has(family) or case_id.is_empty() or frame_index < 0:
		return {"ok": false, "error": "Design scenario replay reference is invalid."}
	_select_trace_family(family, case_id, false, true)
	if _state.selected_case_id != case_id or _current_document == null:
		return {"ok": false, "error": "Design scenario replay case could not be loaded."}
	_restore_live_4d_presentation_defaults()
	_set_frame(frame_index)
	_state.is_playing = false
	_establish_canonical_view_and_fit(MODE_REPLAY)
	_refresh_hud()
	var fingerprint := _design_laboratory_fingerprint()
	return {
		"ok": true,
		"error": "",
		"fingerprint": fingerprint,
		"fingerprint_hash": DesignValueScript.canonical_hash(fingerprint),
	}


func _design_laboratory_fingerprint() -> Dictionary:
	var camera: Dictionary = _camera_rig.presentation_snapshot() if _camera_rig != null else {}
	# Fit focus, distance and orthographic size derive from the render region.
	# Responsive layout may settle them a frame later without changing the
	# user's pose or zoom; treating those scalars as authored comparison state
	# makes a window resize look like a gameplay/style mutation.
	return {
		"mode": _mode,
		"trace_type": _state.selected_trace_type,
		"case_id": _state.selected_case_id,
		"frame_index": _state.current_frame_index,
		"live_setup": _active_live_setup.duplicate(true),
		"gameplay_snapshot": _current_snapshot.duplicate(true),
		"basis": _live_4d_basis.indicator_snapshot() if _live_4d_basis != null else {},
		"slice_local_orientation": _live_4d_local_orientation.snapshot() if _live_4d_local_orientation != null else {},
		"camera_pose": {
			"target_yaw": camera.get("target_yaw", 0.0),
			"target_pitch": camera.get("target_pitch", 0.0),
			"target_roll": camera.get("target_roll", 0.0),
			"current_yaw": camera.get("current_yaw", 0.0),
			"current_pitch": camera.get("current_pitch", 0.0),
			"current_roll": camera.get("current_roll", 0.0),
			# Preserve authored pan while excluding the layout-derived fit centre.
			"target_focus": str((camera.get("target_focus", Vector3.ZERO) as Vector3) - (camera.get("fit_focus", Vector3.ZERO) as Vector3)),
			"current_focus": str((camera.get("current_focus", Vector3.ZERO) as Vector3) - (camera.get("fit_focus", Vector3.ZERO) as Vector3)),
			"zoom_multiplier": camera.get("zoom_multiplier", 1.0),
			"projection": camera.get("projection", -1),
			"view_context": camera.get("view_context", ""),
		},
	}


func _design_capture_readiness() -> Dictionary:
	var observation: Dictionary = _hud.capture_layout_observation() if _hud != null else {"ready": false}
	observation["application_revision"] = _presentation_profile_revision
	observation["camera"] = _camera_rig.presentation_snapshot() if _camera_rig != null else {}
	return {
		"ready": bool(observation.get("ready", false)) and not _presentation_layout_guard_active and not _pending_fit_view,
		"token": var_to_str(observation).sha256_text(),
		"drawn_frame": Engine.get_frames_drawn(),
		"profile_hash": DesignValueScript.canonical_hash(_presentation_profile.snapshot()),
	}


func _capture_design_laboratory_image() -> Image:
	var viewport := _hud.game_viewport() if _hud != null else null
	return viewport.get_texture().get_image() if viewport != null and viewport.get_texture() != null else Image.new()


func _design_laboratory_build_identity() -> Dictionary:
	var engine := Engine.get_version_info()
	return {
		"application_name": str(ProjectSettings.get_setting("application/config/name", "Tet4D")),
		"application_version": str(ProjectSettings.get_setting("application/config/version", "unknown")),
		"engine_build": str(engine.get("string", "unknown")),
		"design_lab_schema_version": 1,
		# Provenance only. The catalogue, scenarios, comparison model, and
		# evaluation records are identical on every platform; this records
		# where a candidate was authored, never what its properties mean.
		"platform": str(_platform_profile.platform_id()),
		"export_transport": str(_platform_profile.export_transport_id()),
	}


# Android delivers a system Back gesture. Without this the engine default would
# quit the process, discarding an in-flight comparison session. Back instead
# follows the same deterministic ladder as Escape and is inert at the main menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_finish_history("quit")
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_system_back_request()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_explorer_window_focused = false
		_history_tick()
		_sync_live_feedback_suspension()
		_ensure_live_game_paused_for_focus_loss()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_explorer_window_focused = true
		_sync_live_feedback_suspension()


func _handle_system_back_request() -> bool:
	if _hud == null:
		return false
	if _hud.design_laboratory_visible():
		_hud.close_design_laboratory()
		return true
	if _is_live_mode():
		_return_to_main_menu()
		return true
	return false


func _quit_application() -> void:
	_finish_history("quit")
	get_tree().quit(0)


func _load_bundle() -> void:
	var result := BundleLoader.load_bundle(BUNDLE_ROOT)
	if not result.get("ok", false):
		_hud.set_bundle_status("Bundle: load failed", "Bundle load failed: %s" % result.get("error", "unknown error"))
		return
	_bundle = result
	var manifest: Dictionary = _bundle.get("manifest", {})
	var bundle_type := str(manifest.get("bundle_type", "bundle"))
	var digest := str(manifest.get("config", {}).get("combined_digest", ""))
	_hud.set_bundle_status(
		"Bundle: OK · %d cases" % _bundle_case_count(),
		"Bundle: %s · digest %s" % [bundle_type, digest]
	)
	_state.selected_trace_type = STARTUP_TRACE_TYPE if not _bundle.get("cases_by_type", {}).get(STARTUP_TRACE_TYPE, []).is_empty() else TRACE_FAMILIES[0]
	_hud.set_trace_families(TRACE_FAMILIES, _state.selected_trace_type)
	_select_trace_family(_state.selected_trace_type, _choose_startup_case_id(_state.selected_trace_type), false, false)


func _select_trace_family(trace_type: String, preferred_case_id: String = "", start_playing: bool = false, open_case: bool = true) -> void:
	if _bundle.is_empty():
		return
	_mode = MODE_REPLAY
	_state.selected_trace_type = trace_type
	_current_cases = _bundle.get("cases_by_type", {}).get(trace_type, [])
	_hud.set_cases(_current_cases, "")
	if _current_cases.is_empty():
		_current_document = null
		_current_snapshot = {}
		_hud.set_bundle_status("Bundle: no %s cases" % trace_type, "Bundle has no cases for selected trace family %s" % trace_type)
		return
	var case_id := preferred_case_id if not preferred_case_id.is_empty() else str(_current_cases[0].get("case_id", ""))
	if open_case:
		_select_case(case_id, start_playing)
	else:
		_hud.set_cases(_current_cases, case_id)


func _select_case(case_id: String, start_playing: bool = false) -> void:
	if case_id.is_empty():
		return
	_mode = MODE_REPLAY
	for case_entry in _current_cases:
		if str(case_entry.get("case_id", "")) != case_id:
			continue
		var result: Dictionary = BundleLoader.load_trace_document(
			str(_bundle.get("bundle_root", BUNDLE_ROOT)),
			case_entry
		)
		if not result.get("ok", false):
			_hud.set_bundle_status("Bundle: case load failed", "Bundle failed to load case %s" % case_id)
			return
		_state.selected_case_id = case_id
		_state.reset(start_playing)
		_playback_accumulator = 0.0
		_current_document = result.get("document") as TraceDocument
		_refresh_snapshot()
		_fit_view()
		_hud.set_cases(_current_cases, case_id)
		_hud.show_replay_viewer()
		return


func _select_case_relative(delta: int) -> void:
	if _current_cases.is_empty():
		return
	var index := 0
	for item_index in range(_current_cases.size()):
		if str(_current_cases[item_index].get("case_id", "")) == _state.selected_case_id:
			index = item_index
			break
	index = clampi(index + delta, 0, _current_cases.size() - 1)
	_select_case(str(_current_cases[index].get("case_id", "")))


func _step_frame(delta: int) -> void:
	_state.is_playing = false
	_playback_accumulator = 0.0
	_state.interpolation_alpha = 0.0
	_advance_frame(delta)


func _advance_frame(delta: int) -> bool:
	if _current_document == null:
		return false
	var next_frame := clampi(_state.current_frame_index + delta, 0, _current_document.frame_count() - 1)
	var changed := next_frame != _state.current_frame_index
	_state.current_frame_index = next_frame
	_state.interpolation_alpha = 0.0
	_refresh_snapshot()
	return changed


func _set_frame(frame_index: int) -> void:
	if _current_document == null or _is_live_mode():
		return
	_state.current_frame_index = clampi(frame_index, 0, _current_document.frame_count() - 1)
	_playback_accumulator = 0.0
	_state.interpolation_alpha = 0.0
	_refresh_snapshot()


func _toggle_play_pause() -> void:
	if _is_live_mode():
		_toggle_live_pause(_mode)
		return
	if _current_document == null:
		return
	_state.is_playing = not _state.is_playing
	_refresh_hud()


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
		return
	_state.reset(_state.is_playing)
	_playback_accumulator = 0.0
	_refresh_snapshot()


func _refresh_snapshot() -> void:
	# The replay document outlives a switch to live play. A replay frame must
	# never replace a live snapshot: the board would show the replay trace
	# until the next live refresh (Stage 56H r3a07, the "two-box" restart).
	if _current_document == null or _is_live_mode():
		return
	_current_snapshot = TraceSnapshotExtractor.extract(_current_document, _state.current_frame_index)
	_refresh_hud()
	_refresh_render()


func _refresh_render() -> void:
	if _renderer != null and _hud != null and _renderer.has_method("set_layout_viewport_size"):
		_route_layout_viewport_size(_hud.board_viewport_size())
	if _is_live_mode():
		if not _current_snapshot.is_empty():
			_renderer.render_snapshot(_presentation_snapshot_for_render())
		return
	if _current_document == null or _current_snapshot.is_empty():
		return
	var next_snapshot := _next_snapshot()
	_renderer.render_interpolated_snapshot(_current_snapshot, next_snapshot, _state.interpolation_alpha)


# Every live mode refits. Gating this on Live 4D was masked only while the
# logical viewport was pinned to the design resolution: once the shell reflows,
# a 2D/3D aspect change that makes width the limiting axis leaves the camera
# solving for the previous aspect, which clips the board.
func _on_game_viewport_geometry_changed(viewport_size: Vector2) -> void:
	if viewport_size.x < 240.0 or viewport_size.y < 120.0:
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
	if viewport_size.x < 240.0 or viewport_size.y < 120.0 or _renderer == null:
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
	_set_live_4d_local_orientation(
		float(preset.get("yaw", _live_4d_local_orientation.local_yaw)),
		float(preset.get("pitch", _live_4d_local_orientation.local_pitch))
	)
	_camera_rig.restore_fitted_framing()
	return true


func _fit_view() -> void:
	_resolve_scene_nodes()
	if _camera_rig == null or _renderer == null:
		_pending_fit_view = true
		return
	var viewport_size := _hud.board_viewport_size() if _hud != null else Vector2.ZERO
	if viewport_size.x < 240.0 or viewport_size.y < 120.0:
		_pending_fit_view = true
		return
	if _route_layout_viewport_size(viewport_size) and _mode == MODE_LIVE_4D:
		_refresh_live_4d_presentation(true)
	var compact_labels := _mode == MODE_LIVE_4D and _hud != null and _hud.uses_compact_slice_labels()
	var label_scale := GraphicalLanguageConfigScript.number("cockpit.small_window.slice_label_scale") if compact_labels else 1.0
	_renderer.set_compact_slice_label_scale(label_scale)
	var bounds := _renderer.current_bounds()
	if not bounds.get("ok", false):
		_pending_fit_view = true
		return
	var margin := 1.14
	var content_boxes := _renderer.current_content_boxes()
	if _mode in [MODE_LIVE_2D, MODE_LIVE_3D]:
		margin = CameraRigScript.LIVE_2D_FIT_MARGIN if _mode == MODE_LIVE_2D else CameraRigScript.LIVE_3D_FIT_MARGIN
		if not _is_designer_product():
			var margin_key := "cockpit.board.fit_margin_2d" if _mode == MODE_LIVE_2D else "cockpit.board.fit_margin_3d"
			margin = GraphicalLanguageConfigScript.number(margin_key)
		# The spawning piece is drawn above the board (world +Y is board-up), so
		# those rows are content too; fitting only the board would clip it.
		var headroom := Vector3(0.0, CameraRigScript.LIVE_2D_SPAWN_HEADROOM_ROWS, 0.0)
		bounds = {"ok": true, "min": bounds["min"], "max": (bounds["max"] as Vector3) + headroom}
		content_boxes = [{"min": bounds["min"], "max": bounds["max"]}]
	elif _mode == MODE_LIVE_4D:
		margin = CameraRigScript.LIVE_4D_FIT_MARGIN
	# Live 2D and 3D show their key legend in a rail on the right.
	_camera_rig.set_fit_horizontal_anchor(1.0 if _is_designer_product() and _mode in [MODE_LIVE_2D, MODE_LIVE_3D] else 0.0)
	_camera_rig.fit_current_bounds(bounds, margin, content_boxes)
	if _hud != null:
		_hud.set_board_content_aspect(_camera_rig.fitted_board_aspect())
	_camera_rig.set_orientation_gizmo_visible(_mode in [MODE_LIVE_3D, MODE_LIVE_4D])
	_pending_fit_view = false
	_refresh_camera_status()


func _establish_canonical_view_and_fit(mode_name: String) -> void:
	_resolve_scene_nodes()
	if _camera_rig == null or _renderer == null:
		_pending_fit_view = true
		return
	if mode_name == MODE_LIVE_4D:
		_restore_live_4d_presentation_defaults()
		_refresh_live_4d_presentation(true)
	_camera_rig.establish_canonical_projection()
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
	environment.background_color = ReplayVisuals.color_for_role(ReplayVisuals.ROLE_BACKGROUND, _state.display_mode)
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
	_state.display_mode = ReplayVisuals.normalize_display_mode(str(_presentation_profile.value("theme.name")))
	_state.playback_speed = float(_presentation_profile.value("replay.playback_speed"))
	_state.loop_enabled = bool(_presentation_profile.value("replay.loop_enabled"))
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
		_refresh_camera_status()
	_apply_world_palette(_state.display_mode, float(_presentation_profile.value("environment.background_intensity")))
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
	_practice_neighbors = false
	_practice_slice = -1
	if _hud != null:
		_hud.set_practice_state(0)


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
	_practice = candidate
	_history_start("explorer")
	_sync_live_feedback_suspension()
	# Explorer keys, buttons and glyphs use shared camera-relative frames in every dimension.
	_translation_frame = ControlFrameMappingScript.FRAME_RELATIVE
	_rotation_frame = ControlFrameMappingScript.FRAME_RELATIVE
	if dimension == 4:
		_live_4d_basis = SliceBasis4DScript.free_inspection()
		_renderer.set_live_4d_basis(_live_4d_basis, false)
	_clear_ghost_cache()
	_reset_live_repeat_state()
	_refresh_practice_snapshot()
	_fit_view()
	if remember_view:
		_remember_launch_view("explore")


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
	if action.begins_with("piece_"):
		_history.action("replace")
	elif action.begins_with("board_"):
		_history.action("resize")
	elif action.begins_with("topology_"):
		_history.action("topology")
	elif action.begins_with("look_"):
		_history.action("camera_"+action.trim_prefix("look_"))
	elif action in ["view_reset","view_fit"]:
		_history.action("camera_"+action.trim_prefix("view_")+"_view")
	elif action in ["zoom_in","zoom_out"]:
		_history.action("camera_"+action)
	elif not action.begins_with("basis_"):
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
		"view_reset":
			_reset_view()
		"view_fit":
			_fit_view()
		"look_yaw_left", "look_yaw_right", "look_pitch_up", "look_pitch_down":
			var yaw := action.begins_with("look_yaw")
			var positive := action.ends_with("left") or action.ends_with("up")
			var step: float = (CameraRigScript.LIVE_4D_CAMERA_YAW_STEP_RAD if yaw else CameraRigScript.LIVE_4D_CAMERA_PITCH_STEP_RAD) * (1 if positive else -1)
			if _practice.dimension() == 4:
				if yaw:
					_nudge_live_4d_local_yaw(step)
				else:
					_nudge_live_4d_local_pitch(step)
			elif _camera_rig != null:
				if yaw:
					_camera_rig.nudge_yaw(step)
				else:
					_camera_rig.nudge_pitch(step)
		"zoom_out", "zoom_in":
			if _camera_rig != null:
				_camera_rig.zoom(1.0 if action == "zoom_out" else -1.0)
				_refresh_camera_status()
		"slice_neg", "slice_pos":
			if _practice.dimension() == 4:
				var axis := _practice_hidden_axis()
				var direction := -1 if action == "slice_neg" else 1
				var start := _practice_slice
				if start < 0:
					# Leave the object's own slice span on the first step.
					var coordinates: Array = _practice.cells.map(func(cell): return int(cell[axis]))
					start = coordinates.min() if direction < 0 else coordinates.max()
				_practice_slice = posmod(start + direction, int(_current_snapshot.board_shape[axis]))
		_:
			if action.begins_with("piece_"):
				var piece_index := action.trim_prefix("piece_")
				_practice.replace_piece(piece_index.to_int() if piece_index.is_valid_int() else -1)
			elif action.begins_with("basis_"):
				_apply_live_4d_basis_turn(action.get_slice("_", 1), -1 if action.ends_with("neg") else 1)
			else:
				_practice.command(action)
	_refresh_practice_snapshot()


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
		_hud.set_replay_mode_labels(_state.is_playing, _state.playback_speed, _state.diagnostics_visible)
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
	_hud.set_snapshot(_current_snapshot, _state.diagnostics_visible)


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


func _sync_control_frames_from_setup() -> void:
	if _hud == null or not _hud.has_method("live_control_frames"):
		return
	var frames: Dictionary = _hud.live_control_frames()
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


func _bundle_case_count() -> int:
	var total := 0
	var cases_by_type: Dictionary = _bundle.get("cases_by_type", {})
	for key in cases_by_type.keys():
		total += (cases_by_type.get(key, []) as Array).size()
	return total


func _start_configured_live_game(
	setup: Dictionary,
	preserve_current_view: bool = false,
	wait_for_start: bool = false,
	for_explorer: bool = false
) -> bool:
	var native_setup := setup.duplicate(true)
	native_setup.erase("progression")
	_clear_practice()
	_sync_control_frames_from_setup()
	var mode_name := str(setup.get("mode", ""))
	if not _live_modes.has(mode_name):
		push_error("Unknown live mode: %s" % mode_name)
		return false
	_finish_history("switch" if for_explorer else "restart")
	_live_feedback_router.cancel("configuration")
	var validation: Dictionary = _live_bridge.live_configure_checked(_live_dimension(mode_name), native_setup)
	var configured := bool(validation.get("ok", false))
	_live_modes[mode_name].session_started = configured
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


func _select_play_dimension(mode_name: String) -> void:
	if _start_ordinary_live_mode(mode_name, false, _waiting_to_start):
		_remember_launch_view("play")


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
	_state.is_playing = false
	if mode_name == MODE_LIVE_4D:
		# A live 4D launch must never inherit a replay document as its first view.
		_current_document = null
	_hud.set_live_keyboard_capture(true)
	_clear_live_ui_focus()
	_live_tick_accumulator = 0.0
	_reset_live_repeat_state()


func _return_to_main_menu() -> void:
	_finish_history("quit")
	_note_guide_action("main_menu")
	if _is_live_mode():
		_retained_live_navigation_mode = _mode
		_retained_live_navigation_paused = _live_mode_paused()
	else:
		_clear_retained_live_navigation_state()
	_state.is_playing = false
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
	_state.is_playing = false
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
	_clear_retained_live_navigation_state()


func _clear_retained_live_navigation_state() -> void:
	_retained_live_navigation_mode = ""
	_retained_live_navigation_paused = false


func _change_live_setup(mode_name: String) -> void:
	_clear_retained_live_navigation_state()
	_state.is_playing = false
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


func _enter_replay_mode() -> void:
	_live_feedback_router.cancel("replay_entry")
	_waiting_to_start = false
	_clear_practice()
	_clear_retained_live_navigation_state()
	if _mode == MODE_LIVE_4D:
		_clear_live_4d_presentation_state(false)
	elif _camera_rig != null:
		_camera_rig.clear_presentation_state()
	_mode = MODE_REPLAY
	_clear_ghost_cache()
	_hud.set_live_keyboard_capture(false)
	_set_live_pause_states()
	_reset_live_repeat_state()
	if _current_document == null:
		var trace_type := _state.selected_trace_type if not _state.selected_trace_type.is_empty() else STARTUP_TRACE_TYPE
		_select_trace_family(trace_type, _choose_startup_case_id(trace_type), false, true)
	else:
		_refresh_snapshot()
	_establish_canonical_view_and_fit(MODE_REPLAY)
	_hud.show_replay_viewer()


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
	var suspended := not _is_live_mode() or _practice != null or _live_mode_paused() or not _explorer_window_focused or _is_designer_product()
	# The guide only freezes elapsed time (gravity). Moves the player makes
	# while it is open still run, so their pops, sounds and endgame release
	# play as usual; otherwise a game could end in the guide with no release.
	if _hud != null:
		suspended = suspended or _hud.live_interaction_owns_input()
	_live_feedback_router.set_suspended(suspended)


func _exit_tree() -> void:
	_finish_history("quit")
	_live_completion_geometry.dispose()
	_live_feedback_router.dispose()


func _update_live_drop_timing(command: String, result: String) -> void:
	if command == "hard_drop" or (command == "soft_drop" and result.contains("last_command_status=accepted")):
		_live_tick_accumulator = 0.0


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
	return ControlFrameMappingScript.for_3d(yaw) if dimension == 3 else ControlFrameMappingScript.for_2d(yaw)


# The shared legend draws where each movement key and rotation axis points on
# screen. Axis names cannot carry that: under view-relative controls the same
# key keeps its on-screen effect while its board axis changes with the view,
# so the old labels changed (X -> Z) exactly when nothing changed for the hand.
func _publish_legend_screen_directions() -> void:
	if _hud == null or not _hud.has_method("set_legend_screen_directions"):
		return
	var directions := _legend_screen_directions(_renderer.presented_board_shape().size())
	if _legend_directions_close(directions, _published_legend_directions):
		return
	_published_legend_directions = directions
	_hud.set_legend_screen_directions(directions)


func _legend_screen_directions(dimension: int) -> Dictionary:
	var result := {}
	if _renderer == null or _camera_rig == null or not _renderer.has_method("cell_global_position"):
		return result
	var shape: Array = _renderer.presented_board_shape()
	if shape.size() != dimension:
		return result
	var origin: Array = []
	for extent in shape:
		origin.append(floori(float(extent) * 0.5))
	var mapping = _control_frame_mapping(dimension)
	var intents := ["move_x_neg", "move_x_pos", "move_y_neg", "move_y_pos", "move_z_neg", "move_z_pos", "move_w_neg", "move_w_pos"].slice(0, dimension * 2)
	# Measure the command each key dispatches, exactly as input routing does.
	for intent in intents:
		var command := str(mapping.translation_command(intent, _translation_frame))
		result[intent] = _board_axis_screen_direction(shape, origin, "xyzw".find(command.get_slice("_", 1)), 1 if command.ends_with("_pos") else -1)
	var relative := ControlFrameMappingScript.normalize_frame(_rotation_frame) == ControlFrameMappingScript.FRAME_RELATIVE
	for local_index in range(dimension):
		var label := "xyzw"[local_index]
		var mapped: Dictionary = mapping.axis_for_local(label) if relative else {"axis": local_index, "sign": 1}
		# Preserve the same signed axes used by rotation_command; glyph Up opposes +Y.
		result[label] = _board_axis_screen_direction(shape, origin, int(mapped.axis), int(mapped.sign) * (-1 if label == "y" else 1))
	return result


func _board_axis_screen_direction(shape: Array, origin: Array, axis: int, direction: int) -> Vector2:
	if axis < 0 or axis >= origin.size():
		return Vector2.ZERO
	var neighbour := origin.duplicate()
	neighbour[axis] = int(neighbour[axis]) + direction
	# Samples an in-board point for the legend arrow, never movement legality.
	# tet4d-semantic-boundary: allow display-only
	if int(neighbour[axis]) < 0 or int(neighbour[axis]) >= int(shape[axis]):
		return Vector2.ZERO
	var from := _camera_rig.project_world_point(_renderer.cell_global_position(origin))
	var to := _camera_rig.project_world_point(_renderer.cell_global_position(neighbour))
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
	if _mode != MODE_LIVE_4D or _renderer == null:
		return
	if _history != null:
		_history.action("camera_turn_"+plane+("_pos" if direction > 0 else "_neg"))
		_history.travel("orbit",90.0)
	_flash_legend_plane(plane, true)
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
	_finish_history("restart")
	_live_feedback_router.cancel("reset")
	_live_bridge.live_reset(_live_dimension(mode_name))
	_begin_live_feedback_session(mode_name)
	_live_modes[mode_name].session_started = true


func _reset_live(mode_name: String) -> void:
	if _waiting_to_start:
		return
	_note_guide_action("restart")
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
	_live_repeat_elapsed[key] = 0.0
	_live_repeat_next[key] = repeat_interval
	if key == "soft_drop":
		_dispatch_live_command(_mode, key, "repeat", key)
	else:
		_dispatch_live_control_intent(_mode, key, "repeat")


func _reset_live_repeat_state() -> void:
	_explorer_repeat_state.clear()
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
	if mode_name != MODE_LIVE_2D and _practice != null:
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


func _event_action_pressed(event: InputEvent, action_names: Array, exact_match: bool = false) -> bool:
	for action_name in action_names:
		if event.is_action_pressed(str(action_name), false, exact_match):
			return true
	var positional := PhysicalKeyFallbackScript.synthesize(event, _physical_fallback_bound)
	if positional == null:
		return false
	for action_name in action_names:
		if positional.is_action_pressed(str(action_name), false, exact_match):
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
	)


func _event_is_live_4d_zoom_in(event: InputEvent) -> bool:
	if _event_action_pressed_once(event, ["live_4d_camera_zoom_in"]):
		return true
	return _event_key_pressed_once(event, [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD], ["=", "+"])


func _event_is_live_4d_zoom_out(event: InputEvent) -> bool:
	if _event_action_pressed_once(event, ["live_4d_camera_zoom_out"]):
		return true
	return _event_key_pressed_once(event, [KEY_MINUS, KEY_KP_SUBTRACT], ["-"])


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
		if positional.is_action_pressed(str(action_name)):
			_physical_fallback_held[str(action_name)] = true
		elif positional.is_action_released(str(action_name)):
			_physical_fallback_held.erase(str(action_name))


func _live_repeat_action_names() -> Array:
	if _practice != null:
		return LiveInputContractScript.explorer_profile(_practice.dimension()).input_actions.filter(func(spec): return spec.get("repeat", false)).map(func(spec): return spec.action)
	return LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_2D] + LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_3D] + LIVE_GAMEPLAY_ACTIONS[MODE_LIVE_4D]


func _is_live_mode() -> bool:
	return _live_modes.has(_mode)


func _is_live_viewer_active() -> bool:
	return _is_live_mode() and _hud != null and _hud.current_screen() == ReplayHud.SCREEN_VIEWER


func _next_snapshot() -> Dictionary:
	if _current_document == null:
		return {}
	return TraceSnapshotExtractor.extract(_current_document, _next_frame_index())


func _next_frame_index() -> int:
	if _current_document == null or _current_document.frame_count() <= 0:
		return 0
	if _state.current_frame_index >= _current_document.frame_count() - 1:
		return 0 if _state.is_playing else _state.current_frame_index
	return _state.current_frame_index + 1


func _choose_startup_case_id(trace_type: String) -> String:
	var cases: Array = _bundle.get("cases_by_type", {}).get(trace_type, [])
	if cases.is_empty():
		return ""
	for preferred in STARTUP_CASE_CANDIDATES:
		for case_entry in cases:
			if str(case_entry.get("case_id", "")) == preferred:
				return preferred
	for case_entry in cases:
		if str(case_entry.get("case_id", "")).contains("4d"):
			return str(case_entry.get("case_id", ""))
	return str(cases[0].get("case_id", ""))


func _ensure_input_map() -> void:
	_remove_key_action("quit", KEY_Q)
	# These IDs were briefly registered during Stage 54E-2c. Normal gameplay
	# has no roll control; erase stale process-local registrations as well as
	# omitting them from the durable action contract.
	for obsolete_action in ["live_4d_camera_roll_left", "live_4d_camera_roll_right"]:
		if InputMap.has_action(obsolete_action):
			InputMap.erase_action(obsolete_action)
	_ensure_key_action("replay_prev_frame", KEY_LEFT)
	_ensure_key_action("replay_next_frame", KEY_RIGHT)
	_ensure_key_action("replay_play_pause", KEY_SPACE)
	_ensure_key_action("replay_reset", KEY_R)
	_ensure_key_action("replay_prev_case", KEY_UP)
	_ensure_key_action("replay_next_case", KEY_DOWN)
	_ensure_key_action("replay_topology_family", KEY_1)
	_ensure_key_action("replay_gameplay_family", KEY_2)
	_ensure_key_action("replay_endgame_family", KEY_3)
	_ensure_key_action("replay_fit_view", KEY_F)
	_ensure_key_action("replay_toggle_help", KEY_H)
	_ensure_key_action("replay_quit", KEY_Q)
	_ensure_key_action("replay_quit", KEY_ESCAPE)
	_ensure_key_action("quit", KEY_ESCAPE)
	_ensure_key_action("mode_toggle_replay_live", KEY_TAB)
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
