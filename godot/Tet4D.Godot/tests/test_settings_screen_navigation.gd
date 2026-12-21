extends RefCounted

const CameraConfig = preload("res://scripts/presentation/camera_preset.gd")
const ViewStore = preload("res://scripts/persistence/preferred_view_store.gd")
const Replacement = preload("res://scripts/persistence/persistent_file_replacement.gd")
const CameraTuningScript = preload("res://scripts/presentation/camera_tuning.gd")


func _check_camera_limits(failures: Array) -> void:
	var original := CameraConfig.outer_pitch_limit_rad()
	if not (original > 0 and original < PI / 2):
		failures.append("outer pitch limit must be configured inside the vertical poles")
		return
	if not (0 < CameraConfig.indicator_pick_radius_ratio() and CameraConfig.indicator_pick_radius_ratio() <= 1):
		failures.append("indicator radius must be a positive fraction of its span")
	if CameraConfig.preferred_view_max_bytes() <= 0:
		failures.append("preferred view byte budget must be positive")
	var reduced: float = original / 2
	_use_tuning("orbit", "outer_pitch_limit_rad", reduced)
	var probe := CameraRig.new()
	var camera := Camera3D.new()
	camera.name = "Camera3D"
	probe.add_child(camera)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(probe)
	for sign_value in [-1, 1]:
		probe._target_pitch = sign_value * original
		probe.orbit(Vector2.ZERO)
		if not is_equal_approx(probe._target_pitch, sign_value * reduced):
			failures.append("orbit must follow a changed pitch limit")
		probe._target_pitch = sign_value * original
		probe.nudge_pitch(0.0)
		if not is_equal_approx(probe._target_pitch, sign_value * reduced):
			failures.append("keyboard pitch must follow a changed pitch limit")
		var data := {"version": ViewStore.VERSION, "dimension": 3, "yaw": 0, "pitch": sign_value * reduced}
		if not ViewStore.matches_camera_schema(data, 3):
			failures.append("preferred views must accept the configured pitch boundary")
		data.pitch = sign_value * original
		if ViewStore.matches_camera_schema(data, 3):
			failures.append("preferred views must follow a changed pitch limit")
	probe.free()
	CameraTuningScript.reload()


# A save must fit the byte budget the reader enforces, or a successful save can
# leave a file the next read rejects. Two yaw values with equal serialized
# length let the test tell an untouched previous file from a replaced one.
func _check_preferred_view_budget(failures: Array) -> void:
	var store := ViewStore.new()
	store.directory = "user://test_preferred_view_budget_%d" % OS.get_process_id()
	var directory_absolute := ProjectSettings.globalize_path(store.directory)
	DirAccess.make_dir_recursive_absolute(directory_absolute)
	var dimension := 3
	var pitch := 0.125
	var first_yaw := 0.25
	var second_yaw := 0.75
	var lengths: Array = []
	for yaw in [first_yaw, second_yaw]:
		if not store.save(dimension, yaw, pitch, true):
			failures.append("preferred view must save within the shipped byte budget")
		lengths.append(FileAccess.get_file_as_bytes(store.path(dimension)).size())
	if lengths[0] != lengths[1] or lengths[0] <= 0:
		failures.append("budget fixture needs two non-empty payloads of equal length: %s" % [lengths])
	else:
		var payload_bytes: int = lengths[0]
		_use_tuning("persistence", "preferred_view_max_bytes", payload_bytes)
		if not store.save(dimension, first_yaw, pitch, true) or not is_equal_approx(float(store.read(dimension).get("yaw", NAN)), first_yaw):
			failures.append("a preferred view exactly at the byte budget must save and read back")
		_use_tuning("persistence", "preferred_view_max_bytes", payload_bytes - 1)
		if store.save(dimension, second_yaw, pitch, true):
			failures.append("a preferred view one byte over the budget must be rejected before writing")
		_use_tuning("persistence", "preferred_view_max_bytes", payload_bytes)
		if not is_equal_approx(float(store.read(dimension).get("yaw", NAN)), first_yaw):
			failures.append("a rejected oversized save must leave the previous preferred view intact")
		if FileAccess.file_exists(store.path(dimension) + Replacement.TEMPORARY_SUFFIX):
			failures.append("a rejected oversized save must not leave a temporary file")
	CameraTuningScript.reload()
	store.clear(dimension)
	DirAccess.remove_absolute(directory_absolute)


# Swaps in a copy of the shipped camera tuning with one value changed; callers
# restore the shipped file with CameraTuningScript.reload().
func _use_tuning(section: String, key: String, value) -> void:
	var document := CameraTuningScript.shipped_document()
	document[section][key] = value
	CameraTuningScript.use_document(document)


func run() -> Array:
	var failures: Array = []
	_check_camera_limits(failures)
	_check_preferred_view_budget(failures)
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	var tree := Engine.get_main_loop() as SceneTree
	if scene == null or tree == null:
		return ["settings navigation test requires the replay scene and SceneTree"]
	var original_viewport_size := tree.root.size
	tree.root.size = Vector2i(960, 640)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var hud = root.get_node_or_null("ReplayHud")
	if hud == null:
		root.queue_free()
		return ["settings navigation test requires ReplayHud"]
	var originating_focus := tree.root.gui_get_focus_owner()
	hud.show_screen("settings")
	await tree.process_frame
	var panel = hud._settings_screen_panel
	var scroll := panel.get_node_or_null("SettingsScroll") as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		failures.append("Settings screen should expose a visible viewport-safe scroll container")
	elif scroll.size.y <= 0 or scroll.size.y > root.size.y:
		failures.append("Settings scroll container should fit the supported minimum viewport")
	var first := panel.first_focus_control() as Control
	if first == null or tree.root.gui_get_focus_owner() != first:
		failures.append("Settings screen should focus its first preference")
	var visited: Dictionary = {}
	var current := first
	for _index in range(37):
		if current == null or visited.has(current):
			break
		visited[current] = true
		current = current.get_node_or_null(current.focus_neighbor_bottom) as Control
	var reset := panel.get_node_or_null("SettingsScroll/SettingsContent/ResetDisplaySettingsButton") as Button
	if reset == null or not visited.has(reset):
		failures.append("deterministic arrow-key focus order should reach Reset Display Settings")
	var accessibility_reset := panel.get_node_or_null("SettingsScroll/SettingsContent/ResetAccessibilitySettingsButton") as Button
	if accessibility_reset == null or not visited.has(accessibility_reset):
		failures.append("deterministic arrow-key focus order should reach Reset Accessibility Settings")
	if visited.size() != 35:
		failures.append("focus order should include all visible shell setting controls and resets")
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	tree.root.push_input(down)
	await tree.process_frame
	if first != null and tree.root.gui_get_focus_owner() == first:
		failures.append("Down arrow should move focus to the next setting")
	await _assert_change_keeps_place(failures, tree, panel, scroll)
	hud.show_screen("main_menu")
	await tree.process_frame
	if str(hud.layout_contract_snapshot().get("current_screen", "")) != "main_menu":
		failures.append("Settings navigation should return to Main Menu")
	if originating_focus != null and tree.root.gui_get_focus_owner() != originating_focus:
		failures.append("returning from Settings should restore the originating Main Menu control")
	root.queue_free()
	await tree.process_frame
	await _check_game_settings(tree, failures)
	tree.root.size = original_viewport_size
	return failures


# Every Settings change re-applies the presentation profile, which restyles the
# shell. The option the player just changed must keep focus and its scroll
# position; jumping to the screen's first preference moved the list mid-click.
func _assert_change_keeps_place(failures: Array, tree: SceneTree, panel, scroll: ScrollContainer) -> void:
	var option := panel.generated_control("environment.background_animation_mode") as OptionButton
	if option == null or scroll == null or option.item_count < 2:
		failures.append("Settings should offer a World Background Animation choice")
		return
	scroll.ensure_control_visible(option)
	option.grab_focus()
	for _frame in range(3):
		await tree.process_frame
	var scroll_before := scroll.scroll_vertical
	var next_index := (option.selected + 1) % option.item_count
	option.select(next_index)
	option.item_selected.emit(next_index)
	for _frame in range(3):
		await tree.process_frame
	if tree.root.gui_get_focus_owner() != option:
		failures.append("changing a setting must keep focus on that setting, not jump to the first preference")
	if scroll.scroll_vertical != scroll_before:
		failures.append("changing a setting must not scroll the Settings list (%d -> %d)" % [scroll_before, scroll.scroll_vertical])
	await _assert_theme_change_keeps_screen_position(failures, tree, panel, scroll)


# A theme brings its own row heights, so every row above the Theme choice can
# grow or shrink. The list must scroll to keep that choice where the player's
# pointer is; otherwise it slides away under the open dropdown.
func _assert_theme_change_keeps_screen_position(failures: Array, tree: SceneTree, panel, scroll: ScrollContainer) -> void:
	var option := panel.generated_control("theme.name") as OptionButton
	if option == null or option.item_count < 2:
		failures.append("Settings should offer a Theme choice")
		return
	scroll.ensure_control_visible(option)
	option.grab_focus()
	for _frame in range(3):
		await tree.process_frame
	var content := scroll.get_node("SettingsContent") as Control
	var height_before := content.size.y
	var screen_y_before := option.global_position.y
	var next_index := (option.selected + 1) % option.item_count
	option.select(next_index)
	option.item_selected.emit(next_index)
	for _frame in range(6):
		await tree.process_frame
	if is_equal_approx(content.size.y, height_before):
		failures.append("the Theme case needs a theme that changes row heights (content stayed %.0f)" % height_before)
	if tree.root.gui_get_focus_owner() != option:
		failures.append("changing the theme must keep focus on the Theme choice")
	if absf(option.global_position.y - screen_y_before) > 1.0:
		failures.append("changing the theme must keep the Theme choice in place on screen (y %.0f -> %.0f)" % [screen_y_before, option.global_position.y])


func _check_game_settings(tree: SceneTree, failures: Array) -> void:
	var original_minimum := tree.root.min_size
	var original_scale := tree.root.content_scale_size
	var instance = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(instance)
	for frame in range(8):
		await tree.process_frame
	var hud = instance.get_node("ReplayHud")
	var panel = hud._settings_screen_panel
	var folder := DirAccess.create_temp("tet4d-game-settings")
	panel.preferred_store.directory = folder.get_current_dir()
	panel.store._storage_path = folder.get_current_dir().path_join("settings.json")
	hud.show_screen("settings")
	tree.root.min_size = Vector2i.ZERO
	var original: Dictionary = panel.store.all_values()
	for size in [Vector2i(1280, 720), Vector2i(800, 500)]:
		tree.root.size = size
		tree.root.content_scale_size = size
		for frame in range(8):
			await tree.process_frame
		var compact: bool = size.x == 800
		if panel._picker.visible != compact or panel._rail.visible == compact:
			failures.append("Game Settings must use one navigation surface at %s" % size)
		var visited := {}
		for key in panel.SECTIONS:
			if compact:
				panel._picker.item_selected.emit(panel.SECTIONS.keys().find(key))
			else:
				panel._buttons[key].pressed.emit()
			for frame in range(4):
				await tree.process_frame
			var first: Control = panel.first_focus_control()
			if panel.section != key or first == null or tree.root.gui_get_focus_owner() != first:
				failures.append("Opening %s must focus the first preference" % key)
			for id in panel._rows_by_id:
				var row: Control = panel._rows_by_id[id]
				if not row.is_visible_in_tree():
					continue
				if visited.has(id) or not panel.SECTIONS[key].has(id):
					failures.append("Misplaced or repeated Game preference %s" % id)
				visited[id] = true
				if row.get_global_rect().end.x > panel._scroll.get_global_rect().end.x + 1.0:
					failures.append("%s must fit the Game settings viewport" % id)
			var controls: Array = panel._applicable_focus_controls()
			for index in controls.size():
				var target: Control = controls[index].get_node(controls[index].focus_neighbor_bottom)
				var expected: Control = panel._back if index == controls.size() - 1 else controls[index + 1]
				if target != expected or not target.is_visible_in_tree():
					failures.append("Game settings focus escaped %s" % key)
		for spec in panel.registry.settings:
			var applicable: bool = spec.is_ui_visible() and spec.applies_to_ui_context("global_settings")
			var replay_only: bool = spec.id() in ["replay.playback_speed", "replay.loop_enabled", "display.projection_strength"]
			var external: bool = spec.id().begins_with("environment.") or spec.id() == "diagnostics.show_layout_bounds"
			if visited.has(spec.id()) != (applicable and not replay_only and not external):
				failures.append("Game settings coverage mismatch for %s" % spec.id())
		if panel.store.all_values() != original:
			failures.append("Changing sections must not edit settings")
		if panel._applicable_focus_controls().size() != 2:
			failures.append("Defaults must include both reset actions")
	panel.select_section("Audio")
	var volume := panel.generated_control("audio.master_volume").get_node("Slider") as HSlider
	if volume.get_theme_stylebox("slider").get_minimum_size().y < 4.0:
		failures.append("Game preference slider must have a visible track")
	var mute := panel.generated_control("audio.mute") as CheckBox
	mute.grab_focus()
	mute.button_pressed = not mute.button_pressed
	for frame in range(5):
		await tree.process_frame
	var saved = panel.SettingsStoreScript.new(panel.registry, panel.store._storage_path)
	if saved.value("audio.mute") != mute.button_pressed or tree.root.gui_get_focus_owner() != mute:
		failures.append("Game audio preference must persist without losing focus")
	panel._back.pressed.emit()
	await tree.process_frame
	if hud._current_screen != hud.SCREEN_MAIN_MENU:
		failures.append("Back must return to the main menu")
	panel.setup_path = folder.get_current_dir().path_join("setup.json")
	await _check_settings_visit(tree, instance.get_node("App"), hud, panel, failures)
	instance.queue_free()
	await tree.process_frame
	tree.root.min_size = original_minimum
	tree.root.content_scale_size = original_scale


func _check_settings_visit(tree: SceneTree, app, hud, panel, failures: Array) -> void:
	app.set_process(false)
	hud.show_screen("settings")
	if not panel.reset_view_button.disabled:
		failures.append("Main-menu Settings has no live view to reset")
	panel.select_section("Controls")
	var choice: OptionButton = panel._frame_choices.live_4d.translation_frame
	choice.item_selected.emit(1)
	var saved: Dictionary = panel.setup_store.load_last_selected(panel.setup_path)
	if saved.live_4d.translation_frame != "absolute" or saved.live_3d.translation_frame != "relative":
		failures.append("Control preferences must persist separately per dimension")
	for dimension in [2, 3, 4]:
		var mode := "live_%dd" % dimension
		var setup: Dictionary = hud.configured_live_setup(mode)
		if not app._start_configured_live_game(setup):
			failures.append("Could not start %s for Settings visit" % mode)
			continue
		if dimension == 4 and app._translation_frame != "absolute":
			failures.append("Live launch must read controls for the requested dimension")
		hud._set_onboarding_visible(false)
		for frame in range(8):
			await tree.process_frame
		var before: String = app._live_bridge.live_state_hash(dimension)
		_check_camera_actions(app, hud, dimension, failures)
		_check_preferred_view(app, hud, panel, dimension, failures)
		var canonical: Dictionary = app._camera_rig.presentation_snapshot()
		app._camera_rig.nudge_yaw(0.5)
		var moved: Dictionary = app._camera_rig.presentation_snapshot()
		hud._open_cockpit_screen("settings")
		app._process(10.0)
		if panel.reset_view_button.disabled or not hud.visiting_game_settings():
			failures.append("Cockpit Settings must offer Reset View")
		panel._back.pressed.emit()
		if hud.current_screen() != "viewer" or not is_equal_approx(app._camera_rig.presentation_snapshot().target_yaw, moved.target_yaw):
			failures.append("Back must preserve the camera in %s" % mode)
		hud._open_cockpit_screen("settings")
		panel.reset_view_button.pressed.emit()
		if hud.current_screen() != "viewer" or not is_equal_approx(app._camera_rig.presentation_snapshot().target_yaw, canonical.target_yaw):
			failures.append("Reset View must restore the canonical view in %s" % mode)
		if before != app._live_bridge.live_state_hash(dimension) or app._active_live_setup != setup:
			failures.append("Settings visit must preserve the session in %s" % mode)
	hud._open_cockpit_screen("settings")
	panel.select_section("Controls")
	panel._reset_frames()
	saved = panel.setup_store.load_last_selected(panel.setup_path)
	if saved.live_4d.translation_frame != "relative" or app._translation_frame != "relative":
		failures.append("Reset Controls must restore persistent and active defaults")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	app._unhandled_input(escape)
	if hud.current_screen() != "viewer":
		failures.append("Escape must return to the originating cockpit")


func _camera_key(app, code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	app._input(event)


func _check_camera_actions(app, hud, dimension: int, failures: Array) -> void:
	var rig = app._camera_rig
	var viewport: Vector2 = hud.board_viewport_size()
	var state: String = app._live_bridge.live_state_hash(dimension)
	rig.zoom(-1.0)
	rig.pan_screen(Vector2(24, 16))
	if dimension == 3:
		rig.nudge_yaw(0.35)
	var requested: float = rig.presentation_snapshot().target_yaw
	_camera_key(app, KEY_9, true)
	var fit: Dictionary = rig.presentation_snapshot()
	if fit.current_yaw != requested or fit.zoom_multiplier != 1.0 or fit.current_focus != fit.fit_focus:
		failures.append("9 must finish orbit and fit the board in %dD" % dimension)
	_camera_key(app, KEY_QUOTELEFT, true)
	if dimension == 2:
		if not app._inspection.is_empty():
			failures.append("Flat play cannot begin inspection")
	else:
		if app._inspection.is_empty():
			failures.append("Inspection did not start in %dD" % dimension)
		var local: Dictionary = app._live_4d_local_orientation.snapshot()
		var basis = app._live_4d_basis
		if dimension == 4:
			app._apply_live_4d_orientation_drag(Vector2(65, 20))
			app._apply_live_4d_basis_turn("xw", 1)
		else:
			rig.orbit(Vector2(65, 20))
		rig.zoom(-1.0)
		_camera_key(app, KEY_QUOTELEFT, true, true)
		_camera_key(app, KEY_9, true)
		app._mouse_orbiting = true
		_camera_key(app, KEY_QUOTELEFT, false)
		if rig.presentation_snapshot() != fit or app._live_4d_local_orientation.snapshot() != local or app._live_4d_basis != basis or app._mouse_orbiting:
			failures.append("Release must restore pose, slice and pointer in %dD" % dimension)
		rig.pan_screen(Vector2(8, 12))
		rig.zoom(-1.0)
		var manual: Dictionary = rig.presentation_snapshot()
		_camera_key(app, KEY_QUOTELEFT, true)
		_camera_key(app, KEY_9, true)
		hud._open_cockpit_screen("settings")
		hud.close_game_settings()
		if not app._inspection.is_empty() or rig.presentation_snapshot() != manual:
			failures.append("Opening settings must restore manual framing in %dD" % dimension)
		_camera_key(app, KEY_QUOTELEFT, true)
		rig.zoom(1.0)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		if not app._inspection.is_empty() or rig.presentation_snapshot() != manual:
			failures.append("Focus loss must end inspection in %dD" % dimension)
		_camera_key(app, KEY_QUOTELEFT, true)
		app._reset_view()
		var reset: Dictionary = rig.presentation_snapshot()
		_camera_key(app, KEY_QUOTELEFT, false)
		if not app._inspection.is_empty() or rig.presentation_snapshot() != reset:
			failures.append("Reset must supersede inspection in %dD" % dimension)
	if hud.board_viewport_size() != viewport or app._live_bridge.live_state_hash(dimension) != state:
		failures.append("Camera actions must preserve board area and game state")
	app._reset_view()


func _check_preferred_view(app, hud, panel, dimension: int, failures: Array) -> void:
	var rig = app._camera_rig
	var store = panel.preferred_store
	var previous: Dictionary = store.read(dimension - 1)
	var viewport: Vector2 = hud.board_viewport_size()
	var paused: bool = app._live_mode_paused()
	if dimension == 4:
		app._set_live_4d_local_orientation(0.65, 1.0)
	else:
		rig.establish_outer_view(0.65, CameraConfig.outer_pitch_limit_rad(), 0.0, false)
	hud._open_cockpit_screen("settings")
	panel.select_section("Camera & 4D")
	if not panel._preferred_group.is_visible_in_tree() or panel._recall_view.visible:
		failures.append("Preferred view must start empty per dimension")
	panel._save_view.pressed.emit()
	var saved: Dictionary = store.read(dimension)
	if saved.is_empty() or not is_equal_approx(saved.yaw, 0.65):
		failures.append("Preferred orientation did not persist for %dD" % dimension)
		hud.close_game_settings()
		return
	hud.close_game_settings()
	app._reset_view()
	if dimension == 4:
		app._apply_live_4d_basis_turn("xw", 1)
	var basis = app._live_4d_basis
	rig.zoom(-1.0)
	hud._open_cockpit_screen("settings")
	panel._save_view.pressed.emit()
	if not panel._cancel_view.visible or store.read(dimension) != saved:
		failures.append("Replacement requires confirmation")
	panel._cancel_view.pressed.emit()
	panel._recall_view.pressed.emit()
	var pose: Dictionary = rig.presentation_snapshot()
	var yaw: float = app._live_4d_local_orientation.local_yaw if dimension == 4 else pose.target_yaw
	var pitch: float = app._live_4d_local_orientation.local_pitch if dimension == 4 else pose.target_pitch
	if not is_equal_approx(yaw, saved.yaw) or not is_equal_approx(pitch, saved.pitch) or pose.zoom_multiplier != 1.0:
		failures.append("Recall must restore orientation and refit %dD" % dimension)
	if hud.visiting_game_settings() or app._live_4d_basis != basis or app._live_mode_paused() != paused or hud.board_viewport_size() != viewport:
		failures.append("Recall changed basis, play state or viewport")
	app._reset_view()
	hud._open_cockpit_screen("settings")
	panel._save_view.pressed.emit()
	panel._save_view.pressed.emit()
	if store.read(dimension) == saved:
		failures.append("Confirmed replacement did not update the slot")
	var original: Dictionary = rig.presentation_snapshot()
	var file := FileAccess.open(store.path(dimension), FileAccess.WRITE)
	file.store_string('{"version":1,"dimension":4,"yaw":0,"pitch":99}')
	file.close()
	panel._recall_view.pressed.emit()
	if not hud.visiting_game_settings() or rig.presentation_snapshot() != original or panel._recall_view.visible:
		failures.append("Invalid record must leave camera and screen unchanged")
	panel._clear_view.pressed.emit()
	if not store.exists(dimension):
		failures.append("Clear requires confirmation")
	panel._clear_view.pressed.emit()
	if store.exists(dimension) or store.read(dimension - 1) != previous:
		failures.append("Clear must affect only the current dimension")
	panel._save_view.pressed.emit()
	hud.close_game_settings()
