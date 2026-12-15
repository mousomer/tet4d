extends RefCounted

class_name ShellControlStyleApplier

const ShellStyleRolesScript = preload("res://scripts/ui/style/shell_style_roles.gd")
const ShellDesignTokensScript = preload("res://scripts/ui/style/shell_design_tokens.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const SECTION_TITLE_NAMES := ["ControlSectionTitle", "PieceControlTitle", "ViewControlTitle", "NextPieceTitle", "HoldPieceTitle"]


func apply_to_tree(root: Control, style_manager) -> void:
	if root == null or style_manager == null:
		return
	_apply_control(root, style_manager)
	for child in root.get_children():
		if child is Control:
			apply_to_tree(child as Control, style_manager)


func apply_panel(panel: Control, style_manager, elevated: bool = false) -> void:
	if panel == null or style_manager == null:
		return
	var background_role := ShellStyleRolesScript.BACKGROUND_ELEVATED if elevated else ShellStyleRolesScript.BACKGROUND_PANEL
	var border_role := ShellStyleRolesScript.GRID_MINOR
	if panel.name == "GameArea" or panel.theme_type_variation == "ViewportFrame":
		background_role = ShellStyleRolesScript.BACKGROUND_BOARD
		border_role = ShellStyleRolesScript.GRID_MAJOR
		# Luminous lifts cockpit cards (NEXT, HOLD, control strips) above the
		# page like the concept cards; only the board frame keeps the board fill.
		if _uses_luminous_skin(style_manager) and panel.name != "GameArea":
			background_role = ShellStyleRolesScript.BACKGROUND_PANEL
	elif panel.name.find("ControlModeCard") >= 0:
		background_role = ShellStyleRolesScript.BACKGROUND_ELEVATED
		border_role = ShellStyleRolesScript.GRID_MINOR
	elif panel.name.find("SettingRow") >= 0:
		background_role = ShellStyleRolesScript.BACKGROUND_ELEVATED
		border_role = ShellStyleRolesScript.GRID_MINOR
	elif _is_inspector_panel(panel):
		background_role = ShellStyleRolesScript.BACKGROUND_PANEL
		border_role = ShellStyleRolesScript.GRID_MINOR
	elif _is_elevated_panel(panel):
		border_role = ShellStyleRolesScript.GRID_MAJOR
	var padding := ShellDesignTokensScript.CONTROL_PADDING if panel.name in ["LivePieceControlStrip", "LiveViewControlStrip"] else ShellDesignTokensScript.COMPACT_PADDING
	if _is_shell_chrome(panel):
		padding = ShellDesignTokensScript.CHROME_CONTROL_PADDING
	# The game cockpit gives the board frame's padding to the board itself.
	if panel.has_meta("cockpit_frame_padding"):
		padding = int(panel.get_meta("cockpit_frame_padding"))
	var style := _panel_box(style_manager, background_role, border_role, padding)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_meta("shell_style_theme_id", style_manager.get_theme_id())


func _apply_control(control: Control, style_manager) -> void:
	control.set_meta("shell_style_theme_id", style_manager.get_theme_id())
	if _is_shell_chrome(control):
		control.add_theme_font_override("font", ThemeDB.fallback_font)
	if control is PanelContainer:
		var elevated := _is_elevated_panel(control)
		apply_panel(control, style_manager, elevated)
	if control is Label:
		_apply_label(control as Label, style_manager)
	elif control is CheckBox:
		_apply_checkbox(control as CheckBox, style_manager)
	elif control is OptionButton:
		_apply_button(control as OptionButton, style_manager)
	elif control is Button:
		var semantic_role := str(control.get_meta("semantic_role", ""))
		if semantic_role == "action_button":
			_apply_action_button(control as Button, style_manager)
		elif semantic_role == "error_disclosure":
			_apply_error_button(control as Button, style_manager)
		elif semantic_role == "view_disclosure":
			# The View panel's header reads like a section title so a closed
			# panel costs the cockpit as little height as possible.
			_apply_button(control as Button, style_manager, ShellDesignTokensScript.SPACE_1)
			control.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_SECTION)
		else:
			_apply_button(control as Button, style_manager)
	elif control is HSlider:
		_apply_slider(control as HSlider, style_manager)
	elif control is LineEdit:
		_apply_line_edit(control as LineEdit, style_manager)
	elif control is ItemList and _is_shell_chrome(control):
		control.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_CHROME_BODY)


func _apply_label(label: Label, style_manager) -> void:
	var role := ShellStyleRolesScript.TEXT_PRIMARY
	match label.theme_type_variation:
		"AccentLabel":
			role = ShellStyleRolesScript.ACCENT_PRIMARY
		"SecondaryLabel":
			role = ShellStyleRolesScript.TEXT_SECONDARY
		"DimLabel":
			role = ShellStyleRolesScript.TEXT_MUTED
		"WarningLabel":
			role = ShellStyleRolesScript.STATE_WARNING
		"StatusAccentLabel":
			role = ShellStyleRolesScript.ACCENT_PRIMARY
		"StatusErrorLabel":
			role = ShellStyleRolesScript.STATE_ERROR
		"StatusPausedLabel":
			role = ShellStyleRolesScript.STATE_PAUSED
		"StatusGameOverLabel":
			role = ShellStyleRolesScript.STATE_GAME_OVER
		"CockpitValueLabel":
			role = ShellStyleRolesScript.DIAGNOSTIC_METADATA
		"WLayerLabel":
			role = ShellStyleRolesScript.LABEL_W_LAYER
		"KeycapLabel":
			role = ShellStyleRolesScript.TEXT_PRIMARY
	if label.name.find("ControlHintSectionHeader") >= 0:
		role = ShellStyleRolesScript.HINT_SECTION
	elif label.name.find("ControlHintKeycap") >= 0:
		role = ShellStyleRolesScript.HINT_KEYCAP_TEXT
	elif label.name.find("ControlHintAction") >= 0:
		role = ShellStyleRolesScript.HINT_ACTION
	elif label.name.find("ControlHintNote") >= 0:
		role = ShellStyleRolesScript.HINT_NOTE
	elif label.name.find("ControlHintWarning") >= 0:
		role = ShellStyleRolesScript.HINT_ERROR
	elif label.name.find("Hint") >= 0:
		role = ShellStyleRolesScript.LABEL_HINT
	elif label.name.find("ValueLabel") >= 0 or label.name.find("StateValue") >= 0:
		role = ShellStyleRolesScript.DIAGNOSTIC_METADATA
	elif label.name.find("WLayer") >= 0 or label.name.find("Slice") >= 0:
		role = ShellStyleRolesScript.LABEL_W_LAYER
	elif label.name.find("Paused") >= 0:
		role = ShellStyleRolesScript.STATE_PAUSED
	elif label.name.find("GameOver") >= 0:
		role = ShellStyleRolesScript.STATE_GAME_OVER
	if _uses_luminous_skin(style_manager) and label.name in SECTION_TITLE_NAMES:
		# Concept headings are white; amber marks only the selected item.
		role = ShellStyleRolesScript.TEXT_PRIMARY
	label.add_theme_color_override("font_color", style_manager.get_color(role))
	if label.name in SECTION_TITLE_NAMES:
		label.add_theme_font_size_override("font_size", _font_size(label, ShellDesignTokensScript.FONT_SECTION))
	elif label.name.find("Title") >= 0 and label.name.find("Subtitle") < 0:
		label.add_theme_font_size_override("font_size", _font_size(label, ShellDesignTokensScript.FONT_SCREEN_TITLE))
	elif label.name.find("SectionHeader") >= 0:
		label.add_theme_font_size_override("font_size", _font_size(label, ShellDesignTokensScript.FONT_SECTION))
	elif label.theme_type_variation in ["DimLabel", "SecondaryLabel"]:
		label.add_theme_font_size_override("font_size", _font_size(label, ShellDesignTokensScript.FONT_SUPPORTING))
	else:
		label.add_theme_font_size_override("font_size", _font_size(label, maxi(label.get_theme_font_size("font_size"), ShellDesignTokensScript.FONT_SUPPORTING)))
	if label.theme_type_variation == "KeycapLabel":
		label.add_theme_font_size_override("font_size", _font_size(label, ShellDesignTokensScript.FONT_CONTROL_HINT))
		var box := _keycap_box(style_manager)
		if label.has_meta("stacked_keycap"):
			box.content_margin_top = ShellDesignTokensScript.BORDER_STANDARD
			box.content_margin_bottom = ShellDesignTokensScript.BORDER_STANDARD
		label.add_theme_stylebox_override("normal", box)
	elif label.name.find("StatusBadge") >= 0:
		var badge_border := ShellStyleRolesScript.ACCENT_PRIMARY
		match label.theme_type_variation:
			"StatusErrorLabel":
				badge_border = ShellStyleRolesScript.STATE_ERROR
			"StatusPausedLabel":
				badge_border = ShellStyleRolesScript.STATE_PAUSED
			"StatusGameOverLabel":
				badge_border = ShellStyleRolesScript.STATE_GAME_OVER
		label.add_theme_stylebox_override("normal", _badge_box(style_manager, badge_border))


func _apply_button(button: Button, style_manager, margin_override: int = -1) -> void:
	button.add_theme_font_size_override("font_size", _font_size(button, ShellDesignTokensScript.FONT_BODY))
	if button is OptionButton and _is_shell_chrome(button):
		var popup := (button as OptionButton).get_popup()
		if popup.theme == null:
			popup.theme = Theme.new()
		popup.theme.set_font_size("font_size", "PopupMenu", _font_size(button, ShellDesignTokensScript.FONT_BODY))
	button.add_theme_color_override("font_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	button.add_theme_color_override("font_hover_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	button.add_theme_color_override("font_pressed_color", style_manager.get_color(_pressed_text_role(style_manager)))
	button.add_theme_color_override("font_disabled_color", style_manager.get_color(ShellStyleRolesScript.TEXT_MUTED))
	var margin := ShellDesignTokensScript.CHROME_CONTROL_PADDING if _is_shell_chrome(button) else ShellDesignTokensScript.CONTROL_PADDING
	if margin_override >= 0:
		margin = margin_override
	button.add_theme_stylebox_override("normal", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.GRID_MINOR, margin))
	button.add_theme_stylebox_override("hover", _button_box(style_manager, ShellStyleRolesScript.ACCENT_SOFT, ShellStyleRolesScript.ACCENT_FOCUS, margin))
	button.add_theme_stylebox_override("focus", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_FOCUS, margin, _focus_border_width(style_manager)))
	button.add_theme_stylebox_override("pressed", _button_box(style_manager, _pressed_fill_role(style_manager), ShellStyleRolesScript.ACCENT_PRIMARY, margin))
	button.add_theme_stylebox_override("disabled", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_PANEL, ShellStyleRolesScript.CONTROL_DISABLED, margin))


func _apply_action_button(button: Button, style_manager) -> void:
	button.add_theme_color_override("font_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	button.add_theme_color_override("font_hover_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	button.add_theme_color_override("font_pressed_color", style_manager.get_color(_pressed_text_role(style_manager)))
	button.add_theme_color_override("font_disabled_color", style_manager.get_color(ShellStyleRolesScript.TEXT_MUTED))
	button.add_theme_font_size_override("font_size", _font_size(button, ShellDesignTokensScript.FONT_BODY))
	var margin := ShellDesignTokensScript.CHROME_ACTION_PADDING if _is_shell_chrome(button) else ShellDesignTokensScript.CONTROL_PADDING + ShellDesignTokensScript.SPACE_1
	button.add_theme_stylebox_override("normal", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_PRIMARY, margin, 2))
	button.add_theme_stylebox_override("hover", _button_box(style_manager, ShellStyleRolesScript.ACCENT_SOFT, ShellStyleRolesScript.ACCENT_FOCUS, margin, 2))
	button.add_theme_stylebox_override("focus", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_FOCUS, margin, _focus_border_width(style_manager)))
	button.add_theme_stylebox_override("pressed", _button_box(style_manager, _pressed_fill_role(style_manager), ShellStyleRolesScript.ACCENT_PRIMARY, margin, 2))
	button.add_theme_stylebox_override("disabled", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_PANEL, ShellStyleRolesScript.CONTROL_DISABLED, margin, 2))


func _apply_error_button(button: Button, style_manager) -> void:
	_apply_button(button, style_manager)
	button.add_theme_color_override("font_color", style_manager.get_color(ShellStyleRolesScript.STATE_ERROR))
	button.add_theme_stylebox_override(
		"normal",
		_button_box(
			style_manager,
			ShellStyleRolesScript.BACKGROUND_ELEVATED,
			ShellStyleRolesScript.STATE_ERROR,
			ShellDesignTokensScript.CONTROL_PADDING,
			2
		)
	)


func _apply_checkbox(checkbox: CheckBox, style_manager) -> void:
	checkbox.add_theme_font_size_override("font_size", _font_size(checkbox, ShellDesignTokensScript.FONT_BODY))
	checkbox.add_theme_color_override("font_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	checkbox.add_theme_color_override("font_hover_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	checkbox.add_theme_color_override("font_pressed_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	checkbox.add_theme_color_override("font_disabled_color", style_manager.get_color(ShellStyleRolesScript.TEXT_MUTED))
	checkbox.add_theme_stylebox_override("normal", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_PANEL, ShellStyleRolesScript.GRID_MINOR))
	checkbox.add_theme_stylebox_override("hover", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_FOCUS))
	checkbox.add_theme_stylebox_override("focus", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_FOCUS, ShellDesignTokensScript.CONTROL_PADDING, _focus_border_width(style_manager)))
	checkbox.add_theme_stylebox_override("pressed", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_ELEVATED, ShellStyleRolesScript.ACCENT_PRIMARY))
	checkbox.add_theme_stylebox_override("disabled", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_PANEL, ShellStyleRolesScript.CONTROL_DISABLED))
	checkbox.add_theme_stylebox_override("unchecked", _checkbox_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, ShellStyleRolesScript.GRID_MINOR))
	checkbox.add_theme_stylebox_override("unchecked_hover", _checkbox_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, ShellStyleRolesScript.ACCENT_FOCUS))
	checkbox.add_theme_stylebox_override("checked", _checkbox_box(style_manager, ShellStyleRolesScript.CONTROL_SELECTED, ShellStyleRolesScript.ACCENT_FOCUS))
	checkbox.add_theme_stylebox_override("checked_hover", _checkbox_box(style_manager, ShellStyleRolesScript.CONTROL_SELECTED, ShellStyleRolesScript.ACCENT_FOCUS))


func _apply_slider(slider: HSlider, style_manager) -> void:
	slider.add_theme_color_override("guide_color", style_manager.get_color(ShellStyleRolesScript.GRID_MINOR))
	var track := StyleBoxFlat.new()
	track.bg_color = style_manager.get_color(ShellStyleRolesScript.BACKGROUND_BOARD)
	track.border_color = style_manager.get_color(ShellStyleRolesScript.GRID_MINOR)
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = style_manager.get_color(ShellStyleRolesScript.ACCENT_PRIMARY)
	fill.set_corner_radius_all(4)
	# Godot sizes both bars from the slider style's vertical margins.
	# In Game preferences the grabber area is the filled part of the track.
	if slider.get_meta("semantic_role", "") == "preference_slider":
		track.content_margin_top = ShellDesignTokensScript.SPACE_1
		track.content_margin_bottom = ShellDesignTokensScript.SPACE_1
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	else:
		slider.add_theme_stylebox_override("slider", fill)
		slider.add_theme_stylebox_override("grabber_area", track)
		slider.add_theme_stylebox_override("grabber_area_highlight", track)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = style_manager.get_color(ShellStyleRolesScript.ACCENT_FOCUS)
	grabber.border_color = style_manager.get_color(ShellStyleRolesScript.ACCENT_PRIMARY)
	grabber.set_border_width_all(1)
	grabber.set_corner_radius_all(6)
	slider.add_theme_stylebox_override("grabber", grabber)
	slider.add_theme_stylebox_override("grabber_highlight", grabber)


func _apply_line_edit(line_edit: LineEdit, style_manager) -> void:
	line_edit.add_theme_font_size_override("font_size", _font_size(line_edit, ShellDesignTokensScript.FONT_BODY))
	line_edit.add_theme_color_override("font_color", style_manager.get_color(ShellStyleRolesScript.TEXT_PRIMARY))
	line_edit.add_theme_color_override("font_placeholder_color", style_manager.get_color(ShellStyleRolesScript.TEXT_MUTED))
	line_edit.add_theme_color_override("caret_color", style_manager.get_color(ShellStyleRolesScript.ACCENT_FOCUS))
	line_edit.add_theme_stylebox_override("normal", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, ShellStyleRolesScript.GRID_MINOR))
	line_edit.add_theme_stylebox_override("focus", _button_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, ShellStyleRolesScript.ACCENT_FOCUS, 8, _focus_border_width(style_manager)))


func _font_size(control: Control, readable_size: int) -> int:
	# The session header and preference editors opt into compact chrome. Other
	# menus, help pages and passive guidance keep their independent readable scale.
	var ancestor: Node = control
	while ancestor != null:
		if bool(ancestor.get_meta("readable_guidance", false)):
			return readable_size
		if bool(ancestor.get_meta("shell_chrome", false)):
			if control is Label:
				return ShellDesignTokensScript.FONT_CHROME_TITLE if control.name.ends_with("Title") else ShellDesignTokensScript.FONT_CHROME_SUPPORTING
			if readable_size == ShellDesignTokensScript.FONT_BODY:
				return ShellDesignTokensScript.FONT_CHROME_BODY
			return ShellDesignTokensScript.FONT_CHROME_SUPPORTING
		ancestor = ancestor.get_parent()
	return readable_size


func _flat_box(style_manager, background_role: String, border_role: String, radius: int = ShellDesignTokensScript.RADIUS_PANEL, content_margin: int = ShellDesignTokensScript.CONTROL_PADDING, border_width: int = ShellDesignTokensScript.BORDER_STANDARD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = style_manager.get_color(background_role)
	style.border_color = _border_color(style_manager, border_role)
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(_radius(style_manager, radius))
	style.set_content_margin_all(content_margin)
	return style


# Concept A's selected item: a dark amber fill behind an amber border with
# light text. Other themes keep the bright amber fill with inverse text.
func _pressed_fill_role(style_manager) -> String:
	return ShellStyleRolesScript.ACCENT_SOFT if _uses_luminous_skin(style_manager) else ShellStyleRolesScript.ACCENT_PRIMARY


func _pressed_text_role(style_manager) -> String:
	return ShellStyleRolesScript.TEXT_PRIMARY if _uses_luminous_skin(style_manager) else ShellStyleRolesScript.TEXT_INVERSE


func _uses_luminous_skin(style_manager) -> bool:
	return style_manager.get_theme_id() == "luminous" and not style_manager.is_high_contrast_enabled()


# Luminous rounds corners up one step. Content margins are set separately, so
# this never moves a control.
func _radius(style_manager, radius: int) -> int:
	if not _uses_luminous_skin(style_manager):
		return radius
	match radius:
		ShellDesignTokensScript.RADIUS_KEYCAP:
			return GraphicalLanguageConfigScript.integer("luminous.shell.radius.keycap")
		ShellDesignTokensScript.RADIUS_CONTROL:
			return GraphicalLanguageConfigScript.integer("luminous.shell.radius.control")
		ShellDesignTokensScript.RADIUS_PANEL:
			return GraphicalLanguageConfigScript.integer("luminous.shell.radius.panel")
		ShellDesignTokensScript.RADIUS_EMPHASIS:
			return GraphicalLanguageConfigScript.integer("luminous.shell.radius.emphasis")
	return radius


# The colour a border role resolves to on panels and controls.
func border_color_for_role(style_manager, border_role: String) -> Color:
	return _border_color(style_manager, border_role)


# The grid roles also colour the board's glass edges, which Luminous makes
# bright. Panels and controls take a soft border one step above their surface
# instead, as in the concepts; accent, focus and state borders are unchanged.
func _border_color(style_manager, border_role: String) -> Color:
	if _uses_luminous_skin(style_manager) and border_role in [ShellStyleRolesScript.GRID_MINOR, ShellStyleRolesScript.GRID_MAJOR]:
		return style_manager.get_color(ShellStyleRolesScript.BACKGROUND_ELEVATED).lightened(GraphicalLanguageConfigScript.number("luminous.shell.border_lift"))
	return style_manager.get_color(border_role)


func _button_box(style_manager, background_role: String, border_role: String, content_margin: int = ShellDesignTokensScript.CONTROL_PADDING, border_width: int = ShellDesignTokensScript.BORDER_STANDARD) -> StyleBoxFlat:
	return _flat_box(style_manager, background_role, border_role, ShellDesignTokensScript.RADIUS_CONTROL, content_margin, border_width)


func _keycap_box(style_manager) -> StyleBoxFlat:
	return _flat_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, ShellStyleRolesScript.HINT_KEYCAP_BORDER, ShellDesignTokensScript.RADIUS_KEYCAP, ShellDesignTokensScript.SPACE_1)


func _badge_box(style_manager, border_role: String) -> StyleBoxFlat:
	return _flat_box(style_manager, ShellStyleRolesScript.BACKGROUND_BOARD, border_role, ShellDesignTokensScript.RADIUS_CONTROL, 5)


func _panel_box(style_manager, background_role: String, border_role: String, content_margin: int) -> StyleBoxFlat:
	return _flat_box(style_manager, background_role, border_role, ShellDesignTokensScript.RADIUS_PANEL, content_margin)


func _checkbox_box(style_manager, background_role: String, border_role: String) -> StyleBoxFlat:
	return _flat_box(style_manager, background_role, border_role, ShellDesignTokensScript.RADIUS_CONTROL, ShellDesignTokensScript.SPACE_1)


func _is_inspector_panel(panel: Control) -> bool:
	return panel.name.find("Inspector") >= 0 or panel.name.find("Settings") >= 0 or panel.name.find("Diagnostics") >= 0 or panel.name.find("Event") >= 0


func _is_elevated_panel(panel: Control) -> bool:
	return [
		"TopStatusPanel",
		"TopReplaySummaryPanel",
		"AuthorityPanel",
		"BottomReplayControls",
	].has(panel.name)


func _focus_border_width(style_manager) -> int:
	return ShellDesignTokensScript.BORDER_FOCUS_HIGH_CONTRAST if style_manager.is_high_contrast_enabled() else ShellDesignTokensScript.BORDER_FOCUS


func _is_shell_chrome(control: Control) -> bool:
	var ancestor: Node = control
	while ancestor != null:
		if bool(ancestor.get_meta("shell_chrome", false)):
			return true
		ancestor = ancestor.get_parent()
	return false
