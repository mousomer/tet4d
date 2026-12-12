extends RefCounted

# Replay Demos is a Designer diagnostic. The game product offers no route to it:
# no Advanced card, no How to Play card, no About or menu copy (owner,
# 2026-12-08 and 2026-12-12). The Designer keeps every one of those routes.

const ReplayHudScript = preload("res://scripts/ui/replay_hud.gd")


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return ["replay retirement checks require SceneTree"]
	await _check_product(failures, tree, "res://scenes/game_bootstrap.tscn", false)
	await _check_product(failures, tree, "res://scenes/trace_replay.tscn", true)
	return failures


func _check_product(failures: Array, tree: SceneTree, scene_path: String, replay_expected: bool) -> void:
	var product := "Designer" if replay_expected else "game"
	var scene := load(scene_path) as PackedScene
	if scene == null:
		failures.append("%s scene must load: %s" % [product, scene_path])
		return
	var root := scene.instantiate() as Control
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var hud = root.get_node_or_null("ReplayHud")
	if hud == null:
		failures.append("%s scene must contain ReplayHud" % product)
		root.queue_free()
		await tree.process_frame
		return

	hud.show_screen(ReplayHudScript.SCREEN_ADVANCED)
	await tree.process_frame
	var replay_card := _find_visible_command_card(hud, "Replay Demos")
	var diagnostics_card := _find_visible_command_card(hud, "Diagnostics")
	if diagnostics_card == null:
		failures.append("%s Advanced / Diagnostics must keep the Diagnostics card" % product)
	if replay_expected and replay_card == null:
		failures.append("Designer Advanced / Diagnostics must keep Replay Demos")
	if not replay_expected and replay_card != null:
		failures.append("game Advanced / Diagnostics must not offer Replay Demos")
	var focus_target = hud._screen_focus_targets.get(ReplayHudScript.SCREEN_ADVANCED)
	var expected_focus = replay_card if replay_expected else diagnostics_card
	if expected_focus != null and focus_target != expected_focus:
		failures.append("%s Advanced / Diagnostics must focus %s first" % [product, "Replay Demos" if replay_expected else "Diagnostics"])
	if not replay_expected and diagnostics_card != null:
		# Arrow travel from the first card, either way, must never land on a hidden card.
		for direction in ["focus_neighbor_bottom", "focus_neighbor_top"]:
			var seen := {}
			var control: Control = diagnostics_card
			while not seen.has(control):
				seen[control] = true
				var next := control.get_node_or_null(control.get(direction)) as Control
				if next == null:
					break
				if not next.is_visible_in_tree():
					failures.append("game Advanced / Diagnostics %s must skip hidden cards" % direction)
					break
				control = next

	var advanced_tooltip := ""
	for child in hud.find_children("CommandCard__Advanced_*", "Button", true, false):
		advanced_tooltip = str((child as Button).tooltip_text)
	if advanced_tooltip.is_empty():
		failures.append("%s Main Menu must keep the Advanced / Diagnostics card" % product)
	elif advanced_tooltip.contains("Replay") != replay_expected:
		failures.append("%s Advanced / Diagnostics description must %smention replay: %s" % [product, "" if replay_expected else "not ", advanced_tooltip])

	hud.show_screen(ReplayHudScript.SCREEN_CONTROLS)
	await tree.process_frame
	var help_modes: Array = hud.controls_help_visible_modes()
	if help_modes.has("replay") != replay_expected:
		failures.append("%s How to Play must %sshow the Replay card, got %s" % [product, "" if replay_expected else "not ", str(help_modes)])

	var about := hud.find_child("AboutDemoLabel", true, false) as Label
	if about == null:
		failures.append("%s About must keep its text" % product)
	elif about.text.to_lower().contains("replay") != replay_expected:
		failures.append("%s About must %smention replay demos" % [product, "" if replay_expected else "not "])

	root.queue_free()
	await tree.process_frame


func _find_visible_command_card(root: Node, label_text: String) -> Button:
	for child in root.find_children("CommandCard__*", "Button", true, false):
		var button := child as Button
		if button != null and button.is_visible_in_tree() and button.text.begins_with(label_text):
			return button
	return null
