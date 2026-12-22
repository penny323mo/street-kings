class_name SaveGame
## One JSON save with a version, a checksum and a backup copy. A damaged file falls back to the backup, then to defaults.
const VERSION := 1
const DEFAULTS := {
	"settings": {"music": 0.7, "sfx": 0.9, "shake": 1.0, "timing": true, "offset_ms": 0.0, "ball": "classic", "touch_size": 1.0, "touch_alpha": 0.55, "flip": false, "quality": 1, "fps": false, "text": 1.0, "level": 1, "binds": {}},
	"last": {"mode": 3, "me": "lok", "mates": [], "court": "macau", "time": 180, "target": 11, "off": 0, "def": 0},
	"flags": {"tutorial": false},
	"totals": {"games": 0, "wins": 0, "pts": 0, "fgm": 0, "fga": 0, "tpm": 0, "tpa": 0, "reb": 0, "ast": 0, "stl": 0, "blk": 0, "tov": 0, "dunk": 0, "perfect": 0, "best_pts": 0, "streak": 0, "best_streak": 0},
	"chars": {}, "career": {}, "htc": {"best": 0}, "chem": {}, "challenges": {}}
static var path := "user://save.json"
static var data: Dictionary = DEFAULTS.duplicate(true)
static var status := "NEW"                 # NEW, OK, BACKUP, RESET, FUTURE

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
	if int(o.v) > VERSION: return {"ok": false, "why": "FUTURE"}
	if String(o.body).sha256_text() != o.sum: return {"ok": false, "why": "CHECKSUM"}
	var b := JSON.new()
	if b.parse(o.body) != OK or not b.data is Dictionary: return {"ok": false, "why": "PARSE"}
	return {"ok": true, "data": merge(DEFAULTS, b.data)}

static func load_all() -> void:
	data = DEFAULTS.duplicate(true); status = "NEW"
	var seen := false
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p): continue
		seen = true
		var r := decode(FileAccess.get_file_as_string(p))
		if r.ok: data = r.data; status = "OK" if p == path else "BACKUP"; return
		if r.why == "FUTURE": status = "FUTURE"; return
	if seen:
		status = "RESET"                    # keep the damaged file for diagnosis instead of overwriting it
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".damaged"))

static func store() -> bool:
	if status == "FUTURE": return false     # written by a newer version: never overwrite
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(encode(data)); f.close()
	if not decode(FileAccess.get_file_as_string(path + ".tmp")).ok: return false
	var d := DirAccess.open(path.get_base_dir())
	if FileAccess.file_exists(path) and decode(FileAccess.get_file_as_string(path)).ok: d.rename(path, path + ".bak")
	return d.rename(path + ".tmp", path) == OK
