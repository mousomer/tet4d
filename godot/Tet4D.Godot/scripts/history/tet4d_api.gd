extends "res://scripts/history/api_transport.gd"

# Client of backend/contract/v1.json. The address is its only configuration.
# Account services return {"player","token","renewal","expires_in"}, as opaque values.
const Policy = preload("res://scripts/history/history_policy.gd")
const PILOT_VARIABLE := "TET4D_SYNTHETIC_SCHOOL"
const ADDRESS_VARIABLE := "TET4D_API_URL"
const OPERATIONS := {
	"sendChallenge":"/challenges", "register":"/registrations", "signIn":"/sessions",
	"renewSession":"/sessions/renewal", "signOut":"/sessions/sign-out",
	"recoverByEmail":"/recoveries", "redeemTicket":"/ticket-redemptions",
	"setUploads":"/account/upload-preference", "convertAccount":"/account/conversion",
	"deleteAccount":"/account/deletion", "createClass":"/classes", "closeClass":"/classes/closure",
	"issueTicket":"/classes/reset-tickets", "uploadRecord":"/history/uploads",
	"deleteRecord":"/history/record-deletions", "deleteProfile":"/history/profile-deletions",
	"putTotals":"/history/totals",
}
var address := configured_address()


# Plain HTTP is for this machine only. Other hosts must be listed in policy.json.
static func configured_address() -> String:
	var rules: Dictionary = Policy.settings.api
	var value := OS.get_environment(ADDRESS_VARIABLE) if OS.has_environment(ADDRESS_VARIABLE) else str(rules.address)
	var parts := RegEx.create_from_string("^(https?)://([a-z0-9.-]+)(:[0-9]{1,5})?(/[A-Za-z0-9._/-]*)?$").search(value)
	if parts == null: return ""
	var local: bool = parts.get_string(2) in ["127.0.0.1","localhost"]
	if not local and (parts.get_string(1) != "https" or parts.get_string(2) not in rules.hosts): return ""
	return value.trim_suffix("/")


static func pilot_enabled() -> bool:
	return OS.get_environment(PILOT_VARIABLE) == "1" and configured_address() != ""


func available() -> bool:
	return address != ""


func storage_scope() -> String:
	return address


func run(operation: String, data := {}, token := "", attempt := "") -> Dictionary:
	var headers := PackedStringArray()
	if token != "": headers.append("Authorization: Bearer "+token)
	if attempt != "": headers.append("Idempotency-Key: "+attempt)
	return await exchange(address+"/v1"+OPERATIONS[operation],HTTPClient.METHOD_POST,headers,data)


static func session_of(data: Variant) -> Variant:
	if not data is Dictionary or not data.get("session") is Dictionary or not data.get("account") is Dictionary: return null
	var session: Dictionary = data.session
	return {"player":data.account.get("player_id",""),"token":session.get("token",""),
		"renewal":session.get("renewal",""),"expires_in":session.get("expires_in",0)}


func renew(renewal: String) -> Dictionary:
	var result := await run("renewSession",{"renewal":renewal})
	return reply(result.code,session_of(result.data))


func sign_out(token: String) -> void:
	await run("signOut",{},token)


func delete_account(token: String) -> bool:
	return (await run("deleteAccount",{"confirmation":"DELETE"},token)).code == 200


# The acknowledgement is what the queue compares: a receipt, a revision or "deleted".
func change_history(operation: String, data: Dictionary, token: String) -> Dictionary:
	var result := await run({"upload":"uploadRecord","totals":"putTotals","delete_record":"deleteRecord",
		"delete_profile":"deleteProfile"}[operation],data,token)
	if result.code != 200 or not result.data is Dictionary: return reply(result.code)
	match operation:
		"upload": return reply(200,result.data.get("receipt",""))
		"totals": return reply(200,str(int(result.data.get("revision",0))))
	return reply(200,"deleted" if result.data.get("deleted") == true else "")
