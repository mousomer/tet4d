extends HFlowContainer

const Presets = preload("res://scripts/design_lab/configuration_presets.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const Model = preload("res://scripts/ui/game_setup/game_setup_model.gd")
const SetupPanel = preload("res://scripts/ui/game_setup/game_setup_panel.gd")
const Factory = preload("res://scripts/ui/settings/setting_control_factory.gd")
const Policy = preload("res://scripts/ui/responsive_panel_policy.gd")
const PAGES := ["All tools", "Cockpit", "Appearance", "Camera", "Gameplay", "Presets"]
const LAYOUT := "display.cockpit_layout"
const LIMIT := 64

var presets := Presets.new()
var factory := Factory.new()
var selector := OptionButton.new()
var page := VBoxContainer.new()
var scroll := ScrollContainer.new()
var status: Label
var undo_button: Button
var redo_button: Button
var reset_button: Button
var editor
var hud
var launch: Callable
var active_setup: Callable
var source := {}
var current := {}
var baseline := {}
var past: Array[Dictionary] = []
var future: Array[Dictionary] = []
var restoring := false
var dialog: Window


func install(owner_hud, designer) -> void:
	hud = owner_hud
	editor = designer
	name = "ConfigurationWorkspace"
	editor._full_chrome.add_child(self)
	editor._full_chrome.move_child(self, 1)
	for title in PAGES:
		selector.add_item(title)
	selector.item_selected.connect(show_page)
	add_child(selector)
	Policy.bind_popup(selector.get_popup(), editor)
	undo_button = _button(self, "Undo", undo)
	redo_button = _button(self, "Redo", redo)
	reset_button = _button(self, "Reset", reset)
	reset_button.tooltip_text = "Restore the configuration at opening or last launch"
	Policy.configure_scroll(scroll)
	editor._full_chrome.add_child(scroll)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	scroll.hide()
	editor.state_changed.connect(_state_changed)
	editor.profile_preview_requested.connect(_preview_changed)
	hud._panel_host.session.geometry_changed.connect(_geometry_changed)


func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(label)
	return label


func _state_changed(state: String) -> void:
	if state != editor.STATE_FULL:
		if is_instance_valid(dialog):
			dialog.queue_free()
		return
	var mode: String = editor._runtime_context
	if current.get("mode") != mode or (active_setup.is_valid() and source != active_setup.call()):
		begin(mode)
	elif editor.working_profile() != null:
		_record_profile()
	show_page(selector.selected)


func begin(mode: String) -> void:
	var entries: Dictionary = hud._game_setup_model.last_valid_entries()
	if not entries.has(mode) or editor.working_profile() == null:
		current.clear()
		return
	current = {"mode": mode, "setup": entries[mode], "profile": editor.working_profile().snapshot()}
	source = active_setup.call() if active_setup.is_valid() else {}
	if source.get("mode") == mode:
		for key in ["board_preset_id", "board_shape", "piece_set_id", "random_mode", "seed", "initial_speed_level"]:
			if source.has(key):
				current.setup[key] = source[key]
		for key in ["auto_speedup_enabled", "lines_per_level"]:
			if source.get("progression", {}).has(key):
				current.setup[key] = source.progression[key]
	current.profile.values[LAYOUT] = hud._cockpit_layout
	_checkpoint()


func _checkpoint() -> void:
	baseline = current.duplicate(true)
	past.clear()
	future.clear()
	_refresh_history()


func _refresh_history() -> void:
	undo_button.disabled = past.is_empty()
	redo_button.disabled = future.is_empty()
	reset_button.disabled = current == baseline
	selector.tooltip_text = "Changed since opening or launching" if current != baseline else "Choose a task"
	reset_button.text = "Reset *" if current != baseline else "Reset"


func _preview_changed(_profile, _geometry: bool) -> void:
	if not restoring and editor.working_profile() != null and not current.is_empty():
		_record_profile()


func _geometry_changed(_rects: Dictionary) -> void:
	_preview_changed(null, true)


func _record_profile() -> void:
	if current.is_empty():
		return
	var next := current.duplicate(true)
	next.profile = editor.working_profile().snapshot()
	next.profile.values[LAYOUT] = hud._cockpit_layout
	_record(next)


func _record(next: Dictionary) -> void:
	if next == current:
		return
	past.push_back(current)
	if past.size() > LIMIT:
		past.pop_front()
	current = next
	future.clear()
	_refresh_history()


func _apply() -> void:
	restoring = true
	hud._apply_cockpit_layout(current.profile.values[LAYOUT])
	editor.restore_design(Profile.from_snapshot(editor._registry, current.profile))
	restoring = false
	_refresh_history()
	show_page(selector.selected)


func undo() -> void:
	if not past.is_empty():
		future.push_back(current)
		current = past.pop_back()
		_apply()


func redo() -> void:
	if not future.is_empty():
		past.push_back(current)
		current = future.pop_back()
		_apply()


func reset() -> void:
	_record(baseline.duplicate(true))
	_apply()


func _task(spec) -> String:
	if spec.id() == LAYOUT or spec.semantic_owner() in ["HUD_PRESENTATION", "GUIDANCE_PRESENTATION", "ACCESSIBILITY_PRESENTATION"] or spec.id() == "display.ui_scale":
		return "Cockpit"
	if spec.semantic_owner() in ["CAMERA_PRESENTATION", "SLICE_SET_PRESENTATION"]:
		return "Camera"
	return "Appearance"


func show_page(index: int) -> void:
	if current.is_empty():
		index = 0
	selector.select(index)
	editor._full_scroll.visible = index == 0
	scroll.visible = index != 0
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	if index == 0:
		return
	scroll.scroll_vertical = 0
	status = _label("")
	match PAGES[index]:
		"Gameplay":
			_gameplay()
		"Presets":
			_presets()
		_:
			status.text = "Live preview · no restart"
			for spec in editor._registry.settings:
				if spec.id() != LAYOUT and not editor._applicable_ids.has(spec.id()):
					continue
				if _task(spec) != PAGES[index]:
					continue
				_label(spec.label()).tooltip_text = spec.description()
				var control = factory.build_control(spec, current.profile.values[spec.id()], _edit)
				page.add_child(control)
				if control is OptionButton:
					control.fit_to_longest_item = false
					control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					Policy.bind_popup(control.get_popup(), editor)
			if page.get_child_count() == 1:
				status.text = "Camera controls are available in 3D and 4D."
	editor.controls_rebuilt.emit()


func _edit(key: String, value) -> void:
	if key == LAYOUT:
		if not editor._registry.get_spec(key).validated_value(value).get("ok", false):
			return
		hud._apply_cockpit_layout(value)
		editor.synchronize_runtime_parameter(key, value)
	else:
		editor.set_parameter_value(key, value)


func _gameplay() -> void:
	var setup: Dictionary = current.setup
	status.text = "%s · %s\n%s · Speed %s · Seed %s" % [current.mode.to_upper(), setup.board_shape, setup.piece_set_id, setup.initial_speed_level, setup.seed]
	_label("Edit a draft with Game Setup. Starting a new game replaces the running session.")
	_button(page, "Edit gameplay…", edit_gameplay)
	_button(page, "Start new game", start_game)


func edit_gameplay() -> void:
	if is_instance_valid(dialog):
		return
	var draft := Model.new()
	draft.set_mode(current.mode)
	draft.apply_last_selected({current.mode: current.setup})
	dialog = Window.new()
	dialog.title = "Gameplay draft"
	dialog.transient = true
	dialog.exclusive = true
	editor.add_child(dialog)
	dialog.close_requested.connect(dialog.queue_free)
	var panel := SetupPanel.new()
	dialog.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.configure(draft)
	panel.find_child("StartGameButton", true, false).text = "Keep draft"
	panel.find_child("BackButton", true, false).text = "Cancel"
	panel.back_requested.connect(dialog.queue_free)
	panel.start_requested.connect(func(_setup: Dictionary) -> void:
		accept_draft(draft)
		dialog.queue_free()
	)
	dialog.popup_centered_clamped(Vector2i(900, 720), 0.95)


func accept_draft(model) -> bool:
	if model.current_mode != current.mode or not model.validate_current_draft():
		return false
	var next := current.duplicate(true)
	next.setup = model.last_valid_entries()[current.mode]
	_record(next)
	show_page(selector.selected)
	return true


func start_game() -> void:
	if not launch.is_valid() or not launch.call(current.mode, current.setup.duplicate(true)):
		status.text = "Could not start this setup."
		return
	source = active_setup.call()
	_checkpoint()
	editor.hide_preserving_preview()


func _presets() -> void:
	status.text = "Local presets · %s · appearance and gameplay" % current.mode.to_upper()
	var title := LineEdit.new()
	title.placeholder_text = "New preset name"
	title.max_length = 80
	page.add_child(title)
	_button(page, "Save as new preset", func() -> void:
		var saved := current.duplicate(true)
		var defaults = Profile.canonical_defaults()
		for key in saved.profile.values:
			if key != LAYOUT and not editor._applicable_ids.has(key):
				saved.profile.values[key] = defaults.value(key)
		var result := presets.save_new(title.text, saved)
		if result == OK:
			show_page(selector.selected)
			status.text = "Preset saved."
		elif result == ERR_ALREADY_EXISTS:
			status.text = "Name already used. Choose a new name."
		else:
			status.text = "Could not save. Check the name and storage."
	)
	_label("Loading previews the design. Start a new game from Gameplay to use the setup.")
	for title_text in presets.titles(current.mode):
		var button := _button(page, title_text, load_preset.bind(title_text))
		button.clip_text = true
		button.tooltip_text = title_text


func load_preset(title: String) -> bool:
	var next := presets.load_validated(current.mode, title, editor._registry)
	if next.is_empty():
		status.text = "Invalid or unsupported preset."
		return false
	# Keep machine preferences and parameters outside this mode unchanged.
	for key in current.profile.values:
		if key != LAYOUT and not editor._applicable_ids.has(key):
			next.profile.values[key] = current.profile.values[key]
	_record(next)
	_apply()
	status.text = "Loaded %s · gameplay staged." % title
	return true
