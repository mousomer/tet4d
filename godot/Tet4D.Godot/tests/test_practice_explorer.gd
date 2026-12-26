extends RefCounted

const Practice = preload("res://scripts/presentation/practice_explorer.gd")
const InputContract = preload("res://scripts/input/live_input_contract.gd")
const DirectionProbe = preload("res://tests/support/legend_direction_probe.gd")
const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
var failures: Array = []
var completed := false


func run() -> Array:
	var bridge = Bridge.new()
	_check(bridge.is_available(), "native provider available")
	_check_native_candidate_adapter()
	for dimension in [3, 4]:
		_model_contract(bridge, dimension)
	var tree := Engine.get_main_loop() as SceneTree
	var original_size := tree.root.size
	tree.root.size = Vector2i(1280, 800)
	var root := (load("res://scenes/game_bootstrap.tscn") as PackedScene).instantiate()
	tree.root.add_child(root)
	var app = root.get_node("App")
	app.set_process(false)
	await tree.process_frame
	await tree.process_frame
	var hud = root.get_node("ReplayHud")
	app._return_to_main_menu()
	var entry := InputEventKey.new()
	entry.keycode = KEY_E
	entry.pressed = true
	app._input(entry)
	_check(app._practice != null and app._mode == "live_4d", "main-menu E enters 4D Explorer")
	await _check_2d_access(tree, app, hud)
	await _check_surface_ui(tree, app, hud)
	await _check_shared_space_tab(tree, app, hud)
	for dimension in [3, 4]:
		var previous_panel = hud._explorer_cockpit.panel
		previous_panel._tabs.current_tab = 0
		var previous_tabs_id: int = previous_panel._tabs.get_instance_id()
		app._practice_action("dimension_%d" % dimension)
		await tree.process_frame
		await tree.process_frame
		_check(hud._explorer_cockpit.panel._tabs.get_instance_id() == previous_tabs_id and hud._explorer_cockpit.panel._tabs.current_tab == 0, "%dD dimension switch retains the actual Explorer tabs and selection" % dimension)
		hud._explorer_cockpit.panel._tabs.current_tab = 0
		app._fit_view()
		var model = app._practice
		_check(model != null and model.dimension() == dimension, "%dD practice initialized" % dimension)
		var initial: Array = model.cells.duplicate(true)
		var hash_before := _native_hash(app, dimension)
		app._process(120.0)
		_check(model.cells == initial and _native_hash(app, dimension) == hash_before, "%dD elapsed time cannot move, lock or advance native state" % dimension)
		_check(hud._explorer_cockpit.panel._tabs.get_tab_count() == 3 and hud._explorer_cockpit.panel._tabs.get_child(0).name == "View" and hud._explorer_cockpit.panel._tabs.get_child(1).name == "Piece" and hud._explorer_cockpit.panel._tabs.get_child(2).name == "Space", "%dD Explorer tabs are View | Piece | Space in every dimension" % dimension)
		var panel_text := ""
		for label in hud._explorer_cockpit.panel.find_children("*", "Label", true, false):
			panel_text += label.text + "\n"
		_check(not panel_text.contains("Coordinates") and not panel_text.contains("Selected cell") and not panel_text.contains("Local view yaw"), "%dD Explorer omits raw debug readouts" % dimension)
		_check(hud._explorer_cockpit.panel.visible and not hud._piece_preview_row.visible, "%dD practice controls replace ordinary object controls" % dimension)
		_check(app._current_snapshot.probe_markers.is_empty(), "%dD entry draws no target or slice dot" % dimension)
		var target_buttons: Array = hud._explorer_cockpit.panel.find_children("*", "Button", true, false).filter(func(button): return button.get_meta("practice_action", "") == "target")
		_check(target_buttons.size() == 1, "%dD Piece page offers New target" % dimension)
		if target_buttons.size() == 1:
			target_buttons[0].pressed.emit()
			_check(model.target.size() == dimension and app._current_snapshot.probe_markers.size() == 1 and not model.cells.has(model.target), "%dD New target draws one marker away from the object" % dimension)
			model.target = []
			app._refresh_practice_snapshot()
		var active_nodes: Array = app._renderer._cell_root.get_children().filter(func(node): return node.get_meta("presentation_role", "") == "active")
		# Geometry belongs to one appearance prototype; subsequent identities are
		# lightweight nodes. Both objects must use the same rendered batch key.
		_check(active_nodes.size() > 1 and active_nodes[0].get_meta("board_batch_key") == active_nodes[1].get_meta("board_batch_key"), "%dD Explorer does not draw a separate origin dot on its first object cell" % dimension)
		_check(hud._piece_control_strip.is_visible_in_tree() and hud._live_view_control_strip.is_visible_in_tree(), "%dD object helper and unified VIEW helper remain accessible" % dimension)
		_check(hud._live_view_control_strip.get_parent() == hud._explorer_cockpit.panel.view_controls_host and not hud._live_4d_view_module.visible, "%dD VIEW helper is mounted once with the clickable controls, without a lower duplicate" % dimension)
		_check(hud._live_view_control_strip.get_combined_minimum_size().y >= hud._live_view_control_strip._body.get_combined_minimum_size().y, "%dD full view helper reports its complete content height to cockpit fitting" % dimension)
		var piece_help: Dictionary = hud._piece_control_strip.deterministic_snapshot()
		_check(not piece_help.roles.has("drop") and not piece_help.roles.has("hold"), "%dD practice helper omits unsupported drop and hold" % dimension)
		_check(piece_help.plane_glyphs.size() == (3 if dimension == 3 else 6) and piece_help.compass_keys.size() >= 4, "%dD full helper includes all rotation glyphs and movement keys" % dimension)
		var help_text := JSON.stringify(piece_help)
		_check(help_text.contains("Z/X") and help_text.contains("Retry object"), "%dD full practice help includes MacBook-accessible Y keys and Retry" % dimension)
		var view_help: Dictionary = hud._live_view_control_strip.deterministic_snapshot()
		_check(view_help.roles.has("view_framing") and (dimension == 2 or not view_help.pointer.is_empty()), "%dD full view helper includes framing, and gestures where a camera turns" % dimension)
		if dimension == 4:
			_check(view_help.roles.has("view_exact") and view_help.roles.has("view_orient"), "4D full helper includes basis and slice orientation")
		for button in hud._explorer_cockpit.panel.find_children("*", "Button", true, false):
			_check(button.focus_mode == Control.FOCUS_NONE, "%dD dynamically created controls preserve the live keyboard capture policy" % dimension)
		for tab in range(3):
			hud._explorer_cockpit.panel._tabs.current_tab = tab
			await tree.process_frame
			await tree.process_frame
			var page: ScrollContainer = hud._explorer_cockpit.panel._tabs.get_child(tab)
			_check(page.size.y > 0 and page.size.x > 0, "%dD tab %d has usable content geometry" % [dimension, tab])
			_check(hud._explorer_cockpit.panel.get_global_rect().end.x <= tree.root.get_visible_rect().end.x + 1.0, "%dD tab %d stays inside logical viewport width: panel=%s viewport=%s" % [dimension, tab, hud._explorer_cockpit.panel.get_global_rect(), tree.root.get_visible_rect()])
		hud._explorer_cockpit.panel._tabs.current_tab = 0
		app._ensure_live_game_paused_for_focus_loss()
		_check(not app._live_mode_paused(), "%dD gravity-free practice does not become stuck paused after focus loss" % dimension)
		var before: Array = model.cells.duplicate(true)
		var up := InputEventKey.new()
		up.pressed = true
		up.keycode = KEY_Z
		app._unhandled_input(up)
		_check(model.cells != before, "%dD Z moves object up" % dimension)
		up.keycode = KEY_X
		app._unhandled_input(up)
		_check(model.cells == before, "%dD X reverses Y movement" % dimension)
		for retired in [KEY_PAGEUP, KEY_PAGEDOWN]:
			up.keycode = retired
			app._unhandled_input(up)
			_check(model.cells == before, "%dD %s is retired from Explorer" % [dimension, OS.get_keycode_string(retired)])
		await _check_stable_panel(tree, app, hud, dimension)
		await _check_view_and_replacement(tree, app, hud, dimension)
		await _check_layout_stability(tree, app, hud, dimension)
		await _check_unified_view_controls(tree, app, hud, dimension)
		if dimension == 4:
			await _check_y_view_controls(tree, app, hud)
		# Existing relative owner, exercised through the actual app dispatch.
		app._translation_frame = "relative"
		if dimension == 3:
			app._camera_rig.nudge_yaw(PI / 2.0)
			app._camera_rig._process(10.0)
		else:
			app._apply_live_4d_basis_turn("xw", 1)
			app._set_live_4d_local_orientation(PI / 2.0, 0.0)
		var expected: String = app._control_frame_mapping(dimension).translation_command("move_x_pos", "relative")
		_check(not hud._piece_control_strip.deterministic_snapshot().roles.has("drop"), "%dD camera/basis updates retain practice helper roles" % dimension)
		hud._apply_hud_density("compact" if hud._hud_density != "compact" else "standard")
		_check(hud._live_view_control_strip.deterministic_snapshot().roles.has("view_framing"), "%dD density refresh retains the full view helper" % dimension)
		_check(hud._live_view_control_strip.get_combined_minimum_size().y >= hud._live_view_control_strip._body.get_combined_minimum_size().y, "%dD density refresh retains complete helper fitting height" % dimension)
		var oracle = Practice.new(bridge)
		_check(oracle.begin(app._current_snapshot), "query oracle initializes")
		oracle.cells = model.cells.duplicate(true)
		oracle.command(expected)
		var event := InputEventAction.new()
		event.action = "explorer_move_x_pos"
		event.pressed = true
		app._unhandled_input(event)
		_check(model.cells == oracle.cells, "%dD keyboard camera-relative displacement matches native query" % dimension)
		app._publish_legend_screen_directions()
		var helper_directions: Dictionary = app._legend_screen_directions(dimension)
		var helper_shape: Array = app._renderer.presented_board_shape()
		for axis in "xyzw".substr(0, dimension):
			var mapped_axis: Dictionary = app._control_frame_mapping(dimension).axis_for_local(axis)
			_check(helper_directions[axis] == app._board_axis_screen_direction(helper_shape, mapped_axis.axis, mapped_axis.sign * (-1 if axis == "y" else 1)), "%dD ROTATE helper preserves mapped %s axis/sign" % [dimension, axis])
		for intent in helper_directions:
			if not intent.begins_with("move_"): continue
			var mapped_move: String = app._control_frame_mapping(dimension).translation_command(intent, "relative")
			_check(helper_directions[intent] == app._board_axis_screen_direction(helper_shape, "xyzw".find(mapped_move.get_slice("_", 1)), 1 if mapped_move.ends_with("pos") else -1), "%dD MOVE helper matches dispatched %s" % [dimension, intent])
		_check(hud._piece_control_strip._glyphs.all(func(glyph): return app._legend_directions_close(glyph.directions(), helper_directions)), "%dD every piece glyph consumes shared projected directions" % dimension)
		var remapped := false
		for plane in InputContract.explorer_profile(dimension).rotation_planes:
			for sign in ["neg", "pos"]:
				var command: String = plane["negative_command" if sign == "neg" else "positive_command"]
				var mapped: String = app._control_frame_mapping(dimension).rotation_command(command, "relative")
				remapped = remapped or mapped != command
				model.retry()
				model.command(mapped)
				var expected_rotation: Array = model.cells.duplicate(true)
				for button in [false, true]:
					var glyph = hud._piece_control_strip._glyphs.filter(func(candidate): return candidate.plane_name() == str(plane.label).to_upper())[0]
					var flashes := int(glyph.get_parent().get_meta("legend_flash_count", 0))
					model.retry()
					if button:
						hud._explorer_cockpit.panel._dimensional_controls.filter(func(control): return control.get_meta("practice_action") == command)[0].pressed.emit()
					else:
						var rotation_event := InputEventAction.new()
						rotation_event.action = plane["negative_action" if sign == "neg" else "positive_action"]
						rotation_event.pressed = true
						app._unhandled_input(rotation_event)
					_check(model.cells == expected_rotation, "%dD %s button=%s uses shared camera-relative rotation" % [dimension, command, button])
					_check(int(glyph.get_parent().get_meta("legend_flash_count", 0)) == flashes + 1, "%dD keyboard/button rotation flashes its local helper plane" % dimension)
		_check(remapped, "%dD rotation coverage exercises a changed camera/basis mapping" % dimension)
		before = model.cells.duplicate(true)
		if dimension == 4:
			var basis: Array = app._live_4d_basis.slots()
			var presentation = app._renderer._presentation
			var followed: Array = presentation.active_layer_indices()
			_check(not followed.is_empty() and app._practice_slice == -1, "uninspected 4D emphasis follows the object like Play")
			app._practice_action("slice_pos")
			_check(model.cells == before and app._live_4d_basis.slots() == basis and app._practice_slice >= 0, "slice selection is independent of object and basis")
			var inspected: Array = app._renderer._presentation.active_layer_indices()
			_check(inspected.size() == 1 and not followed.has(inspected[0]) and app._renderer._presentation.projection.mapper.semantic_slice_coordinate(inspected[0]) == app._practice_slice, "first Slice step emphasizes the inspected layer beyond the object")
			var framed: Array = app._renderer._grid._active_frames.filter(func(frame): return frame.visible).map(func(frame): return int(frame.get_meta("presentation_layer")))
			_check(framed == inspected, "the active-slice frame draws the inspected layer")
			_check(app._current_snapshot.probe_markers.is_empty(), "slice inspection never draws an entry-point dot")
			app._practice_action("basis_zw_pos")
			_check(model.cells == before and app._practice_slice == -1 and not app._current_snapshot.has("inspected_slice"), "basis change preserves object and returns emphasis to the object")
			_check(hud._live_4d_basis_snapshot.slots == app._live_4d_basis.slots(), "in-place practice refresh keeps the displayed view basis current")
		app._practice_action("view_reset")
		_check(model.cells == before, "%dD composite view reset preserves object" % dimension)
		if dimension == 4:
			_check(app._practice_slice == -1 and app._live_4d_basis.is_identity(), "Reset View restores canonical basis and object-following slice emphasis")
		app._practice_action("retry")
		_check(model.cells == initial, "%dD deterministic retry restores exact initial object" % dimension)
		for forbidden in ["tick", "hard_drop", "hold", "soft_drop"]:
			app._practice_action(forbidden)
		_check(model.cells == initial and _native_hash(app, dimension) == hash_before, "%dD game actions cannot leak into Sandbox or native session" % dimension)
		app._return_to_main_menu()
		if dimension == 4:
			app._input(entry)
		else:
			app._practice_action("dimension_3")
		_check(app._is_live_viewer_active(), "%dD choosing Explorer again returns from the menu" % dimension)
		_check(app._practice == model and model.cells == initial, "%dD menu return retains detached practice" % dimension)
		app._practice_action("play")
		_check(not hud._live_view_control_strip.deterministic_snapshot().practice and hud._live_view_control_strip.get_parent() == hud._live_4d_view_module, "%dD Play restores the ordinary passive VIEW component" % dimension)
		_check(app._practice == null and not hud._explorer_cockpit.panel.visible and hud._piece_preview_row.visible, "%dD Play restores ordinary controls" % dimension)
		if dimension == 4:
			_check(not app._live_4d_basis._free_inspection and int(app._live_4d_basis.slots()[1]) == 2, "Play restores the Y-fixed gameplay basis")
		_check(hud._piece_control_strip.deterministic_snapshot().roles.has("drop"), "%dD Play restores normal drop helper" % dimension)
		active_nodes = app._renderer._cell_root.get_children().filter(func(node): return node.get_meta("presentation_role", "") == "active")
		_check(active_nodes.size() > 1 and active_nodes[0].get_child_count() == active_nodes[1].get_child_count() + 1, "%dD ordinary Play retains its existing origin marker" % dimension)
		var play_hash := _native_hash(app, dimension)
		for key in [KEY_Z, KEY_X]:
			var practice_key := InputEventKey.new()
			practice_key.keycode = key
			practice_key.pressed = true
			app._unhandled_input(practice_key)
		_check(_native_hash(app, dimension) == play_hash, "%dD practice Y shortcuts do not leak into ordinary Play" % dimension)
		var live_before: Dictionary = app._current_snapshot.duplicate(true)
		app._process(app._live_gravity_interval_seconds)
		_check(app._current_snapshot != live_before, "%dD ordinary Play has automatic native gravity again" % dimension)
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	completed = true
	return failures


func _model_contract(bridge, dimension: int) -> void:
	var dims: Array = [8, 10, 8] if dimension == 3 else [8, 10, 8, 8]
	var source: Array = [[0, 0, 0], [1, 0, 0], [1, 1, 0]] if dimension == 3 else [[0, 0, 0, 0], [1, 0, 0, 0], [1, 1, 0, 0]]
	var snapshot := {"dimension": dimension, "board_shape": dims, "active_cells": []}
	for cell in source:
		snapshot.active_cells.append({"position": cell})
	var model = Practice.new(bridge)
	_check(model.begin(snapshot), "%dD fixture initialized" % dimension)
	var initial: Array = model.cells.duplicate(true)
	var expected: Array = [[3, 4, 3], [4, 4, 3], [4, 5, 3]] if dimension == 3 else [[3, 4, 3, 3], [4, 4, 3, 3], [4, 5, 3, 3]]
	_check(initial == expected, "%dD fixed coordinate oracle for native normalization/centering" % dimension)
	var face_steps: Array = model.neighbors()
	model.select_next_cell()
	_check(model.selected_cell == 1, "model cell inspection remains available without player dispatch")
	_check(model.neighbors()[0].target == bridge.query_topology_axis_wrap_cell_step(dims, [], model.cells[1], 0, -1).get("target"), "inspection neighbors still come from native query")
	model.selected_cell = 0
	_check(face_steps[0].target == ([2, 4, 3] if dimension == 3 else [2, 4, 3, 3]), "%dD native -X neighbor matches canonical coordinate oracle" % dimension)
	for axis in "xyzw".substr(0, dimension):
		_check(model.command("move_%s_pos" % axis) and model.command("move_%s_neg" % axis), "%dD %s both directions accepted" % [dimension, axis])
		_check(model.cells == initial, "%dD opposite %s restores exact coordinates" % [dimension, axis])
	for plane in ["xy", "xz", "yz", "xw", "yw", "zw"]:
		if dimension == 3 and "w" in plane:
			continue
		for turn in range(4):
			_check(model.command("rotate_%s_pos" % plane), "%dD %s quarter-turn accepted" % [dimension, plane])
		_check(model.cells == initial, "%dD four %s turns restore exact pose" % [dimension, plane])
		model.command("rotate_%s_pos" % plane)
		model.command("rotate_%s_neg" % plane)
		_check(model.cells == initial, "%dD inverse %s restores exact pose" % [dimension, plane])
	# Explicit wall exhaustion: reject the whole object, including Y's top edge.
	for axis in "xyzw".substr(0, dimension):
		model.retry()
		for attempt in range(12):
			model.command("move_%s_neg" % axis)
		var wall: Array = model.cells.duplicate(true)
		_check(not model.command("move_%s_neg" % axis) and model.cells == wall, "%dD %s wall rejection is atomic" % [dimension, axis])
		_check(model.neighbors().size() == dimension * 2, "%dD native neighbor directions explicit" % dimension)
	model.retry()
	_check(model.cells == initial, "%dD retry restores initial native geometry" % dimension)
	var detached: Dictionary = model.snapshot(true, 3 if dimension == 4 else 2, 0)
	_check(detached.probe_markers.size() == dimension * 2, "%dD only requested neighbor dots are drawn" % dimension)
	_check(model.place_target(), "%dD New target finds a native-legal target" % dimension)
	var first_target: Array = model.target.duplicate()
	_check(model.snapshot(false, 3 if dimension == 4 else 2, -1).probe_markers.size() == 1, "%dD New target explicitly adds one target marker" % dimension)
	_check(not model.cells.has(first_target) and first_target[1] != model.cells[0][1], "%dD target starts away from the object and needs Y movement" % dimension)
	# Reach it through ordinary deliberate commands, one axis at a time.
	var reached := true
	var anchor: Array = model.cells[0].duplicate()
	for axis in dimension:
		var delta: int = int(first_target[axis]) - int(anchor[axis])
		for step in absi(delta):
			reached = model.command("move_%s_%s" % ["xyzw"[axis], "pos" if delta > 0 else "neg"]) and reached
	_check(reached and model.cells.has(first_target), "%dD the marked target is reachable by deliberate moves" % dimension)
	model.retry()
	_check(model.place_target(), "%dD a second target is available" % dimension)
	_check(signi(int(first_target[1]) - int(initial[0][1])) == -signi(int(model.target[1]) - int(initial[0][1])), "%dD successive targets alternate Y direction" % dimension)
	model.target = []
	_check(detached.state_hash == "" and detached.practice and detached.locked_cells.is_empty(), "practice rendering never claims gameplay identity or locks")
	detached.active_cells.clear()
	_check(model.cells == initial, "render inputs cannot alias authoritative query results")
	_check(not model.command("move_w_neg") if dimension == 3 else not model.command("rotate_xq_pos"), "invalid dimensional command rejected")
	var narrow_shape: Array = [2, 4, 2] if dimension == 3 else [2, 4, 2, 2]
	var square: Array = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [1, 1, 0]] if dimension == 3 else [[0, 0, 0, 0], [1, 0, 0, 0], [0, 1, 0, 0], [1, 1, 0, 0]]
	var narrow := {"dimension": dimension, "board_shape": narrow_shape, "active_cells": []}
	for cell in square:
		narrow.active_cells.append({"position": cell})
	_check(model.begin(narrow), "%dD an even-width piece fits an exactly matching even board extent" % dimension)
	var tiny := {"dimension": dimension, "board_shape": [1, 4, 1] if dimension == 3 else [1, 4, 1, 1], "piece_set_id": "embedded_2d", "active_cells": [{"position": [0, 1, 0] if dimension == 3 else [0, 1, 0, 0]}]}
	_check(model.begin(tiny), "replacement boundary fixture initializes")
	var tiny_cells: Array = model.cells.duplicate(true)
	_check(not model.replace_piece(0) and model.cells == tiny_cells and model.selected_piece == -1, "a native catalogue piece that does not fit is rejected atomically")
	_check(not model.replace_piece(-1) and not model.replace_piece(9999) and model.cells == tiny_cells, "unavailable replacements preserve the previous object")


func _native_hash(app, dimension: int) -> String:
	return app._live_bridge.live_state_hash(dimension)


func _check_stable_panel(tree: SceneTree, app, hud, dimension: int) -> void:
	var panel = hud._explorer_cockpit.panel
	var dimension_controls: Array = panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id())
	panel._tabs.current_tab = 0
	panel.configure(4 if dimension == 3 else 3)
	panel.configure(dimension)
	_check(panel._tabs.current_tab == 0 and dimension_controls == panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id()), "%dD dimension changes retain Explorer tabs and controls" % dimension)
	panel._tabs.current_tab = 1
	for frame in range(4):
		await tree.process_frame
	var scroll: ScrollContainer = panel._tabs.get_child(1)
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await tree.process_frame
	var position := scroll.scroll_vertical
	var panel_id: int = panel.get_instance_id()
	var button_ids: Array = panel.find_children("*", "Button", true, false).map(func(button): return button.get_instance_id())
	var helper_ids: Array = hud._piece_control_strip.find_children("*", "Label", true, false).map(func(label): return label.get_instance_id())
	var events := {"theme": 0, "reparent": 0}
	panel._title.theme_changed.connect(func(): events.theme += 1)
	hud._piece_control_strip.tree_exiting.connect(func(): events.reparent += 1)
	for key in [KEY_Z, KEY_X, KEY_Z, KEY_X]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		app._unhandled_input(event)
		await tree.process_frame
		_check(hud._explorer_cockpit.panel.get_instance_id() == panel_id and panel._tabs.current_tab == 1, "%dD movement preserves Explorer panel identity and selected tab" % dimension)
		_check(scroll.scroll_vertical == position, "%dD movement preserves side-panel scroll position" % dimension)
	_check(events.theme == 0 and events.reparent == 0, "%dD movement neither restyles the panel nor reparents helper controls" % dimension)
	_check(button_ids == panel.find_children("*", "Button", true, false).map(func(button): return button.get_instance_id()), "%dD movement preserves every Explorer button" % dimension)
	_check(helper_ids == hud._piece_control_strip.find_children("*", "Label", true, false).map(func(label): return label.get_instance_id()), "%dD movement preserves helper rows" % dimension)
	panel._tabs.current_tab = 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append("Practice Explorer: " + message)


func _check_view_and_replacement(tree: SceneTree, app, hud, dimension: int) -> void:
	var model = app._practice
	var original_piece: int = model.selected_piece
	var original_cells: Array = model.cells.duplicate(true)
	var original_target: Array = model.target.duplicate()
	var original_cell: int = model.selected_cell
	var hash_before := _native_hash(app, dimension)
	var panel = hud._explorer_cockpit.panel
	var dimension_controls: Array = panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id())
	panel._tabs.current_tab = 0
	panel.configure(4 if dimension == 3 else 3)
	panel.configure(dimension)
	_check(panel._tabs.current_tab == 0 and dimension_controls == panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id()), "%dD dimension changes retain Explorer tabs and controls" % dimension)
	panel._tabs.current_tab = 1
	await tree.process_frame
	var scroll: ScrollContainer = panel._tabs.get_child(1)
	scroll.scroll_vertical = 20
	await tree.process_frame
	var scroll_position := scroll.scroll_vertical
	var controls: Array = panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id())
	var piece_rows: Array = hud._piece_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id())
	var view_rows: Array = hud._live_view_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id())
	if dimension == 3:
		app._camera_rig.nudge_yaw(PI)
		app._camera_rig._process(10.0)
	else:
		app._set_live_4d_local_orientation(PI, 0.0)
	app._publish_legend_screen_directions()
	hud._live_binding_signature = "stale-test-binding-signature"
	hud._window_mode_poll_accumulator = 1.0
	hud._process(0.3)
	_check(piece_rows == hud._piece_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id()), "%dD periodic binding refresh preserves helper rows" % dimension)
	var operations := ["view_fit", "view_reset", "move_x_pos", "move_x_neg", "retry", "dimension_%d" % dimension]
	if dimension == 4:
		operations.append_array(["basis_xw_pos", "basis_xw_neg", "basis_zw_pos", "basis_zw_neg", "slice_pos", "slice_neg", "view_reset"])
	for operation in operations:
		app._practice_action(operation)
		app._publish_legend_screen_directions()
		await tree.process_frame
		_check(piece_rows == hud._piece_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id()), "%dD %s preserves piece helper row instances" % [dimension, operation])
		_check(view_rows == hud._live_view_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id()), "%dD %s preserves view helper row instances" % [dimension, operation])
		_check(panel._tabs.current_tab == 1 and scroll.scroll_vertical == scroll_position, "%dD %s preserves the selected right pane and scroll" % [dimension, operation])
	_check(model.piece_names().size() > 1 and original_piece >= 0, "%dD configured native catalogue supplies selectable pieces" % dimension)
	var choice := posmod(original_piece + 1, model.piece_names().size())
	app._practice_action("target")
	var marked_target: Array = model.target.duplicate()
	var basis: Array = app._live_4d_basis.slots()
	var orientation: Dictionary = app._live_4d_local_orientation.snapshot()
	var inspected_slice: int = app._practice_slice
	var camera: Dictionary = app._camera_rig.presentation_snapshot()
	panel._pieces.item_selected.emit(choice)
	_check(model.selected_piece == choice and app._current_snapshot.current_piece == model.piece_names()[choice], "%dD native piece selector replaces the object" % dimension)
	var replacement: Array = model.cells.duplicate(true)
	app._practice_action("move_y_neg")
	app._practice_action("retry")
	_check(model.cells == replacement, "%dD Retry restores the replacement's baseline" % dimension)
	var replace_key := InputEventKey.new()
	replace_key.keycode = KEY_SPACE
	replace_key.pressed = true
	app._input(replace_key)
	_check(model.selected_piece == choice and model.cells == replacement and "unavailable" in model.feedback, "%dD Space never discards the object and says why" % dimension)
	replace_key.keycode = KEY_ENTER
	replace_key.pressed = true
	app._input(replace_key)
	_check(model.selected_piece == posmod(choice + 1, model.piece_names().size()), "%dD Enter replaces the piece through the actual input interception path" % dimension)
	_check(not app._live_mode_paused(), "%dD replacement shortcut leaves practice controls active" % dimension)
	replace_key.echo = true
	app._input(replace_key)
	_check(model.selected_piece == posmod(choice + 1, model.piece_names().size()), "%dD held Enter does not replace repeatedly" % dimension)
	replace_key.echo = false
	replace_key.keycode = KEY_P
	app._unhandled_input(replace_key)
	_check(model.selected_piece == posmod(choice + 1, model.piece_names().size()), "%dD P never replaces: it means Pause in every mode" % dimension)
	var valid_piece: int = model.selected_piece
	var valid_cells: Array = model.cells.duplicate(true)
	app._practice_action("piece_unknown")
	_check(model.selected_piece == valid_piece and model.cells == valid_cells, "%dD malformed selector actions do not silently choose piece zero" % dimension)
	_check(app._live_4d_basis.slots() == basis and app._live_4d_local_orientation.snapshot() == orientation and app._practice_slice == inspected_slice, "%dD replacement preserves basis/orientation/slice" % dimension)
	_check(app._camera_rig.presentation_snapshot() == camera, "%dD replacement preserves camera pose and framing" % dimension)
	_check(controls == panel.find_children("*", "BaseButton", true, false).map(func(node): return node.get_instance_id()) and panel._tabs.current_tab == 1, "%dD replacement preserves selector, buttons and selected pane" % dimension)
	_check(piece_rows == hud._piece_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id()) and view_rows == hud._live_view_control_strip.find_children("*", "Label", true, false).map(func(node): return node.get_instance_id()), "%dD replacement preserves both helper panes" % dimension)
	_check(_native_hash(app, dimension) == hash_before, "%dD all inspection/replacement operations preserve the native game queue and hash" % dimension)
	app._practice_action("piece_%d" % original_piece)
	_check(model.cells == original_cells, "%dD original catalogue choice can be restored" % dimension)
	_check(model.target == marked_target, "%dD piece replacement preserves the marked target" % dimension)
	model.target = original_target
	model.selected_cell = original_cell
	app._practice_action("view_reset")
	panel._tabs.current_tab = 0


# Node identity cannot detect a fit search replay: measure every rendered-frame
# boundary, including the temporary scale=1 jump that used to follow Space.
func _check_layout_stability(tree: SceneTree, app, hud, dimension: int) -> void:
	var original_size := tree.root.size
	var original_minimum := tree.root.min_size
	tree.root.min_size = Vector2i.ZERO
	var original_piece: int = app._practice.selected_piece
	var original_target: Array = app._practice.target.duplicate()
	var original_neighbors: bool = app._practice_neighbors
	var panel = hud._explorer_cockpit.panel
	var cockpit = hud._live_cockpit
	for window_size in [Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1024, 720)]:
		tree.root.size = window_size
		panel._tabs.current_tab = 1
		for frame in 180:
			await tree.process_frame
			if frame > 30 and cockpit.fit_settled():
				break
		_check(cockpit.fit_settled(), "%dD %s initial fit settles" % [dimension, window_size])
		var scroll: ScrollContainer = panel._tabs.get_child(1)
		scroll.scroll_vertical = 20
		await tree.process_frame
		var before := _layout_snapshot(hud)
		var operations := ["space", "move_y_neg", "rotate_xy_pos", "retry", "piece_0", "boundary_rejection", "move_x_pos", "move_x_neg", "target", "view_fit", "view_reset", "long_feedback", "camera_turn"]
		if dimension == 4:
			operations.append_array(["basis_xw_pos", "slice_pos", "slice_neg", "basis_xw_neg", "basis_xy_pos", "basis_xy_neg", "basis_yz_pos", "basis_yz_neg", "basis_yw_pos", "slice_pos", "slice_neg", "basis_yw_neg"])
		for operation in operations:
			if operation == "space":
				var event := InputEventKey.new()
				event.keycode = KEY_SPACE
				event.pressed = true
				app._input(event)
			elif operation == "boundary_rejection":
				for attempt in int(app._current_snapshot.board_shape[1]) + 1:
					app._practice_action("move_y_neg")
				_check(app._practice.feedback.begins_with("Object unchanged:"), "%dD boundary feedback fixture reaches native rejection" % dimension)
			elif operation == "long_feedback":
				app._practice.feedback = "Object unchanged: blocked boundary. ".repeat(30)
				app._refresh_practice_snapshot()
			elif operation == "camera_turn":
				if dimension == 4:
					app._set_live_4d_local_orientation(PI / 2.0, 0.0)
				else:
					app._camera_rig.nudge_yaw(PI / 2.0)
					app._camera_rig._process(10.0)
			else:
				app._practice_action(operation)
			var stable := true
			for frame in 24:
				await tree.process_frame
				stable = _same_layout(before, _layout_snapshot(hud)) and stable
			_check(stable, "%dD %s %s keeps panel/board geometry, fit scales, scrollbars, tab and scroll stable on every frame" % [dimension, window_size, operation])
			if operation == "long_feedback":
				var feedback_scroll: ScrollContainer = panel._feedback.get_parent()
				var bar := feedback_scroll.get_v_scroll_bar()
				_check(bar.max_value > bar.page and panel._feedback.text.begins_with(app._practice.feedback), "%dD long feedback remains complete and scrollable inside its allocation" % dimension)
		app._practice_action("retry")
		app._practice_action("view_reset")
	var feedback_slot: ScrollContainer = panel._feedback.get_parent()
	var previous_height := feedback_slot.custom_minimum_size.y
	var font_size: int = panel._feedback.get_theme_font_size("font_size")
	panel._feedback.add_theme_font_size_override("font_size", font_size * 2)
	await tree.process_frame
	_check(feedback_slot.custom_minimum_size.y > previous_height, "%dD readout allocation responds to font changes" % dimension)
	panel._feedback.remove_theme_font_size_override("font_size")
	tree.root.min_size = original_minimum
	tree.root.size = original_size
	app._practice_action("piece_%d" % original_piece)
	app._practice.target = original_target
	app._practice_neighbors = original_neighbors
	app._practice_action("view_reset")
	app._practice_action("retry")
	for frame in 90:
		await tree.process_frame


func _layout_snapshot(hud) -> Dictionary:
	var cockpit = hud._live_cockpit
	var panel = hud._explorer_cockpit.panel
	var scroll: ScrollContainer = panel._tabs.get_child(panel._tabs.current_tab)
	return {
		"panel": panel.get_global_rect(), "board": hud._game_viewport_container.get_global_rect(),
		"side": cockpit.side_scroll.get_global_rect(), "deck": cockpit.control_deck.get_global_rect(),
		"side_scale": cockpit.side_fit.fit_scale, "deck_scale": cockpit.deck_fit.fit_scale,
		"side_bar": cockpit.side_scroll.get_v_scroll_bar().visible,
		"deck_bar": cockpit.deck_scroll.get_v_scroll_bar().visible,
		"tab": panel._tabs.current_tab, "scroll": scroll.scroll_vertical,
	}


func _same_layout(before: Dictionary, after: Dictionary) -> bool:
	for key in before:
		if before[key] is Rect2:
			if not (before[key] as Rect2).is_equal_approx(after[key]):
				return false
		elif before[key] is float:
			if not is_equal_approx(before[key], after[key]):
				return false
		elif before[key] != after[key]:
			return false
	return true


func _check_y_view_controls(tree: SceneTree, app, hud) -> void:
	var panel = hud._explorer_cockpit.panel
	panel._tabs.current_tab = 0
	var model = app._practice
	var cells: Array = model.cells.duplicate(true)
	var hash_before := _native_hash(app, 4)
	var expected := {"xy": [2, -1, 3, 4], "yz": [1, 3, -2, 4], "yw": [1, 4, 3, -2]}
	for plane in expected:
		app._practice_action("view_reset")
		var buttons: Array = panel.find_children("*", "Button", true, false)
		var plus = buttons.filter(func(button): return button.get_meta("view_command", "") == "basis_%s_pos" % plane)[0]
		var minus = buttons.filter(func(button): return button.get_meta("view_command", "") == "basis_%s_neg" % plane)[0]
		_check(plus.is_visible_in_tree() and minus.is_visible_in_tree(), "%s view controls are visible on the primary View page" % plane.to_upper())
		plus.pressed.emit()
		await tree.process_frame
		_check(app._live_4d_basis.slots() == expected[plane], "%s button rotates the view in its exact plane" % plane.to_upper())
		var vertical := "move_%s_%s" % ["xyzw"[absi(int(expected[plane][1])) - 1], "pos" if int(expected[plane][1]) > 0 else "neg"]
		_check(app._control_frame_mapping(4).translation_command("move_y_pos", "relative") == vertical, "%s Y movement follows the signed view basis" % plane.to_upper())
		_check(model.cells == cells and _native_hash(app, 4) == hash_before, "%s view turn never rotates the piece or advances gameplay" % plane.to_upper())
		_check(app._control_frame_mapping(4).axis_for_local("y").axis == absi(int(expected[plane][1])) - 1, "%s relative object rotations follow the displayed vertical axis" % plane.to_upper())
		_check(app._camera_rig._orientation_basis_snapshot.visible_axes[1] == app._live_4d_basis.indicator_snapshot().visible_axes[1], "%s camera axis indicator follows the turned vertical slot" % plane.to_upper())
		if plane == "yw":
			_check(app._live_4d_basis.layer_count(app._current_snapshot.board_shape) == app._current_snapshot.board_shape[1], "YW turns slice along canonical Y using its true extent")
		minus.pressed.emit()
		_check(app._live_4d_basis.is_identity(), "%s inverse view button restores the basis" % plane.to_upper())
	app._practice_action("view_reset")
	panel._tabs.current_tab = 0


func _check_unified_view_controls(tree: SceneTree, app, hud, dimension: int) -> void:
	var panel = hud._explorer_cockpit.panel
	panel._tabs.current_tab = 0
	var hash_before := _native_hash(app, dimension)
	var cells: Array = app._practice.cells.duplicate(true)
	var groups: Array = InputContract.practice_view_control_groups(app._mode)
	if dimension == 4:
		var exact: Array = groups.filter(func(group): return group.cockpit_role == "view_exact")[0].items
		_check(exact.size() == 6, "unified VIEW includes helper bindings for all six planes")
		for item in exact:
			var metadata: Dictionary = item[2]
			for prefix in ["negative_", "positive_"]:
				app._practice_action("view_reset")
				var command: String = metadata[prefix + "command"]
				var action: String = metadata[prefix + "action"]
				var buttons: Array = panel.find_children("*", "Button", true, false)
				var button = buttons.filter(func(candidate): return candidate.get_meta("view_command", "") == command)[0]
				_check(button.get_meta("binding_action") == action and button.text == ("− " if prefix == "negative_" else "+ ") + InputContract.compact_key(action), "%s keycap displays its authoritative keyboard binding" % command)
				button.pressed.emit()
				var clicked: Array = app._live_4d_basis.slots()
				app._practice_action("view_reset")
				var key: InputEventKey = InputContract.binding_events(action)[0].duplicate()
				key.pressed = true
				app._unhandled_input(key)
				_check(app._live_4d_basis.slots() == clicked and not app._live_4d_basis.is_identity(), "%s shortcut and clickable helper execute exactly the same rotation" % command)
				key.echo = true
				app._unhandled_input(key)
				_check(app._live_4d_basis.slots() == clicked, "%s held shortcut does not repeat or invoke the unshifted plane" % command)
		# A rebound/cleared action must change the same keycap and dispatch path.
		var action := "explorer_view_xy_neg"
		var saved: Array = InputMap.action_get_events(action)
		InputMap.action_erase_events(action)
		var rebound := InputEventKey.new()
		rebound.keycode = KEY_F9
		InputMap.action_add_event(action, rebound)
		hud._refresh_configured_control_reference()
		var buttons: Array = panel.find_children("*", "Button", true, false)
		var keycap = buttons.filter(func(button): return button.get_meta("binding_action", "") == action)[0]
		_check(keycap.text == "− F9", "rebinding updates the unified helper keycap")
		app._practice_action("view_reset")
		rebound.pressed = true
		app._unhandled_input(rebound)
		_check(app._live_4d_basis.slots() == [-2, 1, 3, 4], "rebound Explorer shortcut rotates XY rather than another plane")
		InputMap.action_erase_events(action)
		hud._refresh_configured_control_reference()
		buttons = panel.find_children("*", "Button", true, false)
		keycap = buttons.filter(func(button): return button.get_meta("binding_action", "") == action)[0]
		_check(keycap.text == "− Unbound", "clearing a shortcut does not print or resurrect its default")
		app._practice_action("view_reset")
		app._unhandled_input(rebound)
		_check(app._live_4d_basis.is_identity(), "cleared shortcut stops dispatching")
		var cleared_default := InputEventKey.new()
		cleared_default.keycode = KEY_1
		cleared_default.alt_pressed = true
		cleared_default.pressed = true
		app._input(cleared_default)
		app._unhandled_input(cleared_default)
		_check(app._live_4d_basis.is_identity(), "cleared Option+1 never falls through to the plain XZ shortcut")
		for event in saved:
			InputMap.action_add_event(action, event)
		hud._refresh_configured_control_reference()
	# 3D and 4D share look helpers and command identities.
	app._practice_action("view_reset")
	var yaw_before: float = app._live_4d_local_orientation.local_yaw if dimension == 4 else app._camera_rig.presentation_snapshot().current_yaw
	var look_key: InputEventKey = InputContract.binding_events("explorer_camera_yaw_left")[0].duplicate()
	look_key.pressed = true
	app._unhandled_input(look_key)
	var yaw_after: float = app._live_4d_local_orientation.local_yaw if dimension == 4 else app._camera_rig.presentation_snapshot().current_yaw
	_check(not is_equal_approx(yaw_before, yaw_after), "%dD look helper shortcut changes camera orientation" % dimension)
	_check(app._practice.cells == cells and _native_hash(app, dimension) == hash_before, "%dD helper buttons/shortcuts leave object coordinates and native gameplay unchanged" % dimension)
	app._practice_action("view_reset")
	for frame in 90:
		await tree.process_frame


func _check_2d_access(tree: SceneTree, app, hud) -> void:
	var panel = hud._explorer_cockpit.panel
	var buttons: Array = panel.find_children("*", "Button", true, false)
	var two_d: Button = hud._cockpit_dimensions[0]
	_check(two_d.text == "2D" and two_d.is_visible_in_tree(), "Explorer visibly offers 2D")
	two_d.pressed.emit()
	await tree.process_frame
	await tree.process_frame
	_check(app._practice != null and app._practice.dimension() == 2 and app._mode == "live_2d", "2D button opens real flat practice")
	var fresh = preload("res://scripts/ui/practice_explorer_panel.gd").new()
	# ExplorerCockpit mounts the panel before configuring its TabContainer.
	tree.root.add_child(fresh)
	fresh.configure(3)
	for page in ["View", "Piece", "Space"]:
		fresh._tabs.current_tab = fresh._tabs.get_node(page).get_index()
		for dimension in [2, 4, 2, 3]:
			fresh.configure(dimension)
			_check(fresh._tabs.get_current_tab_control().name == page, "%dD keeps the chosen %s page" % [dimension, page])
	fresh.free()
	if app._practice == null or app._practice.dimension() != 2:
		return
	var model = app._practice
	var initial: Array = model.cells.duplicate(true)
	var native_before: String = app._live_bridge.live_snapshot_json(2)
	var helper_nodes: Array = hud._piece_control_strip.find_children("*", "", true, false).map(func(node): return node.get_instance_id())
	var translation_frame: String = app._translation_frame
	_check(translation_frame == "relative", "2D Explorer defaults to camera-relative translation without a test override")
	app._camera_rig.nudge_yaw(PI)
	app._camera_rig._process(10.0)
	app._process(0.0)
	var screen_before: Vector2 = DirectionProbe.active_centroid(app)
	var relative_key := InputEventKey.new()
	relative_key.pressed = true
	relative_key.keycode = KEY_RIGHT
	app._input(relative_key)
	_check(DirectionProbe.active_centroid(app).x > screen_before.x, "2D Right moves screen-right from the back view through the shared mapper")
	_check(hud._piece_control_strip.deterministic_snapshot().screen_directions.move_x_pos.x > 0.0, "2D Right helper follows the remapped command")
	_check(helper_nodes == hud._piece_control_strip.find_children("*", "", true, false).map(func(node): return node.get_instance_id()), "2D remapping preserves shared helper nodes")
	relative_key.keycode = KEY_LEFT
	app._input(relative_key)
	_check(model.cells == initial, "2D relative Left restores the pose from the back view")
	app._translation_frame = "absolute"
	screen_before = DirectionProbe.active_centroid(app)
	relative_key.keycode = KEY_RIGHT
	app._input(relative_key)
	_check(DirectionProbe.active_centroid(app).x < screen_before.x, "2D explicit absolute-frame preference still uses board-right")
	app._practice_action("retry")
	app._translation_frame = translation_frame
	app._practice_action("view_reset")
	app._camera_rig._process(10.0)
	app._process(0.0)
	_check(panel == hud._explorer_cockpit.panel and panel.is_visible_in_tree(), "2D retains visible Explorer panel")
	_check(model.piece_names().size() == 7, "2D exposes seven native classic pieces")
	# Dimension changes rebuild the helper deck inside the panel. Resolve its
	# current controls after the transition instead of dereferencing freed nodes.
	buttons = panel.find_children("*", "Button", true, false)
	for button in buttons:
		var action: String = button.get_meta("practice_action", "")
		if action.begins_with("move_") or action.begins_with("rotate_"):
			var axes := action.get_slice("_", 1)
			_check(button.visible == (not "z" in axes and not "w" in axes), "2D shows only XY piece controls: " + action)
	app._process(120.0)
	_check(model.cells == initial, "2D practice has no automatic gravity")
	for command in ["move_x_neg", "move_x_pos", "rotate_xy_pos", "rotate_xy_neg"]:
		app._practice_action(command)
	_check(model.cells == initial, "2D movement and rotation inverse pairs restore pose")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_LEFT
	app._unhandled_input(key)
	_check(model.cells != initial, "2D keyboard moves detached practice piece")
	app._practice_action("retry")
	_check(model.cells == initial, "2D restart retries practice object")
	for pair in [[KEY_W, KEY_S], [KEY_UP, KEY_DOWN]]:
		key.keycode = pair[0]
		app._unhandled_input(key)
		_check(model.cells != initial, "2D one-handed key rotates")
		key.keycode = pair[1]
		app._unhandled_input(key)
		_check(model.cells == initial, "2D inverse one-handed key restores object")
	for unused in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_F]:
		key.keycode = unused
		app._unhandled_input(key)
		_check(model.cells == initial, "2D excludes retired aliases: " + OS.get_keycode_string(unused))
	# Z/X move Y in every Explorer dimension.
	key.keycode = KEY_Z
	app._unhandled_input(key)
	_check(model.cells != initial, "2D Z moves the piece up")
	key.keycode = KEY_X
	app._unhandled_input(key)
	_check(model.cells == initial, "2D X moves it back down")
	var oracle = Practice.new(app._live_bridge)
	_check(oracle.begin(app._current_snapshot), "2D native-query comparison initializes")
	oracle.command("rotate_xy_neg")
	key.keycode = KEY_R
	app._unhandled_input(key)
	_check(model.cells == oracle.cells, "2D R reuses 3D XY rotation")
	for alias in [KEY_S, KEY_DOWN]:
		app._practice_action("retry")
		key.keycode = alias
		app._unhandled_input(key)
		_check(model.cells == oracle.cells, "2D %s is the same turn as R" % OS.get_keycode_string(alias))
	key.keycode = KEY_BACKSPACE
	app._unhandled_input(key)
	_check(model.cells == initial, "2D Backspace reuses 3D Retry")
	app._practice_action("retry")
	Input.action_press("explorer_move_y_neg")
	key.keycode = KEY_Z
	app._unhandled_input(key)
	app._process_explorer_input_repeat(0.0)
	app._process_explorer_input_repeat(1.0)
	_check(model.cells != initial, "2D held Z repeats Y movement through its Explorer action")
	Input.action_press("explorer_move_y_pos")
	key.keycode = KEY_X
	app._unhandled_input(key)
	var held_pose: Array = model.cells.duplicate(true)
	app._process_explorer_input_repeat(1.0)
	_check(model.cells == held_pose, "2D opposite held directions cancel")
	Input.action_release("explorer_move_y_neg")
	Input.action_release("explorer_move_y_pos")
	app._practice_action("retry")
	for turn in 4:
		_check(model.command("rotate_xy_pos"), "2D XY quarter-turn accepted")
	_check(model.cells == initial, "2D four XY turns restore exact pose")
	for axis in ["x", "y"]:
		for attempt in int(app._current_snapshot.board_shape[0]) + int(app._current_snapshot.board_shape[1]):
			model.command("move_%s_neg" % axis)
		var wall: Array = model.cells.duplicate(true)
		_check(not model.command("move_%s_neg" % axis) and model.cells == wall, "2D wall rejection is atomic: " + axis)
		_check(model.replace_piece(model.selected_piece), "2D replacement succeeds after wall rejection")
		_check(model.feedback.begins_with("Replaced piece:") and not "blocked" in model.feedback, "2D replacement clears stale wall rejection")
		model.retry()
	_check(not model.command("move_z_pos") and not model.command("rotate_xz_pos"), "2D rejects spatial commands")
	_check(model.place_target() and not model.cells.has(model.target), "2D marks a native-legal target away from the object")

	for command in ["hard_drop", "soft_drop", "hold", "tick"]:
		app._practice_action(command)
	_check(model.cells == initial, "2D rejects gameplay-only commands")
	await _check_2d_stability_and_topologies(tree, app, hud)
	app._practice_action("replace")
	_check(model.selected_piece >= 0, "2D replacement uses native catalogue")
	app._practice_action("view_reset")
	app._practice_action("view_fit")
	_check(app._live_bridge.live_snapshot_json(2) == native_before, "2D actions preserve complete native gameplay session")
	app._return_to_main_menu()
	app._practice_action("dimension_2")
	_check(app._practice == model and app._is_live_viewer_active(), "2D menu return retains practice")
	app._practice_action("move_x_pos")
	var explored: Array = app._current_snapshot.active_cells.duplicate(true)
	app._return_to_main_menu()
	app._return_to_viewer_from_navigation()
	_check(app._current_snapshot.get("practice", false) and app._current_snapshot.active_cells == explored, "2D Explore must come back from the Viewer button with its own board and piece")
	app._practice_action("play")
	_check(app._practice == null and app._mode == "live_2d" and not panel.visible, "2D Play restores ordinary game")
	app._practice_action("dimension_4")
	await tree.process_frame


func _check_shared_space_tab(tree: SceneTree, app, hud) -> void:
	var panel = hud._explorer_cockpit.panel
	var tabs: TabContainer = panel._tabs
	var selector: OptionButton = panel._topologies
	var space: Control = tabs.get_child(2)
	var previous_dimension: int = panel.dimension()
	var previous_tab := tabs.current_tab
	tabs.current_tab = 2
	for dimension in [2, 3, 4, 2]:
		app._practice_action("dimension_%d" % dimension)
		await tree.process_frame
		_check(panel == hud._explorer_cockpit.panel and tabs.current_tab == 2, "%dD switch retains the Explorer panel and selected Space tab" % dimension)
		_check(panel._topologies == selector and space.is_ancestor_of(selector) and selector.is_visible_in_tree(), "%dD Space owns the same visible topology selector" % dimension)
		_check(not panel.view_controls_host.is_ancestor_of(selector), "%dD View contains no topology selector" % dimension)
		var selectable: Array[String] = []
		for index in selector.item_count:
			if not selector.is_item_disabled(index):
				selectable.append(str(selector.get_item_metadata(index)))
		var expected := ["bounded", "cylinder_x", "cylinder_y", "torus", "mobius", "klein", "projective", "sphere_adjacent_positive"] if dimension == 2 else ["bounded"]
		_check(selectable == expected, "%dD Space enables exactly its supported topology options" % dimension)
		_check(panel._space_note.visible == (dimension > 2), "%dD Space explains the bounded-only availability where applicable" % dimension)
	app._practice_action("dimension_%d" % previous_dimension)
	tabs.current_tab = previous_tab


func _check_2d_stability_and_topologies(tree: SceneTree, app, hud) -> void:
	var model = app._practice
	var panel = hud._explorer_cockpit.panel
	for window_size in [Vector2i(1280, 800), Vector2i(1280, 720)]:
		tree.root.size = window_size
		panel._tabs.current_tab = 1
		for frame in 180:
			await tree.process_frame
			if frame > 30 and hud._live_cockpit.fit_settled():
				break
		for tab in range(panel._tabs.get_tab_count()):
			panel._tabs.current_tab = tab
			for frame in 90:
				await tree.process_frame
			var page: ScrollContainer = panel._tabs.get_child(tab)
			_check(not page.get_v_scroll_bar().visible and not hud._live_cockpit.deck_scroll.get_v_scroll_bar().visible, "2D %s tab fits at %s without scrolling" % [page.name, window_size])
		panel._tabs.current_tab = 1
		for frame in 90:
			await tree.process_frame
		var nodes: Array = panel.find_children("*", "", true, false).map(func(node): return node.get_instance_id())
		var helpers: Array = hud._piece_control_strip.find_children("*", "", true, false).map(func(node): return node.get_instance_id())
		var before := _layout_snapshot(hud)
		for action in ["move_x_neg", "move_y_neg", "move_x_pos", "move_y_pos", "rotate_xy_neg", "rotate_xy_pos", "retry"]:
			app._practice_action(action)
			var stable := true
			for frame in 24:
				await tree.process_frame
				stable = _same_layout(before, _layout_snapshot(hud)) and stable
			_check(stable, "2D " + action + " preserves panel rectangles and fit on every frame")
			_check(nodes == panel.find_children("*", "", true, false).map(func(node): return node.get_instance_id()), "2D piece movement preserves every panel node")
			_check(helpers == hud._piece_control_strip.find_children("*", "", true, false).map(func(node): return node.get_instance_id()), "2D piece movement preserves every helper node")
	panel._tabs.current_tab = 2
	_check(panel._topologies.is_visible_in_tree(), "2D topology access is on the Space tab")
	_check(not panel._topologies.is_item_disabled(4) and not panel._topologies.is_item_disabled(5), "twisted profiles expose native surface transport")
	for preset in ["cylinder_x", "cylinder_y", "torus"]:
		app._practice_action("retry")
		var index := 1 if preset == "cylinder_x" else (2 if preset == "cylinder_y" else 3)
		panel._topologies.item_selected.emit(index)
		_check(model.topology == preset and panel._topologies.selected == index, "topology selector applies real native " + preset)
		var initial: Array = model.cells.duplicate(true)
		var shape: Array = app._current_snapshot.board_shape
		for axis in ([0, 1] if preset == "torus" else [0 if preset == "cylinder_x" else 1]):
			for step in int(shape[axis]):
				_check(model.command("move_%s_pos" % "xy"[axis]), "native seam movement accepted")
			_check(model.cells == initial, preset + " complete wrap restores all indexed cells")
			model.command("move_%s_neg" % "xy"[axis])
			model.command("move_%s_pos" % "xy"[axis])
			_check(model.cells == initial, preset + " seam inverse restores exact cells")
		if preset != "torus":
			var wall_axis := "y" if preset == "cylinder_x" else "x"
			for step in int(shape[0]) + int(shape[1]):
				model.command("move_%s_neg" % wall_axis)
			var wall: Array = model.cells.duplicate(true)
			_check(not model.command("move_%s_neg" % wall_axis) and model.cells == wall, "cylinder unwrapped wall rejects atomically")
		app._practice_action("retry")
		_check(model.command("rotate_xy_pos"), "coherent surface rotation uses native material development")
		app._practice_action("retry")
		_check(model.cells == initial, "native topology Retry restores exact baseline")
		app._practice_action("topology_bounded")
		_check(model.topology == "bounded", "return to bounded preserves compatible piece")
	# Compatible pieces switch in place; seam-framed pieces recover atomically
	# without leaving the dropdown stuck on the old topology.
	app._practice_action("retry")
	app._practice_action("move_x_neg")
	var moved: Array = model.cells.duplicate(true)
	panel._topologies.select(3)
	panel._topologies.item_selected.emit(3)
	_check(model.topology == "torus" and model.cells == moved and panel._topologies.selected == 3, "moved piece switches topology in place")
	var wrapped := true
	for step in int(app._current_snapshot.board_shape[0]):
		app._practice_action("move_x_neg")
		wrapped = wrapped and model.feedback == "Moved."
	_check(wrapped and model.cells == moved, "switched piece wraps all the way around the torus")
	app._practice_action("topology_mobius")
	for step in int(app._current_snapshot.board_shape[0]):
		app._practice_action("move_x_neg")
	var recovery_pose: Array = model._initial.duplicate(true)
	var tab_before: int = panel._tabs.current_tab
	var panel_before: int = panel.get_instance_id()
	panel._topologies.select(5)
	panel._topologies.item_selected.emit(5)
	_check(model.topology == "klein" and panel._topologies.selected == 5, "dropdown changes space after a Mobius seam crossing")
	_check(model.cells == recovery_pose and model._pristine, "seam-crossed switch admits the exact Retry baseline")
	_check(panel._feedback.is_visible_in_tree() and panel._feedback.text.contains("Retry pose restored"), "topology recovery is visibly explained")
	_check(panel.get_instance_id() == panel_before and panel._tabs.current_tab == tab_before, "recovery retains controls and selected tab")
	for index in [0, 1, 2, 3, 4, 5, 6, 7, 0]:
		var next_topology: String = panel._topologies.get_item_metadata(index)
		panel._topologies.select(index)
		panel._topologies.item_selected.emit(index)
		_check(model.topology == next_topology and panel._topologies.selected == index, "successive topology choices stay available")
	app._practice_action("retry")
	app._practice_action("topology_bounded")
	await _check_board_resize_and_sphere(tree, app, hud)
	model = app._practice
	var old: Array = model.cells.duplicate(true)
	app._practice_action("topology_unknown")
	_check(model.topology == "bounded" and model.cells == old and panel._topologies.selected == 0, "unknown topology leaves selector and piece unchanged")
	app._practice_action("retry")


# Space tab: board size steps within the Live contract, restarts the piece and
# keeps the topology; Sphere squares a rectangular board instead of refusing.
func _check_board_resize_and_sphere(tree: SceneTree, app, hud) -> void:
	var model = app._practice
	var panel = hud._explorer_cockpit.panel
	app._practice_action("topology_bounded")
	var shape: Array = model.board_shape()
	app._practice_action("board_x_pos")
	await tree.process_frame
	_check(model.board_shape() == [int(shape[0]) + 1, int(shape[1])] and app._current_snapshot.board_shape == model.board_shape(), "Space tab grows the board along X")
	_check(panel._board_readouts["x"].text == str(int(shape[0]) + 1), "board readout follows the resize")
	app._practice_action("topology_torus")
	app._practice_action("board_y_neg")
	_check(model.topology == "torus" and model.board_shape()[1] == int(shape[1]) - 1, "resize keeps a topology that fits the new board")
	for step in 40:
		app._practice_action("board_y_neg")
	_check(model.board_shape()[1] == 6 and panel._board_buttons["y"][0].disabled, "resize stops at the contract minimum and disables the button")
	app._practice_action("topology_sphere_adjacent_positive")
	await tree.process_frame
	var square: Array = model.board_shape()
	_check(model.topology == "sphere_adjacent_positive" and square[0] == square[1], "Sphere squares a rectangular board instead of refusing")
	_check(model.feedback.contains("square board"), "Sphere says why the board changed")
	var crossed := false
	for step in square[0] + 2:
		crossed = app._practice.command("move_x_neg") or crossed
	_check(crossed, "square Sphere accepts moves through its seams")
	app._practice_action("retry")
	app._practice_action("board_x_pos")
	_check(model.topology == "sphere_adjacent_positive" and model.board_shape() == [square[0] + 1, square[0] + 1], "Sphere resize couples both extents and retains topology")
	_check(panel._board_rows.x[0].text == "N" and not panel._board_rows.y[0].visible, "Sphere exposes one size N")
	var retained: Array = model.board_shape()
	_check(not model.resize_board([retained[0] + 1, retained[1]]) and model.board_shape() == retained and model.topology == "sphere_adjacent_positive", "rectangular requests preserve Sphere atomically")
	app._practice_action("topology_bounded")
	app._practice.resize_board(shape)
	app._practice_action("topology_projective")
	_check(model.square_surface() and model.board_shape()[0] == model.board_shape()[1], "RP2 selection squares rectangular setup")
	_check(panel._board_rows.x[0].text == "N" and not panel._board_rows.y[0].visible, "RP2 exposes one size N")
	var projective_side: int = model.board_shape()[0]
	app._practice_action("board_x_pos")
	_check(model.topology == "projective" and model.board_shape() == [projective_side + 1, projective_side + 1], "RP2 resize couples both extents")
	app._practice_action("topology_bounded")
	_check(panel._board_rows.x[0].text == "X" and panel._board_rows.y[0].visible, "leaving square surfaces restores independent extents")
	app._practice.resize_board(shape)
	app._refresh_practice_snapshot()
	# The 2D helper reuses the spatial legend; its Up/Down pair is Z/X as in 3D.
	var strip = hud._piece_control_strip
	var legend: Dictionary = strip.deterministic_snapshot()
	var compass: Dictionary = legend.get("compass_keys", {})
	_check(compass.get("move_x_neg", "") == "A" and not compass.has("move_y_neg"), "2D compass holds only the sideways pair")
	_check(legend.get("spatial", false) and legend.get("plane_glyphs", []) == [["x", "y"], ["x", "y"]], "2D helper draws the shared rotation glyph")
	_check(legend.rows.filter(func(row): return row.semantic.get("cockpit_direction", "") == "vertical").map(func(row): return row.binding) == ["Z/X"], "2D helper lists Z/X as Up/Down once")
	_check(legend.rows.filter(func(row): return row.role == "rotate").map(func(row): return row.binding) == ["R/S/Down", "T/W/Up"], "2D helper shows every one-handed rotation key")
	_check(panel._pieces.get_theme_font_size("font_size") == preload("res://scripts/ui/style/shell_design_tokens.gd").FONT_CHROME_BODY, "Explorer menu reuses compact shell typography")
	app._publish_legend_screen_directions()
	var directions_before: Dictionary = strip.deterministic_snapshot().screen_directions
	app._camera_rig.nudge_yaw(PI)
	app._camera_rig._process(10.0)
	app._publish_legend_screen_directions()
	var directions_after: Dictionary = strip.deterministic_snapshot().screen_directions
	_check(directions_before.move_x_pos.dot(directions_after.move_x_pos) > 0.99, "2D camera-relative MOVE arrow retains its screen direction after a half-turn")
	_check(directions_after.x.dot(app._board_axis_screen_direction(model.board_shape(), 0, 1)) > 0.99, "2D ROTATE helper keeps the board's X sign from behind")
	_check(directions_after.move_x_pos.dot(app._board_axis_screen_direction(model.board_shape(), 0, -1)) > 0.99, "2D MOVE projects the same camera-relative command as input")
	for action in ["explorer_move_x_pos", "explorer_move_x_neg", "explorer_move_y_pos", "explorer_move_y_neg"]:
		model.retry()
		var before: Array = model.cells.duplicate(true)
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		app._unhandled_input(event)
		var axis := 0 if "_x_" in action else 1
		var sign := (1 if action.ends_with("pos") else -1) * (-1 if axis == 0 else 1)
		_check(model.cells[0][axis] == before[0][axis] + sign, "2D camera-relative keyboard displacement: " + action)
	model.retry()
	var before_click: Array = model.cells.duplicate(true)
	panel._dimensional_controls.filter(func(button): return button.get_meta("practice_action") == "move_x_pos")[0].pressed.emit()
	_check(model.cells[0][0] == before_click[0][0] - 1, "2D clickable movement shares camera-relative keyboard dispatch")
	_check(strip._glyphs.all(func(glyph): return glyph.directions() == directions_after), "2D movement and rotation glyphs consume the same projected directions")
	for yaw in [0.0, PI]:
		app._practice_action("view_reset")
		app._camera_rig.nudge_yaw(yaw)
		app._camera_rig._process(10.0)
		app._publish_legend_screen_directions()
		for sign in ["neg", "pos"]:
			var command: String = "rotate_xy_" + sign
			model.retry()
			model.command(command)
			var expected_rotation: Array = model.cells.duplicate(true)
			for button in [false, true]:
				model.retry()
				if button:
					panel._dimensional_controls.filter(func(control): return control.get_meta("practice_action") == command)[0].pressed.emit()
				else:
					var event := InputEventKey.new()
					event.keycode = KEY_T if sign == "pos" else KEY_R
					event.pressed = true
					app._unhandled_input(event)
				_check(model.cells == expected_rotation, "2D %s yaw=%s button=%s keeps the board direction" % [command, yaw, button])
		_check(strip._glyphs.all(func(glyph): return glyph.directions() == app._legend_screen_directions(2)), "2D rotation glyphs share the published directions")
	app._practice_action("view_reset")


func _check_native_candidate_adapter() -> void:
	var bridge = Bridge.new()
	var original := [[1, 1], [2, 1]]
	var admitted: Dictionary = bridge.explorer_begin([4, 4], original, original, "torus")
	_check(admitted.get("ok", false) and admitted.get("cell_ids", []) == [0, 1], "native adapter admits stable indexed cells")
	for turn in 4:
		var result: Dictionary = bridge.explorer_move(0, 1)
		_check(result.get("ok", false) and result.get("cell_ids", []) == [0, 1] and result.cells.size() == 2, "native adapter conserves identities across seam")
	var invalid: Dictionary = bridge.explorer_begin([4, 4], original, [[1, 1], [1, 1]], "torus")
	_check(not invalid.get("ok", true), "native adapter rejects duplicate occupancy")
	_check(not bridge.explorer_begin([4, 4], original, original, "unknown").get("ok", true), "native adapter rejects unsupported preset")
	_check(not bridge.explorer_move(2, 1).get("ok", true) and not bridge.explorer_move(0, 0).get("ok", true), "native adapter rejects invalid axes and directions")
	var retried: Dictionary = bridge.explorer_retry()
	_check(retried.get("ok", false) and retried.cells == original, "invalid adapter requests preserve prior runtime and Retry")


func _check_surface_ui(tree: SceneTree, app, hud) -> void:
	app._start_practice(2)
	await tree.process_frame
	var native_before: String = app._live_bridge.live_snapshot_json(2)
	var panel = hud._explorer_cockpit.panel
	for preset in ["mobius", "klein", "projective", "sphere_double_2d"]:
		app._practice_action("retry")
		app._practice_action("topology_" + preset)
		_check(app._practice.topology == preset, "surface selector reaches " + preset)
		_check(not panel._topology_note.text.is_empty(), "surface note describes " + preset)
		_check(panel._undo.visible, "surface Undo is discoverable")
		if preset != "sphere_double_2d":
			_check(app._renderer._grid_root.get_child_count() == 1, "seam annotations preserve the shared grid owner")
			_check(app._renderer._annotation_root.get_child_count() == 1 and app._renderer._seam_annotations.visible, "identified edges use their independent annotation root")
		for size in [Vector2i(1280, 800), Vector2i(1280, 720)]:
			tree.root.size = size
			app._fit_view()
			for frame in 3: await tree.process_frame
			if preset == "sphere_double_2d":
				var charts = app._renderer._surface_charts
				_check(is_instance_valid(charts) and charts.visible and charts.charts.size() == 2, "sphere renders two separate grids")
				_check(charts.labels[0].text == "Chart A" and charts.labels[1].text == "Chart B", "sphere charts are labelled")
				_check(charts.charts[0].position != charts.charts[1].position, "chart display positions remain separate")
				_check(charts.labels[0].position != charts.labels[1].position and charts.labels[0].position.y > 0, "chart labels use continuous positions above each chart")
		app._practice_action("move_x_neg")
		app._practice_action("undo")
		_check(app._live_bridge.live_snapshot_json(2) == native_before, "surface actions leave native gameplay session unchanged")
		app._practice_action("retry")
	app._practice_action("play")
	for frame in 3: await tree.process_frame
	_check(app._practice == null and (not is_instance_valid(app._renderer._surface_charts) or not app._renderer._surface_charts.visible), "ordinary Play hides sphere charts")
