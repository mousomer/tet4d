extends RefCounted

class_name LiveFeedbackRouter

# Detached presentation event routing. No native mutation, gameplay math,
# timers, audio, render nodes, RNG or event history is owned here.
signal events_ready(events: Array)
signal invalidated(generation: int, reason: String)

const ExtentContract = preload("res://scripts/generated/board_extent_contract_v1.gd")
const RECEIPT_VERSION := 1
const ORIGINS := ["direct", "repeat", "gravity", "lifecycle"]
const OUTCOMES := ["accepted", "rejected", "unsupported", "reset", "configured", "configuration_failed"]

var _generation := 0
var _attempt := 0
var _dimension := 0
var _last_revision := 0
var _pending: Dictionary = {}
var _suspended := false
var _disposed := false
var _exhausted := false
var _diagnostic := ""


# Configure/reset receipt revision is an explicit baseline; old native receipts
# cannot be consumed as the new session's first command.
func begin_session(dimension: int, native_revision: int) -> bool:
	if _disposed or _exhausted:
		return false
	var spec: Dictionary = ExtentContract.mode_spec("live_%dd" % dimension)
	if spec.is_empty() or native_revision < 0:
		cancel("invalid_session")
		_dimension = 0
		return false
	cancel("session_replaced")
	if _exhausted:
		return false
	_dimension = dimension
	_last_revision = native_revision
	_suspended = false
	return true


# The caller must dispatch gameplay regardless of an empty feedback token.
# Feedback failure never rejects/retries a native command or changes cadence.
func begin_attempt(command: String, origin: String, intent: String = "") -> Dictionary:
	if _disposed or _exhausted or _suspended or _dimension == 0:
		return {}
	if not _pending.is_empty():
		_diagnostic = "mutation_already_pending"
		return {}
	if command.is_empty() or origin not in ORIGINS:
		_diagnostic = "invalid_attempt"
		return {}
	if _attempt == INT64_MAX:
		_exhausted = true
		cancel("attempt_exhausted")
		return {}
	_attempt += 1
	_pending = {"owner": get_instance_id(), "generation": _generation,
		"attempt": _attempt, "dimension": _dimension, "command": command,
		"origin": origin, "intent": intent}
	return _pending.duplicate(true)


# observation.valid must reflect successful snapshot parsing. Progression,
# when present, is an external authoritative query result, never computed here.
func consume(token: Dictionary, receipt: Dictionary, observation: Dictionary) -> Array:
	if _disposed or _exhausted or _suspended or _pending.is_empty() or token != _pending:
		return []
	_pending.clear()
	if not _valid_common(receipt, token):
		cancel("receipt_invalid_or_stale")
		return []
	# Burn even a discarded receipt: snapshot/payload failure must never make
	# that native transition reusable on a later attempt.
	_last_revision = receipt.revision
	if observation.get("valid") != true or typeof(observation.get("valid")) != TYPE_BOOL:
		cancel("snapshot_invalid")
		return []
	if not _valid_payloads(receipt):
		cancel("payload_invalid")
		return []
	var events: Array = []
	if receipt.outcome == "rejected":
		_append(events, token, receipt, "action_rejected", {})
	elif receipt.outcome == "accepted":
		if str(receipt.command).begins_with("move_") or receipt.command == "soft_drop":
			_append(events, token, receipt, "piece_moved", {})
		elif str(receipt.command).begins_with("rotate_"):
			_append(events, token, receipt, "piece_rotated", {})
		if not receipt.get("drop", {}).is_empty():
			_append(events, token, receipt, "piece_dropped", receipt.drop)
		if bool(receipt.get("lock", {}).get("completed", false)):
			_append(events, token, receipt, "piece_locked", receipt.lock)
		if bool(receipt.get("hold", {}).get("accepted", false)):
			_append(events, token, receipt, "piece_held", receipt.hold)
		if not receipt.get("completion", {}).get("layers", []).is_empty():
			_append(events, token, receipt, "layers_completed", receipt.completion)
			if receipt.completion.get("board_cleared", false):
				_append(events, token, receipt, "board_cleared", {"cleanup_bonus": receipt.completion.cleanup_bonus})
		var progression = observation.get("progression", {})
		if not _valid_progression(progression):
			cancel("progression_invalid")
			return []
		if not progression.is_empty() and progression.enabled and progression.after > progression.before:
			_append(events, token, receipt, "level_changed", progression)
	elif receipt.outcome in ["reset", "configured"]:
		_append(events, token, receipt, "session_reset", {})
	elif receipt.outcome == "configuration_failed":
		cancel("configuration_failed")
		return []
	if not receipt.pre_terminal and receipt.post_terminal:
		_append(events, token, receipt, "game_over", {"reason": receipt.terminal_reason})
	if not events.is_empty():
		events_ready.emit(events.duplicate(true))
	return events


func cancel(reason: String) -> void:
	_pending.clear()
	_attempt = 0
	_diagnostic = reason
	if _generation == INT64_MAX:
		_exhausted = true
		_dimension = 0
	else:
		_generation += 1
	invalidated.emit(_generation, reason)


func set_suspended(suspended: bool) -> void:
	if _suspended == suspended:
		return
	_suspended = suspended
	if suspended:
		cancel("suspended")


func dispose() -> void:
	if _disposed:
		return
	cancel("disposed")
	_disposed = true
	_dimension = 0


func diagnostic() -> String:
	return _diagnostic


func _valid_common(receipt: Dictionary, token: Dictionary) -> bool:
	for key in ["contract_version", "dimension", "revision"]:
		if typeof(receipt.get(key)) != TYPE_INT:
			return false
	if receipt.contract_version != RECEIPT_VERSION or receipt.dimension != _dimension or receipt.revision <= _last_revision:
		return false
	if typeof(receipt.get("command")) != TYPE_STRING or receipt.command != token.command:
		return false
	if typeof(receipt.get("outcome")) != TYPE_STRING or receipt.outcome not in OUTCOMES:
		return false
	return typeof(receipt.get("pre_terminal")) == TYPE_BOOL and typeof(receipt.get("post_terminal")) == TYPE_BOOL and typeof(receipt.get("terminal_reason")) == TYPE_STRING


func _valid_payloads(receipt: Dictionary) -> bool:
	for key in ["drop", "lock", "hold", "completion"]:
		if receipt.has(key) and not receipt[key] is Dictionary:
			return false
	var drop: Dictionary = receipt.get("drop", {})
	if not drop.is_empty():
		for key in ["source", "destination", "displacement"]:
			if not _coordinate(drop.get(key)):
				return false
	var lock_data: Dictionary = receipt.get("lock", {})
	if not lock_data.is_empty():
		if typeof(lock_data.get("attempted")) != TYPE_BOOL or typeof(lock_data.get("completed")) != TYPE_BOOL or not _cells(lock_data.get("inserted_cells")):
			return false
	var hold_data: Dictionary = receipt.get("hold", {})
	if not hold_data.is_empty() and typeof(hold_data.get("accepted")) != TYPE_BOOL:
		return false
	return _valid_completion(receipt.get("completion", {}))


func _valid_completion(completion: Dictionary) -> bool:
	if completion.is_empty():
		return true
	if typeof(completion.get("gravity_axis")) != TYPE_INT or completion.gravity_axis < 0 or completion.gravity_axis >= _dimension:
		return false
	if not completion.get("layers") is Array or not _cells(completion.get("cleared_cells")) or not completion.get("survivors") is Array:
		return false
	var capacity: int = ExtentContract.mode_spec("live_%dd" % _dimension).native_maximum_cells
	if completion.survivors.size() + completion.cleared_cells.size() > capacity:
		return false
	if completion.has("board_cleared") or completion.has("cleanup_bonus"):
		if typeof(completion.get("board_cleared")) != TYPE_BOOL or typeof(completion.get("cleanup_bonus")) != TYPE_INT or completion.cleanup_bonus < 0: return false
		if completion.board_cleared and (completion.layers.is_empty() or not completion.survivors.is_empty()): return false
		if not completion.board_cleared and completion.cleanup_bonus != 0: return false
	var previous := -1
	for layer in completion.layers:
		if typeof(layer) != TYPE_INT or layer <= previous:
			return false
		previous = layer
	var sources: Dictionary = {}
	var destinations: Dictionary = {}
	for cell in completion.cleared_cells:
		var key := str(cell.position)
		if sources.has(key):
			return false
		sources[key] = true
	for survivor in completion.survivors:
		if not survivor is Dictionary or not _coordinate(survivor.get("source")) or not _coordinate(survivor.get("destination")) or typeof(survivor.get("color_id")) != TYPE_INT:
			return false
		var source_key := str(survivor.source)
		var destination_key := str(survivor.destination)
		if sources.has(source_key) or destinations.has(destination_key):
			return false
		sources[source_key] = true
		destinations[destination_key] = true
	return true


func _cells(value) -> bool:
	if not value is Array:
		return false
	var capacity: int = ExtentContract.mode_spec("live_%dd" % _dimension).native_maximum_cells
	if value.size() > capacity:
		return false
	var seen: Dictionary = {}
	for cell in value:
		if not cell is Dictionary or not _coordinate(cell.get("position")) or typeof(cell.get("color_id")) != TYPE_INT:
			return false
		var key := str(cell.position)
		if seen.has(key):
			return false
		seen[key] = true
	return true


func _coordinate(value) -> bool:
	if not value is Array or value.size() != _dimension:
		return false
	for axis in value:
		if typeof(axis) != TYPE_INT:
			return false
	return true


func _valid_progression(value) -> bool:
	if not value is Dictionary:
		return false
	if value.is_empty():
		return true
	return typeof(value.get("enabled")) == TYPE_BOOL and typeof(value.get("before")) == TYPE_INT and typeof(value.get("after")) == TYPE_INT and value.before > 0 and value.after > 0


func _append(events: Array, token: Dictionary, receipt: Dictionary, kind: String, payload: Dictionary) -> void:
	events.append({"owner": token.owner, "generation": token.generation,
		"attempt": token.attempt, "ordinal": events.size(), "dimension": token.dimension,
		"revision": receipt.revision, "kind": kind, "command": token.command,
		"intent": token.intent, "origin": token.origin, "payload": payload.duplicate(true)})
