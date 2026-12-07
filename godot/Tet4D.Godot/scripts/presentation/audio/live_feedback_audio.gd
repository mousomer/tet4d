extends Node

class_name LiveFeedbackAudio

# Presentation only: one bounded pool, cached PCM, no native calls or event queue.
var _router
var _owner := 0
var _floor_generation := 0
var _seen_generation := 0
var _last_attempt := 0
var _policy: Dictionary = {}
var _streams: Dictionary = {}
var _voices: Array = []
var _last_played: Dictionary = {}
var _gain := 0.0
var _muted := true
var _ready_audio := false
var _disposed := false
var _diagnostic := "not_configured"


func configure(config: Dictionary) -> bool:
	stop_all()
	_ready_audio = false
	_streams.clear()
	for voice in _voices:
		voice.player.free()
	_voices.clear()
	if _disposed or not _valid_config(config):
		_diagnostic = "invalid_audio_configuration"
		return false
	_policy = config.godot_playback.duplicate(true)
	for entry in _policy.event_map.values():
		var cue: String = entry.cue
		if not _streams.has(cue):
			var stream = _make_stream(config.events[cue])
			if stream == null:
				_streams.clear()
				_diagnostic = "audio_buffer_unavailable"
				return false
			_streams[cue] = stream
	for index in int(_policy.voice_limit):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_voices.append({"player": player, "priority": 0, "cue": ""})
	_ready_audio = true
	_diagnostic = ""
	return true


func bind_router(router) -> void:
	if _router != null and _router.invalidated.is_connected(_on_feedback_cancelled):
		_router.invalidated.disconnect(_on_feedback_cancelled)
	stop_all()
	_router = router
	_owner = router.get_instance_id()
	_floor_generation = 0
	_seen_generation = 0
	_last_attempt = 0
	router.invalidated.connect(_on_feedback_cancelled)


func apply_settings(settings: Dictionary) -> void:
	var master = settings.get("master_volume")
	var effects = settings.get("sfx_volume")
	if not _number(master) or not _number(effects) or typeof(settings.get("mute")) != TYPE_BOOL:
		_muted = true
		stop_all()
		_diagnostic = "invalid_audio_settings"
		return
	_gain = clampf(float(master), 0.0, 1.0) * clampf(float(effects), 0.0, 1.0)
	_muted = settings.mute
	if _muted or _gain <= 0.0:
		stop_all()
	else:
		for voice in _voices:
			voice.player.volume_db = linear_to_db(_gain)


# Injected clock is for deterministic presentation-policy tests only.
# Consume identity before suppression; unmute/resume never replays old batches.
func consume(events: Array, now_usec: int = -1) -> Array:
	if _disposed or not _ready_audio or events.is_empty() or not _valid_batch(events):
		return []
	var first: Dictionary = events[0]
	if first.owner != _owner or first.generation < _floor_generation or first.generation < _seen_generation:
		return []
	if first.generation == _seen_generation and first.attempt <= _last_attempt:
		return []
	_seen_generation = first.generation
	_last_attempt = first.attempt
	if _muted or _gain <= 0.0:
		return []
	var now := Time.get_ticks_usec() if now_usec < 0 else now_usec
	var primary: Dictionary = {}
	var secondary: Array = []
	for event in events:
		if not _policy.event_map.has(event.kind) or _silent(event):
			continue
		var entry: Dictionary = _policy.event_map[event.kind]
		if entry.secondary:
			secondary.append(event)
		elif primary.is_empty() or entry.priority > _policy.event_map[primary.kind].priority:
			primary = event
	var played: Array = []
	if not primary.is_empty() and _play(primary, now):
		played.append(_policy.event_map[primary.kind].cue)
	if primary.is_empty() or primary.kind != _policy.terminal_kind:
		for event in secondary:
			if _play(event, now): played.append(_policy.event_map[event.kind].cue)
	return played


func _silent(event: Dictionary) -> bool:
	return event.kind in _policy.silent_origins.get(event.origin, []) or event.command in _policy.silent_commands.get(event.origin, [])


func _play(event: Dictionary, now: int) -> bool:
	var entry: Dictionary = _policy.event_map[event.kind]
	var cue: String = entry.cue
	var interval := float(entry.minimum_interval_ms)
	if event.kind in _policy.repeat_interval_only and event.origin != "repeat":
		interval = 0.0
	if _last_played.has(cue) and now - int(_last_played[cue]) < interval * 1000.0:
		return false
	var slot: Dictionary = {}
	for voice in _voices:
		if not voice.player.playing:
			slot = voice
			break
		if int(voice.priority) < int(entry.priority) and (slot.is_empty() or voice.priority < slot.priority):
			slot = voice
	if slot.is_empty(): return false
	slot.player.stop()
	slot.player.stream = _streams[cue]
	slot.player.volume_db = linear_to_db(_gain)
	slot.priority = int(entry.priority)
	slot.cue = cue
	slot.player.play()
	_last_played[cue] = now
	return true


func stop_all() -> void:
	for voice in _voices:
		voice.player.stop()
		voice.player.stream = null
		voice.cue = ""
		voice.priority = 0


func _on_feedback_cancelled(generation: int, reason: String) -> void:
	_floor_generation = generation
	_last_played.clear()
	stop_all()
	if reason == "disposed":
		_disposed = true


func _exit_tree() -> void:
	stop_all()
	if _router != null and _router.invalidated.is_connected(_on_feedback_cancelled):
		_router.invalidated.disconnect(_on_feedback_cancelled)
	_router = null
	_streams.clear()
	_disposed = true


func diagnostic() -> String:
	return _diagnostic


func _make_stream(spec: Dictionary):
	var rate := int(_policy.sample_rate_hz)
	var frame_count := rate * float(spec.duration_ms) / 1000.0
	if not is_finite(frame_count) or frame_count >= float(INT64_MAX) / 2.0: return null
	var frames := ceili(frame_count)
	var bytes := PackedByteArray()
	# Two bytes per signed PCM16 sample; encoder range belongs to the format.
	if frames <= 0 or frames > INT64_MAX / 2 or bytes.resize(frames * 2) != OK:
		return null
	var harmonics: Array = spec.get("harmonics", [1.0])
	for index in frames:
		var time := float(index) / rate
		var remaining := float(frames - index - 1) / rate
		var envelope := minf(1.0, minf(time * 1000.0 / _policy.attack_ms, remaining * 1000.0 / _policy.release_ms))
		var value := 0.0
		for harmonic in harmonics:
			value += sin(TAU * float(spec.frequency_hz) * float(harmonic) * time)
		bytes.encode_s16(index * 2, roundi(32767.0 * float(spec.amplitude) * envelope * value / harmonics.size()))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream


func _valid_batch(events: Array) -> bool:
	var first = events[0]
	if not first is Dictionary: return false
	for index in events.size():
		var event = events[index]
		if not event is Dictionary: return false
		for key in ["owner", "generation", "attempt", "ordinal"]:
			if typeof(event.get(key)) != TYPE_INT: return false
		for key in ["kind", "origin", "command"]:
			if typeof(event.get(key)) != TYPE_STRING: return false
		if event.owner != first.owner or event.generation != first.generation or event.attempt != first.attempt or event.ordinal != index or event.attempt <= 0:
			return false
	return true


func _number(value) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value))


func _positive(value) -> bool:
	return _number(value) and float(value) > 0.0


func _valid_config(config: Dictionary) -> bool:
	if not config.get("events") is Dictionary or not config.get("godot_playback") is Dictionary:
		return false
	var policy: Dictionary = config.godot_playback
	for key in ["sample_rate_hz", "attack_ms", "release_ms", "voice_limit"]:
		if not _positive(policy.get(key)): return false
	for key in ["sample_rate_hz", "voice_limit"]:
		if float(policy[key]) != floorf(float(policy[key])): return false
	for key in ["event_map", "silent_origins", "silent_commands"]:
		if not policy.get(key) is Dictionary: return false
	if not policy.get("repeat_interval_only") is Array or typeof(policy.get("terminal_kind")) != TYPE_STRING:
		return false
	for key in ["silent_origins", "silent_commands"]:
		for origin in policy[key]:
			if typeof(origin) != TYPE_STRING or not policy[key][origin] is Array: return false
			for token in policy[key][origin]:
				if typeof(token) != TYPE_STRING: return false
	for kind in policy.repeat_interval_only:
		if typeof(kind) != TYPE_STRING or not policy.event_map.has(kind): return false
	if not policy.event_map.has(policy.terminal_kind): return false
	for kind in policy.event_map:
		if typeof(kind) != TYPE_STRING: return false
	for entry in policy.event_map.values():
		if not entry is Dictionary or typeof(entry.get("cue")) != TYPE_STRING or not config.events.get(entry.cue) is Dictionary: return false
		if not _number(entry.get("priority")) or not _number(entry.get("minimum_interval_ms")) or entry.minimum_interval_ms < 0.0 or typeof(entry.get("secondary")) != TYPE_BOOL: return false
		var spec: Dictionary = config.events[entry.cue]
		if not _positive(spec.get("frequency_hz")) or not _positive(spec.get("duration_ms")) or not _number(spec.get("amplitude")) or spec.amplitude < 0.0 or spec.amplitude > 1.0: return false
		var harmonics = spec.get("harmonics", [1.0])
		if not harmonics is Array or harmonics.is_empty(): return false
		for ratio in harmonics:
			if not _positive(ratio) or spec.frequency_hz * ratio >= policy.sample_rate_hz / 2.0: return false
	return not policy.event_map.is_empty()
