extends RefCounted

const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
const Spec = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
# The reviewed recording was made with these sets, whatever the default is now.
const RECORDED_PIECE_SETS := {2: "classic", 3: "native_3d", 4: "standard_4d_5"}
class BrokenSnapshotBridge extends Bridge:
	func live_snapshot_json(_dimension: int) -> String:
		return "{"

var _failures: Array = []
var _checks := 0

func run() -> Array:
	_native_compatibility()
	_native_compound_capture()
	await _app_transactions(preload("res://scenes/game_bootstrap.tscn"), false)
	await _app_transactions(preload("res://tests/fixtures/replay_game.tscn"), true)
	print("AV1 native/app integration checks: ", _checks)
	return _failures

func _native_compatibility() -> void:
	var bridge = Bridge.new()
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/lifecycle.json"))
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/native_lifecycle_expected.json"))
	var dimension := 0
	var revision := 0
	for row in corpus.observations:
		if dimension != int(row.dimension):
			dimension = int(row.dimension)
			_check(bridge.live_configure_checked(dimension, _setup(dimension, config)).ok, "fixture configure")
			var configured: Dictionary = bridge.live_last_transition_receipt(dimension)
			_check(configured.command == "configure" and configured.outcome == "configured", "configuration receipt")
			revision = configured.revision
		var before: Dictionary = JSON.parse_string(bridge.live_snapshot_json(dimension))
		bridge.live_apply_command(dimension, row.command)
		var receipt: Dictionary = bridge.live_last_transition_receipt(dimension)
		var after: Dictionary = JSON.parse_string(bridge.live_snapshot_json(dimension))
		_check(typeof(receipt.revision) == TYPE_INT and receipt.revision == revision + 1, "one revision per attempt, including reset/terminal/unsupported")
		revision = receipt.revision
		_check(receipt.command == row.command and receipt.dimension == dimension, "receipt command/dimension")
		_check(receipt.pre_terminal == before.game_over and receipt.post_terminal == after.game_over, "native terminal truth")
		for field in row.after:
			_check(after.get(field) == row.after[field], "reviewed compatibility " + field)
		for read in int(config.snapshot_reads):
			_check(bridge.live_last_transition_receipt(dimension) == receipt, "receipt reads idempotent")
			_check(JSON.parse_string(bridge.live_snapshot_json(dimension)) == after, "receipt reads preserve snapshot/hash/RNG")
		var detached := receipt.duplicate(true)
		receipt.clear()
		_check(bridge.live_last_transition_receipt(dimension) == detached, "detached accessor")
	for d in [2, 3, 4]:
		var before_hash: String = bridge.live_state_hash(d)
		var previous: Dictionary = bridge.live_last_transition_receipt(d)
		_check(not bridge.live_configure_checked(d, {}).ok, "failed checked configure")
		var failure: Dictionary = bridge.live_last_transition_receipt(d)
		_check(failure.outcome == "configuration_failed" and failure.revision == previous.revision + 1, "failed configure receipt advances once")
		_check(bridge.live_state_hash(d) == before_hash, "failed configure preserves gameplay")
		bridge.live_reset(d)
		var baseline: int = bridge.live_last_transition_receipt(d).revision
		bridge.live_tick(d)
		var direct: Dictionary = bridge.live_last_transition_receipt(d)
		var direct_snapshot: String = bridge.live_snapshot_json(d)
		bridge.live_reset(d)
		bridge.live_apply_command(d, "tick")
		var routed: Dictionary = bridge.live_last_transition_receipt(d)
		_check(direct.revision == baseline + 1 and routed.revision == baseline + 3, "direct/routed tick revision")
		direct.erase("revision")
		routed.erase("revision")
		_check(direct == routed and direct_snapshot == bridge.live_snapshot_json(d), "direct/routed tick capture parity")
	_check(bridge.live_last_transition_receipt(99).outcome == "configuration_failed", "invalid dimension explicit failure")

func _native_compound_capture() -> void:
	var bridge = Bridge.new()
	_check(bridge.live_2d_configure_fixture_board(4, 6), "recorded classic I clear board")
	bridge.live_apply_command(2, "hard_drop")
	var receipt: Dictionary = bridge.live_last_transition_receipt(2)
	_check(receipt.lock.completed and receipt.lock.inserted_cells.size() == 4, "true native I lock")
	_check(receipt.completion.layers == [5] and receipt.completion.cleared_cells == receipt.lock.inserted_cells, "just-locked geometry captured before removal")
	_check(receipt.completion.survivors.is_empty(), "actual empty final board")
	var geometry = preload("res://scripts/presentation/feedback/live_completion_geometry.gd").new()
	var router = preload("res://scripts/presentation/feedback/live_feedback_router.gd").new()
	router.begin_session(2, receipt.revision - 1)
	geometry.bind_router(router)
	var token: Dictionary = router.begin_attempt("hard_drop", "direct")
	geometry.consume(router.consume(token, receipt, {"valid": true}), [4, 6])
	_check(geometry.snapshot().completion.cleared_cells.size() == 4, "AV3 consumes exact native pre-clear geometry")
	router.cancel("navigation")
	_check(geometry.snapshot().is_empty(), "AV3 native consumer cancels on navigation")
	geometry.dispose()
	var before: String = bridge.live_state_hash(2)
	receipt.completion.cleared_cells[0].position[0] = 999
	_check(bridge.live_last_transition_receipt(2).completion.cleared_cells[0].position[0] != 999 and bridge.live_state_hash(2) == before, "nested accessor detached from native geometry")
	# Legacy 2D accepted strings stay compatible while receipt acceptance is exact.
	bridge.live_reset(2)
	var result: String = bridge.live_apply_command(2, "move_left")
	_check(result.contains("last_command_status=accepted") and bridge.live_last_transition_receipt(2).outcome == "rejected", "blocked 2D movement has no false success cue")

func _app_transactions(scene: PackedScene, with_replay: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root = scene.instantiate()
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	app.set_process(false)
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	var events: Array = []
	app.live_feedback_events.connect(func(batch: Array): events.append_array(batch.duplicate(true)))
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/lifecycle.json"))
	_check(app._start_ordinary_live_mode("live_2d", false, false), "AV3 ordinary app entry")
	hud._set_onboarding_visible(false)
	var original_bridge = app._live_bridge
	app._live_bridge = Bridge.new()
	_check(app._live_bridge.live_2d_configure_fixture_board(4, 6), "AV3 app native clear fixture")
	app._refresh_live_snapshot("live_2d")
	app._begin_live_feedback_session("live_2d")
	app._live_command("live_2d", "hard_drop")
	var completed: Dictionary = app.live_completion_geometry()
	_check(not completed.is_empty() and completed.completion.cleared_cells.size() == 4, "AV3 actual app captures just-locked clear")
	var geometry_hash: String = app._live_bridge.live_state_hash(2)
	app.live_completion_geometry()
	_check(app._live_bridge.live_state_hash(2) == geometry_hash, "AV3 read preserves native hash")
	app._live_feedback_router.cancel("test_navigation")
	_check(app.live_completion_geometry().is_empty(), "AV3 app lifecycle invalidates geometry")
	app._live_bridge = original_bridge
	for dimension in [2, 3, 4]:
		var mode := "live_%dd" % dimension
		var setup := _setup(dimension, config)
		setup.progression = {"auto_speedup_enabled": true, "lines_per_level": 20}
		_check(app._start_configured_live_game(setup), "app checked configure")
		events.clear()
		var command := "move_right" if dimension == 2 else "move_x_pos"
		app._live_command(mode, command, "repeat", "screen_right")
		_check(not events.is_empty() and events[0].origin == "repeat" and events[0].intent == "screen_right", "actual app transaction provenance")
		var count := events.size()
		app._refresh_live_snapshot(mode)
		app._refresh_live_snapshot(mode)
		_check(events.size() == count, "refresh cannot replay receipt")
		events.clear()
		app._live_command(mode, "tick", "gravity")
		_check(events.is_empty(), "gravity movement is silent")
		app._toggle_live_pause(mode)
		_check(app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "pause cancels feedback immediately")
		app._toggle_live_pause(mode)
		hud._set_onboarding_visible(true)
		app._sync_live_feedback_suspension()
		# The guide freezes gravity only; the player's own moves keep feedback.
		_check(hud.onboarding_suspends_live_gameplay() and not app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "guide keeps feedback for player moves")
		hud._set_onboarding_visible(false)
		hud._live_interaction_owns_input = true
		app._sync_live_feedback_suspension()
		_check(app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "UI-owned interaction suppresses ordinary feedback")
		hud._live_interaction_owns_input = false
		var product: String = app.product_id
		app.product_id = "godot_designer"
		app._sync_live_feedback_suspension()
		_check(not app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "Designer gameplay keeps direct feedback")
		app.product_id = product
		app._sync_live_feedback_suspension()
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_check(app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "focus cancellation")
		app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
		app._toggle_live_pause(mode)
		app._live_command(mode, "hard_drop")
		_check("piece_dropped" in _kinds(events) and "piece_locked" in _kinds(events), "app routes actual compound drop/lock")
		app._return_to_main_menu()
		_check(app._live_feedback_router.begin_attempt(command, "direct").is_empty(), "navigation cancellation")
	# Exercise a real session clear through the same app route.
	app._live_bridge = Bridge.new() # Fixture seam requires a fresh unconfigured session.
	app._live_bridge.live_2d_configure_fixture_board(4, 6)
	app._live_modes["live_2d"].session_started = true
	app._active_live_setup = _setup(2, config)
	app._active_live_setup.progression = {"auto_speedup_enabled": true, "lines_per_level": 1}
	app._enter_live_mode("live_2d")
	events.clear()
	app._live_command("live_2d", "hard_drop")
	_check(_kinds(events) == ["piece_dropped", "piece_locked", "layers_completed", "board_cleared", "level_changed"], "real native clear through app ordered exactly once")
	if events.size() == 4:
		_check(events[2].payload.cleared_cells == events[1].payload.inserted_cells, "app exact clear geometry")
	# Feedback parse failure must not gate a valid gameplay mutation or use fallback
	# geometry as an event. Restore the same native instance afterwards.
	var saved_bridge = app._live_bridge
	var broken = BrokenSnapshotBridge.new()
	broken._api_instance = saved_bridge._api()
	app._live_bridge = broken
	events.clear()
	var revision: int = saved_bridge.live_last_transition_receipt(2).revision
	app._live_command("live_2d", "tick", "gravity")
	_check(events.is_empty() and saved_bridge.live_last_transition_receipt(2).revision == revision + 1, "invalid snapshot suppresses feedback, never retries or gates native mutation")
	_check(app._live_feedback_router.diagnostic() == "snapshot_invalid", "snapshot failure cancels owner")
	app._live_bridge = saved_bridge
	app._refresh_live_snapshot("live_2d")
	var count := events.size()
	app._reset_live("live_2d")
	_check(events.size() == count, "reset invalidates without replaying prior clear")
	events.clear()
	var terminal_attempts := 0
	while not app._live_snapshot_game_over() and terminal_attempts < int(config.terminal_attempt_limit):
		app._live_command("live_2d", "hard_drop")
		terminal_attempts += 1
	_check(_kinds(events).count("game_over") == 1, "terminal cue once on actual native transition")
	var terminal_count := events.size()
	app._dispatch_live_command("live_2d", "hard_drop")
	app._refresh_live_snapshot("live_2d")
	_check(events.size() == terminal_count, "terminal input and refresh cannot replay game over")
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(app._live_feedback_router.begin_attempt("tick", "gravity").is_empty(), "terminal presentation respects focus loss")
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	if with_replay:
		app._enter_replay_mode()
		_check(app._live_feedback_router.begin_attempt("tick", "gravity").is_empty(), "replay excluded")
	else:
		_check(not app.has_method("_enter_replay_mode"), "ordinary Game excludes playback")
	var router = app._live_feedback_router
	root.queue_free()
	await tree.process_frame
	_check(router.begin_attempt("tick", "gravity").is_empty(), "app destruction disposes owner")

func _setup(dimension: int, config: Dictionary) -> Dictionary:
	var shape: Array = []
	for value in config.shapes[str(dimension)]: shape.append(int(value))
	return {"schema_version": Spec.SCHEMA_VERSION, "contract_version": 1, "mode": "live_%dd" % dimension,
		"board_preset_id": "custom", "board_shape": shape, "piece_set_id": RECORDED_PIECE_SETS[dimension],
		"random_mode": "fixed_seed", "seed": int(config.seed), "initial_speed_level": int(config.initial_speed_level),
		"topology_profile": Spec.bounded_topology_profile(shape)}

func _kinds(events: Array) -> Array:
	return events.map(func(event): return event.kind)

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
