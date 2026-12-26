extends SceneTree

# Drives the real game scene and its account forms against whichever backend
# TET4D_API_URL names. Started by godot.test.mjs, which checks the server side.
var page
var app
var failures := []


func _initialize() -> void:
	run.call_deferred()


func expect(value: bool, label: String) -> void:
	if not value:
		failures.append(label)
		print("FAILED ",label," | ",page.info.text if page != null else "")


func until(ready: Callable, seconds := 25.0) -> bool:
	var stop := Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec() < stop:
		if ready.call(): return true
		await process_frame
	return false


func submit(form: String, values: Dictionary, challenge := false) -> void:
	for i in page.choice.item_count:
		if page.choice.get_item_text(i) == form and page.choice.selected != i:
			page.choice.select(i)
			page.rebuild()
	for key in values: page.fields[key].text = values[key]
	await page.submit(challenge)


func run() -> void:
	var scene = load("res://scenes/game_bootstrap.tscn").instantiate()
	root.add_child(scene)
	app = scene.get_node("App")
	await until(func(): return scene.get_node("ReplayHud").profile_dialog != null)
	page = scene.get_node("ReplayHud").profile_dialog
	expect(await until(func(): return page.visible),"landing")
	match OS.get_environment("TET4D_E2E"):
		"outage": await outage()
		"second": await second()
		"shared": await shared()
		_: await journey()
	print("RESULT ",JSON.stringify({"failures":failures}))
	if OS.get_environment("TET4D_E2E") == "shared":
		# Quitting must send the last results by itself.
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		return
	scene.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


func outage() -> void:
	await submit("Class sign-in",{"code":"NOROOM","username":"pupil","password":"Not-used-1"})
	expect(page.info.text.begins_with("Service unavailable"),"readable outage")
	guest()


func guest() -> void:
	page.leave(true)
	expect(not page.visible and page.store.active == "" and not page.auth.bound(),"guest play")


# Another computer: nothing local, the same account and the same summary.
func second() -> void:
	expect(page.store.players.is_empty(),"clean installation")
	await submit("Email sign-in",{"email":OS.get_environment("TET4D_E2E_EMAIL"),"password":OS.get_environment("TET4D_E2E_PASSWORD")})
	print("PLAYER ",page.auth.account_id)
	summary()
	page.leave(false)
	expect(page.auth.token == "" and page.visible,"sign out")
	guest()


func summary() -> void:
	page.open()
	print("SUMMARY ",page.info.text)


# Asks for a code in the open form and waits for the mailbox that the test reads.
func code_for(form: String, email: String) -> String:
	await submit(form,{"email":email},true)
	expect(page.info.text.begins_with("Check the synthetic inbox"),"code request")
	print("CODE_WANTED ",email)
	var inbox := OS.get_environment("TET4D_E2E_INBOX").path_join(email)
	expect(await until(func(): return FileAccess.file_exists(inbox)),"mailbox")
	return FileAccess.get_file_as_string(inbox).strip_edges()


func enter_school(email: String, secret: String) -> void:
	var proof := await code_for("Student email",email)
	await submit("Student email",{"email":email,"proof":"0"+proof,"password":secret})
	expect(not page.info.text.begins_with("Sign in to continue"),"wrong code")
	await submit("Student email",{"email":email,"proof":proof,"password":secret})
	expect(page.info.text.begins_with("Sign in to continue"),"register")
	await submit("Email sign-in",{"email":email,"password":secret})
	expect(page.account.get("state") == "active" and not page.visible,"school sign-in")


func enter_class(secret: String) -> void:
	var room := {"code":OS.get_environment("TET4D_E2E_CODE"),"username":"Pupil","password":secret}
	await submit("Join a class",room)
	expect(page.info.text.begins_with("Sign in to continue"),"join")
	var wrong := room.duplicate()
	wrong.password = "Wrong-password-1"
	await submit("Class sign-in",wrong)
	expect(page.account.is_empty(),"wrong password")
	await submit("Class sign-in",room)
	expect(page.account.get("state") == "active" and not page.visible,"class sign-in")


func journey() -> void:
	var secret := OS.get_environment("TET4D_E2E_PASSWORD")
	var school := OS.get_environment("TET4D_E2E_SCHOOL")
	if school != "": await enter_school(school,secret)
	else: await enter_class(secret)
	var player: String = page.auth.account_id
	print("PLAYER ",player)
	# One finished game goes through the real queue.
	var profile: String = page.store.active
	var record: String = page.Store.uuid()
	var game: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("TET4D_E2E_PLAY")))
	game.player_id = profile
	game.record_id = record
	var path: String = page.store.root.path_join(profile).path_join(record+".json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	page.Store.Safe.write_text(path,JSON.stringify(game))
	expect(await until(func(): return page.sync.status() == "Synced" and page.sync.index.has(profile+"/"+record)),"upload "+page.sync.status())
	print("RECORD ",record," ",FileAccess.get_file_as_string(path).sha256_text())
	# The renewal the session machine would make later.
	await page.auth.renew()
	expect(page.auth.bound() and page.auth.account_id == player,"renewal")
	page.open()
	await page.toggle_sync()
	expect(page.account.uploads == false and not page.store.current().sync,"uploads off")
	await page.toggle_sync()
	expect(page.account.uploads == true,"uploads on")
	var email := OS.get_environment("TET4D_E2E_EMAIL")
	var proof := await code_for("Move to personal email",email)
	await submit("Move to personal email",{"email":email,"proof":proof,"password":secret})
	expect(page.auth.token == "" and page.visible,"conversion signs out")
	await submit("Email sign-in",{"email":email,"password":secret})
	expect(page.auth.account_id == player and page.store.active == profile,"same player and local profile after conversion")
	expect(page.account.get("recovery") == "personal" and int(page.account.get("progress",{}).get("games",0)) == 1,"progress")
	summary()
	guest()


# Two pupils take turns on one computer. Every game is really played, and the
# connection is cut while the second pupil plays.
func shared() -> void:
	for pupil in ["pupil-a","pupil-b"]:
		await submit("Join a class",class_login(pupil))
		expect(page.info.text.begins_with("Sign in to continue"),"join "+pupil)
	await enter("pupil-a")
	await play("pupil-a","live_2d",10)
	await sign_out("Results sent.")
	await enter("pupil-b")
	var second_profile: String = page.store.active
	await play("pupil-b","live_3d",11)
	# The next game ends the one before it, which is sent during play.
	await play("pupil-b","live_4d",12)
	expect(await until(func(): return page.sync.index.size() == 2 and page.sync.waiting(second_profile) == 0),"upload during play")
	await link("down")
	await play("pupil-b","live_2d",10)
	await sign_out("2 not sent yet.")
	await submit("Class sign-in",class_login("pupil-a"))
	expect(page.info.text.begins_with("Service unavailable") and page.store.active == "","no sign-in without a connection")
	await link("up")
	await enter("pupil-a")
	expect(page.store.active != second_profile,"own local profile")
	await play("pupil-a","live_2d",3)
	await sign_out("Results sent.")
	expect(page.sync.waiting(second_profile) == 2,"results of another pupil must wait for that pupil")
	await enter("pupil-b")
	expect(await until(func(): return page.sync.waiting(second_profile) == 0),"recovery after the interruption")
	await sign_out("Signed out.")
	await enter("pupil-a")
	await play("pupil-a","live_3d",11)


func class_login(pupil: String) -> Dictionary:
	return {"code":OS.get_environment("TET4D_E2E_CODE"),"username":pupil,"password":OS.get_environment("TET4D_E2E_PASSWORD")}


func enter(pupil: String) -> void:
	await submit("Class sign-in",class_login(pupil))
	expect(page.account.get("state") == "active" and not page.visible,"sign in "+pupil)


# Presses the button that a pupil presses.
func sign_out(notice: String) -> void:
	page.open()
	for button in page.form.get_children():
		if button is Button and button.text == "Sign out": button.pressed.emit()
	expect(await until(func(): return not page.leaving and page.auth.account_id == ""),"sign out")
	expect(page.store.active == "" and page.visible and page.info.text.contains(notice),"sign-out notice "+notice)


# The count and the score come from the game itself and not from its recorder.
func play(pupil: String, mode: String, drops: int) -> void:
	app._start_ordinary_live_mode(mode)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._hud._set_onboarding_visible(false)
	app._hud._live_interaction_owns_input = false
	var locks := 0
	# A piece that ends the game does not land, so every game here must still be running.
	while locks < drops and not app._live_snapshot_game_over():
		# Spread over the board, so that the game is still running at the end.
		for axis in (["x"] if mode == "live_2d" else ["x","z"]):
			var column := locks % 3 if axis == "x" else locks / 3 % 3
			for step in 9: app._live_command(mode,"move_%s_neg" % axis)
			for step in column*(3 if mode == "live_2d" else 2): app._live_command(mode,"move_%s_pos" % axis)
		app._live_command(mode,"hard_drop")
		locks += 1
		await process_frame
	expect(locks == drops and not app._live_snapshot_game_over(),"%s ended after %d pieces" % [mode,locks])
	print("PLAYED ",JSON.stringify({"pupil":pupil,"dimension":int(mode[5]),"locks":locks,"score":int(app._current_snapshot.score)}))


func link(state: String) -> void:
	print("LINK ",state)
	var done := OS.get_environment("TET4D_E2E_INBOX").path_join(state)
	expect(await until(func(): return FileAccess.file_exists(done)),"link "+state)
