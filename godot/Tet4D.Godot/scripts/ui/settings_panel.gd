extends PanelContainer

class_name SettingsPanel

const Tokens = preload("res://scripts/ui/style/shell_design_tokens.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const SettingsRegistryScript = preload("res://scripts/ui/settings/settings_registry.gd")
const SettingSpecScript = preload("res://scripts/ui/settings/setting_spec.gd")
const SettingsStoreScript = preload("res://scripts/ui/settings/settings_store.gd")
const SettingControlFactoryScript = preload("res://scripts/ui/settings/setting_control_factory.gd")
const ShellStyleManagerScript = preload("res://scripts/ui/style/shell_style_manager.gd")
const ShellControlStyleApplierScript = preload("res://scripts/ui/style/shell_control_style_applier.gd")
const ResponsivePanelPolicyScript = preload("res://scripts/ui/responsive_panel_policy.gd")
const ShellViewportLayoutScript = preload("res://scripts/ui/shell_viewport_layout.gd")

signal setting_changed(setting_id: String, value)
signal playback_speed_changed(value: float)
signal replay_loop_changed(enabled: bool)
signal display_w_labels_changed(visible: bool)
signal projection_strength_changed(value: float)
signal diagnostics_visibility_changed(visible: bool)
signal layout_bounds_visibility_changed(visible: bool)
signal high_contrast_changed(enabled: bool)
signal reduced_motion_changed(enabled: bool)
signal help_hints_visibility_changed(visible: bool)
signal display_mode_changed(mode: String)
signal onboarding_visibility_changed(visible: bool)
signal window_mode_changed(mode: String)
signal windowed_size_changed(size_value: Array)
signal ui_scale_changed(scale_id: String)
signal hud_density_changed(density: String)
signal board_detail_changed(detail: String)
signal ghost_visibility_changed(visible: bool)
signal locked_cell_opacity_changed(opacity: float)
signal camera_sensitivity_changed(sensitivity: String)
signal camera_invert_y_changed(inverted: bool)
signal settings_reset()

var registry = SettingsRegistryScript.new()
var store
var _control_factory = SettingControlFactoryScript.new()
var _style_manager = null
var _style_applier = ShellControlStyleApplierScript.new()
var _controls_by_id: Dictionary = {}
var _rows_by_id: Dictionary = {}
var _category_headers_by_id: Dictionary = {}
var _updating_controls := false
var _anchor_control: Control = null
var _anchor_offset := 0.0
var _anchor_serial := 0
var _focus_controls: Array[Control] = []
var _focus_specs: Dictionary = {}
var _status_label: Label
var _scroll: ScrollContainer
var _presentation_context := "global_settings"
# Side panels (the Designer, Quick Settings) use compact chrome text. The
# full-screen Settings turns this off and uses the readable menu sizes.
var compact_typography := true


func _ready() -> void:
	set_meta("shell_chrome", compact_typography)
	if registry.settings.is_empty():
		registry.load_from_path(SettingsRegistryScript.REGISTRY_PATH)
	if store == null:
		store = SettingsStoreScript.new(registry)
	if _style_manager == null:
		_style_manager = ShellStyleManagerScript.new()
		_style_manager.set_theme(ReplayVisuals.normalize_display_mode(str(store.value("theme.name"))))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The owning viewport allocates the panel; content minimums must not enlarge
	# a Quick Settings rail or an enlarged-text settings screen beyond it.
	custom_minimum_size = Vector2.ZERO
	_build_panel()
	apply_shell_style()
	resized.connect(_queue_responsive_layout)
	_queue_responsive_layout()


func setting_value(setting_id: String):
	return store.value(setting_id)


func set_store(settings_store) -> void:
	store = settings_store


func set_setting_value(setting_id: String, value) -> void:
	store.set_value(setting_id, value)
	_update_control(setting_id, store.value(setting_id))
	_update_status()


func refresh_setting_value(setting_id: String) -> void:
	_update_control(setting_id, store.value(setting_id))
	_update_status()


func refresh_all_controls() -> void:
	for spec in registry.settings:
		_update_control(spec.id(), store.value(spec.id()))
	_update_status()


func first_focus_control() -> Control:
	for control in _applicable_focus_controls():
		return control
	return null


func set_presentation_context(context: String) -> void:
	_presentation_context = context if context in SettingSpecScript.ALLOWED_UI_CONTEXTS else "global_settings"
	_apply_context_visibility()


func reset_display_settings_to_defaults() -> void:
	if store == null:
		return
	store.reset_categories_to_defaults(["display", "theme", "camera"], "Display settings")
	refresh_all_controls()
	settings_reset.emit()
	apply_initial_settings()


func reset_accessibility_settings_to_defaults() -> void:
	if store == null:
		return
	store.reset_categories_to_defaults(["accessibility"], "Accessibility settings")
	refresh_all_controls()
	settings_reset.emit()
	apply_initial_settings()


func set_display_mode(mode: String) -> void:
	_update_control("theme.name", ReplayVisuals.normalize_display_mode(mode))
	if _style_manager != null:
		_style_manager.set_theme(ReplayVisuals.normalize_display_mode(mode))
		apply_shell_style()


func set_playback_speed(speed: float) -> void:
	_update_control("replay.playback_speed", speed)


func apply_initial_settings() -> void:
	for spec in registry.settings:
		_emit_setting(spec.id(), store.value(spec.id()))


func generated_control(setting_id: String) -> Control:
	return _controls_by_id.get(setting_id)


func set_style_manager(style_manager) -> void:
	_style_manager = style_manager
	if _style_manager != null and is_inside_tree():
		apply_shell_style()


func style_manager():
	return _style_manager


func apply_shell_style() -> void:
	if _style_manager == null:
		return
	_style_applier.apply_to_tree(self, _style_manager)
	_queue_responsive_layout()


func _build_panel() -> void:
	var validation_failures := registry.validate()
	if not validation_failures.is_empty():
		push_error("Shell settings registry validation failed: %s" % "; ".join(validation_failures))
	_scroll = ScrollContainer.new()
	_scroll.name = "SettingsScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ResponsivePanelPolicyScript.configure_scroll(_scroll)
	add_child(_scroll)
	_scroll.resized.connect(_queue_responsive_layout)
	var content := VBoxContainer.new()
	content.name = "SettingsContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", Tokens.SPACE_1)
	_scroll.add_child(content)
	content.add_child(_panel_intro())
	for category_data in registry.categories:
		var category_id := str(category_data.get("id", ""))
		var specs := registry.settings_for_category(category_id)
		if specs.is_empty():
			continue
		var section_header := _section_header(registry.category_label(category_id))
		_category_headers_by_id[category_id] = section_header
		content.add_child(section_header)
		for spec in specs:
			if not spec.is_ui_visible():
				continue
			content.add_child(_setting_row(spec))
	content.add_child(_reset_settings_button())
	content.add_child(_reset_accessibility_settings_button())
	_apply_context_visibility()
	_configure_focus_order()


func _panel_intro() -> Control:
	var box := VBoxContainer.new()
	box.name = "SettingsIntro"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", ReplayVisuals.SPEED_GROUP_GAP)
	var title := Label.new()
	title.name = "SettingsTitle"
	title.text = "Shell Settings"
	title.theme_type_variation = "AccentLabel"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.name = "SettingsSubtitle"
	subtitle.text = "Presentation preferences are saved on this device."
	subtitle.theme_type_variation = "DimLabel"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(subtitle)
	_status_label = Label.new()
	_status_label.name = "SettingsPersistenceStatus"
	_status_label.text = store.status_text() if store != null else "Shell settings ready."
	_status_label.theme_type_variation = "DimLabel"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status_label)
	return box


func _section_header(label_text: String) -> Control:
	var label := Label.new()
	label.name = "SectionHeader__%s" % label_text.replace(" ", "_")
	label.text = label_text
	label.theme_type_variation = "AccentLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _setting_row(spec) -> Control:
	var row := PanelContainer.new()
	row.name = "SettingRow__%s" % spec.id().replace(".", "__")
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row_content := BoxContainer.new()
	row_content.name = "SettingRowContent"
	row_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_content.add_theme_constant_override("separation", Tokens.SPACE_1)
	row.add_child(row_content)
	var text_box := VBoxContainer.new()
	text_box.custom_minimum_size = Vector2(132, 0)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_content.add_child(text_box)
	var label := Label.new()
	label.name = "SettingLabel__%s" % spec.id().replace(".", "__")
	label.text = spec.label()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = "SecondaryLabel"
	text_box.add_child(label)
	var description := Label.new()
	description.name = "SettingDescription__%s" % spec.id().replace(".", "__")
	description.text = spec.description()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.theme_type_variation = "DimLabel"
	text_box.add_child(description)
	var control := _control_factory.build_control(spec, store.value(spec.id()), _on_control_value_changed)
	# Each control is as wide as its own content, and the label column takes
	# the rest of the row: a dropdown fits its longest option, a checkbox is
	# just its box, and a slider (which has no text) keeps a configured track.
	# In a row too narrow for that, the control fills and wraps as before,
	# beside the label if it fits and under it if not.
	if control is OptionButton:
		ResponsivePanelPolicyScript.bind_popup((control as OptionButton).get_popup(), self)
	_set_control_fitted(control, true)
	if not control is CheckBox:
		control.custom_minimum_size = Vector2(96, 0)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_controls_by_id[spec.id()] = control
	_rows_by_id[spec.id()] = row
	row_content.add_child(control)
	var focus_control := _focus_target_for(control)
	if focus_control != null:
		_focus_controls.append(focus_control)
		_focus_specs[focus_control] = spec
		focus_control.focus_entered.connect(func() -> void: call_deferred("_ensure_focus_visible", focus_control))
	return row


func _on_control_value_changed(setting_id: String, value) -> void:
	if _updating_controls:
		return
	var changed: bool = store.set_value(setting_id, value)
	var canonical_value = store.value(setting_id)
	# Apply Live and the Designer can show a value without saving it, so the
	# player may pick the value that is already saved. That choice must still
	# reach the live presentation; only an invalid choice is dropped.
	if changed or _is_saved_value(setting_id, value, canonical_value):
		_hold_focus_anchor()
		_update_control(setting_id, canonical_value)
		_emit_setting(setting_id, canonical_value)
	_update_status()


func _is_saved_value(setting_id: String, value, saved_value) -> bool:
	var spec = registry.get_spec(setting_id) if registry != null else null
	if spec == null:
		return false
	var validated: Dictionary = spec.validated_value(value)
	return bool(validated.get("ok", false)) and validated.get("value") == saved_value


func _emit_setting(setting_id: String, value) -> void:
	setting_changed.emit(setting_id, value)
	match setting_id:
		"display.window_mode":
			window_mode_changed.emit(str(value))
		"display.windowed_size":
			windowed_size_changed.emit(value.duplicate() if value is Array else [])
		"display.ui_scale":
			ui_scale_changed.emit(str(value))
		"display.hud_density":
			hud_density_changed.emit(str(value))
		"display.board_detail":
			board_detail_changed.emit(str(value))
		"ghost.enabled":
			ghost_visibility_changed.emit(bool(value))
		"settled_cells.opacity":
			locked_cell_opacity_changed.emit(float(value))
		"replay.playback_speed":
			playback_speed_changed.emit(float(value))
		"replay.loop_enabled":
			replay_loop_changed.emit(bool(value))
		"display.show_w_labels":
			display_w_labels_changed.emit(bool(value))
		"display.projection_strength":
			projection_strength_changed.emit(float(value))
		"theme.name":
			if _style_manager != null:
				_style_manager.set_theme(ReplayVisuals.normalize_display_mode(str(value)))
				apply_shell_style()
			display_mode_changed.emit(ReplayVisuals.normalize_display_mode(str(value)))
		"camera.sensitivity":
			camera_sensitivity_changed.emit(str(value))
		"camera.invert_y":
			camera_invert_y_changed.emit(bool(value))
		"diagnostics.show_layout_bounds":
			layout_bounds_visibility_changed.emit(bool(value))
		"accessibility.high_contrast":
			high_contrast_changed.emit(bool(value))
		"accessibility.reduced_motion":
			reduced_motion_changed.emit(bool(value))
		"accessibility.show_help_hints":
			help_hints_visibility_changed.emit(bool(value))
		"interface.show_onboarding":
			onboarding_visibility_changed.emit(bool(value))


func _update_control(setting_id: String, value) -> void:
	var control := _controls_by_id.get(setting_id) as Control
	if control == null:
		return
	_updating_controls = true
	if control is CheckBox:
		(control as CheckBox).set_pressed_no_signal(bool(value))
	elif control is OptionButton:
		var option_button := control as OptionButton
		for index in range(option_button.item_count):
			if str(option_button.get_item_metadata(index)) == str(value):
				option_button.select(index)
				break
	elif control is HBoxContainer:
		var slider := control.get_node_or_null("Slider") as HSlider
		var value_label := control.get_node_or_null("ValueLabel") as Label
		if slider != null:
			slider.set_value_no_signal(float(value))
		if value_label != null:
			var spec = registry.get_spec(setting_id)
			value_label.text = _control_factory.format_numeric_value(spec, float(value))
	elif control is LineEdit:
		(control as LineEdit).text = str(value)
	_updating_controls = false


func _reset_settings_button() -> Button:
	var button := Button.new()
	button.name = "ResetDisplaySettingsButton"
	button.text = "Reset Display Settings"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.tooltip_text = "Restore and save display, theme, and camera defaults"
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(reset_display_settings_to_defaults)
	_focus_controls.append(button)
	button.focus_entered.connect(func() -> void: call_deferred("_ensure_focus_visible", button))
	return button


func _reset_accessibility_settings_button() -> Button:
	var button := Button.new()
	button.name = "ResetAccessibilitySettingsButton"
	button.text = "Reset Accessibility Settings"
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.tooltip_text = "Restore and save High Contrast, Reduced Motion, and help-hint defaults"
	button.focus_mode = Control.FOCUS_ALL
	button.pressed.connect(reset_accessibility_settings_to_defaults)
	_focus_controls.append(button)
	button.focus_entered.connect(func() -> void: call_deferred("_ensure_focus_visible", button))
	return button


func _focus_target_for(control: Control) -> Control:
	if control is HBoxContainer:
		return control.get_node_or_null("Slider") as Control
	return control if control.focus_mode != Control.FOCUS_NONE else null


func _configure_focus_order() -> void:
	var applicable := _applicable_focus_controls()
	if applicable.is_empty():
		return
	for control in _focus_controls:
		control.focus_neighbor_top = NodePath()
		control.focus_neighbor_left = NodePath()
		control.focus_neighbor_bottom = NodePath()
		control.focus_neighbor_right = NodePath()
	for index in range(applicable.size()):
		var control := applicable[index]
		var previous := applicable[(index - 1 + applicable.size()) % applicable.size()]
		var next := applicable[(index + 1) % applicable.size()]
		control.focus_neighbor_top = control.get_path_to(previous)
		control.focus_neighbor_left = control.get_path_to(previous)
		control.focus_neighbor_bottom = control.get_path_to(next)
		control.focus_neighbor_right = control.get_path_to(next)


func _apply_context_visibility() -> void:
	for setting_id in _rows_by_id.keys():
		var row := _rows_by_id.get(setting_id) as Control
		var spec = registry.get_spec(str(setting_id))
		if row != null and spec != null:
			row.visible = spec.applies_to_ui_context(_presentation_context)
	for category_id in _category_headers_by_id.keys():
		var header := _category_headers_by_id.get(category_id) as Control
		var has_visible_row := false
		for spec in registry.settings_for_category(str(category_id)):
			var row := _rows_by_id.get(spec.id()) as Control
			if row != null and row.visible:
				has_visible_row = true
				break
		if header != null:
			header.visible = has_visible_row
	if not _focus_controls.is_empty():
		_configure_focus_order()
	_queue_responsive_layout()


func _queue_responsive_layout() -> void:
	call_deferred("_apply_responsive_layout")


func _apply_responsive_layout() -> void:
	if _scroll == null or not is_inside_tree():
		return
	var content := _scroll.get_node("SettingsContent") as VBoxContainer
	var available := _scroll.size
	content.add_theme_constant_override("separation", Tokens.SPACE_1)
	for row in _rows_by_id.values():
		var row_control := row as PanelContainer
		var row_content := row_control.get_node("SettingRowContent") as BoxContainer
		var panel_padding := row_control.get_theme_stylebox("panel").get_minimum_size().x
		var content_width := maxf(0.0, available.x - _scroll.get_v_scroll_bar().size.x - panel_padding)
		var control := row_content.get_child(row_content.get_child_count() - 1) as Control
		_set_control_fitted(control, true)
		ResponsivePanelPolicyScript.reflow_row(row_content, content_width)
		if row_content.vertical:
			# Too narrow for the fitted control: fall back to the earlier
			# fill-and-wrap control, side by side if that fits, else stacked.
			_set_control_fitted(control, false)
			ResponsivePanelPolicyScript.reflow_row(row_content, content_width)
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and _scroll.is_ancestor_of(focused):
		call_deferred("_ensure_focus_visible", focused)


func _applicable_focus_controls() -> Array[Control]:
	var applicable: Array[Control] = []
	for control in _focus_controls:
		var spec = _focus_specs.get(control)
		if spec == null or spec.applies_to_ui_context(_presentation_context):
			applicable.append(control)
	return applicable


func _ensure_focus_visible(control: Control) -> void:
	if _scroll == null or control == null or not control.is_visible_in_tree():
		return
	if _scroll.is_ancestor_of(control):
		_scroll.ensure_control_visible(control)


# A change (a theme above all) can resize every row above the control the
# player just used. This remembers where that control sits on screen, then
# scrolls the list so it stays there until the layout settles: a frame that
# needs no correction, or a list that cannot scroll further. A slider drag
# sends many changes; the position from the first one is kept until then.
func _hold_focus_anchor() -> void:
	if _scroll == null or not is_inside_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not _scroll.is_ancestor_of(focused):
		return
	if focused != _anchor_control:
		_anchor_control = focused
		_anchor_offset = focused.global_position.y - _scroll.global_position.y
	_anchor_serial += 1
	_restore_focus_anchor(_anchor_serial)


func _restore_focus_anchor(serial: int) -> void:
	while true:
		await get_tree().process_frame
		if serial != _anchor_serial:
			return
		if _scroll == null or not is_instance_valid(_anchor_control) or not _anchor_control.is_visible_in_tree():
			break
		var scale_y := _scroll.get_global_transform().get_scale().y
		if scale_y <= 0.0:
			break
		var drift := _anchor_control.global_position.y - _scroll.global_position.y - _anchor_offset
		var steps := int(round(drift / scale_y))
		if steps == 0:
			break
		var scroll_before := _scroll.scroll_vertical
		_scroll.scroll_vertical += steps
		if _scroll.scroll_vertical == scroll_before:
			break
	if serial == _anchor_serial:
		_anchor_control = null


func _update_status() -> void:
	if _status_label != null and store != null:
		_status_label.text = store.status_text()


func _set_control_fitted(control: Control, fitted: bool) -> void:
	if control == null:
		return
	control.size_flags_horizontal = Control.SIZE_SHRINK_END if fitted else Control.SIZE_EXPAND_FILL
	if control is OptionButton:
		var dropdown := control as OptionButton
		dropdown.fit_to_longest_item = fitted
		dropdown.autowrap_mode = TextServer.AUTOWRAP_OFF if fitted else TextServer.AUTOWRAP_WORD_SMART
	var slider := control.get_node_or_null("Slider") as HSlider
	if slider != null:
		var controls: Dictionary = ShellViewportLayoutScript.text_scaling().get("settings_controls", {})
		slider.custom_minimum_size.x = float(controls.get("slider_track_width", 0.0)) if fitted else 0.0
