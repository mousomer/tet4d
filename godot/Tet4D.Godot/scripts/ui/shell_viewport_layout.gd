extends RefCounted

# Coordinate conversions only. Preferences, OS queries, UI application, camera
# semantics and native commands stay with their existing owners.
const MIN_SCALE_DIVISOR := 0.01
const DESIGN_MINIMUM := Vector2(640, 480)
const MENU_REFERENCE := Vector2(1280, 720)
const LIVE_REFERENCE := Vector2(1280, 800)
const MAX_WINDOW_SCALE := 2.0
const TEXT_SCALING_PATH := "res://config/shell_text_scaling.json"

static var _text_scaling: Dictionary = {}


static func available_size(canvas_size: Vector2, ui_scale: float) -> Vector2:
	return canvas_size / maxf(ui_scale, MIN_SCALE_DIVISOR)


static func local_insets(canvas_insets: Dictionary, ui_scale: float) -> Dictionary:
	var result: Dictionary = {}
	for side in ["left", "top", "right", "bottom"]:
		result[side] = float(canvas_insets.get(side, 0)) / maxf(ui_scale, MIN_SCALE_DIVISOR)
	return result


static func usable_rect(canvas_size: Vector2, canvas_insets: Dictionary, ui_scale: float, inset: float) -> Rect2:
	var margins := local_insets(canvas_insets, ui_scale)
	var origin := Vector2(margins["left"], margins["top"])
	var far := available_size(canvas_size, ui_scale) - Vector2(margins["right"], margins["bottom"])
	return Rect2(origin, (far - origin).max(Vector2.ZERO)).grow(-inset)


static func local_rect(root_rect: Rect2, local_to_root: Transform2D) -> Rect2:
	var inverse := local_to_root.affine_inverse()
	var origin: Vector2 = inverse * root_rect.position
	return Rect2(origin, inverse * root_rect.end - origin)


# Mouse relative is already in root-viewport units, before the surface's local
# transform. Do not apply window stretch a second time. Use actual render size
# including rounding, never an assumed display-density multiplier.
static func render_delta(root_delta: Vector2, local_to_root: Transform2D, logical_size: Vector2, render_size: Vector2) -> Vector2:
	if logical_size.x <= 0.0 or logical_size.y <= 0.0 or render_size.x <= 0.0 or render_size.y <= 0.0 or is_zero_approx(local_to_root.determinant()):
		return Vector2.ZERO
	var inverse := local_to_root.affine_inverse()
	var local_delta: Vector2 = inverse * root_delta - inverse * Vector2.ZERO
	return local_delta * render_size / logical_size


static func window_scale(points: Vector2, reference: Vector2, minimum: float, maximum: float = MAX_WINDOW_SCALE) -> float:
	if points.x <= 0.0 or points.y <= 0.0:
		return 1.0
	return clampf(minf(points.x / reference.x, points.y / reference.y), minimum, maximum)


static func design_resolution(pixels: Vector2, display_scale: float, menu: bool, menu_minimum: float) -> Vector2i:
	var points := pixels / maxf(display_scale, MIN_SCALE_DIVISOR)
	var factor := screen_scale(points, menu, menu_minimum)
	var logical := points / factor
	return Vector2i(int(ceilf(maxf(logical.x, DESIGN_MINIMUM.x))), int(ceilf(maxf(logical.y, DESIGN_MINIMUM.y))))


static func apparent_size(pixels: Vector2, display_scale: float, ui_scale: float, menu: bool, menu_minimum: float) -> Vector2:
	var points := pixels / maxf(display_scale, MIN_SCALE_DIVISOR)
	return points / screen_scale(points, menu, menu_minimum) / maxf(ui_scale, MIN_SCALE_DIVISOR)


# The canvas magnification for one screen kind. Gameplay keeps its linear
# growth. Menus shrink linearly below their reference down to the readable
# floor, and above it grow sublinearly, so a big window gets larger text
# without the text growing as fast as the window.
static func screen_scale(points: Vector2, menu: bool, menu_minimum: float) -> float:
	if not menu:
		return window_scale(points, LIVE_REFERENCE, 1.0, MAX_WINDOW_SCALE)
	return menu_scale(points, menu_minimum)


static func menu_scale(points: Vector2, minimum: float) -> float:
	if points.x <= 0.0 or points.y <= 0.0:
		return 1.0
	var growth: Dictionary = text_scaling().get("menu_text_growth", {})
	if growth.is_empty():
		return clampf(minf(points.x / MENU_REFERENCE.x, points.y / MENU_REFERENCE.y), minimum, 1.0)
	# Window size is measured by area (the geometric mean of both axes), so a
	# tall window enlarges text as much as an equally large wide one. Growth
	# above the reference is sublinear. The canvas never gets narrower or
	# shorter than its configured minimum, so rows still fit across, and text
	# never drops below the readable floor (menus then scroll or reflow).
	var ratio := sqrt(points.x / MENU_REFERENCE.x * points.y / MENU_REFERENCE.y)
	var scale := ratio if ratio <= 1.0 else pow(ratio, float(growth["exponent"]))
	scale = minf(scale, float(growth["maximum_scale"]))
	scale = minf(scale, points.x / float(growth["minimum_canvas_width"]))
	scale = minf(scale, points.y / float(growth["minimum_canvas_height"]))
	return maxf(scale, minimum)


# Loaded once and validated. An invalid file reports an error and turns menu
# growth off (menus then stop at their reference size, the earlier behaviour).
static func text_scaling() -> Dictionary:
	if not _text_scaling.is_empty():
		return _text_scaling
	_text_scaling = {"menu_text_growth": {}, "main_menu": {}, "settings_controls": {}}
	var file := FileAccess.open(TEXT_SCALING_PATH, FileAccess.READ)
	if file == null:
		push_error("Failed to open shell text scaling file: %s" % TEXT_SCALING_PATH)
		return _text_scaling
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Shell text scaling file must contain a JSON object: %s" % TEXT_SCALING_PATH)
		return _text_scaling
	var growth = parsed.get("menu_text_growth")
	if typeof(growth) == TYPE_DICTIONARY and _is_number(growth.get("exponent")) and _is_number(growth.get("maximum_scale")) \
			and float(growth["exponent"]) > 0.0 and float(growth["exponent"]) <= 1.0 and float(growth["maximum_scale"]) >= 1.0 \
			and _is_number(growth.get("minimum_canvas_width")) and float(growth["minimum_canvas_width"]) > 0.0 \
			and _is_number(growth.get("minimum_canvas_height")) and float(growth["minimum_canvas_height"]) > 0.0:
		_text_scaling["menu_text_growth"] = growth
	else:
		push_error("menu_text_growth needs 0 < exponent <= 1, maximum_scale >= 1 and positive minimum_canvas_width/height: %s" % TEXT_SCALING_PATH)
	var main_menu = parsed.get("main_menu")
	if typeof(main_menu) == TYPE_DICTIONARY and _is_number(main_menu.get("maximum_fill_scale")) and float(main_menu["maximum_fill_scale"]) >= 1.0:
		_text_scaling["main_menu"] = main_menu
	else:
		push_error("main_menu needs maximum_fill_scale >= 1: %s" % TEXT_SCALING_PATH)
	var controls = parsed.get("settings_controls")
	if typeof(controls) == TYPE_DICTIONARY and _is_number(controls.get("slider_track_width")) and float(controls["slider_track_width"]) > 0.0:
		_text_scaling["settings_controls"] = controls
	else:
		push_error("settings_controls needs a positive slider_track_width: %s" % TEXT_SCALING_PATH)
	return _text_scaling


static func _is_number(value) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT
