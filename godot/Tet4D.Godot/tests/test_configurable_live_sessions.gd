extends RefCounted

const Tet4DCoreBridgeScript = preload("res://scripts/native/tet4d_core_bridge.gd")
const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")


func run() -> Array:
	var failures := []
	var bridge = Tet4DCoreBridgeScript.new()
	var parity = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/level_progression.json"))
	var saw_max_int := false
	for case in parity.cases:
		var args: Dictionary = case.inputs
		var values := []
		for value in [args.start_level, args.lines_cleared, args.lines_per_level, case.expected]:
			# JSON numbers decode as floats and cannot carry INT64_MAX; the
			# corpus names that boundary with a token instead.
			if value is String and value == parity.max_int_token:
				values.append(INT64_MAX)
				saw_max_int = true
			elif (value is float or value is int) and is_finite(float(value)) and floor(float(value)) == float(value) and absf(float(value)) < float(INT64_MAX):
				values.append(int(value))
			else:
				failures.append("progression JSON fixture integer must be within INT64_MAX or the max-int token: %s" % str(case))
		if values.size() != 4:
			continue
		if bridge.compute_speed_level(values[0], values[1], bool(args.enabled), values[2]) != values[3]:
			failures.append("native progression must match Python oracle: %s" % str(case))
	if not saw_max_int:
		failures.append("progression corpus must cover the INT64_MAX boundary")
	var frozen_setup := _setup("live_2d", "large", [10, 20], "classic", 1337, 1)
	if not bridge.live_2d_configure(frozen_setup):
		failures.append("native 2D alternate shape should configure")
	else:
		var snapshot_2d := _snapshot(bridge.live_2d_snapshot_json())
		if _shape(snapshot_2d) != [10, 20] or snapshot_2d.get("piece_set_id") != "classic":
			failures.append("native 2D snapshot should expose canonical setup")
		frozen_setup["board_shape"] = [4, 6]
		frozen_setup["topology_profile"] = GameSetupSpecScript.bounded_topology_profile([4, 6])
	bridge.live_2d_reset()
	if _shape(_snapshot(bridge.live_2d_snapshot_json())) != [10, 20]:
		failures.append("restart should preserve the frozen configured shape despite later draft changes")
	var malformed := _setup("live_2d", "standard", [6, 6], "classic", 1337, 1)
	malformed.erase("seed")
	if bridge.live_2d_configure(malformed):
		failures.append("native fixed-seed setup must reject missing seed")
	malformed = _setup("live_2d", "standard", [6, 6], "classic", 1337, 1)
	malformed["seed"] = 13.37
	if bridge.live_2d_configure(malformed):
		failures.append("native setup must reject floating-point seed coercion")
	malformed = _setup("live_2d", "standard", [6, 6], "classic", 1337, 1)
	malformed["unexpected"] = true
	if bridge.live_2d_configure(malformed):
		failures.append("native setup must reject unsupported fields")
	if bridge.live_3d_configure(_setup("live_3d", "large", [3, 16, 8], "native_3d", 1337, 1)):
		failures.append("native 3D should reject unsupported width")
	if not bridge.live_3d_configure(_setup("live_3d", "large", [8, 16, 8], "embedded_2d", 2025, 6)):
		failures.append("native 3D alternate shape should configure")
	elif _snapshot(bridge.live_3d_snapshot_json()).get("piece_set_id") != "embedded_2d":
		failures.append("native 3D Embedded 2D identity missing")
	if not bridge.live_4d_configure(_setup("live_4d", "wide_w", [8, 16, 5, 8], "embedded_3d", 42, 8)):
		failures.append("native W=8 shape should configure")
	else:
		var snapshot := _snapshot(bridge.live_4d_snapshot_json())
		if _shape(snapshot) != [8, 16, 5, 8] or int(snapshot.get("w_slice_count", 0)) != 8 or snapshot.get("piece_set_id") != "embedded_3d":
			failures.append("native W=8 snapshot identity mismatch")
		bridge.live_4d_apply_command("move_w_pos")
		bridge.live_4d_reset()
		if _shape(_snapshot(bridge.live_4d_snapshot_json())) != [8, 16, 5, 8]:
			failures.append("native W=8 restart should preserve shape")
	var random_setup := _setup("live_2d", "standard", [6, 6], "classic", 1337, 3, "true_random")
	if not bridge.live_2d_configure(random_setup):
		failures.append("native true-random setup should configure through the Godot bridge")
	else:
		var first_random := _snapshot(bridge.live_2d_snapshot_json())
		var first_seed := int(first_random.get("effective_seed", -1))
		var first_hash := str(first_random.get("state_hash", ""))
		bridge.live_2d_apply_command("hard_drop")
		bridge.live_2d_reset()
		if str(_snapshot(bridge.live_2d_snapshot_json()).get("state_hash", "")) != first_hash:
			failures.append("Godot bridge restart should preserve true-random effective seed")
		if not bridge.live_2d_configure(random_setup):
			failures.append("explicit New Random construction should remain valid")
		elif int(_snapshot(bridge.live_2d_snapshot_json()).get("effective_seed", -1)) == first_seed:
			failures.append("explicit New Random construction should generate a different effective seed")
	await _assert_live_progression(failures)
	return failures


func _assert_live_progression(failures: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(root)
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	hud._set_onboarding_visible(false)
	for mode in ["live_2d", "live_3d", "live_4d"]:
		var shape: Array = {"live_2d": [6, 6], "live_3d": [6, 10, 6], "live_4d": [5, 10, 4, 4]}[mode]
		app._start_configured_live_game(_setup(mode, "", shape, "classic" if mode == "live_2d" else "embedded_2d", 1337, 3))
		if str(app._active_live_setup.get("mode", "")) != mode:
			failures.append("progression case must launch %s" % mode)
			continue
		var initial_cadence: float = app._live_gravity_interval_seconds
		# Supply the clear count at the native snapshot boundary; real snapshot
		# refresh below must replace it and restore the starting cadence.
		app._current_snapshot["lines"] = 20
		app._apply_live_progression(mode)
		app._refresh_hud()
		if int(app._current_snapshot.get("speed_level", -1)) != 4 or app._live_gravity_interval_seconds >= initial_cadence:
			failures.append("%s twenty clears must advance starting level 3 to 4 and accelerate gravity" % mode)
		if "Speed 4" not in str(hud._summary_label.text):
			failures.append("%s HUD must display the current level" % mode)
		app.call("_refresh_%s_snapshot" % mode)
		if int(app._current_snapshot.get("speed_level", -1)) != 3 or not is_equal_approx(app._live_gravity_interval_seconds, initial_cadence):
			failures.append("%s native zero-clear snapshot must restore starting level and cadence" % mode)
	# Cross the provider/consumer boundary with a real native clear. The
	# unshuffled fixture starts with an I; a four-wide board clears on drop.
	app._start_configured_live_game(_setup("live_2d", "", [6, 6], "classic", 1337, 1))
	app._live_bridge = Tet4DCoreBridgeScript.new()
	app._bundle["config"]["source_files"]["config/menu/defaults.json"]["payload"]["settings"]["2d"]["lines_per_level"] = 1
	if not app._live_bridge.live_2d_configure_fixture_board(4, 6):
		failures.append("progression integration requires the four-wide native fixture")
	else:
		if app._live_bridge.has_method("live_apply_command"):
			app._live_bridge.live_apply_command(2, "hard_drop")
		else:
			app._live_bridge.live_2d_apply_command("hard_drop")
		_refresh_2d(app)
		if int(app._current_snapshot.get("lines", -1)) != 1 or int(app._current_snapshot.get("speed_level", -1)) != 2:
			failures.append("a real native line clear must advance the live level at its threshold")
		if app._live_bridge.has_method("live_reset"):
			app._live_bridge.live_reset(2)
		else:
			app._live_bridge.live_2d_reset()
		_refresh_2d(app)
		if int(app._current_snapshot.get("lines", -1)) != 0 or int(app._current_snapshot.get("speed_level", -1)) != 1:
			failures.append("native restart must reset progression")
	root.queue_free()
	await tree.process_frame


func _refresh_2d(app) -> void:
	if app.has_method("_refresh_live_snapshot"):
		app._refresh_live_snapshot("live_2d")
	else:
		app._refresh_live_2d_snapshot()


func _setup(mode: String, preset_id: String, shape: Array, piece_set_id: String, seed: int, speed: int, random_mode: String = "fixed_seed") -> Dictionary:
	return {
		"schema_version": 2,
		"contract_version": GameSetupSpecScript.BoardExtentContractScript.CONTRACT_VERSION,
		"mode": mode,
		"board_preset_id": preset_id,
		"board_shape": shape,
		"piece_set_id": piece_set_id,
		"random_mode": random_mode,
		"seed": seed,
		"initial_speed_level": speed,
		"topology_profile": GameSetupSpecScript.bounded_topology_profile(shape),
	}


func _snapshot(text: String) -> Dictionary:
	var parsed = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


func _shape(snapshot: Dictionary) -> Array:
	var result := []
	for value in snapshot.get("board_shape", []):
		result.append(int(value))
	return result
