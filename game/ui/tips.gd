class_name Tips
extends RefCounted
## What the buttons do, told one at a time (CR-097, CR-102): in the moment it is worth pressing, until it has been done once, and never more than three times. The lessons themselves are in FbTips and BbTips.
const TIMES := 3                            # told this often, or done: that is enough
const SHOW := 5.0                           # s
const GAP := 7.0                            # s without a word after each
const READ := 2.0                           # s: shorter than that and it does not count
const CALM := 0.25                          # s: the button has been the right one for that long
const WRONG := 0.4                          # s: what it says of the moment has not been so for that long (CR-155)
var list: Array = []                        # of {id, role, b: the button that is lit, icon, after: what one has to know before, so: it says how things stand now, "you are open"}
var told: Dictionary                        # id -> how often, TIMES when done: part of the save
var skip: Array = []                        # lessons about a button that is not there
var now := {}                               # the one on the screen
var t := 0.0
var rest := 2.0
var gap := GAP
var good := 0.0                             # s since it was done, while it is still there
var steady := 0.0
var off := 0.0                              # s since the ball went to somebody else
var last := ""
var wrong := 0.0                            # s since it stopped being so
func knows(i: String) -> bool: return int(told.get(i, 0)) >= TIMES
func did(i: String) -> void:
	if not knows(i): told[i] = TIMES
	if now.get("id", "") == i and good <= 0.0: good = 0.001
func step(dt: float, role: String, best: String, live: bool) -> void:
	steady = steady + dt if best == last else 0.0; last = best
	if not now.is_empty():
		t += dt; off = off + dt if role != now.role else 0.0
		if good > 0.0: good += dt
		wrong = wrong + dt if now.has("so") and best != now.b else 0.0
		if t < SHOW and good <= 0.9 and (good > 0.0 or live and off < 0.25 and (t < READ or wrong < WRONG)): return          # the button it speaks of has to be there
		rest = gap
		if t < READ and good <= 0.0: told[now.id] -= 1; rest = 1.5; if told[now.id] <= 0: told.erase(now.id)          # nobody can have read it: it was not told
		now = {}; good = 0.0; off = 0.0; return
	rest -= dt; if rest > 0.0 or not live or best == "" or steady < CALM: return
	for x: Dictionary in list:
		if x.role != role or x.b != best or x.id in skip or knows(x.id) or x.has("after") and not knows(x.after): continue
		now = x; t = 0.0; good = 0.0; wrong = 0.0; told[x.id] = int(told.get(x.id, 0)) + 1; return
## The plate with the picture of the button. The part of the screen it takes, 48 high.
func plate(c: CanvasItem, b: Rect2, say: String, foot: bool, k := 1.0) -> void:
	var ok := good > 0.0; var a := k * clampf(t * 5.0, 0.0, 1.0) * clampf((SHOW - t) * 3.0, 0.0, 1.0); var o := b.position + Vector2(32, 24)
	Kit.panel(c, b, Color(Kit.TEAL if ok else Kit.INK, 0.90 * a), 0.18); Ink.disc(c, o, 27.0, Color(Kit.INK, a)); Ink.ring(c, o, 27.0, 3.0, Color(Kit.MIST if ok else Kit.GOLD, a))
	if now.icon == "ult": Glyph.draw(c, "star", o, 17.0, Color(Kit.GOLD, a))
	else: TouchGlyph.draw(c, now.icon, o, 14.0, Color(Kit.MIST, a), Color(Kit.INK, a), foot)
	var ls := lines(say, b.size.x - 92.0); var two := ls.size() > 1
	for i in ls.size(): Kit.text(c, ls[i], Vector2(b.position.x + 70.0, b.get_center().y + (i * 20.0 - 10.0 if two else 0.0)), 17 if two else 22, Color(Kit.MIST, a), null, 0, 0, Kit.INK, b.size.x - 92.0)
static func wide(say: String) -> float: return Kit.width(say, 22) + 104.0
## One line when there is room for it, else two smaller ones: after a comma or a colon when both halves fit, else at the space nearest to the middle.
static func lines(say: String, room: float) -> Array:
	if Kit.width(say, 22) <= room: return [say]
	var best := [say]; var least := INF
	for i in range(1, say.length()):
		var stop := say[i - 1] in Tx.s("tip.stops"); if not stop and say[i] != " ": continue
		var two := [say.left(i).strip_edges(), say.substr(i).strip_edges()]; var w := maxf(Kit.width(two[0], 17), Kit.width(two[1], 17)); if two[1] == "": continue
		if w > room: w += 1000.0
		elif stop: w -= 500.0
		if w < least: least = w; best = two
	return best
