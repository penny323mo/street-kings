class_name FbRoster
extends RefCounted
## The six of Roster as footballers. Body and looks are the same people, the ratings are of their own: nothing here changes basketball.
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
		"ai": {"dribble": -0.5, "pass": 0.1, "shoot": 0.4, "press": -0.4, "run": -0.4}}}

## A character of Roster with his football side added. A made player plays like the body he was made from.
static func of(d: Dictionary) -> Dictionary:
	var e := d.duplicate(true); if not e.has("fb"): e["fb"] = (FB.get(d.get("look", d.get("id", "lok")), FB.lok) as Dictionary).duplicate(true)
	return e
static func by_id(id: String) -> Dictionary: return of(Roster.by_id(id))
static func all() -> Array: return Roster.LIST.map(func(d: Dictionary) -> Dictionary: return of(d))
