extends RefCounted

static var settings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/history/policy.json"))
