extends RefCounted

# A Settings slider sends a presentation profile on every tick. Restyling the
# whole shell for each one stalled sliders for ~0.7 s per step, so a profile
# that leaves theme, UI scale and contrast alone must not restyle, and one that
# changes any of them still must.

const ShellControlStyleApplierScript = preload("res://scripts/ui/style/shell_control_style_applier.gd")
const ReplayVisualsScript = preload("res://scripts/ui/replay_visuals.gd")


class CountingApplier extends "res://scripts/ui/style/shell_control_style_applier.gd":
	var shell: Control
	var shell_restyles := 0

	func apply_to_tree(root: Control, style_manager) -> void:
		if root == shell:
			shell_restyles += 1
		super(root, style_manager)


var _failures: Array = []


func run() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	var root = load("res://scenes/game_bootstrap.tscn").instantiate()
	tree.root.add_child(root)
	await tree.process_frame
	await tree.process_frame
	var app = root.get_node("App")
	var hud = root.get_node("ReplayHud")
	app.set_process(false)
	var applier := CountingApplier.new()
	applier.shell = hud
	hud._style_applier = applier
	var base = hud.presentation_profile()
	# The first profile through this path always restyles in full.
	hud.apply_presentation_profile(base)
	var theme_name := str(base.value("theme.name"))
	var other_theme := ReplayVisualsScript.DISPLAY_MODE_DIAGNOSTIC if theme_name != ReplayVisualsScript.DISPLAY_MODE_DIAGNOSTIC else ReplayVisualsScript.DISPLAY_MODE_LUMINOUS

	applier.shell_restyles = 0
	for value in [0.2, 0.5, 0.8]:
		hud.apply_presentation_profile(base.with_overrides({"audio.sfx_volume": value, "settled_cells.opacity": 0.4 + value / 2.0}))
	_check(applier.shell_restyles == 0, "slider-only profile changes must not restyle the shell, got %d restyles" % applier.shell_restyles)

	applier.shell_restyles = 0
	hud.apply_presentation_profile(base.with_overrides({"theme.name": other_theme}))
	_check(applier.shell_restyles > 0, "a theme change must restyle the shell")
	_check(hud._current_display_mode == other_theme, "a theme change must reach the HUD, got %s" % hud._current_display_mode)

	applier.shell_restyles = 0
	hud.apply_presentation_profile(base.with_overrides({"theme.name": other_theme, "display.ui_scale": "extra_large"}))
	_check(applier.shell_restyles > 0, "a UI scale change must restyle the shell")
	_check(is_equal_approx(hud._ui_scale_factor, ShellPresentationPreferences.ui_scale_factor("extra_large")), "a UI scale change must reach the HUD")

	applier.shell_restyles = 0
	hud.apply_presentation_profile(base.with_overrides({"theme.name": other_theme, "display.ui_scale": "extra_large", "accessibility.high_contrast": not bool(base.value("accessibility.high_contrast"))}))
	_check(applier.shell_restyles > 0, "a contrast change must restyle the shell")

	# A theme set outside the profile path must not let a later profile skip
	# restoring the profile's own theme.
	hud.apply_presentation_profile(base)
	hud.set_display_mode(other_theme)
	applier.shell_restyles = 0
	hud.apply_presentation_profile(base)
	_check(hud._current_display_mode == theme_name, "a profile must restore its theme after an outside change, got %s" % hud._current_display_mode)
	_check(applier.shell_restyles > 0, "restoring the profile theme must restyle the shell")

	root.queue_free()
	await tree.process_frame
	return _failures


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
