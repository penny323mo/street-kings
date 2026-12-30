class_name SaveGame
## One JSON save with a version, a checksum and two older copies. A damaged file falls back to the newer copy, then to the older one, then to defaults.
const VERSION := 3                         # 1: up to 1.0.0-rc.1. 2: two languages. 3: quick matches to 21
const COPIES := ["", ".bak", ".bak2"]      # newest first
const DEFAULTS := {
	"settings": {"music": 0.7, "sfx": 0.9, "shake": 1.0, "timing": true, "offset_ms": 0.0, "ball": "classic", "touch_size": 1.0, "touch_alpha": 0.55, "flip": false, "quality": 1, "auto_quality": true, "fps": false, "text": 1.0, "level": 1, "binds": {}, "assist": false, "fx": true, "lang": "zh"},
	"last": {"mode": 3, "me": "lok", "mates": [], "court": "macau", "time": 180, "target": 21, "off": 0, "def": 0, "std": false, "house": "", "shot": 12, "keep": false, "margin": 0, "ot": "golden", "sport": "basketball"},
	"flags": {"tutorial": false, "guard": false},
	"totals": {"games": 0, "wins": 0, "pts": 0, "fgm": 0, "fga": 0, "tpm": 0, "tpa": 0, "reb": 0, "ast": 0, "stl": 0, "blk": 0, "tov": 0, "dunk": 0, "perfect": 0, "best_pts": 0, "streak": 0, "best_streak": 0, "row_won": 0, "row_lost": 0, "row_level": 0},
	"chars": {}, "career": {}, "htc": {"best": 0}, "shoot": {"best": 0, "wins": 0, "played": 0, "level": 1}, "chem": {}, "challenges": {}, "near": {}, "clutch": {}, "duel": {}, "drill": {}, "mine": {}, "wear": {},          # accessories of each character (CR-059)
	"arts": {},                               # the skills everybody takes along and how often he has used them (CR-141): SkillBook
	"gossip": {},                             # what the neighbours have heard about each man (CR-200): Gossip
	"met": {},                                # how it went the last times against each of them (CR-198): Met
	"tops": {},                               # the most each of them has done in one match (CR-139): Tops
	"cheers": {"got": {}, "use": {}},         # and what he does after a goal and a win (CR-131): Cheers
	"told": {},                               # which buttons have been explained (CR-102): BbTips
	"fb": {},                                 # football, a part of its own (CR-057): FbCareer fills and mends it
	"world": {"me": "", "by": {}}}               # the map of Macau: who walked last, and one Journey for every character (CR-050)
static var path := "user://save.json"
static var data: Dictionary = DEFAULTS.duplicate(true)
static var status := "NEW"                 # NEW, OK, BACKUP, RESET, FUTURE
static var failed := false                 # a write did not reach the disk; the application warns and clears it

## Keeps only known keys of the right type, so an old or hand-edited save can never crash the game.
static func merge(base: Dictionary, got: Dictionary) -> Dictionary:
	var r := base.duplicate(true)
	for k in got:
		if not base.has(k):
			if base.is_empty(): r[k] = got[k]
			continue
		var a: Variant = base[k]; var b: Variant = got[k]
		if a is Dictionary and b is Dictionary: r[k] = merge(a, b)
		elif (a is float or a is int) and (b is float or b is int): r[k] = int(b) if a is int else float(b)
		elif typeof(a) == typeof(b): r[k] = b
	return r

static func encode(d: Dictionary) -> String:
	var body := JSON.stringify(d, "", true); return JSON.stringify({"v": VERSION, "sum": body.sha256_text(), "body": body})
## {ok, why, data}
static func decode(s: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(s) != OK or not j.data is Dictionary: return {"ok": false, "why": "PARSE"}
	var o: Dictionary = j.data
	if not (o.get("body") is String and o.get("sum") is String and o.get("v") is float): return {"ok": false, "why": "SHAPE"}
	if int(o.v) < 1: return {"ok": false, "why": "SHAPE"}
	if int(o.v) > VERSION: return {"ok": false, "why": "FUTURE"}
	if String(o.body).sha256_text() != o.sum: return {"ok": false, "why": "CHECKSUM"}
	var b := JSON.new()
	if b.parse(o.body) != OK or not b.data is Dictionary: return {"ok": false, "why": "PARSE"}
	return {"ok": true, "data": _carry(legal(merge(DEFAULTS, migrate(b.data, int(o.v)))), b.data)}
## Whole parts this version does not know, such as the football of a later one, are never read here but go back into the file as they came: who returns to an older version loses nothing (CR-057).
static func _carry(d: Dictionary, raw: Dictionary) -> Dictionary:
	var n := 0
	for k: Variant in raw:
		if DEFAULTS.has(k) or not raw[k] is Dictionary or String(k).length() > 16 or n >= 4 or JSON.stringify(raw[k]).length() > 1 << 16: continue
		d[k] = raw[k]; n += 1
	return d

## Brings the content of an older save up to date, one version at a time. A new version adds one step here and never changes the earlier ones.
static func migrate(d: Dictionary, from: int) -> Dictionary:
	for v in range(from, VERSION):
		match v:
			1: if d.get("settings") is Dictionary and not d.settings.has("lang"): d.settings["lang"] = "zh"       # version 1 spoke Chinese only, so its player keeps Chinese whatever the default becomes
			2: if d.get("last") is Dictionary and d.last.get("time", 180) == 180 and d.last.get("target", 11) == 11: d.last["target"] = 21       # the old default was over in 90 seconds; any other choice stays (CR-029)
	return d

## Every value inside its range and every name known, whatever a file or a code says. A bad field becomes its default; the fields around it are kept.
static func legal(d: Dictionary) -> Dictionary:
	var z := DEFAULTS; var ids: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var ways := {"music": [0, 1], "sfx": [0, 1], "shake": [0, 1], "offset_ms": [-200, 200], "touch_size": [0.8, 1.3], "touch_alpha": [0.1, 1], "quality": [0, 2], "text": [1, 1.5], "level": [0, 4]}
	for k: String in ways: if not _in(d.settings[k], ways[k][0], ways[k][1]): d.settings[k] = z.settings[k]
	if not Career.BALLS.any(func(b: Dictionary) -> bool: return b.id == d.settings.ball): d.settings.ball = z.settings.ball
	if not d.settings.lang in Tx.LANGS: d.settings.lang = z.settings.lang
	for k: Variant in d.settings.binds.keys(): if not PlayerInput.KEYS.has(k) or not _in(d.settings.binds[k], 1, 1 << 30): d.settings.binds.erase(k)
	var kinds := {"made": [TYPE_BOOL], "body": [TYPE_STRING], "traits": [TYPE_ARRAY], "style": [TYPE_FLOAT, TYPE_INT], "kit": [TYPE_FLOAT, TYPE_INT], "name": [TYPE_FLOAT, TYPE_INT]}      # values are checked by MyPlayer.saved
	for k: Variant in d.mine.keys(): if not kinds.has(k) or not typeof(d.mine[k]) in kinds[k]: d.mine.erase(k)
	ids.append(MyPlayer.ID)
	var on := {}; for k: Variant in d.wear: if k in ids: on[k] = Wear.mend(d.wear[k])
	d.wear = on; d.cheers = Cheers.mend(d.cheers, ids); d.tops = Tops.mend(d.tops, ids, Tops.BB); d.arts = SkillBook.mend(d.arts, ids); d.met = Met.mend(d.met); d.gossip = Gossip.mend(d.gossip, ids); var l: Dictionary = d.last; var span := {"mode": [1, 3], "time": [30, 1200], "target": [1, 99], "off": [0, 2], "def": [0, 2]}
	for k: String in span: if not _in(l[k], span[k][0], span[k][1]): l[k] = z.last[k]
	if not l.me in ids or l.me == MyPlayer.ID and not d.mine.get("made", false): l.me = z.last.me
	if not Career.COURT_NEED.has(l.court): l.court = z.last.court
	if not l.house in Hype.HOUSE: l.house = ""
	if not l.sport in ["basketball", "football"]: l.sport = z.last.sport
	if not int(l.shot) in RuleSet.SHOTS: l.shot = z.last.shot
	if not int(l.margin) in RuleSet.MARGINS: l.margin = z.last.margin
	if not l.ot in RuleSet.OVERTIME: l.ot = z.last.ot
	var seen := [l.me]
	for m: Variant in l.mates: if m is String and m in ids and m != MyPlayer.ID and not m in seen: seen.append(m)
	if seen.size() != l.mates.size() + 1 or seen.size() > 3: l.mates = []
	for k: String in d.totals: if not _in(d.totals[k], 0, 1e9): d.totals[k] = 0
	if not _in(d.htc.best, 0, 1e6): d.htc.best = 0
	for k: String in d.shoot: if not _in(d.shoot[k], 0, {"best": 30, "level": 4}.get(k, 1e6)): d.shoot[k] = z.shoot[k]
	var by := {}; for k: Variant in d.world.by: if k in ids and (k != MyPlayer.ID or d.mine.get("made", false)): by[k] = Journey.mend(d.world.by[k], k); by[k].who = k
	d.world = {"me": d.world.me if by.has(d.world.me) else "", "by": by}
	if not d.fb.is_empty(): d.fb = FbCareer.mend(d.fb, ids.filter(func(i: String) -> bool: return i != MyPlayer.ID or d.mine.get("made", false)))
	d.told = _known(d.told, func(k: String) -> bool: return k in Explore.WAYS or not BbTips.by_id(k).is_empty(), 1, Tips.TIMES)
	d.career = _known(d.career, func(k: String) -> bool: return k.is_valid_int() and str(int(k)) == k and int(k) >= 0 and int(k) < Career.STAGES.size(), 0, 3)
	d.challenges = _known(d.challenges, func(k: String) -> bool: return Career.CHALLENGES.any(func(c: Dictionary) -> bool: return c.id == k), 1, 1); d.near = Career.mend_near(d.near, Career.CHALLENGES, d.challenges)
	d.clutch = _known(d.clutch, func(k: String) -> bool: return not Clutch.by_id(k).is_empty(), 1, 3)
	d.drill = _known(d.drill, func(k: String) -> bool: return not BbDrill.by_id(k).is_empty(), 1, 8)          # the best of each exercise (CR-239)
	d.duel = _known(d.duel, func(k: String) -> bool: return Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == k), 1, 5)
	d.chem = _known(d.chem, func(k: String) -> bool: var p := k.split("+"); return p.size() == 2 and p[0] in ids and p[1] in ids and p[0] < p[1], 0, 99)
	for k: Variant in d.chars.keys():
		var c: Variant = d.chars[k]
		if not k in ids or not c is Dictionary: d.chars.erase(k); continue
		var up := _known(c.get("up") if c.get("up") is Dictionary else {}, func(x: String) -> bool: return x in Career.GROW, 1, Career.GROW_MAX); var used := 0
		for x: String in up: used += up[x]
		if used > Career.GROW_TOTAL: up = {}; used = 0
		var pts: int = int(c.points) if _in(c.get("points"), 0, Career.GROW_TOTAL - used) else 0; var got: int = int(c.earned) if _in(c.get("earned"), used, Career.GROW_TOTAL) else used + pts
		d.chars[k] = {"points": got - used, "earned": got, "up": up}      # every point earned is either spent or free, so unreadable training is given back
	return d
static func _in(v: Variant, lo: float, hi: float) -> bool: return (v is float or v is int) and v >= lo and v <= hi
static func _known(d: Dictionary, good: Callable, lo: int, hi: int) -> Dictionary:
	var r := {}
	for k: Variant in d: if k is String and good.call(k) and _in(d[k], lo, hi): r[k] = int(d[k])
	return r

## A save as one line of text, to move it to another address or device. Same checks as the file.
static func to_code() -> String: return "SK1." + Marshalls.raw_to_base64(encode(data).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
static func from_code(c: String) -> String:               # "" when loaded, else the reason
	c = c.strip_edges().replace(" ", "").replace("\n", "")
	if not c.begins_with("SK1.") or c.length() > 200000: return Tx.s("code.not")
	var raw := Marshalls.base64_to_raw(c.substr(4)) if c.length() % 4 == 0 and c.length() > 40 else PackedByteArray()
	if raw.size() < 20 or raw[0] != 0x1f or raw[1] != 0x8b: return Tx.s("code.broken")
	var size := raw.decode_u32(raw.size() - 4)               # gzip ends with the length of its content. decompress_dynamic() never returns when the data stops early, so the length is given
	if size < 1 or size > 1 << 20: return Tx.s("code.broken")
	var r := decode(raw.decompress(size, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not r.ok: return Tx.s("code.newer") if r.why == "FUTURE" else Tx.s("code.broken")
	var was := data; var st := status; data = r.data; status = "OK"
	if st == "FUTURE" and FileAccess.file_exists(path): DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".newer"))
	if store(): return ""
	data = was; status = st; failed = false; return Tx.s("code.unwritten")

static func load_all() -> void:
	data = DEFAULTS.duplicate(true); status = "NEW"
	var seen := false
	for p: String in COPIES.map(func(x: String) -> String: return path + x):
		if not FileAccess.file_exists(p): continue
		seen = true
		var r := decode(FileAccess.get_file_as_string(p))
		if r.ok: data = r.data; status = "OK" if p == path else "BACKUP"; return
		if r.why == "FUTURE": status = "FUTURE"; return
	if seen:
		status = "RESET"                    # keep the damaged file for diagnosis instead of overwriting it
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".damaged"))

## False when nothing was written. Real failures also raise the flag "failed", so no caller can lose progress in silence.
static func store() -> bool:
	if status == "FUTURE": return false     # written by a newer version: never overwrite
	var done := _write(); failed = not done; return done
static func _good(p: String) -> bool: return FileAccess.file_exists(p) and decode(FileAccess.get_file_as_string(p)).ok
static func _write() -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(encode(data)); f.close()
	if not decode(FileAccess.get_file_as_string(path + ".tmp")).ok: return false
	var d := DirAccess.open(path.get_base_dir())
	if _good(path):                         # only readable files move down, so a damaged one never pushes out a good copy
		if _good(path + ".bak"): d.rename(path + ".bak", path + ".bak2")
		d.rename(path, path + ".bak")
	return d.rename(path + ".tmp", path) == OK
