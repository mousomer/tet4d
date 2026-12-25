extends RefCounted

# A piece resting on the floor or stack gets a short, capped delay before
# gravity locks it. The native tick still owns falling and locking.

const LockDelay = preload("res://scripts/app/live_lock_delay.gd")
const MODES := ["live_2d", "live_3d", "live_4d"]
const FAST_INTERVAL := 0.1
const NUDGES := {"live_2d": ["move_left", "move_right"], "live_3d": ["move_x_neg", "move_x_pos"], "live_4d": ["move_x_neg", "move_x_pos"]}

var _failures: Array = []


func run() -> Array:
	_check_config()
	_check_schedule()
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(scene)
	var app = scene.get_node("App")
	app.set_process(false)
	for frame in 3: await tree.process_frame
	for mode in MODES:
		_start(app, mode)
		_check_airborne_piece_keeps_its_pace(app, mode)
		_start(app, mode)
		_check_nudged_piece_waits_then_locks(app, mode)
		_start(app, mode)
		_check_nudging_cannot_stall_forever(app, mode)
		_start(app, mode)
		_check_landing_at_speed(app, mode)
	scene.queue_free()
	await tree.process_frame
	return _failures


func _check_config() -> void:
	var shipped = LockDelay.load_config()
	_check(shipped.failures.is_empty() and shipped.seconds > 0.0 and shipped.max_extensions > 0, "the shipped lock delay must be valid and on: %s" % str(shipped.failures))
	for bad in [{}, {"schema_version": 1}, {"schema_version": 1, "lock_delay": {"seconds": -1, "max_extensions_per_piece": 2}}, {"schema_version": 1, "lock_delay": {"seconds": 0.5, "max_extensions_per_piece": 1.5}}, {"schema_version": 1, "lock_delay": {"seconds": "0.5", "max_extensions_per_piece": 2}}]:
		var delay = LockDelay.new()
		delay.configure(bad)
		_check(not delay.failures.is_empty() and delay.seconds == 0.0 and delay.max_extensions == 0, "an invalid lock delay must be reported and off: %s" % str(bad))


func _check_schedule() -> void:
	var delay = LockDelay.new()
	delay.configure({"schema_version": 1, "lock_delay": {"seconds": 0.5, "max_extensions_per_piece": 2}})
	_check(is_equal_approx(delay.elapsed_after("move_left", true, 0.9, 1.0), 0.5), "a late nudge must leave the full delay")
	_check(is_equal_approx(delay.elapsed_after("move_left", true, 0.2, 1.0), 0.2), "a nudge must never bring the lock forward")
	_check(is_equal_approx(delay.elapsed_after("move_left", true, 0.9, 1.0), 0.9), "nudges past the limit must not extend the delay")
	_check(is_equal_approx(delay.elapsed_after("tick", true, 0.0, 0.1), -0.4), "landing at speed must still allow the delay")
	_check(is_equal_approx(delay.elapsed_after("move_left", false, -0.4, 0.1), 0.0), "a piece nudged off its ledge must fall at normal speed")
	delay.start_piece()
	_check(is_equal_approx(delay.elapsed_after("move_left", true, 0.9, 1.0), 0.5), "the next piece must get its own extensions")


func _check_airborne_piece_keeps_its_pace(app, mode: String) -> void:
	_check(not app._live_piece_grounded(mode), "%s: a new piece must not count as resting" % mode)
	app._live_tick_accumulator = 0.9
	_nudge(app, mode)
	_check(is_equal_approx(app._live_tick_accumulator, 0.9), "%s: moving a falling piece must not slow gravity" % mode)


func _check_nudged_piece_waits_then_locks(app, mode: String) -> void:
	_ground(app, mode)
	var pieces := _locked(app)
	app._live_tick_accumulator = app._live_gravity_interval_seconds - 0.01
	_check(_nudge(app, mode), "%s: a resting piece on an empty floor must still move" % mode)
	_advance(app, app._live_lock_delay.seconds * 0.9)
	_check(_locked(app) == pieces, "%s: a nudged piece must not lock before the delay ends" % mode)
	_advance(app, app._live_lock_delay.seconds * 0.2)
	_check(_locked(app) > pieces, "%s: a nudged piece must lock once the delay ends" % mode)


func _check_nudging_cannot_stall_forever(app, mode: String) -> void:
	# Use up HOLD first: a refused hold must not refill the allowance.
	app._live_command(mode, "hold")
	_ground(app, mode)
	var pieces := _locked(app)
	var step: float = app._live_lock_delay.seconds * 0.5
	var limit: int = app._live_lock_delay.max_extensions + 2 + ceili(app._live_gravity_interval_seconds / step)
	var used := 0
	while _locked(app) == pieces and used <= limit:
		app._live_command(mode, "hold")
		_nudge(app, mode)
		_advance(app, step)
		used += 1
	_check(_locked(app) > pieces, "%s: constant nudging must not keep a piece alive forever" % mode)
	_check(used > app._live_lock_delay.max_extensions, "%s: every allowed nudge must earn its delay, used %d" % [mode, used])


func _check_landing_at_speed(app, mode: String) -> void:
	app._active_live_setup["progression"] = {"auto_speedup_enabled": false, "lines_per_level": 20}
	var pieces := _locked(app)
	for step in 64:
		if app._live_piece_grounded(mode):
			break
		app._live_tick_accumulator = 0.0
		app._live_command(mode, "tick", "gravity")
		app._live_gravity_interval_seconds = FAST_INTERVAL
	app._live_tick_accumulator = app._live_lock_delay.elapsed_after("tick", true, 0.0, FAST_INTERVAL)
	_advance(app, app._live_lock_delay.seconds * 0.9)
	_check(_locked(app) == pieces, "%s: a piece landing at high speed must keep the full delay" % mode)
	_advance(app, app._live_lock_delay.seconds * 0.2)
	_check(_locked(app) > pieces, "%s: an untouched landed piece must lock" % mode)


func _start(app, mode: String) -> void:
	app._start_ordinary_live_mode(mode)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._hud._set_onboarding_visible(false)
	app._hud._live_interaction_owns_input = false
	app._set_live_pause_states(mode)


func _ground(app, mode: String) -> void:
	for step in 64:
		if app._live_piece_grounded(mode):
			return
		app._live_command(mode, "soft_drop")
	_check(false, "%s: soft drop must reach the floor" % mode)


# Moves one way, or back when the wall is in the way.
func _nudge(app, mode: String) -> bool:
	for command in NUDGES[mode]:
		app._live_command(mode, command)
		# The 2D status line calls a blocked move "accepted"; the receipt does not.
		if app._live_feedback_receipt(mode).get("outcome") == "accepted":
			return true
	return false


func _advance(app, seconds: float) -> void:
	for step in 10:
		app._process(seconds / 10.0)


func _locked(app) -> int:
	return (app._current_snapshot.get("locked_cells", []) as Array).size()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
