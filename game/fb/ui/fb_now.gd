class_name FbNow
## What a signature move of football is good for, said while it runs, and how one defends against one: a picture, one line, and the time that is left (CR-127); the same as UltNow in basketball (CR-125). Not a lesson: it is the state of the match, so it is there every time.
## Every line is true in the rules (FbUlt, FbSkill.odds, FbDuel.tackle_hit and slide_hit, FbKick._strain). Where a move is of no use there is no line.
const SAY := {          # the picture, the key, the button of a pad. win: iron without the ball; air: sky without the ball; lone: tide without a team-mate (KI-100)
	"phantom": ["skill", "skill", "B"], "bend": ["shoot", "shoot", "X"], "iron": ["shield", "guard", "LT"], "win": ["tackle", "shoot", "X"], "sky": ["sprint", "sprint", "RT"], "air": ["first", "shoot", "X"], "tide": ["pass", "pass", "A"], "lone": ["shoot", "shoot", "X"], "quake": ["shoot", "shoot", "X"],
	"shadow": ["tackle", "shoot", "X"], "net": ["slide", "call", "Y"], "gate": ["jockey", "guard", "LT"], "still": ["shoot", "shoot", "X"], "comet": ["sprint", "sprint", "RT"], "glide": ["sprint", "sprint", "RT"]}          # CR-226: the first three are for the side without the ball
const FOE := {"phantom": ["jockey", "guard", "LT"], "bend": ["tackle", "shoot", "X"], "iron": ["slide", "call", "Y"], "sky": ["sprint", "sprint", "RT"], "tide": ["jockey", "guard", "LT"], "lone": ["jockey", "guard", "LT"], "quake": ["tackle", "shoot", "X"],
	"shadow": ["pass", "pass", "A"], "net": ["sprint", "sprint", "RT"], "gate": ["pass", "pass", "A"], "still": ["tackle", "shoot", "X"], "comet": ["jockey", "guard", "LT"], "glide": ["tackle", "shoot", "X"]}
const LIT := {"lone": "shoot", "phantom": "skill", "bend": "shoot", "iron": "shield", "win": "shoot", "sky": "sprint", "air": "shoot", "tide": "pass", "quake": "shoot", "shadow": "shoot", "net": "pass", "gate": "skill", "still": "shoot", "comet": "sprint", "glide": "sprint"}          # the place on the glass
const ANSWER := {"phantom": ["skill"], "bend": ["shoot"], "iron": ["pass"], "sky": ["sprint", "shoot"], "tide": ["skill", "sprint", "shoot"], "lone": ["skill", "sprint", "shoot"], "quake": ["shoot"],
	"shadow": ["pass", "shoot"], "net": ["sprint", "skill", "shoot"], "gate": ["pass", "shoot"], "still": ["shoot"], "comet": ["skill", "sprint", "shoot"], "glide": ["shoot", "sprint", "skill"]}          # the places that go with FOE; the lines about the tide name no button. A shot at an open goal is right against every defender
static func _button(b: Array, device: String) -> String: return FbText.s("b." + b[0]) if device == "touch" else str(b[2]) if device == "pad" else OS.get_keycode_string(PlayerInput.binds[b[1]][0])
static func words(k: String, device: String) -> String: return FbText.s("now." + k, [_button(SAY[k], device)])
static func against(k: String, who: String, device: String) -> String: return FbText.s("foe." + k, [who, _button(FOE[k], device)])
static func _others(m: FbSim, p: FbPlayer) -> bool: return m.players.any(func(q: FbPlayer) -> bool: return q.team != p.team)
static func _mates(m: FbSim, p: FbPlayer) -> bool: return not FbUlt.alone(m, p)
## Which line his move has against him: that of the move, only the tide of a man alone is another one.
static func key(m: FbSim, p: FbPlayer) -> String: return "lone" if p.data.fb.ult == "tide" and not _mates(m, p) else str(p.data.fb.ult)
## What there is to say about his own move now, a key of SAY; "" = nothing: it does not run, the others have the ball (iron is the one that wins it back), or he has nobody to use it on. passes: an exercise in which nobody shoots.
static func mine(m: FbSim, p: FbPlayer, passes := false) -> String:
	if p.ult <= 0 or p.out > 0 or not m.live(): return ""
	var k: String = p.data.fb.ult; var role := FbInput.role(m, p.id); var theirs := role == "def" or role == "loose" and (m.last_touch < 0 or m.players[m.last_touch].team != p.team)
	if k == "iron": return "" if not _others(m, p) else "win" if theirs else "iron" if role == "ball" else ""
	var s := FbUlt.side(p); if s == "def": return k if theirs and _others(m, p) else ""
	if k == "glide": return k          # quick legs are of use at both ends
	if theirs: return ""
	match k:
		"phantom": return k if _others(m, p) else ""
		"tide": return k if _mates(m, p) else "" if passes else "lone"
		"sky": return k if role == "ball" else "" if passes or not _mates(m, p) else "air"
	return "" if passes and k != "comet" else k
## The opponent there is something to say about, or null: one of the defence (FbUlt.SIDE) while we have the ball, the others while they have it. What a dribbler, a passer and a man of iron can do counts while he has it himself; who shoots or jumps can get it next.
static func foe(m: FbSim, p: FbPlayer) -> FbPlayer:
	if not m.live() or p.out > 0: return null
	var ours := FbInput.role(m, p.id) in ["ball", "mate"]
	if ours: for q in m.players: if q.team != p.team and q.ult > 0 and FbUlt.side(q) == "def": return q
	if FbInput.role(m, p.id) != "def": return null
	var by: int = m.owner if m.owner >= 0 else int(m.passing.get("by", -1)); var out: FbPlayer = null
	for q in m.players:
		if q.team == p.team or q.ult <= 0 or q.out > 0 or FbUlt.side(q) == "def": continue
		var k: String = q.data.fb.ult
		if q.id == by: return q
		if k in ["bend", "quake", "sky", "comet", "glide"]: out = q
	return out
## The button that uses the move, or answers theirs, for the light on the buttons; "" = no word on it, "-" = none is lit.
static func best(m: FbSim, p: FbPlayer, passes := false) -> String:
	var k := mine(m, p, passes); var o := m.nearest(p, 1 - p.team); var near := o.pos.distance_to(p.pos) if o != null else 99.0; var d := p.pos.distance_to(FbPitch.flat(m.ball.pos))
	if k != "":
		if p.charge > 0.0: return ""
		var has := FbInput.role(m, p.id) == "ball"; var good := false
		match k:
			"win": good = d < 1.3
			"iron": good = near < 1.8
			"air": good = m.ball.pos.y > 0.5 and m.owner < 0
			"sky", "comet": good = true
			"glide": good = has or d > 1.5
			"shadow": good = d < 1.3
			"net": good = FbArts.blocks(m, p) != null
			"gate": good = d < 3.5
			"phantom": good = has and near < 2.4
			"tide": good = has
			_: good = has and p.pos.distance_to(FbPitch.goal(p.team)) < 14.0
		return LIT[k] if good else ""
	o = foe(m, p); if o != null and FbUlt.side(o) == "def": return "pass" if o.data.fb.ult != "net" and m.owner == p.id and p.charge <= 0.0 and _mates(m, p) and o.pos.distance_to(p.pos) < 2.2 else ""
	if o == null or m.owner != o.id: return ""
	match o.data.fb.ult as String:
		"phantom": return "skill" if d < 3.5 else ""
		"iron": return "pass" if d < 2.4 else "-"
		"bend", "quake", "still": return "shoot" if d < 1.3 else "-"
		"comet": return "skill" if d < 3.5 else ""
		"sky": return "sprint" if d > 1.5 else ""
		"glide": return "shoot" if d < 1.3 else "-"
	return ""          # near enough it is the tackle anyway
## Whether the light that is usual here (FbInput._usual) goes with the line on the screen: the button of the line, or the shot he can take now, or the tackle at the feet of the one who is only quick. Any other would be a second opinion.
static func agrees(m: FbSim, p: FbPlayer, lit: String, passes := false) -> bool:
	var k := mine(m, p, passes); if k != "": return lit in [LIT[k], "shoot"]
	var o := foe(m, p); return o == null or lit in ANSWER[key(m, o)]
## Where it is drawn: b is 48 high, as a lesson is. An opponent has his face there, grey as in the match; the button is in the words.
static func plate(c: CanvasItem, b: Rect2, say: String, k: String, who: FbPlayer, against_: bool) -> void:
	var col: Color = Kit.RED if against_ else FbUlts.COL[who.data.fb.ult]; var left := clampf(who.ult / float(FbUlt.LAST), 0.0, 1.0); var hurry := left < 0.25 and fmod(Time.get_ticks_msec() * 0.004, 1.0) < 0.5; var o := b.position + Vector2(32, 24)
	Kit.panel(c, b, Color(Kit.INK, 0.92), 0.18); Ink.box(c, Rect2(b.position.x + 68.0, b.end.y - 6.0, (b.size.x - 92.0) * left, 4.0), Kit.MIST if hurry else col)
	if against_: SlantButton.portrait(c, Rect2(b.position, Vector2(54, 48)), who.data.id, true); Ink.box(c, Rect2(b.position.x, b.end.y - 4.0, 54.0, 4.0), col)
	else: Ink.disc(c, o, 27.0, Kit.INK); Ink.ring(c, o, 27.0, 3.0, col); TouchGlyph.draw(c, SAY[k][0], o, 14.0, Kit.MIST, Kit.INK, true)
	var ls := Tips.lines(say, b.size.x - 92.0); var two := ls.size() > 1
	for i in ls.size(): Kit.text(c, ls[i], Vector2(b.position.x + 72.0, b.get_center().y - 2.0 + (i * 19.0 - 10.0 if two else 0.0)), 17 if two else 22, col.lerp(Kit.MIST, 0.55), null, 0, 0, Kit.INK, b.size.x - 92.0)
