class_name SportFlags
extends RefCounted
## Football stays out of the released game until it is ready (ADR-017).
static func football() -> bool: return OS.has_feature("football") or OS.is_debug_build()
