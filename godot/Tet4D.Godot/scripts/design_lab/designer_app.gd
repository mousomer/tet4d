extends "res://scripts/app/replay_viewer_app.gd"

const DesignValueScript = preload("res://scripts/design_lab/design_value.gd")
const DesignPlatformProfileScript = preload("res://scripts/platform/design_platform_profile.gd")
const DesignerHud = preload("res://scripts/design_lab/designer_hud.gd")

@onready var _designer_hud := _hud as DesignerHud

var _platform_profile = DesignPlatformProfileScript.new()


func _configure_product_tools() -> void:
	if not _is_designer_product():
		return
	_designer_hud.workspace.launch = _launch_draft
	_designer_hud.workspace.active_setup = func(): return _active_live_setup.duplicate(true)
	_designer_hud.design_restoration_requested.connect(restore_presentation_design)
	_designer_hud.design_laboratory_requested.connect(_open_design_laboratory)
	if not _designer_hud.configure_design_laboratory({
		"load_scenario": Callable(self, "_load_design_laboratory_scenario"),
		"apply_profile": Callable(self, "restore_presentation_design"),
		"apply_style": Callable(self, "apply_presentation_style"),
		"current_fingerprint": Callable(self, "_design_laboratory_fingerprint"),
		"capture_image": Callable(self, "_capture_design_laboratory_image"),
		"capture_readiness": Callable(self, "_design_capture_readiness"),
		"build_identity": Callable(self, "_design_laboratory_build_identity"),
	}):
		push_error("Design Laboratory could not be configured")


func _handle_system_back_request() -> bool:
	if _hud != null and _designer_hud.design_laboratory_visible():
		_designer_hud.close_design_laboratory()
		return true
	return super()


func _open_design_laboratory() -> void:
	if not _is_designer_product():
		return
	_state.is_playing = false
	_designer_hud.open_design_laboratory()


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
		"camera_pose": comparison_pose(camera),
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


static func comparison_pose(camera: Dictionary) -> Dictionary:
	return {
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
	}


func _launch_draft(mode: String, entry: Dictionary) -> bool:
	var model = _designer_hud._game_setup_model
	var original: Dictionary = model.last_valid_entries()
	var previous: String = model.current_mode
	var entries := original.duplicate(true)
	entries[mode] = entry
	if not model.set_mode(mode):
		return false
	model.apply_last_selected(entries)
	if model.last_valid_entries()[mode] == entry and model.validate_current_draft() and _start_configured_live_game(model.launch_setup()):
		return true
	model.apply_last_selected(original)
	model.set_mode(previous)
	return false
