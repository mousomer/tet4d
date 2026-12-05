extends RefCounted

# Owner, Stage 56H: a key means the same thing in every dimension. R/T rotate
# XY, Shift soft-drops and Backspace restarts in 2D, 3D and 4D. 2D has no Z
# axis, so W/Up also rotate clockwise and S/Down counter-clockwise there
# (owner, round 2). Z/X (Y in the Explorer) and F (rotate XZ) do nothing in
# 2D. P is Pause only.

const Contract = preload("res://scripts/input/live_input_contract.gd")
const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")

const MEANINGS := {
	"live_2d": {
		KEY_R: ["live_rotate_ccw", "live_2d_rotate_ccw"],
		KEY_T: ["live_rotate_cw", "live_2d_rotate_cw"],
		KEY_SHIFT: ["live_soft_drop", "live_2d_soft_drop"],
		KEY_BACKSPACE: ["live_reset"],
		KEY_W: ["live_rotate_cw"],
		KEY_UP: ["live_rotate_cw"],
		KEY_S: ["live_rotate_ccw"],
		KEY_DOWN: ["live_rotate_ccw"],
	},
	"live_3d": {
		KEY_R: ["live_3d_rotate_xy_neg"],
		KEY_T: ["live_3d_rotate_xy_pos"],
		KEY_SHIFT: ["live_3d_soft_drop"],
		KEY_BACKSPACE: ["live_3d_reset"],
	},
	"live_4d": {
		KEY_R: ["live_4d_rotate_xy_neg"],
		KEY_T: ["live_4d_rotate_xy_pos"],
		KEY_SHIFT: ["live_4d_soft_drop"],
		KEY_BACKSPACE: ["live_4d_reset"],
	},
}
const SILENT_IN_2D := [KEY_Z, KEY_X, KEY_F]


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/game_bootstrap.tscn") as PackedScene
	if tree == null or scene == null:
		return ["consistent-keys test requires the game bootstrap scene"]
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	if app == null:
		root.queue_free()
		return ["game bootstrap must contain TraceReplayApp"]

	for mode in MEANINGS:
		var mode_actions := _mode_actions(mode)
		for keycode in MEANINGS[mode]:
			var actual := _actions_for_key(int(keycode), mode_actions)
			var expected: Array = MEANINGS[mode][keycode].duplicate()
			actual.sort()
			expected.sort()
			if actual != expected:
				failures.append("%s %s must mean %s, not %s" % [mode, OS.get_keycode_string(int(keycode)), str(expected), str(actual)])
	var actions_2d := _mode_actions("live_2d")
	for keycode in SILENT_IN_2D:
		var actual := _actions_for_key(int(keycode), actions_2d)
		if not actual.is_empty():
			failures.append("live_2d %s must do nothing (it means something else in 3D or the Explorer), not %s" % [OS.get_keycode_string(int(keycode)), str(actual)])
	if _actions_for_key(KEY_P, ["explorer_replace_piece"]).size() > 0:
		failures.append("P must not replace the Explorer piece: P is Pause")

	# The owner's report: in 2D, R restarted the game instead of rotating.
	var hud = app._hud
	app._start_configured_live_game(hud.configured_live_setup(TraceReplayAppScript.MODE_LIVE_2D))
	await tree.process_frame
	if app._waiting_to_start:
		app._reset_playback()
	hud._set_onboarding_visible(false)
	await tree.process_frame
	app._live_command(TraceReplayAppScript.MODE_LIVE_2D, "soft_drop")
	_press(app, KEY_R)
	var last_command := str(app._current_snapshot.get("last_command", ""))
	if last_command != "rotate_ccw":
		failures.append("R in live 2D must rotate counter-clockwise, not restart; last command was '%s'" % last_command)

	root.queue_free()
	await tree.process_frame
	return failures


func _mode_actions(mode: String) -> Array:
	var actions: Array = TraceReplayAppScript.LIVE_GAMEPLAY_ACTIONS.get(mode, []).duplicate()
	for suffix in ["_reset", "_pause"]:
		actions.append(("live" if mode == "live_2d" else mode) + suffix)
	if mode == "live_2d":
		actions.append("replay_fit_view")
	return actions


func _actions_for_key(keycode: int, actions: Array) -> Array:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	var result: Array = []
	for action in actions:
		if not InputMap.has_action(str(action)):
			continue
		if InputMap.event_is_action(event, str(action), true):
			result.append(str(action))
	# replay_fit_view is registered for Replay; in live 2D the app no longer routes it.
	result.erase("replay_fit_view")
	return result


func _press(app, keycode: int) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	app._unhandled_input(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	app._unhandled_input(release)
