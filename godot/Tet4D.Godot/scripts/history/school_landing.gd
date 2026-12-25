extends Window

signal launch
const Store = preload("res://scripts/history/player_store.gd")
const FORMS := {
	"Class sign-in":["login","class","code","username","password"],
	"Email sign-in":["login","email","email","password"],
	"Join a class":["register","class","code","username","password"],
	"Student email":["register","school","email","proof","password"],
	"Teacher email":["register","teacher","email","proof","password"],
	"Reset by email":["recover","recover","email","proof","password"],
	"Use teacher ticket":["redeem","","proof","password"],
	"Move to personal email":["convert","personal","email","proof","password"],
	"Create class":["create_class","","capacity","ends"],
	"Close registration":["close_class","","code"],
	"Student reset ticket":["ticket","","code","username"],
}
const LABELS := {"code":"Class code","username":"Username","password":"Password (8+ characters)",
	"email":"Email (.test only)","proof":"Verification code or reset ticket",
	"capacity":"Number of students","ends":"Class end (YYYY-MM-DD, UTC)"}
var store
var auth
var sync
var account := {}
var box := VBoxContainer.new()
var info := Label.new()
var choice := OptionButton.new()
var form := VBoxContainer.new()
var fields := {}
var epoch := 0
var busy := false
var started := false
var last_action := 0


func activity() -> void:
	last_action = Time.get_ticks_msec()


func _input(_event: InputEvent) -> void:
	activity()


func _process(_delta: float) -> void:
	if account.is_empty(): return
	if Time.get_ticks_msec() - last_action > int(auth.policy.school_idle_seconds) * 1000:
		leave(false)
		info.text = "Signed out after inactivity."


func _init(model,session,queue) -> void:
	store = model
	auth = session
	sync = queue
	title = "Tet4D · Classroom pilot"
	transient = true
	exclusive = true
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	var notice := Label.new()
	notice.text = "Synthetic accounts only · Online history starts enabled"
	box.add_child(notice)
	box.add_child(choice)
	box.add_child(form)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	choice.item_selected.connect(func(_i): rebuild())
	close_requested.connect(func():
		if started and not busy:
			clear_fields()
			hide())


func account_summary() -> String:
	return "Classroom or email sign-in"


func open_account() -> void:
	open()


func open() -> void:
	if auth.token == "":
		account.clear()
	choice.clear()
	var names: Array = []
	match account.get("state",""):
		"teacher": names = ["Create class","Close registration","Student reset ticket"]
		"active","grace":
			if account.recovery != "personal": names = ["Move to personal email"]
		_: names = ["Class sign-in","Email sign-in","Join a class","Student email","Teacher email","Reset by email","Use teacher ticket"]
	for item in names: choice.add_item(item)
	choice.visible = not names.is_empty()
	rebuild()
	if not visible: popup_centered_clamped(Vector2i(480,540),0.94)


func clear_fields() -> void:
	for edit in fields.values(): edit.clear()


func action(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	form.add_child(button)
	button.pressed.connect(callback)


func rebuild() -> void:
	epoch += 1
	busy = false
	info.text = ""
	clear_fields()
	fields.clear()
	for child in form.get_children():
		form.remove_child(child)
		child.queue_free()
	if choice.item_count:
		var spec: Array = FORMS[choice.text]
		for key in spec.slice(2):
			var edit := LineEdit.new()
			edit.placeholder_text = LABELS[key]
			edit.secret = key == "password"
			edit.custom_minimum_size.y = 44
			form.add_child(edit)
			fields[key] = edit
			edit.text_submitted.connect(func(_text): submit(false))
		if fields.has("proof") and fields.has("email"):
			action("Send verification code",submit.bind(true))
		action(choice.text,submit.bind(false))
		focus_first.call_deferred()
	if account.is_empty():
		action("Play as guest",leave.bind(true))
	else:
		if account.state == "active":
			info.text = "Saved games: %d · Highest level: %d" % [account.progress.games,account.progress.level]
			action("Disable upload" if account.sync else "Enable upload",toggle_sync)
			action("Back to game",hide)
		elif account.state == "grace":
			info.text = "Class ended. Verify a personal email to keep your progress."
		action("Sign out",leave.bind(false))


func leave(guest: bool) -> void:
	epoch += 1
	auth.sign_out()
	if store.active != "" and not store.select(""):
		store.changing.emit(store.current(),false)
		store.active = ""
		store.changed.emit()
	account.clear()
	clear_fields()
	started = guest
	if guest:
		hide()
		launch.emit()
	else:
		open()


func toggle_sync() -> void:
	if busy: return
	var result: Dictionary = await send({"op":"sync","enabled":not account.sync})
	if result.is_empty(): return
	account = result
	if account.sync: sync.enable(false)
	else: sync.disable()
	rebuild()


func send(data: Dictionary) -> Dictionary:
	busy = true
	var current := epoch
	var generation: int = auth.generation
	info.text = "Working…"
	var result: Dictionary = await auth.request("/functions/v1/school",data,auth.token)
	if current != epoch: return {}
	if generation != auth.generation:
		busy = false
		return {}
	busy = false
	if result.code != 200 or not result.data is Dictionary:
		info.text = "Unavailable. Check your details or play as guest."
		return {}
	info.text = "Request completed."
	return {"ok":true} if result.data.is_empty() else result.data


func submit(challenge: bool) -> void:
	if busy or not choice.item_count: return
	var spec: Array = FORMS[choice.text]
	var data := {"op":"challenge" if challenge else spec[0]}
	if spec[1] != "" and (challenge or spec[0] in ["login","register"]): data.kind = spec[1]
	for key in fields:
		if not challenge or key == "email": data[key] = fields[key].text
	if fields.has("password"): fields.password.clear()
	var current := epoch
	var result := await send(data)
	if current != epoch or result.is_empty(): return
	match data.op:
		"challenge": info.text = "Check the synthetic inbox for the verification code."
		"login":
			var id: String = result.session.user.id
			if not Store.valid_id(id): return
			if result.account.state == "active" and not store.open_for_owner(id):
				info.text = "Local profile unavailable."
				return
			auth.accept_session(result.session)
			if auth.account_id != id: return
			activity()
			account = result.account
			clear_fields()
			if account.state == "active":
				if account.sync and not store.current().sync: sync.enable(false)
				elif not account.sync and store.current().sync: sync.disable()
				started = true
				hide()
				launch.emit()
			else: open()
		"convert": leave(false)
		"create_class": info.text = "Class code: " + result.code
		"ticket": info.text = "One-time reset ticket: " + result.ticket
		"register","recover","redeem":
			clear_fields()
			info.text = "Sign in to continue. Teachers require operator approval."


func focus_first() -> void:
	if visible and not fields.is_empty(): fields.values()[0].grab_focus()
