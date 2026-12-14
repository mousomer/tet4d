extends Control

# A sibling of the shell surface. Floating tools never participate in cockpit
# sizing. A dock reserves only its column, and yields on narrow screens.
const ResponsivePanelPolicy = preload("res://scripts/ui/responsive_panel_policy.gd")
const Tokens = preload("res://scripts/ui/style/shell_design_tokens.gd")
const PanelSession = preload("res://scripts/ui/designer_panel_session.gd")

signal layout_requested
signal reservation_changed(width: float)
signal arrange_requested(enabled: bool)

var session := PanelSession.new()
var toolbar := HFlowContainer.new()
var dock: Button
var arrange: Button
var preview: Button
var editor
var laboratory
var dock_requested := false
var reserved_width := 0.0
var previewing := false
var _resume_state := "hidden"
var _live := false
var _title: Label
var _dragging := false
var _grab_offset := Vector2.ZERO
var _floating_position := Vector2.INF


func _init() -> void:
	name = "DesignerPanelHost"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50
	add_child(session)
	toolbar.set_meta("shell_chrome", true)
	add_child(toolbar)
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar.hide()


func install(panel, launcher: Button, comparison: Button) -> void:
	editor = panel
	add_child(editor)
	_title = editor.find_child("DesignerTitle", true, false)
	_title.mouse_filter = Control.MOUSE_FILTER_STOP
	_title.gui_input.connect(_drag_editor)
	toolbar.add_child(launcher)
	toolbar.add_child(comparison)
	dock = Button.new()
	arrange = Button.new()
	preview = Button.new()
	for button in [dock, arrange, preview]:
		button.focus_mode = Control.FOCUS_NONE
		toolbar.add_child(button)
	dock.text = "Dock"
	dock.pressed.connect(func() -> void:
		dock_requested = not dock_requested
		queue_layout()
	)
	arrange.text = "Arrange"
	arrange.pressed.connect(func() -> void: arrange_requested.emit(not session.active()))
	preview.text = "Play · F8"
	preview.tooltip_text = "Hide all tools. Press F8 to restore them."
	preview.pressed.connect(toggle_preview)
	editor.state_changed.connect(func(_state: String) -> void: queue_layout())
	toolbar.minimum_size_changed.connect(queue_layout)


func _drag_editor(event: InputEvent) -> void:
	if reserved_width > 0.0 or not event is InputEventMouse:
		return
	var pointer := get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouse).global_position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_grab_offset = pointer - toolbar.position
	elif event is InputEventMouseMotion and _dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_floating_position = pointer - _grab_offset
		queue_layout()


func install_laboratory(panel) -> void:
	laboratory = panel
	add_child(panel)
	panel.visibility_changed.connect(queue_layout)


func queue_layout() -> void:
	if is_inside_tree():
		layout_requested.emit.call_deferred()


func _input(event: InputEvent) -> void:
	if _live and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		toggle_preview()
		get_viewport().set_input_as_handled()


func toggle_preview() -> void:
	if not _live:
		return
	previewing = not previewing
	if previewing:
		_resume_state = editor.state()
		editor.hide_preserving_preview()
		toolbar.hide()
		_reserve(0.0)
	elif _resume_state != editor.STATE_HIDDEN:
		editor.expand_to_full()
		if _resume_state == editor.STATE_COMPACT:
			editor.collapse_to_compact()
	queue_layout()


func _reserve(width: float) -> void:
	if width != reserved_width:
		reserved_width = width
		reservation_changed.emit(width)


func contains_point(point: Vector2) -> bool:
	if editor != null and editor.contains_global_point(point):
		return true
	for button in toolbar.get_children():
		if button.is_visible_in_tree() and button.get_global_rect().has_point(point):
			return true
	return false


func layout(usable: Rect2, board: Rect2, live: bool, minimum_width: float) -> void:
	if editor == null:
		return
	var lab_open: bool = laboratory != null and laboratory.visible
	_live = live and not lab_open
	if not _live:
		previewing = false
	toolbar.visible = _live and not previewing
	if lab_open:
		var lab_rect := ResponsivePanelPolicy.fit_rect(Rect2(usable.position, Vector2(Tokens.LABORATORY_PREFERRED_WIDTH, usable.size.y)), usable)
		laboratory.position = lab_rect.position
		laboratory.size = lab_rect.size
	if not toolbar.visible:
		_reserve(0.0)
		return
	var full: bool = editor.full_editor_visible()
	var width := minf(usable.size.x, maxf(Tokens.DESIGNER_PREFERRED_WIDTH, editor.get_combined_minimum_size().x))
	var gap := float(Tokens.SPACE_2)
	var can_dock := usable.size.x - width - gap >= minimum_width
	var docked := dock_requested and full and can_dock
	dock.visible = full
	dock.disabled = not can_dock and not dock_requested
	dock.text = "Float" if dock_requested else "Dock"
	arrange.visible = full
	arrange.text = "Done" if session.active() else "Arrange"
	_reserve(width + gap if docked else 0.0)
	_title.mouse_default_cursor_shape = Control.CURSOR_ARROW if docked else Control.CURSOR_MOVE
	_title.tooltip_text = "" if docked else "Drag to move the editor"
	toolbar.size = Vector2(width, toolbar.get_combined_minimum_size().y)
	var origin := board.position + Vector2(gap, gap)
	if _floating_position.is_finite() and editor.visible:
		origin = _floating_position
	var x := usable.end.x - width if docked else clampf(origin.x, usable.position.x, usable.end.x - width)
	var min_height: float = editor.get_combined_minimum_size().y if editor.visible else 0.0
	var last_top := maxf(usable.position.y, usable.end.y - toolbar.size.y - gap - min_height)
	toolbar.position = Vector2(x, usable.position.y if docked else clampf(origin.y, usable.position.y, last_top))
	if not editor.visible:
		return
	var y := toolbar.position.y + toolbar.size.y + gap
	var height := maxf(0.0, usable.end.y - y)
	if not full:
		height = minf(height, editor.get_combined_minimum_size().y)
	editor.position = Vector2(x, y)
	editor.size = Vector2(width, height)
