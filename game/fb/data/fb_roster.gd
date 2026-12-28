class_name FbRoster
extends RefCounted
## The twelve of Roster as footballers. Body and looks are the same people, the ratings are of their own: nothing here changes basketball.
## 25-99, 60 is a decent street player. foot: 1 right, -1 left. ai: how he likes to play, on top of the level.
const KEYS := ["pace", "accel", "agility", "balance", "strength", "stamina", "control", "dribbling", "passing", "vision", "shooting", "finishing", "curve", "tackling", "interception", "weak_foot", "technique"]
const FB := {
	"lok": {"role": "dribbler", "foot": 1, "ult": "phantom", "pace": 86, "accel": 95, "agility": 96, "balance": 74, "strength": 40, "stamina": 78, "control": 90, "dribbling": 97, "passing": 76, "vision": 72, "shooting": 62, "finishing": 72, "curve": 70, "tackling": 46, "interception": 58, "weak_foot": 84, "technique": 97,
		"ai": {"dribble": 0.5, "pass": 0.0, "shoot": 0.0, "press": 0.1, "run": 0.1}},
	"mika": {"role": "finisher", "foot": -1, "ult": "bend", "pace": 80, "accel": 84, "agility": 86, "balance": 62, "strength": 46, "stamina": 70, "control": 86, "dribbling": 78, "passing": 80, "vision": 80, "shooting": 82, "finishing": 94, "curve": 97, "tackling": 42, "interception": 60, "weak_foot": 56, "technique": 84,
		"ai": {"dribble": 0.0, "pass": 0.0, "shoot": 0.5, "press": -0.3, "run": 0.4}},
	"rocco": {"role": "stopper", "foot": 1, "ult": "iron", "pace": 76, "accel": 78, "agility": 70, "balance": 88, "strength": 90, "stamina": 95, "control": 66, "dribbling": 56, "passing": 66, "vision": 58, "shooting": 74, "finishing": 58, "curve": 42, "tackling": 96, "interception": 86, "weak_foot": 50, "technique": 46,
		"ai": {"dribble": -0.3, "pass": 0.2, "shoot": 0.0, "press": 0.6, "run": 0.0}},
	"imani": {"role": "runner", "foot": 1, "ult": "sky", "pace": 98, "accel": 88, "agility": 74, "balance": 70, "strength": 62, "stamina": 90, "control": 66, "dribbling": 72, "passing": 60, "vision": 56, "shooting": 76, "finishing": 80, "curve": 52, "tackling": 64, "interception": 70, "weak_foot": 62, "technique": 62,
		"ai": {"dribble": 0.2, "pass": -0.1, "shoot": 0.2, "press": 0.2, "run": 0.7}},
	"chiu": {"role": "playmaker", "foot": 1, "ult": "tide", "pace": 58, "accel": 62, "agility": 66, "balance": 80, "strength": 76, "stamina": 76, "control": 95, "dribbling": 74, "passing": 97, "vision": 98, "shooting": 74, "finishing": 70, "curve": 84, "tackling": 70, "interception": 88, "weak_foot": 80, "technique": 78,
		"ai": {"dribble": -0.3, "pass": 0.6, "shoot": -0.1, "press": -0.2, "run": -0.3}},
	"bao": {"role": "cannon", "foot": 1, "ult": "quake", "pace": 48, "accel": 50, "agility": 44, "balance": 93, "strength": 99, "stamina": 66, "control": 70, "dribbling": 48, "passing": 72, "vision": 64, "shooting": 99, "finishing": 76, "curve": 46, "tackling": 82, "interception": 74, "weak_foot": 40, "technique": 44,
		"ai": {"dribble": -0.5, "pass": 0.1, "shoot": 0.4, "press": -0.4, "run": -0.4}},
	"ning": {"role": "marker", "foot": -1, "ult": "shadow", "pace": 90, "accel": 97, "agility": 93, "balance": 66, "strength": 38, "stamina": 88, "control": 82, "dribbling": 80, "passing": 74, "vision": 72, "shooting": 54, "finishing": 56, "curve": 62, "tackling": 93, "interception": 84, "weak_foot": 72, "technique": 76,
		"ai": {"dribble": 0.0, "pass": 0.2, "shoot": -0.2, "press": 0.8, "run": 0.1}},
	"nuno": {"role": "placer", "foot": 1, "ult": "still", "pace": 66, "accel": 70, "agility": 72, "balance": 74, "strength": 54, "stamina": 74, "control": 90, "dribbling": 72, "passing": 86, "vision": 84, "shooting": 91, "finishing": 90, "curve": 95, "tackling": 54, "interception": 56, "weak_foot": 66, "technique": 82,
		"ai": {"dribble": -0.1, "pass": 0.1, "shoot": 0.4, "press": -0.3, "run": 0.0}},
	"hoi": {"role": "reader", "foot": 1, "ult": "net", "pace": 86, "accel": 80, "agility": 82, "balance": 68, "strength": 52, "stamina": 88, "control": 78, "dribbling": 64, "passing": 82, "vision": 82, "shooting": 60, "finishing": 56, "curve": 64, "tackling": 80, "interception": 99, "weak_foot": 70, "technique": 68,
		"ai": {"dribble": -0.3, "pass": 0.4, "shoot": -0.2, "press": -0.1, "run": 0.1}},
	"teo": {"role": "wall", "foot": 1, "ult": "gate", "pace": 60, "accel": 62, "agility": 52, "balance": 99, "strength": 96, "stamina": 86, "control": 64, "dribbling": 46, "passing": 68, "vision": 60, "shooting": 78, "finishing": 62, "curve": 40, "tackling": 92, "interception": 82, "weak_foot": 44, "technique": 42,
		"ai": {"dribble": -0.5, "pass": 0.3, "shoot": 0.0, "press": 0.1, "run": -0.5}},
	"sena": {"role": "flyer", "foot": 1, "ult": "comet", "pace": 95, "accel": 88, "agility": 76, "balance": 76, "strength": 68, "stamina": 99, "control": 72, "dribbling": 80, "passing": 76, "vision": 66, "shooting": 78, "finishing": 74, "curve": 54, "tackling": 58, "interception": 56, "weak_foot": 68, "technique": 70,
		"ai": {"dribble": 0.3, "pass": 0.1, "shoot": 0.1, "press": 0.1, "run": 0.6}},
	"lou": {"role": "target", "foot": 1, "ult": "glide", "pace": 58, "accel": 54, "agility": 50, "balance": 84, "strength": 82, "stamina": 70, "control": 88, "dribbling": 56, "passing": 86, "vision": 78, "shooting": 80, "finishing": 92, "curve": 60, "tackling": 58, "interception": 72, "weak_foot": 64, "technique": 74,
		"ai": {"dribble": -0.4, "pass": 0.3, "shoot": 0.3, "press": -0.3, "run": 0.2}}}

## A character of Roster with his football side added. A made player plays like the body he was made from.
static func of(d: Dictionary) -> Dictionary:
	var e := d.duplicate(true); if not e.has("fb"): e["fb"] = (FB.get(d.get("look", d.get("id", "lok")), FB.lok) as Dictionary).duplicate(true)
	return e
static func by_id(id: String) -> Dictionary: return of(Roster.by_id(id))
static func all() -> Array: return Roster.LIST.map(func(d: Dictionary) -> Dictionary: return of(d))
