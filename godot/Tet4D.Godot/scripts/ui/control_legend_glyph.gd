extends Control

class_name ControlLegendGlyph

# Spatial glyphs for the active-play legend. Both are drawn from the screen
# directions the app measures by projecting a board cell and its neighbour
# along each command's real axis, so a glyph cannot disagree with what its key
# does on screen, whatever the camera or 4D basis.
#
# "compass": an arrow per movement key pointing where that key moves the piece,
#   with the keycap at the arrow's tip.
#   A move along the line of sight has no direction to point: Explore marks it
#   with a cross (away) or a dot (toward the viewer) instead.
# "plane": a small tripod of the on-screen right / up / away directions plus a
#   slice-row marker for W, with the two directions a rotation mixes lit.

const KIND_COMPASS := "compass"
const KIND_INLINE_ARROW := "inline_arrow"
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")
const KIND_PLANE := "plane"

var kind := KIND_PLANE
var _glyph_extent := 0.0
var _plane_marker_scale := 1.0
var _show_w_marker := true
# Compass: [{"intent": String, "key": String}] in display order.
var compass_keys: Array = []
var movement_intent := ""
# Plane: lowercase local axes the rotation mixes, e.g. ["x", "w"].
var plane_axes: Array = []
var _directions: Dictionary = {}
var _depths: Dictionary = {}
var _keycaps := {}
var _color_source: Label


static func compass(keys: Array, color_source_factory: Callable) -> ControlLegendGlyph:
	var glyph := ControlLegendGlyph.new()
	glyph.name = "LegendCompass"
	glyph.kind = KIND_COMPASS
	glyph.compass_keys = keys.duplicate(true)
	glyph._glyph_extent = GraphicalLanguageConfigScript.number("cockpit.compass_arrow_length")
	glyph.custom_minimum_size = Vector2.ONE * (glyph._glyph_extent * 2.0) + Vector2(GraphicalLanguageConfigScript.number("cockpit.compass.pad_x"), GraphicalLanguageConfigScript.number("cockpit.compass.pad_y"))
	for entry in keys:
		var cap: Label = color_source_factory.call(str(entry["key"]))
		glyph._keycaps[str(entry["intent"])] = cap
		glyph.add_child(cap)
		if glyph._color_source == null:
			glyph._color_source = cap
	return glyph


static func inline_arrow(intent: String, color_source: Label) -> ControlLegendGlyph:
	var glyph := ControlLegendGlyph.new()
	glyph.name = "LegendInlineArrow__%s" % intent
	glyph.kind = KIND_INLINE_ARROW
	glyph.movement_intent = intent
	glyph._color_source = color_source
	glyph.custom_minimum_size = Vector2.ONE * GraphicalLanguageConfigScript.number("cockpit.inline_arrow.size")
	return glyph


static func plane(axes: Array, color_source: Label, inline: bool = false, include_w: bool = true) -> ControlLegendGlyph:
	var glyph := ControlLegendGlyph.new()
	glyph.name = "LegendPlaneGlyph"
	glyph.kind = KIND_PLANE
	glyph.plane_axes = axes.duplicate()
	var standard_size := GraphicalLanguageConfigScript.number("cockpit.plane_glyph_size")
	glyph._glyph_extent = GraphicalLanguageConfigScript.number("cockpit.inline_plane_glyph_size") if inline else standard_size
	glyph._plane_marker_scale = glyph._glyph_extent / standard_size
	glyph._show_w_marker = include_w
	var marker_width := GraphicalLanguageConfigScript.number("cockpit.plane_w_marker.reserve") * glyph._plane_marker_scale if include_w else 0.0
	glyph.custom_minimum_size = Vector2(glyph._glyph_extent + marker_width, glyph._glyph_extent)
	glyph._color_source = color_source
	return glyph


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# directions: intent or local axis -> normalized screen Vector2 (y down).
# depths: intent -> +1 toward the viewer or -1 away, for moves without one.
func set_directions(directions: Dictionary, depths: Dictionary = {}) -> void:
	_directions = directions.duplicate()
	_depths = depths.duplicate()
	_place_keycaps()
	queue_redraw()


func directions() -> Dictionary:
	return _directions.duplicate()


func depths() -> Dictionary:
	return _depths.duplicate()


# Where a key's cap sits. A depth pair takes the line across the other pair,
# away above toward.
func _cap_direction(intent: String) -> Vector2:
	if not _depths.has(intent):
		return _directions.get(intent, Vector2.ZERO)
	var across := Vector2.UP
	for other in _keycaps:
		var direction: Vector2 = _directions.get(other, Vector2.ZERO)
		if not _depths.has(other) and direction != Vector2.ZERO:
			across = direction.orthogonal()
			break
	if across.y > 0.0:
		across = -across
	return across * -signf(_depths[intent])


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_keycaps()


func _place_keycaps() -> void:
	if kind != KIND_COMPASS:
		return
	var center := size * 0.5
	for intent in _keycaps:
		var cap: Label = _keycaps[intent]
		var direction := _cap_direction(intent)
		cap.visible = direction != Vector2.ZERO
		var cap_size := cap.get_combined_minimum_size()
		cap.size = cap_size
		# Past the arrow tip, pushed out by half the cap so it never covers the arrow.
		var reach := _glyph_extent + GraphicalLanguageConfigScript.number("cockpit.compass.cap_gap") + 0.5 * absf(direction.x) * cap_size.x + 0.5 * absf(direction.y) * cap_size.y
		cap.position = center + direction * reach - cap_size * 0.5


func _lit_color() -> Color:
	return _color_source.get_theme_color("font_color") if _color_source != null else Color(0.9, 0.9, 0.9)


func _draw() -> void:
	var lit := _lit_color()
	if kind == KIND_INLINE_ARROW:
		if _depths.has(movement_intent):
			_depth_mark(size * 0.5, _depths[movement_intent], lit)
			return
		var direction: Vector2 = _directions.get(movement_intent, Vector2.ZERO)
		if direction != Vector2.ZERO:
			var center := size * 0.5
			var half_span := direction * (custom_minimum_size.x * GraphicalLanguageConfigScript.number("cockpit.inline_arrow.span_factor"))
			_arrow(center - half_span, center + half_span, lit, GraphicalLanguageConfigScript.number("cockpit.inline_arrow.line_width"))
		return
	if kind == KIND_COMPASS:
		var center := size * 0.5
		draw_circle(center, GraphicalLanguageConfigScript.number("cockpit.compass.hub_radius"), lit)
		for intent in _keycaps:
			var direction := _cap_direction(intent)
			if _depths.has(intent):
				_depth_mark(center + direction * _glyph_extent * GraphicalLanguageConfigScript.number("cockpit.depth_mark.compass_reach"), _depths[intent], lit)
			elif direction != Vector2.ZERO:
				_arrow(center, center + direction * _glyph_extent, lit, GraphicalLanguageConfigScript.number("cockpit.compass.line_width"))
		return
	var dim := Color(lit, GraphicalLanguageConfigScript.number("cockpit.plane_glyph_line.dim_alpha"))
	var vertical_offset := (size.y - _glyph_extent) * 0.5 if _plane_marker_scale != 1.0 else 0.0
	var center := Vector2(_glyph_extent * 0.5, _glyph_extent * 0.5 + vertical_offset)
	var reach := _glyph_extent * GraphicalLanguageConfigScript.number("cockpit.plane_glyph_reach")
	for axis in ["x", "y", "z"]:
		var direction: Vector2 = _directions.get(axis, Vector2.ZERO)
		if direction == Vector2.ZERO:
			continue
		var on: bool = axis in plane_axes
		# Rotations have no single direction here, so lit axes are two-sided lines.
		draw_line(center - direction * reach, center + direction * reach, lit if on else dim, GraphicalLanguageConfigScript.number("cockpit.plane_glyph_line.lit_width") if on else GraphicalLanguageConfigScript.number("cockpit.plane_glyph_line.dim_width"), true)
	if _show_w_marker and _directions.has("w"):
		# W has no screen direction of its own: it is the row of slice boards.
		var on: bool = "w" in plane_axes
		var marker := "cockpit.plane_w_marker."
		var box_size := Vector2(GraphicalLanguageConfigScript.number(marker + "box_width"), GraphicalLanguageConfigScript.number(marker + "box_height"))
		for index in range(GraphicalLanguageConfigScript.integer(marker + "boxes")):
			var box := Rect2(
				Vector2(
					_glyph_extent + GraphicalLanguageConfigScript.number(marker + "gap") * _plane_marker_scale,
					vertical_offset + (GraphicalLanguageConfigScript.number(marker + "top") + float(index) * GraphicalLanguageConfigScript.number(marker + "pitch")) * _plane_marker_scale
				),
				box_size * _plane_marker_scale
			)
			if on:
				draw_rect(box, lit, true)
			else:
				draw_rect(box, dim, false, 1.0)


func plane_name() -> String:
	return "".join(PackedStringArray(plane_axes)).to_upper()


# Briefly brightens the glyph's legend row after its key was used.
static func flash_matching(glyphs: Array, plane: String) -> bool:
	for glyph in glyphs:
		var candidate := glyph as ControlLegendGlyph
		if candidate.kind != KIND_PLANE or candidate.plane_name() != plane:
			continue
		var row := candidate.get_parent() as CanvasItem
		if row == null or not row.is_inside_tree():
			return false
		row.set_meta("legend_flash_count", int(row.get_meta("legend_flash_count", 0)) + 1)
		row.modulate = Color(GraphicalLanguageConfigScript.number("cockpit.legend_flash.tint_r"), GraphicalLanguageConfigScript.number("cockpit.legend_flash.tint_g"), GraphicalLanguageConfigScript.number("cockpit.legend_flash.tint_b"))
		var tween := row.create_tween()
		tween.tween_property(row, "modulate", Color.WHITE, GraphicalLanguageConfigScript.number("cockpit.legend_flash.seconds"))
		return true
	return false


# The usual ends of an arrow seen from behind and from in front.
func _depth_mark(center: Vector2, depth: int, color: Color) -> void:
	var mark := "cockpit.depth_mark."
	var radius := GraphicalLanguageConfigScript.number(mark + "radius")
	var width := GraphicalLanguageConfigScript.number(mark + "line_width")
	draw_arc(center, radius, 0.0, TAU, GraphicalLanguageConfigScript.integer(mark + "segments"), color, width, true)
	if depth > 0:
		draw_circle(center, GraphicalLanguageConfigScript.number(mark + "dot_radius"), color)
		return
	var arm := Vector2.ONE.normalized() * radius
	draw_line(center - arm, center + arm, color, width, true)
	draw_line(center - arm.orthogonal(), center + arm.orthogonal(), color, width, true)


func _arrow(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, color, width, true)
	var direction := (to - from).normalized()
	var side := Vector2(-direction.y, direction.x)
	var head := "cockpit.arrow_head."
	var tip := direction * GraphicalLanguageConfigScript.number(head + "tip")
	var back := direction * GraphicalLanguageConfigScript.number(head + "length")
	var wing := side * GraphicalLanguageConfigScript.number(head + "half_width")
	draw_colored_polygon(PackedVector2Array([to + tip, to - back + wing, to - back - wing]), color)
