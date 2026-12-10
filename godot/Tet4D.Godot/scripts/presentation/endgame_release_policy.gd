extends RefCounted


# Config owns every numerical override; the setting only chooses a named policy.
static func select(base: Dictionary, modes: Dictionary, mode: String) -> Dictionary:
	if base.is_empty() or not modes.has(mode) or not modes[mode] is Dictionary:
		return {}
	var result := base.duplicate(true)
	result.merge(modes[mode], true)
	return result
