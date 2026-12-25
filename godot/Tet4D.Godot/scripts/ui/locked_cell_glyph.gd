extends Control

# One settled cell, drawn as see-through as the board's locked cells are set to
# be. Its hidden edges are drawn first, so they show through as it fades.

const PieceThumbnailScript = preload("res://scripts/ui/pieces/piece_thumbnail.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const GraphicalLanguageConfigScript = preload("res://scripts/ui/style/graphical_language_config.gd")

var opacity := 1.0: set = set_opacity


func _init() -> void:
	name = "LockedCellGlyph"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * GraphicalLanguageConfigScript.number("cockpit.locked_cell_glyph.size")
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_opacity(value: float) -> void:
	if is_equal_approx(opacity, value):
		return
	opacity = value
	queue_redraw()


func fill_color() -> Color:
	var color := ReplayVisuals.preview_piece_color(int(GraphicalLanguageConfigScript.number("cockpit.locked_cell_glyph.color_id")))
	color.a = opacity
	return color


func _draw() -> void:
	var unit := minf(size.x, size.y) * GraphicalLanguageConfigScript.number("cockpit.locked_cell_glyph.span_factor")
	var center := size * 0.5
	var line_width := GraphicalLanguageConfigScript.number("cockpit.locked_cell_glyph.line_width")
	var outline := get_theme_color("font_color", "Label")
	var faces := PieceThumbnailScript.cube_faces(center, unit)
	var top: PackedVector2Array = faces[0]
	var depth := Vector2(0.0, unit * PieceThumbnailScript.ISOMETRIC_DEPTH)
	var hidden_corner := top[0] + depth
	for corner in [top[0], top[1] + depth, top[3] + depth]:
		draw_line(hidden_corner, corner, outline, line_width, true)
	PieceThumbnailScript.draw_cube_faces(self, faces, fill_color(), outline, line_width)
