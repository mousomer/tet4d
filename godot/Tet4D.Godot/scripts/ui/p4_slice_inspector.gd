extends Control

const View4D = TraceCoordinateMapper.View4D
const TAG_SIZE := 15
const TAG_OFFSET := Vector2(8, -8)

signal view_changed(view: int)

var renderer: TraceSceneRenderer
var camera: Camera3D
var surface: Control
var _view_picker: OptionButton
var _slice_picker: OptionButton
var _readout: RichTextLabel
var _details: PanelContainer
var _controls: VBoxContainer
var _slice_labels := PackedStringArray()
var _tags: Array[Dictionary] = []
var _marker := Vector2.INF
var _last_probe := Vector2.INF
var _cursor_coordinate: Array = []
var _cursor_role := ""


func attach(to_surface: Control, to_renderer: TraceSceneRenderer, to_camera: Camera3D) -> void:
	surface = to_surface
	renderer = to_renderer
	camera = to_camera
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

	_controls = VBoxContainer.new()
	surface.get_parent().add_child(_controls)
	surface.get_parent().move_child(_controls, surface.get_index())
	_controls.hide()
	visibility_changed.connect(func() -> void: _controls.visible = is_visible_in_tree())

	var toolbar := HBoxContainer.new()
	_controls.add_child(toolbar)
	var title := Label.new()
	title.text = "4D View"
	toolbar.add_child(title)
	_view_picker = OptionButton.new()
	_view_picker.focus_mode = Control.FOCUS_NONE
	_view_picker.tooltip_text = "F6 cycles board views"
	_view_picker.add_item("W slices", View4D.W_SLICES)
	_view_picker.add_item("Tesseract", View4D.TESSERACT)
	_view_picker.add_item("3D projection", View4D.PROJECTION)
	_view_picker.item_selected.connect(_select_view)
	toolbar.add_child(_view_picker)
	_slice_picker = OptionButton.new()
	_slice_picker.focus_mode = Control.FOCUS_NONE
	_slice_picker.add_item("All slices")
	_slice_picker.item_selected.connect(func(index: int) -> void: renderer.set_isolated_slice(index - 1))
	toolbar.add_child(_slice_picker)

	_details = PanelContainer.new()
	_controls.add_child(_details)
	_readout = RichTextLabel.new()
	_readout.add_theme_font_size_override("normal_font_size", 15)
	_readout.scroll_active = true
	_readout.custom_minimum_size.y = 76.0
	_details.add_child(_readout)
	_select_view(View4D.W_SLICES, false)


func _select_view(view: int, notify: bool = true) -> void:
	_view_picker.select(view)
	_slice_picker.visible = view != View4D.W_SLICES
	_details.visible = view != View4D.W_SLICES
	_slice_picker.select(0)
	renderer.set_isolated_slice(-1)
	_cursor_coordinate.clear()
	_cursor_role = ""
	_tags.clear()
	_marker = Vector2.INF
	_last_probe = Vector2.INF
	queue_redraw()
	if notify:
		view_changed.emit(view)


func reset() -> void:
	_select_view(View4D.W_SLICES, false)


func handle_key(event: InputEvent) -> bool:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return false
	if event.keycode == KEY_F6:
		_select_view((_view_picker.selected + 1) % _view_picker.item_count)
		return true
	if _view_picker.selected == View4D.W_SLICES:
		return false
	match event.keycode:
		KEY_F7, KEY_F8:
			var direction := -1 if event.keycode == KEY_F7 else 1
			if event.alt_pressed and _slice_picker.item_count > 0:
				var slice_index := posmod(_slice_picker.selected + direction, _slice_picker.item_count)
				_slice_picker.select(slice_index)
				renderer.set_isolated_slice(slice_index - 1)
			else:
				_step_cursor(direction)
		KEY_F9:
			_cursor_coordinate.clear()
			_cursor_role = ""
			_last_probe = Vector2.INF
		_:
			return false
	return true


func _step_cursor(direction: int) -> void:
	var cells := renderer.inspection_cells
	if cells.is_empty():
		return
	var current := -1 if direction > 0 else 0
	for index in range(cells.size()):
		if cells[index].coordinate == _cursor_coordinate and cells[index].role == _cursor_role:
			current = index
			break
	var entry := cells[posmod(current + direction, cells.size())]
	_cursor_coordinate = entry.coordinate.duplicate()
	_cursor_role = entry.role


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _view_picker.selected == View4D.W_SLICES or size.x <= 0.0 or size.y <= 0.0:
		return
	var labels := renderer.inspection_slice_labels()
	if labels != _slice_labels:
		_slice_labels = labels
		_slice_picker.clear()
		_slice_picker.add_item("All slices")
		for label in labels:
			_slice_picker.add_item(label)
		_slice_picker.select(0)
		renderer.set_isolated_slice(-1)

	var camera_pixels := camera.get_viewport().get_visible_rect().size
	var scale_to_surface := size / camera_pixels
	var point := get_local_mouse_position()
	var cursor_entry: Dictionary = {}
	_tags.clear()
	for entry in renderer.inspection_cells:
		var node: Node3D = entry.node
		if camera.is_position_behind(node.global_position):
			continue
		if entry.coordinate == _cursor_coordinate and entry.role == _cursor_role:
			cursor_entry = entry
			point = camera.unproject_position(node.global_position) * scale_to_surface
		if entry.role == "active" and node.visible:
			_add_tag(camera.unproject_position(node.global_position) * scale_to_surface, _slice_labels[entry.layer])

	var board_rect := Rect2(Vector2.ZERO, size)
	var hits: Array[Dictionary] = []
	if not cursor_entry.is_empty() or board_rect.has_point(point):
		hits = _hits_at(point / scale_to_surface)
	if cursor_entry.is_empty():
		if not hits.is_empty():
			_last_probe = point
		elif board_rect.has_point(_last_probe):
			point = _last_probe
			hits = _hits_at(point / scale_to_surface)
	else:
		var cursor_index := hits.find(cursor_entry)
		if cursor_index > 0:
			hits.remove_at(cursor_index)
			hits.push_front(cursor_entry)
	_marker = point if not hits.is_empty() else Vector2.INF
	var lines := PackedStringArray(["Point at a cell · F7/F8 step · Alt+F7/F8 isolate · F9 pointer"])
	if not hits.is_empty():
		var groups := {}
		for hit in hits:
			var local: Array = hit.local_cell
			var key := Vector3i(int(local[0]), int(local[1]), int(local[2]))
			if not groups.has(key):
				groups[key] = PackedStringArray()
			var entries: PackedStringArray = groups[key]
			entries.append("%s %s" % [_slice_labels[hit.layer], hit.role])
			groups[key] = entries
		lines.append("%d cell contributions, including hidden cells" % hits.size())
		for key in groups:
			lines.append("%s   %s" % [str(key), " · ".join(groups[key])])
	var readout := "\n".join(lines)
	if _readout.text != readout:
		_readout.text = readout
	queue_redraw()


func _hits_at(render_pixel: Vector2) -> Array[Dictionary]:
	return ray_hits(
		renderer.inspection_cells,
		camera.project_ray_origin(render_pixel),
		camera.project_ray_normal(render_pixel)
	)


static func ray_hits(cells: Array[Dictionary], origin: Vector3, direction: Vector3) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var distances := {}
	for entry in cells:
		var node: Node3D = entry.node
		var local_origin := node.to_local(origin)
		var local_direction := node.to_local(origin + direction) - local_origin
		var edge := Vector3.ONE * float(entry.edge)
		var intersection = AABB(-edge * 0.5, edge).intersects_ray(local_origin, local_direction)
		if intersection == null:
			continue
		distances[node] = origin.distance_squared_to(node.to_global(intersection))
		hits.append(entry)
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if distances[a.node] == distances[b.node]:
			return int(a.layer) < int(b.layer)
		return distances[a.node] < distances[b.node]
	)
	return hits


func _add_tag(point: Vector2, label: String) -> void:
	for tag in _tags:
		if point.distance_to(tag.point) < 36.0:
			if label not in tag.labels:
				tag.labels.append(label)
			return
	_tags.append({"point": point, "labels": [label]})


func _draw() -> void:
	if _marker != Vector2.INF:
		draw_arc(_marker, 10.0, 0.0, TAU, 24, Color.WHITE, 2.0, true)
	var font := get_theme_default_font()
	for tag in _tags:
		var label := " / ".join(tag.labels)
		var position: Vector2 = tag.point + TAG_OFFSET
		draw_string_outline(font, position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, 5, Color.BLACK)
		draw_string(font, position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE, Color.WHITE)
