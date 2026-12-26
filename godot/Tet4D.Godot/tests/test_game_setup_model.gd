extends RefCounted

const GameSetupSpecScript = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
const GameSetupModelScript = preload("res://scripts/ui/game_setup/game_setup_model.gd")
const GameSetupStoreScript = preload("res://scripts/ui/game_setup/game_setup_store.gd")
const Tet4DCoreBridgeScript = preload("res://scripts/native/tet4d_core_bridge.gd")


func run() -> Array:
	var failures: Array = []
	if GameSetupSpecScript.speed_levels() != range(1, 11):
		failures.append("Initial speed options must be 1 through 10")
	var probe = GameSetupModelScript.new()
	for mode in GameSetupSpecScript.modes():
		probe.set_mode(mode)
		if probe.selected_speed_level() != 1:
			failures.append("Missing speed should default to 1 in %s" % mode)
		for invalid in [0, 11, true, 1.5, null]:
			if probe.select_speed_level(invalid):
				failures.append("Invalid speed accepted in %s" % mode)
		for level in range(1, 11):
			if not probe.select_speed_level(level) or probe.selected_speed_level() != level:
				failures.append("Speed %d unavailable in %s" % [level, mode])
		if not GameSetupSpecScript.is_valid_speed(5.0):
			failures.append("Integral JSON numbers should remain valid")
	var model = GameSetupModelScript.new()
	for mode in GameSetupSpecScript.modes():
		if not model.set_mode(mode):
			failures.append("supported mode should select: %s" % mode)
		if model.selected_control_frames().get("translation_frame", "") != "relative":
			failures.append("%s must default to camera-relative translation" % mode)
		if model.selected_preset_id() != "standard":
			failures.append("%s should default to the generated standard dimensions" % mode)
		if model.selected_shape().size() != int(mode.right(2).left(1)):
			failures.append("%s should expose one active value per axis" % mode)
		if not model.is_current_valid():
			failures.append("%s canonical default should pass native admission" % mode)

	for dimension in [3, 4]:
		var mode := "live_%dd" % dimension
		model.set_mode(mode)
		var original := "native_3d" if dimension == 3 else "balanced_4d"
		if GameSetupSpecScript.default_piece_set_id(mode) != original:
			failures.append("debug catalogue must not replace default")
		if not model.select_piece_set("large_debug_%dd" % dimension) or not model.is_current_valid():
			failures.append("large debug blocks must be selectable and admitted in " + mode)
	for other in ["five_cell_4d", "standard_4d_6", "standard_4d_7", "standard_4d_5"]:
		if not model.select_piece_set(other) or not model.is_current_valid():
			failures.append("4D set must stay selectable and admitted: " + other)

	model = GameSetupModelScript.new()
	model.set_mode(GameSetupSpecScript.MODE_4D)
	if not model.select_preset("wide_w") or model.selected_shape() != [8, 16, 5, 8]:
		failures.append("4D Wide W should populate editable dimensions")
	if not model.adjust_axis(3, -1) or model.selected_shape() != [8, 16, 5, 7]:
		failures.append("axis increment/decrement should update the draft without a preset lookup")
	if not model.selected_preset_id().is_empty():
		failures.append("an edited preset shape must derive Custom/no-preset identity")
	model.select_preset("standard")
	if not model.set_axis_text(3, "1") or model.is_current_valid():
		failures.append("W=1 + balanced_4d must remain an invalid visible draft")
	elif str((model.validation_errors()[0] as Dictionary).get("code", "")) != "spawn_not_viable":
		failures.append("W=1 balanced_4d must fail via spawn viability")
	if model.last_valid_shape() != [5, 10, 4, 4]:
		failures.append("invalid drafts must not replace the last valid dimensions")
	if not model.select_piece_set("embedded_3d") or not model.is_current_valid():
		failures.append("W=1 + embedded_3d must validate through the native contract")
	if not model.select_piece_set("embedded_2d") or not model.is_current_valid():
		failures.append("W=1 + embedded_2d must validate through the native contract")
	if not model.select_piece_set("standard_4d_5") or model.is_current_valid():
		failures.append("piece-set changes must re-evaluate the same dimensional draft")
	model.select_piece_set("embedded_3d")
	model.set_axis_text(3, "1e0")
	if model.is_current_valid() or model.selected_axis_text(3) != "1e0":
		failures.append("non-integer axis text must remain visible and block launch without clamping")
	elif str((model.validation_errors()[0] as Dictionary).get("code", "")) != "invalid_field_type":
		failures.append("raw malformed axis text must route to strict native validation")
	model.set_axis_text(3, "1")
	if not model.is_current_valid():
		failures.append("valid axis text should restore the native-valid draft")
	model.reset_sizes()
	if model.selected_shape() != [5, 10, 4, 4] or model.selected_piece_set_id() != "embedded_3d":
		failures.append("Reset Sizes must leave non-size setup fields unchanged")
	model.reset_to_standard()
	if model.selected_piece_set_id() != "balanced_4d" or model.selected_shape() != [5, 10, 4, 4]:
		failures.append("Reset Setup must restore all canonical setup fields")

	model.set_mode(GameSetupSpecScript.MODE_2D)
	model.select_preset("large")
	model.set_mode(GameSetupSpecScript.MODE_4D)
	if model.selected_shape() != [5, 10, 4, 4]:
		failures.append("each mode must retain an independent draft")
	model.set_axis_text(3, "1")
	model.select_piece_set("embedded_3d")
	var canonical: Dictionary = model.canonical_session_setup()
	if canonical.get("board_preset_id", "unexpected") != "" or canonical.get("board_shape", []) != [5, 10, 4, 1]:
		failures.append("custom session setup must carry the actual shape, not a synthetic preset")
	for expected_key in ["schema_version", "contract_version", "mode", "board_preset_id", "board_shape", "piece_set_id", "random_mode", "seed", "initial_speed_level", "topology_profile"]:
		if not canonical.has(expected_key):
			failures.append("canonical setup missing %s" % expected_key)
	if not model.select_control_frame("translation_frame", "absolute") or not model.select_control_frame("rotation_frame", "absolute"):
		failures.append("3D/4D control-frame selectors should accept absolute mode")
	if model.selected_control_frames() != {"translation_frame": "absolute", "rotation_frame": "absolute"}:
		failures.append("control-frame selectors should remain independent")
	if canonical.has("translation_frame") or canonical.has("rotation_frame"):
		failures.append("control-frame preferences must not enter deterministic native setup")
	if canonical.get("topology_profile", {}).get("dimensions", []) != [5, 10, 4, 1]:
		failures.append("custom setup topology must derive from the exact editable shape")
	var bridge = Tet4DCoreBridgeScript.new()
	if not bool(bridge.live_configure_checked(4, canonical).get("ok", false)):
		failures.append("a native-valid custom W=1 Embedded 3D draft must construct a live session")
	var live_shape: Array = []
	var live_snapshot = JSON.parse_string(bridge.live_snapshot_json(4))
	if live_snapshot is Dictionary:
		for value in (live_snapshot as Dictionary).get("board_shape", []):
			live_shape.append(int(value))
	if live_shape != [5, 10, 4, 1]:
		failures.append("live custom setup must retain its exact W=1 shape")

	if int(model.selected_progression()["lines_per_level"]) != 20:
		failures.append("new progression defaults must require 20 clears")
	if not model.select_progression(false, 37):
		failures.append("custom progression preferences should validate")
	var path := "user://stage54b_game_setup_test.json"
	var store = GameSetupStoreScript.new()
	if not store.save_last_validated(model, path):
		failures.append("only the model's native-validated last-valid snapshot should persist")
	var loaded: Dictionary = store.load_last_selected(path)
	if loaded.get(GameSetupSpecScript.MODE_4D, {}).get("board_shape", []) != [5, 10, 4, 1] or loaded.get(GameSetupSpecScript.MODE_4D, {}).get("translation_frame", "") != "absolute":
		failures.append("schema 4 should persist the full custom shape and control-frame preference")
	var persisted_4d: Dictionary = loaded.get(GameSetupSpecScript.MODE_4D, {})
	var reloaded = GameSetupModelScript.new(bridge)
	reloaded.apply_last_selected(loaded)
	if reloaded.selected_progression(GameSetupSpecScript.MODE_4D) != {"auto_speedup_enabled": false, "lines_per_level": 37}:
		failures.append("progression disable/custom clears must survive a fresh model load")
	if model.select_progression(true, 0):
		failures.append("zero clears must not replace last-valid preferences")
	for ephemeral_field in ["basis", "basis_state", "local_yaw", "local_pitch", "target_focus", "zoom_multiplier", "projection", "horizontal_reflection_active", "fit_reference"]:
		if persisted_4d.has(ephemeral_field):
			failures.append("game setup persistence must exclude Live-4D presentation field %s" % ephemeral_field)
	model.set_axis_text(3, "1e0")
	store.save_last_validated(model, path)
	loaded = store.load_last_selected(path)
	if loaded.get(GameSetupSpecScript.MODE_4D, {}).get("board_shape", []) != [5, 10, 4, 1]:
		failures.append("an invalid draft must never replace the persisted last-valid setup")

	var saved_text := FileAccess.get_file_as_string(path)
	var absolute_path := ProjectSettings.globalize_path(path)
	var temporary_path := absolute_path + ".tmp"
	if DirAccess.make_dir_absolute(temporary_path) != OK:
		failures.append("could not block the setup staging file for the failed-write test")
	else:
		if store.save_last_validated(model, path) or FileAccess.get_file_as_string(path) != saved_text:
			failures.append("a failed staged save must preserve the complete existing setup")
		DirAccess.remove_absolute(temporary_path)

	var backup_path := absolute_path + ".bak"
	if DirAccess.rename_absolute(absolute_path, backup_path) != OK:
		failures.append("could not simulate interrupted replacement after backup")
	else:
		if store.load_last_selected(path) != loaded:
			failures.append("setup load must recover the last complete document from an interrupted replacement")
		if not store.save_last_validated(model, path) or store.load_last_selected(path) != loaded:
			failures.append("setup save must succeed again after interrupted replacement")
		DirAccess.remove_absolute(backup_path)

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"schema_version": 1, "last_selected": {"live_2d": "large", "live_3d": "unknown", "live_4d": "wide_w"}}))
		file.close()
	loaded = store.load_last_selected(path)
	if int(loaded[GameSetupSpecScript.MODE_2D]["lines_per_level"]) != 20:
		failures.append("legacy setup must migrate progression from config defaults")
	# Schema 1 stored preset IDs; they resolve through the current preset table.
	if loaded.get(GameSetupSpecScript.MODE_2D, {}).get("board_shape", []) != GameSetupSpecScript.preset(GameSetupSpecScript.MODE_2D, "large").get("shape", []) or loaded.get(GameSetupSpecScript.MODE_3D, {}).get("board_shape", []) != [6, 10, 6]:
		failures.append("schema 1 preset IDs must migrate to concrete shapes with safe defaults")
	if file != null:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"schema_version": 2, "last_selected": {"live_4d": {"board_preset_id": "wide_w", "piece_set_id": "embedded_3d", "random_mode": "fixed_seed", "seed": 77, "initial_speed_level": 8}}}))
		file.close()
	loaded = store.load_last_selected(path)
	if loaded[GameSetupSpecScript.MODE_4D]["random_mode"] != "fixed_seed" or loaded[GameSetupSpecScript.MODE_4D]["seed"] != 77:
		failures.append("a seed the player typed must stay fixed after migration")
	if loaded.get(GameSetupSpecScript.MODE_4D, {}).get("board_shape", []) != [8, 16, 5, 8]:
		failures.append("schema 2 preset entries must migrate to concrete shapes")
	if file != null:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"schema_version": 3, "last_selected": {"live_4d": {"board_shape": [5, 10, 4, 1], "piece_set_id": "standard_4d_5", "random_mode": "fixed_seed", "seed": 1337, "initial_speed_level": 1}}}))
		file.close()
	loaded = store.load_last_selected(path)
	if loaded[GameSetupSpecScript.MODE_4D]["random_mode"] != "true_random" or loaded[GameSetupSpecScript.MODE_2D]["random_mode"] != "true_random":
		failures.append("the untouched old fixed-seed default must migrate to a new order every game")
	if loaded.get(GameSetupSpecScript.MODE_4D, {}).get("translation_frame", "") != "relative" or loaded.get(GameSetupSpecScript.MODE_4D, {}).get("rotation_frame", "") != "relative":
		failures.append("schema 3 setup persistence must migrate control frames to relative defaults")
	if loaded[GameSetupSpecScript.MODE_4D]["piece_set_id"] != "balanced_4d":
		failures.append("the old default 4D set must migrate to the new default")
	model.apply_last_selected(store.load_last_selected(path))
	if model.selected_shape(GameSetupSpecScript.MODE_4D) != [5, 10, 4, 4] or not model.is_valid(GameSetupSpecScript.MODE_4D):
		failures.append("stale invalid persisted tuples must recover through native validation to canonical defaults")
	if file != null:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string("{malformed")
		file.close()
	if store.load_last_selected(path).get(GameSetupSpecScript.MODE_4D, {}).get("board_shape", []) != [5, 10, 4, 4]:
		failures.append("malformed persistence should recover to canonical defaults")
	var chosen = GameSetupModelScript.new(bridge)
	if chosen.selected_random_mode() != GameSetupSpecScript.RANDOM_MODE_TRUE_RANDOM:
		failures.append("a new player must get a new piece order every game")
	chosen.select_random_mode(GameSetupSpecScript.RANDOM_MODE_FIXED_SEED)
	store.save_last_validated(chosen, path)
	if store.load_last_selected(path)[GameSetupSpecScript.MODE_2D]["random_mode"] != "fixed_seed":
		failures.append("choosing the fixed seed in the current schema must stick, even with the default seed")
	for version_and_sets in [[6, "standard_4d_5", "balanced_4d"], [6, "embedded_3d", "embedded_3d"], [7, "standard_4d_5", "standard_4d_5"]]:
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"schema_version": version_and_sets[0], "last_selected": {"live_4d": {"board_shape": [5, 14, 6, 4], "piece_set_id": version_and_sets[1]}}}))
		file.close()
		var migrated: Dictionary = store.load_last_selected(path)[GameSetupSpecScript.MODE_4D]
		if migrated["piece_set_id"] != version_and_sets[2] or migrated["board_shape"] != [5, 14, 6, 4]:
			failures.append("schema %d must load %s as %s and keep the board" % version_and_sets)
	chosen.set_mode(GameSetupSpecScript.MODE_4D)
	chosen.select_piece_set("standard_4d_5")
	store.save_last_validated(chosen, path)
	if store.load_last_selected(path)[GameSetupSpecScript.MODE_4D]["piece_set_id"] != "standard_4d_5":
		failures.append("choosing the old 4D set again must stick")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return failures
