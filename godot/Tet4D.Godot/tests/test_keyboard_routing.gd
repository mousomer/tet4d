extends RefCounted

# Unified controls K3: who owns a key press. Alt and Cmd chords, shifted zoom,
# Play-only keys in Explore, contextual Help and the one-time notices.

const Contract = preload("res://scripts/input/live_input_contract.gd")
const Notice = preload("res://scripts/ui/controls_notice.gd")
const SeenNotices = preload("res://scripts/persistence/seen_notices_store.gd")
const Probe = preload("res://tests/fixtures/explorer_dispatch_probe.gd")
const HELD_SECONDS := 2.0

var completed := false
var _failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	var app = scene.get_node("App")
	var product: String = app.product_id
	app.set_script(Probe)
	app.product_id = product
	tree.root.add_child(scene)
	app.set_process(false)
	for frame in 10: await tree.process_frame
	var hud = scene.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for dimension in [2, 3, 4]:
		_start_play(app, hud, dimension)
		await tree.process_frame
		_check_play_chords(app, dimension)
		_check_play_zoom(app, dimension)
		_check_help_round_trip(app, hud, "live_%dd" % dimension)
		app._start_practice(dimension)
		await tree.process_frame
		_check_explore_keys(app, dimension)
		_check_help_round_trip(app, hud, "explore_%dd" % dimension)
	await _check_help_leaves_the_game(tree, app, hud)
	_check_notices(app, hud)
	scene.queue_free()
	await tree.process_frame
	completed = true
	return _failures


func _start_play(app, hud, dimension: int) -> void:
	app._start_configured_live_game(hud.configured_live_setup("live_%dd" % dimension))
	if app._waiting_to_start:
		app._reset_playback()


# Alt+digit, Alt+letter and Alt+Space are not the plain keys. A movement key
# held with Alt never repeats, whichever of the two is released first.
func _check_play_chords(app, dimension: int) -> void:
	var mode := "live_%dd" % dimension
	app._camera_rig.nudge_yaw(0.3)
	var pose: Dictionary = app._camera_rig.presentation_snapshot()
	var basis: Array = app._live_4d_basis.slots()
	var before: String = app._live_bridge.live_snapshot_json(dimension)
	# In 2D, Alt+0 and Alt+9 are the Front and Back views.
	for code in ([] if dimension == 2 else [KEY_0, KEY_9]) + [KEY_1, KEY_A, KEY_T, KEY_C, KEY_P, KEY_SPACE, KEY_EQUAL, KEY_BACKSPACE, KEY_TAB]:
		_send(app, _key(code, {"alt": true}))
		_send(app, _key(code, {"meta": true}))
	_check(app._live_bridge.live_snapshot_json(dimension) == before and app._mode == mode and not app._live_mode_paused(), "%s Alt and Cmd chords leave the game alone" % mode)
	_check(app._camera_rig.presentation_snapshot() == pose and app._live_4d_basis.slots() == basis, "%s Alt+digits without a binding leave the view alone" % mode)
	var left := "live_move_left" if dimension == 2 else mode + "_move_x_neg"
	Input.action_press(left)
	_send(app, _key(KEY_LEFT, {"alt": true}))
	app._process_live_input_repeat(0.0)
	app._process_live_input_repeat(HELD_SECONDS)
	# Alt goes up first; the arrow is still down.
	_send(app, _key(KEY_ALT, {"pressed": false}))
	app._process_live_input_repeat(0.0)
	app._process_live_input_repeat(HELD_SECONDS)
	_check(app._live_bridge.live_snapshot_json(dimension) == before, "%s Alt+Left never repeats as Left" % mode)
	_send(app, _key(KEY_LEFT, {"pressed": false}))
	Input.action_release(left)
	Input.action_press(left)
	_send(app, _key(KEY_LEFT))
	app._process_live_input_repeat(0.0)
	app._process_live_input_repeat(HELD_SECONDS)
	_check(app._live_bridge.live_snapshot_json(dimension) != before, "%s a fresh Left still moves" % mode)
	_send(app, _key(KEY_LEFT, {"pressed": false}))
	Input.action_release(left)
	# Shift is held for soft drop while moving and rotating.
	before = app._live_bridge.live_snapshot_json(dimension)
	_send(app, _key(KEY_T, {"shift": true}))
	_check(app._live_bridge.live_snapshot_json(dimension) != before, "%s rotates while Shift is held" % mode)


# Play zooms on = and keypad +. Shift+= and every main-row + are only Shift.
func _check_play_zoom(app, dimension: int) -> void:
	if dimension == 2:
		return
	var plus := "+".unicode_at(0)
	for event in [
		_key(KEY_EQUAL, {"shift": true, "unicode": plus}),
		_key(KEY_PLUS, {"unicode": plus}),
		_key(KEY_PLUS, {"shift": true, "unicode": plus}),
		_key(KEY_F12, {"shift": true, "physical": KEY_EQUAL, "unicode": plus}),
	]:
		var before: float = app._camera_rig.presentation_snapshot().zoom_multiplier
		_send(app, event)
		_check(app._camera_rig.presentation_snapshot().zoom_multiplier == before, "%dD Play never zooms on %s" % [dimension, event.as_text()])
	for event in [_key(KEY_EQUAL, {"unicode": "=".unicode_at(0)}), _key(KEY_KP_ADD, {"unicode": plus})]:
		var before: float = app._camera_rig.presentation_snapshot().zoom_multiplier
		_send(app, event)
		var once: float = app._camera_rig.presentation_snapshot().zoom_multiplier
		_check(once != before, "%dD Play zooms on %s" % [dimension, event.as_text()])
		app._camera_rig.zoom(-1.0)
		var twice: float = app._camera_rig.presentation_snapshot().zoom_multiplier
		_check(is_equal_approx(once / before, twice / once), "%dD Play zooms one step on %s" % [dimension, event.as_text()])
		app._reset_view()


func _check_explore_keys(app, dimension: int) -> void:
	var cells: Array = app._practice.cells.duplicate(true)
	var piece: int = app._practice.selected_piece
	for code in [KEY_SPACE, KEY_C]:
		app.observed.clear()
		_send(app, _key(code))
		var reason: String = app._practice.feedback
		_send(app, _key(code, {"echo": true}))
		_check(app.observed.size() == 1 and "unavailable" in reason, "%dD Explore answers %s once with a reason" % [dimension, OS.get_keycode_string(code)])
	# Shift on the way to + is silent, and + zooms once.
	app.observed.clear()
	_send(app, _key(KEY_SHIFT, {"shift": true}))
	_send(app, _key(KEY_CTRL))
	_check(app.observed.is_empty(), "%dD Explore stays silent on Shift and Ctrl" % dimension)
	_send(app, _key(KEY_EQUAL, {"shift": true, "unicode": "+".unicode_at(0)}))
	_check(app.observed == ["zoom_in"], "%dD Explore zooms once on Shift+=" % dimension)
	app.observed.clear()
	_send(app, _key(KEY_ENTER, {"alt": true}))
	_send(app, _key(KEY_ENTER, {"shift": true}))
	_check(app.observed.is_empty(), "%dD Explore replaces only on bare Enter" % dimension)
	_check(app._practice.cells == cells and app._practice.selected_piece == piece, "%dD Explore keeps its object through all of these" % dimension)
	_send(app, _key(KEY_ENTER))
	_check(app.observed == ["replace"], "%dD Explore replaces on Enter" % dimension)


# F1 opens the Help card of this board; Esc or F1 returns to the same session.
func _check_help_round_trip(app, hud, card: String) -> void:
	var dimension := int(card.get_slice("_", 1))
	var before: String = app._live_bridge.live_snapshot_json(dimension)
	var practice = app._practice
	for close in [KEY_ESCAPE, KEY_F1]:
		_send(app, _key(KEY_F1))
		_check(hud.current_screen() == "controls" and hud.controls_help_visible_modes() == [card], "F1 opens Help for %s" % card)
		_send(app, _key(KEY_A))
		_send(app, _key(KEY_SPACE))
		app._process(HELD_SECONDS)
		_send(app, _key(close))
		_check(hud.current_screen() == hud.SCREEN_VIEWER and app._practice == practice, "%s returns to %s" % [OS.get_keycode_string(close), card])
	_check(app._live_bridge.live_snapshot_json(dimension) == before and not app._live_mode_paused(), "%s waits unchanged under Help" % card)
	hud._live_interaction_owns_input = true
	_send(app, _key(KEY_F1))
	_check(hud.current_screen() == hud.SCREEN_VIEWER, "an open menu keeps F1 from %s" % card)
	hud._live_interaction_owns_input = false


func _check_help_leaves_the_game(tree: SceneTree, app, hud) -> void:
	_start_play(app, hud, 3)
	hud.open_help()
	hud._open_from_nav("about")
	await tree.process_frame
	_check(hud.current_screen() == "about" and not hud.visiting_game_settings() and app._retained_live_navigation_mode == "live_3d", "leaving Help for About leaves the game as Main Menu does")


func _check_notices(app, hud) -> void:
	var storage := DirAccess.create_temp("controls-notices")
	hud._seen_notices.directory = storage.get_current_dir()
	hud._seen_notices._loaded = false
	hud.controls_notices_enabled = true
	app._start_practice(2)
	_check(hud._controls_notice.notice_id == "explore_2d_keys", "Explore 2D explains its changed keys")
	var before: Array = app._practice.cells.duplicate(true)
	_send(app, _key(KEY_D))
	_check(app._practice.cells != before, "the notice does not block the board")
	app._start_practice(3)
	_check(hud._controls_notice.notice_id == "explore_replace_key", "Explore 3D explains Enter separately")
	_send(app, _key(KEY_ESCAPE))
	_check(not hud._controls_notice.visible and app._is_live_viewer_active(), "Esc closes the notice before it leaves the board")
	app._start_practice(4)
	_check(not hud._controls_notice.visible, "a closed notice does not return in 4D")
	_send(app, _key(KEY_H))
	_check(not hud._controls_notice.visible, "H is a rotation in 4D")
	app._start_practice(2)
	_check(hud._controls_notice.notice_id == "explore_2d_keys", "a notice that was never closed returns")
	hud.dismiss_controls_notice()
	_start_play(app, hud, 3)
	_send(app, _key(KEY_H))
	_check(hud._controls_notice.notice_id == "help_key", "H on a 3D board points to F1")
	hud._controls_notice._close.pressed.emit()
	_send(app, _key(KEY_H))
	_check(not hud._controls_notice.visible, "H explains itself once")
	var reopened = SeenNotices.new()
	reopened.directory = storage.get_current_dir()
	var seen: Array = reopened.seen()
	seen.sort()
	var every: Array = Notice.NOTICES.keys()
	every.sort()
	_check(seen == every, "each notice is remembered once, across launches")
	FileAccess.open(reopened.path(), FileAccess.WRITE).store_string("{damaged")
	reopened = SeenNotices.new()
	reopened.directory = storage.get_current_dir()
	_check(reopened.seen().is_empty(), "a damaged file shows the notices again")


func _key(code: int, options: Dictionary = {}) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = options.get("physical", KEY_NONE)
	event.unicode = options.get("unicode", 0)
	event.pressed = options.get("pressed", true)
	event.echo = options.get("echo", false)
	event.alt_pressed = options.get("alt", false)
	event.meta_pressed = options.get("meta", false)
	event.shift_pressed = options.get("shift", false)
	return event


# The viewport's order: _input first, then _unhandled_input if nobody took it.
func _send(app, event: InputEvent) -> void:
	app.get_viewport().push_input(event)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("Keyboard routing: " + message)
