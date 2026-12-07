extends RefCounted

const AV4 = preload("res://tests/test_completion_popping.gd")
const Timeline = preload("res://scripts/presentation/feedback/completion_pop_timeline.gd")
const Renderer = preload("res://scripts/rendering/trace_scene_renderer.gd")
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
const Profile = preload("res://scripts/presentation/presentation_profile.gd")
const Router = preload("res://scripts/presentation/feedback/live_feedback_router.gd")
const Audio = preload("res://scripts/presentation/audio/live_feedback_audio.gd")
const AudioTest = preload("res://tests/test_live_feedback_audio.gd")
const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
var _failures: Array = []
var _checks := 0

func run() -> Array:
	var bundle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var policy: Dictionary = bundle.source_files["config/ui/gameplay_feedback.json"].payload.completion_pop
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	var helper = AV4.new()
	var tree := Engine.get_main_loop() as SceneTree
	var renderer = Renderer.new()
	tree.root.add_child(renderer)
	renderer.set_process(false)
	renderer.configure_completion({"completion_pop": policy})
	renderer.apply_presentation_profile(Profile.canonical_defaults().with_overrides({"accessibility.reduced_motion": false}))
	for case in corpus.cases:
		if case.expected.layers.is_empty(): continue
		var geometry: Dictionary = helper._geometry(case)
		var timeline = Timeline.new()
		_check(timeline.configure(policy) and timeline.start(geometry, false), "fall timeline starts " + case.id)
		var pop_end := float(policy.wave_duration_ms) + float(policy.pop_duration_ms)
		_check(timeline.duration_ms() == pop_end + (float(policy.fall_wave_ms) + float(policy.fall_duration_ms) if not timeline.survivors.is_empty() else 0.0), "configured finite total, no extra delay for empty board")
		for entry in timeline.survivors:
			var start := pop_end + float(policy.fall_wave_ms) * float(entry.phase)
			timeline.elapsed_ms = pop_end - 1.0
			_check(timeline.survivor_progress(entry) == 0.0, "all survivors wait for all pops")
			timeline.elapsed_ms = start + float(policy.fall_duration_ms) * 0.5
			_check(is_equal_approx(timeline.survivor_progress(entry), pow(0.5, float(policy.fall_exponent))), "separate configurable fall easing")
			timeline.elapsed_ms = start + float(policy.fall_duration_ms)
			_check(timeline.survivor_progress(entry) == 1.0, "exact destination reached")
		for a in timeline.survivors:
			for b in timeline.survivors:
				var left: Array = a.survivor.source.duplicate()
				var right: Array = b.survivor.source.duplicate()
				left.remove_at(geometry.completion.gravity_axis)
				right.remove_at(geometry.completion.gravity_axis)
				if left == right: _check(a.phase == b.phase, "same column falls together")
		var snapshot: Dictionary = helper._snapshot(geometry)
		renderer.render_snapshot(snapshot)
		renderer.begin_completion(geometry)
		for record in renderer._completion_hold_nodes:
			var survivor: Dictionary = record.entry.survivor
			var bases := [Basis4D.identity()]
			if geometry.dimension == 4: bases.append(Basis4D.from_slots([-4, 2, -3, 1]))
			for basis in bases:
				if geometry.dimension == 4: renderer.set_live_4d_basis(basis, false)
				renderer.render_snapshot(snapshot)
				var source: Vector3 = renderer._presentation.render_cell_world_position(survivor.source)
				var destination: Vector3 = renderer._presentation.render_cell_world_position(survivor.destination)
				var midpoint: Dictionary = renderer._presentation.interpolate_cell_path(survivor.source, survivor.destination, 0.5)
				_check(midpoint.ok and midpoint.world_position.is_equal_approx(source.lerp(destination, 0.5)), "continuous signed-basis midpoint")
				var start := pop_end + float(policy.fall_wave_ms) * float(record.entry.phase)
				renderer._completion_timeline.elapsed_ms = start + float(policy.fall_duration_ms) * 0.5
				renderer._remap_completion()
				var amount := pow(0.5, float(policy.fall_exponent))
				_check(record.cell_transform.origin.is_equal_approx(source.lerp(destination, amount)), "actual pooled survivor moves continuously")
				_check(record.cell_transform.basis.get_scale().is_equal_approx(Vector3.ONE), "fall keeps intact cell size")
				for part in record.parts:
					if DisplayServer.get_name() != "headless": _check(part.batch.multimesh.get_instance_transform(record.instance_index).is_equal_approx(record.cell_transform * part.transform), "actual falling GPU transform")
				var elapsed: float = renderer._completion_timeline.elapsed_ms
				renderer.render_snapshot(snapshot)
				_check(renderer._completion_timeline.elapsed_ms == elapsed, "resize/view refresh preserves fall time")
				_check(not renderer._presentation.interpolate_cell_path(survivor.source, survivor.destination, NAN).ok, "nonfinite trajectory rejected explicitly")
		renderer.advance_completion(2.0)
		_check(not renderer.completion_animated() and renderer.completion_visible_instances() == 0, "fall finishes with no active instances")
		renderer.begin_completion(geometry)
		renderer.advance_completion((pop_end + 1.0) / 1000.0)
		_check(renderer._completion_timeline._wave_cursor == 0 or renderer._completion_timeline._wave_cursor == renderer._completion_timeline.waves.size(), "no bubble catch-up during falling")
		renderer.cancel_completion(2, "pause")
		_check(renderer.completion_visible_instances() == 0, "pause cancels fall")
	# Fractional coordinates still cannot enter the strict cell API.
	_check(renderer._presentation.projection.mapper.decompose_cell_position([0, 0, 0, 0], 4).get("ok", false) and not renderer._presentation.projection.mapper.decompose_cell_position([0.5, 0, 0, 0], 4).get("ok", false), "strict cell API accepts integer control and rejects fractional coordinates")
	renderer.queue_free()
	await tree.process_frame
	_reward_audio(bundle.source_files["config/audio/sfx.json"].payload)
	await _native_app_cleanup(bundle)
	print("AV5 fall/cleanup assertions: ", _checks)
	return _failures

func _reward_audio(config: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio = Audio.new()
	tree.root.add_child(audio)
	var router = Router.new()
	audio.bind_router(router)
	_check(audio.configure(config), "cleanup cue cached and configured")
	for voice in audio._voices:
		voice.player.free()
		voice.player = AudioTest.Sink.new()
		audio.add_child(voice.player)
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	var batch: Array = AudioTest.new()._batch(router, 1, ["layers_completed", "board_cleared"])
	var identity := [batch[0].owner, batch[0].generation, batch[0].attempt]
	_check(audio.consume(batch, 0, true).is_empty(), "animated cleanup waits for visual completion")
	_check(audio.play_completion_wave(identity, 0, 0.0), "cleanup retains bubble wave")
	_check(audio.finish_completion(identity), "distinct cleanup celebration follows settlement")
	_check(audio._last_played.has("board_clear"), "special cached cue requested")
	_check(not audio.finish_completion(identity), "cleanup reward sounds only once")
	batch = AudioTest.new()._batch(router, 2, ["layers_completed", "board_cleared"])
	_check(audio.consume(batch, Time.get_ticks_usec(), false).has("board_clear"), "reduced/nonanimated cleanup sounds immediately")
	batch = AudioTest.new()._batch(router, 3, ["layers_completed", "board_cleared"])
	identity = [batch[0].owner, batch[0].generation, batch[0].attempt]
	audio.consume(batch, 0, true)
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": true})
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	_check(not audio.finish_completion(identity), "unmute cannot replay cleanup celebration")
	batch = AudioTest.new()._batch(router, 4, ["layers_completed", "board_cleared", "game_over"])
	_check(audio.consume(batch, 0, true) == ["game_over"], "terminal priority suppresses cleanup reward")
	audio.free()

func _native_app_cleanup(bundle: Dictionary) -> void:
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
	app.apply_presentation_profile(app._presentation_profile.with_overrides({"accessibility.reduced_motion": false}))
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._live_feedback_audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0, "mute": false})
	app._live_bridge = Bridge.new()
	app._live_bridge.live_2d_configure_fixture_board(4, 6)
	app._refresh_live_snapshot("live_2d")
	app._begin_live_feedback_session("live_2d")
	var outcomes: Array = []
	app.live_feedback_events.connect(func(events): outcomes.append_array(events))
	app._live_command("live_2d", "hard_drop")
	var receipt: Dictionary = app._live_bridge.live_last_transition_receipt(2)
	var configured_bonus: int = int(bundle.source_files["config/gameplay/tuning.json"].payload.clear_scoring.board_clear_bonus)
	_check(receipt.completion.board_cleared and receipt.completion.cleanup_bonus == configured_bonus, "native cleanup flag and configured score")
	_check(int(app._current_snapshot.score) >= configured_bonus, "native total score already includes reward before animation")
	var count := 0
	for event in outcomes:
		if event.kind == "board_cleared": count += 1
	_check(count == 1, "actual app routes one native cleanup outcome")
	var hash: String = app._live_bridge.live_state_hash(2)
	app._renderer.advance_completion(1.0)
	_check(app._live_feedback_audio._last_played.has("board_clear"), "actual app settlement requests cleanup stream")
	_check(app._live_bridge.live_state_hash(2) == hash, "cleanup presentation cannot award points or change hash")
	var played: int = app._live_feedback_audio._last_played.get("board_clear", -1)
	app._refresh_live_snapshot("live_2d")
	_check(app._live_feedback_audio._last_played.get("board_clear", -1) == played, "snapshot reads cannot replay cleanup cue")
	root.queue_free()
	await tree.process_frame

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
