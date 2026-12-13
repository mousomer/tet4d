extends RefCounted


static func load_config(bundle_root: String) -> Dictionary:
	return read_json("%s/config/tet4d_config_bundle.json" % bundle_root, true)


static func read_json(path: String, allow_missing: bool = false) -> Dictionary:
	if not FileAccess.file_exists(path):
		if allow_missing:
			return {"ok": true, "value": {}}
		return {"ok": false, "error": "Missing JSON file: %s" % path}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Failed to open JSON file: %s" % path}
	var parser := JSON.new()
	var text := file.get_as_text()
	var parse_status := parser.parse(text)
	if parse_status != OK:
		return {
			"ok": false,
			"error": "Failed to parse %s: %s at line %d" % [
				path,
				parser.get_error_message(),
				parser.get_error_line(),
			],
		}
	return {"ok": true, "value": parser.data}
