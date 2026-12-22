class_name MyPlayer
## The player's own character (docs/01A §4-5): body, playing style, up to four traits, kit colour and name.
## Every combination has the same rating budget; growth is earned in matches and never sold.
const ID := "me"
const BUDGET := 1100
const SKILLS := ["handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const BODY := ["speed", "accel", "agility", "strength", "vertical"]       # fixed by the chosen body
const STYLES := [
	{"id": "all", "t": "全能", "d": "攻守平均", "w": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.9, 1.0, 1.0, 0.9, 1.0]},
	{"id": "maker", "t": "組織", "d": "運球、傳球突出", "w": [1.20, 1.22, 1.10, 1.04, 1.06, 1.14, 0.60, 1.02, 1.12, 0.62, 0.80]},
	{"id": "shooter", "t": "射手", "d": "中投、三分突出", "w": [1.02, 0.96, 1.06, 1.30, 1.36, 0.96, 0.64, 0.90, 0.92, 0.70, 0.86]},
	{"id": "slasher", "t": "切入", "d": "上籃、入樽突出", "w": [1.10, 0.88, 1.06, 0.92, 0.80, 1.28, 1.28, 0.92, 0.90, 0.82, 0.92]},
	{"id": "stopper", "t": "鐵閘", "d": "防守、籃板突出", "w": [0.78, 0.84, 0.94, 0.86, 0.80, 0.94, 0.94, 1.30, 1.14, 1.26, 1.26]}]
## Traits trade one strength for one weakness, point for point.
const TRAITS := [
	{"id": "deep", "t": "長程炮", "up": "three", "dn": "layup", "n": 6}, {"id": "mid", "t": "中距大師", "up": "mid", "dn": "three", "n": 6}, {"id": "rim", "t": "破框手", "up": "dunk", "dn": "mid", "n": 7},
	{"id": "glue", "t": "黐手", "up": "handle", "dn": "strength", "n": 6}, {"id": "eyes", "t": "後腦有眼", "up": "passing", "dn": "dunk", "n": 7}, {"id": "lock", "t": "鎖匠", "up": "defense", "dn": "passing", "n": 6},
	{"id": "thief", "t": "三隻手", "up": "steal", "dn": "block", "n": 8}, {"id": "tower", "t": "守框者", "up": "block", "dn": "handle", "n": 7}, {"id": "glass", "t": "籃板狂", "up": "rebound", "dn": "speed", "n": 5}, {"id": "bolt", "t": "閃電步", "up": "speed", "dn": "rebound", "n": 5}]
const NAMES := ["阿傑", "小雨", "阿星", "阿翹", "大文", "子晴", "阿風", "樂樂", "阿海", "小林", "阿豪", "思思"]
const KITS := [["原色", -1.0, 1.0, 1.0], ["海藍", 0.58, 1.0, 1.0], ["森綠", 0.36, 0.9, 0.9], ["紫電", 0.76, 1.0, 1.0], ["櫻紅", 0.95, 1.0, 1.0], ["檸黃", 0.13, 1.0, 1.1], ["黑白", -1.0, 0.0, 0.95]]      # name, hue, saturation, value
const HUE := {"lok": 0.49, "mika": 0.64, "rocco": 0.01, "imani": 0.06, "chiu": 0.59, "bao": 0.70}        # main hue of each printed kit
const DEFAULT := {"made": false, "body": "lok", "style": 0, "traits": [], "kit": 1, "name": 0}

static func saved() -> Dictionary:                       # always a legal character, whatever the save file says
	var s: Dictionary = SaveGame.data.mine; var r := DEFAULT.duplicate(true); r.made = made()
	if Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == s.get("body", "")): r.body = s.body
	r.style = clampi(_int(s, "style", 0), 0, STYLES.size() - 1); r.kit = clampi(_int(s, "kit", 1), 0, KITS.size() - 1); r.name = clampi(_int(s, "name", 0), 0, NAMES.size() - 1)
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
	r.id = ID; r.look = s.body; r.name = NAMES[s.name]; r.en = "ME"; r.tag = st.t + "：" + st.d; r.ai = {"pass": 0.0, "shoot": 0.0, "gamble": 0.0, "hustle": 0.3, "risk": 0.0}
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
	return r
static func total(r: Dictionary) -> int:
	var n := 0
	for k: String in Roster.KEYS: n += int(r[k])
	return n
