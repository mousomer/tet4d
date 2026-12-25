extends RefCounted

# Decides when the next gravity tick is due for a piece resting on the stack or
# floor. The native tick still decides what happens (fall or lock), so rules,
# replay and state hashes do not depend on this. A piece that lands, or is moved
# or turned while resting, has at least `seconds` before the tick that locks it.
# Moves and turns can earn that time only `max_extensions` times per piece, so
# a piece cannot be kept alive forever. Values live in config/live_timing.json.

const CONFIG_PATH := "res://config/live_timing.json"
const SUPPORTED_SCHEMA_VERSION := 1

var seconds := 0.0
var max_extensions := 0
var failures: Array = []
var _extensions := 0


# Avoids this script's global class name: launching with --path does not refresh
# Godot's class cache, so a checkout that was only pulled would not know it yet.
static func load_config(path: String = CONFIG_PATH) -> RefCounted:
	var delay = new()
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw) if not raw.is_empty() else null
	delay.configure(parsed if parsed is Dictionary else {})
	for failure in delay.failures:
		push_error("Lock delay: %s" % failure)
	return delay


# An invalid value turns the delay off rather than guessing one.
func configure(data: Dictionary) -> void:
	failures.clear()
	seconds = 0.0
	max_extensions = 0
	_extensions = 0
	if int(data.get("schema_version", -1)) != SUPPORTED_SCHEMA_VERSION:
		failures.append("unsupported schema_version in %s" % CONFIG_PATH)
		return
	var section = data.get("lock_delay", {})
	var wanted_seconds = section.get("seconds") if section is Dictionary else null
	var wanted_extensions = section.get("max_extensions_per_piece") if section is Dictionary else null
	if not (wanted_seconds is float or wanted_seconds is int) or not is_finite(float(wanted_seconds)) or float(wanted_seconds) < 0.0:
		failures.append("lock_delay.seconds must be a number of at least 0")
	if not (wanted_extensions is float or wanted_extensions is int) or float(wanted_extensions) < 0.0 or float(wanted_extensions) != floorf(float(wanted_extensions)):
		failures.append("lock_delay.max_extensions_per_piece must be a whole number of at least 0")
	if failures.is_empty():
		seconds = float(wanted_seconds)
		max_extensions = int(wanted_extensions)


func start_piece() -> void:
	_extensions = 0


# The gravity time already elapsed after an accepted command. A negative value
# means the next tick is further away than one gravity interval.
func elapsed_after(command: String, grounded: bool, elapsed: float, interval: float) -> float:
	if not grounded:
		return maxf(elapsed, 0.0)
	# Landing costs nothing: each landing is lower than the last one.
	if command not in ["tick", "soft_drop"]:
		if _extensions >= max_extensions:
			return elapsed
		_extensions += 1
	return minf(elapsed, interval - seconds)
