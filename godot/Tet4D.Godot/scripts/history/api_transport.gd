extends Node

# One JSON request. Status 0 means no reply, so callers can keep offline work.
var timeout_seconds := 12.0


func exchange(url: String, method: int, headers: PackedStringArray, data: Variant) -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = timeout_seconds
	http.max_redirects = 0
	headers.append("Content-Type: application/json")
	var result := {"code":0,"data":null}
	if http.request(url,headers,method,JSON.stringify(data) if data != null else "") == OK:
		var response: Array = await http.request_completed
		if response[0] == HTTPRequest.RESULT_SUCCESS:
			result.code = response[1]
			var parsed := JSON.new()
			if parsed.parse(response[3].get_string_from_utf8()) == OK:
				result.data = parsed.data
	http.queue_free()
	return result


static func reply(code: int, data: Variant = null) -> Dictionary:
	return {"code":code,"data":data}
