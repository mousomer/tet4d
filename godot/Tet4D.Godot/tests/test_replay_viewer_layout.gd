extends RefCounted

const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const ReplayHud = preload("res://scripts/ui/replay_hud.gd")

const VIEWPORT_SIZES := [
	Vector2i(1600, 960),
	Vector2i(1180, 760),
	Vector2i(960, 640),
]


func run() -> Array:
	var failures: Array = []
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if scene == null:
		return ["trace replay scene should load for layout contract"]
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return ["layout contract test requires SceneTree"]
	for viewport_size in VIEWPORT_SIZES:
		var root := scene.instantiate() as Control
		if root == null:
			failures.append("trace replay root should instantiate for %s" % str(viewport_size))
			continue
		tree.root.add_child(root)
		root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		root.size = Vector2(viewport_size)
		var hud := root.get_node_or_null("ReplayHud")
		if hud == null:
			failures.append("ReplayHud should exist for layout contract")
			root.queue_free()
			continue
		hud.show_replay_viewer()
		await tree.process_frame
		await tree.process_frame
		hud.set_bundle_status("Bundle: OK · 12 cases", "Bundle: exported_bundle · digest abc123")
		hud.set_camera_status("View: ortho · size 16.00 · zoom 1.00x · outer view · yaw 32 deg · pitch above 26 deg · roll 0 deg · fit OK")
		await tree.process_frame
		failures.append_array(_check_layout(hud, viewport_size))
		failures.append_array(await _check_reset_view_lifecycle(hud, viewport_size))
		failures.append_array(await _check_keyboard_hint_visibility_setting(hud))
		var replay_snapshot: Dictionary = hud.layout_contract_snapshot()
		var replay_game_rect: Rect2 = replay_snapshot.get("game_area", Rect2())
		if bool(replay_snapshot.get("next_piece_panel", {}).get("visible", true)):
			failures.append("replay mode must not expose the live NEXT panel")
		hud.set_next_piece_preview({
			"ok": true,
			"status": "piece",
			"dimension": 4,
			"piece_set_id": "standard_4d_5",
			"piece_name": "CROSS4",
			"color_id": 1,
			"cells": [[0, 0, 0, 0], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]],
		})
		hud.set_live_4d_mode(false, true, "move_w_negative", "out_of_bounds", 0.5)
		hud.set_snapshot({
			"trace_type": "live_4d",
			"dimension": 4,
			"board_shape": [5, 10, 4, 4],
			"piece_set_id": "standard_4d_5",
			"effective_seed": 1337,
			"score": 45,
			"lines": 1,
			"initial_speed_level": 1,
			"paused": false,
			"game_over": true,
			"game_over_reason": "out_of_bounds",
			"current_piece": {"name": "CROSS4"},
			"next_piece": {"name": "STAIR4"},
			"last_command": "move_w_negative",
			"last_command_status": "locked",
		}, true)
		await tree.process_frame
		var terminal_preview: Dictionary = hud.layout_contract_snapshot().get("next_piece_panel", {})
		if terminal_preview.get("piece_name_text") != "CROSS4":
			failures.append("ordinary game over should retain the last authoritative NEXT preview")
		var geometry_revision := int(terminal_preview.get("thumbnail", {}).get("geometry_revision", -1))
		hud.set_live_4d_basis_snapshot({
			"text": "View: +W · +Y · +Z\nSlice: -X · Gravity: Y down",
			"slice_axis": "x",
		})
		var basis_preview: Dictionary = hud.layout_contract_snapshot().get("next_piece_panel", {})
		if int(basis_preview.get("thumbnail", {}).get("geometry_revision", -2)) != geometry_revision or basis_preview.get("piece_name_text") != "CROSS4":
			failures.append("Stage 54C basis changes must not rebuild or reorient canonical NEXT geometry")
		if str(hud.layout_contract_snapshot().get("top_summary_title", "")) != "Live Session":
			failures.append("live 4D must not retain the Replay summary heading")
		hud._apply_hud_density("standard")
		hud._set_keyboard_hints_visible(true)
		await tree.process_frame
		failures.append_array(_check_live_4d_cockpit_contract(hud, viewport_size, replay_game_rect.size.x))
		failures.append_array(await _check_live_mode_progression(hud, viewport_size))
		failures.append_array(await _check_true_random_action_layout(hud, viewport_size))
		hud.set_replay_mode_labels(false, 1.0, false)
		await tree.process_frame
		var restored_snapshot: Dictionary = hud.layout_contract_snapshot()
		if str(restored_snapshot.get("top_summary_title", "")) != "Replay":
			failures.append("replay mode should restore the Replay summary heading")
		if str(restored_snapshot.get("bundle_status_text", "")).find("Bundle: OK") == -1:
			failures.append("replay mode should restore bundle status after live mode")
		if bool(restored_snapshot.get("next_piece_panel", {}).get("visible", true)):
			failures.append("returning to replay must hide the NEXT panel")
		if bool(restored_snapshot.get("live_reset_view_button_visible", true)):
			failures.append("returning to replay must explicitly hide the actual Reset View action")
		root.queue_free()
		await tree.process_frame
	failures.append_array(_check_live_control_maps())
	return failures


func _check_reset_view_lifecycle(hud: Node, viewport_size: Vector2i) -> Array:
	var failures: Array = []
	var fresh: Dictionary = hud.layout_contract_snapshot()
	if bool(fresh.get("live_reset_view_button_visible", true)):
		failures.append("fresh replay viewport %s must hide the actual Reset View action" % str(viewport_size))
	for mode in ["live_2d", "live_3d", "live_4d"]:
		match mode:
			"live_2d": hud.set_live_2d_mode(false, false, "none")
			"live_3d": hud.set_live_3d_mode(false, false, "none")
			"live_4d": hud.set_live_4d_mode(false, false, "none")
		await Engine.get_main_loop().process_frame
		var live: Dictionary = hud.layout_contract_snapshot()
		if not bool(live.get("live_reset_view_button_visible", false)):
			failures.append("%s viewport %s must explicitly show Reset View" % [mode, viewport_size])
		if not bool(live.get("live_view_actions_visible", false)) or not bool(live.get("piece_control_strip", {}).get("visible", false)):
			failures.append("%s viewport %s must retain neighbouring live-only surfaces" % [mode, viewport_size])
		hud.set_replay_mode_labels(false, 1.0, false)
		await Engine.get_main_loop().process_frame
		var replay: Dictionary = hud.layout_contract_snapshot()
		if bool(replay.get("live_reset_view_button_visible", true)):
			failures.append("%s -> replay viewport %s must explicitly hide Reset View" % [mode, viewport_size])
		if bool(replay.get("live_view_actions_visible", true)) or bool(replay.get("piece_control_strip", {}).get("visible", true)) or bool(replay.get("next_piece_panel", {}).get("visible", true)):
			failures.append("%s -> replay viewport %s must hide neighbouring live-only surfaces" % [mode, viewport_size])
	return failures


func _check_layout(hud: Node, viewport_size: Vector2i) -> Array:
	var failures: Array = []
	var snapshot: Dictionary = hud.layout_contract_snapshot()
	var root_rect: Rect2 = snapshot.get("root", Rect2())
	var left_rect: Rect2 = snapshot.get("left_panel", Rect2())
	var body_rect: Rect2 = snapshot.get("body", Rect2())
	var game_rect: Rect2 = snapshot.get("game_area", Rect2())
	var game_viewport_rect: Rect2 = snapshot.get("game_viewport", Rect2())
	var inspector_rect: Rect2 = snapshot.get("right_inspector", Rect2())
	var settings_rect: Rect2 = snapshot.get("settings_panel", Rect2())
	var bottom_rect: Rect2 = snapshot.get("bottom_bar", Rect2())
	var supported_minimum_size: Vector2 = snapshot.get("supported_minimum_size", Vector2())
	var bundle_status_text := str(snapshot.get("bundle_status_text", ""))
	var bundle_detail_text := str(snapshot.get("bundle_detail_text", ""))
	var camera_status_text := str(snapshot.get("camera_status_text", ""))
	var viewport_hint_text := str(snapshot.get("viewport_hint_text", ""))
	var bottom_hint_text := str(snapshot.get("bottom_hint_text", ""))
	var left_panel_visible := bool(snapshot.get("left_panel_visible", false))
	var left_panel_text := str(snapshot.get("left_panel_text", ""))
	var game_area_panel_color: Color = snapshot.get("game_area_panel_color", Color.TRANSPARENT)
	var game_area_border_color: Color = snapshot.get("game_area_border_color", Color.TRANSPARENT)
	var bottom_bar_border_color: Color = snapshot.get("bottom_bar_border_color", Color.TRANSPARENT)
	var label := "viewport %s" % str(viewport_size)
	if root_rect.size.x <= 0.0 or root_rect.size.y <= 0.0:
		failures.append("%s: root rect should be nonzero" % label)
	if body_rect.size.x <= 0.0 or body_rect.size.y <= 0.0:
		failures.append("%s: body rect should be nonzero" % label)
	if left_rect.size.x <= 0.0 or left_rect.size.y <= 0.0:
		failures.append("%s: left case browser rect should be nonzero" % label)
	if not left_panel_visible or left_panel_text.find("Replay Cases") == -1:
		failures.append("%s: replay mode should keep Replay Cases browser available" % label)
	if game_rect.size.x <= 0.0 or game_rect.size.y <= 0.0:
		failures.append("%s: game area rect should be nonzero" % label)
	if game_viewport_rect.size.x <= 0.0 or game_viewport_rect.size.y <= 0.0:
		failures.append("%s: game viewport rect should be nonzero" % label)
	if inspector_rect.size.x <= 0.0 or inspector_rect.size.y <= 0.0:
		failures.append("%s: right inspector rect should be nonzero" % label)
	if settings_rect.size.x <= 0.0 or settings_rect.size.y <= 0.0:
		failures.append("%s: settings panel rect should be nonzero" % label)
	if bottom_rect.size.x <= 0.0 or bottom_rect.size.y <= 0.0:
		failures.append("%s: bottom bar rect should be nonzero" % label)
	if supported_minimum_size != ReplayVisuals.supported_shell_minimum_size():
		failures.append("%s: HUD should report the supported shell minimum size" % label)
	if root_rect.size.x < supported_minimum_size.x - 0.5:
		failures.append("%s: root should satisfy supported shell minimum width, root=%s minimum=%s" % [label, root_rect, supported_minimum_size])
	if root_rect.size.y < supported_minimum_size.y - 0.5:
		failures.append("%s: root should satisfy supported shell minimum height, root=%s minimum=%s" % [label, root_rect, supported_minimum_size])
	if left_rect.size.x < ReplayVisuals.LEFT_PANEL_WIDTH - 0.5:
		failures.append("%s: left case browser should keep its reserved width, left=%s" % [label, left_rect])
	if inspector_rect.size.x < ReplayVisuals.RIGHT_PANEL_MIN_WIDTH - 0.5:
		failures.append("%s: right inspector should keep its reserved width, inspector=%s" % [label, inspector_rect])
	if settings_rect.size.x > inspector_rect.size.x + 0.5:
		failures.append("%s: settings panel should stay within inspector width, inspector=%s settings=%s" % [label, inspector_rect, settings_rect])
	if game_rect.size.x < ReplayVisuals.GAME_AREA_MIN_WIDTH - 0.5:
		failures.append("%s: game area should keep its minimum width, game=%s" % [label, game_rect])
	if not _contains_rect(root_rect, body_rect):
		failures.append("%s: body should be inside root, root=%s body=%s left=%s game=%s inspector=%s" % [label, root_rect, body_rect, left_rect, game_rect, inspector_rect])
	if not _contains_rect(body_rect, game_rect):
		failures.append("%s: game area should be inside body, body=%s game=%s" % [label, body_rect, game_rect])
	if not _contains_rect(body_rect, left_rect):
		failures.append("%s: left case browser should be inside body, body=%s left=%s" % [label, body_rect, left_rect])
	if not _contains_rect(body_rect, inspector_rect):
		failures.append("%s: inspector should be inside body, body=%s inspector=%s" % [label, body_rect, inspector_rect])
	if not _contains_rect(game_rect, game_viewport_rect):
		failures.append("%s: game viewport should be inside game area, game=%s viewport=%s" % [label, game_rect, game_viewport_rect])
	if inspector_rect.end.x > root_rect.end.x + 0.5:
		failures.append("%s: inspector right edge should stay inside root, root=%s inspector=%s" % [label, root_rect, inspector_rect])
	if settings_rect.position.x < inspector_rect.position.x - 0.5 or settings_rect.end.x > inspector_rect.end.x + 0.5:
		failures.append("%s: settings panel should be horizontally reachable inside inspector, inspector=%s settings=%s" % [label, inspector_rect, settings_rect])
	if game_rect.end.x > inspector_rect.position.x + 0.5:
		failures.append("%s: game area should not overlap inspector, game=%s inspector=%s" % [label, game_rect, inspector_rect])
	if left_rect.end.x > game_rect.position.x + 0.5:
		failures.append("%s: left case browser should not overlap game area, left=%s game=%s" % [label, left_rect, game_rect])
	if bundle_status_text.find("Bundle: OK") == -1:
		failures.append("%s: top bundle status should stay compact and readable" % label)
	if bundle_detail_text.find("digest abc123") == -1:
		failures.append("%s: inspector should preserve detailed bundle status" % label)
	if not camera_status_text.begins_with("View:") or camera_status_text.find("above") == -1 or camera_status_text.find("Camera:") != -1:
		failures.append("%s: inspector should expose numeric view diagnostics without preset identity" % label)
	if viewport_hint_text.find("Quick") == -1 or viewport_hint_text.find("Space") == -1 or viewport_hint_text.find("Play / Pause") == -1:
		failures.append("%s: viewport should expose structured replay quick keycap/action hints" % label)
	if bottom_hint_text.find("Quick") == -1 or bottom_hint_text.find("Esc") == -1 or bottom_hint_text.find("Main Menu") == -1:
		failures.append("%s: bottom controls should expose structured replay quick keycap/action hints" % label)
	if game_area_panel_color != snapshot.get("board_background_color", Color.TRANSPARENT):
		failures.append("%s: game area shell should use board background colour" % label)
	if game_area_border_color == Color.TRANSPARENT:
		failures.append("%s: game area shell should expose a grid border colour" % label)
	if bottom_bar_border_color == Color.TRANSPARENT:
		failures.append("%s: bottom replay controls should expose a cockpit border colour" % label)
	var game_viewport: SubViewport = hud.game_viewport()
	if game_viewport == null:
		failures.append("%s: HUD should expose a game SubViewport" % label)
	elif game_viewport.get_node_or_null("WorldRoot") == null:
		failures.append("%s: WorldRoot should live inside HUD game SubViewport" % label)
	return failures


func _check_true_random_action_layout(hud: Node, viewport_size: Vector2i) -> Array:
	var failures: Array = []
	hud.set_snapshot({
		"trace_type": "live_4d",
		"random_mode": "true_random",
		"paused": false,
		"game_over": false,
		"last_command": "none",
		"last_command_status": "none",
		"state_hash": "manual-layout",
	}, false)
	await Engine.get_main_loop().process_frame
	var snapshot: Dictionary = hud.layout_contract_snapshot()
	var button_rect: Rect2 = snapshot.get("new_random_game_button_rect", Rect2())
	var body_rect: Rect2 = snapshot.get("body", Rect2())
	if not bool(snapshot.get("new_random_game_button_visible", false)):
		failures.append("live 4D viewport %s: true-random setup should expose New Random Game" % str(viewport_size))
	if button_rect.size.x <= 0.0 or not hud._cockpit_footer.get_global_rect().grow(1.0).encloses(button_rect):
		failures.append("live 4D viewport %s: visible New Random Game action should fit in the Game footer, button=%s body=%s" % [str(viewport_size), button_rect, body_rect])
	return failures


func _check_live_4d_cockpit_contract(hud: Node, viewport_size: Vector2i, replay_game_width: float) -> Array:
	var failures: Array = []
	var snapshot: Dictionary = hud.layout_contract_snapshot()
	var label := "live 4D viewport %s" % str(viewport_size)
	var viewport_hint_text := str(snapshot.get("viewport_hint_text", ""))
	var viewport_detail_text := str(snapshot.get("viewport_detail_text", ""))
	var bottom_hint_text := str(snapshot.get("bottom_hint_text", ""))
	var inspector_hint_text := str(snapshot.get("inspector_hint_text", ""))
	var top_status_badge_text := str(snapshot.get("top_status_badge_text", ""))
	var top_summary_text := str(snapshot.get("top_summary_text", ""))
	var restart_game_button_visible := bool(snapshot.get("restart_game_button_visible", false))
	var restart_game_button_text := str(snapshot.get("restart_game_button_text", ""))
	var restart_game_button_rect: Rect2 = snapshot.get("restart_game_button_rect", Rect2())
	var change_setup_button_visible := bool(snapshot.get("change_setup_button_visible", false))
	var change_setup_button_rect: Rect2 = snapshot.get("change_setup_button_rect", Rect2())
	var top_detail_text := str(snapshot.get("top_detail_text", ""))
	var authority_text := str(snapshot.get("authority_text", ""))
	var inspector_status_text := str(snapshot.get("inspector_status_text", ""))
	var bottom_bar_visible := bool(snapshot.get("bottom_bar_visible", true))
	var viewport_hints_visible := bool(snapshot.get("viewport_hints_visible", true))
	var left_panel_visible := bool(snapshot.get("left_panel_visible", true))
	var left_panel_text := str(snapshot.get("left_panel_text", ""))
	var game_rect: Rect2 = snapshot.get("game_area", Rect2())
	var inspector_rect: Rect2 = snapshot.get("right_inspector", Rect2())
	var deck_rect: Rect2 = snapshot.get("live_4d_deck", Rect2())
	var piece_module_rect: Rect2 = snapshot.get("piece_module_rect", Rect2())
	var view_module_rect: Rect2 = snapshot.get("view_module_rect", Rect2())
	var state_module_rect: Rect2 = snapshot.get("piece_state_module_rect", Rect2())
	var body_rect: Rect2 = snapshot.get("body", Rect2())
	var status_badge_color: Color = snapshot.get("top_status_badge_color", Color.TRANSPARENT)
	var status_badge_border_color: Color = snapshot.get("top_status_badge_border_color", Color.TRANSPARENT)
	var style_manager = hud.style_manager()
	if bool(snapshot.get("top_bundle_panel_visible", true)) or bool(snapshot.get("top_authority_panel_visible", true)):
		failures.append("%s: ordinary live play must hide replay bundle and implementation-authority chrome" % label)
	if bool(snapshot.get("integrity_panel_visible", true)) or bool(snapshot.get("bundle_detail_panel_visible", true)):
		failures.append("%s: ordinary live play must hide raw session/bundle diagnostics" % label)
	if authority_text.find("C++ PlainNDSession") == -1 or inspector_status_text.find("Engine      C++ PlainNDSession") == -1:
		failures.append("%s: hidden diagnostic routes should retain scoped implementation evidence" % label)
	if top_detail_text != "" or viewport_detail_text.find("Godot command/render shell") != -1:
		failures.append("%s: live shell detail should not dangle in top or viewport chrome" % label)
	if top_status_badge_text.find("[ GAME OVER ]") == -1 or top_status_badge_text.find("The stack reached the top") == -1:
		failures.append("%s: top status badge should expose user-facing game-over reason" % label)
	if status_badge_color != style_manager.get_color("state.error") or status_badge_border_color != style_manager.get_color("state.error"):
		failures.append("%s: game-over status badge should use error styling" % label)
	if not restart_game_button_visible or restart_game_button_text != "Play Again":
		failures.append("%s: live game-over status should expose a Play Again button" % label)
	if restart_game_button_rect.size.x <= 0.0 or not hud._cockpit_footer.get_global_rect().grow(1.0).encloses(restart_game_button_rect):
		failures.append("%s: visible Play Again action should fit in the Game footer, button=%s body=%s" % [label, restart_game_button_rect, body_rect])
	if not change_setup_button_visible or change_setup_button_rect.size.x <= 0.0 or not hud._cockpit_footer.get_global_rect().grow(1.0).encloses(change_setup_button_rect):
		failures.append("%s: visible Change Setup action should fit in the Game footer, button=%s body=%s" % [label, change_setup_button_rect, body_rect])
	if top_status_badge_text.find("out_of_bounds") != -1 or top_summary_text.find("out_of_bounds") != -1 or inspector_status_text.find("out_of_bounds") != -1:
		failures.append("%s: user-facing live status should not expose raw out_of_bounds reason" % label)
	if top_summary_text.find("SCORE") == -1 or top_summary_text.find("CLEARS") == -1 or top_summary_text.find("Speed") == -1:
		failures.append("%s: concise live summary should expose score, clears, and speed" % label)
	# Stage 56H-R3.2: internal piece identifiers stay in the detailed density.
	if top_summary_text.find("Active") != -1:
		failures.append("%s: concise live summary must not expose the internal active-piece identifier" % label)
	for diagnostic_copy in ["C++ PlainNDSession", "Godot shell", "Seed", "Topology", "Last input"]:
		if top_summary_text.find(diagnostic_copy) != -1:
			failures.append("%s: ordinary live summary should omit %s" % [label, diagnostic_copy])
	if viewport_hints_visible or viewport_hint_text != "":
		failures.append("%s: central board should not repeat partial Live 4D quick controls" % label)
	if bottom_bar_visible or bottom_hint_text != "":
		failures.append("%s: live bottom controls should be hidden or reduced without repeated hints" % label)
	if bottom_hint_text.find("Quit Replay") != -1 or viewport_hint_text.find("Quit Replay") != -1 or left_panel_text.find("Replay Cases") != -1:
		failures.append("%s: Live 4D mode should not show Quit Replay wording" % label)
	if left_panel_visible:
		failures.append("%s: Live 4D mode should hide the Replay Cases side panel" % label)
	if hud._right_scroll.is_visible_in_tree():
		failures.append("%s: shared cockpit must retire the legacy right-inspector guidance surface" % label)
	# The deck scrolls when constrained, so the modules' containing object is the
	# deck's row host, not the deck's visible rect. A module below the fold is
	# reachable by scrolling, which is the accepted constrained-size tradeoff;
	# a module outside the row host would be genuinely lost.
	var cockpit_snapshot: Dictionary = snapshot.get("live_cockpit", {})
	var rows_rect: Rect2 = cockpit_snapshot.get("deck_rows_rect", deck_rect)
	# In standard and wide shells Live 4D keeps the legend in the deck and moves
	# Piece State and View to a side column; narrow shells reflow all three below.
	var side_host: Rect2 = cockpit_snapshot.get("side_column_rect", Rect2())
	var state_host: Rect2 = side_host if str(cockpit_snapshot.get("deck_placement", "")) == "split" else rows_rect
	if not bool(snapshot.get("live_4d_deck_visible", false)) or not _contains_rect(rows_rect, piece_module_rect) or not _contains_rect(state_host, state_module_rect) or view_module_rect.size.y <= 0.0:
		failures.append("%s: shared cockpit must show Piece, View, and Piece State modules, state %s in %s" % [label, state_module_rect, state_host])
	if game_rect.intersects(deck_rect):
		failures.append("%s: primary board and shared cockpit deck must not overlap" % label)
	if replay_game_width > 0.0 and game_rect.size.x <= replay_game_width + 0.5:
		failures.append("%s: live game area should gain width after hiding the left replay panel, live=%s replay=%s" % [label, game_rect.size.x, replay_game_width])
	var piece_rows: Array = snapshot.get("piece_control_strip", {}).get("row_ids", [])
	# The legend names moves by on-screen direction and rotations by what they
	# mix; plane names remain on the glyph rows' semantics and in full help.
	for required in ["translate:Sideways", "translate:Near/far", "translate:Slice", "drop:Soft drop", "drop:Hard drop", "rotate:Spin", "rotate:Turn", "rotate:Tip", "rotate:Side↔W", "rotate:Up↔W", "rotate:Depth↔W", "session:Restart"]:
		if required not in piece_rows:
			failures.append("%s: authoritative Piece legend must include %s" % [label, required])
	# The 4D View module keeps what play needs: view turns and look. Fit stays
	# a header button and pointer gestures stay in the full help.
	var view_rows: Array = snapshot.get("view_control_strip", {}).get("row_ids", [])
	for required in ["view_exact:XZ", "view_exact:XW", "view_exact:ZW", "view_orient:Pitch", "view_orient:Yaw"]:
		if required not in view_rows:
			failures.append("%s: authoritative View module must include %s, got %s" % [label, required, view_rows])
	var next_piece_panel: Dictionary = snapshot.get("next_piece_panel", {})
	if not bool(next_piece_panel.get("visible", false)) or next_piece_panel.get("piece_name_text") != "CROSS4":
		failures.append("%s: Piece State module should expose the authoritative NEXT piece" % label)
	if float(next_piece_panel.get("minimum_height", 0.0)) > state_module_rect.size.y:
		failures.append("%s: NEXT panel should remain bounded within Piece State" % label)
	var hold_piece_panel: Dictionary = snapshot.get("hold_piece_panel", {})
	if not bool(hold_piece_panel.get("visible", false)) or hold_piece_panel.get("piece_name_text") != "EMPTY" or hold_piece_panel.get("status_text") != "Available · C":
		failures.append("%s: Piece State module should expose intentional authoritative HOLD state" % label)
	if float(hold_piece_panel.get("minimum_height", 0.0)) > state_module_rect.size.y:
		failures.append("%s: HOLD panel should remain bounded within Piece State" % label)
	var view_actions := hud.find_child("CockpitButtonPanel", true, false) as Control
	var live_view_row := hud.find_child("LiveViewActions", true, false) as Control
	var quick_settings := hud.find_child("QuickSettingsToggle", true, false) as Button
	var grid_toggle := hud.find_child("GridVisibilityToggle", true, false) as Button
	if view_actions == null or not view_actions.visible or view_actions.get_meta("semantic_role", "") != "interactive_button_panel":
		failures.append("%s: live navigation should expose persistent action buttons" % label)
	if not bool(snapshot.get("live_fit_view_button_visible", false)) or not bool(snapshot.get("live_reset_view_button_visible", false)):
		failures.append("%s: live View family should expose distinct Fit View and Reset View actions" % label)
	if snapshot.get("view_control_strip", {}).get("source") != "LiveInputContract" or bool(snapshot.get("camera_status_visible", true)):
		failures.append("%s: Standard live HUD should expose authoritative View guidance without numeric camera diagnostics" % label)
	if not bool(snapshot.get("view_action_menu_visible", false)) or str(snapshot.get("view_action_menu_text", "")) != "View Actions" or str(snapshot.get("view_action_menu_parent", "")) != "SecondaryViewControls":
		failures.append("%s: Live 4D should expose stateless View Actions below primary piece controls" % label)
	if quick_settings == null or quick_settings.text.find("Quick Settings") == -1:
		failures.append("%s: action row should expose a discoverable Quick Settings toggle" % label)
	elif quick_settings.text == "Show Quick Settings":
		quick_settings.pressed.emit()
		if quick_settings.text != "Hide Quick Settings":
			failures.append("%s: Quick Settings action should expose and report the detailed inspector" % label)
		quick_settings.pressed.emit()
	if grid_toggle == null or grid_toggle.text != "Grid: Border":
		failures.append("%s: action row should expose the current grid state" % label)
	else:
		grid_toggle.pressed.emit()
		if grid_toggle.text != "Grid: None":
			failures.append("%s: grid action should cycle from default Border to None" % label)
		grid_toggle.pressed.emit()
	if quick_settings != null and (quick_settings.get_parent() != live_view_row or quick_settings.get_meta("semantic_role", "") != "action_button" or quick_settings.get_theme_stylebox("normal") == null):
		failures.append("%s: Quick Settings should be an unmistakable styled action button" % label)
	if grid_toggle != null and (grid_toggle.get_parent() != live_view_row or grid_toggle.get_meta("semantic_role", "") != "action_button" or grid_toggle.get_theme_stylebox("normal") == null):
		failures.append("%s: Grid should be an unmistakable styled action button" % label)
	if live_view_row == null:
		failures.append("%s: live cockpit should keep one compact recovery/display row" % label)
	return failures


func _check_live_mode_progression(hud: Node, viewport_size: Vector2i) -> Array:
	var failures: Array = []
	hud.set_control_frame_snapshot({
		"translation_frame": "relative",
		"rotation_frame": "relative",
		"horizontal_axis": "+X",
		"depth_axis": "+Z",
		"slice_axis": "+W",
	})
	hud._apply_hud_density("standard")
	hud._set_keyboard_hints_visible(true)
	hud.set_live_2d_mode(false, false, "none")
	await Engine.get_main_loop().process_frame
	var two_d: Dictionary = hud.layout_contract_snapshot()
	if bool(two_d.get("view_action_menu_visible", true)) or hud._basis_panel.is_visible_in_tree() or hud._camera_panel.is_visible_in_tree() or hud._camera_status_label.is_visible_in_tree():
		failures.append("live 2D viewport %s: named views, basis, and legacy inspector diagnostics must be absent" % str(viewport_size))
	if two_d.get("view_control_strip", {}).get("row_ids", []) != ["view_orient:Yaw", "view_orient:Pitch", "view_orient:Yaw 90°", "view_orient:Pitch 90°", "view_orient:Front", "view_orient:Back", "view_framing:Zoom", "view_framing:Pan ↔", "view_framing:Pan ↕", "view_framing:Fit", "view_framing:Reset"]:
		failures.append("live 2D viewport %s: shared View module must contain exactly the 2D camera" % str(viewport_size))
	var two_d_piece_rows: Array = two_d.get("piece_control_strip", {}).get("row_ids", [])
	for required in ["translate:Move", "drop:Soft drop", "drop:Hard drop", "rotate:Right (CW)", "rotate:Left (CCW)", "session:Restart"]:
		if required not in two_d_piece_rows:
			failures.append("live 2D viewport %s: shared Piece module must include %s" % [str(viewport_size), required])

	hud.set_live_3d_mode(false, false, "none")
	await Engine.get_main_loop().process_frame
	var three_d: Dictionary = hud.layout_contract_snapshot()
	if not bool(three_d.get("view_action_menu_visible", false)) or str(three_d.get("view_action_menu_parent", "")) != "SecondaryViewControls":
		failures.append("live 3D viewport %s: stateless View Actions must remain available below piece controls" % str(viewport_size))
	if hud._basis_panel.is_visible_in_tree() or hud._camera_panel.is_visible_in_tree() or hud._camera_status_label.is_visible_in_tree():
		failures.append("live 3D viewport %s: 4D basis and legacy inspector diagnostics must stay hidden" % str(viewport_size))
	# Pointer gestures are named in the View header's tooltip and in Help.
	var three_d_view: Dictionary = three_d.get("view_control_strip", {})
	var three_d_view_rows: Array = three_d_view.get("row_ids", []) + three_d_view.get("pointer", []).map(func(operation): return "view_pointer:%s" % operation)
	for required in ["view_framing:Fit", "view_framing:Reset", "view_pointer:Orient", "view_pointer:Translate", "view_pointer:Zoom"]:
		if required not in three_d_view_rows:
			failures.append("live 3D viewport %s: shared View module must explain %s" % [str(viewport_size), required])
	var three_d_piece_rows: Array = three_d.get("piece_control_strip", {}).get("row_ids", [])
	for forbidden in ["translate:W", "rotate:XW", "rotate:YW", "rotate:ZW"]:
		if forbidden in three_d_piece_rows:
			failures.append("live 3D viewport %s: shared Piece module must omit %s" % [str(viewport_size), forbidden])

	var popup := hud._camera_view_action_menu.get_popup() as PopupMenu
	popup.popup()
	await Engine.get_main_loop().process_frame
	if not hud.live_interaction_owns_input():
		failures.append("live 3D View Actions popup must own keyboard input while open")
	popup.hide()
	await Engine.get_main_loop().process_frame
	if hud.live_interaction_owns_input():
		failures.append("closing View Actions must restore ordinary live input ownership")

	hud._apply_hud_density("compact")
	await Engine.get_main_loop().process_frame
	var compact: Dictionary = hud.layout_contract_snapshot()
	if bool(compact.get("controls_panel_visible", true)) or not bool(compact.get("next_piece_panel", {}).get("visible", false)) or not bool(compact.get("live_view_actions_visible", false)) or not bool(compact.get("piece_control_strip", {}).get("visible", false)):
		failures.append("live compact density must reduce detailed help while retaining NEXT, piece controls, and action families")
	hud._apply_hud_density("detailed")
	await Engine.get_main_loop().process_frame
	var detailed: Dictionary = hud.layout_contract_snapshot()
	if not bool(detailed.get("live_4d_deck_visible", false)) or hud._camera_panel.is_visible_in_tree() or hud._integrity_panel.is_visible_in_tree() or hud._bundle_detail_panel.is_visible_in_tree():
		failures.append("live detailed density should retain the shared deck without restoring legacy engine/bundle diagnostics")
	hud._apply_hud_density("standard")
	return failures


func _check_keyboard_hint_visibility_setting(hud: Node) -> Array:
	var failures: Array = []
	hud._set_keyboard_hints_visible(false)
	await Engine.get_main_loop().process_frame
	var replay_hidden: Dictionary = hud.layout_contract_snapshot()
	if bool(replay_hidden.get("viewport_hints_visible", true)) or bool(replay_hidden.get("bottom_hints_visible", true)):
		failures.append("keyboard hint setting should hide replay hint strips")
	hud.set_live_4d_mode(false, false, "none", "", 0.5)
	await Engine.get_main_loop().process_frame
	hud._set_keyboard_hints_visible(false)
	hud.set_replay_mode_labels(false, 1.0, false)
	await Engine.get_main_loop().process_frame
	var replay_restored_hidden: Dictionary = hud.layout_contract_snapshot()
	if bool(replay_restored_hidden.get("viewport_hints_visible", true)) or bool(replay_restored_hidden.get("bottom_hints_visible", true)):
		failures.append("live-mode declutter should not forget hidden keyboard hints")
	hud._set_keyboard_hints_visible(true)
	await Engine.get_main_loop().process_frame
	var replay_visible: Dictionary = hud.layout_contract_snapshot()
	if not bool(replay_visible.get("viewport_hints_visible", false)) or not bool(replay_visible.get("bottom_hints_visible", false)):
		failures.append("keyboard hint setting should restore replay hint strips")
	return failures


func _check_live_control_maps() -> Array:
	var failures: Array = []
	var live_4d_groups := ReplayHud.live_4d_control_hint_groups()
	var group_names: Array = []
	var flattened := ""
	for group in live_4d_groups:
		group_names.append(str(group.get("group", "")))
		for item in group.get("items", []):
			flattened += "%s %s\n" % [str(item[0]), str(item[1])]
	for required_group in ["Piece movement", "Piece rotation", "Exact camera rotation", "Drop", "Slice orientation", "Framing", "Pointer", "Session", "Navigation"]:
		if not group_names.has(required_group):
			failures.append("Live 4D controls should include %s group" % required_group)
	for required in ["A / D", "W / S", "Q / E", "R / T", "F / G", "V / B", "Y / U", "H / J", "N / M", "I / K", "O / L", "- / = / +", "Left Drag", "Right Drag", "Wheel"]:
		if flattened.find(required) == -1:
			failures.append("Live 4D control map should include %s" % required)
	var group_items := {}
	var group_notes := {}
	for group in live_4d_groups:
		group_items[str(group.get("group", ""))] = group.get("items", [])
		group_notes[str(group.get("group", ""))] = str(group.get("note", ""))
	_assert_group_items(
		failures,
		group_items,
		"Piece movement",
		[["A / D", "Visible X - / +"], ["W / S", "Visible Z - / +"], ["Q / E", "Slice W - / +"]]
	)
	_assert_group_items(
		failures,
		group_items,
		"Exact camera rotation",
		[["1 / 2", "XZ - / +"], ["3 / 4", "XW - / + (re-slice)"], ["5 / 6", "ZW - / + (re-slice)"]]
	)
	_assert_group_items(
		failures,
		group_items,
		"Piece rotation",
		[["R / T", "XY"], ["F / G", "XZ"], ["V / B", "YZ"], ["Y / U", "XW"], ["H / J", "YW"], ["N / M", "ZW"]]
	)
	if str(group_notes.get("Piece rotation", "")).find("Left: CCW") == -1 or str(group_notes.get("Piece rotation", "")).find("Right: CW") == -1:
		failures.append("Live 4D rotation group should include one section-level CCW/CW note")
	for item in group_items.get("Piece rotation", []):
		if str(item[1]).find("Rotate") != -1:
			failures.append("Live 4D rotation row should not repeat Rotate wording: %s" % str(item))
	_assert_group_items(
		failures,
		group_items,
		"Slice orientation",
		[["I / K", "Pitch up / down"], ["O / L", "Yaw left / right"]]
	)
	_assert_group_items(
		failures,
		group_items,
		"Framing",
		[["- / = / +", "Zoom out / in"], ["Double-click / 9", "Fit View (framing only)"], ["0", "Reset View (basis, slice orientation, framing)"]]
	)
	_assert_group_items(
		failures,
		group_items,
		"Pointer",
		[["Left Drag", "Orient slices"], ["Right Drag", "Translate framing"], ["Wheel", "Zoom"]]
	)
	_assert_group_items(failures, group_items, "Drop", [["Shift", "Soft Drop"], ["Space", "Hard Drop"]])
	_assert_group_items(
		failures,
		group_items,
		"Session",
		[["P", "Pause"], ["Backspace", "Restart Game"]]
	)
	if not ReplayHud.quick_control_hint_groups("live_4d").is_empty():
		failures.append("Live 4D should not expose a partial quick-control map")
	return failures


func _assert_group_items(failures: Array, group_items: Dictionary, group_name: String, expected_items: Array) -> void:
	var actual_items: Array = group_items.get(group_name, [])
	if actual_items.size() != expected_items.size():
		failures.append("%s controls should have %d compact rows, got %d" % [group_name, expected_items.size(), actual_items.size()])
		return
	for index in range(expected_items.size()):
		if str(actual_items[index][0]) != str(expected_items[index][0]) or str(actual_items[index][1]) != str(expected_items[index][1]):
			failures.append("%s controls row %d should be %s, got %s" % [group_name, index, str(expected_items[index]), str(actual_items[index])])


func _contains_rect(container: Rect2, child: Rect2) -> bool:
	return (
		child.position.x >= container.position.x - 0.5
		and child.position.y >= container.position.y - 0.5
		and child.end.x <= container.end.x + 0.5
		and child.end.y <= container.end.y + 0.5
	)
