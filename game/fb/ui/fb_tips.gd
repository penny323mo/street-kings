class_name FbTips
extends RefCounted
## What each button does, told one at a time (CR-097): in the moment it is worth pressing (FbInput.best lights it), until it has been done once, and never more than three times.
const ALL := [
	{"id": "shoot", "role": "ball", "b": "shoot", "icon": "shoot", "ev": "SHOT"}, {"id": "pass", "role": "ball", "b": "pass", "icon": "pass", "ev": "PASS"}, {"id": "skill", "role": "ball", "b": "skill", "icon": "skill", "ev": "SKILL"},
	{"id": "tackle", "role": "def", "b": "shoot", "icon": "tackle", "ev": "TACKLE"}, {"id": "jockey", "role": "def", "b": "skill", "icon": "jockey"}, {"id": "call", "role": "mate", "b": "pass", "icon": "call"},
	{"id": "fake", "role": "ball", "b": "shoot", "icon": "shoot", "after": "shoot"}, {"id": "loft", "role": "ball", "b": "pass", "icon": "pass", "after": "pass", "ev": "PASS", "kind": FbIntent.PassKind.LOFTED}, {"id": "through", "role": "ball", "b": "pass", "icon": "pass", "after": "loft", "ev": "PASS", "kind": FbIntent.PassKind.THROUGH}]
const TIMES := 3                            # told this often, or done: that is enough
const SHOW := 5.0                           # s
const GAP := 7.0                            # s without a word after each
const READ := 2.0                           # s: shorter than that and it does not count
const CALM := 0.25                          # s: the button has been the right one for that long
const KEY := {"shoot": "shoot", "pass": "pass", "skill": "skill", "tackle": "shoot", "jockey": "guard", "call": "pass", "fake": "skill", "loft": "lob", "through": "bounce"}
const PAD := {"shoot": "X", "pass": "A", "skill": "B", "tackle": "X", "jockey": "LT", "call": "A", "fake": "B", "loft": "LB＋A", "through": "RB＋A"}
var told: Dictionary                        # id -> how often, TIMES when done: part of the save
var now := {}                               # the one on the screen
var t := 0.0
var rest := 2.0
var good := 0.0                             # s since it was done, while it is still there
var steady := 0.0
var off := 0.0                              # s since the ball went to somebody else
var last := ""
func _init(book: Dictionary) -> void: told = book
static func by_id(i: String) -> Dictionary:
	for x: Dictionary in ALL: if x.id == i: return x
	return {}
func knows(i: String) -> bool: return int(told.get(i, 0)) >= TIMES
static func words(i: String, device: String) -> String:
	var touch := device == "touch"; var x := by_id(i); var b: String = FbText.s("b." + x.icon) if touch else (PAD[i] if device == "pad" else OS.get_keycode_string(PlayerInput.binds[KEY[i]][0]))
	return FbText.s(("tch." if touch else "tcb.") + i if i in ["fake", "loft", "through"] else "tc." + i, [b])
func did(i: String) -> void:
	if not knows(i): told[i] = TIMES
	if now.get("id", "") == i and good <= 0.0: good = 0.001
## A thing that happened on the pitch; me: the man of the player.
func heard(e: Dictionary, me: int) -> void:
	if e.get("id", -1) != me: return
	for x: Dictionary in ALL: if x.get("ev", "") == e.type and (not x.has("kind") or e.get("kind", -1) == x.kind): did(x.id)
## What he holds down, for the things that make no event: following a man, calling for the ball, a feint in the middle of a shot.
func held(it: FbIntent, role: String, charge: float) -> void:
	if role == "def" and it.shield: did("jockey")
	if role == "mate" and it.pass_ball: did("call")
	if charge > 0.0 and it.skill != FbIntent.Skill.NONE: did("fake")
func step(dt: float, role: String, best: String, live: bool) -> void:
	steady = steady + dt if best == last else 0.0; last = best
	if not now.is_empty():
		t += dt; off = off + dt if role != now.role else 0.0
		if good > 0.0: good += dt
		if t < SHOW and good <= 0.9 and (good > 0.0 or live and off < 0.25): return          # the button it speaks of has to be there
		rest = GAP
		if t < READ and good <= 0.0: told[now.id] -= 1; rest = 1.5; if told[now.id] <= 0: told.erase(now.id)          # nobody can have read it: it was not told
		now = {}; good = 0.0; off = 0.0; return
	rest -= dt; if rest > 0.0 or not live or best == "" or steady < CALM: return
	for x: Dictionary in ALL:
		if x.role != role or x.b != best or knows(x.id) or x.has("after") and not knows(x.after): continue
		now = x; t = 0.0; good = 0.0; told[x.id] = int(told.get(x.id, 0)) + 1; return
