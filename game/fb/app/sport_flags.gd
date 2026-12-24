class_name SportFlags
extends RefCounted
## Football stays out of the released game until it is ready (ADR-017): it is on in debug runs and in builds made with "tools/build.py web football".
static var known := -1
static func football() -> bool:
	if known < 0: known = int(OS.has_feature("football") or OS.is_debug_build() or _built_with())
	return known == 1
static func _built_with() -> bool:
	var i: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json")) if FileAccess.file_exists("res://build_info.json") else null
	return i is Dictionary and i.get("football", false) == true
