extends AcceptDialog

var store
var picker := OptionButton.new()
var alias_input := LineEdit.new()
var recording := CheckBox.new()
var notice := Label.new()
var box := VBoxContainer.new()
var confirm_delete := ConfirmationDialog.new()


func button(parent: Control, title: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = title
	control.pressed.connect(action)
	parent.add_child(control)
	return control


func _init(model) -> void:
	store = model
	title = "Player profiles"
	exclusive = true
	ok_button_text = "Done"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(498,350)
	add_child(scroll)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_child(picker)
	picker.item_selected.connect(func(i): store.select(picker.get_item_metadata(i)); refresh())
	alias_input.placeholder_text = "Display name"
	alias_input.max_length = store.MAX_ALIAS_LENGTH
	box.add_child(alias_input)
	var line := HBoxContainer.new()
	box.add_child(line)
	button(line,"Create",create_player)
	button(line,"Rename",rename_player)
	button(line,"Delete",func(): confirm_delete.popup_centered())
	confirm_delete.dialog_text = "Delete this local profile and history?"
	add_child(confirm_delete)
	confirm_delete.confirmed.connect(delete_player)
	recording.text = "Record completed games on this device"
	box.add_child(recording)
	recording.toggled.connect(func(on): store.edit({"record":on}); refresh())
	box.add_child(notice)
	alias_input.text_submitted.connect(func(_value): create_player())


func create_player() -> void:
	if store.create(alias_input.text):
		alias_input.clear()
	refresh()


func rename_player() -> void:
	if store.edit({"alias":alias_input.text.strip_edges()}):
		alias_input.clear()
	refresh()


func delete_player() -> void:
	store.remove_current()
	refresh()


func refresh() -> void:
	picker.clear()
	picker.add_item("Guest · no history")
	picker.set_item_metadata(0,"")
	for id in store.players:
		picker.add_item(store.players[id].alias + " · " + id.left(8))
		picker.set_item_metadata(picker.item_count-1,id)
		if id == store.active:
			picker.select(picker.item_count-1)
	recording.disabled = store.active == ""
	recording.set_pressed_no_signal(store.current().get("record",false))
	notice.text = store.error


func open() -> void:
	refresh()
	popup_centered_clamped(Vector2i(550,680),0.92)
