extends RefCounted

# Falling and held-key repeats keep their configured pace whatever the frame
# rate, and one long frame never turns into a burst of steps.

const App = preload("res://scripts/app/trace_replay_app.gd")
const Cases = preload("res://tests/test_configurable_live_sessions.gd")
const FRAME_RATES := [24, 30, 60, 144]
const SLOWEST_LEVEL := 1
const FASTEST_LEVEL := 10
# Counts are taken midway between two steps, so frame rounding cannot change them.
const ROWS := 12
const REPEATS := 4

var _failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(scene)
	var app = scene.get_node("App")
	app.set_process(false)
	for frame in 3: await tree.process_frame
	for rate in FRAME_RATES:
		_time_fall(app, rate)
		_time_held_move(app, rate)
		_time_held_soft_drop(app, rate)
		_time_explorer_move(app, rate)
	_time_long_frame(app)
	scene.queue_free()
	await tree.process_frame
	return _failures


func _time_fall(app, rate: int) -> void:
	_start(app, FASTEST_LEVEL)
	var before := _corner(app)
	_play(app, app._live_gravity_interval_seconds * (ROWS + 0.5), rate)
	_check(_corner(app).y - before.y == ROWS, "a piece must fall %d rows at %d fps, fell %d" % [ROWS, rate, _corner(app).y - before.y])


func _time_held_move(app, rate: int) -> void:
	_start(app)
	var before := _corner(app)
	Input.action_press("live_move_right")
	app._process(0.0)
	_play(app, App.LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS + App.LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS * (REPEATS - 0.5), rate)
	Input.action_release("live_move_right")
	app._process(0.0)
	_check(_corner(app).x - before.x == REPEATS, "a held move must repeat %d times at %d fps, moved %d" % [REPEATS, rate, _corner(app).x - before.x])


func _time_held_soft_drop(app, rate: int) -> void:
	_start(app)
	var before := _corner(app)
	Input.action_press("live_soft_drop")
	app._process(0.0)
	_play(app, App.LIVE_SOFT_DROP_REPEAT_INITIAL_DELAY_SECONDS + App.LIVE_SOFT_DROP_REPEAT_INTERVAL_SECONDS * (REPEATS - 0.5), rate)
	Input.action_release("live_soft_drop")
	app._process(0.0)
	_check(_corner(app).y - before.y == REPEATS, "a held soft drop must repeat %d times at %d fps, fell %d" % [REPEATS, rate, _corner(app).y - before.y])


func _time_explorer_move(app, rate: int) -> void:
	app._start_practice(2)
	_release_input(app)
	# The Explore piece is random; from the left wall every piece has room to move.
	for step in int(app._current_snapshot.board_shape[0]):
		app._practice_action("move_x_neg")
	var before: Vector2i = _corner(app)
	var action: String = ""
	for axis in app.LiveInputContractScript.explorer_profile(2).axes:
		if axis.repeat and axis.positive_command == "move_x_pos":
			action = axis.positive_action
	_check(action != "", "Explore must have a repeating move right")
	Input.action_press(action)
	app._explorer_repeat_state[action] = {"started": false, "elapsed": 0.0, "next": 0.0}
	app._process_explorer_input_repeat(0.0)
	var seconds: float = App.LIVE_HORIZONTAL_REPEAT_INITIAL_DELAY_SECONDS + App.LIVE_HORIZONTAL_REPEAT_INTERVAL_SECONDS * (REPEATS - 0.5)
	for frame in roundi(seconds * rate):
		app._process_explorer_input_repeat(1.0 / rate)
	Input.action_release(action)
	_check(_corner(app).x - before.x == REPEATS, "a held Explore move must repeat %d times at %d fps, moved %d" % [REPEATS, rate, _corner(app).x - before.x])


func _time_long_frame(app) -> void:
	_start(app, FASTEST_LEVEL)
	var interval: float = app._live_gravity_interval_seconds
	var before := _corner(app)
	app._process(interval * 6.5)
	_check(_corner(app).y - before.y == 1, "one long frame must fall one row, fell %d" % (_corner(app).y - before.y))
	app._process(interval * 0.25)
	_check(_corner(app).y - before.y == 1, "missed steps must not be made up after a long frame")


func _start(app, level: int = SLOWEST_LEVEL) -> void:
	_check(app._start_configured_live_game(Cases.new()._setup("live_2d", "", [16, 20], "classic", 1337, level)), "the timing board must start")
	_release_input(app)


func _release_input(app) -> void:
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._hud._set_onboarding_visible(false)
	app._hud._live_interaction_owns_input = false


func _play(app, seconds: float, rate: int) -> void:
	for frame in roundi(seconds * rate):
		app._process(1.0 / rate)


func _corner(app) -> Vector2i:
	var corner := Vector2i(1000, 1000)
	for cell in app._current_snapshot.active_cells:
		corner = corner.min(Vector2i(int(cell.position[0]), int(cell.position[1])))
	return corner


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
