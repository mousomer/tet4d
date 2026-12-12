extends RefCounted

class_name InGameDisplayControls

# The live DISPLAY row's locked-cell opacity control. Presets and labels live in
# config/in_game_display_controls.json; the range and step come from the
# setting's own registry spec, so this control and the Settings slider can
# never disagree about which values are legal.

const CONFIG_PATH := "res://config/in_game_display_controls.json"
const SUPPORTED_SCHEMA_VERSION := 1

var setting_id := ""
var button_label := ""
var presets: Array = []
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
	presets.clear()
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
	button_label = str(section.get("button_label", ""))
	if button_label.is_empty():
		failures.append("locked_cell_opacity.button_label is empty")
	var spec = registry.get_spec(requested_id) if registry != null and not requested_id.is_empty() else null
	if spec == null or spec.value_type() != "float":
		failures.append("setting %s is not a registered float setting" % requested_id)
		return
	setting_id = requested_id
	minimum = float(spec.data.get("min"))
	maximum = float(spec.data.get("max"))
	step = float(spec.data.get("step"))
	var previous := INF
	for entry in section.get("presets", []):
		if not entry is Dictionary or str(entry.get("label", "")).is_empty() or not (entry.get("value") is float or entry.get("value") is int):
			failures.append("each preset needs a label and a numeric value")
			continue
		var value := float(entry.get("value"))
		if value < minimum or value > maximum:
			failures.append("preset %s (%s) is outside %s..%s" % [entry.get("label"), value, minimum, maximum])
			continue
		if value >= previous:
			failures.append("presets must run from most to least opaque")
			continue
		previous = value
		presets.append({"label": str(entry.get("label")), "value": value})
	if presets.is_empty():
		failures.append("locked_cell_opacity has no usable presets")


func is_usable() -> bool:
	return not setting_id.is_empty() and step > 0.0 and maximum > minimum


# Next preset below the current value; from the least opaque it wraps back to
# the most opaque, so one button walks the whole ladder.
func next_preset_value(current: float) -> float:
	var tolerance := step * 0.5
	for preset in presets:
		if float(preset.value) < current - tolerance:
			return float(preset.value)
	return float(presets[0].value) if not presets.is_empty() else maximum


func stepped_value(current: float, direction: int) -> float:
	return clampf(snappedf(current + float(signi(direction)) * step, step), minimum, maximum)


func preset_label(value: float) -> String:
	var tolerance := step * 0.5
	for preset in presets:
		if absf(float(preset.value) - value) < tolerance:
			return str(preset.label)
	return ""


func button_text(value: float) -> String:
	return "%s: %d%%" % [button_label, roundi(value * 100.0)]
