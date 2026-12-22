extends Container

class_name LiveViewControlStrip

# The VIEW panel: one clickable control per VIEW operation, in the same rows
# and order in every mode, Play and Explore. Which operations apply, their
# commands and their keys come from LiveInputContract's VIEW action table;
# this script only arranges them. A press emits the operation's command, the
# same command its key runs.
signal requested(command: String)
# The game's View disclosure lives in this panel's own header, so the button
# always sits beside the controls it shows and hides.
signal expanded_changed(expanded: bool)

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const ShellDesignTokensScript = preload("res://scripts/ui/style/shell_design_tokens.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")

# Rows top to bottom and the table operations each shows, left to right. The
# first row is untitled: Reset and Fit name themselves.
const PANEL_ROWS := [
	{"id": "frame", "title": "", "operations": ["Reset", "Fit", "Zoom"]},
	{"id": "look", "title": "Look", "operations": ["Yaw", "Pitch"]},
	{"id": "planes", "title": "4D", "operations": []},
	{"id": "slice", "title": "Slice", "operations": ["Slice"]},
]
# Exact view turns: turns within the slice on the left, turns that re-slice
# (through W) on the right. A plane a mode does not offer leaves its cell
# empty, so the planes both modes share keep their place.
const PLANE_GRID := [["XZ", "XW"], ["YZ", "ZW"], ["XY", "YW"]]
# Commands drawn as a direction instead of a word.
const COMMAND_GLYPHS := {
	"zoom_out": "−", "zoom_in": "+",
	"look_yaw_left": "←", "look_yaw_right": "→", "look_pitch_up": "↑", "look_pitch_down": "↓",
	"slice_neg": "‹", "slice_pos": "›",
}
# Zoom keys are the familiar - and =; showing them beside − and + only adds noise.
const UNLABELLED_KEYS := ["zoom_out", "zoom_in"]

var _practice := false
var _mode := "live_4d"
var _source := "LiveInputContract"
var _signature := ""
var _rows: Array = []
var _pointer: Array = []
var _frame: PanelContainer
var _content: VBoxContainer
var _title: Label
var _toggle: Button
var _body: VBoxContainer
var _plane_labels := {}
var _collapsible := false
var _expanded := true
# Collapsed, the panel still reports its open size and draws only its header
# at the top of it, so opening or closing VIEW never moves or rescales what
# sits above it (NEXT, HOLD, the stats): the stable cockpit.
var keep_open_size := false: set = set_keep_open_size


func _init() -> void:
	name = "LiveViewControlStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("semantic_role", "interactive_view_guidance")
	# Cockpit controls, sized like the navigation bar and footer buttons.
	set_meta("shell_chrome", true)
	_frame = PanelContainer.new()
	_frame.name = "ViewControlFrame"
	_frame.theme_type_variation = "ViewportFrame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, ShellDesignTokensScript.SPACE_1)
	_frame.add_child(margin)
	_content = VBoxContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	margin.add_child(_content)
	_toggle = Button.new()
	_toggle.name = "ViewControlToggle"
	_toggle.toggle_mode = true
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.set_meta("semantic_role", "view_disclosure")
	_toggle.visible = false
	_toggle.toggled.connect(func(pressed: bool) -> void:
		set_expanded(pressed)
		expanded_changed.emit(pressed)
	)
	_content.add_child(_toggle)
	_title = Label.new()
	_title.name = "ViewControlTitle"
	_title.text = "VIEW"
	_title.theme_type_variation = "AccentLabel"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_title)
	_body = VBoxContainer.new()
	_body.name = "ViewControlRows"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	_content.add_child(_body)


# practice selects the Explorer context; otherwise the Play bindings apply.
# authority stands in for LiveInputContract in tests.
func configure(mode: String, practice: bool = false, authority = LiveInputContractScript) -> bool:
	var context := "explore" if practice else "live"
	var dimension := int(mode.trim_prefix("live_").trim_suffix("d"))
	var source := "LiveInputContract" if authority == LiveInputContractScript else "injected_fixture"
	var rows: Array = []
	for row in authority.view_actions(context, dimension):
		var bindings: Array = (row.actions as Array).map(func(action): return str(authority.display_key(action)))
		rows.append({"operation": str(row.operation), "role": str(row.role), "commands": row.commands, "actions": row.actions, "bindings": bindings})
	# Provenance is part of the cached identity: an injected fixture that happens
	# to yield identical rows must not keep reporting contract provenance.
	var pointer: Array = authority.pointer_items(context, dimension)
	var next_signature := JSON.stringify([mode, practice, source, rows, pointer])
	if next_signature == _signature:
		return false
	_mode = mode
	_practice = practice
	_source = source
	_rows = rows
	_pointer = pointer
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
	_toggle.visible = _collapsible
	_toggle.text = "View ▾" if _expanded else "View ▸"
	_title.visible = not _collapsible
	_body.visible = not _collapsible or _expanded
	# A hidden body's size changes reach no container: re-report on every
	# disclosure pass, which the owner runs after styling the panel.
	update_minimum_size()
	_resort_host.call_deferred()


# A host can sort this panel to a transient minimum (rebuilt rows before
# styling). When the minimum settles back to its last reported value Godot
# emits no change, so the host would keep the stale size: sort it again.
func _resort_host() -> void:
	var host := get_parent() as Container
	if host != null and size.y > get_combined_minimum_size().y + 0.5:
		host.queue_sort()


func set_keep_open_size(enabled: bool) -> void:
	keep_open_size = enabled
	update_minimum_size()


func _get_minimum_size() -> Vector2:
	var shown := _frame.get_combined_minimum_size()
	if _body.visible or not keep_open_size:
		return shown
	var chrome := shown.x - _content.get_combined_minimum_size().x
	var body := _body.get_combined_minimum_size()
	return Vector2(maxf(shown.x, body.x + chrome), shown.y + body.y + _content.get_theme_constant("separation"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(_frame, Rect2(Vector2.ZERO, Vector2(size.x, _frame.get_combined_minimum_size().y)))


# Every control the panel shows, in reading order, with the command it runs.
func controls() -> Array:
	return _body.find_children("ViewCommand__*", "Button", true, false)


func deterministic_snapshot() -> Dictionary:
	var rows: Array = []
	var roles: Array = []
	var row_ids: Array = []
	for row in _rows:
		for index in row.commands.size():
			rows.append({"role": row.role, "operation": row.operation, "command": row.commands[index], "action": row.actions[index], "binding": row.bindings[index]})
		if not roles.has(row.role):
			roles.append(row.role)
		row_ids.append("%s:%s" % [row.role, row.operation])
	return {
		"source": _source,
		"context": "explore" if _practice else "live",
		"practice": _practice,
		"mode": _mode,
		"roles": roles,
		"pointer": _pointer.map(func(item: Array): return str(item[2].get("operation", ""))),
		"rows": rows,
		"row_ids": row_ids,
		"buttons": controls().map(func(button: Button): return {"command": button.get_meta("view_command"), "action": button.get_meta("binding_action"), "text": button.text, "visible": button.is_visible_in_tree()}),
		"rect": _frame.get_global_rect(),
		"visible": visible,
		"collapsible": _collapsible,
		"expanded": _expanded,
	}


# A brief tint on the plane a view turn just used, as the piece legend does.
func flash_plane(plane: String) -> bool:
	var label := _plane_labels.get(plane) as Label
	if label == null or not label.is_inside_tree():
		return false
	var row := label.get_parent() as CanvasItem
	row.set_meta("legend_flash_count", int(row.get_meta("legend_flash_count", 0)) + 1)
	var flash := "cockpit.legend_flash."
	row.modulate = Color(GraphicalLanguageConfigScript.number(flash + "tint_r"), GraphicalLanguageConfigScript.number(flash + "tint_g"), GraphicalLanguageConfigScript.number(flash + "tint_b"))
	row.create_tween().tween_property(row, "modulate", Color.WHITE, GraphicalLanguageConfigScript.number(flash + "seconds"))
	return true


func _rebuild() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_plane_labels.clear()
	var by_operation := {}
	for row in _rows:
		by_operation[row.operation] = row
	var titled := GridContainer.new()
	titled.name = "ViewTitledRows"
	titled.columns = 2
	titled.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titled.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_2)
	titled.add_theme_constant_override("v_separation", ShellDesignTokensScript.SPACE_1)
	for panel_row in PANEL_ROWS:
		var content := _plane_grid(by_operation) if panel_row.id == "planes" else _button_row(panel_row.operations, by_operation)
		if content == null:
			continue
		content.name = "ViewRow__%s" % panel_row.id
		if str(panel_row.title).is_empty():
			_body.add_child(content)
			continue
		var title := Label.new()
		title.name = "ViewRowTitle__%s" % panel_row.id
		title.text = str(panel_row.title)
		title.theme_type_variation = "SecondaryLabel"
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		titled.add_child(title)
		titled.add_child(content)
	if titled.get_child_count() > 0:
		_body.add_child(titled)
	else:
		titled.free()
	# Mouse gestures: listed under the controls in Explore, whose panel has
	# the room; in Play they are in the header's tooltip and in Help.
	var gestures: Array = _pointer.map(func(item: Array): return "%s: %s" % [item[0], item[1]])
	_toggle.tooltip_text = "\n".join(["Show or hide the camera view controls"] + gestures)
	if _practice:
		for gesture in gestures:
			var hint := Label.new()
			hint.name = "ViewPointerHint"
			hint.text = gesture
			hint.theme_type_variation = "DimLabel"
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(hint)
	_apply_disclosure()


func _button_row(operations: Array, by_operation: Dictionary) -> Control:
	var box := HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	for operation in operations:
		if by_operation.has(operation):
			_add_buttons(box, by_operation[operation])
	if box.get_child_count() == 0:
		box.free()
		return null
	return box


func _plane_grid(by_operation: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = PLANE_GRID[0].size()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_2)
	grid.add_theme_constant_override("v_separation", ShellDesignTokensScript.SPACE_1)
	for planes in PLANE_GRID:
		if not planes.any(func(plane): return by_operation.has(plane)):
			continue
		for plane in planes:
			var cell := HBoxContainer.new()
			cell.name = "ViewPlane__%s" % plane
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
			grid.add_child(cell)
			if not by_operation.has(plane):
				continue
			var label := Label.new()
			label.name = "ViewPlaneName__%s" % plane
			label.text = plane
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			# Turns through W re-slice the board: they carry the W-layer colour.
			if plane.contains("W"):
				label.theme_type_variation = "WLayerLabel"
			cell.add_child(label)
			_plane_labels[plane] = label
			_add_buttons(cell, by_operation[plane])
	if grid.get_child_count() == 0:
		grid.free()
		return null
	return grid


func _add_buttons(parent: Container, row: Dictionary) -> void:
	for index in row.commands.size():
		var command := str(row.commands[index])
		var binding := str(row.bindings[index])
		var key := binding.replace("Shift+", "⇧").replace("Alt+", "⌥")
		var parts: Array = []
		if row.role == "view_framing" and not COMMAND_GLYPHS.has(command):
			parts.append(str(row.operation))
		if COMMAND_GLYPHS.has(command):
			parts.append(COMMAND_GLYPHS[command])
		if not command in UNLABELLED_KEYS:
			parts.append(key)
		var button := Button.new()
		button.name = "ViewCommand__%s" % command
		button.text = " ".join(parts)
		button.tooltip_text = "%s · %s" % [_describe(row, index), binding]
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.set_meta("view_command", command)
		button.set_meta("binding_action", str(row.actions[index]))
		button.pressed.connect(func() -> void: requested.emit(command))
		parent.add_child(button)


func _describe(row: Dictionary, index: int) -> String:
	var command := str(row.commands[index])
	match str(row.role):
		"view_exact":
			return "Rotate view %s %s90°%s" % [row.operation, "−" if index == 0 else "+", " (re-slice)" if str(row.operation).contains("W") else ""]
		"view_orient":
			return "%s %s" % [row.operation, command.get_slice("_", 2)]
		"view_slice":
			return "Previous W slice" if index == 0 else "Next W slice"
	return {"zoom_out": "Zoom out", "zoom_in": "Zoom in"}.get(command, "%s view" % row.operation)
