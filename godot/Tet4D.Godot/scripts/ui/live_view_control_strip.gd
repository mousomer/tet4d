extends PanelContainer

class_name LiveViewControlStrip

signal requested(action: String)
# The game's View disclosure lives in this panel's own header, so the button
# always sits beside the controls it shows and hides.
signal expanded_changed(expanded: bool)

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const PassiveControlComponentsScript = preload("res://scripts/ui/passive_control_components.gd")
const ShellDesignTokensScript = preload("res://scripts/ui/style/shell_design_tokens.gd")
const ControlLegendGlyphScript = preload("res://scripts/ui/control_legend_glyph.gd")
const LivePieceControlStripScript = preload("res://scripts/ui/live_piece_control_strip.gd")

const LAYOUT_GRID := "grid"
# The Live 4D deck shows only what play needs: view turns, drawn with the same
# plane glyphs as piece rotation, and look. Zoom, Fit and pointer gestures stay
# in the full help and the header.
const LAYOUT_WIDE := "wide"
const WIDE_ROLES := ["view_exact", "view_orient"]

var _practice := false
var _mode := "live_4d"
var _density := "normal"
var _groups: Array = []
var _groups_box: GridContainer
var _signature := ""
var _source := "LiveInputContract"
var _layout := LAYOUT_GRID
var _glyphs: Array = []
var _screen_directions := {}
var _wide_box: VBoxContainer
var _title: Label
var _toggle: Button
var _collapsible := false
var _expanded := true
var _fit_to_content := false


func _init() -> void:
	name = "LiveViewControlStrip"
	theme_type_variation = "ViewportFrame"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_meta("semantic_role", "passive_view_guidance")
	var scroll := ScrollContainer.new()
	scroll.name = "ViewHelpScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, ShellDesignTokensScript.SPACE_1)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 3)
	margin.add_child(content)
	_toggle = Button.new()
	_toggle.name = "ViewControlToggle"
	_toggle.toggle_mode = true
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.tooltip_text = "Show or hide the camera view controls"
	# A panel disclosure, not a keycap: the help rows stay passive labels.
	_toggle.set_meta("semantic_role", "view_disclosure")
	_toggle.visible = false
	_toggle.toggled.connect(func(pressed: bool) -> void:
		set_expanded(pressed)
		expanded_changed.emit(pressed)
	)
	content.add_child(_toggle)
	var title := Label.new()
	_title = title
	title.name = "ViewControlTitle"
	title.text = "VIEW"
	title.theme_type_variation = "AccentLabel"
	title.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_SECTION)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title)
	_groups_box = GridContainer.new()
	_groups_box.name = "ViewControlGroups"
	_groups_box.columns = 2
	_groups_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_groups_box.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_2)
	_groups_box.add_theme_constant_override("v_separation", 3)
	content.add_child(_groups_box)
	# Stacked: in Live 4D this module lives in the narrow side column.
	_wide_box = VBoxContainer.new()
	_wide_box.name = "ViewControlWideGroups"
	_wide_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wide_box.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_2)
	_wide_box.visible = false
	content.add_child(_wide_box)


func configure(basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}, density: String = "normal", mode: String = "live_4d", authority = LiveInputContractScript, layout: String = LAYOUT_GRID, practice: bool = false) -> bool:
	var groups: Array = authority.practice_view_control_groups(mode) if practice else authority.view_control_groups(mode, basis_snapshot, control_frame)
	if layout == LAYOUT_WIDE:
		groups = groups.filter(func(group): return str(group.get("cockpit_role", "")) in WIDE_ROLES)
	var source := "LiveInputContract" if authority == LiveInputContractScript else "injected_fixture"
	# Provenance is part of the cached identity: an injected fixture that happens
	# to yield identical groups must not keep reporting contract provenance.
	var next_signature := JSON.stringify([mode, density, source, layout, practice, groups])
	if next_signature == _signature:
		return false
	_layout = LAYOUT_WIDE if layout == LAYOUT_WIDE else LAYOUT_GRID
	_practice = practice
	set_meta("semantic_role", "interactive_view_guidance" if practice else "passive_view_guidance")
	_mode = mode
	_density = density
	_groups = groups.duplicate(true)
	_source = source
	_signature = next_signature
	_rebuild()
	return true


# Collapsible panels show the View toggle as their header; others keep the
# plain title and always show their controls (the Designer's authoring deck).
func set_collapsible(enabled: bool) -> void:
	if enabled == _collapsible:
		return
	_collapsible = enabled
	_apply_disclosure()


func set_expanded(expanded: bool) -> void:
	_expanded = expanded
	_toggle.set_pressed_no_signal(expanded)
	_apply_disclosure()


func is_collapsible() -> bool:
	return _collapsible


func is_expanded() -> bool:
	return _expanded


func _apply_disclosure() -> void:
	var shown := not _collapsible or _expanded
	_toggle.visible = _collapsible
	_toggle.text = "View ▾" if _expanded else "View ▸"
	# TURN VIEW and LOOK already name themselves; the module title would only
	# cost the 4D side column a row. The toggle replaces it when collapsible.
	_title.visible = _layout == LAYOUT_GRID and not _collapsible
	_groups_box.visible = _layout == LAYOUT_GRID and shown
	_wide_box.visible = _layout == LAYOUT_WIDE and shown
	_apply_scroll_mode()


func set_detached_layout(enabled: bool) -> void:
	_groups_box.columns = 1 if enabled else 2


func set_fit_to_content(enabled: bool) -> void:
	_fit_to_content = enabled
	_apply_scroll_mode()


# The inner scroll must report the module's true height whenever something
# outside it fits or scrolls the whole panel: the practice rail, the wide 4D
# layout, and the game's collapsible panel, whose header must never be
# scrolled or clipped away.
func _apply_scroll_mode() -> void:
	var scroll := get_node("ViewHelpScroll") as ScrollContainer
	var report_full_height := _fit_to_content or _layout == LAYOUT_WIDE or _collapsible
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if report_full_height else ScrollContainer.SCROLL_MODE_AUTO


func deterministic_snapshot() -> Dictionary:
	var rows: Array = []
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		for item in group.get("items", []):
			rows.append(_semantic_row(role, item))
	return {
		"source": _source,
		"practice": _practice,
		"mode": _mode,
		"density": _density,
		"roles": _groups.map(func(group): return str(group.get("cockpit_role", ""))),
		"groups": _groups.duplicate(true),
		"rows": rows,
		"row_ids": rows.map(func(row: Dictionary): return "%s:%s" % [row.get("role"), row.get("operation")]),
		"rect": get_global_rect(),
		"visible": visible,
		"layout": _layout,
		"collapsible": _collapsible,
		"expanded": _expanded,
		"plane_glyphs": _glyphs.map(func(glyph): return (glyph as ControlLegendGlyph).plane_axes),
	}


func flash_plane(plane: String) -> bool:
	return ControlLegendGlyphScript.flash_matching(_glyphs, plane)


func set_screen_directions(directions: Dictionary) -> void:
	_screen_directions = directions.duplicate()
	for glyph in _glyphs:
		(glyph as ControlLegendGlyph).set_directions(_screen_directions)


func _rebuild() -> void:
	for box in [_groups_box, _wide_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_glyphs.clear()
	_apply_disclosure()
	if _practice:
		_rebuild_practice()
		return
	if _layout == LAYOUT_WIDE:
		_rebuild_wide()
		return
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		var section := PassiveControlComponentsScript.section(_section_title(role), role, _density)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Two readable columns leave room for PIECE STATE at standard widths.
		section.custom_minimum_size.x = 205.0
		for item in group.get("items", []):
			var semantic := _semantic_row(role, item)
			section.add_child(PassiveControlComponentsScript.row(
				str(semantic["operation"]),
				str(semantic["binding"]),
				role,
				_density,
				role == "view_pointer"
			))
		_groups_box.add_child(section)


func _rebuild_practice() -> void:
	for group in _groups:
		var role := str(group.cockpit_role)
		var section := PassiveControlComponentsScript.section("ROTATE VIEW · − / +" if role == "view_exact" else _section_title(role), role, _density)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for item in group.items:
			var metadata := _item_metadata(item)
			if role == "view_pointer":
				section.add_child(PassiveControlComponentsScript.row(str(item[1]), str(item[0]), role, _density, true))
				continue
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var operation := Label.new()
			operation.text = str(metadata.operation)
			operation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(operation)
			if metadata.has("negative_command"):
				for sign_name in ["negative", "positive"]:
					_action_button(row, str(metadata[sign_name + "_binding"]), str(metadata[sign_name + "_command"]), str(metadata[sign_name + "_action"]), str(metadata.operation))
			else:
				_action_button(row, str(item[0]), str(metadata.command), str(metadata.action), str(metadata.operation))
			section.add_child(row)
		_groups_box.add_child(section)


func _action_button(parent: Node, binding: String, command: String, action: String, operation: String) -> void:
	var button := Button.new()
	button.text = binding.replace("Shift+", "⇧").replace("Alt+", "⌥")
	var description := operation
	if command.begins_with("basis_"):
		description = "Rotate view %s %s90°" % [operation, "−" if command.ends_with("neg") else "+"]
	elif command.begins_with("look_"):
		var direction := command.get_slice("_", 2)
		description += " " + direction
		button.text += " " + str({"left": "←", "right": "→", "up": "↑", "down": "↓"}.get(direction, ""))
	button.tooltip_text = "%s · %s" % [description, binding]
	button.clip_text = true
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.set_meta("practice_action", command)
	button.set_meta("binding_action", action)
	button.pressed.connect(func() -> void: requested.emit(command))
	parent.add_child(button)


func _rebuild_wide() -> void:
	var key_column := 2.0 * (float(ShellDesignTokensScript.FONT_CONTROL_HINT) * 1.4 + 4.0)
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		var section := PassiveControlComponentsScript.section({"view_exact": "TURN VIEW", "view_orient": "LOOK"}.get(role, role.to_upper()), role, _density)
		# Look pairs stack inside the bounded side column; labels wrap at
		# its width while the module remains vertically scrollable.
		var row_parent: Container = section
		if role == "view_orient":
			row_parent = VBoxContainer.new()
			row_parent.name = "LookRow"
			row_parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_parent.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_3)
			section.add_child(row_parent)
		for item in group.get("items", []):
			var semantic := _semantic_row(role, item)
			var plane := str(semantic["operation"])
			var exact := role == "view_exact"
			var operation := str(LivePieceControlStripScript.ROTATION_WORDS.get(plane, plane)) if exact else plane
			var row := PassiveControlComponentsScript.key_first_row(operation, str(semantic["binding"]), role, key_column if exact else 0.0)
			(row.get_node("LegendOperation") as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			(row.get_node("LegendOperation") as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if exact:
				var glyph := ControlLegendGlyphScript.plane(Array(plane.to_lower().split("")), row.get_node("LegendKeys").get_child(0) as Label)
				glyph.name = "LegendPlaneGlyph__%s" % plane
				glyph.set_directions(_screen_directions)
				row.add_child(glyph)
				row.move_child(glyph, 1)
				_glyphs.append(glyph)
			row_parent.add_child(row)
		_wide_box.add_child(section)


func _section_title(role: String) -> String:
	return str({
		"view_exact": "EXACT ROTATE VIEW",
		"view_orient": "LOOK",
		"view_framing": "FRAMING",
		"view_pointer": "POINTER",
		"view_slice": "SLICE",
	}.get(role, role.to_upper()))


func _semantic_row(role: String, item: Array) -> Dictionary:
	var metadata := _item_metadata(item)
	return {
		"role": role,
		"operation": str(metadata.get("operation", _operation_label(item))),
		"binding": str(item[0]),
		"source_label": str(item[1]),
		"semantic": metadata,
	}


func _operation_label(item: Array) -> String:
	var label := str(item[1])
	for suffix in [" - / + (re-slice)", " - / +", " up / down", " left / right", " out / in", " (framing only)"]:
		if label.ends_with(suffix):
			return label.trim_suffix(suffix)
	return label


func _item_metadata(item: Array) -> Dictionary:
	if item.size() < 3 or not (item[2] is Dictionary):
		return {}
	return item[2].duplicate(true)
