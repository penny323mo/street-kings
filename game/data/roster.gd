class_name Roster
## Original characters (docs/01A §6). Ratings 25-99, 60 = decent street player. Names and descriptions are in text.gd (title, tag).
const KEYS := ["speed", "accel", "agility", "strength", "vertical", "handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const LIST: Array[Dictionary] = [
	{"id": "lok", "ult": "phantom", "en": "LOK", "pos": "PG", "num": 7, "height": 1.78, "mass": 73, "wingspan": 1.82, "speed": 93, "accel": 95, "agility": 88, "strength": 40, "vertical": 68, "handle": 96, "passing": 95, "control": 85, "mid": 80, "three": 82, "layup": 87, "dunk": 30, "defense": 85, "steal": 86, "block": 30, "rebound": 46,
		"ai": {"pass": 0.6, "shoot": 0.0, "gamble": 0.4, "hustle": 0.2, "risk": 0.2}, "color": Color("1fb5a8")},
	{"id": "mika", "ult": "rain", "en": "MIKA", "pos": "SG", "num": 23, "height": 1.80, "mass": 70, "wingspan": 1.83, "speed": 85, "accel": 89, "agility": 91, "strength": 44, "vertical": 60, "handle": 89, "passing": 70, "control": 87, "mid": 91, "three": 92, "layup": 81, "dunk": 28, "defense": 74, "steal": 76, "block": 34, "rebound": 44,
		"ai": {"pass": 0.0, "shoot": 0.6, "gamble": -0.2, "hustle": 0.0, "risk": 0.0}, "color": Color("f2c14e")},
	{"id": "rocco", "ult": "bull", "en": "ROCCO", "pos": "SF", "num": 44, "height": 1.95, "mass": 94, "wingspan": 2.02, "speed": 75, "accel": 75, "agility": 73, "strength": 88, "vertical": 68, "handle": 60, "passing": 52, "control": 68, "mid": 62, "three": 54, "layup": 71, "dunk": 70, "defense": 87, "steal": 85, "block": 62, "rebound": 61,
		"ai": {"pass": -0.2, "shoot": 0.2, "gamble": 0.2, "hustle": 0.6, "risk": 0.3}, "color": Color("d8483e")},
	{"id": "imani", "ult": "sky", "en": "IMANI", "pos": "SF", "num": 11, "height": 1.90, "mass": 82, "wingspan": 2.02, "speed": 88, "accel": 86, "agility": 76, "strength": 60, "vertical": 97, "handle": 70, "passing": 56, "control": 78, "mid": 66, "three": 54, "layup": 90, "dunk": 94, "defense": 76, "steal": 58, "block": 81, "rebound": 86,
		"ai": {"pass": 0.2, "shoot": -0.1, "gamble": 0.0, "hustle": 0.8, "risk": 0.0}, "color": Color("f27a1a")},
	{"id": "chiu", "ult": "gift", "en": "CHIU", "pos": "PF", "num": 30, "height": 2.03, "mass": 108, "wingspan": 2.10, "speed": 58, "accel": 60, "agility": 60, "strength": 85, "vertical": 52, "handle": 62, "passing": 89, "control": 86, "mid": 90, "three": 66, "layup": 84, "dunk": 56, "defense": 82, "steal": 47, "block": 66, "rebound": 84,
		"ai": {"pass": 0.4, "shoot": -0.1, "gamble": -0.4, "hustle": 0.3, "risk": -0.5}, "color": Color("3f7fd1")},
	{"id": "bao", "ult": "quake", "en": "BAO", "pos": "C", "num": 55, "height": 2.11, "mass": 119, "wingspan": 2.24, "speed": 46, "accel": 48, "agility": 44, "strength": 97, "vertical": 58, "handle": 38, "passing": 58, "control": 72, "mid": 44, "three": 28, "layup": 76, "dunk": 90, "defense": 66, "steal": 36, "block": 95, "rebound": 85,
		"ai": {"pass": 0.0, "shoot": -0.3, "gamble": -0.6, "hustle": 0.2, "risk": -0.4}, "color": Color("7a5bd0")}]

static func by_id(id: String) -> Dictionary:
	if id == MyPlayer.ID: return MyPlayer.data()
	for d in LIST: if d.id == id: return d
	return LIST[0]

static func title(id: String) -> String: return MyPlayer.title() if id == MyPlayer.ID else Tx.s("char." + id)
static func tag(id: String) -> String: return MyPlayer.tag() if id == MyPlayer.ID else Tx.s("tag." + id)
## Mean rating of the six characters; what "strong" is measured against.
static func average(key: String) -> float:
	var n := 0.0
	for d in LIST: n += d[key]
	return n / LIST.size()
