class_name Packs
extends RefCounted
## CR-064: on the web the game starts with Tap Seac's basketball court alone; the page (web_shell.html) brings every other court, football pitch and street in a pack of its own while one plays. Everywhere else all of them are there from the start.
const LATER := ["music", "fb_kit", "pictures", "cast", "cast_fb", "fb_tapseac", "fb_areia", "street_tapseac", "harbor", "kuniam", "rooftop", "coloane", "fb_southshore", "fb_taipa"]          # tools/packs.py cuts them, and they come in this order
const HOME := "macau"
const CAST := ["ning", "nuno", "hoi", "teo", "sena", "lou"]          # those who came later (CR-225): "cast" is what they are and wear, "cast_fb" their football clothes
static var gone := {}                    # for tests: a pack that is not here -> how far it has come, as the page tells it

static var big := {}                     # for tests: how many bytes a pack has

static func _model(p: String) -> String: return "res://assets/ui/places_fine.jpg.import" if p == "pictures" else "res://assets/audio/music_game.ogg.import" if p == "music" else "res://assets/chars/lok_fb.skm" if p == "fb_kit" else "res://assets/chars/%s.skm" % ("lou" if p == "cast" else "lou_fb") if p.begins_with("cast") else "res://assets/fb/%s.stg" % p.substr(3) if p.begins_with("fb_") else ("res://assets/world/%s.stg" % p if p.begins_with("street_") else "res://assets/env/%s.stg" % p)
static func _s(p: String) -> float: return float(gone[p]) if gone.has(p) else (_page("s['%s']" % p) if OS.has_feature("web") else -1.0)
static func _page(what: String) -> float: var v: Variant = JavaScriptBridge.eval("Number((window.__packs || {s: {}}).%s || 0)" % what); return float(v) if v is float or v is int else 0.0
static func has(p: String) -> bool:
	if gone.has(p) and gone[p] < 2.0: return false
	if FileAccess.file_exists(_model(p)): return true
	return p in LATER and _s(p) >= 2.0 and ProjectSettings.load_resource_pack("/packs/%s.pck" % p, false) and FileAccess.file_exists(_model(p))
static func here(need: Array) -> bool: return need.all(has)
## 0 to 1 while they come; below zero when one of them could not be had
static func share(need: Array) -> float:
	var sum := 0.0
	for p: String in need:
		var s := 1.0 if has(p) else _s(p); sum += minf(s, 1.0)
		if s < 0.0: return -1.0
	return sum / maxf(need.size(), 1.0)
## Millions of bytes that have come of these, and that there are; [0, 0] when nobody knows.
static func amount(need: Array) -> Array:
	var got := 0.0; var all := 0.0
	for p: String in need: var b := float(big[p]) if big.has(p) else (_page("b['%s']" % p) if OS.has_feature("web") else 0.0); all += b; got += b * (1.0 if has(p) else clampf(_s(p), 0.0, 1.0))
	return [got / 1e6, all / 1e6]
## The first of these that is missing goes to the front, and is tried once more if it failed before.
static func want(need: Array) -> void:
	var left := need.filter(func(p: String) -> bool: return not has(p))
	if left and OS.has_feature("web"): JavaScriptBridge.eval("window.__packs && window.__packs.want('%s')" % left[0])
static func offline() -> bool: return gone.has("offline") or OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.onLine === false"))
static func or_home(court: String) -> String: return court if has(court) else HOME
static func of_match(c: Dictionary) -> Array: var fb: bool = c.get("sport", "") == "football"; return of_people(c.get("home", []) + c.get("away", []), fb) + of_ground(c)
static func of_ground(c: Dictionary) -> Array: return ["fb_kit", "fb_" + str(c.get("pitch", "areia"))] if c.get("sport", "") == "football" else [c.get("court", HOME)]
static func later_one(id: String) -> bool: return (MyPlayer.look() if id == MyPlayer.ID else id) in CAST
## What these people need, by their ids; nothing if all of them came with the game.
static func of_people(ids: Array, football := false) -> Array: return [] if not ids.any(later_one) else ["cast", "cast_fb"] if football else ["cast"]
static func of_street(place: String) -> Array:
	var P := Places.by_id(place); return [P.court if P.court != "" and "basketball" in Places.ready(place) else "fb_" + str(P.pitch)] + (["street_" + place] if Street.PLAN.has(place) else [])
