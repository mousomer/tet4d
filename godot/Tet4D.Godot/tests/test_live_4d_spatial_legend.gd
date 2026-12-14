extends RefCounted

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const LiveCockpitScript = preload("res://scripts/ui/live_cockpit.gd")
const LegendDirectionProbeScript = preload("res://tests/support/legend_direction_probe.gd")


# Live 4D legend: movement drawn where each key moves the piece, rotations and
# view turns drawn as the on-screen directions they mix. The old deck labelled
# moves with axis names that changed after a view turn (A/D: X -> Z) while the
# keys' on-screen effect did not; this test pins the opposite.
func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if tree == null or scene == null:
		return ["Live-4D legend acceptance requires the trace replay scene"]
	var original_size := tree.root.size
	var original_scale := tree.root.content_scale_size
	var original_minimum := tree.root.min_size
	tree.root.size = Vector2i(1600, 960)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	app._enter_live_mode("live_4d")
	hud._set_onboarding_visible(false)
	for i in range(4):
		await tree.process_frame

	hud._apply_cockpit_layout("concept_a")
	var layout: Dictionary = hud.layout_contract_snapshot()
	var cockpit: Dictionary = layout.get("live_cockpit", {})
	if cockpit.get("deck_placement") != LiveCockpitScript.PLACEMENT_SPLIT:
		failures.append("Live 4D must keep the legend in the deck and NEXT/HOLD + VIEW in a side column, got %s" % cockpit.get("deck_placement"))
	if cockpit.get("deck_row_assignment") != [["PieceControls"]] or bool(cockpit.get("deck_scroll_required", true)):
		failures.append("Live 4D legend must fill one unscrolled deck row, got %s scroll=%s" % [cockpit.get("deck_row_assignment"), cockpit.get("deck_scroll_required")])
	var side: Rect2 = cockpit.get("side_column_rect", Rect2())
	var preview: Rect2 = layout.get("piece_preview_row_rect", Rect2())
	if not side.encloses(preview) or hud._live_cockpit.piece_state.get_parent() != hud._live_cockpit.side_column:
		failures.append("Live 4D NEXT/HOLD must be visible at the top of the side column: %s in %s" % [preview, side])
	if hud._live_cockpit.view_controls.get_parent() != hud._live_cockpit.side_column:
		failures.append("Live 4D VIEW must sit in the side column")

	# A uses the spatial legend below the standard breakpoint.
	tree.root.min_size = Vector2i.ZERO
	tree.root.size = Vector2i(1100, 900)
	tree.root.content_scale_size = tree.root.size
	for frame in range(12):
		await tree.process_frame
	var style_before := _legend_style(hud._piece_control_strip)
	var piece: Dictionary = hud._piece_control_strip.deterministic_snapshot()
	if piece.get("layout") != "wide" or not bool(piece.get("spatial", false)):
		failures.append("Live 4D must use the wide spatial legend, got %s" % piece.get("layout"))
	var row_ids_before: Array = piece.get("row_ids", [])
	for required in ["translate:Sideways", "translate:Near/far", "translate:Slice", "drop:Soft drop", "drop:Hard drop", "rotate:Spin", "rotate:Turn", "rotate:Tip", "rotate:Side↔W", "rotate:Up↔W", "rotate:Depth↔W", "hold:Hold", "session:Pause", "session:Restart"]:
		if required not in row_ids_before:
			failures.append("Live 4D legend must include %s, got %s" % [required, row_ids_before])
	if piece.get("plane_glyphs", []) != [["x", "y"], ["x", "z"], ["y", "z"], ["x", "w"], ["y", "w"], ["z", "w"]]:
		failures.append("Live 4D rotation rows must carry one plane glyph per plane, got %s" % str(piece.get("plane_glyphs", [])))
	var compass: Dictionary = piece.get("compass_keys", {})
	for pair in [["move_x_neg", "live_4d_move_x_neg"], ["move_x_pos", "live_4d_move_x_pos"], ["move_z_neg", "live_4d_move_z_neg"], ["move_z_pos", "live_4d_move_z_pos"]]:
		if compass.get(pair[0]) != LiveInputContractScript.display_key(pair[1]):
			failures.append("Live 4D compass must key %s from the input contract, got %s" % [pair[0], compass.get(pair[0])])
	var view: Dictionary = hud._live_view_control_strip.deterministic_snapshot()
	if view.get("layout") != "wide" or view.get("plane_glyphs", []) != [["x", "z"], ["x", "w"], ["z", "w"]]:
		failures.append("Live 4D view turns must use the same plane glyphs as rotations, got %s %s" % [view.get("layout"), str(view.get("plane_glyphs", []))])
	if view.get("row_ids", []).any(func(row_id): return str(row_id).begins_with("view_pointer") or str(row_id).begins_with("view_framing")):
		failures.append("Live 4D side column must keep only view turns and look, got %s" % str(view.get("row_ids", [])))

	failures.append_array(await LegendDirectionProbeScript.check_compass_matches_moves(app, hud, tree, 4, "Live-4D"))
	# After a view turn the keys keep their on-screen effect; the legend must
	# keep its words and its arrows must still tell the truth.
	app._apply_live_4d_basis_turn("xz", 1)
	for i in range(6):
		await tree.process_frame
	if hud._piece_control_strip.deterministic_snapshot().get("row_ids", []) != row_ids_before:
		failures.append("Live 4D legend wording must not change after a view turn, got %s" % str(hud._piece_control_strip.deterministic_snapshot().get("row_ids", [])))
	failures.append_array(await LegendDirectionProbeScript.check_compass_matches_moves(app, hud, tree, 4, "Live-4D after view turn"))
	# Direction publishing runs after contract refresh. Exercise that late rebuild
	# with real XW turns and alternating inspection yaw. Scale-first layouts
	# can retain one row through every basis turn, so basis turns alone no
	# longer guarantee a left/right reversal. Never inject legend directions.
	app._live_modes["live_4d"].paused = true
	var hash_before := str(app._live_bridge.live_state_hash(4))
	var reversed_before: bool = hud._piece_control_strip.deterministic_snapshot()["slice_keys_reversed"]
	var reversals := 0
	for turn in range(8):
		app._apply_live_4d_basis_turn("xw", 1)
		app._camera_rig.nudge_yaw(PI)
		for frame in range(6):
			await tree.process_frame
		var legend: Dictionary = hud._piece_control_strip.deterministic_snapshot()
		var reversed_now: bool = legend["slice_keys_reversed"]
		if reversed_now != reversed_before:
			reversals += 1
		reversed_before = reversed_now
		if _legend_style(hud._piece_control_strip) != style_before:
			failures.append("Live-4D direction rebuild must preserve keycap style, typography, spacing and control count")
		var row = hud._piece_control_strip.find_child("LegendSliceRow", true, false)
		var left := LiveInputContractScript.display_key("live_4d_move_w_pos" if reversed_now else "live_4d_move_w_neg")
		var right := LiveInputContractScript.display_key("live_4d_move_w_neg" if reversed_now else "live_4d_move_w_pos")
		if row == null or row.get_child_count() != 3 or row.get_child(0).text != left or row.get_child(2).text != right:
			failures.append("Live-4D rebuilt slice keys must follow the measured direction without duplicate controls")
		var positive: Vector2 = legend.get("screen_directions", {}).get("move_w_pos", Vector2.ZERO)
		if reversed_now != (positive.x < 0.0):
			failures.append("Live-4D slice arrows must follow the published screen direction")
	if reversals < 2:
		failures.append("Live-4D rebuild regression must exercise repeated slice-direction reversals")
	if str(app._live_bridge.live_state_hash(4)) != hash_before:
		failures.append("Live-4D view turns and legend reconstruction must not mutate gameplay")
	# The row of the plane just used lights up.
	if not hud._piece_control_strip.flash_plane("XW") or not hud._live_view_control_strip.flash_plane("ZW"):
		failures.append("Live 4D must be able to flash the legend row of the plane just used")
	failures.append_array(await _check_preview_refresh_fit(app, hud, tree))
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale
	tree.root.min_size = original_minimum
	return failures


func _check_preview_refresh_fit(app, hud, tree: SceneTree) -> Array:
	var failures: Array = []
	tree.root.min_size = Vector2i.ZERO
	tree.root.size = Vector2i(1280, 720)
	tree.root.content_scale_size = tree.root.size
	app._enter_live_mode("live_4d")
	hud._set_onboarding_visible(false)
	# Disable automatic gravity so only the commands below advance gameplay.
	app.set_process(false)
	for frame in range(120):
		await tree.process_frame
	var cockpit = hud._live_cockpit
	var scale_before: float = cockpit.side_fit.fit_scale
	if not cockpit.fit_settled() or scale_before >= 1.0:
		failures.append("hard-drop regression must start with a settled scaled 4D side column")
	var gaps_before: Array = _preview_gaps(hud)
	for drop in range(2):
		var hash_before := str(app._live_bridge.live_state_hash(4))
		app._live_modes["live_4d"].paused = false
		if not app._dispatch_live_command("live_4d", "hard_drop") or str(app._live_bridge.live_state_hash(4)) == hash_before:
			failures.append("hard-drop regression must advance the native session")
		if _preview_gaps(hud) != gaps_before:
			failures.append("hard drop must preserve NEXT/HOLD's cockpit-compacted gaps")
		# Check every intermediate frame: the old fit returned to the same scale
		# eventually, hiding the visible full-size jump from a final-only check.
		for frame in range(24):
			await tree.process_frame
			if not is_equal_approx(cockpit.side_fit.fit_scale, scale_before):
				failures.append("hard drop %d must preserve side-column scale on frame %d" % [drop, frame])
				break
	return failures


func _preview_gaps(hud) -> Array:
	var gaps: Array = []
	for panel in [hud._next_piece_panel, hud._hold_piece_panel]:
		gaps.append([panel._margin.get_theme_constant("margin_top"), panel._margin.get_theme_constant("margin_bottom"), panel._content.get_theme_constant("separation")])
	return gaps


func _legend_style(strip: Control) -> Array:
	var result: Array = []
	for control in strip.find_children("*", "Control", true, false):
		var entry: Array = [control.get_class(), control.get_meta("shell_style_theme_id", "missing")]
		# Anonymous container names change on reconstruction; class/order/count
		# and metrics are the stable identity of this presentation subtree.
		if control is Label:
			entry.append_array([control.get_theme_font_size("font_size"), control.get_theme_color("font_color"), control.has_theme_stylebox_override("normal")])
			if control.theme_type_variation == "KeycapLabel":
				var box := control.get_theme_stylebox("normal") as StyleBoxFlat
				entry.append([box.bg_color, box.border_color, box.get_content_margin(SIDE_LEFT)] if box != null else [])
		if control is BoxContainer:
			entry.append(control.get_theme_constant("separation"))
		if control is FlowContainer:
			entry.append_array([control.get_theme_constant("h_separation"), control.get_theme_constant("v_separation")])
		result.append(entry)
	return result
