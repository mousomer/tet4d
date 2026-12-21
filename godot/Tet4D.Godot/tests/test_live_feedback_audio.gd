extends RefCounted

const Audio = preload("res://scripts/presentation/audio/live_feedback_audio.gd")
const Router = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
const Registry = preload("res://scripts/ui/settings/settings_registry.gd")
const Store = preload("res://scripts/ui/settings/settings_store.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")

# Deterministic policy sink; actual Godot players/PCM are checked separately.
class Sink extends Node:
	var playing := false
	var stream
	var volume_db := 0.0
	var pitch_scale := 1.0
	func play() -> void: playing = true
	func stop() -> void: playing = false

var _failures: Array = []
var _checks := 0

func run() -> Array:
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json")).source_files["config/audio/sfx.json"].payload
	_textures(config)
	_policy(config)
	_persistence()
	await _app(config)
	print("AV2 audio assertions: ", _checks)
	return _failures


func _textures(config: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio = Audio.new()
	tree.root.add_child(audio)
	_check(audio.configure(config), "bubble and glass texture configuration")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av2_legacy_pcm_hashes.json"))
	for cue in legacy:
		_check(audio._streams[cue].data.hex_encode().sha256_text() == legacy[cue], "legacy PCM byte compatibility " + cue)
	_check(config.events.clear == config.events.cell_pop, "clear adopts handed-off bubble-wrap recipe")
	var cached: Dictionary = {}
	for cue in audio._streams: cached[cue] = audio._streams[cue].data.duplicate()
	_check(audio.configure(config), "repeatable texture cache generation")
	for cue in cached:
		_check(audio._streams[cue].data == cached[cue], "identical private seed gives identical PCM " + cue)
	var changed := config.duplicate(true)
	changed.events.clear.texture.seed += 1
	_check(audio.configure(changed), "editable presentation-only seed")
	_check(audio._streams.clear.data != cached.clear, "seed changes bubble noise")
	_check(audio._streams.game_over.data == cached.game_over and audio._streams.move.data == cached.move, "clear seed cannot affect glass or other cues")
	for cue in ["clear", "game_over"]:
		var bytes: PackedByteArray = cached[cue]
		var peak := 0
		for index in range(0, bytes.size(), 2): peak = maxi(peak, absi(bytes.decode_s16(index)))
		_check(peak > 0 and peak <= ceili(32767.0 * float(config.events[cue].amplitude)), "normalized texture stays within authored amplitude " + cue)
		var tonal := config.duplicate(true)
		tonal.events[cue].erase("texture")
		_check(audio.configure(tonal), "tonal compatibility remains available")
		_check(audio._streams[cue].data != bytes, "requested texture replaces previous beep " + cue)
	var plain := config.duplicate(true)
	for fragment in plain.events.clear.texture.resonances:
		fragment.erase("glide_to_hz")
		fragment.erase("glide_ms")
	_check(audio.configure(plain) and audio._streams.clear.data != cached.clear, "pitch glide changes bubble PCM")
	plain = config.duplicate(true)
	for burst in plain.events.clear.texture.noise_bursts:
		burst.erase("low_cut_to_hz")
		burst.erase("high_cut_to_hz")
	_check(audio.configure(plain) and audio._streams.clear.data != cached.clear, "cutoff sweep changes bubble PCM")
	for invalid in [0.0, -1.0, INF, NAN, float(config.godot_playback.sample_rate_hz)]:
		var bad := config.duplicate(true)
		bad.events.clear.texture.resonances[0].glide_to_hz = invalid
		_check(not audio.configure(bad), "invalid glide frequency rejected")
		bad = config.duplicate(true)
		bad.events.clear.texture.noise_bursts[1].high_cut_to_hz = invalid
		_check(not audio.configure(bad), "invalid swept upper cutoff rejected")
	for invalid in [0.0, -1.0, INF, NAN]:
		var bad := config.duplicate(true)
		bad.events.clear.texture.resonances[0].glide_ms = invalid
		_check(not audio.configure(bad), "invalid glide duration rejected")
	for missing in ["glide_ms", "glide_to_hz"]:
		var bad := config.duplicate(true)
		bad.events.clear.texture.resonances[0].erase(missing)
		_check(not audio.configure(bad), "incomplete glide pair rejected")
	for missing in ["low_cut_to_hz", "high_cut_to_hz"]:
		var bad := config.duplicate(true)
		bad.events.clear.texture.noise_bursts[1].erase(missing)
		_check(not audio.configure(bad), "incomplete cutoff pair rejected")
	var bad := config.duplicate(true)
	bad.events.clear.texture.noise_bursts[1].low_cut_to_hz = bad.events.clear.texture.noise_bursts[1].high_cut_to_hz
	_check(not audio.configure(bad), "unordered cutoff endpoints rejected")
	bad = config.duplicate(true)
	bad.events.cell_pop.texture.resonances[0].glide_ms = 0
	_check(not audio.configure(bad), "unmapped reserved cue also validated")
	var malformed := config.duplicate(true)
	malformed.events.game_over.texture.resonances[0].frequency_hz = float(config.godot_playback.sample_rate_hz)
	_check(not audio.configure(malformed), "invalid shard spectrum rejected")
	malformed = config.duplicate(true)
	malformed.events.clear.texture.noise_bursts[0].decay_ms = 0
	_check(not audio.configure(malformed), "invalid grain envelope rejected")
	audio.free()

func _policy(config: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio = Audio.new()
	tree.root.add_child(audio)
	var router = Router.new()
	audio.bind_router(router)
	_check(audio.configure(config), "canonical exported SFX config accepted")
	_check(audio._voices.size() == int(config.godot_playback.voice_limit), "bounded real Godot player pool")
	for stream in audio._streams.values():
		_check(stream is AudioStreamWAV and stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate == int(config.godot_playback.sample_rate_hz), "cached typed PCM stream")
		_check(stream.data.size() > 0 and not stream.stereo, "nonempty mono PCM")
		_check(stream.data.decode_s16(0) == 0 and stream.data.decode_s16(stream.data.size() - 2) == 0, "click-free envelope endpoints")
		var nonzero := false
		for sample in range(0, stream.data.size(), 2):
			if stream.data.decode_s16(sample) != 0: nonzero = true; break
		_check(nonzero, "cue contains audible PCM energy")
	# Replace only the policy sinks so capacity never depends on wall-clock audio.
	for voice in audio._voices:
		voice.player.free()
		voice.player = Sink.new()
		audio.add_child(voice.player)
	audio.apply_settings({"master_volume": 0.8, "sfx_volume": 0.7, "mute": false})
	var batch := _batch(router, 1, ["piece_dropped", "piece_locked", "layers_completed", "level_changed"])
	_check(audio.consume(batch, 0) == ["clear", "level_up"], "clear/level aggregate without drop/lock duplicate")
	_check(audio.consume(batch, 1).is_empty(), "once-only transaction")
	_check(audio.consume(_batch(router, 2, ["piece_dropped", "piece_locked"]), 1000) == ["drop"], "hard drop suppresses lock sound")
	_check(audio.consume(_batch(router, 3, ["layers_completed", "level_changed", "game_over"]), 2000) == ["game_over"], "terminal priority suppresses other transaction cues")
	_check(audio.consume(_batch(router, 4, ["piece_moved"], "gravity", "tick"), 3000).is_empty(), "automatic movement silent")
	_check(audio.consume(_batch(router, 5, ["piece_moved", "action_rejected"], "repeat", "soft_drop"), 4000).is_empty(), "repeat soft drop entirely silent")
	audio.stop_all()
	_check(audio.consume(_batch(router, 6, ["piece_locked"], "gravity", "tick"), 5000) == ["lock"], "genuine gravity lock audible")
	_check(audio.consume(_batch(router, 7, ["action_rejected"]), 10000) == ["reject"], "rejection audible once")
	_check(audio.consume(_batch(router, 8, ["action_rejected"]), 11000).is_empty(), "quiet rejection rate limit")
	_check(audio.consume(_batch(router, 9, ["piece_moved"], "repeat"), 20000) == ["move"], "first repeat move")
	_check(audio.consume(_batch(router, 10, ["piece_moved"], "repeat"), 21000).is_empty(), "50ms configured repeat rate limit")
	_check(audio.consume(_batch(router, 11, ["piece_moved"], "repeat"), 70000) == ["move"], "repeat interval expires")
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 0.5, "mute": false})
	for voice in audio._voices:
		_check(is_equal_approx(voice.player.volume_db, linear_to_db(0.5)), "gain updates active players")
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 0.5, "mute": true})
	_check(_active(audio) == 0, "mute stops voices immediately")
	var muted := _batch(router, 12, ["game_over"])
	_check(audio.consume(muted, 80000).is_empty(), "muted batch consumed")
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	_check(audio.consume(muted, 90000).is_empty(), "unmute no replay")
	for voice in audio._voices:
		voice.player.playing = true
		voice.priority = 90
	_check(audio.consume(_batch(router, 13, ["piece_moved"]), 100000).is_empty(), "low priority cannot steal clear voices")
	_check(audio.consume(_batch(router, 14, ["game_over"]), 110000) == ["game_over"], "terminal preempts lower-priority pool")
	_check(_active(audio) == audio._voices.size(), "voice count never grows")
	router.cancel("pause")
	_check(_active(audio) == 0, "router invalidation stops every voice")
	_check(audio.consume(_batch(router, 15, ["game_over"]), 120000).is_empty(), "old generation suppressed")
	var fresh := _batch(router, 1, ["game_over"])
	fresh[0].generation = router._generation
	_check(audio.consume(fresh, 130000) == ["game_over"], "new generation sounds without backlog")
	audio.apply_settings({"master_volume": 0.0, "sfx_volume": 1.0, "mute": false})
	_check(_active(audio) == 0, "zero gain stops voices")
	var malformed := config.duplicate(true)
	malformed.godot_playback.voice_limit = 0
	_check(not audio.configure(malformed), "invalid policy safely disables audio")
	audio.free()

func _persistence() -> void:
	var registry = Registry.new()
	registry.load_from_path(Registry.REGISTRY_PATH)
	var path := "user://av2_audio_preferences_%s.json" % OS.get_process_id()
	var legacy := FileAccess.open(path, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"schema_version": Store.SCHEMA_VERSION, "settings": {"theme.name": "luminous"}}))
	legacy = null
	var store = Store.new(registry, path)
	_check(store.value("audio.master_volume") == registry.get_spec("audio.master_volume").default_value() and store.value("audio.mute") == registry.get_spec("audio.mute").default_value(), "old schema4 file receives canonical audio defaults")
	_check(store.set_value("audio.master_volume", 0.35), "master setting")
	_check(store.set_value("audio.sfx_volume", 0.45), "effects setting")
	_check(store.set_value("audio.mute", true), "mute setting")
	var restored = Store.new(registry, path)
	_check(restored.value("audio.master_volume") == 0.35 and restored.value("audio.sfx_volume") == 0.45 and restored.value("audio.mute"), "persisted audio round trip")
	var profile = Profile.from_store(registry, restored)
	var styled = profile.with_style_of(Profile.canonical_defaults())
	_check(styled.value("audio.mute") and styled.value("audio.master_volume") == 0.35, "style import preserves preferences")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _app(config: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	app.set_process(false)
	for setting_id in ["audio.master_volume", "audio.sfx_volume", "audio.mute"]:
		_check(hud._settings_screen_panel._rows_by_id.has(setting_id) and hud._settings_screen_panel._rows_by_id[setting_id].visible, "Audio control visible in global Settings")
	hud._set_onboarding_visible(false)
	var original_audio: Dictionary = hud.audio_preferences()
	var original_guide = hud._settings_store.value("interface.show_onboarding")
	hud._set_persistent_setting("interface.show_onboarding", false)
	hud._set_persistent_setting("audio.master_volume", 1.0)
	hud._set_persistent_setting("audio.sfx_volume", 1.0)
	hud._set_persistent_setting("audio.mute", false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_check(app._start_ordinary_live_mode("live_2d", false, false), "ordinary Play entry clears retained contexts")
	_check(not app._live_feedback_router._suspended, "foreground unpaused game is eligible for feedback")
	_check(app._live_feedback_audio != null and app._live_feedback_audio.diagnostic().is_empty(), "ordinary app owns configured sound")
	app.apply_presentation_profile(app._presentation_profile.with_design_state({"panel_rects": {}, "base_style_id": "av2-user-design", "base_style_name": "Audio regression"}))
	var design_before: Dictionary = app._presentation_profile.design_state()
	var before: int = app._live_bridge.live_last_transition_receipt(2).revision
	app._live_command("live_2d", "hard_drop")
	_check(app._live_bridge.live_last_transition_receipt(2).revision == before + 1, "sound never retries native mutation")
	var requested := false
	for voice in app._live_feedback_audio._voices:
		if voice.player is AudioStreamPlayer and voice.player.stream is AudioStreamWAV:
			requested = true
	_check(requested and not app._live_feedback_audio._last_played.is_empty(), "real live command requests cached Godot stream playback")
	var state_hash: String = app._live_bridge.live_state_hash(2)
	hud._set_persistent_setting("audio.mute", true)
	_check(_active(app._live_feedback_audio) == 0 and app._live_feedback_audio._muted, "settings signal mutes immediately")
	var released := true
	for voice in app._live_feedback_audio._voices:
		released = released and voice.player.stream == null
	_check(released, "mute releases every real player stream, independent of elapsed cue duration")
	_check(app._live_bridge.live_state_hash(2) == state_hash, "audio preferences preserve gameplay hash")
	_check(hud.presentation_profile().design_state() == design_before and app._presentation_profile.design_state() == design_before, "audio preferences preserve working design metadata")
	app.restore_presentation_design(Profile.canonical_defaults())
	_check(hud.audio_preferences().mute and app._live_feedback_audio._muted, "design restoration cannot unmute")
	hud._set_persistent_setting("audio.mute", false)
	_check(_active(app._live_feedback_audio) == 0, "unmute has no pending playback")
	hud._set_onboarding_visible(false)
	app._live_command("live_2d", "hard_drop")
	app._toggle_live_pause("live_2d")
	_check(_active(app._live_feedback_audio) == 0 and app._live_feedback_audio._voices.all(func(voice): return voice.player.stream == null), "pause stops and releases actual Godot players")
	for key in original_audio:
		hud._set_persistent_setting("audio." + key, original_audio[key])
	hud._set_persistent_setting("interface.show_onboarding", original_guide)
	root.queue_free()
	await tree.process_frame

	# Global audio settings belong to Game. Check the authoring surface in
	# the product that installs it, with a real live session as its context.
	var designer_root = load("res://scenes/designer_bootstrap.tscn").instantiate()
	tree.root.add_child(designer_root)
	await tree.process_frame
	await tree.process_frame
	var designer_app = designer_root.get_node("App")
	var designer_hud = designer_root.get_node("ReplayHud")
	_check(designer_app._start_ordinary_live_mode("live_2d", false, false), "Designer enters ordinary 2D Play")
	designer_hud._set_onboarding_visible(false)
	designer_app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	designer_app._sync_live_feedback_suspension()
	_check(not designer_app._live_feedback_router._suspended, "Designer ordinary play enables the same live feedback as Game")
	designer_hud._open_presentation_designer()
	_check(designer_hud._presentation_designer.full_editor_visible(), "Designer opens its live editor")
	var applicable: Array = designer_hud._presentation_designer.deterministic_snapshot().applicable_ids
	_check(not "audio.master_volume" in applicable and not "audio.sfx_volume" in applicable and not "audio.mute" in applicable, "global Audio controls excluded from appearance Designer")
	designer_root.queue_free()
	await tree.process_frame

func _batch(router, attempt: int, kinds: Array, origin: String = "direct", command: String = "hard_drop") -> Array:
	var result: Array = []
	for kind in kinds:
		result.append({"owner": router.get_instance_id(), "generation": 0, "attempt": attempt,
			"ordinal": result.size(), "kind": kind, "origin": origin, "command": command})
	return result

func _active(audio) -> int:
	var count := 0
	for voice in audio._voices:
		if voice.player.playing: count += 1
	return count

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		printerr("AV2 assertion: ", message)
