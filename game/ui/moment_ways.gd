class_name MomentWays
extends Control
## What the next basket means (CR-118): the score after it and what that is worth. Reckoned from what the match begins with, never written by hand.
const ROW := 50.0
var rows: Array = []
static func of(d: Dictionary, w: float) -> MomentWays:
	var c := MomentWays.new(); c.rows = ways(d.start.score, int(d.start.first), d.start.get("golden", false)); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = Vector2(w, c.rows.size() * ROW); c.custom_minimum_size = c.size; return c
## [picture, what happens, the score after it or nothing, win, lead, tie, behind, passed or lost]
static func ways(s: Array, first: int, golden: bool) -> Array:
	var us: int = s[0]; var them: int = s[1]; var out := []; var any := golden or us + 2 >= Clutch.TARGET
	if first == 1:
		if golden or them + 2 >= Clutch.TARGET: out.append(["guard", Tx.s("mom.them_any"), "", "lost"])
		else: out.append(["guard", Tx.s("mom.them", [2]), "%d–%d" % [us, them + 2], _state(us - them - 2, true)])
		if not golden: out.append(["steal", Tx.s("mom.hold"), "%d–%d" % [us, them], "win" if us > them else _state(us - them, true)])
	if any: out.append(["layup", Tx.s("mom.any"), "", "win"])
	elif first == 0: for p in [2, 3]: out.append(["layup" if p == 2 else "shoot", Tx.s("mom.two", [p]), "%d–%d" % [us + p, them], "win" if us + p >= Clutch.TARGET else _state(us + p - them, false)])
	if first == 0 and them + 2 >= Clutch.TARGET: out.append(["guard", Tx.s("mom.them_any"), "", "lost"])
	return out
static func _state(gap: int, passed: bool) -> String: return "lead" if gap > 0 else "tie" if gap == 0 else "passed" if passed else "behind"
static func say(k: String) -> String: return Tx.s("road.win") if k == "win" else Tx.s("mom." + k)
const COL := {"win": Color("ffc93c"), "lead": Color("35c9b8"), "tie": Color("f3efe2"), "behind": Color("a9b0bf"), "passed": Color("ff7a68"), "lost": Color("ff7a68")}
func _draw() -> void:
	for i in rows.size():
		var q: Array = rows[i]; var r := Rect2(0, i * ROW, size.x, ROW - 7.0); var y := r.get_center().y; Kit.panel(self, r, Color(Kit.INK, 0.9), 0.2); Badge.mark(self, q[0], Vector2(30, y), 12.0, Kit.MIST, Kit.INK)
		var x := size.x * 0.47; Kit.text(self, q[1], Vector2(54, y), 22, Kit.MIST, null, 0, 0, Kit.INK, x - 60.0)
		Glyph.draw(self, "play", Vector2(x + 6.0, y), 7.0, Color(Kit.MIST, 0.6), Kit.INK); if q[2] != "": Kit.text(self, q[2], Vector2(x + 24.0, y), 22, Kit.MIST, Kit.num, 0, 0, Kit.INK, 74.0)
		Kit.text(self, say(q[3]), Vector2(x + (24.0 if q[2] == "" else 104.0), y), 21, COL[q[3]], Kit.bold, 0, 0, Kit.INK, size.x - x - (34.0 if q[2] == "" else 114.0))
