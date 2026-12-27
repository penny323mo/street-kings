class_name BbTips
extends Tips
## The lessons of a basketball match (CR-102). "free": he has the ball and nothing else stands out; "ult": his energy is full.
const ALL := [
	{"id": "ult", "role": "ball", "b": "ult", "icon": "ult", "ev": ["ULT"]}, {"id": "art", "so": true, "role": "ball", "b": "art", "icon": "ult", "ev": ["ART"]}, {"id": "art_def", "so": true, "role": "def", "b": "art", "icon": "ult", "ev": ["ART"]},
	{"id": "shoot", "role": "ball", "b": "shoot", "icon": "shoot", "ev": ["SHOT"]}, {"id": "pass", "role": "ball", "b": "pass", "icon": "pass", "ev": ["PASS"]}, {"id": "skill", "so": true, "role": "ball", "b": "skill", "icon": "skill", "ev": ["MOVE"]},
	{"id": "dunk", "role": "ball", "b": "free", "icon": "sprint", "ev": ["DRIVE", "DUNK"]}, {"id": "screen", "role": "ball", "b": "free", "icon": "screen", "after": "dunk"}, {"id": "fake", "role": "ball", "b": "shoot", "icon": "shoot", "after": "shoot", "ev": ["PUMP"]},
	{"id": "guard", "role": "def", "b": "skill", "icon": "guard"}, {"id": "block", "role": "def", "b": "skill", "icon": "block", "after": "guard"}, {"id": "steal", "role": "def", "b": "skill", "icon": "steal", "after": "block"}, {"id": "board", "role": "def", "b": "skill", "icon": "board", "after": "steal"},
	{"id": "call", "so": true, "role": "mate", "b": "pass", "icon": "call"}]
const KEY := {"shoot": "shoot", "fake": "shoot", "pass": "pass", "skill": "skill", "ult": "ult", "dunk": "sprint", "screen": "call", "guard": "guard", "block": "shoot", "steal": "pass", "board": "shoot", "call": "pass"}
const PAD := {"shoot": "X", "fake": "X", "pass": "A", "skill": "B", "ult": "↑", "dunk": "RT", "screen": "Y", "guard": "LT", "block": "X", "steal": "A", "board": "X", "call": "A"}
const ALONE := ["pass", "screen", "call"]          # one against one has none of these
func _init(book: Dictionary) -> void: told = book; list = ALL
static func by_id(i: String) -> Dictionary:
	for x: Dictionary in ALL: if x.id == i: return x
	return {}
static func _name(device: String, icon: String, i: String) -> String: return Tx.s("touch." + icon) if device == "touch" else (PAD[i] if device == "pad" else OS.get_keycode_string(PlayerInput.binds[KEY[i]][0]))
static func words(i: String, device: String) -> String:
	if i in ["art", "art_def"]: return Tx.s("bt." + i)          # whichever button it is, it is the gold one
	return Tx.s("bt." + i, [_name(device, by_id(i).icon, i), _name(device, "dunk", "shoot")])
## A thing that happened on the court; the player is number 0.
func heard(e: Dictionary) -> void:
	if e.get("who", -1) != 0: return
	for x: Dictionary in ALL: if e.type in x.get("ev", []): did(x.id)
## What he presses, for the things that make no event of their own.
func held(it: Intent, role: String, sliding: bool) -> void:
	match role:
		"def":
			if sliding: did("guard")
			if it.shoot: did("block")
			if it.pass_ball: did("steal")
		"mate": if it.pass_ball: did("call")
		"loose": if it.shoot: did("board")
		"ball": if it.call_screen: did("screen")
