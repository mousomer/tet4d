extends RefCounted

# A gameplay refresh that changes no control text must keep the cockpit's
# control hints, camera guidance and view strip; a view turn must still
# rewrite them.

const TraceReplayAppScript = preload("res://scripts/app/trace_replay_app.gd")


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/game_bootstrap.tscn") as PackedScene
	if tree == null or scene == null:
		return ["HUD refresh reuse requires the game bootstrap scene"]
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node_or_null("App")
	if app == null:
		root.queue_free()
		return ["game bootstrap must contain TraceReplayApp"]

	for mode in [TraceReplayAppScript.MODE_LIVE_3D, TraceReplayAppScript.MODE_LIVE_4D]:
		app._start_ordinary_live_mode(mode)
		await tree.process_frame
		app._hud._set_onboarding_visible(false)
		app._refresh_live_snapshot(mode)
		var hud = app._hud
		var before := _retained_nodes(hud)
		if before.is_empty():
			failures.append("%s: cockpit exposes no control text to retain" % mode)
		for command in ["move_x_pos", "move_x_neg", "tick"]:
			app._live_command(mode, command)
		if _retained_nodes(hud) != before:
			failures.append("%s: an ordinary gameplay refresh rebuilt cockpit control text" % mode)

	# A view turn changes which keys move along which axis: the retained text
	# must equal a rebuild from nothing.
	app._apply_live_4d_basis_turn("xw", 1)
	var hud_4d = app._hud
	var turned := _texts(hud_4d._inspector_hint_panel)
	hud_4d._inspector_hint_panel.set_meta("hint_cache_key", "")
	hud_4d._update_control_hint_panel(hud_4d._inspector_hint_panel, "live_4d")
	if _texts(hud_4d._inspector_hint_panel) != turned:
		failures.append("live_4d: control hints went stale after a view turn")
	var strip_turned := _texts(hud_4d._live_view_control_strip)
	hud_4d._live_view_control_strip._signature = ""
	hud_4d._configure_live_cockpit_mode("live_4d")
	if _texts(hud_4d._live_view_control_strip) != strip_turned:
		failures.append("live_4d: view strip went stale after a view turn")

	root.queue_free()
	await tree.process_frame
	print("HUD refresh reuse failures: ", failures.size())
	return failures


func _retained_nodes(hud) -> Array:
	var nodes: Array = []
	for owner in [hud._inspector_hint_panel, hud._camera_guidance_flow, hud._live_view_control_strip]:
		_collect(owner, nodes)
	return nodes


func _collect(node: Node, nodes: Array) -> void:
	for child in node.get_children():
		nodes.append(child)
		_collect(child, nodes)


func _texts(node: Node) -> Array:
	var nodes: Array = []
	_collect(node, nodes)
	var texts: Array = []
	for child in nodes:
		if child is Label or child is Button:
			texts.append(child.text)
	return texts
