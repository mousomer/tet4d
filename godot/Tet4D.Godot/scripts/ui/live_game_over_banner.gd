extends PanelContainer

# GAME OVER, its reason and how to play again, centred over the live board.
# The cockpit's status badge lives in a header the graphical-language layout
# hides, so without this a finished game only froze. The banner sits on the
# board surface (a TextureRect, which ignores its children's size), so it
# takes no layout space and leaves the locked cockpit allocation unchanged.
# Shell styling reaches it through the HUD's style pass, by node name.

var _title: Label
var _reason: Label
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
	_reason = _line(box, "BannerReason", "")
	_action = _line(box, "BannerAction", "AccentLabel")


func show_game_over(reason_text: String, action_text: String) -> void:
	_reason.text = reason_text
	_reason.visible = not reason_text.is_empty()
	_action.text = action_text
	visible = true


func hide_banner() -> void:
	visible = false


func title_text() -> String:
	return _title.text


func reason_text() -> String:
	return _reason.text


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
