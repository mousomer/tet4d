extends RefCounted

const Model = preload("res://scripts/presentation/feedback/live_completion_geometry.gd")
const Router = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const Fixture = preload("res://tests/test_live_feedback_router.gd")
var _failures: Array = []
var _checks := 0

func run() -> Array:
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	var loader = Fixture.new()
	for case in corpus.cases:
		var d := int(case.dimension)
		var shape: Array = loader._typed_coordinate(case.shape)
		var router = Router.new()
		router.begin_session(d, 0)
		var model = Model.new()
		model.bind_router(router)
		var token: Dictionary = router.begin_attempt("hard_drop", "direct")
		var receipt: Dictionary = loader._receipt(d, 1, "hard_drop")
		var expected := {"gravity_axis": int(case.gravity_axis), "layers": loader._typed_coordinate(case.expected.layers),
			"cleared_cells": loader._typed_cells(case.expected.cleared_cells), "survivors": []}
		for cell in case.expected.survivors:
			expected.survivors.append({"source": loader._typed_coordinate(cell.source), "destination": loader._typed_coordinate(cell.destination), "color_id": int(cell.color_id)})
		receipt.completion = expected.duplicate(true)
		receipt.lock = {"attempted": true, "completed": true, "inserted_cells": loader._typed_cells(case.just_locked_cells)}
		var events: Array = router.consume(token, receipt, {"valid": true})
		model.consume(events, shape)
		if expected.layers.is_empty():
			_check(model.snapshot().is_empty(), "no fabricated geometry " + case.id)
			model.dispose()
			continue
		var bases := [Basis4D.identity()]
		if d == 4:
			bases.append(Basis4D.from_slots([-4, 2, -3, 1]))
			bases.append(Basis4D.from_slots([3, 2, 1, -4]))
		for basis in bases:
			var view: Dictionary = model.snapshot(basis)
			_check(not view.is_empty(), "completion retained " + case.id)
			if view.is_empty(): continue
			_check(view.completion.layers == expected.layers and view.board_shape == shape, "canonical layer/shape preserved")
			for i in expected.cleared_cells.size():
				var cell: Dictionary = view.completion.cleared_cells[i]
				_check(cell.position == expected.cleared_cells[i].position and cell.color_id == expected.cleared_cells[i].color_id, "exact removed identity/color including just-locked cells")
				_check(_round_trip(cell.presentation, shape, basis) == cell.position, "signed projection preserves removed cell")
			for i in expected.survivors.size():
				var cell: Dictionary = view.completion.survivors[i]
				_check(cell.source == expected.survivors[i].source and cell.destination == expected.survivors[i].destination and cell.color_id == expected.survivors[i].color_id, "exact survivor provenance including overlap/unaffected")
				_check(_round_trip(cell.presentation_source, shape, basis) == cell.source and _round_trip(cell.presentation_destination, shape, basis) == cell.destination, "signed source/destination round trip")
		var saved: Dictionary = model.snapshot()
		model.consume(events, shape)
		_check(model.snapshot() == saved, "duplicate read cannot create another transition")
		var detached: Dictionary = model.snapshot()
		detached.completion.cleared_cells.clear()
		events[-1].payload.clear()
		_check(model.snapshot() == saved, "reads and event inputs detached")
		model.consume([{"owner": router.get_instance_id(), "generation": router._generation, "attempt": token.attempt + 1, "dimension": d, "kind": "piece_locked"}], shape)
		_check(model.snapshot().is_empty(), "next transition replaces old completion")
		model.consume(events, shape)
		_check(model.snapshot().is_empty(), "stale transition cannot restore geometry")
		router.cancel("pause")
		_check(model.snapshot().is_empty(), "lifecycle clears retained geometry")
		# Fresh routed outcome with invalid presentation bounds is safely dropped.
		var bad := saved.duplicate(true)
		bad["kind"] = "layers_completed"
		bad["payload"] = expected.duplicate(true)
		bad.generation = router._generation
		bad.attempt += 2
		bad.payload.cleared_cells[0].position[0] = shape[0]
		model.consume([bad], shape)
		_check(model.snapshot().is_empty(), "out-of-bounds presentation input suppressed")
		model.dispose()
	print("AV3 geometry assertions: ", _checks)
	return _failures

func _round_trip(mapped: Dictionary, shape: Array, basis) -> Array:
	if shape.size() == 4: return basis.canonical_coordinate(mapped.layer_index, mapped.visible_cell_3d, shape)
	return mapped.visible_cell_3d.slice(0, shape.size())

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
