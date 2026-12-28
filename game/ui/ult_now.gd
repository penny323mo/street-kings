class_name UltNow
## What a signature move is good for, said while it runs: the picture of the button, one line, and the time that is left (CR-125).
## Not a lesson that is told three times: it is the state of the match, like the shot clock, so it is there every time.
const SAY := {"phantom": ["skill", "skill", "B"], "rain": ["shoot", "shoot", "X"], "bull": ["sprint", "sprint", "RT"], "sky": ["dunk", "shoot", "X"], "gift": ["pass", "pass", "A"], "quake": ["dunk", "shoot", "X"], "alone": ["shoot", "shoot", "X"],
	"still": ["shoot", "shoot", "X"], "comet": ["sprint", "sprint", "RT"], "glide": ["sprint", "sprint", "RT"], "shadow": ["steal", "pass", "A"], "net": ["block", "shoot", "X"], "gate": ["guard", "guard", "LT"]}          # picture, key, button of a pad
## The other half: an opponent's move runs. The picture of the button that answers it; every line is true in the rules (Ult, Moves._punish, BallPlay.strip_check, steal).
const FOE := {"phantom": "guard", "rain": "block", "bull": "steal", "sky": "steal", "gift": "guard", "quake": "steal", "alone": "block", "still": "steal", "comet": "guard", "glide": "guard", "shadow": "pass", "net": "sprint", "gate": "shoot"}
static func foe(m: MatchSim, me: PlayerSim) -> PlayerSim:
	if m.phase != MatchSim.Phase.LIVE: return null
	var ours := m.offense == me.team or m.owner >= 0 and m.players[m.owner].team == me.team
	for o in m.opp_team(me.team): if o.ult > 0 and Ult.side(o) == ("def" if ours else "off") or o.ult > 0 and not ours and Ult.side(o) == "any": return o
	return null
static func words(kind: String, device: String) -> String:
	var s: Array = SAY[kind]; return Tx.s("now." + kind, [Tx.s("touch." + s[0]) if device == "touch" else s[2] if device == "pad" else OS.get_keycode_string(PlayerInput.binds[s[1]][0])])
## Who plays alone keeps the gift for himself.
static func what(m: MatchSim, p: PlayerSim) -> String: return "alone" if m.n < 2 and Ult.kind(p) == "gift" else Ult.kind(p)
## While his own side has the ball; the moves of the defence while the others have it.
static func on(m: MatchSim, p: PlayerSim) -> bool:
	if p.ult <= 0 or m.phase != MatchSim.Phase.LIVE: return false
	var s := Ult.side(p); if s == "any": return true
	return (m.offense == p.team and (m.owner < 0 or m.players[m.owner].team == p.team)) == (s == "off")
## The button that does it, for the light on the buttons; "" = no word on it.
static func best(m: MatchSim, p: PlayerSim) -> String:
	if not on(m, p) or m.owner != p.id or not m.cleared: return ""
	match what(m, p):
		"phantom": return "skill" if Advice.room(m, p) < 2.4 else ""
		"rain", "alone", "still": return "shoot"
		"gift": return "pass"
	return "sprint"
## Where it is drawn: b is 48 high, as a lesson is.
static func plate(c: CanvasItem, b: Rect2, say: String, kind: String, left: float, foot := false, against := false, k := 1.0) -> void:
	var col: Color = Kit.RED if against else Fx.ULT_COL.get(kind, Fx.ULT_COL.gift); var o := b.position + Vector2(32, 24); var hurry := left < 0.25 and fmod(Time.get_ticks_msec() * 0.004, 1.0) < 0.5
	Kit.panel(c, b, Color(Kit.INK, 0.92 * k), 0.18); Ink.box(c, Rect2(b.position.x + 60.0, b.end.y - 6.0, (b.size.x - 84.0) * clampf(left, 0.0, 1.0), 4.0), Color(Kit.MIST if hurry else col, k))
	Ink.disc(c, o, 27.0, Color(Kit.INK, k)); Ink.ring(c, o, 27.0, 3.0, Color(col, k)); TouchGlyph.draw(c, FOE[kind] if against else SAY[kind][0], o, 14.0, Color(Kit.MIST, k), Color(Kit.INK, k), foot)
	var ls := Tips.lines(say, b.size.x - 92.0); var two := ls.size() > 1
	for i in ls.size(): Kit.text(c, ls[i], Vector2(b.position.x + 70.0, b.get_center().y - 2.0 + (i * 19.0 - 10.0 if two else 0.0)), 17 if two else 22, Color(col.lerp(Kit.MIST, 0.55), k), null, 0, 0, Kit.INK, b.size.x - 92.0)
