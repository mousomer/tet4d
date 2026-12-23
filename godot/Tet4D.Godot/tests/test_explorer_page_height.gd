extends RefCounted

# Explorer's scrolling pages take the helper column's free height before they
# scroll. Pages that never scroll, and Play, keep their own heights.
const SETTLE_FRAMES := 180
const WINDOWS := [Vector2i(1280, 720), Vector2i(1440, 900)]
var failures: Array = []
var completed := false


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var original_size := tree.root.size
	var original_minimum := tree.root.min_size
	tree.root.min_size = Vector2i.ZERO
	tree.root.size = WINDOWS[0]
	var root := (load("res://scenes/game_bootstrap.tscn") as PackedScene).instantiate()
	tree.root.add_child(root)
	var app = root.get_node("App")
	app.set_process(false)
	await tree.process_frame
	await tree.process_frame
	var hud = root.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	app._return_to_main_menu()
	var entry := InputEventKey.new()
	entry.keycode = KEY_E
	entry.pressed = true
	app._input(entry)
	for window in WINDOWS:
		tree.root.size = window
		var column_heights: Array = []
		for dimension in [3, 4]:
			app._practice_action("dimension_%d" % dimension)
			for page_name in ["Piece", "Space", "View"]:
				await _check_page(tree, hud, "%dD %s at %s" % [dimension, page_name, window], page_name)
			column_heights.append(hud._live_cockpit.side_scroll.size.y)
		_check(column_heights[0] > 0.0 and column_heights[0] == column_heights[1], "%s 3D and 4D share one column height: %s" % [window, column_heights])
	# Dimension changes preserve the selected page, but 2D pages do not scroll.
	var panel = hud._explorer_cockpit.panel
	panel._tabs.current_tab = 1
	await _settle(tree, hud)
	app._practice_action("dimension_2")
	await _settle(tree, hud)
	_check(not panel.page_scrolls(), "2D Piece never requests column fill")
	_check(hud._live_cockpit.side_fit.size_flags_vertical == Control.SIZE_FILL, "2D clears 4D column fill")
	app._practice_action("dimension_4")
	await _settle(tree, hud)
	_check(panel.page_scrolls(), "4D Piece requests column fill again")
	# Leave from a scrolling page: Play must not inherit the stretched column.
	app._practice_action("play")
	await _settle(tree, hud)
	var cockpit = hud._live_cockpit
	_check(app._practice == null and not panel.visible, "Play closes the Explorer panel")
	_check(is_equal_approx(cockpit.piece_state.size.y, cockpit.piece_state.get_combined_minimum_size().y), "Play keeps NEXT/HOLD at its own height")
	_check(cockpit.side_fit.size_flags_vertical == Control.SIZE_FILL, "Play does not stretch the helper column")
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_size
	tree.root.min_size = original_minimum
	completed = true
	return failures


func _check_page(tree: SceneTree, hud, label: String, page_name: String) -> void:
	var panel = hud._explorer_cockpit.panel
	var cockpit = hud._live_cockpit
	var page: ScrollContainer = panel._tabs.get_node(page_name)
	panel._tabs.current_tab = page.get_index()
	await _settle(tree, hud)
	_check(cockpit.fit_settled() and cockpit.deck_placement() == "split", label + " settles in the split cockpit")
	var column: Rect2 = cockpit.side_scroll.get_global_rect()
	_check(panel.get_global_rect().end.y <= column.end.y + 1.0 and not cockpit.side_scroll.get_v_scroll_bar().visible, label + " stays inside the column without scrolling it")
	if page_name == "View":
		_check(is_equal_approx(panel.size.y, panel.get_combined_minimum_size().y), label + " keeps its own height")
		return
	_check(column.end.y - panel.get_global_rect().end.y <= 1.0, "%s reaches the bottom of the column: panel=%s column=%s" % [label, panel.get_global_rect(), column])
	var content := (page.get_child(0) as Control).get_combined_minimum_size().y
	_check(page.get_v_scroll_bar().visible == (content > page.size.y), "%s scrolls only when its content is taller than the room: content=%s page=%s" % [label, content, page.size.y])


func _settle(tree: SceneTree, hud) -> void:
	for frame in SETTLE_FRAMES:
		await tree.process_frame
		if frame > 30 and hud._live_cockpit.fit_settled():
			return


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append("Explorer page height: " + message)
