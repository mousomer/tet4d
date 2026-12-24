extends RefCounted

# Owner-accepted layouts (2026-10-25), locked against drift:
# - Main Menu: one list of options in the original order and grouping, with
#   Play 2D/3D/4D always selectable; it keeps its font sizes and scales as a
#   whole to fit the window rather than reflowing into columns. The Game adds
#   Player profiles and, owner-approved 2026-12-24, a sign-in entry after it.
# - Both products share the Game A/B layouts and camera constraints.
# - Stable cockpit, owner-approved 2026-12-20 (VIEW design D, variant A): in
#   the default layout, opening or closing VIEW never moves or rescales NEXT,
#   HOLD, the stats strip, the View header or the board, and the side column
#   never scrolls sideways.
# A change to any of these is a product decision, not a layout fix.

const DirectionProbe = preload("res://tests/support/legend_direction_probe.gd")
const Tokens = preload("res://scripts/ui/style/shell_design_tokens.gd")
const SIZES := [Vector2i(1440, 900), Vector2i(1280, 720)]
const SMALL_4D := Vector2i(700, 480)
# The Concept B rail sits at its minimum width here, and the unscaled 4D legend
# is wider than that minimum.
const RAIL_FLOOR := Vector2i(1024, 768)
# Owner decision 2026-12-01: the closed View header joins the Concept B 4D
# rail, which may scale to fit it. Every other layout keeps the full scale.
const FULL_SCALE := 0.99
const CONCEPT_B_4D_RAIL_SCALE := 0.93
const GAME_ONLY_CARDS := ["CommandCard__Player_profiles", "CommandCard__Sign_in___Create_account"]
const DESIGNER_ONLY_CARDS := ["CommandCard__Design_Laboratory"]
const MENU_ORDER := [
	"CommandCard__Play",
	"CommandCard__Play_2D",
	"CommandCard__Play_3D",
	"CommandCard__Play_4D",
	"CommandCard__Change_Setup",
	"CommandCard__Design_Laboratory",
	"CommandCard__Explorer",
	"CommandCard__How_to_Play",
	"CommandCard__About_Tet4D",
	"CommandCard__Player_profiles",
	"CommandCard__Sign_in___Create_account",
	"CommandCard__Settings",
	"CommandCard__Advanced___Diagnostics",
	"CommandCard__Quit",
]


func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var original_size := tree.root.size
	var original_scale := tree.root.content_scale_size
	var original_minimum := tree.root.min_size
	var instance := (load("res://scenes/designer_bootstrap.tscn") as PackedScene).instantiate() as Control
	tree.root.add_child(instance)
	await _frames(tree, 10)
	var hud = instance.get_node("ReplayHud")
	var app = instance.get_node("App")
	app.set_process(false)
	var settings_directory := DirAccess.create_temp("tet4d-locked-layouts")
	hud._settings_store._storage_path = settings_directory.get_current_dir().path_join("settings.json")
	hud._set_onboarding_visible(false)
	hud._apply_ui_scale("standard")
	tree.root.min_size = Vector2i.ZERO
	for size in SIZES:
		tree.root.size = size
		tree.root.content_scale_size = size
		await _frames(tree, 10)
		failures.append_array(await _check_menu(tree, hud, size, GAME_ONLY_CARDS))
	instance.queue_free()
	await tree.process_frame
	var geometry := {}
	failures.append_array(await _check_p3_game(tree, "game", geometry))
	failures.append_array(await _check_p3_game(tree, "designer", geometry))
	tree.root.size = original_size
	tree.root.content_scale_size = original_scale
	tree.root.min_size = original_minimum
	return failures


# Run every placement assertion on both products, then compare actual geometry.
func _check_p3_game(tree: SceneTree, product: String, geometry: Dictionary) -> Array:
	var failures: Array = []
	var instance := (load("res://scenes/%s_bootstrap.tscn" % product) as PackedScene).instantiate()
	var app = instance.get_node("App")
	var hud = instance.get_node("ReplayHud")
	var settings_directory := DirAccess.create_temp("tet4d-p3-layouts")
	app._launch_view_path = settings_directory.get_current_dir().path_join("launch.cfg")
	tree.root.add_child(instance)
	await _frames(tree, 10)
	app.set_process(false)
	hud._settings_store._storage_path = settings_directory.get_current_dir().path_join("settings.json")
	hud._set_onboarding_visible(false)
	hud._apply_ui_scale("standard")
	if product == "game":
		for size in SIZES:
			tree.root.size = size
			tree.root.content_scale_size = size
			await _frames(tree, 10)
			failures.append_array(await _check_menu(tree, hud, size, DESIGNER_ONLY_CARDS))
	var nav_tops := {}
	for size in SIZES + [RAIL_FLOOR, SMALL_4D]:
		tree.root.size = size
		tree.root.content_scale_size = size
		for layout in ["concept_a", "concept_b"]:
			hud._settings_screen_panel._on_control_value_changed("display.cockpit_layout", layout)
			for mode in ["live_2d", "live_3d", "live_4d"]:
				app._start_configured_live_game(hud.configured_live_setup(mode))
				await _frames(tree, 10)
				await _settle_cockpit(tree, hud._live_cockpit)
				var name := "%s %s at %s" % [layout, mode, size]
				# A fit that never settles redraws the helpers and the board every
				# frame; the player sees it as flicker.
				var settled_legend: Rect2 = hud._live_cockpit.control_deck.get_global_rect()
				var settled_board: Rect2 = hud._game_area.get_global_rect()
				await _frames(tree, 3)
				if not hud._live_cockpit.fit_settled() or hud._live_cockpit.control_deck.get_global_rect() != settled_legend or hud._game_area.get_global_rect() != settled_board:
					failures.append("%s must settle its helpers and board instead of oscillating (scale %.2f)" % [name, hud._live_cockpit.deck_fit.fit_scale])
				var board: Rect2 = hud._game_area.get_global_rect()
				var header: Rect2 = hud._cockpit_nav.get_global_rect()
				var footer: Rect2 = hud._cockpit_footer.get_global_rect()
				var legend: Rect2 = hud._live_cockpit.control_deck.get_global_rect()
				var camera: Camera3D = app._camera_rig.get_node("Camera3D")
				var observed := [board, header, footer, legend, hud.board_viewport_size(),
					hud._next_piece_panel.get_global_rect(), hud._hold_piece_panel.get_global_rect(),
					camera.projection, camera.size, camera.global_transform]
				if product == "game":
					geometry[name] = observed
				elif observed != geometry[name]:
					failures.append("%s cockpit or camera differs between Game and Designer: %s vs %s" % [name, observed, geometry[name]])
				var viewport: Rect2 = hud.get_viewport_rect().grow(1.0)
				if not (viewport.encloses(board) and viewport.encloses(header) and viewport.encloses(footer) and viewport.encloses(legend)):
					failures.append("%s must keep the board, navigation, controls and status inside the window" % name)
				if header.end.y > board.position.y + 1.0 or footer.position.y < board.end.y - 1.0:
					failures.append("%s must keep navigation above the board and status below it" % name)
				var header_stats: bool = layout == "concept_b"
				if (hud._cockpit_stats.get_parent() == hud._live_cockpit.header_slot) != header_stats:
					failures.append("%s must keep stats in its chosen location" % name)
				if hud._cockpit_mode_title.is_visible_in_tree() != header_stats or (header_stats and not hud._cockpit_mode_title.text.begins_with("%sD" % mode[5])):
					failures.append("%s must title header stats with the mode, and only there" % name)
				if hud._cockpit_stat_dividers.size() != 2 or not hud._cockpit_stat_dividers.all(func(divider: ColorRect) -> bool: return divider.is_visible_in_tree() and hud._cockpit_stats.is_ancestor_of(divider)):
					failures.append("%s must divide the three stats" % name)
				if not hud._hold_piece_panel._thumbnail._show_empty_slot:
					failures.append("%s must keep the empty HOLD slot visible" % name)
				if header_stats:
					if legend.position.x < board.end.x - 1.0:
						failures.append("%s must keep controls beside the board" % name)
				elif legend.position.y < board.end.y - 1.0:
					failures.append("%s must keep controls below the board" % name)
				if not header_stats and size in SIZES:
					failures.append_array(await _check_view_toggle_is_stable(tree, hud, name))
				if size == SIZES[0]:
					# Outline floors at the reference window, excluding camera-fit padding.
					var minimums := {"live_2d": 0.65, "live_3d": 0.61, "live_4d": 0.42} if header_stats else {"live_2d": 0.70, "live_3d": 0.66, "live_4d": 0.44}
					var outline_height := DirectionProbe.projected_content_height(app, false)
					if outline_height < float(size.y) * float(minimums[mode]):
						failures.append("%s projected well outline is too short: %.1f px" % [name, outline_height])
					var deck: ScrollContainer = hud._live_cockpit.deck_scroll
					var scale_floor := CONCEPT_B_4D_RAIL_SCALE if header_stats and mode == "live_4d" else FULL_SCALE
					if deck.get_v_scroll_bar().visible or deck.get_h_scroll_bar().visible or hud._live_cockpit.deck_fit.fit_scale < scale_floor:
						failures.append("%s must show the complete legend at scale %.2f or more, got %.3f" % [name, scale_floor, hud._live_cockpit.deck_fit.fit_scale])
					if mode != "live_2d" and not hud._live_view_control_strip._toggle.is_visible_in_tree():
						failures.append("%s must show the View toggle in its view panel" % name)
					if header_stats and mode != "live_2d":
						for caption: Label in [hud._next_piece_panel._status_label, hud._hold_piece_panel._status_label]:
							var font := caption.get_theme_font("font")
							var required_width := font.get_string_size(caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, caption.get_theme_font_size("font_size")).x
							if caption.size.x + 1.0 < required_width:
								failures.append("%s clips the preview caption %s" % [name, caption.text])
					if not header_stats:
						var controls: HFlowContainer = hud._piece_control_strip._groups_box
						if controls.get_line_count() != 1:
							failures.append("%s must keep the controls on one row" % name)
				# Switching dimension must not move the shell.
				var nav_key := "%s %s" % [layout, size]
				var nav_top: float = hud._cockpit_nav.get_global_rect().position.y
				if not nav_tops.has(nav_key):
					nav_tops[nav_key] = nav_top
				elif not is_equal_approx(nav_tops[nav_key], nav_top):
					failures.append("%s moves the navigation bar: %.1f, was %.1f" % [name, nav_top, nav_tops[nav_key]])
				# Muted captions are not dimmed a second time by the Play brightness tiers.
				for caption: Label in [hud._next_piece_panel._status_label, hud._hold_piece_panel._status_label]:
					var drawn := 1.0
					var node: Node = caption
					while node != null and node != hud:
						drawn *= (node as CanvasItem).modulate.r
						node = node.get_parent()
					if not is_equal_approx(drawn, 1.0):
						failures.append("%s dims the preview caption %s to %.2f" % [name, caption.text, drawn])
				# The fitted well keeps clear of the frame's lower edge.
				if mode != "live_4d":
					var lowest := -INF
					for box in app._renderer.current_content_boxes(false):
						var low: Vector3 = box["min"]
						var high: Vector3 = box["max"]
						for x in [low.x, high.x]:
							for y in [low.y, high.y]:
								for z in [low.z, high.z]:
									lowest = maxf(lowest, app._camera_rig.project_world_point(Vector3(x, y, z)).y)
					# Projection is in render pixels and the allocation in logical
					# points; they differ on a high-density display.
					var logical_height: float = hud.board_viewport_size().y
					var lowest_point := lowest * logical_height / float(hud._game_viewport.size.y)
					if lowest_point > logical_height - 1.0:
						failures.append("%s well touches the frame's lower edge: %.1f of %.1f" % [name, lowest_point, logical_height])
				var compact_a: bool = not header_stats and size.x < hud._live_cockpit.STANDARD_MIN_WIDTH
				var preview_columns := 2 if compact_a or (header_stats and mode != "live_2d") else 1
				if compact_a and (hud._live_cockpit.deck_fit.fit_scale != 1.0 or hud._cockpit_stat_row.vertical):
					failures.append("%s must keep full-size helper text and put the scores on one row" % name)
				if hud._piece_preview_row.columns != preview_columns or not hud._piece_preview_row.is_visible_in_tree():
					failures.append("%s must keep NEXT and HOLD reachable in the preview row" % name)
				var controls: Control = hud._piece_control_strip
				if not (hud._game_area.modulate.r > controls.modulate.r and controls.modulate.r > hud._piece_preview_row.modulate.r and hud._piece_preview_row.modulate.r > hud._cockpit_footer.modulate.r):
					failures.append("%s must prioritize board, helper, previews and chrome in order" % name)
				var compass := controls.find_child("LegendCompass", true, false)
				var expected_planes := 6 if mode == "live_4d" else 3
				if (header_stats or compact_a) and mode != "live_2d":
					if compass == null or controls.find_children("ControlSectionTitle", "Label", true, false).size() != 3:
						failures.append("%s must show the MOVE compass and all three group headings" % name)
					if controls.find_children("LegendPlaneGlyph__*", "Control", true, false).size() != expected_planes or (header_stats and controls.find_children("LegendTag", "Label", true, false).size() != expected_planes):
						failures.append("%s must show a glyph and plane label for every rotation pair" % name)
				elif not header_stats and not compact_a:
					if compass != null:
						failures.append("%s must retain the compact footer legend" % name)
					if mode != "live_2d":
						app._publish_legend_screen_directions()
						var arrow_count := 6 if mode == "live_4d" else 4
						var arrows := controls.find_children("LegendInlineArrow__*", "Control", true, false)
						if arrows.size() != arrow_count:
							failures.append("%s must show an arrow beside each spatial movement key" % name)
						for arrow in arrows:
							var direction_row := arrow.get_parent()
							var pair := direction_row.get_parent() as BoxContainer
							if pair == null or not pair.vertical or pair.get_child_count() != 2 or not direction_row.get_child(0) is Label:
								failures.append("%s must stack both movement keys with their own arrows" % name)
							if arrow.directions().get(arrow.movement_intent, Vector2.ZERO) == Vector2.ZERO:
								failures.append("%s is missing a direction for %s" % [name, arrow.movement_intent])
						var rotation_glyphs := controls.find_children("LegendPlaneGlyph__*", "Control", true, false)
						if rotation_glyphs.size() != expected_planes:
							failures.append("%s must provide one footer glyph per rotation pair" % name)
						var rotation_groups := {}
						for glyph in rotation_glyphs:
							var group := glyph.get_parent()
							var key_group := group.get_node("LegendKeys")
							var plane_label := group.get_node("LegendOperation") as Label
							if group.get_parent() != hud._piece_control_strip._groups_box or rotation_groups.has(group) or not key_group.vertical or key_group.get_child_count() != 2 or plane_label.text != glyph.plane_name():
								failures.append("%s must keep each rotation pair, glyph and plane label in one group" % name)
							rotation_groups[group] = true
	var reloaded = hud._settings_store.get_script().new(hud._settings_registry, hud._settings_store._storage_path)
	reloaded.load_settings()
	if reloaded.value("display.cockpit_layout") != "concept_b":
		failures.append("the selected layout must survive reloading Display settings")
	instance.queue_free()
	await tree.process_frame
	return failures


func _check_view_toggle_is_stable(tree: SceneTree, hud, name: String) -> Array:
	var failures: Array = []
	var strip = hud._live_view_control_strip
	var watched := func() -> Array:
		return [hud._next_piece_panel.get_global_rect(), hud._hold_piece_panel.get_global_rect(),
			hud._cockpit_stats.get_global_rect(), strip._toggle.get_global_rect(), hud._game_area.get_global_rect()]
	var before: Array = watched.call()
	var was_open: bool = strip.is_expanded()
	for open in [not was_open, was_open]:
		strip._toggle.button_pressed = open
		await _frames(tree, 3)
		await _settle_cockpit(tree, hud._live_cockpit)
		await _frames(tree, 3)
		var now: Array = watched.call()
		if now != before:
			failures.append("%s must keep NEXT, HOLD, stats, View header and board still when VIEW %s: %s, was %s" % [name, "opens" if open else "closes", now, before])
		if hud._live_cockpit.side_scroll.get_h_scroll_bar().visible:
			failures.append("%s must not scroll its side column sideways" % name)
	return failures


func _check_menu(tree: SceneTree, hud, size: Vector2i, absent: Array) -> Array:
	var failures: Array = []
	hud.show_screen("main_menu")
	await _frames(tree, 10)
	var label := "%s main menu" % size
	if hud._main_menu_screen.find_child("MainMenuColumns", true, false) != null:
		failures.append("%s must stay one list, not columns" % label)
	var cards: Array = []
	var parents := {}
	for node in hud._main_menu_screen.find_children("CommandCard__*", "Button", true, false):
		if (node as Control).visible:
			cards.append(str(node.name))
			parents[node.get_parent()] = true
	var expected := MENU_ORDER.filter(func(name: String) -> bool: return not absent.has(name))
	if cards != expected:
		failures.append("%s must list %s, got %s" % [label, expected, cards])
	if parents.size() != 1:
		failures.append("%s commands must share one list container, found %d" % [label, parents.size()])
	var play := hud._main_menu_screen.find_child("CommandCard__Play", true, false) as Control
	if play != null and play.get_theme_font_size("font_size") < 24:
		failures.append("%s must keep its 24px command text and scale as a whole" % label)
	var scale: float = hud._main_menu_fit.fit_scale
	if scale < Tokens.MENU_FIT_SCALE_FLOOR - 0.001 or scale > 1.0:
		failures.append("%s fit scale %s outside [floor, 1]" % [label, scale])
	if hud._main_menu_scroll.get_v_scroll_bar().visible:
		failures.append("%s must fit without a scrollbar" % label)
	return failures


func _settle_cockpit(tree: SceneTree, cockpit, limit: int = 120) -> void:
	for _frame in range(limit):
		if cockpit.fit_settled():
			return
		await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for _frame in range(count):
		await tree.process_frame
