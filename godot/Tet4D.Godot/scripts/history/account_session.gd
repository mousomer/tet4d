extends Node

const Store = preload("res://scripts/history/player_store.gd")
const URL := "https://lkuyquydxbrqndmvxvsc.supabase.co"
const MIN_PASSWORD_LENGTH := 8
signal updated
var store
var account_id := ""
var token := ""
var generation := 0
var message := ""
var key := ""
var vault
var refreshing := false
var refresh_after := 0
var reconnect_after := 0
var refresh_value := ""


func setup(model) -> void:
	store = model
	key = OS.get_environment("TET4D_DEV_PUBLISHABLE_KEY")
	if key == "" and OS.has_feature("macos") and not OS.has_feature("editor"):
		var resource := OS.get_executable_path().get_base_dir().path_join("../Resources/tet4d-public.txt")
		if FileAccess.file_exists(resource):
			key = FileAccess.get_file_as_string(resource).strip_edges()
	if not key.begins_with("sb_publishable_"):
		key = ""
	store.changing.connect(func(_profile,discard):
		if not discard: sign_out())
	if key != "" and ClassDB.class_exists("Tet4DSession"):
		vault = ClassDB.instantiate("Tet4DSession")
		call_deferred("restore")


func bound() -> bool:
	return account_id != "" and store.current().get("owner","") == account_id and token != ""


func request(route: String, data: Dictionary, bearer := "", method := HTTPClient.METHOD_POST) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 12.0
	http.max_redirects = 0
	var headers := PackedStringArray(["Content-Type: application/json","apikey: "+key])
	if bearer != "": headers.append("Authorization: Bearer "+bearer)
	var result := {"code":0,"data":null}
	if http.request(URL+route,headers,method,JSON.stringify(data) if method != HTTPClient.METHOD_GET else "") == OK:
		var response: Array = await http.request_completed
		if response[0] == HTTPRequest.RESULT_SUCCESS:
			result.code = response[1]
			var parsed := JSON.new()
			if parsed.parse(response[3].get_string_from_utf8()) == OK:
				result.data = parsed.data
	http.queue_free()
	return result


signal signed_in


func inform(text: String) -> void:
	message = text
	updated.emit()


func slot() -> String:
	var subject: String = store.current().get("owner","")
	return store.active + "/" + subject if subject != "" else ""


func sign_out() -> void:
	var old := token
	generation += 1
	refreshing = false
	refresh_after = 0
	reconnect_after = 0
	account_id = ""
	token = ""
	refresh_value = ""
	var cleared: bool = vault == null or slot() == "" or vault.forget(slot())
	inform("Signed out" if cleared else "Keychain unavailable. Retry sign-out.")
	if old != "" and key != "" and is_inside_tree():
		request("/auth/v1/logout?scope=local",{},old)


func restore() -> void:
	if vault == null or slot() == "" or refreshing or token != "": return
	refresh_value = vault.load_refresh(slot())
	if refresh_value != "":
		await renew()


func renew() -> void:
	if refresh_value == "" or refreshing: return
	refreshing = true
	var session := generation
	var response := await request("/auth/v1/token?grant_type=refresh_token",{"refresh_token":refresh_value})
	if session != generation: return
	refreshing = false
	if response.code == 0 or response.code >= 500 or response.code == 429:
		reconnect_after = Time.get_ticks_msec()+15000
		token = ""
		inform("Offline · retrying session")
	elif response.code == 200 and response.data is Dictionary:
		accept_session(response.data)
	else:
		sign_out()
		inform("Session expired. Sign in again.")


func _process(_delta: float) -> void:
	if refreshing or refresh_value == "": return
	var now := Time.get_ticks_msec()
	if reconnect_after > 0 and now < reconnect_after: return
	if reconnect_after > 0 or (refresh_after > 0 and now >= refresh_after):
		renew()


func accept_session(data: Dictionary) -> void:
	var id: String = data.get("user",{}).get("id","")
	if not Store.valid_id(id) or not data.has_all(["access_token","refresh_token"]):
		inform("Invalid sign-in response.")
		return
	if store.active != "" and store.current().owner != id and not store.edit({"owner":id}):
		inform("Needs attention · account mismatch")
		return
	account_id = id
	token = data.access_token
	refresh_value = data.refresh_token
	refresh_after = Time.get_ticks_msec()+1000*maxi(1,int(data.get("expires_in",3600))-90)
	reconnect_after = 0
	var remembered: bool = vault != null and slot() != "" and vault.save_refresh(slot(),refresh_value)
	signed_in.emit()
	inform("Signed in · saved in Keychain" if remembered else "Signed in · this session only")


func login(email: String,password: String) -> void:
	if key == "": return
	sign_out()
	var session := generation
	inform("Signing in…")
	var response := await request("/auth/v1/token?grant_type=password",{"email":email,"password":password})
	if session != generation: return
	if response.code == 200 and response.data is Dictionary:
		accept_session(response.data)
	else:
		inform("Sign-in failed. Check confirmation, credentials and network.")


func email_action(email: String,password: String,recovery: bool) -> void:
	if key == "" or token != "" or refreshing: return
	if not email.contains("@") or (not recovery and password.length()<MIN_PASSWORD_LENGTH):
		inform("Enter an email and a password of at least %d characters." % MIN_PASSWORD_LENGTH)
		return
	var session := generation
	var fields := {"email":email}
	if not recovery: fields.password = password
	var response := await request("/auth/v1/recover" if recovery else "/auth/v1/signup",fields)
	if session != generation: return
	if response.code < 200 or response.code >= 300:
		inform("Email request failed. Check address or retry later.")
	elif not recovery and response.data is Dictionary and response.data.has("access_token"):
		accept_session(response.data)
	else:
		inform("Check your email. Paste the unused link or code below.")


func verify_email(email: String,proof: String,recovery: bool,new_password: String) -> void:
	if key == "" or token != "" or refreshing: return
	if proof == "" or (recovery and new_password.length()<MIN_PASSWORD_LENGTH):
		inform("Enter the code or link and, for recovery, a new password.")
		return
	var kind := "recovery" if recovery else "signup"
	var args := {"type":kind}
	if proof.begins_with(URL+"/auth/v1/verify?"):
		for field in proof.split("?",true,1)[1].split("&"):
			if field.begins_with("token="): args.token_hash = field.trim_prefix("token=").uri_decode()
		if not args.has("token_hash"):
			inform("Invalid verification link.")
			return
	else:
		args.email = email
		args.token = proof
	var session := generation
	var verified := await request("/auth/v1/verify",args)
	if session != generation: return
	if verified.code != 200 or not verified.data is Dictionary or not verified.data.has("access_token"):
		inform("Invalid or expired link or code.")
		return
	if recovery:
		var result := await request("/auth/v1/user",{"password":new_password},verified.data.access_token,HTTPClient.METHOD_PUT)
		if session != generation: return
		request("/auth/v1/logout?scope=local",{},verified.data.access_token)
		inform("Password updated. Sign in." if result.code == 200 else "Could not update password.")
	else:
		accept_session(verified.data)
