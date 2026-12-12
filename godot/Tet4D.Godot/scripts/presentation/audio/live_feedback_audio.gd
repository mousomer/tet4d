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
var _wave_identity: Array = []
var _last_wave := -1
var _cleanup_pending: Dictionary = {}
var _wave_rng := RandomNumberGenerator.new()


func configure(config: Dictionary) -> bool:
	_wave_identity.clear()
	_cleanup_pending.clear()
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
	if _policy.has("completion_wave"):
		var cue: String = _policy.completion_wave.cue
		var wave_stream = _make_stream(config.events[cue])
		if wave_stream == null:
			_streams.clear()
			_diagnostic = "audio_buffer_unavailable"
			return false
		_streams[cue] = wave_stream
		_wave_rng.seed = int(_policy.completion_wave.seed)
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
		_wave_identity.clear()
		_cleanup_pending.clear()
		stop_all()
	else:
		for voice in _voices:
			voice.player.volume_db = linear_to_db(_gain)


# Injected clock is for deterministic presentation-policy tests only.
# Consume identity before suppression; unmute/resume never replays old batches.
func consume(events: Array, now_usec: int = -1, synchronize_completion: bool = false) -> Array:
	if _disposed or not _ready_audio or events.is_empty() or not _valid_batch(events):
		return []
	var first: Dictionary = events[0]
	if first.owner != _owner or first.generation < _floor_generation or first.generation < _seen_generation:
		return []
	if first.generation == _seen_generation and first.attempt <= _last_attempt:
		return []
	_seen_generation = first.generation
	_last_attempt = first.attempt
	for event in events:
		if event.kind in ["piece_locked", "layers_completed", "game_over"]:
			_wave_identity.clear()
			_cleanup_pending.clear()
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
	if not primary.is_empty():
		if synchronize_completion and primary.kind == "layers_completed" and _policy.has("completion_wave"):
			_wave_identity = [first.owner, first.generation, first.attempt]
			_last_wave = -1
		elif _play(primary, now):
			played.append(_policy.event_map[primary.kind].cue)
	if primary.is_empty() or primary.kind != _policy.terminal_kind:
		for event in secondary:
			if synchronize_completion and event.kind == "board_cleared":
				_cleanup_pending = {"identity": [first.owner, first.generation, first.attempt], "event": event.duplicate(true)}
			elif _play(event, now): played.append(_policy.event_map[event.kind].cue)
	return played


func _silent(event: Dictionary) -> bool:
	return event.kind in _policy.silent_origins.get(event.origin, []) or event.command in _policy.silent_commands.get(event.origin, [])


func _play(event: Dictionary, now: int, override_entry: Dictionary = {}, pitch: float = 1.0) -> bool:
	var entry: Dictionary = _policy.event_map[event.kind] if override_entry.is_empty() else override_entry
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
	slot.player.pitch_scale = pitch
	slot.priority = int(entry.priority)
	slot.cue = cue
	slot.player.play()
	_last_played[cue] = now
	return true


func play_completion_wave(identity: Array, wave: int, phase: float) -> bool:
	if identity != _wave_identity or wave <= _last_wave or not _ready_audio or _disposed or not is_finite(phase) or phase < 0.0 or phase > 1.0: return false
	_last_wave = wave
	if _muted or _gain <= 0.0: return false
	var spec: Dictionary = _policy.completion_wave
	var step := mini(spec.semitones.size() - 1, floori(phase * (spec.semitones.size() - 1)))
	var cents := _wave_rng.randf_range(-float(spec.detune_cents), float(spec.detune_cents))
	# Octave and cent conversions are acoustic units, not tuning constants.
	var pitch := pow(2.0, float(spec.semitones[step]) / 12.0 + cents / 1200.0)
	var entry: Dictionary = _policy.event_map.layers_completed.duplicate(true)
	entry.cue = spec.cue
	entry.minimum_interval_ms = spec.minimum_interval_ms
	return _play({"kind": "layers_completed", "origin": "presentation", "command": "completion_wave"}, Time.get_ticks_usec(), entry, pitch)


func finish_completion(identity: Array) -> bool:
	if _cleanup_pending.is_empty() or _cleanup_pending.identity != identity: return false
	var event: Dictionary = _cleanup_pending.event
	_cleanup_pending.clear()
	if _muted or _gain <= 0.0 or not _ready_audio or _disposed: return false
	return _play(event, Time.get_ticks_usec())


func stop_all() -> void:
	for voice in _voices:
		voice.player.stop()
		voice.player.stream = null
		voice.cue = ""
		voice.priority = 0


func _on_feedback_cancelled(generation: int, reason: String) -> void:
	_wave_identity.clear()
	_cleanup_pending.clear()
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
	var samples := PackedFloat32Array()
	var divisor := float(harmonics.size())
	if spec.has("texture"):
		samples = _texture_samples(spec.texture, frames, rate)
		if samples.size() != frames: return null
		divisor = 0.0
		for sample in samples: divisor = maxf(divisor, absf(sample))
		if divisor <= 0.0: return null
	var attack := float(spec.get("attack_ms", _policy.attack_ms))
	var release := float(spec.get("release_ms", _policy.release_ms))
	for index in frames:
		var time := float(index) / rate
		var remaining := float(frames - index - 1) / rate
		var envelope := minf(1.0, minf(time * 1000.0 / attack, remaining * 1000.0 / release))
		var value := 0.0
		if samples.is_empty():
			for harmonic in harmonics:
				value += sin(TAU * float(spec.frequency_hz) * float(harmonic) * time)
		else:
			value = samples[index]
		bytes.encode_s16(index * 2, roundi(32767.0 * float(spec.amplitude) * envelope * value / divisor))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream


# Bounded offline cache synthesis. Only this cue-local generator draws noise;
# no global random functions, native state or gameplay RNG are involved.
func _texture_samples(texture: Dictionary, frames: int, rate: int) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	if samples.resize(frames) != OK: return PackedFloat32Array()
	var noise := RandomNumberGenerator.new()
	noise.seed = int(texture.seed)
	for burst in texture.noise_bursts:
		var first := floori(float(burst.at_ms) * rate / 1000.0)
		var count := ceili(float(burst.duration_ms) * rate / 1000.0)
		var low := 0.0
		var high := 0.0
		var low_alpha := 1.0 - exp(-TAU * float(burst.low_cut_hz) / rate)
		var high_alpha := 1.0 - exp(-TAU * float(burst.high_cut_hz) / rate)
		for index in range(first, mini(frames, first + count)):
			var age_ms := float(index - first) * 1000.0 / rate
			var remaining_ms := float(first + count - index - 1) * 1000.0 / rate
			if burst.has("low_cut_to_hz"):
				var progress := age_ms / float(burst.duration_ms)
				low_alpha = 1.0 - exp(-TAU * _swept_cutoff(float(burst.low_cut_hz), float(burst.low_cut_to_hz), progress) / rate)
				high_alpha = 1.0 - exp(-TAU * _swept_cutoff(float(burst.high_cut_hz), float(burst.high_cut_to_hz), progress) / rate)
			var source := noise.randf_range(-1.0, 1.0)
			low += low_alpha * (source - low)
			high += high_alpha * (source - high)
			var envelope := minf(1.0, minf(age_ms / burst.attack_ms, remaining_ms / burst.release_ms))
			samples[index] += (high - low) * envelope * exp(-age_ms / burst.decay_ms) * float(burst.gain)
	for fragment in texture.resonances:
		var first := floori(float(fragment.at_ms) * rate / 1000.0)
		var count := ceili(float(fragment.duration_ms) * rate / 1000.0)
		var phase := 0.0
		for index in range(first, mini(frames, first + count)):
			var time := float(index - first) / rate
			# Component end is tapered by its configured decay and cue envelope.
			var remaining := float(first + count - index - 1) / rate
			var tail := minf(1.0, remaining * 1000.0 / float(fragment.decay_ms))
			var angle := TAU * float(fragment.frequency_hz) * time
			if fragment.has("glide_to_hz"):
				angle = phase
				var progress := minf(1.0, time * 1000.0 / float(fragment.glide_ms))
				phase += TAU * float(fragment.frequency_hz) * pow(float(fragment.glide_to_hz) / float(fragment.frequency_hz), progress) / rate
			samples[index] += sin(angle) * exp(-time * 1000.0 / fragment.decay_ms) * tail * float(fragment.gain)
	return samples


# Zero cutoff is DC removal disabled; interpolate linearly only for that endpoint.
func _swept_cutoff(start: float, finish: float, progress: float) -> float:
	if start == 0.0 or finish == 0.0: return lerpf(start, finish, progress)
	return start * pow(finish / start, progress)


func _valid_texture(texture, duration: float, rate: float) -> bool:
	if not texture is Dictionary or typeof(texture.get("name")) != TYPE_STRING:
		return false
	if not _number(texture.get("seed")) or texture.seed < 0 or float(texture.seed) != floorf(float(texture.seed)):
		return false
	for key in ["noise_bursts", "resonances"]:
		if not texture.get(key) is Array: return false
	if texture.noise_bursts.is_empty() and texture.resonances.is_empty(): return false
	for component in texture.noise_bursts + texture.resonances:
		if not component is Dictionary: return false
		for key in ["at_ms", "gain"]:
			if not _number(component.get(key)) or component[key] < 0.0: return false
		if component.at_ms >= duration or component.gain > 1.0: return false
		for key in ["duration_ms", "decay_ms"]:
			if not _positive(component.get(key)): return false
	for burst in texture.noise_bursts:
		for key in ["attack_ms", "release_ms", "high_cut_hz"]:
			if not _positive(burst.get(key)): return false
		if not _number(burst.get("low_cut_hz")) or burst.low_cut_hz < 0.0 or burst.low_cut_hz >= burst.high_cut_hz or burst.high_cut_hz >= rate / 2.0:
			return false
		if burst.has("low_cut_to_hz") != burst.has("high_cut_to_hz"): return false
		if burst.has("low_cut_to_hz"):
			if not _number(burst.low_cut_to_hz) or burst.low_cut_to_hz < 0.0 or not _positive(burst.high_cut_to_hz) or burst.low_cut_to_hz >= burst.high_cut_to_hz or burst.high_cut_to_hz >= rate / 2.0: return false
	for fragment in texture.resonances:
		if fragment.has("glide_to_hz") != fragment.has("glide_ms"): return false
		if fragment.has("glide_to_hz") and (not _positive(fragment.glide_to_hz) or fragment.glide_to_hz >= rate / 2.0 or not _positive(fragment.glide_ms)): return false
		if not _positive(fragment.get("frequency_hz")) or fragment.frequency_hz >= rate / 2.0: return false
	return true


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
	if policy.has("completion_wave"):
		var wave = policy.completion_wave
		if not wave is Dictionary or typeof(wave.get("cue")) != TYPE_STRING or not config.events.get(wave.cue) is Dictionary or not policy.event_map.has("layers_completed"): return false
		if not wave.get("semitones") is Array or wave.semitones.is_empty(): return false
		for step in wave.semitones:
			if not _number(step): return false
		if not _number(wave.get("detune_cents")) or wave.detune_cents < 0.0 or not _number(wave.get("minimum_interval_ms")) or wave.minimum_interval_ms < 0.0: return false
		if not _number(wave.get("seed")) or wave.seed < 0.0 or float(wave.seed) != floorf(float(wave.seed)): return false
	for kind in policy.event_map:
		if typeof(kind) != TYPE_STRING: return false
	for entry in policy.event_map.values():
		if not entry is Dictionary or typeof(entry.get("cue")) != TYPE_STRING or not config.events.get(entry.cue) is Dictionary: return false
		if not _number(entry.get("priority")) or not _number(entry.get("minimum_interval_ms")) or entry.minimum_interval_ms < 0.0 or typeof(entry.get("secondary")) != TYPE_BOOL: return false
	for spec in config.events.values():
		if not spec is Dictionary: return false
		if not _positive(spec.get("frequency_hz")) or not _positive(spec.get("duration_ms")) or not _number(spec.get("amplitude")) or spec.amplitude < 0.0 or spec.amplitude > 1.0: return false
		for key in ["attack_ms", "release_ms"]:
			if spec.has(key) and not _positive(spec[key]): return false
		if spec.has("texture") and not _valid_texture(spec.texture, float(spec.duration_ms), float(policy.sample_rate_hz)):
			return false
		var harmonics = spec.get("harmonics", [1.0])
		if not harmonics is Array or harmonics.is_empty(): return false
		for ratio in harmonics:
			if not _positive(ratio) or spec.frequency_hz * ratio >= policy.sample_rate_hz / 2.0: return false
	return not policy.event_map.is_empty()
