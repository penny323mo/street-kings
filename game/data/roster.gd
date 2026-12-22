class_name Roster
## Original characters (docs/01A §6). Ratings 25-99, 60 = decent street player.
const KEYS := ["speed", "accel", "agility", "strength", "vertical", "handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const LIST: Array[Dictionary] = [
	{"id": "lok", "name": "阿樂", "en": "LOK", "pos": "PG", "num": 7, "height": 1.78, "mass": 73, "wingspan": 1.82, "speed": 91, "accel": 89, "agility": 90, "strength": 45, "vertical": 70, "handle": 86, "passing": 88, "control": 78, "mid": 83, "three": 84, "layup": 90, "dunk": 40, "defense": 84, "steal": 87, "block": 36, "rebound": 52,
		"ai": {"pass": 0.6, "shoot": 0.0, "gamble": 0.4, "hustle": 0.2, "risk": 0.2}, "color": Color("1fb5a8"), "tag": "誘協防、穿針傳球"},
	{"id": "mika", "name": "橘 美嘉", "en": "MIKA", "pos": "SG", "num": 23, "height": 1.80, "mass": 70, "wingspan": 1.83, "speed": 78, "accel": 80, "agility": 88, "strength": 48, "vertical": 62, "handle": 79, "passing": 68, "control": 74, "mid": 83, "three": 87, "layup": 71, "dunk": 30, "defense": 77, "steal": 68, "block": 38, "rebound": 48,
		"ai": {"pass": 0.0, "shoot": 0.6, "gamble": -0.2, "hustle": 0.0, "risk": 0.0}, "color": Color("f2c14e"), "tag": "無球走位、快速出手"},
	{"id": "rocco", "name": "石頭", "en": "ROCCO", "pos": "SF", "num": 44, "height": 1.95, "mass": 94, "wingspan": 2.02, "speed": 74, "accel": 74, "agility": 72, "strength": 80, "vertical": 70, "handle": 66, "passing": 58, "control": 72, "mid": 77, "three": 60, "layup": 74, "dunk": 72, "defense": 86, "steal": 70, "block": 62, "rebound": 66,
		"ai": {"pass": -0.2, "shoot": 0.2, "gamble": 0.2, "hustle": 0.6, "risk": 0.3}, "color": Color("d8483e"), "tag": "鐵壁防守、中距離"},
	{"id": "imani", "name": "Imani", "en": "IMANI", "pos": "SF", "num": 11, "height": 1.90, "mass": 82, "wingspan": 2.02, "speed": 82, "accel": 80, "agility": 78, "strength": 66, "vertical": 88, "handle": 62, "passing": 66, "control": 74, "mid": 66, "three": 62, "layup": 85, "dunk": 82, "defense": 74, "steal": 66, "block": 72, "rebound": 78,
		"ai": {"pass": 0.2, "shoot": -0.1, "gamble": 0.0, "hustle": 0.8, "risk": 0.0}, "color": Color("f27a1a"), "tag": "空切、籃板、爆發力"},
	{"id": "chiu", "name": "潮生", "en": "CHIU", "pos": "PF", "num": 30, "height": 2.03, "mass": 108, "wingspan": 2.10, "speed": 58, "accel": 60, "agility": 56, "strength": 84, "vertical": 64, "handle": 56, "passing": 76, "control": 78, "mid": 79, "three": 64, "layup": 83, "dunk": 76, "defense": 82, "steal": 54, "block": 74, "rebound": 84,
		"ai": {"pass": 0.4, "shoot": -0.1, "gamble": -0.4, "hustle": 0.3, "risk": -0.5}, "color": Color("3f7fd1"), "tag": "掩護、策應、籃板"},
	{"id": "bao", "name": "大廈", "en": "BAO", "pos": "C", "num": 55, "height": 2.11, "mass": 119, "wingspan": 2.24, "speed": 48, "accel": 50, "agility": 46, "strength": 91, "vertical": 60, "handle": 44, "passing": 60, "control": 70, "mid": 52, "three": 40, "layup": 66, "dunk": 86, "defense": 72, "steal": 40, "block": 88, "rebound": 78,
		"ai": {"pass": 0.0, "shoot": -0.3, "gamble": -0.6, "hustle": 0.2, "risk": -0.4}, "color": Color("7a5bd0"), "tag": "護框、低位、設擋"}]

static func by_id(id: String) -> Dictionary:
	if id == MyPlayer.ID: return MyPlayer.data()
	for d in LIST: if d.id == id: return d
	return LIST[0]
