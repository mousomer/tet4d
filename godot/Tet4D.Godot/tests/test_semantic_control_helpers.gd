extends RefCounted

const Tokens = preload("res://scripts/ui/style/shell_design_tokens.gd")
const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")
const LivePieceControlStripScript = preload("res://scripts/ui/live_piece_control_strip.gd")
const LiveViewControlStripScript = preload("res://scripts/ui/live_view_control_strip.gd")
const StyleManagerScript = preload("res://scripts/ui/style/shell_style_manager.gd")
const StyleApplierScript = preload("res://scripts/ui/style/shell_control_style_applier.gd")


class InjectedAuthority:
	extends RefCounted
	var piece_groups: Array = []
	var view_key := ""

	func piece_control_groups(_mode: String, _basis: Dictionary = {}, _frame: Dictionary = {}) -> Array:
		return piece_groups.duplicate(true)

	func view_actions(context: String, dimension: int) -> Array:
		return LiveInputContractScript.view_actions(context, dimension)

	func display_key(action: String) -> String:
		return view_key if action == LiveInputContractScript.view_actions("live", 4)[0].actions[0] else LiveInputContractScript.display_key(action)

	func compact_key(action: String) -> String:
		return display_key(action)

	func key_modifiers(action: String) -> String:
		return LiveInputContractScript.key_modifiers(action)

	func pointer_items(context: String, dimension: int) -> Array:
		return LiveInputContractScript.pointer_items(context, dimension)


func run() -> Array:
	var failures: Array = []
	failures.append_array(_check_semantic_rows_and_density())
	failures.append_array(_check_binding_authority_injection())
	failures.append_array(_check_platform_keys_and_gestures())
	failures.append_array(await _check_production_deck())
	failures.append_array(await _check_styled_rebuild_stays_in_host())
	return failures


# Compact buttons name modifiers the way the platform does, while tooltips and
# Help spell them out. Explore keeps every rotation on screen, one operation
# per row, with its gestures in their tooltips.
func _check_platform_keys_and_gestures() -> Array:
	var failures: Array = []
	var platform := LiveInputContractScript.glyph_platform
	for entry in [["macOS", "− ⌥1"], ["Windows", "− Alt+1"], ["Linux", "− Alt+1"]]:
		LiveInputContractScript.glyph_platform = entry[0]
		var strip = LiveViewControlStripScript.new()
		strip.configure("live_4d", true)
		var button: Button = strip.controls().filter(func(control): return control.get_meta("view_command") == "basis_xy_neg")[0]
		if button.text != entry[1] or not button.tooltip_text.ends_with("Alt+1"):
			failures.append("%s view turn must read %s with an Alt+1 tooltip, got %s / %s" % [entry[0], entry[1], button.text, button.tooltip_text])
		for operation in ["XZ", "XW", "ZW", "XY", "YZ", "YW"]:
			var turns: Array = strip.controls().filter(func(control): return str(control.get_meta("view_command")).begins_with("basis_%s_" % operation.to_lower()))
			if turns.size() != 2 or turns.any(func(control): return control.get_parent() != turns[0].get_parent()):
				failures.append("4D Explore must show both %s turns on their own row" % operation)
		for row in strip.find_children("ViewRow__*", "HBoxContainer", true, false):
			if row.get_child_count() > 2:
				failures.append("Explore row %s must hold at most two buttons" % row.name)
		strip.set_locked_cells_opacity(0.5)
		strip.configure("live_4d", true)
		if strip.find_child("ViewRow__locked_cells", true, false) != null:
			failures.append("Explore has no locked cells, so VIEW must not offer their row")
		var titled: Node = strip.find_child("ViewTitledRows", true, false)
		var dividers: Array = titled.find_children("*", "HSeparator", false, false)
		if dividers.size() != 2 or dividers[0].get_index() < titled.get_node("ViewRow__slice").get_index() or dividers[1].get_index() > titled.get_node("ViewRowTitle__xz").get_index():
			failures.append("4D Explore must divide its camera rows from its plane rows once")
		var yaw: Button = strip.controls().filter(func(control): return control.get_meta("view_command") == "look_yaw_left")[0]
		if not yaw.tooltip_text.ends_with("Drag orbit"):
			failures.append("4D Orbit tooltip must name its gesture, got %s" % yaw.tooltip_text)
		strip.free()
	LiveInputContractScript.glyph_platform = platform
	for mode in ["live_2d", "live_3d", "live_4d"]:
		for practice in [false, true]:
			var strip = LiveViewControlStripScript.new()
			strip.configure(mode, practice)
			var yaw: Button = strip.controls().filter(func(control): return control.get_meta("view_command") == "look_yaw_left")[0]
			if yaw.tooltip_text.ends_with("Drag orbit") != practice:
				failures.append("%s practice=%s Orbit tooltip must name its gesture in Explore only, got %s" % [mode, practice, yaw.tooltip_text])
			for row in strip.find_children("ViewRow__*", "HBoxContainer", true, false):
				if row.get_child_count() > (2 if practice else 4):
					failures.append("%s practice=%s row %s holds too many buttons" % [mode, practice, row.name])
			for gesture in ["Left Drag", "Right Drag", "Wheel"]:
				if not strip._toggle.tooltip_text.contains(gesture):
					failures.append("%s practice=%s View tooltip must name %s" % [mode, practice, gesture])
			strip.free()
	return failures


# The HUD styles a rebuilt legend synchronously. Unstyled rows briefly report
# a taller minimum than the styled legend, and the strip grows to it; the host
# must still re-sort it back inside its own rect within one frame.
func _check_styled_rebuild_stays_in_host() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var style_manager = StyleManagerScript.new()
	var style_applier = StyleApplierScript.new()
	var host := VBoxContainer.new()
	var strip = LivePieceControlStripScript.new()
	strip.rebuilt.connect(func() -> void: style_applier.apply_to_tree(strip, style_manager))
	host.add_child(strip)
	tree.root.add_child(host)
	strip.configure("live_2d", {}, {}, "standard", LiveInputContractScript, LivePieceControlStripScript.LAYOUT_RAIL)
	await tree.process_frame
	host.size = Vector2(540.0, strip.get_combined_minimum_size().y)
	await tree.process_frame
	for density in ["detailed", "standard"]:
		strip.configure("live_2d", {}, {}, density, LiveInputContractScript, LivePieceControlStripScript.LAYOUT_RAIL)
		await tree.process_frame
		if not host.get_global_rect().grow(0.5).encloses(strip.get_global_rect()):
			failures.append("a styled %s rebuild must leave the PIECE legend inside its host, got %s in %s" % [density, strip.get_global_rect(), host.get_global_rect()])
	host.queue_free()
	await tree.process_frame
	return failures


func _check_semantic_rows_and_density() -> Array:
	var failures: Array = []
	var piece_ids: Array = []
	for density in ["detailed", "standard", "compact"]:
		var piece = LivePieceControlStripScript.new()
		piece.configure("live_4d", {}, {}, density)
		var piece_snapshot: Dictionary = piece.deterministic_snapshot()
		var next_piece_ids: Array = piece_snapshot.get("row_ids", [])
		if piece_ids.is_empty():
			piece_ids = next_piece_ids
		elif next_piece_ids != piece_ids:
			failures.append("PIECE density %s must preserve identical semantic row ids" % density)
		for required in ["translate:X", "translate:Z", "translate:W", "drop:Soft", "drop:Hard", "rotate:XY", "rotate:XW", "rotate:ZW"]:
			if required not in next_piece_ids:
				failures.append("PIECE must include semantic row %s at %s density" % [required, density])
		if not _keycap_buttons(piece).is_empty():
			failures.append("PIECE keycaps must remain passive labels at %s density" % density)
		for label in piece.find_children("*", "Label", true, false):
			if label.get_theme_font_size("font_size") < 22:
				failures.append("%s helper %s must retain readable 22px text at %s density" % [piece.name, label.name, density])
		piece.free()
	# VIEW is a panel of controls, not a legend: one button per bound command.
	var view = LiveViewControlStripScript.new()
	view.configure("live_4d")
	var view_snapshot: Dictionary = view.deterministic_snapshot()
	for required in ["view_exact:XZ", "view_exact:XW", "view_exact:ZW", "view_orient:Pitch", "view_orient:Yaw", "view_framing:Zoom", "view_framing:Fit", "view_framing:Reset"]:
		if required not in view_snapshot.get("row_ids", []):
			failures.append("VIEW must include semantic row %s" % required)
	if view_snapshot.get("pointer", []) != ["Orient", "Translate", "Zoom"]:
		failures.append("VIEW must name the Live 4D pointer gestures, got %s" % str(view_snapshot.get("pointer", [])))
	var commands: Array = view_snapshot.get("rows", []).map(func(row: Dictionary): return row.command)
	var shown: Array = _keycap_buttons(view).map(func(button: Node): return str(button.get_meta("view_command", "")))
	commands.sort()
	shown.sort()
	if shown != commands:
		failures.append("VIEW must show one control per bound command and nothing else")
	view.free()
	return failures


func _check_binding_authority_injection() -> Array:
	var failures: Array = []
	var fixture := InjectedAuthority.new()
	fixture.piece_groups = LiveInputContractScript.piece_control_groups("live_4d")
	fixture.piece_groups[0]["items"][0][0] = "Injected Move"
	fixture.view_key = "Injected View"
	var piece = LivePieceControlStripScript.new()
	piece.configure("live_4d", {}, {}, "standard", fixture)
	var view = LiveViewControlStripScript.new()
	view.configure("live_4d", false, fixture)
	var piece_rows: Array = piece.deterministic_snapshot().get("rows", [])
	var view_rows: Array = view.deterministic_snapshot().get("rows", [])
	if piece_rows.is_empty() or piece_rows[0].get("binding") != "Injected Move":
		failures.append("PIECE rendered binding must change with the injected authority fixture")
	if view_rows.is_empty() or view_rows[0].get("binding") != "Injected View":
		failures.append("VIEW rendered binding must change with the injected authority fixture")
	if piece.deterministic_snapshot().get("source") != "injected_fixture" or view.deterministic_snapshot().get("source") != "injected_fixture":
		failures.append("semantic strips must disclose injected test authority")
	if not _keycap_buttons(piece).is_empty():
		failures.append("an injected binding must not turn passive keycaps into gameplay buttons")
	piece.free()
	view.free()
	return failures


func _check_production_deck() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	if tree == null or scene == null:
		return ["semantic helper production check requires the trace replay scene"]
	var original_size := tree.root.size
	tree.root.size = Vector2i(1600, 960)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	# Measure helper side effects without unrelated wall-clock gravity. A
	# dismissed onboarding guide must not change this test's native-state oracle.
	app.set_process(false)
	var hud = root.get_node("ReplayHud")
	app._enter_live_mode("live_4d")
	await tree.process_frame
	await tree.process_frame
	var state_hash := str(app._live_bridge.live_state_hash(4))
	var piece_row_ids: Array = []
	var view_row_ids: Array = []
	for density in ["detailed", "standard", "compact"]:
		hud._apply_hud_density(density)
		await tree.process_frame
		await tree.process_frame
		for frame in range(10):
			await tree.process_frame
		var snapshot: Dictionary = hud.layout_contract_snapshot()
		var deck: Rect2 = snapshot.get("live_4d_deck", Rect2())
		var board: Rect2 = snapshot.get("game_area", Rect2())
		var piece: Rect2 = snapshot.get("piece_module_rect", Rect2())
		var view: Rect2 = snapshot.get("view_module_rect", Rect2())
		var state: Rect2 = snapshot.get("piece_state_module_rect", Rect2())
		var cockpit: Dictionary = snapshot.get("live_cockpit", {})
		if str(cockpit.get("deck_placement", "")) == "split":
			# Legend in the deck; PIECE STATE above VIEW in the side column.
			var side: Rect2 = cockpit.get("side_column_rect", Rect2())
			if not snapshot.get("live_4d_deck_visible", false) or not _contains(cockpit.get("deck_rows_rect", deck), piece) or not _contains(side, state) or view.position.y < state.end.y - 0.5:
				failures.append("%s density must show PIECE in the Live-4D deck and PIECE STATE above VIEW in the side column" % density)
			if board.intersects(deck) or board.intersects(side) or piece.intersects(state):
				failures.append("%s density semantic modules must not overlap the board or each other" % density)
		else:
			if not snapshot.get("live_4d_deck_visible", false) or not _contains(deck, piece) or not _contains(deck, view) or not _contains(deck, state):
				failures.append("%s density must contain PIECE, VIEW, and PIECE STATE in the Live-4D deck" % density)
			if board.intersects(deck) or piece.intersects(view) or view.intersects(state):
				failures.append("%s density semantic modules must not overlap board or neighbouring deck modules" % density)
		# VIEW holds cockpit controls, sized like the navigation bar and footer.
		for label in hud._live_view_control_strip.find_children("*", "Label", true, false):
			if label.get_theme_font_size("font_size") < Tokens.FONT_CHROME_SUPPORTING:
				failures.append("production VIEW text must stay at least %dpx at %s density" % [Tokens.FONT_CHROME_SUPPORTING, density])
		for strip in [hud._piece_control_strip]:
			var compact_legend: bool = strip.deterministic_snapshot().get("layout") == "compact"
			var minimum := Tokens.FONT_CHROME_SUPPORTING if compact_legend else 22
			for label in strip.find_children("*", "Label", true, false):
				if label.get_theme_font_size("font_size") < minimum:
					failures.append("production %s helper text must stay at least %dpx at %s density" % [strip.name, minimum, density])
			var scroll := strip.get_child(0) as ScrollContainer
			if scroll.size.y <= 0.0 or scroll.get_child(0).size.x > scroll.size.x + 1.0:
				failures.append("%s must give readable help a visible scroll area without horizontal clipping" % strip.name)
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await tree.process_frame
			if scroll.get_child(0).get_global_rect().end.y > scroll.get_global_rect().end.y + 1.0:
				failures.append("%s must allow scrolling to the final help row" % strip.name)
		var next_piece_ids: Array = snapshot.get("piece_control_strip", {}).get("row_ids", [])
		var next_view_ids: Array = snapshot.get("view_control_strip", {}).get("row_ids", [])
		if piece_row_ids.is_empty():
			piece_row_ids = next_piece_ids
			view_row_ids = next_view_ids
		elif piece_row_ids != next_piece_ids or view_row_ids != next_view_ids:
			failures.append("%s density must preserve the production semantic row inventory" % density)
	if str(app._live_bridge.live_state_hash(4)) != state_hash:
		failures.append("semantic guidance construction and density changes must not mutate Live-4D state")
	if not _keycap_buttons(hud._piece_control_strip).is_empty():
		failures.append("production PIECE keycaps must remain passive")
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	return failures


func _contains(outer: Rect2, inner: Rect2) -> bool:
	return inner.size.x > 0.0 and inner.size.y > 0.0 and outer.encloses(inner)


# PIECE keycaps stay passive labels. In VIEW, every button but the show/hide
# header (a declared disclosure) is a view control.
func _keycap_buttons(strip: Node) -> Array:
	return strip.find_children("*", "BaseButton", true, false).filter(func(button: Node) -> bool:
		return str(button.get_meta("semantic_role", "")) != "view_disclosure")
