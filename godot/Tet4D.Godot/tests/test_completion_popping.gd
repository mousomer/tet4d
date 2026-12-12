extends RefCounted

const Timeline = preload("res://scripts/presentation/feedback/completion_pop_timeline.gd")
const Renderer = preload("res://scripts/rendering/trace_scene_renderer.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const Fixture = preload("res://tests/test_live_feedback_router.gd")
const Audio = preload("res://scripts/presentation/audio/live_feedback_audio.gd")
const AudioTest = preload("res://tests/test_live_feedback_audio.gd")
const Router = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
var _failures: Array = []
var _checks := 0

func run() -> Array:
	var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var config: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	for case in corpus.cases:
		var geometry := _geometry(case)
		var timeline = Timeline.new()
		_check(timeline.configure(config.completion_pop), "canonical pop config")
		var started: bool = timeline.start(geometry, false)
		_check(started == not case.expected.layers.is_empty(), "only exact completed layers animate " + case.id)
		if not started: continue
		_check(timeline.cells.size() == case.expected.cleared_cells.size(), "one intact overlay cell per authoritative removed cell")
		var last := -1
		for entry in timeline.cells:
			_check(entry.rank >= last, "stable diagonal rank order")
			last = entry.rank
			_check(entry.start_ms >= 0.0 and entry.start_ms <= config.completion_pop.wave_duration_ms, "board-normalized duration independent of cell count")
		var saved: Dictionary = timeline.geometry.duplicate(true)
		geometry.completion.cleared_cells.clear()
		_check(timeline.geometry == saved, "timeline detached from input")
		_check(timeline.advance(0.0).size() == 1, "one synchronized initial wavefront")
		_check(timeline.advance(0.0).is_empty(), "wavefront fires once")
		timeline.advance(float(config.completion_pop.pop_duration_ms) / 2000.0)
		var pose: Dictionary = timeline.pose(timeline.cells[0])
		_check(is_equal_approx(pose.scale, config.completion_pop.peak_scale) and is_equal_approx(pose.weight, 1.0 + config.completion_pop.brightness_gain), "intact expansion and hue-preserving brightness peak")
		timeline.advance(float(config.completion_pop.wave_duration_ms) / 2000.0)
		var visible := 0
		for entry in timeline.cells:
			if timeline.pose(entry).visible: visible += 1
		_check(visible > 0 and visible < timeline.cells.size(), "travelling disappearance rather than simultaneous flash")
		_check(timeline.advance(1.0).is_empty() and not timeline.active(), "finite finish with no catch-up audio")
		timeline.start(saved, true)
		_check(timeline.advance(0.0).is_empty(), "reduced motion emits no wave audio")
		for entry in timeline.cells:
			_check(timeline.pose(entry) == {"visible": true, "scale": 1.0, "weight": 1.0}, "reduced-motion static cue")
		timeline.advance(float(config.completion_pop.static_cue_ms) / 1000.0)
		_check(not timeline.active(), "static cue ends")
	for key in config.completion_pop:
		var malformed: Dictionary = config.completion_pop.duplicate(true)
		malformed[key] = NAN
		_check(not Timeline.new().configure(malformed), "invalid finite tuning rejected " + key)
	await _rendered(config, corpus)
	_audio(bundle.source_files["config/audio/sfx.json"].payload)
	await _app()
	print("AV4 popping assertions: ", _checks)
	return _failures

func _geometry(case: Dictionary) -> Dictionary:
	var loader = Fixture.new()
	var completion := {"gravity_axis": int(case.gravity_axis), "layers": loader._typed_coordinate(case.expected.layers), "cleared_cells": loader._typed_cells(case.expected.cleared_cells), "survivors": []}
	for cell in case.expected.survivors:
		completion.survivors.append({"source": loader._typed_coordinate(cell.source), "destination": loader._typed_coordinate(cell.destination), "color_id": int(cell.color_id)})
	return {"owner": 1, "generation": 1, "attempt": 1, "revision": 1, "dimension": int(case.dimension), "board_shape": loader._typed_coordinate(case.shape), "completion": completion}

func _snapshot(geometry: Dictionary) -> Dictionary:
	var locked: Array = []
	for survivor in geometry.completion.survivors:
		locked.append({"position": survivor.destination.duplicate(), "color_id": survivor.color_id})
	return {"case_id": "av4", "frame_index": 0, "dimension": geometry.dimension, "trace_type": "live_%dd" % geometry.dimension, "board_shape": JSON.parse_string(JSON.stringify(geometry.board_shape)), "locked_cells": locked, "active_cells": [], "ghost_cells": [], "particles": [], "probe_markers": [], "event_markers": []}

func _rendered(config: Dictionary, corpus: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var renderer = Renderer.new()
	tree.root.add_child(renderer)
	renderer.set_process(false)
	_check(renderer.configure_completion(config), "actual renderer configured")
	var profile = Profile.canonical_defaults().with_overrides({"accessibility.reduced_motion": false})
	renderer.apply_presentation_profile(profile)
	for case in corpus.cases:
		if case.expected.layers.is_empty(): continue
		var geometry := _geometry(case)
		var snapshot := _snapshot(geometry)
		renderer.render_snapshot(snapshot)
		_check(renderer.begin_completion(geometry), "actual overlay begins " + case.id)
		_check(renderer._completion_nodes.size() == geometry.completion.cleared_cells.size(), "cleared cells remain visibly present after native removal")
		var held := 0
		for survivor in geometry.completion.survivors:
			if survivor.source != survivor.destination: held += 1
		_check(renderer._completion_hold_nodes.size() == held, "moving survivors retain exact source and destination; unaffected remain normal")
		var hidden := 0
		for node in renderer._cell_root.get_children():
			if node.has_meta("completion_hidden"): hidden += 1
		_check(hidden == held, "no duplicate final-state survivors")
		renderer.advance_completion(0.045)
		_check(renderer._completion_nodes[0].cell_transform.basis.get_scale().abs().x > 1.0, "actual intact cell expands")
		for record in renderer._completion_nodes:
			for part in record.parts:
				# Dummy/headless RenderingServer has no instance-transform readback.
				# This assertion runs in the separate windowed acceptance invocation.
				if DisplayServer.get_name() != "headless":
					_check(part.batch.multimesh.get_instance_transform(record.instance_index).is_equal_approx(record.cell_transform * part.transform), "actual instanced geometry matches intact-cell transform")
		var elapsed: float = renderer._completion_timeline.elapsed_ms
		if geometry.dimension == 4: renderer.set_live_4d_basis(Basis4D.from_slots([-4, 2, -3, 1]), false)
		renderer.render_snapshot(snapshot)
		_check(renderer._completion_timeline.elapsed_ms == elapsed, "view/snapshot refresh cannot restart wave")
		for item in renderer._completion_nodes:
			_check(item.cell_transform.origin.is_equal_approx(renderer._presentation.render_cell_world_position(item.entry.cell.position)), "overlay follows current signed projection")
		renderer.advance_completion(1.0)
		_check(renderer.completion_visible_instances() == 0 and not renderer.completion_animated(), "overlay fully cleaned")
		for node in renderer._cell_root.get_children(): _check(not node.has_meta("completion_hidden"), "final survivors restored")
		renderer.begin_completion(geometry)
		var resources: int = renderer._completion_root.get_child_count()
		renderer.begin_completion(geometry)
		_check(renderer._completion_root.get_child_count() == resources, "pooled batches reuse geometry/materials across clears")
		_check(renderer._completion_nodes.size() + renderer._completion_hold_nodes.size() == geometry.completion.cleared_cells.size() + held, "rapid clear replaces rather than queues overlay")
		renderer.apply_presentation_profile(profile.with_overrides({"accessibility.reduced_motion": true}))
		_check(renderer.completion_visible_instances() == 0, "enabling reduced motion finishes running effect")
		renderer.begin_completion(geometry)
		_check(not renderer.completion_animated() and renderer._completion_hold_nodes.is_empty(), "reduced motion settles survivors immediately")
		renderer.advance_completion(0.04)
		for item in renderer._completion_nodes:
			_check(item.cell_transform.basis.get_scale().abs().is_equal_approx(Vector3.ONE) and item.pose.weight == 1.0, "static outlines never pulse")
		renderer.cancel_completion(2, "pause")
		_check(renderer.completion_visible_instances() == 0, "pause cancellation")
		renderer.apply_presentation_profile(profile)
	var replay := {"case_id": "av4_shared_replay_material", "frame_index": 0, "dimension": 2, "trace_type": "gameplay", "board_shape": [4, 6], "locked_cells": [{"position": [0, 0], "color_id": 1}, {"position": [1, 0], "color_id": 2}], "active_cells": [], "particles": [], "probe_markers": [], "event_markers": []}
	renderer.render_snapshot(replay)
	var replay_cells: Array = renderer._cell_root.get_children()
	_check(replay_cells[0].get_child(0).material_override == replay_cells[1].get_child(0).material_override, "replay retains the original shared fallback material")
	renderer.queue_free()
	await tree.process_frame

func _audio(config: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio = Audio.new()
	tree.root.add_child(audio)
	var router = Router.new()
	audio.bind_router(router)
	_check(audio.configure(config), "wave audio config")
	for voice in audio._voices:
		voice.player.free()
		voice.player = AudioTest.Sink.new()
		audio.add_child(voice.player)
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	var helper = AudioTest.new()
	var batch: Array = helper._batch(router, 1, ["piece_locked", "layers_completed"])
	var identity := [batch[0].owner, batch[0].generation, batch[0].attempt]
	_check(audio.consume(batch, 0, true).is_empty(), "animated clear suppresses duplicate aggregate impact")
	_check(audio.play_completion_wave(identity, 0, 0.0), "first wave bubble")
	_check(not audio.play_completion_wave(identity, 0, 0.0), "no duplicate wave voice")
	_check(audio.play_completion_wave(identity, 1, 1.0), "last wave bubble")
	_check(audio._voices[1].player.pitch_scale > audio._voices[0].player.pitch_scale, "configured rising pitch ladder")
	for index in range(2, 20): audio.play_completion_wave(identity, index, 1.0)
	_check(audio._voices.size() == int(config.godot_playback.voice_limit), "bounded pool under many wavefronts")
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": true})
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	_check(not audio.play_completion_wave(identity, 21, 1.0), "unmute cannot resume stale completion")
	batch = helper._batch(router, 2, ["layers_completed"])
	audio.consume(batch, 1, true)
	router.cancel("focus_lost")
	_check(not audio.play_completion_wave([batch[0].owner, batch[0].generation, batch[0].attempt], 0, 0.0), "lifecycle cancels pending wave audio")
	var malformed := config.duplicate(true)
	malformed.godot_playback.completion_wave.semitones = [NAN]
	_check(not audio.configure(malformed), "invalid pitch ladder rejected")
	audio.free()

func _app() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	app.set_process(false)
	app._renderer.set_process(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._start_ordinary_live_mode("live_2d", false, false)
	hud._set_onboarding_visible(false)
	app.apply_presentation_profile(app._presentation_profile.with_overrides({"accessibility.reduced_motion": false}))
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._live_bridge = Bridge.new()
	app._live_bridge.live_2d_configure_fixture_board(4, 6)
	app._refresh_live_snapshot("live_2d")
	app._begin_live_feedback_session("live_2d")
	app._live_feedback_audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	app._live_command("live_2d", "hard_drop")
	var renderer = app._renderer
	_check(renderer._completion_nodes.size() == 4 and renderer.completion_animated(), "actual app retains just-cleared line for visible pop sequence")
	var hash_before: String = app._live_bridge.live_state_hash(2)
	renderer.advance_completion(0.045)
	_check(app._live_feedback_audio._last_played.has("cell_pop"), "real app wavefront requests the cached bubble stream")
	var real_stream := false
	for voice in app._live_feedback_audio._voices:
		if voice.player is AudioStreamPlayer and voice.player.stream == app._live_feedback_audio._streams.cell_pop: real_stream = true
	_check(real_stream, "real AudioStreamPlayer receives synchronized bubble PCM")
	_check(app._live_bridge.live_state_hash(2) == hash_before, "rendered animation cannot change native hash")
	app._live_command("live_2d", "move_right")
	_check(renderer.completion_animated(), "ordinary active-piece movement does not cut off pop wave")
	renderer.advance_completion(0.11)
	_check(app._live_feedback_audio._last_wave > 0, "wavefront sound continues across active-piece commands")
	app._live_feedback_router.cancel("navigation")
	_check(renderer.completion_visible_instances() == 0, "actual app navigation clears effect")
	root.queue_free()
	await tree.process_frame

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
