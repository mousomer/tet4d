extends RefCounted

class_name GameSetupSpec

const BoardExtentContractScript = preload("res://scripts/generated/board_extent_contract_v1.gd")
const TopologyContractDocumentScript = preload("res://scripts/native/topology_contract_document.gd")

const MODE_2D := "live_2d"
const MODE_3D := "live_3d"
const MODE_4D := "live_4d"
const STANDARD_PRESET_ID := "standard"
const SCHEMA_VERSION := 2
const DEFAULT_SEED := 1337
const MIN_SEED := 0
const MAX_SEED := 999999999
const MIN_SPEED_LEVEL := 1
const MAX_SPEED_LEVEL := 10
const RANDOM_MODE_FIXED_SEED := "fixed_seed"
const RANDOM_MODE_TRUE_RANDOM := "true_random"
# Every game deals a new order unless the player asks for a fixed seed (owner, 2026-12-25).
const DEFAULT_RANDOM_MODE := RANDOM_MODE_TRUE_RANDOM

const SPECS := {
	MODE_2D: [
		{"id": "compact", "label": "Compact", "shape": [4, 6], "description": "Tight native practice board"},
		{"id": STANDARD_PRESET_ID, "label": "Standard", "shape": [10, 20], "description": "Classic tall playfield"},
		{"id": "large", "label": "Large", "shape": [12, 24], "description": "Expanded tall playfield"},
	],
	MODE_3D: [
		{"id": "compact", "label": "Compact", "shape": [4, 8, 4], "description": "Readable compact volume"},
		{"id": STANDARD_PRESET_ID, "label": "Standard", "shape": [6, 10, 6], "description": "Accepted Godot live default"},
		{"id": "large", "label": "Large", "shape": [8, 16, 8], "description": "Expanded 3D board"},
	],
	MODE_4D: [
		{"id": "compact", "label": "Compact", "shape": [4, 8, 3, 3], "description": "Three-layer introduction"},
		{"id": STANDARD_PRESET_ID, "label": "Standard", "shape": [5, 10, 4, 4], "description": "Accepted four-layer live default"},
		{"id": "wide_w", "label": "Wide W", "shape": [8, 16, 5, 8], "description": "Eight-layer adaptive matrix"},
	],
}

const PIECE_SETS := {
	MODE_2D: [
		{"id": "classic", "label": "Classic Tetrominoes", "description": "The standard seven four-cell pieces."},
	],
	MODE_3D: [
		{"id": "native_3d", "label": "True 3D", "description": "Polycubes that can extend through the third axis."},
		{"id": "embedded_2d", "label": "Embedded 2D", "description": "Familiar flat pieces placed into 3D space."},
		{"id": "large_debug_3d", "label": "Large Debug Blocks", "description": "Board-sized slabs and mixed cuboids for testing clears and falling."},
	],
	MODE_4D: [
		{"id": "balanced_4d", "label": "Balanced 4D", "description": "Four familiar four-cell pieces and three five-cell pieces that need the fourth axis."},
		{"id": "five_cell_4d", "label": "Five-cell 4D", "description": "Harder. Seven five-cell pieces, four of which can lie flat."},
		{"id": "standard_4d_6", "label": "Six-cell 4D", "description": "Expert. Seven six-cell pieces that all need the fourth axis. Best on the Standard board or larger."},
		{"id": "standard_4d_7", "label": "Seven-cell 4D", "description": "Extreme. Seven seven-cell pieces that fill the board fast. Clearing even one layer is rare."},
		{"id": "standard_4d_5", "label": "True 4D (5-cell)", "description": "Five-cell pieces that can extend through the fourth axis."},
		{"id": "embedded_3d", "label": "Embedded 3D", "description": "Three-dimensional pieces placed into 4D space."},
		{"id": "embedded_2d", "label": "Embedded 2D", "description": "Familiar flat pieces placed into 4D space."},
		{"id": "large_debug_4d", "label": "Large Debug Blocks", "description": "Full hyperlayer slabs and mixed blocks across W for testing clears and falling."},
	],
}

const RANDOM_MODES := [
	{"id": RANDOM_MODE_FIXED_SEED, "label": "Fixed Seed", "description": "The same seed always deals the same piece order."},
	{"id": RANDOM_MODE_TRUE_RANDOM, "label": "True Random", "description": "Every game deals a new piece order."},
]


static func modes() -> Array:
	return [MODE_2D, MODE_3D, MODE_4D]


static func presets_for_mode(mode: String) -> Array:
	var result: Array = []
	for candidate in SPECS.get(mode, []):
		result.append(preset(mode, str((candidate as Dictionary).get("id", ""))))
	return result


static func preset(mode: String, preset_id: String) -> Dictionary:
	for candidate in SPECS.get(mode, []):
		if str(candidate.get("id", "")) == preset_id:
			var result := (candidate as Dictionary).duplicate(true)
			if preset_id == STANDARD_PRESET_ID:
				result["shape"] = canonical_default_shape(mode)
			return result
	return {}


static func canonical_default_shape(mode: String) -> Array:
	return BoardExtentContractScript.canonical_default_shape(mode)


static func board_axis_ranges(mode: String) -> Array:
	return BoardExtentContractScript.axis_ranges(mode)


static func bounded_topology_profile(shape: Array) -> Dictionary:
	return {
		"contract_version": TopologyContractDocumentScript.SCHEMA_VERSION,
		"rank": shape.size(),
		"dimensions": shape.duplicate(),
		"seams": [],
	}


static func is_supported(mode: String, preset_id: String) -> bool:
	return not preset(mode, preset_id).is_empty()

static func preset_id_for_shape(mode: String, shape: Array) -> String:
	for candidate in presets_for_mode(mode):
		if (candidate.get("shape", []) as Array) == shape:
			return str(candidate.get("id", ""))
	return ""


static func piece_sets_for_mode(mode: String, _preset_id: String = STANDARD_PRESET_ID) -> Array:
	return (PIECE_SETS.get(mode, []) as Array).duplicate(true)


static func piece_set(mode: String, piece_set_id: String) -> Dictionary:
	for candidate in PIECE_SETS.get(mode, []):
		if str(candidate.get("id", "")) == piece_set_id:
			return (candidate as Dictionary).duplicate(true)
	return {}


static func default_piece_set_id(mode: String) -> String:
	var options: Array = PIECE_SETS.get(mode, [])
	return str(options[0].get("id", "")) if not options.is_empty() else ""


static func is_piece_set_supported(mode: String, preset_id: String, piece_set_id: String) -> bool:
	for candidate in piece_sets_for_mode(mode, preset_id):
		if str(candidate.get("id", "")) == piece_set_id:
			return true
	return false


static func random_modes() -> Array:
	return RANDOM_MODES.duplicate(true)


static func is_random_mode_supported(random_mode: String) -> bool:
	return random_mode == RANDOM_MODE_FIXED_SEED or random_mode == RANDOM_MODE_TRUE_RANDOM


static func is_valid_seed(value) -> bool:
	if typeof(value) == TYPE_FLOAT and (not is_finite(float(value)) or floor(float(value)) != float(value)):
		return false
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and int(value) >= MIN_SEED and int(value) <= MAX_SEED


static func is_valid_speed(value) -> bool:
	if typeof(value) == TYPE_FLOAT and (not is_finite(float(value)) or floor(float(value)) != float(value)):
		return false
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and int(value) >= MIN_SPEED_LEVEL and int(value) <= MAX_SPEED_LEVEL


static func speed_levels() -> Array:
	var result := []
	for value in range(MIN_SPEED_LEVEL, MAX_SPEED_LEVEL + 1):
		result.append(value)
	return result


static func piece_set_label(mode: String, piece_set_id: String) -> String:
	var resolved_id := piece_set_id if not piece_set_id.is_empty() else default_piece_set_id(mode)
	var spec := piece_set(mode, resolved_id)
	return str(spec.get("label", resolved_id))


static func mode_label(mode: String) -> String:
	match mode:
		MODE_2D:
			return "Play 2D"
		MODE_3D:
			return "Play 3D"
		MODE_4D:
			return "Play 4D"
		_:
			return "Play"


static func format_shape(shape: Array) -> String:
	var parts: Array = []
	for value in shape:
		parts.append(str(int(value)))
	return " × ".join(parts)


static var _progression_bundle: Dictionary = {}


static func progression_defaults(mode: String) -> Dictionary:
	if _progression_bundle.is_empty():
		_progression_bundle = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tet4d_bundle/config/tet4d_config_bundle.json"))
	var bundle := _progression_bundle
	return (bundle["source_files"]["config/menu/defaults.json"]["payload"]["settings"][mode.trim_prefix("live_")] as Dictionary).duplicate(true)


static func is_valid_clears(value) -> bool:
	var limits := progression_limits()
	return typeof(value) == TYPE_INT and int(value) >= int(limits[0]) and int(value) <= int(limits[1])


static func progression_limits() -> Array:
	# Bundle export validates both the range and each dimension's defaults.
	progression_defaults(MODE_2D)
	var payload: Dictionary = _progression_bundle["source_files"]["config/menu/defaults.json"]["payload"]
	var limits: Dictionary = payload["progression_limits"]["lines_per_level"]
	return [int(limits["min"]), int(limits["max"])]
