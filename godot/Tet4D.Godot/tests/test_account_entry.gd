extends RefCounted

# The Game's main menu always offers sign-in. A build without an account
# service says so instead of hiding the feature, and play never needs a login.

const KEY_VARIABLE := "TET4D_DEV_PUBLISHABLE_KEY"


func run() -> Array:
	var failures: Array = []
	var original := OS.get_environment(KEY_VARIABLE)
	for service in [false, true]:
		OS.set_environment(KEY_VARIABLE, "sb_publishable_synthetic" if service else "")
		failures.append_array(await _check_entry(service))
	if original.is_empty():
		OS.unset_environment(KEY_VARIABLE)
	else:
		OS.set_environment(KEY_VARIABLE, original)
	return failures


func _check_entry(service: bool) -> Array:
	var failures: Array = []
	var label := "with accounts" if service else "without accounts"
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(scene)
	await _frames(tree)
	var app = scene.get_node("App")
	var hud = scene.get_node("ReplayHud")
	app.set_process(false)
	hud._set_onboarding_visible(false)
	hud.show_screen("main_menu")
	var card: Button = hud._account_card
	var dialog = hud.profile_dialog
	if not card.is_visible_in_tree() or not card.text.begins_with("Sign in / Create account"):
		failures.append("%s: the main menu must offer sign-in" % label)
	if service == ("unavailable" in card.tooltip_text):
		failures.append("%s: the entry must describe its availability" % label)
	for method in ["key", "click"]:
		if method == "key":
			var event := InputEventKey.new()
			event.keycode = KEY_I
			event.pressed = true
			if not hud.handle_main_menu_shortcut(event):
				failures.append("%s: I must open the account section" % label)
		else:
			card.pressed.emit()
		await _frames(tree)
		if not dialog.visible:
			failures.append("%s: %s must open the profile dialog" % [label, method])
		if not dialog.account_hint.is_visible_in_tree():
			failures.append("%s: %s must show the account notice to a guest" % [label, method])
		if dialog.email.is_visible_in_tree() != service or dialog.email.has_focus() != service:
			failures.append("%s: %s must focus the email field only when accounts exist" % [label, method])
		var view: Rect2 = dialog.scroll.get_global_rect()
		var target: Control = dialog.email if service else dialog.account_hint
		var rect := target.get_global_rect()
		if rect.position.y < view.position.y - 1.0 or rect.end.y > view.end.y + 1.0:
			failures.append("%s: %s must scroll to the account section: %s in %s" % [label, method, rect, view])
		dialog.hide()
		await _frames(tree)
	if service:
		app._account.token = "synthetic"
		app._account.inform("Signed in")
		if not card.text.begins_with("Account ") or not dialog.authorized.visible or dialog.account_hint.visible:
			failures.append("a signed-in player must see Account and its controls")
		app._account.token = ""
		app._account.inform("Signed out")
		if not card.text.begins_with("Sign in / Create account"):
			failures.append("signing out must restore the sign-in entry")
	scene.queue_free()
	await tree.process_frame
	return failures


func _frames(tree: SceneTree) -> void:
	for _frame in range(5):
		await tree.process_frame
