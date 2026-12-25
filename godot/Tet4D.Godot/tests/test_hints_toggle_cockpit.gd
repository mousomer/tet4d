extends RefCounted

# Owner, Stage 56H playtest (d03): turning Show Help and Control Hints off made
# no visible difference in the game. The setting reached only the replay hint
# strip and the legacy inspector, never the cockpit's key and view legends.
# Hints off must hide those optional legends (accessibility spec, section 15) and give
# the key legend's row to the board: same top, taller. NEXT/HOLD and Help stay.
# Hints on must restore the owner-accepted layout exactly.

const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")
const HINT_SETTING := "accessibility.show_help_hints"
const WINDOW := Vector2i(1440, 900)
const SETTLE_FRAMES := 8
const MODES := [
	TraceReplayAppScript.MODE_LIVE_2D,
	TraceReplayAppScript.MODE_LIVE_3D,
	TraceReplayAppScript.MODE_LIVE_4D,
]


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/game_bootstrap.tscn") as PackedScene
	if tree == null or scene == null:
		return ["hints toggle test requires the game bootstrap scene"]
	var original_size := tree.root.size
	tree.root.size = WINDOW
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await _settle(tree)
	var app = root.get_node_or_null("App")
	var hud = root.get_node_or_null("ReplayHud")
	if app == null or hud == null:
		root.queue_free()
		tree.root.size = original_size
		return ["game bootstrap must contain TraceReplayApp and ReplayHud"]
	# Earlier suite tests share this HOME: keep this test's setting change local.
	var settings_directory := DirAccess.create_temp("tet4d-hints-toggle")
	hud._settings_store._storage_path = settings_directory.get_current_dir().path_join("settings.json")
	var panel = hud._settings_screen_panel
	# Dismiss the guide the way the player does, so applying settings keeps it shut.
	hud._set_persistent_setting("interface.show_onboarding", false)
	for mode in MODES:
		app._start_configured_live_game(hud.configured_live_setup(mode))
		await _settle(tree)
		# The panel must reach one spacing and stay there, never swap between two.
		if not hud._live_cockpit.fit_settled():
			failures.append("%s: the side column must settle" % mode)
		var on_before := _snapshot(hud)
		if not on_before["legend"] or not on_before["state"]:
			failures.append("%s with hints on must show the key legend and NEXT/HOLD: %s" % [mode, str(on_before)])
			continue
		panel._on_control_value_changed(HINT_SETTING, false)
		await _settle(tree)
		var off := _snapshot(hud)
		if off["legend"]:
			failures.append("%s: hints off must hide the cockpit's key legend" % mode)
		if off["view"]:
			failures.append("%s: hints off must hide the cockpit's view legend" % mode)
		if not off["state"]:
			failures.append("%s: hints off must keep NEXT/HOLD visible" % mode)
		if not off["help_button"]:
			failures.append("%s: hints off must keep the Help button" % mode)
		var board_on: Rect2 = on_before["board"]
		var board_off: Rect2 = off["board"]
		if board_off.position.distance_to(board_on.position) > 1.0 or board_off.size.x < board_on.size.x - 1.0 or board_off.size.y <= board_on.size.y + 1.0:
			failures.append("%s: hints off must give the board the legend's room (same top, taller), board %s -> %s" % [mode, board_on, board_off])
		if off["guide"]:
			failures.append("%s: hints off must not bring back the dismissed guide" % mode)
		panel._on_control_value_changed(HINT_SETTING, true)
		await _settle(tree)
		var on_after := _snapshot(hud)
		for key in ["legend", "view", "state", "help_button", "guide"]:
			if on_after[key] != on_before[key]:
				failures.append("%s: hints on must restore %s visibility (%s -> %s)" % [mode, key, on_before[key], on_after[key]])
		for key in ["board", "rail", "state_rect"]:
			if not _same_rect(on_after[key], on_before[key]):
				failures.append("%s: hints on must restore the accepted %s rect, %s -> %s" % [mode, key, on_before[key], on_after[key]])
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	return failures


func _snapshot(hud) -> Dictionary:
	var layout: Dictionary = hud.layout_contract_snapshot()
	return {
		"legend": hud._live_4d_piece_module.is_visible_in_tree(),
		"view": hud._live_4d_view_module.is_visible_in_tree(),
		"state": hud._piece_preview_row.is_visible_in_tree(),
		"help_button": _help_button_visible(hud),
		"guide": hud._onboarding_panel.is_visible_in_tree(),
		"board": layout.get("game_viewport", Rect2()),
		"rail": (hud._live_cockpit.control_deck as Control).get_global_rect(),
		"state_rect": (hud._piece_preview_row as Control).get_global_rect(),
	}


func _help_button_visible(hud) -> bool:
	for node in hud.find_children("*", "Button", true, false):
		var button := node as Button
		if button.text == "Help" and button.is_visible_in_tree():
			return true
	return false


func _same_rect(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) <= 1.0 and a.size.distance_to(b.size) <= 1.0


func _settle(tree: SceneTree) -> void:
	for _frame in range(SETTLE_FRAMES):
		await tree.process_frame
