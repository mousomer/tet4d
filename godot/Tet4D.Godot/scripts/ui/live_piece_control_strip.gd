extends PanelContainer

class_name LivePieceControlStrip

signal rebuilt
# Explore only: the player chose whether movement keys follow view or board.
signal frame_requested(frame: String)

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const PassiveControlComponentsScript = preload("res://scripts/ui/passive_control_components.gd")
const ShellDesignTokensScript = preload("res://scripts/ui/style/shell_design_tokens.gd")
const ControlLegendGlyphScript = preload("res://scripts/ui/control_legend_glyph.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")

# "deck" is the legacy horizontal strip; "rail" is the vertical key-first
# legend beside a tall board (2D, 3D); "wide" lays the same legend sections
# side by side for the Live 4D deck under its wide slice row.
const LAYOUT_DECK := "deck"
const LAYOUT_RAIL := "rail"
const LAYOUT_WIDE := "wide"
const LAYOUT_COMPACT := "compact"
# Under view-relative controls the plane letters name screen directions
# (x sideways, y up, z depth, w the slice row), so a turn is named by what it
# mixes, and its glyph lights those directions. The letters stay as a tag.
const ROTATION_WORDS := {"XY": "Spin", "XZ": "Turn", "YZ": "Tip", "XW": "Side↔W", "YW": "Up↔W", "ZW": "Depth↔W"}
const MOVE_INTENTS := {"horizontal": ["move_x_neg", "move_x_pos"], "depth": ["move_z_neg", "move_z_pos"], "screen_vertical": ["move_y_neg", "move_y_pos"], "slice": ["move_w_neg", "move_w_pos"]}
# Explore's movement choice, as [frame, word, what it does].
const FRAME_CHOICES := [
	["relative", "View", "Movement keys follow the screen"],
	["absolute", "Board", "Movement keys keep to the board's own axes, however it is turned"],
]
# Rail sections follow what the player is trying to do, not one header per
# contract role: a single-row HOLD section would spend a header on one key.
const RAIL_SECTIONS := [
	["MOVE", ["translate", "drop"]],
	["ROTATE", ["rotate"]],
	["GAME", ["hold", "session"]],
]

var _mode := ""
var _density := "normal"
var _groups: Array = []
var _signature := ""
var _render_signature := ""
var _groups_box: Container
var _title: Label
var _scroll: ScrollContainer
var _margin: MarginContainer
var _layout := LAYOUT_DECK
var _source := "LiveInputContract"
var _screen_directions := {}
var _screen_depths := {}
var _glyphs: Array = []
var _slice_keys_reversed := false
var _detached_layout := false
var _requested_layout := LAYOUT_DECK
var _practice := false
var _frame := "relative"
var _frame_buttons := {}


func _init() -> void:
	name = "LivePieceControlStrip"
	theme_type_variation = "ViewportFrame"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_meta("semantic_role", "passive_primary_gameplay_guidance")
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.name = "PieceHelpScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	var margin := MarginContainer.new()
	_margin = margin
	margin.name = "PieceControlMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, ShellDesignTokensScript.SPACE_1)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, GraphicalLanguageConfigScript.integer("cockpit.legend_margin.standard"))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 4)
	margin.add_child(content)
	_title = Label.new()
	_title.name = "PieceControlTitle"
	_title.text = "PIECE"
	_title.theme_type_variation = "AccentLabel"
	_title.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_SECTION)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_title)
	_groups_box = _new_groups_box(LAYOUT_DECK)
	content.add_child(_groups_box)


func configure(mode: String, basis_snapshot: Dictionary = {}, control_frame: Dictionary = {}, density: String = "normal", authority = LiveInputContractScript, layout: String = LAYOUT_DECK, practice: bool = false) -> bool:
	_requested_layout = layout
	if _detached_layout and layout == LAYOUT_WIDE:
		layout = LAYOUT_RAIL
	var legend := layout != LAYOUT_DECK
	var groups: Array = authority.play_legend_groups(mode, basis_snapshot, control_frame) if legend else authority.piece_control_groups(mode, basis_snapshot, control_frame)
	if practice:
		groups = authority.explorer_profile(int(mode.trim_prefix("live_").trim_suffix("d")), basis_snapshot, control_frame).piece_groups
	var source := "LiveInputContract" if authority == LiveInputContractScript else "injected_fixture"
	# Provenance is part of the cached identity: an injected fixture that happens
	# to yield identical groups must not keep reporting contract provenance.
	var next_signature := JSON.stringify([mode, density, source, layout, groups, practice, control_frame.get("translation_frame", "relative")])
	if next_signature == _signature:
		return false
	# Spatial legends draw canonical-axis changes through existing glyphs.
	# Retain rows when only their non-rendered frame metadata changes.
	var rendered_groups: Array = []
	for group in groups:
		var items: Array = []
		for item in group.get("items", []):
			items.append([item[0], _item_metadata(item).get("cockpit_direction", "") if str(group.get("cockpit_role", "")) == "translate" else item[1]])
		rendered_groups.append([group.get("cockpit_role", ""), items])
	var next_render_signature := JSON.stringify([mode, density, source, layout, practice, control_frame.get("translation_frame", "relative") if practice else "", rendered_groups if legend and (mode in ["live_3d", "live_4d"] or practice) else groups])
	var needs_rebuild := next_render_signature != _render_signature
	_mode = mode
	_practice = practice
	_frame = str(control_frame.get("translation_frame", "relative"))
	_density = density
	_set_layout(layout)
	_groups = groups.duplicate(true)
	_source = source
	_signature = next_signature
	_render_signature = next_render_signature
	if not needs_rebuild:
		return false
	_rebuild()
	return true


func set_detached_layout(enabled: bool) -> void:
	if _detached_layout == enabled:
		return
	_detached_layout = enabled
	var layout := LAYOUT_RAIL if enabled and _requested_layout == LAYOUT_WIDE else _requested_layout
	_set_layout(layout)
	_signature = ""
	_render_signature = ""
	_rebuild()


# Width at which the legend's height-costly flows stop wrapping: the wide deck
# keeps every section on one line, the rail keeps the MOVE compass beside its
# drop keys. The GAME key rows are meant to wrap and are not asked for. A
# flow's own minimum is only its widest item, so a host deciding how much width
# to give the legend has to ask for the whole line.
func unwrapped_width() -> float:
	var width := get_combined_minimum_size().x
	var flows: Array = _groups_box.find_children("LegendMoveBody", "FlowContainer", true, false)
	if _groups_box is FlowContainer:
		flows.append(_groups_box)
	for flow in flows:
		var flow_control := flow as Control
		if not flow_control.is_visible_in_tree():
			continue
		var line := 0.0
		var count := 0
		for child in flow_control.get_children():
			if child is Control and (child as Control).visible:
				line += (child as Control).get_combined_minimum_size().x
				count += 1
		line += float(maxi(count - 1, 0) * flow_control.get_theme_constant("h_separation"))
		# Flows fill their width, so the laid-out difference is the margins and
		# padding around them; minimums would add the widest sibling instead.
		var chrome := size.x - flow_control.size.x if size.x > 1.0 and flow_control.size.x > 1.0 else get_combined_minimum_size().x - flow_control.get_combined_minimum_size().x
		width = maxf(width, chrome + line)
	return width


func deterministic_snapshot() -> Dictionary:
	var roles: Array = []
	var rows: Array = []
	var compact_items: Array = []
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		roles.append(role)
		for item in _merged_items(group.get("items", [])):
			rows.append(_semantic_row(role, item))
			compact_items.append({
				"role": role,
				"binding": str(item[0]),
				"source_label": str(item[1]),
				"compact_label": _legacy_compact_label(item, role),
				"semantic": _item_metadata(item),
			})
	var compass_keys := {}
	for glyph in _glyphs:
		if (glyph as ControlLegendGlyph).kind == ControlLegendGlyphScript.KIND_COMPASS:
			for entry in (glyph as ControlLegendGlyph).compass_keys:
				compass_keys[str(entry["intent"])] = str(entry["key"])
	return {
		"source": _source,
		"mode": _mode,
		"density": _density,
		"layout": _layout,
		"spatial": _is_spatial(),
		"compass_keys": compass_keys,
		"screen_directions": _screen_directions.duplicate(),
		"slice_keys_reversed": _slice_keys_reversed,
		"plane_glyphs": _glyphs.filter(func(glyph): return (glyph as ControlLegendGlyph).kind == ControlLegendGlyphScript.KIND_PLANE).map(func(glyph): return (glyph as ControlLegendGlyph).plane_axes),
		"roles": roles,
		"rows": rows,
		"compact_items": compact_items,
		"row_ids": rows.map(func(row: Dictionary): return "%s:%s" % [row.get("role"), row.get("operation")]),
		"visible": visible,
		"rect": get_global_rect(),
	}


func _rebuild() -> void:
	for child in _groups_box.get_children():
		_groups_box.remove_child(child)
		child.queue_free()
	_glyphs.clear()
	_frame_buttons.clear()
	_resort_host.call_deferred()
	if _layout == LAYOUT_COMPACT:
		var spatial := _mode in ["live_3d", "live_4d"]
		for group in _groups:
			var role := str(group.get("cockpit_role", ""))
			# The spatial footer is two keycaps tall, so single-key rows pair up
			# into columns instead of pushing the last entries onto a new line.
			var pair: VBoxContainer = null
			for item in _merged_items(group.get("items", [])):
				var semantic := _semantic_row(role, item)
				var spatial_rotation := role == "rotate" and spatial
				var stack_moves := role == "translate" and spatial
				var paired := spatial and not spatial_rotation and not stack_moves
				var row := _rotation_row(semantic, 0.0) if spatial_rotation else _legend_row(semantic, 0.0, "", stack_moves or paired)
				if paired:
					row.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
					row.size_flags_horizontal = Control.SIZE_FILL
					(row.get_node("LegendOperation") as Label).size_flags_horizontal = Control.SIZE_FILL
					if pair == null:
						pair = VBoxContainer.new()
						pair.name = "LegendPair__%s" % role
						pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
						pair.add_theme_constant_override("separation", 0)
						pair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
						_groups_box.add_child(pair)
						pair.add_child(row)
					else:
						pair.add_child(row)
						pair = null
					continue
				if role == "translate":
					_add_inline_movement_arrows(row, semantic["semantic"])
				row.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
				row.size_flags_horizontal = Control.SIZE_FILL
				(row.get_node("LegendOperation") as Label).size_flags_horizontal = Control.SIZE_FILL
				_groups_box.add_child(row)
		rebuilt.emit()
		return
	if _layout in [LAYOUT_RAIL, LAYOUT_WIDE]:
		_rebuild_rail()
		rebuilt.emit()
		return
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		var section := PassiveControlComponentsScript.section(_section_title(role), role, _density)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Reserve enough width for the full-size keycaps; wrapped operation text
		# and internal vertical scrolling keep the three deck modules together.
		section.custom_minimum_size.x = 115.0 if role == "drop" else (160.0 if role == "translate" else 248.0)
		var row_parent: Container = section
		if role == "rotate":
			var rotation_grid := GridContainer.new()
			rotation_grid.name = "ControlRowGrid__rotate"
			rotation_grid.columns = 2
			rotation_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rotation_grid.add_theme_constant_override("h_separation", 8)
			rotation_grid.add_theme_constant_override("v_separation", 1)
			section.add_child(rotation_grid)
			row_parent = rotation_grid
		for item in _merged_items(group.get("items", [])):
			var semantic := _semantic_row(role, item)
			row_parent.add_child(PassiveControlComponentsScript.row(str(semantic["operation"]), str(semantic["binding"]), role, _density))
		_groups_box.add_child(section)

	rebuilt.emit()


func _add_inline_movement_arrows(row: HBoxContainer, metadata: Dictionary) -> void:
	var intents: Array = MOVE_INTENTS.get(str(metadata.get("cockpit_direction", "")), [])
	var keys := row.get_node("LegendKeys") as BoxContainer
	if intents.size() != 2 or keys.get_child_count() != 2:
		# 2D already shows the arrow keys alongside the letter aliases.
		return
	var caps := keys.get_children()
	for index in range(intents.size()):
		var cap := caps[index] as Label
		var glyph := ControlLegendGlyphScript.inline_arrow(str(intents[index]), cap)
		var direction_row := HBoxContainer.new()
		keys.add_child(direction_row)
		cap.reparent(direction_row, false)
		direction_row.add_child(glyph)
		glyph.set_directions(_screen_directions, _screen_depths)
		_glyphs.append(glyph)
	if metadata.get("cockpit_direction") != "slice":
		row.get_node("LegendOperation").hide()


# New rows measure at the default theme until the host styles them, so a rail
# or wide legend (no inner scroll) briefly reports a far taller minimum and
# grows to it. Styling restores the last reported minimum within the same
# frame, so no minimum_size_changed fires and the host would never re-sort,
# leaving the strip overhanging its module. Re-sort after the transient.
func _resort_host() -> void:
	var host := get_parent() as Container
	if host != null:
		host.queue_sort()


# Measured on-screen directions from the app: movement intents and local
# rotation axes -> normalized screen vectors. Glyphs redraw in place.
func flash_plane(plane: String) -> bool:
	return ControlLegendGlyphScript.flash_matching(_glyphs, plane)


func set_screen_directions(directions: Dictionary, depths: Dictionary = {}) -> void:
	_screen_directions = directions.duplicate()
	_screen_depths = depths.duplicate()
	if _is_spatial() and _slice_keys_reversed != _slice_positive_points_left():
		_slice_keys_reversed = _slice_positive_points_left()
		# Swap the two displayed caps rather than rebuilding the whole legend.
		for row in _groups_box.find_children("LegendSliceRow", "HBoxContainer", true, false):
			var left := row.get_child(0) as Label
			var right := row.get_child(2) as Label
			var previous := left.text
			left.text = right.text
			right.text = previous
	for glyph in _glyphs:
		(glyph as ControlLegendGlyph).set_directions(_screen_directions, _screen_depths)


# Explorer uses one legend structure in every dimension; ordinary Live 2D Play
# keeps its locked text rail.
func _is_spatial() -> bool:
	return _layout in [LAYOUT_RAIL, LAYOUT_WIDE] and (_mode in ["live_3d", "live_4d"] or _practice)


func _slice_positive_points_left() -> bool:
	return (_screen_directions.get("move_w_pos", Vector2.ZERO) as Vector2).x < 0.0


func _set_layout(layout: String) -> void:
	var next_layout := layout if layout in [LAYOUT_RAIL, LAYOUT_WIDE, LAYOUT_COMPACT] else LAYOUT_DECK
	_title.visible = next_layout == LAYOUT_DECK
	if next_layout == _layout:
		return
	_layout = next_layout
	# The rail and the 4D deck both scroll as a whole, so the legend must report
	# its true height: a nested auto-scroll reports none, which left the deck
	# sizing to a guess and the legend scrolling even when it had room.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if _layout == LAYOUT_DECK else ScrollContainer.SCROLL_MODE_DISABLED
	for side in ["top", "bottom"]:
		_margin.add_theme_constant_override("margin_%s" % side, GraphicalLanguageConfigScript.integer("cockpit.legend_margin.tight" if _layout in [LAYOUT_RAIL, LAYOUT_COMPACT] else "cockpit.legend_margin.standard"))
	var parent := _groups_box.get_parent()
	parent.remove_child(_groups_box)
	_groups_box.queue_free()
	_groups_box = _new_groups_box(_layout)
	parent.add_child(_groups_box)


func _new_groups_box(layout: String) -> Container:
	if layout in [LAYOUT_WIDE, LAYOUT_COMPACT]:
		# Sections wrap onto another line in a narrow window rather than forcing
		# the deck wider than the window.
		var flow := HFlowContainer.new()
		flow.name = "PieceControlGroups"
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flow.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_3 if layout == LAYOUT_COMPACT else ShellDesignTokensScript.SPACE_4)
		flow.add_theme_constant_override("v_separation", ShellDesignTokensScript.SPACE_2)
		return flow
	var box: BoxContainer = VBoxContainer.new() if layout == LAYOUT_RAIL else HBoxContainer.new()
	box.name = "PieceControlGroups"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Section titles already separate the rail's groups; a wide gap only costs
	# the height a magnified window is short of.
	box.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1 if layout == LAYOUT_RAIL else ShellDesignTokensScript.SPACE_2)
	return box


func _rebuild_rail() -> void:
	var rows_by_role := {}
	var widest_cap_count := 1
	for group in _groups:
		var role := str(group.get("cockpit_role", ""))
		var role_rows: Array = rows_by_role.get(role, [])
		for item in _merged_items(group.get("items", [])):
			role_rows.append(_semantic_row(role, item))
			widest_cap_count = maxi(widest_cap_count, PassiveControlComponentsScript.binding_labels(str(item[0])).size())
		rows_by_role[role] = role_rows
	# One shared key column across every section keeps all operations aligned.
	var key_column := float(widest_cap_count) * (float(ShellDesignTokensScript.FONT_CONTROL_HINT) * 1.4 + 4.0)
	if _is_spatial():
		_build_spatial_legend(rows_by_role)
		return
	for section_spec in RAIL_SECTIONS:
		var section_rows: Array = []
		for role in section_spec[1]:
			section_rows.append_array(rows_by_role.get(role, []))
		if section_rows.is_empty():
			continue
		var section := PassiveControlComponentsScript.section(str(section_spec[0]), str(section_spec[0]).to_lower(), _density)
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if str(section_spec[0]) == "GAME":
			section.add_child(_compact_rows(section_rows))
		else:
			for semantic in section_rows:
				section.add_child(PassiveControlComponentsScript.key_first_row(str(semantic["operation"]), str(semantic["binding"]), str(semantic["role"]), key_column))
		_groups_box.add_child(section)


# 3D/4D: movement as a compass of where each key moves the piece on screen,
# rotations as glyph rows, then the game keys.
func _build_spatial_legend(rows_by_role: Dictionary) -> void:
	var cap_width := float(ShellDesignTokensScript.FONT_CONTROL_HINT) * 1.4 + 4.0
	_slice_keys_reversed = _slice_positive_points_left()
	var move := PassiveControlComponentsScript.section("MOVE", "move", _density)
	if _practice:
		_add_frame_choice(move)
	# Compass beside a column of the slice hop and the drops: no section grows
	# past three rows, which is what lets the 4D deck stay one unscrolled row.
	# In the rail the column wraps under the compass when the rail is narrow.
	# The wide deck wraps whole sections instead: a flow nested in a flow only
	# ever gets its minimum width, so it would always wrap.
	var wide := _layout == LAYOUT_WIDE
	var game_rail := _layout == LAYOUT_RAIL and not _practice and bool(get_meta("shell_chrome", false))
	var move_body: Container = HBoxContainer.new() if wide else HFlowContainer.new()
	move_body.name = "LegendMoveBody"
	move_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wide:
		move_body.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_3)
	else:
		move_body.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_1 if game_rail else ShellDesignTokensScript.SPACE_3)
		move_body.add_theme_constant_override("v_separation", ShellDesignTokensScript.SPACE_1)
	move.add_child(move_body)
	var compass_keys: Array = []
	var slice_labels: Array = []
	var slice_semantic := {}
	for semantic in rows_by_role.get("translate", []):
		var direction := str((semantic["semantic"] as Dictionary).get("cockpit_direction", ""))
		var labels := PassiveControlComponentsScript.binding_labels(str(semantic["binding"]))
		if labels.size() != 2 or not MOVE_INTENTS.has(direction):
			continue
		if direction == "slice":
			slice_labels = labels
			slice_semantic = semantic
			continue
		compass_keys.append({"intent": MOVE_INTENTS[direction][0], "key": labels[0]})
		compass_keys.append({"intent": MOVE_INTENTS[direction][1], "key": labels[1]})
	var compass := ControlLegendGlyphScript.compass(compass_keys, func(text: String) -> Label: return PassiveControlComponentsScript.keycap(PassiveControlComponentsScript.key_glyph(text)))
	_glyphs.append(compass)
	var compass_column := VBoxContainer.new()
	compass_column.name = "LegendCompassColumn"
	compass_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_column.add_child(compass)
	move_body.add_child(compass_column)
	var move_column := VBoxContainer.new()
	move_column.name = "LegendMoveColumn"
	move_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_column.alignment = BoxContainer.ALIGNMENT_CENTER
	move_column.add_theme_constant_override("separation", 2)
	move_body.add_child(move_column)
	if slice_labels.size() == 2 and _practice and _frame == "absolute":
		# Board keeps these keys on W, which an exact turn can take off the slices.
		var w_row := _legend_row(slice_semantic.merged({"operation": "W axis"}, true), cap_width * 2.0)
		move_column.add_child(w_row)
		_add_inline_movement_arrows(w_row, {"cockpit_direction": "slice"})
	elif slice_labels.size() == 2:
		move_column.add_child(_slice_row(slice_labels))
	for semantic in rows_by_role.get("translate", []):
		if str((semantic["semantic"] as Dictionary).get("cockpit_direction", "")) == "vertical":
			var vertical: Dictionary = semantic.duplicate(true)
			vertical["operation"] = "Up / Down"
			var vertical_row := _legend_row(vertical, cap_width * 2.0)
			move_column.add_child(vertical_row)
			if _practice:
				# Explore turns the board upside down, where fixed words would lie.
				_add_inline_movement_arrows(vertical_row, {"cockpit_direction": "screen_vertical"})
	for semantic in rows_by_role.get("drop", []):
		move_column.add_child(_legend_row(semantic, 0.0 if game_rail else cap_width * 2.0))
	_groups_box.add_child(move)

	var rotate := PassiveControlComponentsScript.section("ROTATE", "rotate", _density)
	var rotation_rows: Array = rows_by_role.get("rotate", [])
	var in_view: Array = rotation_rows.filter(func(semantic): return not _rotation_plane(semantic).contains("W"))
	var with_w: Array = rotation_rows.filter(func(semantic): return _rotation_plane(semantic).contains("W"))
	var rotation_body: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	rotation_body.name = "LegendRotationBody"
	rotation_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotation_body.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_3 if wide else 2)
	rotate.add_child(rotation_body)
	for column_rows in [in_view, with_w]:
		if column_rows.is_empty():
			continue
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", 2)
		rotation_body.add_child(column)
		for semantic in column_rows:
			column.add_child(_rotation_row(semantic, cap_width * 2.0))
	_groups_box.add_child(rotate)

	var game_rows: Array = rows_by_role.get("hold", []) + rows_by_role.get("session", [])
	if _mode == "live_3d" and not _practice:
		# The full VIEW module is hidden in the rail. Consume its existing Reset
		# descriptor here so the key remains discoverable without another panel.
		for group in LiveInputContractScript.view_control_groups(_mode):
			for item in group.get("items", []):
				if str(_item_metadata(item).get("operation", "")) == "Reset":
					var reset := _semantic_row("view_framing", item)
					reset["operation"] = "Reset View"
					game_rows.append(reset)
	if not game_rows.is_empty():
		var game := PassiveControlComponentsScript.section("PRACTICE" if _practice else "GAME", "game", _density)
		if _layout == LAYOUT_RAIL:
			game.add_child(_compact_rows(game_rows))
		else:
			for semantic in game_rows:
				game.add_child(_legend_row(semantic, cap_width * 2.0))
		_groups_box.add_child(game)
	for glyph in _glyphs:
		(glyph as ControlLegendGlyph).set_directions(_screen_directions, _screen_depths)


# View or Board beside the MOVE title. Choosing rebuilds the legend, so the
# keyboard focus is handed to the new button.
func _add_frame_choice(move: VBoxContainer) -> void:
	var title := move.get_node("ControlSectionTitle") as Label
	var header := HBoxContainer.new()
	header.name = "LegendMoveHeader"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.reparent(header, false)
	move.add_child(header)
	for choice in FRAME_CHOICES:
		var frame := str(choice[0])
		var button := Button.new()
		button.name = "MoveFrame__%s" % choice[1]
		button.text = str(choice[1])
		button.tooltip_text = str(choice[2])
		button.toggle_mode = true
		button.button_pressed = frame == _frame
		button.pressed.connect(_choose_frame.bind(frame))
		header.add_child(button)
		_frame_buttons[frame] = button


func _choose_frame(frame: String) -> void:
	var focused := (_frame_buttons[frame] as Button).has_focus(true)
	if frame == _frame:
		(_frame_buttons[frame] as Button).set_pressed_no_signal(true)
		return
	frame_requested.emit(frame)
	if focused and _frame_buttons.has(frame):
		(_frame_buttons[frame] as Button).grab_focus()


# The slice row is laid out across the screen, so W moves are drawn as the
# horizontal hop between boards, keyed to whichever side each key goes.
func _slice_row(labels: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "LegendSliceRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ShellDesignTokensScript.SPACE_1)
	var left_key := str(labels[1] if _slice_keys_reversed else labels[0])
	var right_key := str(labels[0] if _slice_keys_reversed else labels[1])
	row.add_child(PassiveControlComponentsScript.keycap(left_key))
	var hop := Label.new()
	hop.name = "LegendSliceHop"
	hop.text = "← slice →"
	hop.theme_type_variation = "SecondaryLabel"
	hop.add_theme_font_size_override("font_size", ShellDesignTokensScript.FONT_CONTROL_HINT)
	hop.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hop)
	row.add_child(PassiveControlComponentsScript.keycap(right_key))
	return row


# Hold, pause and restart are glanced at rarely, so in a rail they share one
# flowing line of key + verb pairs: a magnified window gives the rail the
# height of a ~1280x780 shell, where three full rows pushed the 3D legend
# into scrolling. The line still wraps into rows when the rail is narrow.
func _compact_rows(rows: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "LegendCompactRows"
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_theme_constant_override("h_separation", ShellDesignTokensScript.SPACE_4)
	flow.add_theme_constant_override("v_separation", 2)
	for semantic in rows:
		var row := _legend_row(semantic, 0.0)
		row.size_flags_horizontal = Control.SIZE_FILL
		(row.get_node("LegendOperation") as Label).size_flags_horizontal = Control.SIZE_FILL
		flow.add_child(row)
	return flow


# Spatial legends size to their words: a trimmed verb would leave only the key.
func _legend_row(semantic: Dictionary, key_column: float, tag := "", stacked := false) -> HBoxContainer:
	var row := PassiveControlComponentsScript.key_first_row(str(semantic["operation"]), str(semantic["binding"]), str(semantic["role"]), key_column, tag, stacked)
	(row.get_node("LegendOperation") as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	return row


func _rotation_row(semantic: Dictionary, key_column: float) -> HBoxContainer:
	var plane := _rotation_plane(semantic)
	var inline := _layout == LAYOUT_COMPACT
	# The compact footer uses the plane as its short label and keeps the verb on hover.
	var row := _legend_row(semantic, key_column, plane if _layout == LAYOUT_RAIL else "", inline)
	if inline:
		var operation := row.get_node("LegendOperation") as Label
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = "%s · %s" % [operation.text, plane]
		operation.text = plane
	var keys := row.get_node("LegendKeys")
	var glyph := ControlLegendGlyphScript.plane(Array(plane.to_lower().split("")), keys.get_child(0) as Label, inline, not inline or _mode == "live_4d")
	glyph.name = "LegendPlaneGlyph__%s" % plane
	row.add_child(glyph)
	row.move_child(glyph, 1)
	glyph.set_directions(_screen_directions, _screen_depths)
	_glyphs.append(glyph)
	return row


func _rotation_plane(semantic: Dictionary) -> String:
	return str((semantic["semantic"] as Dictionary).get("plane", str(semantic["source_label"]).trim_prefix("Rotate ").strip_edges()))


func _section_title(role: String) -> String:
	return str({"translate": "MOVE", "drop": "DROP", "rotate": "ROTATE PIECE"}.get(role, role.to_upper()))


func _semantic_row(role: String, item: Array) -> Dictionary:
	var metadata := _item_metadata(item)
	return {
		"role": role,
		"operation": _operation_label(item, role) if _layout != LAYOUT_DECK else str(metadata.get("operation", _operation_label(item, role))),
		"binding": str(item[0]),
		"source_label": str(item[1]),
		"semantic": metadata,
	}


func _operation_label(item: Array, role: String) -> String:
	var label := str(item[1])
	if _layout != LAYOUT_DECK:
		return _rail_operation_label(label, role, _item_metadata(item))
	if role == "translate":
		var signed_axis := str(_item_metadata(item).get("signed_axis", ""))
		if not signed_axis.is_empty():
			return signed_axis.trim_prefix("+")
	if role == "rotate" and label.begins_with("Rotate "):
		return label.trim_prefix("Rotate ")
	if role == "drop":
		return label.trim_suffix(" Drop")
	return label


# Plain verbs for the rail. Axis names are an implementation frame; a player
# choosing a key needs only the direction or the action.
func _rail_operation_label(label: String, role: String, metadata: Dictionary = {}) -> String:
	match role:
		"translate":
			if _mode == "live_2d":
				return "Move"
			return str({"horizontal": "Sideways", "depth": "Near/far", "slice": "Slice"}.get(str(metadata.get("cockpit_direction", "")), "Move"))
		"rotate":
			var plane := label.trim_prefix("Rotate ").strip_edges()
			if ROTATION_WORDS.has(plane):
				return str(ROTATION_WORDS[plane])
			return {"Rotate clockwise": "Right (CW)", "Rotate counter-clockwise": "Left (CCW)"}.get(label, plane)
		"drop":
			return label.left(1) + label.substr(1).to_lower()
		"session":
			return "Restart" if label == "Restart Game" else label
	return label


func _legacy_compact_label(item: Array, role: String) -> String:
	var label := str(item[1])
	if role == "translate":
		var metadata := _item_metadata(item)
		var symbol := str({"horizontal": "← →", "depth": "↑ ↓", "slice": "W− W+"}.get(str(metadata.get("cockpit_direction", "")), ""))
		var signed_axis := str(metadata.get("signed_axis", ""))
		if not symbol.is_empty() and not signed_axis.is_empty():
			return "%s [%s]" % [symbol, signed_axis]
	if role == "rotate" and label.begins_with("Rotate "):
		return label.trim_prefix("Rotate ")
	return label


func _merged_items(source_items: Array) -> Array:
	var order: Array[String] = []
	var bindings_by_key := {}
	var label_by_key := {}
	var metadata_by_key := {}
	for item in source_items:
		if not (item is Array) or item.size() < 2:
			continue
		var label := str(item[1])
		var metadata := _item_metadata(item)
		var semantic_key := JSON.stringify([label, metadata])
		if not bindings_by_key.has(semantic_key):
			bindings_by_key[semantic_key] = []
			label_by_key[semantic_key] = label
			metadata_by_key[semantic_key] = metadata
			order.append(semantic_key)
		var binding := str(item[0])
		if not bindings_by_key[semantic_key].has(binding):
			bindings_by_key[semantic_key].append(binding)
	var result: Array = []
	for semantic_key in order:
		result.append([" · ".join(bindings_by_key[semantic_key]), label_by_key[semantic_key], metadata_by_key[semantic_key]])
	return result


func _item_metadata(item: Array) -> Dictionary:
	if item.size() < 3 or not (item[2] is Dictionary):
		return {}
	return item[2].duplicate(true)
