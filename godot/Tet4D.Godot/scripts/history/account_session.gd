extends Node

const Policy = preload("res://scripts/history/history_policy.gd")
static var policy: Dictionary = Policy.settings.auth
const Store = preload("res://scripts/history/player_store.gd")
const Tet4DApi = preload("res://scripts/history/tet4d_api.gd")
const ProviderApi = preload("res://scripts/history/provider/provider_api.gd")
signal updated
var store
var account_id := ""
var token := ""
var generation := 0
var message := ""
var school_mode := false
var api
var vault
var refreshing := false
var refresh_after := 0
var reconnect_after := 0
var refresh_value := ""


func setup(model) -> void:
	store = model
	if api == null:
		api = (Tet4DApi if school_mode else ProviderApi).new()
	api.timeout_seconds = policy.timeout_seconds
	add_child(api)
	store.changing.connect(func(_profile,discard):
		if not discard: sign_out())
	if not school_mode and available() and ClassDB.class_exists("Tet4DSession"):
		vault = ClassDB.instantiate("Tet4DSession")
		vault.configure(api.storage_scope())
		call_deferred("restore")


func available() -> bool:
	return api != null and api.available()


func bound() -> bool:
	return account_id != "" and store.current().get("owner","") == account_id and token != ""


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
	if old != "" and available() and is_inside_tree():
		api.sign_out(old)


func restore() -> void:
	if vault == null or slot() == "" or refreshing or token != "": return
	refresh_value = vault.load_refresh(slot())
	if refresh_value != "":
		await renew()


func renew() -> void:
	if refresh_value == "" or refreshing: return
	refreshing = true
	var session := generation
	var response: Dictionary = await api.renew(refresh_value)
	if session != generation: return
	refreshing = false
	if response.code == 0 or response.code >= 500 or response.code == 429:
		reconnect_after = Time.get_ticks_msec()+int(policy.reconnect_ms)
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
	var id := str(data.get("player",""))
	if not Store.valid_id(id) or str(data.get("token","")) == "" or str(data.get("renewal","")) == "":
		inform("Invalid sign-in response.")
		return
	if store.active != "" and store.current().owner != id and not store.edit({"owner":id}):
		inform("Needs attention · account mismatch")
		return
	account_id = id
	token = data.token
	refresh_value = data.renewal
	refresh_after = Time.get_ticks_msec()+1000*maxi(1,int(data.get("expires_in",policy.expiry_seconds))-int(policy.renewal_margin_seconds))
	reconnect_after = 0
	var remembered: bool = vault != null and slot() != "" and vault.save_refresh(slot(),refresh_value)
	signed_in.emit()
	inform("Signed in · saved in Keychain" if remembered else "Signed in · this session only")


func login(email: String,password: String) -> void:
	if not available(): return
	sign_out()
	var session := generation
	inform("Signing in…")
	var response: Dictionary = await api.sign_in(email,password)
	if session != generation: return
	if response.code == 200 and response.data is Dictionary:
		accept_session(response.data)
	else:
		inform("Sign-in failed. Check confirmation, credentials and network.")


func email_action(email: String,password: String,recovery: bool) -> void:
	if not available() or token != "" or refreshing: return
	if not email.contains("@") or (not recovery and password.length()<policy.password_length):
		inform("Enter an email and a password of at least %d characters." % policy.password_length)
		return
	var session := generation
	var response: Dictionary = await (api.request_recovery(email) if recovery else api.register(email,password))
	if session != generation: return
	if response.code < 200 or response.code >= 300:
		inform("Email request failed. Check address or retry later.")
	elif not recovery and response.data is Dictionary:
		accept_session(response.data)
	else:
		inform("Check your email. Paste the unused link or code below.")


func verify_email(email: String,proof: String,recovery: bool,new_password: String) -> void:
	if not available() or token != "" or refreshing: return
	if proof == "" or (recovery and new_password.length()<policy.password_length):
		inform("Enter the code or link and, for recovery, a new password.")
		return
	var session := generation
	var verified: Dictionary = await api.verify(email,proof,recovery)
	if session != generation: return
	if verified.code != 200 or not verified.data is Dictionary:
		inform("Invalid or expired link or code.")
		return
	if recovery:
		var changed: bool = await api.replace_password(new_password,verified.data.token)
		if session != generation: return
		api.sign_out(verified.data.token)
		inform("Password updated. Sign in." if changed else "Could not update password.")
	else:
		accept_session(verified.data)
