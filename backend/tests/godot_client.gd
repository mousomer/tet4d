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
	await play("pupil-a","live_2d",14,2,300)
	await sign_out("Results sent.")
	await enter("pupil-b")
	var second_profile: String = page.store.active
	await play("pupil-b","live_3d",11,3,600)
	# The next game ends the one before it, which is sent during play.
	await play("pupil-b","live_4d",12,1,900)
	expect(await until(func(): return page.sync.index.size() == 2 and page.sync.waiting(second_profile) == 0),"upload during play")
	await link("down")
	await play("pupil-b","live_2d",18,4,1200)
	await sign_out("2 not sent yet.")
	await submit("Class sign-in",class_login("pupil-a"))
	expect(page.info.text.begins_with("Service unavailable") and page.store.active == "","no sign-in without a connection")
	await link("up")
	await enter("pupil-a")
	expect(page.store.active != second_profile,"own local profile")
	await play("pupil-a","live_2d",3,1,500)
	await sign_out("Results sent.")
	expect(page.sync.waiting(second_profile) == 2,"results of another pupil must wait for that pupil")
	await enter("pupil-b")
	expect(await until(func(): return page.sync.waiting(second_profile) == 0),"recovery after the interruption")
	await sign_out("Signed out.")
	await enter("pupil-a")
	await play("pupil-a","live_3d",11,5,1500)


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


# What was played, as the game itself reports it and not as its recorder does. Each
# game has a seed, a pace and a start level of its own, so that no two look alike.
func play(pupil: String, mode: String, drops: int, start_level: int, hold: int) -> void:
	var setup: Dictionary = page.get_parent().configured_live_setup(mode).duplicate(true)
	setup.random_mode = "fixed_seed"
	setup.seed = drops*100+hold
	setup.initial_speed_level = start_level
	setup.progression.lines_per_level = 1
	if mode == "live_2d":
		setup.board_shape = [6,20]
		setup.board_preset_id = "custom"
		setup.topology_profile.dimensions = [6,20]
	var before := Time.get_ticks_msec()
	expect(app._start_configured_live_game(setup),"start "+mode)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	app._hud._set_onboarding_visible(false)
	app._hud._live_interaction_owns_input = false
	app._history_tick()
	var started := Time.get_ticks_msec()
	var told := {"pupil":pupil,"dimension":int(mode[5]),"initial_level":start_level,"max_level":start_level,"level_changes":0,"locks":0,"layers":0,"clears":{},"actions":{}}
	while told.locks < drops and not app._live_snapshot_game_over():
		if mode == "live_2d": place(told,mode)
		else: spread(told,mode)
		var lines := int(app._current_snapshot.lines)
		var level := int(app._current_snapshot.speed_level)
		act(told,mode,"hard_drop")
		told.locks += 1
		var cleared := int(app._current_snapshot.lines)-lines
		if cleared > 0: told.clears[str(cleared)] = told.clears.get(str(cleared),0)+1
		if int(app._current_snapshot.speed_level) != level: told.level_changes += 1
		told.max_level = maxi(told.max_level,int(app._current_snapshot.speed_level))
		await process_frame
	# A piece that ends the game does not land, so every game here must still be running.
	expect(told.locks == drops and not app._live_snapshot_game_over(),"%s ended after %d pieces" % [mode,told.locks])
	await create_timer(hold/1000.0).timeout
	var ended := Time.get_ticks_msec()
	app._toggle_live_pause(mode)
	app._history_tick()
	told.active_ms = [ended-started,Time.get_ticks_msec()-before]
	# Time in a pause is not play.
	await create_timer(0.4).timeout
	told.layers = int(app._current_snapshot.lines)
	told.score = int(app._current_snapshot.score)
	print("PLAYED ",JSON.stringify(told))


# Counts what was asked of the game and what the game refused.
func act(told: Dictionary, mode: String, command: String) -> void:
	app._live_command(mode,command)
	var count: Array = told.actions.get(command,[0,0])
	told.actions[command] = [count[0]+1,count[1]+int(app._live_feedback_receipt(mode).outcome != "accepted")]


func spread(told: Dictionary, mode: String) -> void:
	for axis in ["x","z"]:
		for step in 6: act(told,mode,"move_%s_neg" % axis)
		for step in (told.locks % 3 if axis == "x" else told.locks / 3 % 3)*2: act(told,mode,"move_%s_pos" % axis)


# Tries every turn and column and keeps the one that leaves the lowest, fullest rows.
func place(told: Dictionary, mode: String) -> void:
	var width := int(app._current_snapshot.board_shape[0])
	var height := int(app._current_snapshot.board_shape[1])
	var filled := {}
	for cell in app._current_snapshot.locked_cells: filled[Vector2i(int(cell.position[0]),int(cell.position[1]))] = true
	var best := {"cost":INF}
	for turn in 4:
		var cells := []
		for cell in app._current_snapshot.active_cells: cells.append(Vector2i(int(cell.position[0]),int(cell.position[1])))
		for shift in range(-width,width+1):
			if cells.any(func(c): return c.x+shift < 0 or c.x+shift >= width): continue
			var drop := 0
			while not cells.any(func(c): return c.y+drop+1 >= height or filled.has(Vector2i(c.x+shift,c.y+drop+1))): drop += 1
			var after := filled.duplicate()
			for c in cells: after[Vector2i(c.x+shift,c.y+drop)] = true
			var cost := 0.0
			for x in width:
				var covered := false
				for y in height:
					if after.has(Vector2i(x,y)):
						if not covered: cost += pow(height-y,2)
						covered = true
					elif covered: cost += 40.0
			for y in height:
				if range(width).all(func(x): return after.has(Vector2i(x,y))): cost -= 60.0
			if cost < best.cost: best = {"cost":cost,"turn":turn,"shift":shift}
		act(told,mode,"rotate_cw")
	for turn in best.turn: act(told,mode,"rotate_cw")
	for step in absi(best.shift): act(told,mode,"move_left" if best.shift < 0 else "move_right")


func link(state: String) -> void:
	print("LINK ",state)
	var done := OS.get_environment("TET4D_E2E_INBOX").path_join(state)
	expect(await until(func(): return FileAccess.file_exists(done)),"link "+state)
