extends SceneTree

# AV0 executable contract fixtures, not a production point mapper or receipt API.
const Bridge = preload("res://scripts/native/tet4d_core_bridge.gd")
const Spec = preload("res://scripts/ui/game_setup/game_setup_spec.gd")
# The reviewed recording was made with these sets, whatever the default is now.
const RECORDED_PIECE_SETS := {2: "classic", 3: "native_3d", 4: "standard_4d_5"}
const Basis4D = preload("res://scripts/presentation/slice_basis_4d.gd")
var _failures: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var geometry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/geometry.json"))
	for case in geometry.cases:
		var shape: Array = case.get("shape", geometry.shape)
		var anchors: Array = case.get("anchors", geometry.anchors)
		var result := _project_fixture(case.point, case.basis, shape, anchors, geometry.single_slice_step)
		_check(bool(result.get("ok", false)) and result.get("visible", []) == case.visible and is_equal_approx(float(result.get("layer", -1)), float(case.layer)) and result.get("anchor", Vector3.INF).is_equal_approx(_vec(case.anchor)), "candidate geometry " + str(case.id))
	for case in geometry.invalid_cases:
		_check(not bool(_project_fixture(case.point, case.basis, geometry.shape, geometry.anchors, geometry.single_slice_step).get("ok", false)), "invalid point " + str(case.id))
	_check(not bool(_project_fixture([0.0, 0.0, 0.0, NAN], [1, 2, 3, 4], geometry.shape, geometry.anchors, geometry.single_slice_step).get("ok", false)), "NaN point rejected")
	_check(not bool(_project_fixture([0.0, 0.0, 0.0, INF], [1, 2, 3, 4], geometry.shape, geometry.anchors, geometry.single_slice_step).get("ok", false)), "infinite point rejected")
	# Prove current strict cell mapper rejects fractional input; candidate helper
	# does not relax or replace this production path.
	var basis = Basis4D.new()
	_check(not bool(basis.presentation_coordinate(geometry.strict_rejected_point, geometry.shape).get("ok", false)), "production strict mapper must stay strict")
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/lifecycle.json"))
	var bridge = Bridge.new()
	var observations: Array = []
	for dimension_value in config.dimensions:
		var dimension := int(dimension_value)
		var mode := "live_%dd" % dimension
		var setup := _setup(dimension, config)
		_check(bool(bridge.live_configure_checked(dimension, setup).get("ok", false)), mode + " configure")
		for command_value in config.commands:
			var command := str(command_value)
			if dimension > 2:
				command = str(config.nd_aliases.get(command, command))
			observations.append(_observe(bridge, dimension, command, int(config.snapshot_reads)))
		# Reach terminal through native commands, never inject a fake game-over snapshot.
		var attempt := 0
		while not bool(_snapshot(bridge, dimension).get("game_over", false)) and attempt < int(config.terminal_attempt_limit):
			observations.append(_observe(bridge, dimension, config.terminal_command, int(config.snapshot_reads)))
			attempt += 1
		_check(bool(_snapshot(bridge, dimension).get("game_over", false)), mode + " native terminal reached")
		for command in config.post_terminal_commands:
			observations.append(_observe(bridge, dimension, command, int(config.snapshot_reads)))
		var before: String = bridge.live_state_hash(dimension)
		var malformed: Dictionary = setup.duplicate(true)
		malformed["unexpected_av0_field"] = true
		_check(not bool(bridge.live_configure_checked(dimension, malformed).get("ok", false)), "invalid configure rejected")
		_check(bridge.live_state_hash(dimension) == before, "failed configure preserves native state")
		bridge.live_reset(dimension)
		var reset_hash: String = bridge.live_state_hash(dimension)
		_check(bool(bridge.live_configure_checked(dimension, setup).get("ok", false)), "same seed configure")
		_check(bridge.live_state_hash(dimension) == reset_hash, "same seed reset identity")
		# Direct tick and routed tick must be equivalent on identical fresh sessions.
		bridge.live_tick(dimension)
		var direct_hash: String = bridge.live_state_hash(dimension)
		bridge.live_reset(dimension)
		bridge.live_apply_command(dimension, "tick")
		_check(bridge.live_state_hash(dimension) == direct_hash, "direct/routed tick identity")
	var expected_path := "res://tests/fixtures/av0/native_lifecycle_expected.json"
	if FileAccess.file_exists(expected_path):
		var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(expected_path))
		_check(expected.observations.size() == observations.size(), "native compatibility observation count")
		for index in mini(expected.observations.size(), observations.size()):
			var wanted: Dictionary = expected.observations[index]
			var actual: Dictionary = observations[index]
			_check(actual.dimension == wanted.dimension and actual.command == wanted.command, "native compatibility command order")
			for field in wanted.after:
				_check(actual.after.get(field) == wanted.after[field], "native compatibility " + str(index) + " " + field)
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify({"geometry_cases": geometry.cases.size(), "observations": observations, "failures": _failures}, "\t") + "\n")
	for failure in _failures:
		push_error(failure)
	print("AV0 contract probe: ", geometry.cases.size(), " geometry cases, ", observations.size(), " native transitions, failures=", _failures.size())
	quit(0 if _failures.is_empty() else 1)

func _observe(bridge, dimension: int, command: String, reads: int) -> Dictionary:
	var before := _snapshot(bridge, dimension)
	var result: String = bridge.live_apply_command(dimension, command)
	var after := _snapshot(bridge, dimension)
	var state_hash: String = bridge.live_state_hash(dimension)
	for index in reads:
		_check(_snapshot(bridge, dimension) == after and bridge.live_state_hash(dimension) == state_hash, "snapshot reads are observational")
	return {"dimension": dimension, "command": command, "result": result, "before": before, "after": after, "hash": state_hash}

func _setup(dimension: int, config: Dictionary) -> Dictionary:
	var shape: Array = []
	for extent in config.shapes[str(dimension)]:
		shape.append(int(extent))
	return {"schema_version": Spec.SCHEMA_VERSION, "contract_version": 1, "mode": "live_%dd" % dimension,
		"board_preset_id": "custom", "board_shape": shape, "piece_set_id": RECORDED_PIECE_SETS[dimension],
		"random_mode": "fixed_seed", "seed": int(config.seed), "initial_speed_level": int(config.initial_speed_level),
		"topology_profile": Spec.bounded_topology_profile(shape)}

func _snapshot(bridge, dimension: int) -> Dictionary:
	var parsed = JSON.parse_string(bridge.live_snapshot_json(dimension))
	_check(parsed is Dictionary, "native snapshot parse")
	return parsed if parsed is Dictionary else {}

func _anchor(layer: float, anchors: Array, single_step: Array) -> Vector3:
	if anchors.size() == 1:
		return _vec(anchors[0]) + _vec(single_step) * layer
	var left := clampi(floori(layer), 0, anchors.size() - 2)
	return _vec(anchors[left]).lerp(_vec(anchors[left + 1]), layer - float(left))

func _vec(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)

func _project_fixture(point: Array, basis: Array, shape: Array, anchors: Array, single_step: Array) -> Dictionary:
	if point.size() != shape.size() or point.size() != basis.size() or basis.size() != 4 or anchors.is_empty():
		return {"ok": false}
	var used: Array = []
	var visible: Array = []
	var layer := 0.0
	for slot in range(basis.size()):
		var signed_axis := int(basis[slot])
		var axis := absi(signed_axis) - 1
		if axis < 0 or axis >= shape.size() or used.has(axis):
			return {"ok": false}
		used.append(axis)
		if not (point[axis] is int or point[axis] is float) or not is_finite(float(point[axis])):
			return {"ok": false}
		var value := float(point[axis])
		if signed_axis < 0:
			value = float(shape[axis]) - 1.0 - value
		if slot < 3:
			visible.append(value)
		else:
			layer = value
	return {"ok": true, "visible": visible, "layer": layer, "anchor": _anchor(layer, anchors, single_step)}
