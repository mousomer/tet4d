extends RefCounted

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const LiveCockpitScript = preload("res://scripts/ui/live_cockpit.gd")
const LegendDirectionProbeScript = preload("res://tests/support/legend_direction_probe.gd")

# The Python client drew a 6x10x6 well at about 67 px per cell in a 1440x900
# window; Godot drew 29 px with the deck under the board. The rail layout
# measures about 46 px; 55% of the window height is the floor.
const MIN_BOARD_HEIGHT_SHARE := 0.55


class HistoryRecorder:
	var names: Array = []
	func action(name: String, _ok := true, _terminal := false, _automatic := false) -> void:
		names.append(name)
	func travel(_method: String, _amount: float) -> void:
		pass


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if tree == null or scene == null:
		return ["Live-3D cockpit acceptance requires the trace replay scene"]
	var original_size := tree.root.size
	tree.root.size = Vector2i(1600, 960)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	hud._apply_cockpit_layout("concept_b")
	# Compare board allocation with guidance hidden; guide layout has separate
	# acceptance. Live 3D has no presentation-profile layout guard.
	hud._set_onboarding_visible(false)
	await tree.process_frame
	app._enter_live_mode("live_3d")
	for i in range(4):
		await tree.process_frame
	var hash_before := str(app._live_bridge.live_state_hash(3))
	var layout: Dictionary = hud.layout_contract_snapshot()
	var cockpit: Dictionary = layout.get("live_cockpit", {})
	var game_area: Rect2 = layout.get("game_area", Rect2())
	var deck: Rect2 = layout.get("live_4d_deck", Rect2())
	if not cockpit.get("deck_visible", false) or layout.get("right_inspector", Rect2()).size.y > 0.0:
		failures.append("Live 3D must use the shared cockpit deck without the legacy right inspector")
	# The well is taller than wide, so its controls go beside it, as in 2D.
	if cockpit.get("deck_placement") != LiveCockpitScript.PLACEMENT_SIDE or deck.position.x < game_area.end.x:
		failures.append("Live 3D must place the control rail to the right of the board: board %s rail %s placement %s" % [game_area, deck, cockpit.get("deck_placement")])
	if not hud._live_cockpit.view_controls.is_visible_in_tree():
		failures.append("Live-3D Game B rail must expose VIEW controls")
	var reset_rows: Array = hud._piece_control_strip.find_children("*", "HBoxContainer", true, false).filter(func(row):
		var operation = row.get_node_or_null("LegendOperation")
		return operation != null and operation.text == "Reset View"
	)
	if reset_rows.size() != 1 or not reset_rows[0].is_visible_in_tree():
		failures.append("Live-3D normal rail must visibly expose exactly one Reset View hint")
	else:
		var caps: Array = reset_rows[0].find_children("*", "Label", true, false).filter(func(label): return label.theme_type_variation == "KeycapLabel")
		if caps.size() != 1 or caps[0].text != LiveInputContractScript.display_key("reset"):
			failures.append("Live-3D Reset View keycap must consume the reset binding")
	# Measure the board itself, not its container.
	var board_height := LegendDirectionProbeScript.projected_content_height(app)
	if board_height / float(tree.root.size.y) < MIN_BOARD_HEIGHT_SHARE:
		failures.append("Live-3D board must fill at least %d%% of the window height, got %.0fpx of %d" % [int(MIN_BOARD_HEIGHT_SHARE * 100.0), board_height, tree.root.size.y])

	var piece: Dictionary = layout.get("piece_control_strip", {})
	if piece.get("layout") != "rail" or not bool(piece.get("spatial", false)):
		failures.append("Live-3D controls must use the spatial key-first rail legend, got layout %s" % piece.get("layout"))
	var piece_ids: Array = piece.get("row_ids", [])
	for required in ["translate:Sideways", "translate:Near/far", "drop:Soft drop", "drop:Hard drop", "rotate:Spin", "rotate:Turn", "rotate:Tip", "hold:Hold", "session:Pause", "session:Restart"]:
		if required not in piece_ids:
			failures.append("Live-3D legend must include %s, got %s" % [required, piece_ids])
	for forbidden in ["translate:Slice", "rotate:Side↔W", "rotate:Up↔W", "rotate:Depth↔W"]:
		if forbidden in piece_ids:
			failures.append("Live-3D legend must omit 4D row %s" % forbidden)
	# Rotation rows carry a glyph lighting the two on-screen directions they mix.
	if piece.get("plane_glyphs", []) != [["x", "y"], ["x", "z"], ["y", "z"]]:
		failures.append("Live-3D rotation rows must carry Spin/Turn/Tip plane glyphs, got %s" % str(piece.get("plane_glyphs", [])))
	var expected_compass := {
		"move_x_neg": LiveInputContractScript.display_key("live_3d_move_x_neg"),
		"move_x_pos": LiveInputContractScript.display_key("live_3d_move_x_pos"),
		"move_z_neg": LiveInputContractScript.display_key("live_3d_move_z_neg"),
		"move_z_pos": LiveInputContractScript.display_key("live_3d_move_z_pos"),
	}
	if piece.get("compass_keys", {}) != expected_compass:
		failures.append("Live-3D compass must key each arrow from the input contract, got %s" % str(piece.get("compass_keys", {})))
	# The compass must point where each key actually moves the piece on screen.
	failures.append_array(await LegendDirectionProbeScript.check_compass_matches_moves(app, hud, tree, 3, "Live-3D"))

	if hud._piece_preview_row.get_parent() != hud._live_cockpit.piece_state:
		failures.append("Live-3D Piece State must reuse the shared NEXT/HOLD consumers")
	var orientation_gizmo := app._camera_rig.get_node_or_null("OrientationGizmo") as Node3D
	if orientation_gizmo == null or not orientation_gizmo.visible:
		failures.append("Live-3D migration must retain the state-driven orientation marker")
	for action_id in ["live_3d_move_x_neg", "live_3d_move_x_pos", "live_3d_rotate_xy_neg", "live_3d_rotate_yz_pos", "live_3d_soft_drop", "live_3d_hard_drop"]:
		if not LiveInputContractScript.action_specs().has(action_id):
			failures.append("Live-3D migration must retain input authority action %s" % action_id)
	app._live_modes["live_3d"].paused = true
	hash_before = str(app._live_bridge.live_state_hash(3))
	hud._apply_hud_density("compact")
	await tree.process_frame
	if str(app._live_bridge.live_state_hash(3)) != hash_before:
		failures.append("Live-3D compact density must not mutate deterministic gameplay state")
	hud._apply_hud_density("standard")
	await tree.process_frame
	if str(app._live_bridge.live_state_hash(3)) != hash_before:
		failures.append("Live-3D cockpit density changes must not mutate deterministic gameplay state")
	failures.append_array(await _check_keyboard_camera(app, hud, tree, hash_before))
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	return failures


# Live 3D looks and zooms from the keyboard with the Live 4D keys, and shows
# those keys in its VIEW module and Help like 4D and Explore 3D do (owner:
# "camera operations are missing in 3d"). The keys turn only the camera.
func _check_keyboard_camera(app, hud, tree: SceneTree, hash_before: String) -> Array:
	var failures: Array = []
	var looks := {"Pitch": ["live_4d_camera_pitch_up", "live_4d_camera_pitch_down"], "Yaw": ["live_4d_camera_yaw_left", "live_4d_camera_yaw_right"], "Zoom": ["live_4d_camera_zoom_out", "live_4d_camera_zoom_in"]}
	var shown: Dictionary = {}
	for group in LiveInputContractScript.view_control_groups("live_3d"):
		for item in group.get("items", []):
			var metadata: Dictionary = item[2] if item.size() > 2 and item[2] is Dictionary else {}
			shown["%s:%s" % [group.get("cockpit_role", ""), metadata.get("operation", "")]] = str(item[0])
	for role_operation in ["view_orient:Pitch", "view_orient:Yaw", "view_framing:Zoom", "view_framing:Fit", "view_framing:Reset"]:
		if not shown.has(role_operation):
			failures.append("Live-3D VIEW must list %s, got %s" % [role_operation, shown.keys()])
	for operation in looks:
		var binding := str(shown.get(("view_framing:" if operation == "Zoom" else "view_orient:") + operation, ""))
		for action in looks[operation]:
			if not binding.contains(LiveInputContractScript.display_key(action)):
				failures.append("Live-3D %s row must show the %s key, got %s" % [operation, action, binding])
	var strip_roles: Array = hud._live_view_control_strip.deterministic_snapshot().roles
	if not strip_roles.has("view_orient"):
		failures.append("Live-3D VIEW module must render the LOOK section, got %s" % strip_roles)
	var help_groups: Array = LiveInputContractScript.full_help_groups("live_3d", {}, {}).map(func(group): return str(group.get("group", "")))
	if not help_groups.has("Look"):
		failures.append("Live-3D Help must list the Look keys, got %s" % help_groups)
	var rig = app._camera_rig
	rig.set_process(false)
	# Earlier suite tests share this HOME; pin sensitivity and Invert Y so the
	# pitch signs below are the default ones.
	rig.set_presentation_preferences(1.0, false)
	var cases := [
		["live_4d_camera_yaw_left", "_target_yaw", 1.0],
		["live_4d_camera_yaw_right", "_target_yaw", -1.0],
		["live_4d_camera_pitch_down", "_target_pitch", -1.0],
		["live_4d_camera_pitch_up", "_target_pitch", 1.0],
		["live_4d_camera_zoom_in", "_zoom_multiplier", -1.0],
		["live_4d_camera_zoom_out", "_zoom_multiplier", 1.0],
	]
	# Each key also reaches game history once, under the name Live 4D records.
	var history = app._history
	var recorder := HistoryRecorder.new()
	app._history = recorder
	for record in cases:
		var before: float = rig.get(record[1])
		_action(app, record[0])
		var change: float = float(rig.get(record[1])) - before
		if change * float(record[2]) <= 0.0:
			failures.append("Live-3D %s must move the camera's %s (sign %+d), changed by %f" % [record[0], record[1], int(record[2]), change])
	app._history = history
	var expected_history: Array = cases.map(func(record): return "camera_" + str(record[0]).trim_prefix("live_4d_camera_"))
	if recorder.names != expected_history:
		failures.append("Live-3D keyboard camera must record %s in history, got %s" % [expected_history, recorder.names])
	await tree.process_frame
	if str(app._live_bridge.live_state_hash(3)) != hash_before:
		failures.append("Live-3D keyboard camera must not mutate deterministic gameplay state")
	return failures


func _action(app, action_name: String) -> void:
	# VIEW claims key events before GUI handling. Exercise the full viewport.
	for pressed in [true, false]:
		var event: InputEventKey = LiveInputContractScript.default_binding_events(action_name)[0]
		event.pressed = pressed
		app.get_viewport().push_input(event)
