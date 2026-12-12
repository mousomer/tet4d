extends PanelContainer

# GAME OVER, the final score with the layers cleared, and how to play again,
# centred over the live board in three rows. The endgame release plays behind
# it: the owner restored this layout over AV6's compact top strip (2026-12-09). The owner dropped the reason line in 56H round 2: "piece out of
# bounds" told the player nothing the frozen board did not.
# The cockpit's status badge lives in a header the graphical-language layout
# hides, so without this a finished game only froze. The banner sits on the
# board surface (a TextureRect, which ignores its children's size), so it
# takes no layout space and leaves the locked cockpit allocation unchanged.
# Shell styling reaches it through the HUD's style pass, by node name.

var _title: Label
var _summary: Label
var _action: Label


func _init() -> void:
	name = "GameOverBanner"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.name = "GameOverBannerContent"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	_title = _line(box, "GameOverBannerTitle", "StatusGameOverLabel")
	_title.text = "GAME OVER"
	_summary = _line(box, "BannerSummary", "")
	_action = _line(box, "BannerAction", "AccentLabel")


func show_game_over(summary: String, action_text: String) -> void:
	set_summary(summary)
	_action.text = action_text
	visible = true


# The HUD formats the final line ("Score 1234") from the native snapshot.
func set_summary(summary: String) -> void:
	_summary.text = summary


func hide_banner() -> void:
	visible = false


func title_text() -> String:
	return _title.text


func summary_text() -> String:
	return _summary.text


func action_text() -> String:
	return _action.text


func _line(parent: Control, node_name: String, variation: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
