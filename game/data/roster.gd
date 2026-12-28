class_name Roster
## Original characters (docs/01A §6). Ratings 25-99, 60 = decent street player. Names and descriptions are in text.gd (title, tag).
const KEYS := ["speed", "accel", "agility", "strength", "vertical", "handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const LIST: Array[Dictionary] = [
	{"id": "lok", "ult": "phantom", "en": "LOK", "pos": "PG", "num": 7, "height": 1.78, "mass": 73, "wingspan": 1.82, "speed": 93, "accel": 95, "agility": 88, "strength": 40, "vertical": 68, "handle": 96, "passing": 95, "control": 85, "mid": 84, "three": 84, "layup": 88, "dunk": 30, "defense": 85, "steal": 86, "block": 30, "rebound": 46,
		"ai": {"pass": 0.6, "shoot": 0.0, "gamble": 0.4, "hustle": 0.2, "risk": 0.2}, "color": Color("1fb5a8")},
	{"id": "mika", "ult": "rain", "en": "MIKA", "pos": "SG", "num": 23, "height": 1.80, "mass": 70, "wingspan": 1.83, "speed": 88, "accel": 91, "agility": 91, "strength": 46, "vertical": 60, "handle": 90, "passing": 70, "control": 87, "mid": 91, "three": 92, "layup": 83, "dunk": 28, "defense": 82, "steal": 82, "block": 34, "rebound": 44,
		"ai": {"pass": 0.0, "shoot": 0.6, "gamble": -0.2, "hustle": 0.0, "risk": 0.0}, "color": Color("f2c14e")},
	{"id": "rocco", "ult": "bull", "en": "ROCCO", "pos": "SF", "num": 44, "height": 1.95, "mass": 94, "wingspan": 2.02, "speed": 74, "accel": 72, "agility": 70, "strength": 88, "vertical": 68, "handle": 60, "passing": 52, "control": 68, "mid": 60, "three": 54, "layup": 69, "dunk": 67, "defense": 85, "steal": 85, "block": 58, "rebound": 58,
		"ai": {"pass": -0.2, "shoot": 0.2, "gamble": 0.2, "hustle": 0.6, "risk": 0.3}, "color": Color("d8483e")},
	{"id": "imani", "ult": "sky", "en": "IMANI", "pos": "SF", "num": 11, "height": 1.90, "mass": 82, "wingspan": 2.02, "speed": 86, "accel": 86, "agility": 75, "strength": 60, "vertical": 97, "handle": 72, "passing": 56, "control": 79, "mid": 67, "three": 55, "layup": 90, "dunk": 94, "defense": 78, "steal": 58, "block": 80, "rebound": 86,
		"ai": {"pass": 0.2, "shoot": -0.1, "gamble": 0.0, "hustle": 0.8, "risk": 0.0}, "color": Color("f27a1a")},
	{"id": "chiu", "ult": "gift", "en": "CHIU", "pos": "PF", "num": 30, "height": 2.03, "mass": 108, "wingspan": 2.10, "speed": 58, "accel": 60, "agility": 60, "strength": 85, "vertical": 52, "handle": 62, "passing": 89, "control": 86, "mid": 86, "three": 66, "layup": 82, "dunk": 56, "defense": 79, "steal": 47, "block": 66, "rebound": 75,
		"ai": {"pass": 0.4, "shoot": -0.1, "gamble": -0.4, "hustle": 0.3, "risk": -0.5}, "color": Color("3f7fd1")},
	{"id": "bao", "ult": "quake", "en": "BAO", "pos": "C", "num": 55, "height": 2.11, "mass": 119, "wingspan": 2.24, "speed": 46, "accel": 48, "agility": 44, "strength": 97, "vertical": 58, "handle": 38, "passing": 58, "control": 72, "mid": 44, "three": 28, "layup": 78, "dunk": 90, "defense": 66, "steal": 36, "block": 93, "rebound": 83,
		"ai": {"pass": 0.0, "shoot": -0.3, "gamble": -0.6, "hustle": 0.2, "risk": -0.4}, "color": Color("7a5bd0")},
	{"id": "ning", "ult": "shadow", "en": "NING", "pos": "PG", "num": 8, "height": 1.70, "mass": 61, "wingspan": 1.76, "speed": 95, "accel": 96, "agility": 94, "strength": 38, "vertical": 64, "handle": 88, "passing": 86, "control": 84, "mid": 78, "three": 83, "layup": 78, "dunk": 25, "defense": 94, "steal": 94, "block": 30, "rebound": 48,
		"ai": {"pass": 0.3, "shoot": 0.0, "gamble": 0.6, "hustle": 0.5, "risk": 0.1}, "color": Color("2fae6b")},
	{"id": "nuno", "ult": "still", "en": "NUNO", "pos": "SF", "num": 17, "height": 1.88, "mass": 84, "wingspan": 1.95, "speed": 77, "accel": 78, "agility": 78, "strength": 64, "vertical": 64, "handle": 80, "passing": 74, "control": 92, "mid": 97, "three": 86, "layup": 79, "dunk": 52, "defense": 79, "steal": 64, "block": 48, "rebound": 58,
		"ai": {"pass": -0.1, "shoot": 0.4, "gamble": -0.3, "hustle": 0.0, "risk": -0.2}, "color": Color("a83258")},
	{"id": "hoi", "ult": "net", "en": "HOI", "pos": "SG", "num": 5, "height": 1.87, "mass": 76, "wingspan": 2.04, "speed": 82, "accel": 83, "agility": 82, "strength": 52, "vertical": 74, "handle": 58, "passing": 79, "control": 76, "mid": 70, "three": 86, "layup": 77, "dunk": 48, "defense": 90, "steal": 90, "block": 70, "rebound": 64,
		"ai": {"pass": 0.3, "shoot": 0.1, "gamble": 0.3, "hustle": 0.4, "risk": -0.2}, "color": Color("59c3e8")},
	{"id": "teo", "ult": "gate", "en": "TEO", "pos": "PF", "num": 91, "height": 1.93, "mass": 101, "wingspan": 1.99, "speed": 67, "accel": 67, "agility": 63, "strength": 94, "vertical": 77, "handle": 54, "passing": 58, "control": 72, "mid": 60, "three": 45, "layup": 77, "dunk": 79, "defense": 86, "steal": 56, "block": 66, "rebound": 97,
		"ai": {"pass": 0.1, "shoot": -0.3, "gamble": -0.2, "hustle": 1.0, "risk": -0.2}, "color": Color("8fa832")},
	{"id": "sena", "ult": "comet", "en": "SENA", "pos": "SF", "num": 24, "height": 1.93, "mass": 86, "wingspan": 2.00, "speed": 90, "accel": 82, "agility": 78, "strength": 66, "vertical": 86, "handle": 78, "passing": 81, "control": 78, "mid": 71, "three": 57, "layup": 86, "dunk": 74, "defense": 76, "steal": 59, "block": 57, "rebound": 68,
		"ai": {"pass": 0.2, "shoot": 0.0, "gamble": 0.0, "hustle": 0.5, "risk": 0.2}, "color": Color("d9489a")},
	{"id": "lou", "ult": "glide", "en": "LOU", "pos": "C", "num": 13, "height": 2.08, "mass": 99, "wingspan": 2.21, "speed": 63, "accel": 61, "agility": 59, "strength": 70, "vertical": 66, "handle": 52, "passing": 65, "control": 75, "mid": 85, "three": 57, "layup": 86, "dunk": 78, "defense": 78, "steal": 48, "block": 90, "rebound": 80,
		"ai": {"pass": 0.1, "shoot": 0.1, "gamble": -0.3, "hustle": 0.3, "risk": -0.2}, "color": Color("d8b98a")}]
const FIRST := 6                             # the six of the first season; what "strong" is measured against stays theirs, so that nothing they do changes (CR-226)

static func by_id(id: String) -> Dictionary:
	if id == MyPlayer.ID: return MyPlayer.data()
	for d in LIST: if d.id == id: return d
	return LIST[0]

static func title(id: String) -> String: return MyPlayer.title() if id == MyPlayer.ID else Tx.s("char." + id)
static func tag(id: String) -> String: return MyPlayer.tag() if id == MyPlayer.ID else Tx.s("tag." + id)
## Mean rating of the first six; what "strong" is measured against.
static func average(key: String) -> float:
	var n := 0.0
	for i in FIRST: n += LIST[i][key]
	return n / FIRST
