extends "res://scripts/ui/settings_panel.gd"

# Presentation order only. The settings registry owns values and validation.
const SECTIONS := {
	"Camera & 4D": ["camera.sensitivity", "camera.invert_y", "camera.keep_upright", "display.show_w_labels"],
	"Controls": [],
	"Cockpit": ["display.cockpit_layout", "display.hud_density"],
	"Display": ["display.window_mode", "theme.name", "display.ui_scale"],
	"Visibility": ["display.grid_mode", "board.grid_opacity", "board.boundary_opacity", "display.board_detail",
		"ghost.enabled", "ghost.opacity", "active_cells.opacity", "settled_cells.opacity"],
	"Motion": ["slice_set.transition", "endgame.boundary_mode"],
	"Audio": ["audio.master_volume", "audio.sfx_volume", "audio.mute"],
	"Accessibility": ["accessibility.high_contrast", "accessibility.reduced_motion", "accessibility.show_help_hints", "interface.show_onboarding"],
	"Defaults": [],
}

const HEADINGS := {
	"Camera & 4D": "Camera movement & labels",
	"Controls": "Movement & rotation",
	"Cockpit": "Layout & information",
	"Display": "Window & theme",
	"Visibility": "Board & pieces",
	"Motion": "Slice transitions & game over",
	"Audio": "Sound levels",
	"Accessibility": "Visibility, motion & guidance",
	"Defaults": "Restore preferences",
}

const HELP := {
	"theme.name": "Choose a color palette for the board and menus.",
	"display.window_mode": "Press F11 or Alt+Enter to switch at any time.",
	"display.ui_scale": "Adjust the size of menus, text and the cockpit.",
	"display.cockpit_layout": "Put controls below the board or in a side panel.",
	"display.hud_density": "Choose how much detail appears during play.",
	"display.grid_mode": "Choose a grid for this session.",
	"display.board_detail": "Adjust outlines on active, locked and ghost pieces.",
	"display.show_w_labels": "Label each 4D slice with its position on the W axis.",
	"board.grid_opacity": "Make the grid lines lighter or darker.",
	"board.boundary_opacity": "Adjust how clearly board and slice edges stand out.",
	"ghost.enabled": "Show where a hard drop will land.",
	"ghost.opacity": "Adjust the strength of the landing preview.",
	"active_cells.opacity": "Adjust how solid the falling piece looks.",
	"settled_cells.opacity": "See through locked pieces to the cells behind them.",
	"endgame.boundary_mode": "Choose how pieces move when the game ends.",
	"slice_set.transition": "Choose how the view changes between 4D slices.",
}

signal back_requested

signal reset_view_requested
signal frames_changed
signal preferred_view_requested(record: Dictionary)

var preferred_store = preload("res://scripts/persistence/preferred_view_store.gd").new()
var _preferred_group := VBoxContainer.new()
var _preferred_status := Label.new()
var _save_view: Button
var _recall_view: Button
var _clear_view: Button
var _cancel_view: Button
var _confirm_action := ""
var _dimension := 0
var _angles := PackedFloat64Array()

var section := "Camera & 4D"
var reset_view_button := Button.new()
var setup_model
var setup_store
var setup_path := GameSetupStore.DEFAULT_PATH
var _frame_choices := {}
var _rail := VBoxContainer.new()
var _picker := OptionButton.new()
var _buttons := {}
var _pages := {}
var _heading := Label.new()
var _back := Button.new()
var _body := BoxContainer.new()


func _build_panel() -> void:
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", Tokens.SPACE_3)
	add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", Tokens.SPACE_3)
	layout.add_child(header)
	var title := Label.new()
	title.name = "SettingsScreenTitle"
	title.text = "Settings"
	title.theme_type_variation = "AccentLabel"
	header.add_child(title)
	reset_view_button.text = "Reset View"
	reset_view_button.set_meta("semantic_role", "action_button")
	reset_view_button.pressed.connect(func() -> void: reset_view_requested.emit())
	header.add_child(reset_view_button)
	set_play_context(false)
	_status_label = Label.new()
	_status_label.name = "SettingsPersistenceStatus"
	_status_label.theme_type_variation = "DimLabel"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_status_label)
	_update_status()
	_back.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(_back)

	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", Tokens.SPACE_4)
	layout.add_child(_body)
	_rail.name = "SettingsSections"
	_rail.add_theme_constant_override("separation", Tokens.SPACE_2)
	_rail.custom_minimum_size.x = 216
	_body.add_child(_rail)
	_picker.hide()
	_picker.name = "SettingsSectionPicker"
	_picker.fit_to_longest_item = false
	_picker.item_selected.connect(func(index: int) -> void: select_section(_picker.get_item_text(index)))
	_body.add_child(_picker)
	ResponsivePanelPolicyScript.bind_popup(_picker.get_popup(), self)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", Tokens.SPACE_2)
	_body.add_child(details)
	_heading.theme_type_variation = "AccentLabel"
	details.add_child(_heading)
	_scroll = ScrollContainer.new()
	_scroll.name = "SettingsScroll"
	ResponsivePanelPolicyScript.configure_scroll(_scroll)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_child(_scroll)
	_scroll.resized.connect(_queue_responsive_layout)
	var content := VBoxContainer.new()
	content.name = "SettingsContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(content)

	for key in SECTIONS:
		var button := Button.new()
		button.text = key
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.custom_minimum_size.y = 48
		button.pressed.connect(select_section.bind(key))
		_rail.add_child(button)
		_buttons[key] = button
		_picker.add_item(key)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", Tokens.SPACE_2)
		content.add_child(page)
		_pages[key] = page
		if key == "Controls":
			_build_controls(page)
		for id in SECTIONS[key]:
			if id == "display.grid_mode":
				page.add_child(_section_header("Board"))
			elif id == "ghost.enabled":
				page.add_child(_section_header("Pieces"))
			var spec = registry.get_spec(id)
			if spec == null or not spec.is_ui_visible() or not spec.applies_to_ui_context("global_settings"):
				continue
			var row := _setting_row(spec)
			page.add_child(row)
			var slider := generated_control(id).get_node_or_null("Slider") as HSlider
			if slider != null:
				slider.set_meta("semantic_role", "preference_slider")
			if id == "display.cockpit_layout":
				var options := generated_control(id) as OptionButton
				for index in options.item_count:
					match options.get_item_metadata(index):
						"concept_a": options.set_item_text(index, "Bottom controls")
						"concept_b": options.set_item_text(index, "Side controls")
			if HELP.has(id):
				var description := row.find_child("SettingDescription__" + id.replace(".", "__"), true, false) as Label
				description.text = HELP[id]
	_pages["Camera & 4D"].add_child(_preferred_group)
	_preferred_group.hide()
	_preferred_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preferred_group.add_child(_preferred_status)
	_save_view = _action(_preferred_group, "Save current view", _preferred_action.bind("save"))
	_recall_view = _action(_preferred_group, "Recall preferred view", _preferred_action.bind("recall"))
	_clear_view = _action(_preferred_group, "Clear preferred view", _preferred_action.bind("clear"))
	_cancel_view = _action(_preferred_group, "Cancel", _refresh_preferred)
	var camera_reset := _action(_pages["Camera & 4D"], "Reset Camera Preferences", _reset_camera)
	camera_reset.tooltip_text = "Restore sensitivity, vertical inversion and free tilt without changing the view"
	var scope := Label.new()
	scope.theme_type_variation = "DimLabel"
	scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scope.text = "Display reset includes theme and camera. Both resets save immediately."
	_pages.Defaults.add_child(scope)
	_pages.Defaults.add_child(_reset_settings_button())
	_pages.Defaults.add_child(_reset_accessibility_settings_button())
	select_section(section)


func set_preferred_context(dimension: int, angles: PackedFloat64Array, explore: bool = false, free_play: bool = false) -> void:
	preferred_store.explore = explore
	preferred_store.free_play = free_play
	_dimension = dimension
	_angles = angles
	_preferred_group.show()
	_refresh_preferred()


func _refresh_preferred(message := "") -> void:
	_confirm_action = ""
	var exists: bool = preferred_store.exists(_dimension)
	var available: bool = not preferred_store.read(_dimension).is_empty()
	var status := "Saved" if available else ("Unreadable" if exists else "No saved view")
	_preferred_status.text = "%s%dD preferred view · %s" % ["Explore " if preferred_store.explore else ("Tilt-locked " if _dimension > 2 and not preferred_store.free_play else ""), _dimension, status if message.is_empty() else message]
	_save_view.text = "Replace preferred view" if exists else "Save current view"
	_clear_view.text = "Clear preferred view"
	_recall_view.visible = available
	_clear_view.visible = exists
	_cancel_view.hide()
	_configure_focus_order()


func _preferred_action(action: String) -> void:
	if not _preferred_group.is_visible_in_tree():
		return
	if action == "recall":
		var record: Dictionary = preferred_store.read(_dimension)
		if record.is_empty():
			_refresh_preferred("Could not load view")
		else:
			preferred_view_requested.emit(record)
		return
	var confirmed := _confirm_action == action
	if not confirmed and (action == "clear" or preferred_store.exists(_dimension)):
		_refresh_preferred()
		_confirm_action = action
		_cancel_view.show()
		if action == "clear":
			_clear_view.text = "Confirm clear"
		else:
			_save_view.text = "Confirm replacement"
		_configure_focus_order()
		return
	if action == "clear":
		_refresh_preferred("Cleared" if preferred_store.clear(_dimension) else "Could not clear view")
		_save_view.grab_focus()
	else:
		_refresh_preferred("Saved" if preferred_store.save(_dimension, _angles[0], _angles[1], confirmed) else "Could not save view")


func set_play_context(in_play: bool) -> void:
	_preferred_group.hide()
	reset_view_button.disabled = not in_play
	reset_view_button.tooltip_text = "Return to play with the default view" if in_play else "Open Settings from play to reset the current view"
	_back.text = "Resume" if in_play else "Back"
	_back.tooltip_text = "Return to play (Esc)" if in_play else "Return to main menu (Esc)"
	if not _pages.is_empty():
		_configure_focus_order()


func _action(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	parent.add_child(button)
	_focus_controls.append(button)
	return button


func _reset_camera() -> void:
	for key in ["camera.sensitivity", "camera.invert_y", "camera.keep_upright"]:
		_on_control_value_changed(key, registry.get_spec(key).default_value())


func _build_controls(page: VBoxContainer) -> void:
	var hint := Label.new()
	hint.text = "Relative follows the view. Absolute uses fixed board axes."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.theme_type_variation = "DimLabel"
	page.add_child(hint)
	for mode in ["live_3d", "live_4d"]:
		_frame_choices[mode] = {}
		for key in ["translation_frame", "rotation_frame"]:
			var row := HBoxContainer.new()
			page.add_child(row)
			var label := Label.new()
			label.text = ("%s movement" if key == "translation_frame" else "%s rotation") % mode.right(2).to_upper()
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(label)
			var choice := OptionButton.new()
			row.add_child(choice)
			for option in SetupFieldRegistry.CONTROL_FRAME_OPTIONS:
				choice.add_item(option.label)
				choice.set_item_metadata(choice.item_count - 1, option.value)
			ResponsivePanelPolicyScript.bind_popup(choice.get_popup(), self)
			choice.item_selected.connect(_choose_frame.bind(mode, key))
			_frame_choices[mode][key] = choice
			_focus_controls.append(choice)
	_action(page, "Reset Controls", _reset_frames).tooltip_text = "Restore relative movement and rotation in 3D and 4D"


func _sync_frames() -> void:
	for mode in _frame_choices:
		var frames: Dictionary = setup_model.selected_control_frames(mode)
		for key in frames:
			var choice: OptionButton = _frame_choices[mode][key]
			for index in choice.item_count:
				if choice.get_item_metadata(index) == frames[key]:
					choice.select(index)


func _choose_frame(index: int, mode: String, key: String) -> void:
	var choice: OptionButton = _frame_choices[mode][key]
	_save_frames({mode: {key: choice.get_item_metadata(index)}})


func _reset_frames() -> void:
	var defaults := {}
	for mode in _frame_choices:
		defaults[mode] = {"translation_frame": "relative", "rotation_frame": "relative"}
	_save_frames(defaults)


func _save_frames(changes: Dictionary) -> void:
	# Persist only the requested frame changes. Do not save unrelated setup drafts.
	var saved := GameSetupModel.new()
	saved.apply_last_selected(setup_store.load_last_selected(setup_path))
	for mode in changes:
		saved.set_mode(mode)
		for key in changes[mode]:
			saved.select_control_frame(key, changes[mode][key])
	if not setup_store.save_last_validated(saved, setup_path):
		_sync_frames()
		_status_label.text = "Could not save controls"
		return
	var previous: String = setup_model.current_mode
	for mode in changes:
		setup_model.set_mode(mode)
		for key in changes[mode]:
			setup_model.select_control_frame(key, changes[mode][key])
	setup_model.set_mode(previous)
	_sync_frames()
	_status_label.text = "Controls saved"
	frames_changed.emit()


func select_section(key: String) -> void:
	if not SECTIONS.has(key):
		return
	if not _confirm_action.is_empty():
		_refresh_preferred()
	section = key
	if key == "Controls":
		_sync_frames()
	_heading.text = HEADINGS[key]
	_picker.select(SECTIONS.keys().find(key))
	for name_key in SECTIONS:
		_pages[name_key].visible = name_key == key
		_buttons[name_key].set_pressed_no_signal(name_key == key)
	_scroll.scroll_vertical = 0
	_configure_focus_order()
	if is_visible_in_tree() and first_focus_control() != null:
		first_focus_control().grab_focus()


func _applicable_focus_controls() -> Array[Control]:
	var result: Array[Control] = []
	for control in _focus_controls:
		if _preferred_group.is_ancestor_of(control) and (not _preferred_group.visible or not control.visible):
			continue
		if _pages[section].is_ancestor_of(control):
			result.append(control)
	return result


func _configure_focus_order() -> void:
	super()
	var controls := _applicable_focus_controls()
	if controls.is_empty():
		return
	var nav: Control = _picker if _picker.visible else _buttons[section]
	var first: Control = controls.front()
	var last: Control = controls.back()
	first.focus_neighbor_top = first.get_path_to(nav)
	last.focus_neighbor_bottom = last.get_path_to(_back)
	var top := _back if reset_view_button.disabled else reset_view_button
	reset_view_button.focus_neighbor_right = reset_view_button.get_path_to(_back)
	reset_view_button.focus_neighbor_bottom = reset_view_button.get_path_to(first)
	_back.focus_neighbor_left = _back.get_path_to(top)
	_back.focus_neighbor_bottom = _back.get_path_to(nav)
	_back.focus_neighbor_top = _back.get_path_to(last)
	_picker.focus_neighbor_bottom = _picker.get_path_to(first)
	_picker.focus_neighbor_top = _picker.get_path_to(top)
	var buttons := _buttons.values()
	for index in buttons.size():
		var button: Button = buttons[index]
		button.focus_neighbor_right = button.get_path_to(first)
		button.focus_neighbor_top = button.get_path_to(top if index == 0 else buttons[index - 1])
		button.focus_neighbor_bottom = button.get_path_to(first if index == buttons.size() - 1 else buttons[index + 1])
	for control in controls:
		if not control is HSlider:
			control.focus_neighbor_left = control.get_path_to(nav)


func _apply_responsive_layout() -> void:
	if not is_inside_tree() or _scroll == null:
		return
	var compact := size.x < 1060 or _body.size.y < _rail.get_combined_minimum_size().y
	if compact != _picker.visible:
		var focused := get_viewport().gui_get_focus_owner()
		var focus_was_navigation := focused == _picker or (focused != null and _rail.is_ancestor_of(focused))
		_rail.visible = not compact
		_heading.visible = not compact
		_picker.visible = compact
		_body.vertical = compact
		_configure_focus_order()
		if focus_was_navigation:
			var target: Control = _picker if compact else _buttons[section]
			target.grab_focus()
	# Align the value column while leaving room for wrapped descriptions.
	for control in _controls_by_id.values():
		if control is OptionButton:
			control.custom_minimum_size.x = clampf(_scroll.size.x * 0.32, 96.0, 264.0)
	super()


func _update_status() -> void:
	super()
	if _status_label == null:
		return
	match _status_label.text:
		"Shell settings ready.", "Shell settings loaded.", "Settings file missing; defaults used.":
			_status_label.text = "Changes save automatically"
		"Shell settings saved automatically.":
			_status_label.text = "Saved on this device"
