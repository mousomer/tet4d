extends PanelContainer

# A one-time note about a changed key, over the top of the board. Like the
# game-over banner it sits on the board surface, so it takes no layout space
# and leaves the locked cockpit allocation unchanged. It is not modal: the
# board keeps its keys while it shows, and Esc or its button closes it.

const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const Tokens = preload("res://scripts/ui/style/shell_design_tokens.gd")

const NOTICES := {
	"explore_2d_keys": "W/S and ↑/↓ now rotate. Use Z/X to move up or down. Enter replaces the piece. XY turns now keep their board direction even from behind.",
	"explore_replace_key": "Enter now replaces the piece. Space no longer does, so it can't discard your object.",
	"help_key": "H no longer shows or hides the key hints. Press F1 for Help. Settings > Accessibility hides the hints.",
}

signal dismissed(id: String)

var notice_id := ""
var _text: Label
var _close: Button


func _init() -> void:
	name = "ControlsNotice"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	add_child(box)
	_text = Label.new()
	_text.name = "ControlsNoticeText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.custom_minimum_size.x = ReplayVisuals.CONTROLS_NOTICE_WIDTH
	_text.add_theme_font_size_override("font_size", Tokens.FONT_CHROME_BODY)
	box.add_child(_text)
	_close = Button.new()
	_close.name = "ControlsNoticeClose"
	_close.text = "Got it (Esc)"
	_close.focus_mode = Control.FOCUS_NONE
	_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close.add_theme_font_size_override("font_size", Tokens.FONT_CHROME_BODY)
	_close.pressed.connect(dismiss)
	box.add_child(_close)


func show_notice(id: String) -> void:
	notice_id = id
	_text.text = str(NOTICES[id])
	visible = true


# Leaves the notice unread, so it returns the next time it applies.
func hide_notice() -> void:
	notice_id = ""
	visible = false


# Returns whether there was a notice to close.
func dismiss() -> bool:
	if not visible:
		return false
	var id := notice_id
	hide_notice()
	dismissed.emit(id)
	return true
