extends RefCounted

class_name InGameDisplayControls

# Which setting the in-game locked-cell controls (the VIEW panel's first row and
# the 7/8 keys) change, from config/in_game_display_controls.json. The range and
# step come from the setting's own registry spec, so these controls and the
# Settings slider can never disagree about which values are legal.

const CONFIG_PATH := "res://config/in_game_display_controls.json"
const SUPPORTED_SCHEMA_VERSION := 1

var setting_id := ""
var minimum := 0.0
var maximum := 0.0
var step := 0.0
var failures: Array = []


static func load_for(registry, path: String = CONFIG_PATH) -> InGameDisplayControls:
	var controls := InGameDisplayControls.new()
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw) if not raw.is_empty() else null
	controls.configure(parsed if parsed is Dictionary else {}, registry)
	for failure in controls.failures:
		push_error("In-game display controls: %s" % failure)
	return controls


func configure(data: Dictionary, registry) -> void:
	failures.clear()
	setting_id = ""
	minimum = 0.0
	maximum = 0.0
	step = 0.0
	if int(data.get("schema_version", -1)) != SUPPORTED_SCHEMA_VERSION:
		failures.append("unsupported schema_version in %s" % CONFIG_PATH)
	var section = data.get("locked_cell_opacity", {})
	if not section is Dictionary:
		failures.append("locked_cell_opacity must be an object")
		section = {}
	var requested_id := str(section.get("setting_id", ""))
	var spec = registry.get_spec(requested_id) if registry != null and not requested_id.is_empty() else null
	if spec == null or spec.value_type() != "float":
		failures.append("setting %s is not a registered float setting" % requested_id)
		return
	setting_id = requested_id
	minimum = float(spec.data.get("min"))
	maximum = float(spec.data.get("max"))
	step = float(spec.data.get("step"))


func is_usable() -> bool:
	return not setting_id.is_empty() and step > 0.0 and maximum > minimum


func stepped_value(current: float, direction: int) -> float:
	return clampf(snappedf(current + float(signi(direction)) * step, step), minimum, maximum)
