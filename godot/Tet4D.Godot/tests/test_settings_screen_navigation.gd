extends RefCounted


func run() -> Array:
	var failures: Array = []
	var scene := load("res://scenes/trace_replay.tscn") as PackedScene
	var tree := Engine.get_main_loop() as SceneTree
	if scene == null or tree == null:
		return ["settings navigation test requires the replay scene and SceneTree"]
	var original_viewport_size := tree.root.size
	tree.root.size = Vector2i(960, 640)
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var hud = root.get_node_or_null("ReplayHud")
	if hud == null:
		root.queue_free()
		return ["settings navigation test requires ReplayHud"]
	var originating_focus := tree.root.gui_get_focus_owner()
	hud.show_screen("settings")
	await tree.process_frame
	var panel = hud._settings_screen_panel
	var scroll := panel.get_node_or_null("SettingsScroll") as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		failures.append("Settings screen should expose a visible viewport-safe scroll container")
	elif scroll.size.y <= 0 or scroll.size.y > root.size.y:
		failures.append("Settings scroll container should fit the supported minimum viewport")
	var first := panel.first_focus_control() as Control
	if first == null or tree.root.gui_get_focus_owner() != first:
		failures.append("Settings screen should focus its first preference")
	var visited: Dictionary = {}
	var current := first
	for _index in range(35):
		if current == null or visited.has(current):
			break
		visited[current] = true
		current = current.get_node_or_null(current.focus_neighbor_bottom) as Control
	var reset := panel.get_node_or_null("SettingsScroll/SettingsContent/ResetDisplaySettingsButton") as Button
	if reset == null or not visited.has(reset):
		failures.append("deterministic arrow-key focus order should reach Reset Display Settings")
	var accessibility_reset := panel.get_node_or_null("SettingsScroll/SettingsContent/ResetAccessibilitySettingsButton") as Button
	if accessibility_reset == null or not visited.has(accessibility_reset):
		failures.append("deterministic arrow-key focus order should reach Reset Accessibility Settings")
	if visited.size() != 30:
		failures.append("focus order should include all visible shell setting controls and resets")
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	tree.root.push_input(down)
	await tree.process_frame
	if first != null and tree.root.gui_get_focus_owner() == first:
		failures.append("Down arrow should move focus to the next setting")
	await _assert_change_keeps_place(failures, tree, panel, scroll)
	hud.show_screen("main_menu")
	await tree.process_frame
	if str(hud.layout_contract_snapshot().get("current_screen", "")) != "main_menu":
		failures.append("Settings navigation should return to Main Menu")
	if originating_focus != null and tree.root.gui_get_focus_owner() != originating_focus:
		failures.append("returning from Settings should restore the originating Main Menu control")
	root.queue_free()
	await tree.process_frame
	tree.root.size = original_viewport_size
	return failures


# Every Settings change re-applies the presentation profile, which restyles the
# shell. The option the player just changed must keep focus and its scroll
# position; jumping to the screen's first preference moved the list mid-click.
func _assert_change_keeps_place(failures: Array, tree: SceneTree, panel, scroll: ScrollContainer) -> void:
	var option := panel.generated_control("environment.background_animation_mode") as OptionButton
	if option == null or scroll == null or option.item_count < 2:
		failures.append("Settings should offer a World Background Animation choice")
		return
	scroll.ensure_control_visible(option)
	option.grab_focus()
	for _frame in range(3):
		await tree.process_frame
	var scroll_before := scroll.scroll_vertical
	var next_index := (option.selected + 1) % option.item_count
	option.select(next_index)
	option.item_selected.emit(next_index)
	for _frame in range(3):
		await tree.process_frame
	if tree.root.gui_get_focus_owner() != option:
		failures.append("changing a setting must keep focus on that setting, not jump to the first preference")
	if scroll.scroll_vertical != scroll_before:
		failures.append("changing a setting must not scroll the Settings list (%d -> %d)" % [scroll_before, scroll.scroll_vertical])
	await _assert_theme_change_keeps_screen_position(failures, tree, panel, scroll)


# A theme brings its own row heights, so every row above the Theme choice can
# grow or shrink. The list must scroll to keep that choice where the player's
# pointer is; otherwise it slides away under the open dropdown.
func _assert_theme_change_keeps_screen_position(failures: Array, tree: SceneTree, panel, scroll: ScrollContainer) -> void:
	var option := panel.generated_control("theme.name") as OptionButton
	if option == null or option.item_count < 2:
		failures.append("Settings should offer a Theme choice")
		return
	scroll.ensure_control_visible(option)
	option.grab_focus()
	for _frame in range(3):
		await tree.process_frame
	var content := scroll.get_node("SettingsContent") as Control
	var height_before := content.size.y
	var screen_y_before := option.global_position.y
	var next_index := (option.selected + 1) % option.item_count
	option.select(next_index)
	option.item_selected.emit(next_index)
	for _frame in range(6):
		await tree.process_frame
	if is_equal_approx(content.size.y, height_before):
		failures.append("the Theme case needs a theme that changes row heights (content stayed %.0f)" % height_before)
	if tree.root.gui_get_focus_owner() != option:
		failures.append("changing the theme must keep focus on the Theme choice")
	if absf(option.global_position.y - screen_y_before) > 1.0:
		failures.append("changing the theme must keep the Theme choice in place on screen (y %.0f -> %.0f)" % [screen_y_before, option.global_position.y])
