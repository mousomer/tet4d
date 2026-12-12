extends RefCounted

class_name BoardPresentationModel

const ProjectionLayoutScript = preload("res://scripts/presentation/projection_layout.gd")
const CameraRigScript = preload("res://scripts/rendering/camera_rig.gd")

var snapshot: Dictionary = {}
var projection := ProjectionLayoutScript.new()
var trace_type := ""
var dimension := 0
var is_live := false
var is_live_3d := false
var is_live_4d := false
var uses_live_exterior_cells := false


func configure(source_snapshot: Dictionary, basis = null, orientation = null, spacing_scale: float = 1.0, viewport_size: Vector2 = Vector2.ZERO) -> void:
	snapshot = source_snapshot
	trace_type = str(snapshot.get("trace_type", ""))
	dimension = int(snapshot.get("dimension", 0))
	is_live = trace_type.begins_with("live_")
	is_live_3d = trace_type == "live_3d" and dimension == 3
	is_live_4d = trace_type == "live_4d" and dimension == 4
	uses_live_exterior_cells = is_live and dimension >= 3
	# Only Live 4D is mounted on the fixed fitted camera the row correction was
	# derived for. A 4D replay shares the dimensionality but not that camera
	# contract, so it receives no correction.
	var screen_row_slope := (
		CameraRigScript.live_4d_screen_row_y_per_world_x() if is_live_4d else 0.0
	)
	projection.configure(
		snapshot,
		basis,
		orientation if is_live_4d else null,
		spacing_scale,
		screen_row_slope,
		viewport_size
	)


# Takes effect at the next configure(). The defaults are the canonical spacing.
func set_slice_spacing(gutter_scale: float, label_side_pad: float) -> void:
	projection.mapper.layer_layout.gutter_scale = gutter_scale
	projection.mapper.label_side_pad = label_side_pad


func current_bounds() -> Dictionary:
	return projection.bounds


func content_slice_boxes(include_fit_padding: bool = true) -> Array:
	return projection.content_slice_boxes(include_fit_padding)


func render_world_position(coordinates: Array) -> Vector3:
	return projection.oriented_world_position(coordinates)


func render_cell_world_position(coordinates: Array) -> Vector3:
	return projection.oriented_cell_world_position(coordinates)


func render_active_world_position(coordinates: Array) -> Vector3:
	# Native spawn cells may legitimately sit above the board at negative Y.
	# Keep ordinary locked/Ghost mapping strict while preserving those active
	# coordinates through the same B -> G_D -> L -> anchor composition.
	return projection.oriented_active_world_position(coordinates)


func render_world_position_with_local_offset(coordinates: Array, local_offset: Vector3) -> Vector3:
	return projection.oriented_world_position_with_local_offset(coordinates, local_offset)


func local_render_basis() -> Basis:
	return projection.local_render_basis()


func board_shape() -> Array:
	return snapshot.get("board_shape", [])


func locked_cells() -> Array:
	return snapshot.get("locked_cells", [])


func active_cells() -> Array:
	return snapshot.get("active_cells", [])


func ghost_cells() -> Array:
	return snapshot.get("ghost_cells", [])


func active_layer_indices() -> Array:
	if dimension < 4:
		return []
	# Explorer slice inspection replaces object-following emphasis. A stale
	# selection for another hidden axis maps to no layer rather than a wrong one.
	var inspected: Dictionary = snapshot.get("inspected_slice", {})
	if not inspected.is_empty():
		if int(inspected.get("axis", -1)) != projection.mapper.slice_axis():
			return []
		for layer in range(projection.mapper.current_layer_count()):
			if projection.mapper.semantic_slice_coordinate(layer) == int(inspected.get("coordinate", -1)):
				return [layer]
		return []
	var result := []
	for cell in active_cells():
		var layer := layer_index(cell.get("position", []))
		if layer >= 0 and not result.has(layer):
			result.append(layer)
	result.sort()
	return result


# Presentation layer of a board coordinate: 0 below 4D, -1 when unmapped.
func layer_index(position: Array) -> int:
	if dimension < 4:
		return 0
	if position.size() <= 3:
		return -1
	var mapped: Dictionary = projection.mapper.presentation_coordinate(position, true)
	return int(mapped.get("layer_index", -1)) if bool(mapped.get("ok", false)) else -1


func slice_corners(layer: int) -> Array:
	return projection.slice_corners(layer)


func probe_markers() -> Array:
	return snapshot.get("probe_markers", [])


func event_markers() -> Array:
	return snapshot.get("event_markers", [])


func particles() -> Array:
	return snapshot.get("particles", [])


# Presentation-only affine path between strict cell endpoints. Ordinary live4D
# keeps gravity visible, so both endpoints share the same slice anchor.
func interpolate_cell_path(source: Array, destination: Array, progress: float) -> Dictionary:
	if not is_finite(progress) or progress < 0.0 or progress > 1.0: return {"ok": false}
	var start: Dictionary = projection.mapper.decompose_cell_position(source, dimension)
	var finish: Dictionary = projection.mapper.decompose_cell_position(destination, dimension)
	if not start.get("ok", false) or not finish.get("ok", false) or start.layer_index != finish.layer_index:
		return {"ok": false}
	var from: Vector3 = projection.oriented_local_point(start.centered_local_point) + start.anchor
	var to: Vector3 = projection.oriented_local_point(finish.centered_local_point) + finish.anchor
	return {"ok": true, "world_position": from.lerp(to, progress)}


func render_continuous_point(point: Array, singleton_step: Vector3) -> Dictionary:
	var mapped: Dictionary = projection.mapper.decompose_continuous_point(point, dimension, singleton_step)
	if not mapped.get("ok", false): return mapped
	return {"ok": true, "world_position": projection.oriented_local_point(mapped.centered_local_point) + mapped.anchor}


# A fractional slice coordinate is shown as the same local point in both neighbouring
# slices, weighted by proximity, so a cell fades between slices instead of crossing the
# gap. Slices that do not exist contribute nothing, which fades a cell out past either end.
func render_continuous_layers(point: Array, singleton_step: Vector3) -> Dictionary:
	var mapped: Dictionary = projection.mapper.decompose_continuous_point(point, dimension, singleton_step)
	if not mapped.get("ok", false): return mapped
	var local: Vector3 = projection.oriented_local_point(mapped.centered_local_point)
	var count: int = projection.mapper.current_layer_count()
	if dimension != 4 or count <= 1:
		return {"ok": true, "copies": [{"world_position": local + mapped.anchor, "weight": 1.0}]}
	var scalar := float(mapped.layer_scalar)
	var copies: Array = []
	for layer in [floori(scalar), floori(scalar) + 1]:
		var weight := 1.0 - absf(scalar - float(layer))
		if layer >= 0 and layer < count and weight > 0.0:
			copies.append({"world_position": local + projection.mapper.slice_anchor(layer), "weight": weight})
	return {"ok": true, "copies": copies}


# Godot owns this descriptor; native code only evaluates its prepared arithmetic.
# Retain render_continuous_layers above as the conformance oracle.
func continuous_projection_context(singleton_step: Vector3, simple: bool) -> Dictionary:
	var mapper = projection.mapper
	var zero: Array = []
	for axis in dimension: zero.append(0.0)
	if not mapper.decompose_continuous_point(zero, dimension, singleton_step).get("ok", false): return {}
	var slots: Array = mapper._basis.slots() if dimension == 4 else ([1, 2, 0] if dimension == 2 else [1, 2, 3])
	var geometry = mapper._local_geometry
	var center := Vector3((float(geometry.local_dimensions[0]) - 1.0) * 0.5, (float(geometry.local_dimensions[1]) - 1.0) * 0.5, (float(geometry.local_dimensions[2]) - 1.0) * 0.5)
	var anchors := PackedVector3Array()
	for layer in mapper.current_layer_count() if dimension == 4 else 1:
		anchors.append(mapper.slice_anchor(layer) if dimension == 4 else Vector3.ZERO)
	var travel: Vector3 = singleton_step * mapper.slice_stride
	travel.y += travel.x * mapper.layer_layout.screen_row_y_per_world_x
	return {"slots": PackedInt32Array(slots), "shape": PackedInt32Array(projection.board_shape), "center": center, "scale": geometry.cell_size, "basis": local_render_basis(), "anchors": anchors, "travel": travel, "simple": simple}
