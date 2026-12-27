class_name FbTips
extends Tips
## The lessons of a football match (CR-097); FbInput.best says which button is lit.
const ALL := [
	{"id": "shoot", "role": "ball", "b": "shoot", "icon": "shoot", "ev": "SHOT"}, {"id": "pass", "role": "ball", "b": "pass", "icon": "pass", "ev": "PASS"}, {"id": "skill", "so": true, "role": "ball", "b": "skill", "icon": "skill", "ev": "SKILL"},
	{"id": "tackle", "so": true, "role": "def", "b": "shoot", "icon": "tackle", "ev": "TACKLE"}, {"id": "jockey", "role": "def", "b": "skill", "icon": "jockey"}, {"id": "call", "role": "mate", "b": "pass", "icon": "call"},
	{"id": "fake", "role": "ball", "b": "shoot", "icon": "shoot", "after": "shoot"}, {"id": "loft", "role": "ball", "b": "pass", "icon": "pass", "after": "pass", "ev": "PASS", "kind": FbIntent.PassKind.LOFTED}, {"id": "through", "role": "ball", "b": "pass", "icon": "pass", "after": "loft", "ev": "PASS", "kind": FbIntent.PassKind.THROUGH},
	{"id": "art", "so": true, "role": "ball", "b": "art", "icon": "ult", "ev": "ART"}, {"id": "art_def", "so": true, "role": "def", "b": "art", "icon": "ult", "ev": "ART"}]
const KEY := {"shoot": "shoot", "pass": "pass", "skill": "skill", "tackle": "shoot", "jockey": "guard", "call": "pass", "fake": "skill", "loft": "lob", "through": "bounce"}
const PAD := {"shoot": "X", "pass": "A", "skill": "B", "tackle": "X", "jockey": "LT", "call": "A", "fake": "B", "loft": "LB＋A", "through": "RB＋A"}
func _init(book: Dictionary) -> void: told = book; list = ALL
static func by_id(i: String) -> Dictionary:
	for x: Dictionary in ALL: if x.id == i: return x
	return {}
static func words(i: String, device: String) -> String:
	if i in ["art", "art_def"]: return Tx.s("bt." + i)          # whichever button it is, it is the gold one (CR-142)
	var touch := device == "touch"; var x := by_id(i); var b: String = FbText.s("b." + x.icon) if touch else (PAD[i] if device == "pad" else OS.get_keycode_string(PlayerInput.binds[KEY[i]][0]))
	return FbText.s(("tch." if touch else "tcb.") + i if i in ["fake", "loft", "through"] else "tc." + i, [b])
## A thing that happened on the pitch; me: the man of the player.
func heard(e: Dictionary, me: int) -> void:
	if e.get("id", -1) != me: return
	for x: Dictionary in ALL: if x.get("ev", "") == e.type and (not x.has("kind") or e.get("kind", -1) == x.kind): did(x.id)
## What he holds down, for the things that make no event: following a man, calling for the ball, a feint in the middle of a shot.
func held(it: FbIntent, role: String, charge: float) -> void:
	if role == "def" and it.shield: did("jockey")
	if role == "mate" and it.pass_ball: did("call")
	if charge > 0.0 and it.skill != FbIntent.Skill.NONE: did("fake")
