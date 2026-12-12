extends RefCounted

class_name CompletionPopTimeline

var policy: Dictionary = {}
var geometry: Dictionary = {}
var cells: Array = []
var waves: Array = []
var survivors: Array = []
var elapsed_ms := 0.0
var reduced := false
var _wave_cursor := 0

func configure(value: Dictionary) -> bool:
	cancel()
	policy.clear()
	for key in ["wave_duration_ms", "pop_duration_ms", "peak_scale", "static_cue_ms", "static_outline_scale"]:
		if not _number(value.get(key)) or value[key] <= 0.0: return false
	if value.static_outline_scale <= 1.0 or value.peak_scale < 1.0 or not _number(value.get("brightness_gain")) or value.brightness_gain < 0.0 or value.brightness_gain > 1.0: return false
	var fall_keys := ["fall_wave_ms", "fall_duration_ms", "fall_exponent"]
	var has_fall := false
	for key in fall_keys: has_fall = has_fall or value.has(key)
	if has_fall:
		for key in fall_keys:
			if not _number(value.get(key)) or value[key] <= 0.0: return false
	policy = value.duplicate(true)
	return true

func start(source: Dictionary, reduce_motion: bool) -> bool:
	cancel()
	if policy.is_empty() or source.is_empty(): return false
	geometry = source.duplicate(true)
	reduced = reduce_motion
	var axes: Array = range(geometry.dimension)
	axes.erase(geometry.completion.gravity_axis)
	var max_rank := 0
	for axis in axes: max_rank += int(geometry.board_shape[axis]) - 1
	for cell in geometry.completion.cleared_cells:
		var rank := 0
		for axis in axes: rank += int(cell.position[axis])
		var phase := float(rank) / max_rank if max_rank > 0 else 0.0
		cells.append({"cell": cell.duplicate(true), "rank": rank, "phase": phase, "start_ms": float(policy.wave_duration_ms) * phase})
	cells.sort_custom(func(a, b):
		if a.rank != b.rank: return a.rank < b.rank
		for axis in geometry.dimension:
			if a.cell.position[axis] != b.cell.position[axis]: return a.cell.position[axis] < b.cell.position[axis]
		return false)
	for entry in cells:
		if waves.is_empty() or waves[-1].rank != entry.rank:
			waves.append({"rank": entry.rank, "phase": entry.phase, "start_ms": entry.start_ms})
	if cells.is_empty():
		cancel()
		return false
	for survivor in geometry.completion.survivors:
		if survivor.source == survivor.destination: continue
		var rank := 0
		for axis in axes: rank += int(survivor.source[axis])
		var phase := float(rank) / max_rank if max_rank > 0 else 0.0
		survivors.append({"survivor": survivor, "phase": phase})
	return true

func duration_ms() -> float:
	if reduced: return float(policy.static_cue_ms)
	var duration := float(policy.wave_duration_ms) + float(policy.pop_duration_ms)
	if not survivors.is_empty() and policy.has("fall_wave_ms"):
		duration += float(policy.fall_wave_ms) + float(policy.fall_duration_ms)
	return duration

func survivor_progress(entry: Dictionary) -> float:
	if reduced: return 1.0
	if not policy.has("fall_wave_ms"): return 0.0
	var start := float(policy.wave_duration_ms) + float(policy.pop_duration_ms) + float(policy.fall_wave_ms) * float(entry.phase)
	var progress := clampf((elapsed_ms - start) / float(policy.fall_duration_ms), 0.0, 1.0)
	return pow(progress, float(policy.fall_exponent))

func active() -> bool:
	return not geometry.is_empty()

func advance(delta: float) -> Array:
	if not active() or not is_finite(delta) or delta < 0.0: return []
	elapsed_ms += delta * 1000.0
	var end_ms := duration_ms()
	if elapsed_ms >= end_ms:
		cancel()
		return []
	if reduced: return []
	if elapsed_ms >= float(policy.wave_duration_ms) + float(policy.pop_duration_ms):
		_wave_cursor = waves.size()
		return []
	var due: Array = []
	while _wave_cursor < waves.size() and waves[_wave_cursor].start_ms <= elapsed_ms:
		due = [{"index": _wave_cursor, "phase": waves[_wave_cursor].phase}]
		_wave_cursor += 1
	return due

func pose(entry: Dictionary) -> Dictionary:
	if reduced: return {"visible": true, "scale": 1.0, "weight": 1.0}
	var progress := clampf((elapsed_ms - entry.start_ms) / float(policy.pop_duration_ms), 0.0, 1.0)
	var pulse := sin(PI * progress)
	return {"visible": elapsed_ms < entry.start_ms + policy.pop_duration_ms,
		"scale": 1.0 + (float(policy.peak_scale) - 1.0) * pulse,
		"weight": 1.0 + float(policy.brightness_gain) * pulse}

func cancel() -> void:
	geometry.clear()
	cells.clear()
	waves.clear()
	survivors.clear()
	elapsed_ms = 0.0
	_wave_cursor = 0

func _number(value) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value))
