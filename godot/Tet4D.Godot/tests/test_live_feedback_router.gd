extends RefCounted

const Router = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
var _failures: Array = []
var _checks := 0

func run() -> Array:
	_fixture_completions()
	_fixture_native_statuses()
	_identity_and_lifecycle()
	_malformed_receipts()
	_external_progression()
	_machine_safety()
	print("AV1 routing foundation checks: ", _checks)
	return _failures

func _fixture_completions() -> void:
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	for case in corpus.cases:
		var dimension := int(case.dimension)
		var router = Router.new()
		_check(router.begin_session(dimension, 0), "fixture session")
		var token: Dictionary = router.begin_attempt("hard_drop", "direct", "drop")
		var receipt := _receipt(dimension, 1, "hard_drop")
		receipt.lock = {"attempted": true, "completed": true, "inserted_cells": _typed_cells(case.just_locked_cells)}
		receipt.completion = {"gravity_axis": int(case.gravity_axis), "layers": _typed_coordinate(case.expected.layers),
			"cleared_cells": _typed_cells(case.expected.cleared_cells), "survivors": []}
		for survivor in case.expected.survivors:
			receipt.completion.survivors.append({"source": _typed_coordinate(survivor.source), "destination": _typed_coordinate(survivor.destination), "color_id": int(survivor.color_id)})
		var before := receipt.duplicate(true)
		var events: Array = router.consume(token, receipt, {"valid": true})
		var expected_kinds := ["piece_locked"] if case.expected.layers.is_empty() else ["piece_locked", "layers_completed"]
		_check(_kinds(events) == expected_kinds, "fixture ordered outcomes " + case.id)
		if not case.expected.layers.is_empty() and events.size() > 1:
			_check(events[1].payload == receipt.completion, "exact removed/survivor geometry forwarded " + case.id)
			for index in events.size():
				_check(events[index].ordinal == index and events[index].generation == token.generation and events[index].attempt == token.attempt, "event identity")
		_check(router.consume(token, receipt, {"valid": true}).is_empty(), "fixture consumed once")
		_check(receipt == before, "native receipt never mutated")
		if not events.is_empty():
			events[0].payload.clear()
		_check(receipt == before, "returned payload detached")

func _fixture_native_statuses() -> void:
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/native_lifecycle_expected.json"))
	var router = Router.new()
	var dimension := 0
	var revision := 0
	for observation in corpus.observations:
		if dimension != int(observation.dimension):
			dimension = int(observation.dimension)
			revision = 0
			router.begin_session(dimension, revision)
		revision += 1
		var command: String = observation.command
		var outcome: String = observation.after.last_command_status
		# Fixture adapter only: legacy 'game_over' tick status is a consumed
		# operation; the future native provider must supply explicit typed outcome.
		if outcome == "game_over": outcome = "accepted"
		var receipt := _receipt(dimension, revision, command, outcome)
		var token: Dictionary = router.begin_attempt(command, "gravity" if command == "tick" else "direct")
		var events: Array = router.consume(token, receipt, {"valid": true})
		var expected: Array = []
		if outcome == "rejected": expected = ["action_rejected"]
		elif outcome == "reset": expected = ["session_reset"]
		elif outcome == "accepted" and command.begins_with("move_"): expected = ["piece_moved"]
		elif outcome == "accepted" and command.begins_with("rotate_"): expected = ["piece_rotated"]
		_check(_kinds(events) == expected, "legacy fixture classification, no invented compound outcomes")

func _identity_and_lifecycle() -> void:
	var router = Router.new()
	router.begin_session(2, 10)
	var first: Dictionary = router.begin_attempt("move_right", "repeat", "screen_right")
	_check(router.begin_attempt("move_left", "direct").is_empty(), "serial native attempts only")
	var forged := first.duplicate(true)
	forged.command = "move_left"
	_check(router.consume(forged, _receipt(2, 11, "move_left"), {"valid": true}).is_empty(), "forged token ignored")
	var signal_batches: Array = []
	router.events_ready.connect(func(batch: Array): signal_batches.append(batch.duplicate(true)); batch.clear())
	var events: Array = router.consume(first, _receipt(2, 11, "move_right"), {"valid": true})
	_check(events.size() == 1 and signal_batches.size() == 1, "signal output detached from returned array")
	_check(events[0].origin == "repeat" and events[0].intent == "screen_right", "origin/intent preserved")
	var second: Dictionary = router.begin_attempt("move_right", "direct")
	_check(router.consume(second, _receipt(2, 11, "move_right"), {"valid": true}).is_empty(), "old native revision rejected on new attempt")
	var pending: Dictionary = router.begin_attempt("tick", "gravity")
	router.set_suspended(true)
	_check(router.consume(pending, _receipt(2, 12, "tick"), {"valid": true}).is_empty(), "suspension cancels inflight attempt")
	_check(router.begin_attempt("tick", "gravity").is_empty(), "suspended owner emits nothing")
	router.set_suspended(false)
	var current: Dictionary = router.begin_attempt("tick", "gravity")
	_check(router.consume(current, _receipt(2, 12, "tick"), {"valid": true}).is_empty(), "moving gravity tick has no movement cue")
	var old: Dictionary = router.begin_attempt("hard_drop", "direct")
	router.begin_session(2, 15)
	_check(router.consume(old, _receipt(2, 16, "hard_drop"), {"valid": true}).is_empty(), "session generation cancels old token")
	var invalid: Dictionary = router.begin_attempt("hard_drop", "direct")
	_check(router.consume(invalid, _receipt(2, 16, "hard_drop"), {"valid": false}).is_empty(), "fallback snapshot emits nothing")
	var retry: Dictionary = router.begin_attempt("hard_drop", "direct")
	_check(router.consume(retry, _receipt(2, 16, "hard_drop"), {"valid": true}).is_empty(), "snapshot-discarded revision cannot replay")
	router.dispose()
	_check(not router.begin_session(2, 0) and router.begin_attempt("move_right", "direct").is_empty(), "disposed owner cannot resurrect")
	var terminal_router = Router.new()
	terminal_router.begin_session(2, 0)
	var receipt := _receipt(2, 1, "hard_drop")
	receipt.drop = {"source": [1, -2], "destination": [1, 4], "displacement": [0, 6]}
	receipt.lock = {"attempted": true, "completed": true, "inserted_cells": []}
	receipt.post_terminal = true
	receipt.terminal_reason = "spawn_blocked"
	var token: Dictionary = terminal_router.begin_attempt("hard_drop", "direct")
	_check(_kinds(terminal_router.consume(token, receipt, {"valid": true})) == ["piece_dropped", "piece_locked", "game_over"], "compound terminal order")

func _malformed_receipts() -> void:
	for variant in ["wrong_dimension", "float_revision", "float_coordinate", "wrong_rank", "unsorted_layers", "duplicate_sources", "wrong_command", "missing_status"]:
		var router = Router.new()
		router.begin_session(2, 0)
		var token: Dictionary = router.begin_attempt("hard_drop", "direct")
		var receipt := _receipt(2, 1, "hard_drop")
		match variant:
			"wrong_dimension": receipt.dimension = 3
			"float_revision": receipt.revision = 1.0
			"float_coordinate": receipt.drop = {"source": [0.5, 0], "destination": [0, 1], "displacement": [0, 1]}
			"wrong_rank": receipt.drop = {"source": [0], "destination": [0], "displacement": [0]}
			"unsorted_layers": receipt.completion = {"gravity_axis": 1, "layers": [3, 1], "cleared_cells": [], "survivors": []}
			"duplicate_sources": receipt.completion = {"gravity_axis": 1, "layers": [1], "cleared_cells": [{"position": [0, 1], "color_id": 1}, {"position": [0, 1], "color_id": 1}], "survivors": []}
			"wrong_command": receipt.command = "tick"
			"missing_status": receipt.erase("outcome")
		_check(router.consume(token, receipt, {"valid": true}).is_empty(), "malformed receipt suppressed: " + variant)

func _external_progression() -> void:
	var router = Router.new()
	router.begin_session(4, 0)
	var token: Dictionary = router.begin_attempt("tick", "gravity")
	_check(_kinds(router.consume(token, _receipt(4, 1, "tick"), {"valid": true, "progression": {"enabled": true, "before": 10, "after": 51}})) == ["level_changed"], "uncapped queried level cue")
	token = router.begin_attempt("tick", "gravity")
	_check(router.consume(token, _receipt(4, 2, "tick"), {"valid": true, "progression": {"enabled": false, "before": 10, "after": 51}}).is_empty(), "disabled progression no cue")
	token = router.begin_attempt("tick", "gravity")
	_check(router.consume(token, _receipt(4, 3, "tick"), {"valid": true, "progression": {"enabled": true, "before": 51, "after": 51}}).is_empty(), "no cue on unchanged query")

func _machine_safety() -> void:
	var router = Router.new()
	router.begin_session(2, 0)
	router._attempt = INT64_MAX
	_check(router.begin_attempt("tick", "gravity").is_empty(), "attempt exhaustion disables feedback only")
	var other = Router.new()
	other._generation = INT64_MAX
	_check(not other.begin_session(2, 0), "generation exhaustion cannot wrap")

func _receipt(dimension: int, revision: int, command: String, outcome: String = "accepted") -> Dictionary:
	return {"contract_version": 1, "dimension": dimension, "revision": revision, "command": command, "outcome": outcome,
		"pre_terminal": false, "post_terminal": false, "terminal_reason": ""}

func _typed_coordinate(values: Array) -> Array:
	var result: Array = []
	for value in values:
		_check((value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)), "reviewed fixture exact integer")
		result.append(int(value))
	return result

func _typed_cells(values: Array) -> Array:
	var result: Array = []
	for cell in values:
		result.append({"position": _typed_coordinate(cell.position), "color_id": int(cell.color_id)})
	return result

func _kinds(events: Array) -> Array:
	var kinds: Array = []
	for event in events:
		kinds.append(event.kind)
	return kinds

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
