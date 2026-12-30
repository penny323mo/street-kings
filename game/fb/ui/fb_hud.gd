class_name FbHud
extends Control
## Score, clock, what just happened and the power of the shot.
signal pause_pressed
var run: FbRunner
var view: FbView
var pops: Array = []                         # {t, d, text, sub, col, big}
var tags: Array = []                         # {t, d, text, sub, col, who}: a word about what a man did, beside that man
var touch: FbTouch = null                    # its buttons are kept clear of them
var bump := [0.0, 0.0]
var hurt := [0.0, 0.0]                       # the dot of the newest foul of a team stands out for a moment (CR-223)
var put := [0.0, 0.0]                        # points have just gone into the bank of a team (CR-238)
var gone_ := {}                              # who has left, said with the kick-off
var was_goal_kick := false                   # the last dead ball was taken from in front of a goal
var names := ["", ""]
var tip := ""
var tip_t := 0.0
var tips: FbTips = null                     # CR-097
var device := "touch"
var lesson := Rect2()                       # where it was drawn last, for tests
var strip := Rect2()                        # the same of the long line at the start
var said := {}                              # what is said about a signature move that runs (CR-127): {k: key, who, t: s it still stays}
const STAY := 0.35                           # s: a pass from man to man does not take it away and bring it back
var target := 5
var fps_on := false
var show_power := true
var arts := {}                               # as in FbTouch, for keys and pads (CR-142)
var carry: Array = []
var drill: FbDrill = null
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size
func bind(r: FbRunner, v: FbView) -> void: run = r; view = v; r.happened.connect(_on)
func follow(d: FbDrill) -> void: drill = d; d.judged.connect(func(good: bool, why: String) -> void: if why != "goal": pop(FbText.s("dr." + why), "", Kit.TEAL if good else Kit.RED, false, 1.0))
var bare := false:                         # a goal is shown again: only the score and whose goal it was (CR-060), and that beside the man, not over his legs. With the kick-off it is gone (CR-086)
	set(v):
		if bare and not v: pops = pops.filter(func(p: Dictionary) -> bool: return not p.get("goal", false))
		bare = v
var banner := Rect2()                       # where it was drawn last, for tests
func pop(text: String, sub := "", col := Kit.MIST, big := false, dur := 1.3) -> void:
	pops.append({"t": 0.0, "d": dur, "text": text, "sub": sub, "col": col, "big": big}); if pops.size() > 3: pops.pop_front()
## A word about a man (CR-086, 11). The tackle and then the first touch: one theft, one word; and one word over one head, the newest.
func tag(text: String, col: Color, who: int, dur := 0.9) -> void:
	for p: Dictionary in tags: if p.who == who and p.text == text: p.t = minf(p.t, 0.125); p.d = dur; return
	tags = tags.filter(func(p: Dictionary) -> bool: return p.who != who); tags.append({"t": 0.0, "d": dur, "text": text, "sub": _who(who), "col": col, "who": who}); if tags.size() > 3: tags.pop_front()
## What came of a skill: the same word stays and gets its mark, not another one over the same head (CR-126, CR-142).
func _came(e: Dictionary, text: String, col: Color, of: Array) -> void:
	var id: int = e.id
	for p: Dictionary in tags:
		if p.who == id and p.get("art", "") in of and (p.t < 0.7 or p.has("done")): p["done"] = true; p.text = Tx.s("pop.art", [Tx.s("art." + p.art)]); p.col = col; p.d = maxf(p.d, p.t + 0.9); return
	tag(Tx.s("pop.art", [Tx.s("art." + e.art)]) if e.get("art", "") != "" else text, col, id)
func _who(i: int) -> String: return Roster.title(run.sim.players[i].data.id) if i >= 0 else ""
func _on(e: Dictionary) -> void:
	var id: int = e.get("id", -1); var col: Color = Kit.TEAM[run.sim.players[id].team] if id >= 0 else Kit.GOLD
	match e.type as String:
		"GOAL":
			bump[e.team] = 1.0; var own: bool = e.get("own", false); var a: int = e.get("assist", -1); pops.clear(); tags.clear()          # nothing else matters now
			pop(FbText.s("goal.own") if own else (Tx.s("pop.art", [Tx.s("art." + e.art)]) if e.get("art", "") != "" else FbText.s("goal")), FbText.s("assist", [_who(id), _who(a)]) if a >= 0 and not own else _who(id), Kit.TEAM[e.team], true, 2.8); if e.has("worth"): pops[-1].text = FbText.s("bank.goal", [e.worth])
			pops[-1]["goal"] = true; pops[-1]["id"] = id
		"BANK": tag(FbText.s("nutmeg" if e.of == "NUTMEG" else "beat") + " " + FbText.s("bank.n", [e.add]), Kit.GOLD if e.team == 0 else Kit.RED, id, 1.3); put[e.team] = 1.0          # what he did and what it is worth, one plate (CR-238)
		"LEAVES": gone_ = {"text": FbText.s("out.goes", [_who(id)]), "sub": FbText.s("out.alone") if e.left == 1 else FbText.s("out.left", [e.left]), "col": Kit.TEAM[e.team]}
		"KICKOFF":
			was_goal_kick = false; if gone_.is_empty(): pop(FbText.s("kickoff"), "", Kit.GOLD, false, 0.9)
			else: pop(gone_.text, gone_.sub, gone_.col, false, 2.0); gone_ = {}
		"SET": was_goal_kick = e.k == "goal"
		"ART": tag(Tx.s("art." + e.art), Kit.GOLD if run.sim.players[id].team == 0 else Kit.RED, id, 1.3); tags[-1]["art"] = e.art          # a skill goes off (CR-142)
		"NUTMEG": tag(FbText.s("nutmeg"), Kit.GOLD if run.sim.players[id].team == 0 else Kit.RED, id, 1.3)
		"POST": pop(FbText.s("post"), "", Kit.ORANGE)
		"BAR": pop(FbText.s("bar"), "", Kit.ORANGE)
		"BLOCK": _came(e, FbText.s("block"), col, FbArts.DEFENCE)
		"STEAL": if run.human in [id, e.get("from", -1)]: _came(e, FbText.s("steal"), col, FbArts.DEFENCE)
		"INTERCEPT": if id == run.human: _came(e, FbText.s("cut"), col, FbArts.DEFENCE)
		"BEAT": if id == run.human: _came(e, FbText.s("beat"), col, FbArts.MOVES)
		"STOPPED": tag(FbText.s("stopped"), Kit.TEAM[run.sim.players[id].team], id)          # the gate (CR-226)
		"NOT_NOW": if id == run.human: tag(FbText.s("ult." + str(e.side)), Kit.MIST, id)          # his move is for the other side of the ball
		"NO_LANE": tag(Tx.s("tag_.shut"), Kit.MIST, id)          # he has heard the call, and there is a man in the way (CR-153)
		"FOUL":          # one plate: what it was and what comes of it, in the colour of the side that gets it, and who takes it (CR-223). In an exercise there is no kick, only the word
			if not e.has("kind"): tag(FbText.s("foul"), Kit.RED, id, 1.3)
			else:
				var by: int = run.sim.dead.get("by", -1); var mine: bool = e.kind == "pen" and by >= 0 and by == run.human; tags.clear(); pops.clear(); pop(FbText.s("foul." + e.kind), FbText.s("pen.how") if mine else _who(by), Kit.TEAM[run.sim.players[e.on].team], false, 2.6 if mine else 1.6)          # his own penalty: how it is done stays until he can do it
				hurt[run.sim.players[id].team] = 1.0
		"PEN_MISS": pops.clear(); pop(FbText.s("pen.miss"), "", Kit.TEAM[1 - int(e.team)], false, 1.2)
		"NO_GOAL": pop(FbText.s("nogoal" if not was_goal_kick else "nogoal.kick"), "", Kit.RED)
		"GOLDEN": pop(FbText.s("golden"), "", Kit.GOLD, true, 2.0)
		"TIME_UP": pop(FbText.s("time"), "", Kit.MIST)
func _process(dt: float) -> void:
	tip_t += dt; for p: Dictionary in pops: p.t += dt
	for p: Dictionary in tags: p.t += dt
	if not said.is_empty(): said.t -= dt
	tags = tags.filter(func(p: Dictionary) -> bool: return p.t < p.d and not bare)          # when a goal is shown again he stands somewhere else
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t < p.d); for i in 2: bump[i] = maxf(0.0, bump[i] - dt * 2.0); hurt[i] = maxf(0.0, hurt[i] - dt * 0.8); put[i] = maxf(0.0, put[i] - dt * 1.4)
	queue_redraw()
func pause_rect() -> Rect2: var s := Kit.safe(self); return Rect2(s.position, Vector2(52, 44))
func _input(e: InputEvent) -> void:
	if is_visible_in_tree() and not bare and (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and pause_rect().grow(12).has_point(e.position): pause_pressed.emit(); get_viewport().set_input_as_handled()

func _draw() -> void:
	if run == null: return
	Kit.hold(); _score(); if not bare: _power(); _lost(); _count()
	Kit.flush(self); Kit.hold(); _tags(); _pops(); Kit.flush(self)
	if bare: return
	var s := Kit.safe(self); var r := pause_rect(); Kit.panel(self, r, Color(Kit.INK, 0.75)); for k in 2: Ink.box(self, Rect2(r.get_center() + Vector2(-9 + k * 11, -9), Vector2(6, 18)), Kit.MIST)
	if fps_on: Hud.speed(self, s.position + Vector2(64, 22 if said.is_empty() and (tips == null or tips.now.is_empty()) else 74))          # the work in a picture too: what a player reads out there says where a slow picture comes from
	if not carry.is_empty() and (touch == null or not touch.visible): Hud.row(self, s.end - Vector2(48, 74), carry, arts, FbArts.ALL, FbArts.DEFENCE, FbInput.role(run.sim, run.human) == "def", ["anchor"], device)
	strip = Rect2(); var now := _now(s)
	if drill != null: _task(s)
	elif tip != "" and tip_t < 7.0:
		var a := clampf(tip_t * 4.0, 0.0, 1.0) * clampf((7.0 - tip_t) * 2.0, 0.0, 1.0); var w := minf(Kit.width(tip, 20) + 60.0, s.size.x); var b := Rect2(size.x / 2 - w / 2, s.position.y + (62 if run.sim.house == "" else 104), w, 42); strip = b
		Kit.panel(self, b, Color(Kit.INK, 0.86 * a), 0.18); Kit.panel(self, Rect2(b.position, Vector2(12, 42)), Color(Kit.GOLD, a), 0.18); Kit.text(self, tip, b.get_center() + Vector2(4, 0), 20, Color(Kit.MIST, a), null, 1, 0, Kit.INK, w - 44.0)
	if now or drill == null and strip.size.x > 0.0: pass          # in an exercise what to do and how to do it stand there together (CR-216)
	elif tips != null and not tips.now.is_empty(): _lesson(s)
	else: lesson = Rect2()
## What the exercise asks for: beside the scoreboard, on the side the lessons leave free, and off the pitch, where it hid the men at the far side (CR-216).
func _task(s: Rect2) -> void:
	if tip_t >= 7.0: return
	var from := size.x / 2 + 268.0 + 8.0; var room := s.end.x - from; var ls := Tips.lines(tip, room - 40.0); var px := 22 if ls.size() == 1 else 17; var w := 0.0; for l: String in ls: w = maxf(w, Kit.width(l, px))
	var a := clampf(tip_t * 4.0, 0.0, 1.0) * clampf((7.0 - tip_t) * 2.0, 0.0, 1.0); strip = Rect2(from, s.position.y + 1.0, minf(room, w + 40.0), 48)
	Kit.panel(self, strip, Color(Kit.INK, 0.90 * a), 0.18); Kit.panel(self, Rect2(strip.position, Vector2(12, 48)), Color(Kit.GOLD, a), 0.18)
	for i in ls.size(): Kit.text(self, ls[i], Vector2(from + 24.0, strip.get_center().y + (i * 20.0 - 10.0 if ls.size() > 1 else 0.0)), px, Color(Kit.MIST, a), null, 0, 0, Kit.INK, strip.size.x - 34.0)
## One thing to try, with the picture of its button. Done: it says so and goes. Beside the scoreboard and no lower (CR-109): the camera keeps the men below that line.
func _lesson(s: Rect2) -> void:
	var say := FbTips.words(tips.now.id, device); lesson = _place(s, say); tips.plate(self, lesson, say, true)
func _place(s: Rect2, say: String) -> Rect2:
	var from := pause_rect().end.x + 8.0; var room := size.x / 2 - 268.0 - 4.0 - from; var ls := Tips.lines(say, room - 104.0)
	return Rect2(from, s.position.y + 1.0, minf(room, Tips.wide(say) if ls.size() == 1 else ls.reduce(func(a: float, l: String) -> float: return maxf(a, Kit.width(l, 17)), 0.0) + 104.0), 48)
## A signature move runs: what to do with it, or how one defends against it (CR-127). In the place of the lessons, and every time.
func _now(s: Rect2) -> bool:
	if run.human < 0: return false
	var m := run.sim; var me := m.players[run.human]; var k := FbNow.mine(m, me, run.ai.only_passes); var o: FbPlayer = me if k != "" else FbNow.foe(m, me)
	if o != null: said = {"k": k if k != "" else FbNow.key(m, o), "who": o, "t": STAY}
	elif not said.is_empty() and (said.t <= 0.0 or said.who.ult <= 0 or not m.live() or said.who.team != me.team and m.passing.is_empty() and (FbInput.role(m, me.id) == "def") == (FbUlt.side(said.who) == "def")): said = {}          # the last: he has lost the ball, the button of the line is not on the glass any more
	if said.is_empty(): return false
	o = said.who; var them := o.team != me.team; var say := FbNow.against(said.k, Roster.title(o.data.id), device) if them else FbNow.words(said.k, device)
	lesson = _place(s, say); FbNow.plate(self, lesson, say, said.k, o, them); return true
## The panel of an exercise: its name, what one has, the time of this try, and a mark for each try.
func _exercise() -> void:
	var c := size.x / 2; var y := Kit.safe(self).position.y; var n: int = drill.k.tries; var t := ceili(maxf(drill.left, 0.0) / 60.0); var rush := t <= 3
	Kit.panel(self, Rect2(c - 268, y, 206, 50), Color(Kit.INK, 0.95), 0.25); Kit.panel(self, Rect2(c - 268, y, 22, 50), Kit.TEAL, 0.25); Kit.text(self, FbText.s("dr." + drill.k.id), Vector2(c - 154, y + 25), 22, Kit.MIST, null, 1, 0, Kit.INK, 168.0)
	Kit.panel(self, Rect2(c - 62, y - 4, 124, 58), Kit.RED if rush else Kit.MIST, 0.25); Kit.text(self, str(t), Vector2(c, y + 25), 38, Color.WHITE if rush else Kit.INK, Kit.num)
	var got := FbDrill.stars(drill.k.id, drill.score); Kit.panel(self, Rect2(c + 62, y, 206, 50), Color(Kit.INK, 0.95), 0.25); Kit.text(self, str(drill.score), Vector2(c + 112, y + 26), 38, Color.WHITE, Kit.num); Kit.text(self, "★".repeat(got) + "☆".repeat(3 - got), Vector2(c + 196, y + 25), 24, Kit.GOLD)
	if n > 0: Kit.panel(self, Rect2(c - n * 15.0 - 10, y + 58, n * 30.0 + 20, 28), Color(Kit.INK, 0.9), 0.25)
	for i in n: Ink.disc(self, Vector2(c + (i - (n - 1) / 2.0) * 30.0, y + 72), 9.0, Color(Kit.GREY, 0.55) if i >= drill.marks.size() else (Kit.TEAL if drill.marks[i] else Kit.RED))
func _score() -> void:
	if drill != null: _exercise(); return
	var m := run.sim; var c := size.x / 2; var y := Kit.safe(self).position.y
	for t in 2:
		var sg := -1.0 if t == 0 else 1.0; var r := Rect2(c + (-268.0 if t == 0 else 62.0), y, 206, 50)
		Kit.panel(self, r, Color(Kit.INK, 0.95), 0.25); Kit.panel(self, Rect2(r.position + Vector2(0 if t == 0 else 196, 0), Vector2(22 if t == 0 else 10, 50)), Kit.TEAM[t], 0.25)
		Kit.text(self, names[t], Vector2(r.get_center().x + sg * 30, r.get_center().y), 20, Kit.MIST, null, 1, 0, Kit.INK, 116.0)
		if not m.free: Kit.panel(self, Rect2(r.get_center().x + sg * 30 - 38, r.end.y + 1, 76, 16), Color(Kit.INK, 0.88), 0.25)
		if not m.free: for f in FbDead.LIMIT: var had: bool = f < m.fouls[t]; var all_: bool = m.fouls[t] >= FbDead.LIMIT - 1; Ink.disc(self, Vector2(r.get_center().x + sg * 30 + (f - (FbDead.LIMIT - 1) * 0.5) * 15.0, r.end.y + 9), (4.6 if had else 3.0) + 4.0 * hurt[t] * float(f == mini(m.fouls[t], FbDead.LIMIT) - 1), (Kit.RED if all_ else Kit.GOLD) if had else Color(Kit.MIST, 0.45))          # the fouls of a team: red when the next one is a penalty (CR-223)
		Kit.text(self, str(m.score[t]), Vector2(r.get_center().x - sg * 60, r.get_center().y + 1), int(38 + 14 * bump[t]), Kit.GOLD if bump[t] > 0.0 else Color.WHITE, Kit.num)
	if m.house != "": _street(c, y)
	var rush: bool = m.clock <= 10.0 and m.phase != FbSim.Phase.OVER; var k := Rect2(c - 62, y - 4, 124, 58); Kit.panel(self, k, Kit.RED if rush or m.golden else Kit.MIST, 0.25); var on := Color.WHITE if rush or m.golden else Kit.INK
	Kit.text(self, Hud.clock_text(maxf(m.clock, 0.0)), k.get_center() + Vector2(0, -8), 32, on, Kit.num)
	Kit.text(self, FbText.s("golden") if m.golden else FbText.s("out.first") if m.house == "out" else FbText.s("bank.first", [target]) if m.house == "bank" else (FbText.s("first", [target]) if target > 0 else FbText.s("timed")), k.get_center() + Vector2(0, 17), 17, Color(on, 0.85), null, 1, 0, Kit.INK, 102.0)
## Under the score of each side: what lies in its bank, or who is still there (CR-238).
func _street(c: float, y: float) -> void:
	var m := run.sim; var bank: bool = m.house == "bank"; var n: int = FbStreet.MOST if bank else m.n
	for t in 2:
		var mid := c + (-165.0 if t == 0 else 165.0); var wide := n * 21.0 + 30.0; var r := Rect2(mid - wide * 0.5, y + 70.0, wide, 28.0); Kit.panel(self, r, Color(Kit.INK, 0.92), 0.25)
		for i in n:
			var at := Vector2(mid + (i - (n - 1) * 0.5) * 21.0, r.get_center().y)
			if bank: var full: bool = i < int(m.bank[t]); Ink.disc(self, at, (8.0 if full else 5.0) + 3.0 * put[t] * float(full), Kit.GOLD if full else Color(Kit.MIST, 0.35))
			else: var there: bool = i < FbStreet.left(m, t); var col := Color(Kit.TEAM[t] if there else Color(Kit.MIST, 0.28)); Ink.disc(self, at + Vector2(0, -5), 4.6, col); Ink.box(self, Rect2(at + Vector2(-6, 1), Vector2(12, 8)), col)
## A bar over his head while SHOOT is held: gold is full power, red is too much.
func _power() -> void:
	if run.human < 0 or not show_power: return
	var p := run.sim.players[run.human]
	if p.charge <= 0.0: return
	var q: Dictionary = view.screen_of(run.human, p.height + 0.55)
	if not q.inside: return
	var at: Vector2 = q.at; var r := Rect2(at.x - 46, at.y - 6, 92, 12); Kit.panel(self, r.grow(3), Color(Kit.INK, 0.85), 0.3); var f := minf(p.charge, 1.2) / 1.2; Kit.panel(self, Rect2(r.position, Vector2(92 * f, 12)), Kit.RED if p.charge > 1.0 else (Kit.GOLD if p.charge > 0.75 else Kit.TEAL), 0.3); Ink.box(self, Rect2(r.position.x + 92 / 1.2, r.position.y - 3, 2, 18), Color.WHITE)
## The four seconds to take a free kick, beside the ball (CR-223).
func _count() -> void:
	var m := run.sim; if not FbDead.waits(m) or not m.live(): return
	var q: Dictionary = view.screen_of(-1); if not q.inside: return
	var n := clampi(ceili(m.dead.left / 60.0), 0, 4); var c: Vector2 = q.at + Vector2(44.0 * (1.0 if view.at_pen else FbPitch.ahead(m.dead.team)), 6.0); Ink.disc(self, c, 19.0, Color(Kit.INK, 0.92)); Ink.ring(self, c, 19.0, 3.0, Kit.RED if n <= 1 else Kit.TEAM[m.dead.team], -PI * 0.5, -PI * 0.5 + TAU * fposmod(m.dead.left / 60.0, 1.0)); Kit.text(self, str(n), c + Vector2(0, 1), 27, Color.WHITE, Kit.num)
## When my man is out of the picture, an arrow at the edge says where he is.
func _lost() -> void:
	if run.human < 0 or view.at_pen: return
	var q: Dictionary = view.screen_of(run.human, 1.0); var box := Kit.safe(self).grow(-26.0); var at: Vector2 = q.at
	if q.inside and get_viewport_rect().grow(-6.0).has_point(at): return
	var c := size * 0.5; var d := (at - c).normalized() if q.get("front", true) else (c - at).normalized(); if d == Vector2.ZERO: d = Vector2.DOWN
	var k := minf(box.size.x * 0.5 / maxf(absf(d.x), 0.001), box.size.y * 0.5 / maxf(absf(d.y), 0.001)); var p := box.get_center() + d * k; var n := d.orthogonal()
	Ink.disc(self, p - d * 6.0, 23.0, Color(Kit.INK, 0.8)); Ink.tri(self, p + d * 15.0, p - d * 12.0 + n * 14.0, p - d * 12.0 - n * 14.0, Kit.GOLD)
func _tags() -> void:
	if tags.is_empty() or bare or view == null: return
	var full := _full()
	for p: Dictionary in tags:
		var a := clampf(p.t * 9.0, 0.0, 1.0) * clampf((p.d - p.t) * 5.0, 0.0, 1.0); var z := int(30 * (1.0 + 0.35 * maxf(0.0, 1.0 - p.t * 8.0))); var w := Kit.width(p.text, z) + z * 1.5; var sw := Kit.width(p.sub, 22) + 44.0; var h := z * 1.28
		var b := Vector2(maxf(Kit.width(p.text, 30) + 45.0, sw), 74.0); var c := _beside(p, b, full); full.append([Rect2(c - b / 2, b), 5.0]); c.y -= 18.0; if p.has("hop"): a *= clampf((p.t - p.hop) * 12.0 + 0.2, 0.0, 1.0)
		Kit.panel(self, Rect2(c.x - w / 2, c.y - h / 2, w, h), Color(Kit.INK, 0.94 * a), 0.3); Kit.panel(self, Rect2(c.x - w / 2, c.y + h / 2 - 5, w * 0.96, 5), Color(p.col, a), 0.3); Kit.text(self, p.text, c, z, Color(Color.WHITE, a), null, 1, 0, Color(Kit.INK, a))
		var r := Rect2(c.x - sw / 2, c.y + 22.0, sw, 33); Kit.panel(self, r, Color(Kit.INK, 0.88 * a), 0.3); Kit.text(self, p.sub, r.get_center(), 22, Color(Kit.MIST, a))
## A man on the screen, 0.6 m wide; up: how much more is his, over his head.
func _body(i: int, up := 0.0) -> Rect2:
	var h := view.chars[i].height; var a: Vector2 = view.screen_of(i).at; var b: Vector2 = view.screen_of(i, h).at; var k := absf(a.y - b.y) / h; return Rect2(minf(a.x, b.x) - 0.3 * k, minf(a.y, b.y) - up * k, absf(a.x - b.x) + 0.6 * k, absf(a.y - b.y) + up * k)
## What a word beside a man must not cover, and how much that matters.
func _full() -> Array:
	var c := size.x / 2; var o := [[Rect2(c - 272, 0, 544, Kit.safe(self).position.y + (54 if drill == null else 90)), 6.0], [pause_rect(), 6.0], [lesson, 6.0], [strip, 6.0]]
	for i in view.chars.size(): o.append([_body(i), 6.0])
	var b: Vector2 = view.screen_of(-1).at; o.append([Rect2(b, Vector2.ZERO).grow(12.0), 5.0])
	if run.human >= 0 and run.sim.players[run.human].charge > 0.0: var q: Vector2 = view.screen_of(run.human, run.sim.players[run.human].height + 0.55).at; o.append([Rect2(q.x - 49, q.y - 9, 98, 18), 5.0])
	if touch != null and touch.visible: var s := touch.spots(); for k: String in s: if touch.label(k) != "": o.append([Rect2(s[k][0], Vector2.ZERO).grow(s[k][1] * 0.95), 6.0])
	return o
const SOON := 0.35                           # s: so far ahead it looks who will run through it, a word that changes its place is hard to read
## The middle of the plate: over his head, a little higher or to a side of it, beside him, or under his feet. It keeps its place while that is good enough and glides along the same side of him; to another side it goes at once and comes up there again: on the way it would cross him.
func _beside(p: Dictionary, b: Vector2, full: Array) -> Vector2:
	var i: int = p.who; var up := 0.08; if i == run.human or i == view.receiver(): up = maxf(up, view.anims[i].gp[4].y + 0.66 - view.chars[i].position.y - view.chars[i].height)          # the arrow over him
	var me := _body(i); var m := _body(i, up); var room := Kit.safe(self); room = room.grow_individual(-b.x / 2, -b.y / 2, -b.x / 2, -b.y / 2); var x := m.get_center().x; var top := m.position.y - b.y / 2 - 3.0; var best := Vector2.ZERO; var least := INF; var at := 0; var soon := _soon(i)
	var l := [Vector2(x, top), Vector2(x + b.x * 0.2, top), Vector2(x - b.x * 0.2, top), Vector2(x + b.x * 0.4, top), Vector2(x - b.x * 0.4, top)]; for y: float in [me.position.y + b.y * 0.1, me.position.y + b.y * 0.5, me.end.y - b.y * 0.5]: l.append(Vector2(me.end.x + b.x / 2 + 7.0, y)); l.append(Vector2(me.position.x - b.x / 2 - 7.0, y))
	l.append(Vector2(x, me.end.y + b.y / 2 + 14.0)); l.append(Vector2(x, top - 32.0)); l.append(Vector2(me.end.x + b.x / 2 + 7.0, me.position.y - b.y * 0.3)); l.append(Vector2(me.position.x - b.x / 2 - 7.0, me.position.y - b.y * 0.3))          # the last three: when somebody stands close to him (CR-170)
	for n in l.size():
		var q: Vector2 = (l[n] as Vector2).clamp(room.position, room.end); var r := Rect2(q - b / 2, b); var cost := n * 0.03 - (0.35 if n == int(p.get("n", -1)) else 0.0) + q.distance_to(me.get_center()) / 400.0
		for f: Array in full: var o := r.grow(3.0).intersection(f[0]); if o.has_area(): cost += f[1] * (0.12 + o.get_area() / (b.x * b.y))
		for f: Rect2 in soon: var o := r.intersection(f); if o.has_area(): cost += 2.4 * o.get_area() / (b.x * b.y) + 0.08
		if cost < least: least = cost; best = q; at = n
	var side := func(k: int) -> int: return 0 if k < 5 or k == 12 else 3 if k == 11 else 1 + k % 2
	var to := best - me.get_center(); var was: int = p.get("n", -1); p["n"] = at
	if was >= 0 and side.call(was) != side.call(at): p["hop"] = p.t
	if was < 0 or side.call(was) != side.call(at): p["off"] = to
	else:
		p["off"] = (p.off as Vector2).lerp(to, 1.0 - exp(-14.0 * get_process_delta_time())); var there := Rect2(me.get_center() + p.off - b / 2, b)
		for j in view.chars.size(): if j != i and there.intersects(_body(j)): p["off"] = to; break          # no time to glide: somebody stands in the way
	return me.get_center() + p.off
## Where the others will be beside him soon, as he will be then.
func _soon(who: int) -> Array[Rect2]:
	var out: Array[Rect2] = []; var v := run.sim.players[who].vel
	for i in view.chars.size():
		if i == who: continue
		var a: Vector2 = view.screen_of(i).at; var body := _body(i)
		for t: float in [SOON * 0.45, SOON]:          # on the way there as well
			var d := (run.sim.players[i].vel - v) * t; var to := view.chars[i].position + Vector3(d.x, 0, d.y)
			if not view.cam.is_position_behind(to): out.append(Rect2(body.position + view.cam.unproject_position(to) - a, body.size))
	return out
## Whose goal it was: over the pitch the moment it falls, and beside him while it is shown again, then with how he scored it (CR-130). There it ends at 36 % of the width.
func _goal_plate(p: Dictionary, a: float) -> void:
	var man := run.sim.players[p.id]; var k := 1.0 + 0.35 * maxf(0.0, 1.0 - p.t * 8.0); var s := Kit.safe(self); var how := str(view.moments.kept.get("k", "goal")); var word: String = p.text if not bare or how == "goal" else FbText.s("gk.loud", [FbText.s("gk." + how)]); var z := 64.0; var all := ClipPlate.loud_size(word, p.sub, int(z), 24, true)
	if bare: var room := size.x * 0.355 - s.position.x - 6.0; z *= minf(1.0, room / all.x)
	var sz := maxi(int(z * 0.375), Kit.SMALL); all = ClipPlate.loud_size(word, p.sub, int(z), sz, true); var big := int(z * k)
	var at := Vector2(s.position.x + 6.0, s.end.y - all.y - 26.0) if bare else Vector2((size.x - all.x) * 0.5 + (1.0 - a) * 40.0, size.y * 0.25 - z * 0.62)
	banner = ClipPlate.loud(self, at, man.data.id, man.team == 1, word, p.sub, p.col, big, sz, true, a)
func _pops() -> void:
	var y := size.y * (0.25 if not bare else 0.70); banner = Rect2()
	for p: Dictionary in pops:
		if p.get("goal", false): _goal_plate(p, clampf(p.t * 9.0, 0.0, 1.0) * clampf((p.d - p.t) * 5.0, 0.0, 1.0)); y += 130.0 if not bare else 0.0; continue
		var a := clampf(p.t * 9.0, 0.0, 1.0) * clampf((p.d - p.t) * 5.0, 0.0, 1.0); var z := int((64 if p.big else 30) * (1.0 + 0.35 * maxf(0.0, 1.0 - p.t * 8.0))); var w := Kit.width(p.text, z) + z * 1.5; var h := z * 1.28; var c := Vector2(size.x * 0.5 + (1.0 - a) * 40, y); if bare: c.x = Kit.safe(self).position.x + size.x * 0.03 + maxf(w, Kit.width(p.sub, 22) + 44) * 0.5
		Kit.panel(self, Rect2(c.x - w / 2, c.y - h / 2, w, h), Color(p.col if p.big else Kit.INK, 0.94 * a), 0.3); if not p.big: Kit.panel(self, Rect2(c.x - w / 2, c.y + h / 2 - 5, w * 0.96, 5), Color(p.col, a), 0.3)
		Kit.text(self, p.text, c, z, Color(Color.WHITE, a), null, 1, 10 if p.big else 0, Color(Kit.INK, a))
		if p.sub != "": var sw := Kit.width(p.sub, 22) + 44; var r := Rect2(c.x - sw / 2, c.y + h / 2 + 3, sw, 33); Kit.panel(self, r, Color(Kit.INK, 0.88 * a), 0.3); Kit.text(self, p.sub, r.get_center(), 22, Color(Kit.MIST, a))
		y += h + (33.0 if p.sub != "" else 0.0) + 14
