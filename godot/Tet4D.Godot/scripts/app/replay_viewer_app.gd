extends "res://scripts/app/trace_replay_app.gd"

# Optional playback host. The Game scene never imports the trace reader.
const ViewerHud = preload("res://scripts/ui/replay_viewer_hud.gd")
@onready var _viewer_hud := _hud as ViewerHud

const TRACE_FAMILIES := ["topology", "gameplay", "endgame"]
const STARTUP_TRACE_TYPE := "endgame"
const STARTUP_CASE_CANDIDATES := [
	"endgame_4d_wrap_all",
	"endgame_4d_elastic_if_stable",
	"endgame_4d_no_collision",
]
const REPLAY_BASE_FPS := 4.0

var _state := TracePlaybackState.new()
var _current_cases: Array = []
var _current_document: TraceDocument
var _playback_accumulator := 0.0


func _process_viewer(delta: float) -> void:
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


func _handle_viewer_input(event: InputEvent) -> void:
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


func _wire_hud() -> void:
	super()
	_viewer_hud.trace_family_selected.connect(func(trace_type: String) -> void:
		_select_trace_family(trace_type, "", false, false)
	)
	_viewer_hud.case_selected.connect(_select_case)
	_hud.previous_frame_requested.connect(func() -> void:
		_step_frame(-1)
	)
	_hud.next_frame_requested.connect(func() -> void:
		_step_frame(1)
	)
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
	_viewer_hud.replay_mode_requested.connect(_enter_replay_mode)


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
	_viewer_hud.set_trace_families(TRACE_FAMILIES, _state.selected_trace_type)
	_select_trace_family(_state.selected_trace_type, _choose_startup_case_id(_state.selected_trace_type), false, false)


func _select_trace_family(trace_type: String, preferred_case_id: String = "", start_playing: bool = false, open_case: bool = true) -> void:
	if _bundle.is_empty():
		return
	_mode = MODE_REPLAY
	_state.selected_trace_type = trace_type
	_current_cases = _bundle.get("cases_by_type", {}).get(trace_type, [])
	_viewer_hud.set_cases(_current_cases, "")
	if _current_cases.is_empty():
		_current_document = null
		_current_snapshot = {}
		_hud.set_bundle_status("Bundle: no %s cases" % trace_type, "Bundle has no cases for selected trace family %s" % trace_type)
		return
	var case_id := preferred_case_id if not preferred_case_id.is_empty() else str(_current_cases[0].get("case_id", ""))
	if open_case:
		_select_case(case_id, start_playing)
	else:
		_viewer_hud.set_cases(_current_cases, case_id)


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
		_viewer_hud.set_cases(_current_cases, case_id)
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
		super()
		return
	if _current_document == null:
		return
	_state.is_playing = not _state.is_playing
	_refresh_hud()


func _reset_playback() -> void:
	if _is_live_mode():
		super()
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


func _render_viewer() -> void:
	if _current_document == null or _current_snapshot.is_empty():
		return
	var next_snapshot := _next_snapshot()
	_renderer.render_interpolated_snapshot(_current_snapshot, next_snapshot, _state.interpolation_alpha)


func _apply_viewer_profile() -> void:
	_state.playback_speed = float(_presentation_profile.value("replay.playback_speed"))
	_state.loop_enabled = bool(_presentation_profile.value("replay.loop_enabled"))


func _refresh_viewer_labels() -> void:
	_viewer_hud.set_replay_mode_labels(_state.is_playing, _state.playback_speed, _diagnostics_visible)


func _bundle_case_count() -> int:
	var total := 0
	var cases_by_type: Dictionary = _bundle.get("cases_by_type", {})
	for key in cases_by_type.keys():
		total += (cases_by_type.get(key, []) as Array).size()
	return total


func _pause_viewer() -> void:
	_state.is_playing = false


func _on_live_entry() -> void:
	super()
	if _mode == MODE_LIVE_4D:
		# A live 4D launch must never inherit a replay document as its first view.
		_current_document = null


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
	super()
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
