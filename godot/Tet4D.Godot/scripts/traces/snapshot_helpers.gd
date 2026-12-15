extends RefCounted


static func nested_value(source, path: Array, default_value = null):
	var current = source
	for key in path:
		if current is Dictionary and current.has(key):
			current = current[key]
		else:
			return default_value
	return current


static func append_cell(
	target: Array,
	label: String,
	color_id: int,
	metadata: Dictionary,
	locked: bool
) -> void:
	var position_value: Variant = metadata.get("position", [])
	var position: Array = _cell_position(position_value)
	if position.is_empty():
		return
	var cell_payload := metadata.duplicate(true)
	cell_payload["label"] = label
	cell_payload["color_id"] = color_id
	cell_payload["position"] = position.duplicate()
	cell_payload["locked"] = locked
	for key in ["entity_id", "cell_id", "id"]:
		if metadata.has(key):
			cell_payload["entity_id"] = metadata.get(key)
			break
	target.append(cell_payload)


static func _cell_position(value: Variant) -> Array:
	if value is Array:
		return value
	if value is Dictionary:
		for key in ["position", "coord", "cell", "coords"]:
			var nested: Variant = value.get(key, [])
			if nested is Array:
				return nested
	return []


static func append_marker(target: Array, kind: String, label: String, position: Array) -> void:
	if position.is_empty():
		return
	target.append(
		{
			"kind": kind,
			"label": label,
			"position": position.duplicate(),
		}
	)


static func kv_lines(pairs: Array) -> Array:
	var lines: Array = []
	for pair in pairs:
		if pair.size() < 2:
			continue
		lines.append("%s: %s" % [pair[0], pair[1]])
	return lines


static func summary_of(value) -> String:
	if value == null:
		return "null"
	if value is Dictionary or value is Array:
		return JSON.stringify(value)
	return str(value)
