class_name MyPlayer
## The player's own character (docs/01A §4-5): body, playing style, up to four traits, kit colour and name.
## Text is in text.gd. Every combination has the same rating budget; growth is earned in matches and never sold.
const ID := "me"
const BUDGET := 1100
const SKILLS := ["handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const BODY := ["speed", "accel", "agility", "strength", "vertical"]       # fixed by the chosen body
const STYLES := [
	{"id": "all", "w": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.9, 1.0, 1.0, 0.9, 1.0]},
	{"id": "maker", "w": [1.20, 1.22, 1.10, 1.04, 1.06, 1.14, 0.60, 1.02, 1.12, 0.62, 0.80]},
	{"id": "shooter", "w": [1.02, 0.96, 1.06, 1.30, 1.36, 0.96, 0.64, 0.90, 0.92, 0.70, 0.86]},
	{"id": "slasher", "w": [1.12, 0.88, 1.06, 0.94, 0.88, 1.26, 1.20, 1.00, 0.92, 0.74, 0.88]},
	{"id": "stopper", "w": [0.82, 0.86, 0.94, 0.90, 0.94, 1.06, 0.98, 1.28, 1.08, 1.18, 1.22]}]
## Traits trade one strength for one weakness, point for point.
const TRAITS := [
	{"id": "deep", "up": "three", "dn": "layup", "n": 6}, {"id": "mid", "up": "mid", "dn": "three", "n": 6}, {"id": "rim", "up": "dunk", "dn": "mid", "n": 7},
	{"id": "glue", "up": "handle", "dn": "strength", "n": 6}, {"id": "eyes", "up": "passing", "dn": "dunk", "n": 7}, {"id": "lock", "up": "defense", "dn": "passing", "n": 6},
	{"id": "thief", "up": "steal", "dn": "block", "n": 8}, {"id": "tower", "up": "block", "dn": "handle", "n": 7}, {"id": "glass", "up": "rebound", "dn": "speed", "n": 5}, {"id": "bolt", "up": "speed", "dn": "rebound", "n": 5}]
const NAME_N := 12                         # names in text.gd: name.0 to name.11
static var NAMES: Array:
	get: return Tx.row("name.", range(NAME_N))
const KITS := [["plain", -1.0, 1.0, 1.0], ["sea", 0.58, 1.0, 1.0], ["forest", 0.36, 0.9, 0.9], ["violet", 0.76, 1.0, 1.0], ["cherry", 0.95, 1.0, 1.0], ["lemon", 0.13, 1.0, 1.1], ["mono", -1.0, 0.0, 0.95]]      # id, hue, saturation, value
const HUE := {"lok": 0.49, "mika": 0.64, "rocco": 0.01, "imani": 0.06, "chiu": 0.59, "bao": 0.70, "ning": 0.41, "nuno": 0.94, "hoi": 0.55, "teo": 0.20, "sena": 0.91, "lou": 0.11}        # main hue of each printed kit
const DEFAULT := {"made": false, "body": "lok", "style": 0, "traits": [], "kit": 1, "name": 0}

static func saved() -> Dictionary:                       # always a legal character, whatever the save file says
	var s: Dictionary = SaveGame.data.mine; var r := DEFAULT.duplicate(true); r.made = made()
	if Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == s.get("body", "")): r.body = s.body
	r.style = clampi(_int(s, "style", 0), 0, STYLES.size() - 1); r.kit = clampi(_int(s, "kit", 1), 0, KITS.size() - 1); r.name = clampi(_int(s, "name", 0), 0, NAME_N - 1)
	var tr: Variant = s.get("traits", [])
	if tr is Array: for t: Variant in tr: if t is String and TRAITS.any(func(x: Dictionary) -> bool: return x.id == t) and not t in r.traits and r.traits.size() < 4: r.traits.append(t)
	return r
static func made() -> bool: var v: Variant = SaveGame.data.mine.get("made", false); return v is bool and v
static func look() -> String: return saved().body
static func _int(s: Dictionary, k: String, d: int) -> int: var v: Variant = s.get(k, d); return int(v) if v is float or v is int else d
static func kit() -> Vector3:                            # hue turn, saturation, value for the toon shader
	var s := saved(); var k: Array = KITS[s.kit]; return Vector3(0.0 if k[1] < 0.0 else fposmod(k[1] - HUE[s.body], 1.0), k[2], k[3])
static func data(s := saved()) -> Dictionary:
	var b := Roster.by_id(s.body); var r: Dictionary = b.duplicate(true); var st: Dictionary = STYLES[s.style]
	r.id = ID; r.look = s.body; r.name = title(s); r.en = "ME"; r.ai = {"pass": 0.0, "shoot": 0.0, "gamble": 0.0, "hustle": 0.3, "risk": 0.0}
	var left := BUDGET
	for k: String in BODY: left -= int(b[k])
	# half the body's own talent, half the style, then exact to the point
	var w := []; var tot := 0.0
	for i in SKILLS.size(): w.append((0.45 * float(b[SKILLS[i]]) + 38.0) * st.w[i]); tot += w[i]
	for i in SKILLS.size(): r[SKILLS[i]] = clampi(roundi(w[i] / tot * left), 25, 92)
	for t: String in s.traits:
		for x: Dictionary in TRAITS: if x.id == t: var n: int = mini(x.n, mini(99 - r[x.up], r[x.dn] - 25)); r[x.up] += n; r[x.dn] -= n
	var miss := BUDGET - total(r); var i := 0
	while miss != 0 and i < 2000:
		var k: String = SKILLS[i % SKILLS.size()]; var d := signi(miss); i += 1
		if r[k] + d >= 25 and r[k] + d <= 95: r[k] += d; miss -= d
	var best := 0.0                                    # his signature move follows his strongest side
	for q: Array in [["rain", (r.three + r.mid) / 2.0], ["phantom", (r.handle + r.speed) / 2.0], ["gift", r.passing + 0.0], ["sky", (r.dunk + r.vertical) / 2.0], ["bull", (r.strength + r.layup) / 2.0], ["quake", (r.block + r.rebound) / 2.0]]: if q[1] > best: best = q[1]; r.ult = q[0]
	return r
static func title(s := saved()) -> String: return Tx.s("name." + str(s.name))
static func tag(s := saved()) -> String: var id: String = STYLES[s.style].id; return Tx.s("mine.tag", [Tx.s("style_t." + id), Tx.s("style_d." + id)])
static func total(r: Dictionary) -> int:
	var n := 0
	for k: String in Roster.KEYS: n += int(r[k])
	return n
