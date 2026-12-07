extends RefCounted

class_name LiveCompletionGeometry

const Extent = preload("res://scripts/generated/board_extent_contract_v1.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")

# One detached authoritative transition, no gameplay inference or effect queue.
var _router
var _latest: Dictionary = {}
var _identity: Array = []

func bind_router(router) -> void:
	if _router != null and _router.invalidated.is_connected(_on_invalidated):
		_router.invalidated.disconnect(_on_invalidated)
	_router = router
	_router.invalidated.connect(_on_invalidated)
	_on_invalidated(0, "bound")

func begin_transaction() -> void:
	_latest.clear()

func consume(events: Array, shape: Array) -> void:
	if events.is_empty() or _router == null: return
	var first: Dictionary = events[0]
	if first.get("owner") != _router.get_instance_id() or first.get("generation") != _router._generation: return
	var identity := [first.owner, first.generation, first.attempt]
	if identity == _identity: return
	if not _identity.is_empty() and first.generation == _identity[1] and first.attempt < _identity[2]: return
	_identity = identity
	_latest.clear()
	if shape.size() != first.get("dimension"): return
	var extents: Array = []
	for extent in shape:
		if (typeof(extent) != TYPE_INT and typeof(extent) != TYPE_FLOAT) or not is_finite(float(extent)) or extent <= 0 or extent > Extent.mode_spec("live_%dd" % shape.size()).native_maximum_cells or float(extent) != floorf(float(extent)): return
		extents.append(int(extent))
	shape = extents
	for event in events:
		if event.get("kind") != "layers_completed": continue
		var payload: Dictionary = event.payload
		for cell in payload.cleared_cells:
			if not _inside(cell.position, shape) or cell.position[payload.gravity_axis] not in payload.layers: return
		for survivor in payload.survivors:
			if not _inside(survivor.source, shape) or not _inside(survivor.destination, shape): return
		_latest = {"owner": first.owner, "generation": first.generation,
			"attempt": first.attempt, "revision": first.revision,
			"dimension": first.dimension, "board_shape": shape.duplicate(),
			"completion": payload.duplicate(true)}
		return

# Basis is applied at read time so camera/basis changes cannot corrupt cell identity.
func snapshot(basis = null) -> Dictionary:
	if _latest.is_empty(): return {}
	var result := _latest.duplicate(true)
	var shape: Array = result.board_shape
	var projection = basis if basis != null else Basis4D.identity()
	for cell in result.completion.cleared_cells:
		cell["presentation"] = _project(cell.position, shape, projection)
	for survivor in result.completion.survivors:
		survivor["presentation_source"] = _project(survivor.source, shape, projection)
		survivor["presentation_destination"] = _project(survivor.destination, shape, projection)
	return result

func dispose() -> void:
	if _router != null and _router.invalidated.is_connected(_on_invalidated):
		_router.invalidated.disconnect(_on_invalidated)
	_router = null
	_on_invalidated(0, "disposed")

# This callback only discards presentation state; it validates no gameplay rule.
# tet4d-semantic-boundary: allow display-only
func _on_invalidated(_generation: int, _reason: String) -> void:
	_latest.clear()
	_identity.clear()

func _inside(position: Array, shape: Array) -> bool:
	if position.size() != shape.size(): return false
	for axis in shape.size():
		if typeof(position[axis]) != TYPE_INT or position[axis] < 0 or position[axis] >= shape[axis]: return false
	return true

func _project(position: Array, shape: Array, basis) -> Dictionary:
	if shape.size() == 4: return basis.presentation_coordinate(position, shape)
	var cell := position.duplicate()
	var dimensions := shape.duplicate()
	if shape.size() == 2:
		cell.append(0)
		dimensions.append(1)
	return {"ok": true, "layer_index": 0, "layer_count": 1,
		"visible_cell_3d": cell, "visible_dimensions": dimensions}
