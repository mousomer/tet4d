extends Window

signal launch
const Store = preload("res://scripts/history/player_store.gd")
const OPEN_SIZE := Vector2i(480,540)
const VIEWPORT_RATIO := 0.94
const FORMS := {
	"Class sign-in":["signIn","class","code","username","password"],
	"Email sign-in":["signIn","email","email","password"],
	"Join a class":["register","class","code","username","password"],
	"Student email":["register","school","email","proof","password"],
	"Teacher email":["register","teacher","email","proof","password"],
	"Reset by email":["recoverByEmail","recover","email","proof","password"],
	"Use teacher ticket":["redeemTicket","","proof","password"],
	"Move to personal email":["convertAccount","personal","email","proof","password"],
	"Create class":["createClass","","capacity","ends"],
	"Close registration":["closeClass","","code"],
	"Student reset ticket":["issueTicket","","code","username"],
}
const LABELS := {"code":"Class code","username":"Username","password":"Password (8+ characters)",
	"email":"Email (.test only)","proof":"Verification code or reset ticket",
	"capacity":"Number of students","ends":"Class end (YYYY-MM-DD, UTC)"}
const REFUSALS := {"rate_limited":"Too many attempts. Wait a few minutes or play as guest.",
	"unavailable":"Service unavailable. Try again or play as guest.",
	"unauthenticated":"Session ended. Sign in again."}
const UPLOAD_OFF := "Previously unsubmitted results will remain on this computer. Only future games will be uploaded."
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
var recorder
# True while the last results of a pupil who signed out are being sent.
var leaving := false
var last_action := 0
var attempt := {"form":0,"key":""}


func activity() -> void:
	last_action = Time.get_ticks_msec()


func _input(_event: InputEvent) -> void:
	activity()


func _process(_delta: float) -> void:
	if account.is_empty(): return
	if Time.get_ticks_msec() - last_action > int(auth.policy.school_idle_seconds) * 1000:
		leave(false,"Signed out after inactivity.")


func _init(model,session,queue,activity=null) -> void:
	recorder = activity
	store = model
	auth = session
	sync = queue
	title = "Tet4D · Classroom pilot"
	transient = true
	exclusive = true
	# A Window starts visible, unlike the dialogs. open() must be what shows it.
	visible = false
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
	if auth != null: auth.updated.connect(_session_changed)


# A session that ends by itself must not leave its pupil selected for the next player.
# While only the connection is lost, account_id stays and the pupil keeps playing.
func _session_changed() -> void:
	if account.is_empty() or auth.account_id != "": return
	leave(false,REFUSALS.unauthenticated)


# Finishes the pupil's own game and plays as nobody from here on.
func release() -> void:
	account.clear()
	if store.active != "" and not store.select(""):
		store.changing.emit(store.current(),false)
		store.active = ""
		store.changed.emit()


func account_summary() -> String:
	return "Classroom or email sign-in"


func open_account() -> void:
	open()


func open() -> void:
	if leaving: return
	if auth.account_id == "": release()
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
	if not visible: popup_centered_clamped(OPEN_SIZE,VIEWPORT_RATIO)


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
			# Shown for the pupil's own choice only. After a lost connection results stay queued.
			if not account.uploads: info.text += "\nUpload is off. If you enable it again:\n"+UPLOAD_OFF
			action("Disable upload" if account.uploads else "Enable upload",toggle_sync)
			action("Back to game",hide)
		elif account.state == "grace":
			info.text = "Class ended. Verify a personal email to keep your progress."
		action("Sign out",leave.bind(false))


# The last game ends and its results are sent while the pupil is still signed in.
# Without a connection they stay queued here under that pupil.
func leave(guest: bool, reason := "Signed out.") -> void:
	if leaving: return
	epoch += 1
	account.clear()
	var note := ""
	if sync != null and store.current().get("sync",false):
		if recorder != null: recorder.finish_all("switch")
		var unsent: int = sync.waiting(store.active)
		if unsent > 0:
			if auth.bound():
				show_sending()
				unsent = await sync.flush()
				leaving = false
				busy = false
			note = " Results sent." if unsent == 0 else " %d not sent yet. Sign in here again to send the rest." % unsent
	auth.sign_out()
	release()
	clear_fields()
	started = guest
	if guest:
		hide()
		launch.emit()
	else:
		open()
		info.text = reason+note


# Nobody can play or sign in until this ends, so the window offers nothing.
func show_sending() -> void:
	leaving = true
	busy = true
	clear_fields()
	fields.clear()
	choice.visible = false
	for child in form.get_children():
		form.remove_child(child)
		child.queue_free()
	info.text = "Sending your results…"
	if not visible: popup_centered_clamped(OPEN_SIZE,VIEWPORT_RATIO)


func toggle_sync() -> void:
	if busy: return
	var result: Dictionary = await send("setUploads",{"enabled":not account.uploads})
	if result.is_empty(): return
	account = result
	if account.uploads: sync.enable(false)
	else: sync.disable()
	rebuild()


func send(operation: String, data: Dictionary) -> Dictionary:
	busy = true
	var current := epoch
	var generation: int = auth.generation
	info.text = "Working…"
	var result: Dictionary = await auth.api.run(operation,data,auth.token,attempt_key(data) if operation == "register" else "")
	if current != epoch: return {}
	if generation != auth.generation:
		busy = false
		return {}
	busy = false
	if result.code != 200 or not result.data is Dictionary:
		var code: String = "unavailable" if result.code == 0 or not result.data is Dictionary else str(result.data.get("error",""))
		info.text = REFUSALS.get(code,"Unavailable. Check your details or play as guest.")
		return {}
	info.text = "Request completed."
	return {"ok":true} if result.data.is_empty() else result.data


# The same form repeats the same registration, so a lost reply cannot enrol twice.
func attempt_key(data: Dictionary) -> String:
	if attempt.key == "" or attempt.form != data.hash():
		attempt = {"form":data.hash(),"key":Store.uuid()}
	return attempt.key


func submit(challenge: bool) -> void:
	if busy or not choice.item_count: return
	var spec: Array = FORMS[choice.text]
	var operation: String = "sendChallenge" if challenge else spec[0]
	var data := {}
	if spec[1] != "" and operation in ["sendChallenge","signIn","register"]: data.kind = spec[1]
	for key in fields:
		if not challenge or key == "email": data[key] = int(fields[key].text) if key == "capacity" else fields[key].text
	if fields.has("password"): fields.password.clear()
	var current := epoch
	var result := await send(operation,data)
	if current != epoch or result.is_empty(): return
	match operation:
		"sendChallenge": info.text = "Check the synthetic inbox for the verification code."
		"signIn":
			var id: String = result.account.player_id
			if not Store.valid_id(id): return
			if result.account.state == "active" and not store.open_for_owner(id):
				info.text = "Local profile unavailable."
				return
			auth.accept_session(auth.api.session_of(result))
			if auth.account_id != id: return
			activity()
			account = result.account
			clear_fields()
			if account.state == "active":
				if account.uploads and not store.current().sync: sync.enable(false)
				elif not account.uploads and store.current().sync: sync.disable()
				started = true
				hide()
				launch.emit()
			else: open()
		"convertAccount": leave(false)
		"createClass": info.text = "Class code: " + result.code
		"issueTicket": info.text = "One-time reset ticket: " + result.ticket
		"register","recoverByEmail","redeemTicket":
			clear_fields()
			info.text = "Sign in to continue. Teachers require operator approval."


func focus_first() -> void:
	if visible and not fields.is_empty(): fields.values()[0].grab_focus()
