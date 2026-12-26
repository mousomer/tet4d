extends "res://scripts/history/api_transport.gd"

# The ordinary build's direct provider path, kept until its cutover to v1 is
# approved. Everything that knows this provider stays in this directory.
static var settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/history/provider/provider.json"))
const PUBLIC_KEY_RESOURCE := "../Resources/tet4d-public.txt"
var endpoint: String = "https://%s.supabase.co" % settings.project
var key := ""


func _init() -> void:
	if OS.get_environment("TET4D_DEV_URL") == settings.local_address:
		endpoint = settings.local_address
	key = OS.get_environment("TET4D_DEV_PUBLISHABLE_KEY")
	if key == "" and OS.has_feature("macos") and not OS.has_feature("editor"):
		var resource := OS.get_executable_path().get_base_dir().path_join(PUBLIC_KEY_RESOURCE)
		if FileAccess.file_exists(resource):
			key = FileAccess.get_file_as_string(resource).strip_edges()
	if not key.begins_with(settings.key_prefix):
		key = ""


func available() -> bool:
	return key != ""


func storage_scope() -> String:
	return "local" if endpoint.begins_with("http://") else settings.project


func request(route: String, data: Dictionary, bearer := "", method := HTTPClient.METHOD_POST) -> Dictionary:
	var headers := PackedStringArray(["apikey: "+key])
	if bearer != "": headers.append("Authorization: Bearer "+bearer)
	return await exchange(endpoint+route,method,headers,data)


static func session_of(data: Variant) -> Variant:
	if not data is Dictionary or not data.has("access_token"): return null
	var user = data.get("user")
	return {"player":user.get("id","") if user is Dictionary else "","token":data.access_token,
		"renewal":data.get("refresh_token",""),"expires_in":data.get("expires_in",0)}


func with_session(result: Dictionary) -> Dictionary:
	return reply(result.code,session_of(result.data))


func sign_in(email: String, password: String) -> Dictionary:
	return with_session(await request("/auth/v1/token?grant_type=password",{"email":email,"password":password}))


func renew(renewal: String) -> Dictionary:
	return with_session(await request("/auth/v1/token?grant_type=refresh_token",{"refresh_token":renewal}))


func sign_out(token: String) -> void:
	await request("/auth/v1/logout?scope=local",{},token)


func register(email: String, password: String) -> Dictionary:
	return with_session(await request("/auth/v1/signup",{"email":email,"password":password}))


func request_recovery(email: String) -> Dictionary:
	return reply((await request("/auth/v1/recover",{"email":email})).code)


# Accepts the mailed code or the complete mailed link. Status 400 means a foreign link.
func verify(email: String, proof: String, recovery: bool) -> Dictionary:
	var args := {"type":"recovery" if recovery else "signup"}
	if proof.begins_with(endpoint+"/auth/v1/verify?"):
		for field in proof.split("?",true,1)[1].split("&"):
			if field.begins_with("token="): args.token_hash = field.trim_prefix("token=").uri_decode()
		if not args.has("token_hash"): return reply(400)
	else:
		args.email = email
		args.token = proof
	return with_session(await request("/auth/v1/verify",args))


func replace_password(password: String, token: String) -> bool:
	return (await request("/auth/v1/user",{"password":password},token,HTTPClient.METHOD_PUT)).code == 200


func delete_account(token: String) -> bool:
	var result := await request("/functions/v1/delete-own-account",{"confirmation":"DELETE"},token)
	return result.code == 200 and result.data is Dictionary and result.data.get("deleted") == true


func change_history(operation: String, data: Dictionary, token: String) -> Dictionary:
	var args := {"operation":operation}
	for field in data:
		args[{"record_id":"item_id","day":"day_utc","revision":"version_no","active_ms":"duration_ms"}.get(field,field)] = data[field]
	return await request("/rest/v1/rpc/history_sync",args,token)
