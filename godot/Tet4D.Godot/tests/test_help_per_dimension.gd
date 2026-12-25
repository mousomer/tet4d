extends RefCounted

# Owner, Stage 56H (d01): Help from the Main Menu lists every mode; Help from a
# game lists only that dimension, with every instruction including the camera.

const ReplayHudScript = preload("res://scripts/ui/replay_hud.gd")
const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")

# The game has no Replay card: Replay Demos is a Designer diagnostic.
const ALL_MODES := ["live_2d", "live_3d", "live_4d", "explore_2d", "explore_3d", "explore_4d"]
# Each card must name these actions; the in-game legend leaves some of them to
# buttons, but Help is where a player looks every control up.
const REQUIRED_TEXT := {
	"live_2d": ["Rotate camera", "Translate camera", "Zoom", "Fit View", "Reset View", "Restart Game", "Main Menu"],
	"live_3d": ["Rotate camera", "Translate camera", "Zoom", "Fit View", "Reset View", "Restart Game", "Main Menu"],
	"live_4d": ["Exact camera rotation", "Orient slices", "Pitch", "Yaw", "Zoom", "Fit View", "Reset View", "Restart Game", "Main Menu", "Explore-only view turns", "Alt+1 … Alt+6"],
	# Owner, 56H round 2: Explore's Help names all six view planes, Option turns included.
	"explore_4d": ["View rotation · all six planes", "Alt+1/Alt+2", "Alt+3/Alt+4", "Alt+5/Alt+6", "1/2", "3/4", "5/6", "XY", "YZ", "YW", "XZ", "XW", "ZW", "Look", "Slice", "Main Menu"],
}


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/game_bootstrap.tscn") as PackedScene
	if tree == null or scene == null:
		return ["help test requires the game bootstrap scene"]
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	if app == null:
		root.queue_free()
		return ["game bootstrap must contain TraceReplayApp"]
	var hud = app._hud

	hud.show_screen(ReplayHudScript.SCREEN_MAIN_MENU)
	await tree.process_frame
	hud.show_screen(ReplayHudScript.SCREEN_CONTROLS)
	await tree.process_frame
	_assert_modes(failures, hud, ALL_MODES, "Help from the Main Menu")

	for mode in [TraceReplayAppScript.MODE_LIVE_2D, TraceReplayAppScript.MODE_LIVE_3D, TraceReplayAppScript.MODE_LIVE_4D]:
		if not app._start_configured_live_game(hud.configured_live_setup(mode)):
			failures.append("%s must start" % mode)
			continue
		await tree.process_frame
		if hud.current_screen() != ReplayHudScript.SCREEN_VIEWER:
			failures.append("%s must show the game before Help opens" % mode)
		hud._open_cockpit_screen(ReplayHudScript.SCREEN_CONTROLS)
		await tree.process_frame
		_assert_modes(failures, hud, [mode], "Help from %s" % mode)
		var text := _card_text(hud, mode)
		var session := hud._full_control_hint_groups(mode)[0] as Dictionary
		if session.group != "Session" or session.items[0][0] != "P" or not session.items[0][1].contains("Pause / resume"):
			failures.append("Pause and resume must lead Help for " + mode)
		for required in ["Ctrl", "fullscreen", "Option", "preferred view", "VIEW panel, first row", "Delete on Mac"]:
			if not text.contains(required):
				failures.append("Missing %s in %s" % [required, mode])
		for required in ["Backtick", "`", "without Shift", "Release to restore", "Play continues"] + (["Axis click", "View Actions"] if mode != "live_2d" else ["Alt+O", "Alt+Left", "Front view", "Back view"]):
			if not text.contains(required):
				failures.append("Missing %s in %s" % [required, mode])
		for required in REQUIRED_TEXT.get(mode, []):
			if not text.contains(str(required)):
				failures.append("Help for %s must include %s" % [mode, required])

	for dimension in [2, 3]:
		app._start_practice(dimension)
		await tree.process_frame
		hud._open_cockpit_screen(ReplayHudScript.SCREEN_CONTROLS)
		await tree.process_frame
		var scope := "explore_%dd" % dimension
		_assert_modes(failures, hud, [scope], scope)
		var instructions := _card_text(hud, scope)
		if not instructions.contains("Backtick") or instructions.contains("Play continues") or instructions.contains("Pause / resume") or not instructions.contains("Replace piece") or not instructions.contains("Tab"):
			failures.append("Incorrect practice controls in " + scope)
	app._start_practice(4)
	await tree.process_frame
	hud._open_cockpit_screen(ReplayHudScript.SCREEN_CONTROLS)
	await tree.process_frame
	_assert_modes(failures, hud, ["explore_4d"], "Help from Explore 4D")
	var explore_text := _card_text(hud, "explore_4d")
	for required in REQUIRED_TEXT["explore_4d"]:
		if not explore_text.contains(str(required)):
			failures.append("Help for Explore 4D must include %s" % required)

	hud.show_screen(ReplayHudScript.SCREEN_MAIN_MENU)
	await tree.process_frame
	hud.show_screen(ReplayHudScript.SCREEN_CONTROLS)
	await tree.process_frame
	_assert_modes(failures, hud, ALL_MODES, "Help from the Main Menu after a game")

	root.queue_free()
	await tree.process_frame
	return failures


func _assert_modes(failures: Array, hud, expected: Array, context: String) -> void:
	var shown: Array = hud.controls_help_visible_modes()
	shown.sort()
	var wanted := expected.duplicate()
	wanted.sort()
	if shown != wanted:
		failures.append("%s must show %s, not %s" % [context, str(wanted), str(shown)])


func _card_text(hud, mode: String) -> String:
	var card := hud._control_mode_cards.get(mode) as Control
	if card == null:
		return ""
	var parts: PackedStringArray = []
	var stack: Array = [card]
	while not stack.is_empty():
		var node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is Label:
			parts.append(str((node as Label).text))
	return " | ".join(parts)
