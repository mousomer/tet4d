extends RefCounted

const ShellStyleManagerScript = preload("res://scripts/ui/style/shell_style_manager.gd")
const ShellStyleRolesScript = preload("res://scripts/ui/style/shell_style_roles.gd")


func run() -> Array:
	var failures: Array = []
	var manager = ShellStyleManagerScript.new()
	failures.append_array(manager.validate_all())
	_assert_equal(failures, manager.available_theme_ids(), ["diagnostic", "luminous"], "theme ids")
	for theme_id in manager.available_theme_ids():
		var palette = manager.palette(theme_id)
		if palette == null:
			failures.append("%s palette missing" % theme_id)
			continue
		for role in ShellStyleRolesScript.required_color_roles():
			if not palette.has_role(role):
				failures.append("%s missing role %s" % [theme_id, role])
			var color: Color = palette.get_color(role)
			if color.a <= 0.0:
				failures.append("%s role %s should parse to a visible Color" % [theme_id, role])
	var diagnostic = manager.palette("diagnostic")
	var luminous = manager.palette("luminous")
	if diagnostic != null and luminous != null:
		if luminous.get_color(ShellStyleRolesScript.ACCENT_PRIMARY) == diagnostic.get_color(ShellStyleRolesScript.ACCENT_PRIMARY):
			failures.append("luminous accent.primary should differ from diagnostic")
		if luminous.get_color(ShellStyleRolesScript.BACKGROUND_PRIMARY) == diagnostic.get_color(ShellStyleRolesScript.BACKGROUND_PRIMARY):
			failures.append("luminous should not be identical to diagnostic")
		if luminous.get_color(ShellStyleRolesScript.CONTROL_SELECTED) == luminous.get_color(ShellStyleRolesScript.CONTROL_DISABLED):
			failures.append("luminous selected and disabled states should remain visually distinct")
	return failures


func _assert_equal(failures: Array, actual, expected, label: String) -> void:
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [label, expected, actual])
