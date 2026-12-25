extends RefCounted

class_name LiveOnboardingModel

const LiveInputContractScript = preload("res://scripts/input/live_input_contract.gd")

# A step with "require_all" finishes only once every command and action it
# lists has been used (owner, Stage 56H round 2: the 3D guide must have the
# player try every relevant key); the guide names the ones still to try.
# Other steps finish on the first listed command or action.
# Bodies name actions, never keys, so a rebound key is taught correctly:
#   {key:a}      the action's display key
#   {any:a}      every key of the action: "T, W or Up"
#   {pair:a|b}   opposite actions, key for key: "A/D or Left/Right"
const MODE_STEPS := {
	"live_2d": [
		{"id": "move", "title": "Move the piece", "body": "Move with {pair:live_move_left|live_move_right}. They follow the view horizontally.", "accepted_commands": ["move_left", "move_right"]},
		{"id": "rotate", "title": "Rotate", "body": "Rotate clockwise with {any:live_rotate_cw}, and counter-clockwise with {any:live_rotate_ccw}. {key:live_rotate_cw} and {key:live_rotate_ccw} are the same XY keys as in 3D and 4D. " + LiveInputContractScript.FLAT_TURN_NOTE, "accepted_commands": ["rotate_cw", "rotate_ccw"]},
		{"id": "drop", "title": "Drop", "body": "Hold {key:live_soft_drop} for Soft Drop. {key:live_hard_drop} locks the piece immediately.", "accepted_commands": ["soft_drop", "hard_drop"]},
		{"id": "system", "title": "System controls", "body": "{key:live_pause} pauses. {key:live_reset} restarts. Esc returns to the Main Menu. Use one to finish the guide.", "accepted_commands": [], "accepted_actions": ["pause", "restart", "main_menu"]},
	],
	"live_3d": [
		{"id": "move", "title": "Move across the board", "body": "Movement uses X and Z; falling is separate. Move along X with {pair:live_3d_move_x_neg|live_3d_move_x_pos} and along Z with {pair:live_3d_move_z_neg|live_3d_move_z_pos}. Try all four directions.", "require_all": true, "accepted_commands": ["move_x_neg", "move_x_pos", "move_z_neg", "move_z_pos"]},
		{"id": "rotate", "title": "Rotate in planes", "body": "Rotate in the XY, XZ, and YZ planes, both ways: {pair:live_3d_rotate_xy_neg|live_3d_rotate_xy_pos} turn XY, {pair:live_3d_rotate_xz_neg|live_3d_rotate_xz_pos} turn XZ, {pair:live_3d_rotate_yz_neg|live_3d_rotate_yz_pos} turn YZ.", "require_all": true, "accepted_commands": ["rotate_xy_neg", "rotate_xy_pos", "rotate_xz_neg", "rotate_xz_pos", "rotate_yz_neg", "rotate_yz_pos"]},
		{"id": "drop", "title": "Drop and hold", "body": "Hold {key:live_3d_soft_drop} for Soft Drop, press {key:live_hold} to put the piece in HOLD, and {key:live_3d_hard_drop} to lock it immediately.", "require_all": true, "accepted_commands": ["soft_drop", "hold", "hard_drop"]},
		{"id": "camera", "title": "Move the view", "body": "Camera movement changes only the view, not the piece. Orbit, pan, and zoom the view once each. Double-click fits the board again; {key:reset} restores the canonical view.", "require_all": true, "accepted_commands": [], "accepted_actions": ["camera_orbit", "camera_pan", "camera_zoom"]},
		{"id": "system", "title": "System controls", "body": "{key:live_3d_pause} pauses and resumes. {key:live_3d_reset} restarts. Esc returns to the Main Menu. Use one to finish the guide.", "accepted_commands": [], "accepted_actions": ["pause", "restart", "main_menu"]},
	],
	"live_4d": [
		{"id": "same_object", "title": "Same object, rotated view", "body": "Turn the view with {pair:view_zx_neg|view_zx_pos}. The board looks different, but the falling piece stays the same.", "predicate": "basis_changed", "completion": "Same object. Exact view rotation."},
		{"id": "useful_slice", "title": "Choose a clearer slice", "body": "Slice the board another way with {pair:view_xw_neg|view_xw_pos} or {pair:view_zw_neg|view_zw_pos}. W then runs inside each board.", "predicate": "non_w_slice_used", "completion": "A different slicing direction can expose structure."},
		{"id": "find_coordinate", "title": "Find a stable coordinate", "body": "The marked cell never moves in 4D. Use {pair:live_4d_move_w_neg|live_4d_move_w_pos} to move the piece from slice to slice towards it.", "predicate": "slice_navigation_used", "target_coordinate": [2, 7, 2, 0], "accepted_commands": ["move_x_neg", "move_x_pos", "move_z_neg", "move_z_pos", "move_w_neg", "move_w_pos"], "completion": "The coordinate stayed fixed; only its displayed layer changed."},
		{"id": "match_basis", "title": "Match the target view", "body": "Turn the view until it reads View: +W · +Y · +Z / Slice: -X. {pair:view_zx_neg|view_zx_pos}, {pair:view_xw_neg|view_xw_pos} and {pair:view_zw_neg|view_zw_pos} each turn it a quarter.", "predicate": "basis_equals_target", "target_basis": [4, 2, 3, -1], "completion": "Exact basis matched."},
		{"id": "inspect_placement", "title": "Inspect a difficult placement", "body": "Turn the view once more to check where the piece will land. The piece itself does not turn, and down stays down.", "predicate": "basis_changed", "completion": "Inspection complete. The gameplay state did not rotate."},
	],
}

var _mode := ""
var _indices := {}
var _dismissed := false
var _enabled := true
var _last_basis_key := ""
var _step_entry_basis_key := ""
var _current_slice_axis := "w"
var _step_used := {}

func select_mode(mode: String) -> void:
	var selected := mode if MODE_STEPS.has(mode) else ""
	if selected != _mode:
		_step_used.clear()
	_mode = selected

func consume_command_result(command: String, status: String) -> bool:
	if _dismissed or _mode.is_empty() or status != "accepted":
		return false
	var step := current_step()
	if step.is_empty() or not step.get("accepted_commands", []).has(command):
		return false
	if str(step.get("predicate", "")) == "slice_navigation_used":
		if not command.begins_with("move_%s_" % _current_slice_axis):
			return false
	return _use(step, command)


# Shell actions (pause, restart, Main Menu, camera) are not native gameplay
# commands, so they never arrive through consume_command_result. A step that
# teaches them names them in accepted_actions; otherwise it could never finish
# and the guide would hold live play suspended indefinitely.
func consume_action(action: String) -> bool:
	if _dismissed or _mode.is_empty():
		return false
	var step := current_step()
	if step.is_empty() or not step.get("accepted_actions", []).has(action):
		return false
	return _use(step, action)


# Records one use toward the current step and advances when the step is done.
func _use(step: Dictionary, item: String) -> bool:
	if bool(step.get("require_all", false)):
		_step_used[item] = true
		if not _remaining(step).is_empty():
			return false
	_advance()
	return true


func _advance() -> void:
	_indices[_mode] = current_index() + 1
	_step_entry_basis_key = _last_basis_key
	_step_used.clear()


func _remaining(step: Dictionary) -> Array:
	var remaining: Array = []
	if not bool(step.get("require_all", false)):
		return remaining
	for item in step.get("accepted_commands", []) + step.get("accepted_actions", []):
		if not _step_used.has(item):
			remaining.append(str(item))
	return remaining


# A step's text with its key tokens replaced by the keys bound now.
static func _with_keys(body: String) -> String:
	var parts := body.split("{")
	var text := parts[0]
	for part in parts.slice(1):
		var token := part.get_slice("}", 0)
		var actions := token.get_slice(":", 1).split("|")
		var keys: Array = LiveInputContractScript.key_labels(actions[0])
		match token.get_slice(":", 0):
			"key":
				keys = [keys[0]]
			"pair":
				var opposite: Array = LiveInputContractScript.key_labels(actions[1])
				keys = range(mini(keys.size(), opposite.size())).map(func(index): return "%s/%s" % [keys[index], opposite[index]])
		text += (", ".join(keys.slice(0, -1)) + " or " if keys.size() > 1 else "") + str(keys[-1]) + part.substr(token.length() + 1)
	return text


# The key or gesture that performs a guide item, from the input contract.
func _item_label(item: String) -> String:
	var camera: Dictionary = LiveInputContractScript.camera_control_specs()
	if camera.has(item):
		return str(camera[item].get("display", item))
	var specs := LiveInputContractScript.action_specs()
	for action in ["%s_%s" % [_mode, item], "live_%s" % item]:
		if specs.has(action):
			return LiveInputContractScript.display_key(action)
	return item


func consume_basis_state(basis_snapshot: Dictionary) -> bool:
	if _dismissed or _mode != "live_4d":
		return false
	var basis_key := str(basis_snapshot.get("key", ""))
	if basis_key.is_empty():
		return false
	_current_slice_axis = str(basis_snapshot.get("slice_axis", "+W")).replace("+", "").replace("-", "").to_lower()
	if _last_basis_key.is_empty():
		_last_basis_key = basis_key
		_step_entry_basis_key = basis_key
		return false
	if basis_key == _last_basis_key:
		return false
	_last_basis_key = basis_key
	var step := current_step()
	var predicate := str(step.get("predicate", ""))
	var complete := false
	match predicate:
		"basis_changed":
			complete = basis_key != _step_entry_basis_key
		"non_w_slice_used":
			complete = str(basis_snapshot.get("slice_axis", "+W")).replace("+", "").replace("-", "") != "W"
		"basis_equals_target":
			complete = basis_snapshot.get("slots", []) == step.get("target_basis", [])
	if not complete:
		return false
	_advance()
	_step_entry_basis_key = basis_key
	return true

func dismiss() -> void:
	_dismissed = true

func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if enabled:
		_dismissed = false

func is_visible() -> bool:
	return _enabled and not _dismissed and not current_step().is_empty()

func current_index() -> int:
	return int(_indices.get(_mode, 0))

func current_step() -> Dictionary:
	var steps: Array = MODE_STEPS.get(_mode, [])
	var index := current_index()
	return steps[index] if index >= 0 and index < steps.size() else {}

func snapshot() -> Dictionary:
	var step := current_step()
	var steps: Array = MODE_STEPS.get(_mode, [])
	var remaining := _remaining(step)
	var body := _with_keys(str(step.get("body", "")))
	if not remaining.is_empty():
		body += "\nStill to try: %s." % ", ".join(remaining.map(func(item): return _item_label(str(item))))
	return {"mode": _mode, "visible": is_visible(), "enabled": _enabled, "dismissed": _dismissed, "step_index": current_index(), "step_count": steps.size(), "step_id": str(step.get("id", "")), "title": str(step.get("title", "")), "body": body, "remaining": remaining, "predicate": str(step.get("predicate", "")), "target_basis": step.get("target_basis", []).duplicate(), "target_coordinate": step.get("target_coordinate", []).duplicate(), "completion": str(step.get("completion", ""))}
