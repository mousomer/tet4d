extends AcceptDialog

const FORM_SIZE := Vector2(498,350)
const DIALOG_SIZE := Vector2i(550,680)
const VIEWPORT_RATIO := 0.92
const DETAIL_SIZE := Vector2(400,96)
const ACCOUNTS_UNAVAILABLE := "Accounts are unavailable in this build. Guest play and local history still work."
const GUEST_ACCOUNT_HINT := "Guest games are not saved. Create or select a player profile above before signing in to save history."
var store
var recorder
var auth
var forget := Button.new()
var sync
var email := LineEdit.new()
var password := LineEdit.new()
var sync_toggle := CheckBox.new()
var proof := LineEdit.new()
var credentials := VBoxContainer.new()
var authorized := HBoxContainer.new()
var login_button: Button
var scroll := ScrollContainer.new()
var account_heading := Label.new()
var account_hint := Label.new()
var previous_files := ConfirmationDialog.new()
var records := OptionButton.new()
var detail := RichTextLabel.new()
var history_rows := []
var confirm_record := ConfirmationDialog.new()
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


func _init(model, activity, session, queue) -> void:
	recorder = activity
	auth = session
	sync = queue
	store = model
	title = "Player profiles"
	exclusive = true
	ok_button_text = "Done"
	scroll.custom_minimum_size = FORM_SIZE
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
	confirm_delete.dialog_text = "Delete profile and history, including linked remote results?"
	add_child(confirm_delete)
	confirm_delete.confirmed.connect(delete_player)
	recording.text = "Record completed games on this device"
	box.add_child(recording)
	recording.toggled.connect(func(on): store.edit({"record":on}); refresh())
	box.add_child(notice)
	install_sync()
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
	sync.remove()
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
	records.clear()
	history_rows.clear()
	for file in sync.files():
		if not file.begins_with(store.DAILY_PREFIX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(store.root.path_join(store.active).path_join(file)))
			if data is Dictionary:
				history_rows.append(data)
				records.add_item(str(data.get("started",""))+" · "+str(data.get("kind","")))
				records.set_item_metadata(records.item_count-1,file.get_basename())
	show_record(records.selected)
	update_status()


func open() -> void:
	refresh()
	popup_centered_clamped(DIALOG_SIZE,VIEWPORT_RATIO)


# The main menu's sign-in entry opens the same dialog at its account section.
func open_account() -> void:
	open()
	# The form has no final size, so nothing to scroll to, until it is laid out.
	await get_tree().process_frame
	await get_tree().process_frame
	if not visible: return
	if login_button != null and credentials.visible:
		email.grab_focus()
	scroll.scroll_vertical = int(account_heading.position.y)


func account_summary() -> String:
	return ACCOUNTS_UNAVAILABLE if not auth.available() else "Optional account for syncing your history"


func install_sync() -> void:
	auth.updated.connect(update_status)
	recorder.failed.connect(update_status)
	sync.updated.connect(update_status)
	var history := HBoxContainer.new()
	box.add_child(history)
	history.add_child(records)
	records.item_selected.connect(show_record)
	detail.custom_minimum_size = DETAIL_SIZE
	box.add_child(detail)
	button(history,"Delete record",func():
		if records.item_count: confirm_record.popup_centered())
	add_child(confirm_record)
	confirm_record.dialog_text = "Delete this result locally and request deletion from the linked account?"
	confirm_record.confirmed.connect(func():
		if records.item_count:
			if not sync.remove(records.get_item_metadata(records.selected)):
				sync.message = "Unable to delete record."
			refresh())
	var abandon := ConfirmationDialog.new()
	abandon.dialog_text = "Forget local requests for removed profiles? Remote history may remain. This cannot be undone."
	add_child(abandon)
	abandon.confirmed.connect(sync.forget_removed_profiles)
	forget.text = "Forget pending profile deletions"
	box.add_child(forget)
	forget.pressed.connect(func(): abandon.popup_centered())
	account_heading.text = "Account"
	box.add_child(account_heading)
	account_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	account_hint.custom_minimum_size.x = DETAIL_SIZE.x
	account_hint.text = ACCOUNTS_UNAVAILABLE if not auth.available() else GUEST_ACCOUNT_HINT
	box.add_child(account_hint)
	if not auth.available():
		for unused in [email,password,sync_toggle,previous_files,proof,authorized,credentials]:
			add_child(unused)
			unused.hide()
		return
	var warning := Label.new()
	warning.text = "Development only · use a synthetic account"
	box.add_child(warning)
	box.add_child(credentials)
	email.placeholder_text = "Development account email"
	password.placeholder_text = "Password or new password"
	password.secret = true
	credentials.add_child(email)
	credentials.add_child(password)
	var line := HBoxContainer.new()
	credentials.add_child(line)
	login_button = button(line,"Sign in",sign_in)
	button(line,"Create account",func(): email_action(false))
	button(line,"Forgot password",func(): email_action(true))
	proof.placeholder_text = "Unused email link or verification code"
	proof.secret = true
	credentials.add_child(proof)
	var verify := HBoxContainer.new()
	credentials.add_child(verify)
	button(verify,"Confirm email",func(): verify_email(false))
	button(verify,"Reset password",func(): verify_email(true))
	box.add_child(authorized)
	button(authorized,"Sign out",auth.sign_out)
	var confirm := ConfirmationDialog.new()
	confirm.title = "Delete online account permanently?"
	confirm.dialog_text = "Remove the signed-in account, all its online history,
 and every linked local profile on this device.
This cannot be undone."
	confirm.ok_button_text = "Delete permanently"
	add_child(confirm)
	button(authorized,"Delete account",func(): confirm.popup_centered())
	confirm.confirmed.connect(func():
		await sync.delete_account()
		refresh())
	sync_toggle.text = "Sync completed results"
	box.add_child(sync_toggle)
	add_child(previous_files)
	previous_files.dialog_text = "Upload existing local history too?"
	previous_files.ok_button_text = "Include existing"
	previous_files.add_button("Future only",false,"future")
	previous_files.confirmed.connect(func(): sync.enable(true); refresh())
	previous_files.custom_action.connect(func(_action):
		previous_files.hide()
		sync.enable(false)
		refresh())
	# Cancel, Esc and the close button all leave sync off.
	previous_files.canceled.connect(refresh)
	sync_toggle.toggled.connect(func(on):
		if on: previous_files.popup_centered()
		else: sync.disable(); refresh())
	visibility_changed.connect(func():
		if not visible: password.clear(); email.clear(); proof.clear())


func sign_in() -> void:
	var secret := password.text
	password.clear()
	await auth.login(email.text.strip_edges(),secret)
	refresh()


func email_action(recovery: bool) -> void:
	var secret := password.text
	password.clear()
	await auth.email_action(email.text.strip_edges(),secret,recovery)
	refresh()


func verify_email(recovery: bool) -> void:
	var code := proof.text.strip_edges()
	var secret := password.text
	password.clear()
	proof.clear()
	await auth.verify_email(email.text.strip_edges(),code,recovery,secret)
	refresh()


func update_status() -> void:
	if login_button != null:
		credentials.visible = auth.token == ""
		authorized.visible = not credentials.visible
		login_button.text = "Sign in and link" if store.active != "" and store.current().owner == "" else "Sign in"
		sync_toggle.visible = store.active != ""
		account_hint.visible = store.active == "" and credentials.visible

	sync_toggle.disabled = not auth.bound() and not store.current().get("sync",false)
	sync_toggle.set_pressed_no_signal(store.current().get("sync",false))
	var status: String = sync.status()
	forget.visible = store.active == "" and auth.account_id == "" and status.begins_with("Pending remote deletion")
	var lines := PackedStringArray([status])
	for text in [store.error,recorder.error,sync.message,auth.message]:
		if text != "": lines.append(text)
	notice.text = "\n".join(lines)

func show_record(index: int) -> void:
	detail.text = ""
	detail.visible = index >= 0 and index < history_rows.size()
	if not detail.visible: return
	var data: Dictionary = history_rows[index]
	if not data.get("config") is Dictionary or not data.get("windows") is Array:
		detail.text = "Unsupported history file"
		return
	detail.text = "%s · %s · %.1f s" % [data.get("started",""), data.config.get("set",""),float(data.get("active_ms",0))/1000.0]
	if data.get("kind") == "play":
		detail.text += "\nScore %s · %s layers · %s locks" % [data.get("score","–"), data.get("layers","–"),data.get("locks","–")]
	for w in data.windows:
		if w is Dictionary:
			detail.text += "\n%.1f–%.1f s · %s locks · %s layers" % [float(w.get("start_ms",0))/1000.0,(float(w.get("start_ms",0))+float(w.get("duration_ms",0)))/1000.0,w.get("locks","–"),w.get("layers","–")]
