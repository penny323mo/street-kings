class_name Packs
extends RefCounted
## CR-064: on the web the game starts with Tap Seac alone; the page (web_shell.html) brings every other court in a pack of its own while one plays. Everywhere else all of them are there from the start.
const LATER := ["harbor", "kuniam", "rooftop", "coloane"]          # tools/packs.py cuts them
const HOME := "macau"
static var gone := {}                    # for tests: a court that is not here -> how far it has come, as the page tells it

static func _s(court: String) -> float: return float(gone[court]) if gone.has(court) else (_page("s['%s']" % court) if OS.has_feature("web") else -1.0)
static func _page(what: String) -> float: var v: Variant = JavaScriptBridge.eval("Number((window.__packs || {s: {}}).%s || 0)" % what); return float(v) if v is float or v is int else 0.0
static func has(court: String) -> bool:
	if gone.has(court) and gone[court] < 2.0: return false
	if FileAccess.file_exists("res://assets/env/%s.stg" % court): return true
	return court in LATER and _s(court) >= 2.0 and ProjectSettings.load_resource_pack("/packs/%s.pck" % court, false) and FileAccess.file_exists("res://assets/env/%s.stg" % court)
## 0 to 1 while it comes; below zero when it could not be had
static func share(court: String) -> float: return minf(_s(court), 1.0)
## This one first, and once more if it failed before.
static func want(court: String) -> void: if OS.has_feature("web"): JavaScriptBridge.eval("window.__packs && window.__packs.want('%s')" % court)
static func offline() -> bool: return gone.has("offline") or OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.onLine === false"))
static func or_home(court: String) -> String: return court if has(court) else HOME
