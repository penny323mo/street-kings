class_name Hud
extends Control
## Score, clocks, player markers, shot timing and short call-outs. Drawn by hand each frame; no interactive parts in the middle.
signal pause_pressed
var run: MatchRunner
var view: MatchView
var pops: Array = []                        # call-outs: {t, text, sub, col, big}
var tags: Array = []                        # world labels: {t, pos, text, col}
var timing := {}                            # last release: {t, tc, ms}
var names := ["", ""]                      # set by Main in the current language
var bump := [0.0, 0.0]
var show_timing := true
var training := false
var drill: BbDrill = null                   # an exercise (CR-239): what it is, how far one is and why the last one went wrong
var field: ShootField                       # who else shoots in a contest (CR-066)
var hint := ""
var tip := ""                              # the free court: how to get the ball back, until it has been read
var tip_t := 0.0
var tips: BbTips = null                     # what the buttons do, one at a time (CR-102)
var device := "keys"
var lesson := Rect2()                       # where it was drawn last, for tests
var shade := Rect2()                        # the part of the picture that a word of advice covers now
var aside := 0.0                            # 0: it is there, 1: it has stepped back, because a shot flies behind it (CR-183)
const FAINT := 0.16                         # so much of it is left then
var hint_done := 0.0
static var perf := ""                      # second line of the FPS display, renewed once a second
static var perf_at := 0
var fps_on := false
var arts := {}                              # button -> skill that a press would be now (CR-141)
var carry: Array = []                       # [skill, how far it has rested]
var big_text := 1.0
var put := [0.0, 0.0]                        # points have just gone into the bank of a team (CR-240)
var took := -1                               # tick of a steal that emptied theirs: it has its plate
func low() -> float: return 0.0 if run == null else 52.0 if run.sim.house == "bank" else 68.0 if run.sim.house == "share" else 0.0          # so much lower the advice lies, under what the sides have put by

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size
func bind(r: MatchRunner, v: MatchView, quiet := false) -> void:          # quiet: an exercise does not read out its rules
	run = r; view = v; r.happened.connect(_on)
	var odd := RuleSet.odd(r.sim.rules()) if r.human >= 0 and not quiet else []; if odd.size() == 1 and r.sim.house != "": pop(Tx.s("house." + r.sim.house), Tx.s("house_d." + r.sim.house), Kit.GOLD, true, 5.0)
	elif odd.size() > 0: pop(Tx.s("rules.head"), RuleSet.words(odd), Kit.GOLD, true, 5.0)

## The best there is: gold when we have done it, red when they have (CR-159).
static func best(team: int) -> Color: return Kit.GOLD if team == 0 else Kit.RED
func pop(text: String, sub := "", col := Kit.MIST, big := false, dur := 1.5) -> void:
	for p in pops:          # the same thing once more while it is still being said: one plate that counts, not two alike (CR-126)
		if p.text == text and p.sub == sub and p.t < p.d - 0.2: p.n += 1; p.t = 0.03; p.d = dur; p.col = col; return
	pops.append({"t": 0.0, "d": dur, "text": text, "sub": sub, "col": col, "big": big, "n": 1})
	while pops.size() > 2: pops.pop_front()

func _name(i: int) -> String: return Roster.title(run.sim.players[i].data.id)
## His face goes with the last call-out (CR-130). Not with a basket: there the close-up shows him already.
func _by(i: int) -> void: if pops.size(): pops[-1]["face"] = run.sim.players[i].data.id; pops[-1]["them"] = run.sim.players[i].team == 1
const HELP := 1.7                           # s: a word that says what to do now stays long enough to be read
func _tag(id: int, text: String, col: Color, dur := 0.9) -> void:
	if tags.any(func(t: Dictionary) -> bool: return t.id == id and t.has("art") and t.t < 0.7): return          # the name of a skill is read before anything else is said of him
	var was := tags.filter(func(t: Dictionary) -> bool: return t.id == id and t.text == text); tags = tags.filter(func(t: Dictionary) -> bool: return t.id != id)
	tags.append({"t": 0.1 if was else 0.0, "d": dur, "id": id, "text": text, "col": col}); if was: for k: String in ["side", "moves", "from", "shown", "up"]: if was[0].has(k): tags[-1][k] = was[0][k]          # said again: it stays where it is and does not jump up once more

func _on(e: Dictionary) -> void:
	if e.has("art") and e.type != "ART": tags = tags.filter(func(t: Dictionary) -> bool: return t.get("art", "") != e.art)          # it worked: the large word takes the place of the small one (CR-126)
	var s := run.sim; var me := run.human
	match e.type:
		"ART": tags = tags.filter(func(t: Dictionary) -> bool: return t.id != e.who); _tag(e.who, Tx.s("art." + e.art), best(s.players[e.who].team), 1.3); tags[-1]["art"] = e.art
		"INSIDE": pop(Tx.s("shoot.inside"), "", Kit.RED, false, 1.1)
		"BASKET":
			bump[e.team] = 1.0
			if e.has("contest"):
				if e.gold: pop(Tx.s("shoot.gold"), "", Kit.GOLD, true, 1.1)
				return
			var lit_: String = "" if not e.has("lit") else Tx.s("share.all", [e.share]) if e.share > 0 else Tx.s("share.n", [e.lit, s.n])          # CR-241
			if lit_ != "": put[e.team] = 1.0
			if e.has("loose"): pop(Tx.s("pop.basket"), lit_, Kit.TEAM[e.team]); return
			close_pts = e.pts
			if e.get("style", false): _tag(e.who, Tx.s("pop.style"), best(e.team))
			var sub := Tx.s("pop.scorer", [_name(e.who), e.pts]) if e.assist < 0 else Tx.s("pop.assist", [_name(e.who), e.pts, _name(e.assist)])
			if e.has("bank"): sub += Tx.s("gap") + Tx.s("bank.cash", [e.bank]); put[e.team] = 1.0
			if lit_ != "": sub += Tx.s("gap") + lit_
			if Replay.decisive(e, s): pops.clear(); pop(Tx.s("pop.killer") if s.score[e.team] - e.pts <= s.score[1 - e.team] + 1 else Tx.s("pop.winner"), sub, best(e.team), true, 3.0)
			elif e.has("art"): pop(Tx.s("pop.art", [Tx.s("art." + e.art)]), sub, Kit.TEAM[e.team], true, 1.8)          # what everybody will talk about is the skill, not the kind of shot (CR-141)
			elif e.get("oop", false): pop(Tx.s("pop.oop"), sub, best(e.team), true, 1.8)
			elif e.get("put", false): pop(Tx.s("pop.put_dunk") if e.kind == PlayerSim.Act.DUNK else Tx.s("pop.tip_in"), sub, Kit.TEAM[e.team], e.kind == PlayerSim.Act.DUNK)
			elif e.get("st", "") == "hook": pop(Tx.s("pop.hook"), sub, Kit.TEAM[e.team])
			elif e.kind == PlayerSim.Act.DUNK: pop(Tx.s("pop.dunk"), sub, Kit.TEAM[e.team], true)
			elif Hype.is_three(e): pop(Tx.s("pop.three"), sub, Kit.TEAM[e.team], true)
			elif e.kind == PlayerSim.Act.LAYUP: pop(Tx.s("pop.clutch") if e.get("clutch", false) else Tx.s("pop.layup"), sub, Kit.TEAM[e.team])
			else: pop(Tx.s("pop.swish") if e.swish else Tx.s("pop.basket"), sub, Kit.TEAM[e.team])
		"SHOT" when e.who != me and me >= 0 and s.players[e.who].team != s.players[me].team and e.c > 0.25 and Guard.fan(s.players[e.who], s.players[me]) > 0.5: _tag(me, Tx.s("tag_.smother") if e.c > 0.6 else Tx.s("tag_.contest"), Kit.GOLD if e.c > 0.6 else Kit.TEAL); tags[-1]["low"] = true          # at his feet, by the fan: over his head the shot flies
		"SHOT": if e.who == me: timing = {"t": 0.0, "tc": e.tc, "ms": e.ms, "c": e.c, "far": run.sim.shot.get("d", 0.0) > 7.4, "weak": e.tc != 0 and e.get("rate", 99.0) < 65.0}
		"BLOCK": pop(Tx.s("pop.art", [Tx.s("art." + e.art)]) if e.has("art") else Tx.s("pop.pin") if e.get("st", "") == "pin" else Tx.s("pop.grab") if e.get("st", "") == "grab" else Tx.s("pop.block"), _name(e.who), Kit.TEAM[s.players[e.who].team], true, 1.1); _by(e.who)
		"PUMP": if e.who == me: _tag(me, Tx.s("tag_.fake"), Kit.TEAL)
		"FOOLED": _tag(e.on, Tx.s("tag_.fooled"), best(s.players[e.who].team))
		"MOVE": if e.who == me and e.get("chain", 1) >= 2: _tag(me, (Tx.s("tag_.combo", [e.chain]) if not e.get("sig", false) else Tx.s("move." + PlayerSim.Act.keys()[e.act]) + "  " + Tx.s("tag_.combo", [e.chain])), Kit.GOLD)
		"ULT": cut = {"t": 0.0, "d": 0.95 if e.who == me else 0.70, "text": Tx.s("ult." + e.kind), "sub": _name(e.who), "col": Fx.tint(Fx.ULT_COL[e.kind], s.players[e.who].team == 0)}; pops.clear()
		"ENERGY_FULL": if e.who == me: _tag(me, Tx.s("tag_.full"), Kit.GOLD)
		"MARKED": _tag(e.who, Tx.s("tag_.marked"), Fx.tint(Fx.ULT_COL.gift, s.players[e.who].team == 0))
		"CATCH": if e.who == me and e.get("feed", 0.0) > 0.55 and s.players[me].pos.length() < 8.2 and s.cleared: _tag(me, Tx.s("tag_.fed"), Kit.TEAL)
		"BANK":          # what he did and what it is worth, one plate (CR-126)
			put[e.team] = 1.0
			if e.of == "stop":
				if pops.size() and pops[-1].t == 0.0 and pops[-1].big: pops[-1].sub += Tx.s("gap") + Tx.s("bank.take", [e.add])
				else: _tag(e.who, Tx.s("tag_.steal") + Tx.s("gap") + Tx.s("bank.take", [e.add]), best(e.team), 1.4); took = s.tick
			elif e.of == "ankles":
				if pops.size(): pops[-1].sub += Tx.s("gap") + Tx.s("bank.n", [e.add])
			elif e.of in ["combo", "pass"] and not (tags.size() and tags[-1].id == e.who and tags[-1].t < 0.15): _tag(e.who, (Tx.s("tag_.combo", [s.players[e.who].chain]) if e.of == "combo" else Tx.s("bank.pass")) + Tx.s("gap") + Tx.s("bank.n", [e.add]), best(e.team), 1.3)
			elif tags.size() and not tags[-1].has("art"): tags[-1].text += Tx.s("gap") + Tx.s("bank.n", [e.add]); tags[-1].d = 1.3
		"STEAL": if s.house != "lock" and took != s.tick: _tag(e.who, Tx.s("tag_.steal"), best(s.players[e.who].team))
		"STOP_POINT": bump[e.team] = 1.0; _tag(e.who, Tx.s("pop.stop"), best(e.team))
		"FIRE": pop(Tx.s("pop.fire"), Tx.s("pop.fire_d", [names[e.team]]), Kit.ORANGE, true, 2.2)
		"MATCH_POINT": pop(Tx.s("pop.point"), Tx.s("pop.point_both") if e.both else Tx.s("pop.point_d", [names[e.team]]), Kit.TEAM[e.team] if not e.both else Kit.ORANGE, true, 2.2)
		"ANKLES": pop(Tx.s("pop.ankles"), _name(e.who), Kit.TEAM[s.players[e.who].team], true, 1.1); _by(e.who)
		"AND_ONE": pop(Tx.s("pop.and_one"), Tx.s("plus", [1]), best(s.players[e.who].team), true)
		"FOUL": pop(Tx.s("pop.foul"), Tx.s("pop.foul_n", [_name(e.who), e.count]), Kit.RED if s.players[e.who].team == 0 else Kit.TEAL); _by(e.who)
		"CHARGE": pop(Tx.s("pop.charge"), Tx.s("pop.charge_d", [_name(e.on)]), Kit.RED if s.players[e.who].team == 0 else Kit.TEAL, true); _by(e.who)
		"STOPPED": _tag(e.who, Tx.s("tag_.stopped"), best(s.players[e.who].team))
		"BONUS": pop(Tx.s("pop.bonus"), Tx.s("pop.bonus_d", [s.foul_limit]), Kit.GOLD)
		"VIOLATION": pop(Tx.s("pop.clear") if e.get("why", "") == "CLEAR" else Tx.s("pop.violation"), Tx.s("pop.violation_d"), Kit.RED)
		"OUT": pop(Tx.s("pop.out"), "", Kit.MIST, false, 0.9)
		"HORN": pop(Tx.s("pop.horn"), "", Kit.GOLD)
		"GOALTEND": pop(Tx.s("pop.goaltend"), Tx.s("pop.goaltend_d"), Kit.RED)
		"LAST_PLAY": pop(Tx.s("pop.last_play"), "", Kit.GOLD)
		"OVERTIME": pop(Tx.s("pop.overtime"), Tx.s("pop.overtime_d") if s.over_kind == "golden" else Tx.s("rule_d.ot.four"), Kit.GOLD, true, 2.0)
		"DEUCE": pop(Tx.s("pop.deuce"), Tx.s("rule_d.margin.2"), Kit.GOLD, true, 2.4)
		"CLEARED": if e.who == me: _tag(me, Tx.s("tag_.cleared"), Kit.TEAL)
		"GAIN": if e.change and s.players[e.who].team == 0 and not s.cleared: _tag(e.who, Tx.s("tag_.clear"), Kit.GOLD, HELP)
		"REJECTED":
			if e.who == me and not e.why in ["SAME_TICK", "NO_BALL", "HAS_BALL"]: _tag(me, Tx.s("no." + (e.why if e.why in ["CLEAR", "NO_DRIBBLE", "TIRED", "NO_TARGET", "ENERGY", "THEIR_BALL"] else "other")), Kit.RED, HELP)
		"CALL": if e.who != me: _tag(e.who, Tx.s("tag_.call"), Kit.MIST)
		"NO_LANE": _tag(e.who, Tx.s("tag_.shut"), Kit.MIST)
		"SCREEN_CALL": _tag(e.who, Tx.s("tag_.screen"), Kit.MIST)

## The board, the ring, the net and the clock over them, on the screen.
func board_box() -> Rect2:
	var l: Array[Vector2] = []; for x: float in [-Court.BOARD_HW, Court.BOARD_HW]: for y: float in [Court.BOARD_Y0 - 0.35, Court.BOARD_Y1 + 0.45]: l.append(view.cam.unproject_position(Vector3(x, y, Court.BOARD_Z)))
	var r := Rect2(l[0], Vector2.ZERO); for p in l: r = r.expand(p)
	return r
## Somebody shoots, and the plate lies over the basket: whether it goes in is worth more than any advice.
func in_the_way() -> bool:
	if run == null or view == null or view.cam == null or not shade.has_area() or view.cam.is_position_behind(Vector3(0, Court.HOOP_Y, 0)): return false
	var m := run.sim; var up := m.bstate in [MatchSim.B.SHOT, MatchSim.B.REBOUND, MatchSim.B.SCORING] or m.owner >= 0 and m.players[m.owner].act in [PlayerSim.Act.DUNK, PlayerSim.Act.LAYUP]
	return up and shade.grow(6.0).intersects(board_box())
func _process(dt: float) -> void:
	tip_t += dt; aside = move_toward(aside, float(in_the_way()), dt * 7.0)
	for p in pops: p.t += dt
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t < p.d)
	for t in tags: t.t += dt
	tags = tags.filter(func(t: Dictionary) -> bool: return t.t < t.d)
	dial_t += dt
	for i in 2: bump[i] = maxf(0.0, bump[i] - dt * 2.0); put[i] = maxf(0.0, put[i] - dt * 2.0)
	if not cut.is_empty(): cut.t += dt; if cut.t >= cut.d: cut = {}
	_stuck(dt)
	if not timing.is_empty(): timing.t += dt; if timing.t > 1.1: timing = {}
	queue_redraw()

## The dribble is used up and he pushes the stick: say once why his feet stay where they are.
var stuck_t := 0.0
func _stuck(dt: float) -> void:
	var on := false
	if run != null and run.human >= 0:          # only in play: after a basket he walks back with it in his hands, and there is nothing to shoot at (KI-103)
		var m := run.sim; var p := m.players[run.human]; var done := m.phase == MatchSim.Phase.LIVE and m.owner == p.id and m.bstate == MatchSim.B.HELD and m.dribble_used; on = done and p.act == PlayerSim.Act.NONE and p.intent.move.length() > 0.6
		if not done and not tags.is_empty(): var say := Tx.s("no.NO_DRIBBLE"); tags = tags.filter(func(q: Dictionary) -> bool: return q.id != p.id or q.text != say)
		if on and stuck_t < 0.30 and stuck_t + dt >= 0.30: _tag(p.id, Tx.s("no.NO_DRIBBLE"), Kit.RED, HELP)
	stuck_t = stuck_t + dt if on else 0.0

func _gui_or_touch(at: Vector2) -> bool: return pause_rect().grow(12).has_point(at)
func pause_rect() -> Rect2: var s := Kit.safe(self); return Rect2(s.position, Vector2(52, 44))
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _gui_or_touch(e.position): pause_pressed.emit(); get_viewport().set_input_as_handled()

## A word of advice stands in the free corner under the pause button, over nobody and beside the basket.
func corner_box(t: String) -> Rect2: var s := Kit.safe(self); return Rect2(s.position.x + 8, s.position.y + 52 + low(), minf(Kit.width(t, 20) + 50.0, size.x / 2 - 148.0 - s.position.x), 40)
## Where the word of the coach stands: in the row of the score, which a lesson does not have. Lower down it lay on the backboard (CR-157).
func hint_box() -> Rect2: var s := Kit.safe(self); var w := clampf(Kit.width(hint, 22) + 64.0, 520.0, s.size.x - 2.0 * (pause_rect().size.x + 16.0)); return Rect2(size.x / 2 - w / 2, s.position.y, w, 50)
static func clock_text(t: float) -> String: return "%d:%02d" % [int(ceilf(t)) / 60, int(ceilf(t)) % 60] if t >= 10.0 else "%.1f" % t

func _draw() -> void:
	if run == null or run.before.is_empty(): return
	Kit.hold(); _markers(); Kit.flush(self); _close(); Kit.hold(); _energy(); _carried(); _score(); Kit.flush(self); Kit.hold(); _pops(); Kit.flush(self); _cut()
	var s := Kit.safe(self); var r := pause_rect()
	Kit.panel(self, r, Color(Kit.INK, 0.75)); for k in 2: Ink.box(self, Rect2(r.get_center() + Vector2(-9 + k * 11, -9), Vector2(6, 18)), Kit.MIST)
	if hint != "":
		var b := hint_box(); var w := b.size.x; Kit.panel(self, b, Color(Kit.INK, 0.86), 0.18); Kit.panel(self, Rect2(b.position, Vector2(16, b.size.y)), Kit.GOLD if hint_done <= 0.0 else Kit.TEAL, 0.18)
		Kit.text(self, hint, b.get_center() + Vector2(6, 0), 22, Kit.MIST, null, 1, 0, Kit.INK, w - 50.0)
	if fps_on: speed(self, s.position + Vector2(64, 22))

## The speed display, the same in both sports and out for a walk: pictures a second, the work in one picture, how much the picture was lowered, and the limit of the device.
static func speed(c: CanvasItem, at: Vector2) -> void:
	if Time.get_ticks_msec() > perf_at: perf_at = Time.get_ticks_msec() + 1000; perf = Tx.s("fps.line", ["%.1f" % AutoQuality.busy(), AutoQuality.rung + 1])
	Kit.text(c, "%d FPS" % Engine.get_frames_per_second(), at, 18, Kit.MIST, Kit.num, 0, 4)
	Kit.text(c, perf, at + Vector2(0, 22), 15, Kit.MIST, null, 0, 4)
	if AutoQuality.capped(): Kit.text(c, Tx.s("fps.cap", [roundi(AutoQuality.cap())]), at + Vector2(0, 42), 15, Kit.GOLD, null, 0, 4)

func _score() -> void:
	var m := run.sim; var c := size.x / 2; var y := Kit.safe(self).position.y
	if m.contest: _contest(m, c, y); return
	if training and m.free:
		var st: Dictionary = m.stats[0]; var b := Rect2(c - 120, y, 240, 46); Kit.panel(self, b, Color(Kit.INK, 0.88), 0.25); Kit.panel(self, Rect2(b.position, Vector2(14, 46)), Kit.TEAL, 0.25)
		Kit.text(self, Tx.s("practice.made", [st.fgm, st.fga]), b.get_center() + Vector2(4, 0), 24, Kit.MIST, null, 1, 0, Kit.INK, 200.0)
		if tip != "" and tip_t < 12.0:
			var a := clampf(tip_t * 4.0, 0.0, 1.0) * clampf((12.0 - tip_t) * 2.0, 0.0, 1.0); var q := corner_box(tip); var w := q.size.x
			Kit.panel(self, q, Color(Kit.INK, 0.86 * a), 0.18); Kit.text(self, tip, q.get_center(), 20, Color(Kit.MIST, a), null, 1, 0, Kit.INK, w - 40.0)
	lesson = Rect2(); shade = Rect2(); if training: return
	var mine := m.players[0]; var full := lerpf(1.0, FAINT, aside)
	if view != null and view.close_t < view.CLOSE_LEN and view.close_k != "warm": pass          # the small picture of the basket stands there: advice over it is read by nobody. The points stay (CR-164)
	elif UltNow.on(m, mine):          # his signature move runs: what to do with it, and how long it lasts
		var k0 := UltNow.what(m, mine); var say := UltNow.words(k0, device); var from := Kit.safe(self).position.x + 8.0; lesson = Rect2(from, y + 60 + low(), minf(Tips.wide(say), c - 40.0 - from), 48); UltNow.plate(self, lesson, say, k0, mine.ult / float(Ult.TICKS[Ult.kind(mine)]), false, false, full)
	elif UltNow.foe(m, mine) != null:          # an opponent's: how one defends against it
		var o := UltNow.foe(m, mine); var k0 := UltNow.what(m, o); var say := Tx.s("foe." + k0, [Roster.title(o.data.id)]); var from := Kit.safe(self).position.x + 8.0; lesson = Rect2(from, y + 60 + low(), minf(Tips.wide(say), c - 40.0 - from), 48); UltNow.plate(self, lesson, say, k0, o.ult / float(Ult.TICKS[Ult.kind(o)]), false, true, full)
	elif tips != null and not tips.now.is_empty():           # in the free corner, over nobody
		var say := BbTips.words(tips.now.id, device); var from := Kit.safe(self).position.x + 8.0; lesson = Rect2(from, y + 60 + low(), minf(Tips.wide(say), c - 40.0 - from), 48); tips.plate(self, lesson, say, false, full)
	elif tip != "" and tip_t < 5.0:                          # a word of advice in the free corner, over nobody
		var ta := full * clampf(tip_t * 4.0, 0.0, 1.0) * clampf((5.0 - tip_t) * 2.0, 0.0, 1.0); var tr := corner_box(tip); var tw := tr.size.x; shade = tr
		Kit.panel(self, tr, Color(Kit.INK, 0.90 * ta), 0.18); Kit.panel(self, Rect2(tr.position, Vector2(12, 40)), Color(Kit.GOLD, ta), 0.18); Kit.text(self, tip, tr.get_center() + Vector2(4, 0), 20, Color(Kit.MIST, ta), null, 1, 0, Kit.INK, tw - 36.0)
	if lesson.has_area(): shade = lesson
	if drill != null: _task(c, y); return
	for t in 2:
		var sg := -1.0 if t == 0 else 1.0; var r := Rect2(c + (-268.0 if t == 0 else 62.0), y, 206, 50)
		Kit.panel(self, r, Color(Kit.INK, 0.95), 0.25 * -sg if false else 0.25); Kit.panel(self, Rect2(r.position + Vector2(0 if t == 0 else 196, 0), Vector2(22 if t == 0 else 10, 50)), Kit.TEAM[t], 0.25)
		Kit.text(self, names[t], Vector2(r.get_center().x + sg * 30, r.get_center().y), 20, Kit.MIST, null, 1, 0, Kit.INK, 116.0)
		var big := int(38 + 14 * bump[t]); Kit.text(self, str(m.score[t]), Vector2(r.get_center().x - sg * 60, r.get_center().y + 1), big, Kit.GOLD if bump[t] > 0.0 else Color.WHITE, Kit.num)
		var hw := 172.0; var hr := Rect2(r.position.x + (24 if t == 0 else 6), r.end.y - 6, hw, 5); var hot: bool = m.fire[t] > 0; var hv: float = m.fire[t] / float(Hype.TICKS) if hot else m.hype[t] / Hype.FULL          # momentum
		Ink.box(self, hr, Color(1, 1, 1, 0.14)); Ink.box(self, Rect2(hr.position, Vector2(hw * hv, 5)), Kit.ORANGE.lerp(Color.WHITE, 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.018)) if hot else Kit.GOLD)
		if m.match_point(t): var pc := Rect2(r.end.x - 100, r.end.y + 2, 96, 24); Kit.panel(self, pc, Color(Kit.RED, 0.72 + 0.28 * _pulse(2.2)), 0.25); Kit.text(self, Tx.s("hud.point"), pc.get_center(), 17, Color.WHITE, Kit.bold, 1, 0, Kit.INK, 88.0)
		for f in mini(m.fouls[t], m.foul_limit): Ink.disc(self, Vector2(r.position.x + 40 + f * 11, r.end.y + 9), 3.6, Kit.RED if m.fouls[t] >= m.foul_limit else Kit.GOLD)
	var rush := last_ten(m); var beat := pow(fposmod(m.clock, 1.0), 2.0) if rush and calm() == 0.0 else 0.0; var k := Rect2(c - 62, y - 4, 124, 58).grow(5.0 * beat); Kit.panel(self, k, Kit.RED if rush else Kit.MIST, 0.25); var on := Color.WHITE if rush else Kit.INK
	Kit.text(self, Tx.s("hud.overtime") if m.overtime else clock_text(m.clock), k.get_center() + Vector2(0, -8), (int(36 + 8 * beat) if rush else 32) if not m.overtime else 24, on, Kit.num if not m.overtime else Kit.bold)
	Kit.text(self, (Tx.s("hud.next") if m.over_kind == "golden" else Tx.s("rule.ot.four")) if m.overtime else Tx.s("first_to", [m.target]) if m.target > 0 else Tx.s("hud.timed"), k.get_center() + Vector2(0, 17), 17, Color(on, 0.85), null, 1, 0, Kit.INK, 102.0)          # 12 was 6.5 points on a phone (CR-174)
	if m.house != "": var hc := Rect2(c + 164, y + 54, 104, 24); Kit.panel(self, hc, Kit.GOLD, 0.25); Kit.text(self, Tx.s("house." + m.house), hc.get_center(), 16, Kit.INK, null, 1, 0, Kit.INK, 96.0)
	if m.house == "bank": _bank(c, y)
	if m.house == "share" and m.n > 1: _lit(c, y)
	dial = {}; if m.use_shot_clock and m.phase == MatchSim.Phase.LIVE: _dial(m, y)

## Under the score of each side: what lies in its bank (CR-240).
func _bank(c: float, y: float) -> void:
	for t in 2:
		var mid := c + (-165.0 if t == 0 else 165.0); var r := Rect2(mid - 67.5, y + 80.0, 135.0, 26.0); Kit.panel(self, r, Color(Kit.INK, 0.92), 0.25)
		for i in Hype.MOST: var full: bool = i < int(run.sim.bank[t]); Ink.disc(self, Vector2(mid + (i - 2) * 21.0, r.get_center().y), (8.0 if full else 5.0) + 3.0 * put[t] * float(full), Kit.GOLD if full else Color(Kit.MIST, 0.35))

## Under the score of each side: the faces of those who have scored in this round are bright, with a gold edge (CR-241).
func _lit(c: float, y: float) -> void:
	var m := run.sim
	for t in 2:
		var mid := c + (-165.0 if t == 0 else 165.0); var w := 44.0 * m.n + 8.0; Kit.panel(self, Rect2(mid - w * 0.5, y + 80.0, w, 44.0), Color(Kit.INK, 0.92), 0.15)
		for i in m.n:
			var p := m.players[t * m.n + i]; var has: bool = p.id in m.lit[t]; var r := Rect2(mid + (i - m.n * 0.5) * 44.0 + 3.0, y + 83.0, 38.0, 38.0)
			SlantButton.portrait(self, r, p.data.id, t == 1, 1.0 if has else 0.38)
			if has: Kit.frame(self, r.grow(1.0 + 2.0 * put[t]), Kit.GOLD, 3.0)

func follow(d: BbDrill) -> void: drill = d; d.judged.connect(func(good: bool, why: String) -> void: pops.clear(); pop(Tx.s("tr_w." + why), Tx.s("gap").join([d.told] if good else [Tx.s("tr_h." + why)] + ([d.told] if d.told != "" else [])), Kit.TEAL if good else Kit.RED, false, 1.3 if good else 2.2))
## The board of an exercise: its name, which try, how many good ones, the stars, and a mark for each.
func _task(c: float, y: float) -> void:
	var n: int = drill.k.tries; var got := BbDrill.stars(drill.k.id, drill.score)
	Kit.panel(self, Rect2(c - 268, y, 206, 50), Color(Kit.INK, 0.95), 0.25); Kit.panel(self, Rect2(c - 268, y, 22, 50), Kit.ORANGE, 0.25); Kit.text(self, Tx.s("tr." + drill.k.id), Vector2(c - 154, y + 25), 22, Kit.MIST, null, 1, 0, Kit.INK, 168.0)
	Kit.panel(self, Rect2(c - 62, y - 4, 124, 58), Kit.MIST, 0.25); Kit.text(self, str(drill.marks.size()) if drill.endless else "%d/%d" % [mini(drill.marks.size() + int(drill.wait == 0), n), n], Vector2(c, y + (16 if drill.endless else 25)), 32, Kit.INK, Kit.num)
	Kit.panel(self, Rect2(c + 62, y, 206, 50), Color(Kit.INK, 0.95), 0.25); Kit.text(self, str(drill.score), Vector2(c + 112, y + 26), 38, Color.WHITE, Kit.num); Kit.text(self, "★".repeat(got) + "☆".repeat(3 - got) if not drill.endless else "%d%%" % roundi(100.0 * drill.score / maxi(drill.marks.size(), 1)), Vector2(c + 196, y + 25), 24, Kit.GOLD)
	if drill.endless: Kit.text(self, Tx.s("tr.tries"), Vector2(c, y + 41), 16, Kit.INK, null, 1, 0, Kit.INK, 102.0)
	var from := maxi(drill.marks.size() - n, 0)          # the last ones
	Kit.panel(self, Rect2(c + 58, y + 54, n * 25.0 + 12.0, 24), Color(Kit.INK, 0.88), 0.25)
	for i in n: Ink.disc(self, Vector2(c + 76 + i * 25.0, y + 66), 8.0, Color(Kit.GREY, 0.65) if i >= drill.marks.size() else (Kit.TEAL if drill.marks[from + i] else Kit.RED))
## How long those who attack may still take: a dial in their colour at their end of the board. A bare number beside the name of the opponents was read as points (CR-163).
const DIAL := 27.0
const LATE := 4.0                            # s: from here on it is red
var dial := {}                               # what was drawn: {at, side, hot, part}
var dial_side := -1
var dial_t := 0.0                            # s since it went over to the other end
static func dial_at(wide: float, y: float, team: int) -> Vector2: return Vector2(wide * 0.5 + (-304.0 if team == 0 else 304.0), y + 25.0)
func _dial(m: MatchSim, y: float) -> void:
	var sc := m.shot_clock; var hot := sc <= LATE; var part := clampf(sc / maxf(m.shot_len, 0.1), 0.0, 1.0)
	if m.offense != dial_side: dial_side = m.offense; dial_t = 0.0
	var at := dial_at(size.x, y, dial_side); var r := DIAL * (1.0 + 0.22 * exp(-dial_t * 9.0) * (1.0 - calm())); dial = {"at": at, "side": dial_side, "hot": hot, "part": part}
	Ink.disc(self, at, r, Kit.RED if hot else Color(Kit.INK, 0.95)); Ink.ring(self, at, r - 4.0, 4.5, Color(1, 1, 1, 0.18))
	if part > 0.0: Ink.ring(self, at, r - 4.0, 4.5, Color.WHITE if hot else Kit.TEAM[dial_side], -PI * 0.5, -PI * 0.5 + TAU * part)
	Kit.text(self, str(ceili(sc)), at + Vector2(0, 1), 30 if hot else 26, Color.WHITE, Kit.num)

## A shooting contest: what is left of the time, my points, the points to beat, and what became of every ball (CR-066).
func _contest(m: MatchSim, c: float, y: float) -> void:
	var s := m.contest; var left := s.seconds(); var rush := s.stage == Shootout.GO and left <= 10.0; var beat := pow(fposmod(left, 1.0), 2.0) if rush and calm() == 0.0 else 0.0; var need := field.best() if field else 0
	Kit.panel(self, Rect2(c - 242, y, 170, 50), Color(Kit.INK, 0.95), 0.25); Kit.panel(self, Rect2(c - 242, y, 20, 50), Kit.TEAL, 0.25); Kit.text(self, str(s.pts), Vector2(c - 150, y + 26), int(38 + 14 * bump[0]), Kit.GOLD if bump[0] > 0.0 else Color.WHITE, Kit.num)
	Kit.panel(self, Rect2(c + 72, y, 170, 50), Color(Kit.INK, 0.95), 0.25); Kit.text(self, Tx.s("shoot.beat", [need]) if field and field.done() else "…", Vector2(c + 157, y + 26), 22, Kit.GOLD if s.pts < need else Kit.TEAL, null, 1, 0, Kit.INK, 140.0)
	var k := Rect2(c - 62, y - 4, 124, 58).grow(5.0 * beat); Kit.panel(self, k, Kit.RED if rush else Kit.MIST, 0.25); Kit.text(self, clock_text(left), k.get_center(), 36, Color.WHITE if rush else Kit.INK, Kit.num)
	Kit.panel(self, Rect2(c - 296, y + 58, 592, 32), Color(Kit.INK, 0.72), 0.18); ShootScreens.pips(self, s.got, Vector2(c, y + 74), 8.0, s.now[0] if m.owner == 0 else -1)
	if s.stage == Shootout.READY and not run.before.is_empty():
		var t := Shootout.WAIT - s.t; var w := minf(Kit.width(Tx.s("shoot.tip"), 21) + 60.0, Kit.safe(self).size.x); var q := Rect2(c - w / 2, y + 102, w, 44); Kit.panel(self, q, Color(Kit.INK, 0.88), 0.18); Kit.text(self, Tx.s("shoot.tip"), q.get_center(), 21, Kit.MIST, null, 1, 0, Kit.INK, w - 40.0)
		var f := fposmod(t / 60.0, 1.0)
		if s.hold and t <= 60: Kit.text(self, Tx.s("shoot.wait"), Vector2(c, size.y * 0.44), 40, Kit.GOLD, null, 1, 10)          # a slow machine: the others have not finished
		else: Kit.text(self, str(ceili(t / 60.0)), Vector2(c, size.y * 0.44), int(110 + 60 * f), Kit.GOLD, Kit.num, 1, 14)
	elif s.stage == Shootout.GO and s.t < 40: Kit.text(self, Tx.s("shoot.go"), Vector2(c, size.y * 0.42), 84, Color(Kit.GOLD, clampf((40 - s.t) / 12.0, 0.0, 1.0)), null, 1, 14, Color(Kit.INK, clampf((40 - s.t) / 12.0, 0.0, 1.0)))
	elif s.stage == Shootout.OVER: Kit.text(self, Tx.s("shoot.pts", [s.pts]), Vector2(c, size.y * 0.42), 96, Kit.GOLD if s.pts >= need else Kit.MIST, null, 1, 14)
	var r := s.rack(m.players[0])
	if s.stage == Shootout.GO and r >= 0 and m.owner != 0 and m.players[0].pos.distance_to(Shootout.SPOTS[r]) > Shootout.NEAR:          # where the next balls are
		var at := view.cam.unproject_position(Court.up(Shootout.RACKS[r], 1.55)) + Vector2(0, -8.0 * _pulse(1.6)); at = at.clamp(Vector2(40, 40), size - Vector2(40, 60)); Ink.tri(self, at + Vector2(-17, -22), at + Vector2(17, -22), at + Vector2(0, 4), Kit.INK); Ink.tri(self, at + Vector2(-12, -19), at + Vector2(12, -19), at + Vector2(0, 0), Kit.GOLD)

## The clock of the match is about to run out (CR-029 B2).
static func last_ten(m: MatchSim) -> bool: return m.phase == MatchSim.Phase.LIVE and not m.practice and not m.overtime and m.clock <= 10.0 and m.clock > 0.0
## 1 when the player wants no flashing: effects off, or no camera shake.
func calm() -> float: return 1.0 if view == null or not view.fx.on or view.shake_scale <= 0.0 else 0.0
func _pulse(hz: float) -> float: return 1.0 if calm() > 0.0 else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * hz)

## Where the mark of a player floats: a hand over the head as it is drawn, also when he crouches, leans or jumps, without the nodding of a runner (CR-043).
var over: Array[Vector3] = []
func _over(i: int, ch: Vector3, dt: float) -> Vector3:
	var h: float = view.chars[i].height; var at := Vector3(0, h + 0.12, 0); var an: Animator = view.anims[i]
	if an.gp.size() > 4: at = (an.seen(4) - ch + Vector3(0, 0.30, 0)).limit_length(h + 0.45)
	while over.size() <= i: over.append(at)
	if over[i].distance_to(at) > 1.0: over[i] = at
	over[i] = over[i].lerp(at, 1.0 - exp(-dt * 14.0)); return over[i]
## The team-mate a pass would go to at this moment, -1 when I do not have the ball or cannot pass (CR-053).
func aim() -> int:
	if run.human < 0 or run.sim.owner != run.human: return -1
	var p := run.sim.players[run.human]; return -1 if p.act == PlayerSim.Act.PASS or p.air else Moves.pass_aim(run.sim, p, p.intent.move)[0]
var aimed := PackedFloat32Array()             # how clearly each one is marked, 0 to 1
var away := AwayTags.new()                    # team-mates outside the picture
var touch: TouchControls                      # set by Main: the tags keep clear of the buttons
func free_zone() -> Rect2: return Kit.safe(self).grow_individual(0, -78, 0, 0)      # below the score
func taken() -> Array: return touch.taken() if touch != null and touch.visible else []
## Whose ball it is: a mark in the colour of the side over the head of the man who has it (CR-076). Not over your own man, nor where the arrow of a pass stands.
func ball_over() -> int: var o := run.sim.owner; return -1 if o < 0 or o == run.human or (o < aimed.size() and aimed[o] > 0.02) else o
## The mark itself: a diamond in place of the small mark. It was a drawn ball, and beside the real one it looked like a second (CR-179). top: just over the hair.
static func ball_mark(top: Vector2, grow := 0.0) -> PackedVector2Array: var c := top + Vector2(0, -13); return PackedVector2Array([c + Vector2(0, -12 - grow), c + Vector2(10 + grow, 0), c + Vector2(0, 12 + grow), c + Vector2(-10 - grow, 0)])
func _has_ball(top: Vector2, col: Color) -> void: Ink.plate(self, ball_mark(top, 2.5), Kit.INK); Ink.plate(self, ball_mark(top), col); Ink.plate(self, ball_mark(top, -6.5), Color.WHITE)
func _star(top: Vector2, col: Color) -> void: Glyph.star(self, top + Vector2(0, -9), 12.5, Kit.INK); Glyph.star(self, top + Vector2(0, -9), 9.0, col)
func _markers() -> void:
	var m := run.sim; var cam := view.cam
	if view.orbit >= 0.0 or view.focus >= 0 or cam.global_position.length() < 0.5: return          # no marks of the court float over a face
	var to := aim(); aimed.resize(m.players.size())
	for i in m.players.size():
		var p := m.players[i]; var ch := view.chars[i].position; aimed[i] = move_toward(aimed[i], float(i == to), get_process_delta_time() * 9.0)
		var foot := cam.unproject_position(ch + Vector3(0, 0.02, 0)); var me := i == run.human; var top := cam.unproject_position(ch + _over(i, ch, get_process_delta_time()))
		var col := Kit.TEAM[p.team]; var k := (foot.y - cam.unproject_position(ch + Vector3(0, view.chars[i].height + 0.12, 0)).y) / 200.0
		if me:
			var a := cam.unproject_position(ch + Vector3(0.46, 0.02, 0)).x - foot.x; draw_set_transform(foot, 0, Vector2(1, 0.36)); Ink.ring(self, Vector2.ZERO, a, 7.0, Color(Kit.INK, 0.6)); Ink.ring(self, Vector2.ZERO, a, 4.0, Kit.GOLD)
			var st := p.stamina / 100.0; Ink.ring(self, Vector2.ZERO, a * 1.22, 5.0, Kit.TEAL if st > 0.3 else Kit.RED, PI * 0.15, PI * 0.15 + PI * 0.7 * st); draw_set_transform(Vector2.ZERO)
			Ink.tri(self, top + Vector2(-11, -13), top + Vector2(11, -13), top + Vector2(0, 2), Kit.GOLD)
			_meter(p, ch, k)
		elif p.team == 0 or run.human < 0:
			if aimed[i] > 0.02:                                 # he gets the ball: an arrow in the colour of the pass button and a ring he stands in
				var w := aimed[i]; var s := 0.7 + 0.3 * w; var a_ := cam.unproject_position(ch + Vector3(0.42, 0.02, 0)).x - foot.x; var tip := top + Vector2(0, 1)
				draw_set_transform(foot, 0, Vector2(1, 0.36)); Ink.ring(self, Vector2.ZERO, a_, 6.0, Color(Kit.INK, 0.5 * w)); Ink.ring(self, Vector2.ZERO, a_, 3.5, Color(Kit.TEAL, w)); draw_set_transform(Vector2.ZERO)
				Ink.tri(self, tip + Vector2(-13, -19) * s, tip + Vector2(13, -19) * s, tip + Vector2(0, 1), Color(Kit.INK, w)); Ink.tri(self, tip + Vector2(-9.5, -16.5) * s, tip + Vector2(9.5, -16.5) * s, tip + Vector2(0, -3), Color(Kit.TEAL.lightened(0.25), w))
			elif i != ball_over() and Hype.dark(m, p): _star(top, Kit.GOLD)
			elif i != ball_over(): Ink.disc(self, top + Vector2(0, -5), 4.5, Kit.INK); Ink.disc(self, top + Vector2(0, -5), 3.2, col)
			if p.calling > 0 and m.offense == p.team: Kit.text(self, "!", top + Vector2(0, -20), 24, Kit.GOLD, null, 1, 5)
		elif i != ball_over() and Hype.last(m, p): _star(top, Kit.RED)          # the one to stop: with him they are complete
		elif i != ball_over(): Ink.tri(self, top + Vector2(-6, -9), top + Vector2(6, -9), top + Vector2(0, -1), Kit.INK); Ink.tri(self, top + Vector2(-4, -8), top + Vector2(4, -8), top + Vector2(0, -3), col)
		if i == ball_over(): _has_ball(top, col)
	away.step(run, view, get_viewport_rect(), free_zone(), taken(), get_process_delta_time()); away.draw(self, m, aimed)
	if run.human >= 0:                                    # own player outside the picture
		var f := cam.unproject_position(view.chars[run.human].position + Vector3(0, 1, 0)); var v := get_viewport_rect().grow(-30)
		if not v.has_point(f): var q := f.clamp(v.position, v.end); Ink.disc(self, q, 15, Kit.INK); Ink.disc(self, q, 11, Kit.GOLD)
	_ball_way(cam); said.clear(); for t in tags: _plate(t, cam)
	if not timing.is_empty() and show_timing: _shot_word(cam)
## How the shot was let go, and what else was against it: on a plate beside him, where no finger lies (CR-120), and it stays clear of them while the camera goes to the ring (CR-156).
func _shot_word(cam: Camera3D) -> void:
	var ch: Node3D = view.chars[run.human]; var foot := cam.unproject_position(ch.position); var tall := foot.y - cam.unproject_position(ch.position + Vector3(0, ch.height, 0)).y; var tc: int = timing.tc; var why := PackedStringArray()
	var s: String = [Tx.s("shot.perfect"), Tx.s("shot.good"), Tx.s("shot.early") if timing.ms < 0 else Tx.s("shot.late")][tc]; var c: Color = [Kit.GOLD, Kit.TEAL, Color("ff8a78")][tc]
	if tc == 1 and absf(timing.ms) > 2: why.append(Tx.s("shot.bit_early") if timing.ms < 0 else Tx.s("shot.bit_late"))
	if timing.c > 0.3 or timing.far or timing.weak: why.append(Tx.s("shot.contest") if timing.c > 0.3 else (Tx.s("shot.weak") if timing.weak else Tx.s("shot.far")))
	var f := int((27 if tc == 0 else 23) * big_text); var g := int(17 * big_text); var more := Tx.s("gap").join(why); var h := (40.0 if more == "" else 62.0) * big_text; var w := maxf(Kit.width(s, f), Kit.width(more, g, Kit.body)) + 42.0; var near := 26.0 + tall * 0.22; var o := foot - Vector2(0, tall * 0.78)
	var at := _word_at(o, near, Vector2(w, h), foot.y - tall)
	var a := minf(1.0, (1.1 - timing.t) * 4.0); var k := minf(1.0, 0.3 + timing.t * 10.0); var r := Rect2(at, Vector2(w, h))
	for i in said.size(): for q in said: if r.intersects(q): r.position.y = q.position.y - h - 4.0
	said.append(r); var b := Rect2(r.position.x, r.get_center().y - h * 0.5 * k, w, h * k); Kit.panel(self, b, Color(Kit.INK, 0.86 * a), 0.2); Kit.panel(self, Rect2(b.position, Vector2(11, b.size.y)), Color(c, a), 0.2)
	if k < 0.8: return
	Kit.text(self, s, Vector2(r.position.x + 24.0, r.position.y + (h * 0.5 if more == "" else 20.0 * big_text)), f, Color(c if tc != 1 else Kit.MIST, a), null, 0); if more != "": Kit.text(self, more, Vector2(r.position.x + 24.0, r.position.y + 45.0 * big_text), g, Color(Kit.MIST, 0.85 * a), Kit.body, 0)
## Where that plate stands: on his right, on his left or over his head, wherever there is room now. It begins where there will still be room when the picture has moved on, and it slides from one place to the next.
const PAN := 150.0                           # so far the picture goes sideways while the word is read
const NEAR := 24.0                           # a button nearer than this will soon be over it
func _word_at(o: Vector2, near: float, sz: Vector2, head: float) -> Vector2:
	var up := 26.0 * float(timing.t); var spot := func(k: int) -> Vector2: return _in(Vector2(o.x + near, 0), sz.x, 0.0) * Vector2(1, 0) + Vector2(0, o.y - sz.y * 0.5 - up) if k == 1 else (_in(Vector2(o.x - near - sz.x, 0), sz.x, 0.0) * Vector2(1, 0) + Vector2(0, o.y - sz.y * 0.5 - up) if k == -1 else _in(Vector2(o.x - sz.x * 0.5, 0), sz.x, 0.0) * Vector2(1, 0) + Vector2(0, head - sz.y - 34.0))
	var free := func(k: int, more: float) -> bool: return _room(Rect2(spot.call(k), sz).grow_individual(more, 0.0, more, 0.0))
	if not timing.has("side"):
		timing.side = 1
		for more: float in [0.0, PAN]: for k: int in [0, -1, 1]: if free.call(k, more): timing.side = k          # the last one that fits is the best one
	elif not free.call(timing.side, NEAR):          # a button comes close: go while there is time to slide, but only to a place that is better
		var least := 0.0 if not free.call(timing.side, 0.0) else NEAR + 16.0; var to: int = timing.side
		for more: float in [least, 60.0]: for k: int in [0, -1, 1]: if k != timing.side and free.call(k, more): to = k
		timing.side = to
	var gone: float = timing.t - timing.get("was", timing.t); timing.was = timing.t; var want: Vector2 = spot.call(timing.side) - o
	timing.off = want if not timing.has("off") else (timing.off as Vector2).lerp(want, 1.0 - exp(-14.0 * gone)); return o + (timing.off as Vector2)
## Is there room for this: inside the picture and under no finger?
func _room(r: Rect2) -> bool: return Kit.safe(self).encloses(r) and taken().all(func(q: Array) -> bool: return (q[0] as Vector2).clamp(r.position, r.end).distance_to(q[0]) >= q[1])
## Which side of him has room for something that begins `near` beside him: 1 right, -1 left. Right, when it makes no difference.
func _beside(o: Vector2, near: float, sz: Vector2) -> float: return -1.0 if not _room(Rect2(o + Vector2(near, -sz.y * 0.5), sz)) and _room(Rect2(o + Vector2(-near - sz.x, -sz.y * 0.5), sz)) else 1.0
## Keeps a text of width w inside the safe area. k: how much of it lies left of the point.
## A word over somebody's head, on a plate of its own: the crowd behind is as light as the letters (CR-104).
var said: Array[Rect2] = []                 # where these plates lie, so that none covers another
## Where the ball is in the picture and where it will be: [centre, radius] now and up to 0.3 s ahead. The names of a block, a board and a bank come up over a head, just where the ball is then (CR-149).
var ball_way: Array = []
var ball_was := Vector3.INF
func _ball_way(cam: Camera3D) -> void:
	var b := view.ball.global_position; var dt := maxf(get_process_delta_time(), 0.001); var v := (b - ball_was) / dt if ball_was != Vector3.INF and ball_was.distance_to(b) < 1.0 else Vector3.ZERO; ball_was = b; ball_way.clear()
	for i in 4:
		var q := b + v * 0.1 * i; q.y = maxf(q.y - (5.0 * pow(0.1 * i, 2.0) if v.y != 0.0 else 0.0), Court.R)
		if cam.is_position_behind(q): return
		var c := cam.unproject_position(q); ball_way.append([c, cam.unproject_position(q + cam.global_basis.x * Court.R).distance_to(c) + 4.0])
## How much of the way of the ball this rectangle leaves free: 0 it lies on the ball now, 4 it is never in the way.
func _off_ball(r: Rect2) -> int:
	for i in ball_way.size(): if (ball_way[i][0] as Vector2).clamp(r.position, r.end).distance_to(ball_way[i][0]) < ball_way[i][1]: return i
	return 4
## Over his head, or beside him if the ball comes there: 0 over, 1 right, -1 left. It slides, and it does not come back.
func _aside(t: Dictionary, over: Vector2, ch: Node3D, cam: Camera3D, sz: Vector2) -> Vector2:
	var o := cam.unproject_position(ch.position + Vector3(0, ch.height * 0.62, 0)); var near := 26.0 + (cam.unproject_position(ch.position) - over).length() * 0.16 + sz.x * 0.5
	var at := func(k: int) -> Vector2: return over if k == 0 else _in(o + Vector2(near * k, 0), sz.x, 0.5)
	var free := func(k: int) -> int: return _off_ball(Rect2(at.call(k) - sz * 0.5, sz))
	var k: int = t.get("side", 0)
	if t.t > 0.7 and free.call(k) < 4: t.d = minf(t.d, t.t + 0.2)          # it has been read: it goes instead of moving
	elif free.call(k) < (4 if t.t < 0.12 else 3) and t.get("moves", 0) < 2:
		var best: int = free.call(k); var to := k; var away_ := -1 if not ball_way.is_empty() and ball_way[0][0].x > o.x else 1
		for q: int in [away_, -away_]:
			var f: int = free.call(q)
			if q != k and f > best and _room(Rect2(at.call(q) - sz * 0.5, sz)): best = f; to = q
		if to != k: t["from"] = t.get("shown", over) - at.call(to) if t.has("shown") else Vector2.ZERO; t["side"] = to; t["moves"] = t.get("moves", 0) + 1; k = to
		elif t.t > 0.4 and free.call(k) == 0: t.d = minf(t.d, t.t + 0.12)          # the ball is behind it and there is room on neither side: it goes at once
	var left: Vector2 = t.get("from", Vector2.ZERO); var dt := get_process_delta_time(); t["from"] = left.move_toward(Vector2.ZERO, clampf(left.length() * (1.0 - exp(-dt * 16.0)), 60.0 * dt, 1700.0 * dt)); t["shown"] = at.call(k) + t["from"]; return t["shown"]
func _plate(t: Dictionary, cam: Camera3D) -> void:
	var ch: Node3D = view.chars[t.id]; var art: bool = t.has("art"); var f := int((25 if art else 19) * big_text); var h := (44.0 if art else 32.0) * big_text; var w := Kit.width(t.text, f) + 34.0 + (h if art else 0.0); var a := minf(1.0, (t.d - t.t) * 5.0); var k := minf(1.0, t.t * 10.0)
	var at := _in(cam.unproject_position(ch.position + Vector3(0, ch.height + 0.36 + minf(t.t, 0.5) * 0.24, 0)), w, 0.5); if t.get("low", false): at = _in(cam.unproject_position(ch.position) + Vector2(0, h * 0.9), w, 0.5); t["shown"] = at
	else: at = _aside(t, at, ch, cam, Vector2(w, h))
	var r := Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h)); var c: Color = t.col
	var low := r.position.y
	for i in said.size(): for q in said: if r.intersects(q): r.position.y = q.position.y - h - 4.0
	t["up"] = maxf(low - r.position.y, t.get("up", 0.0) * exp(-get_process_delta_time() * 14.0)); r.position.y = low - t.up          # the one below is gone: it sinks, it does not drop
	said.append(r); r = Rect2(r.position.x, r.get_center().y - h * 0.5 * k, w, h * k)
	Kit.panel(self, r, Color(Kit.INK, 0.86 * a), 0.25); Kit.panel(self, Rect2(r.position, Vector2(12, r.size.y)), Color(c, a), 0.25)
	if art:
		var ink := Color(Kit.INK if c == Kit.GOLD else Kit.MIST, a); Kit.panel(self, r, Color(c, 0.95 * a), 0.25); ArtGlyph.draw(self, t.art, r.position + Vector2(h * 0.62, r.size.y * 0.5), h * 0.36 * k, ink, c)
		if k > 0.6: Kit.text(self, t.text, r.get_center() + Vector2(h * 0.46, 0), f, ink, null, 1, 0)
	elif k > 0.6: Kit.text(self, t.text, r.get_center() + Vector2(5, 0), f, Color(Kit.MIST.lerp(c, 0.25) if c != Kit.RED else Kit.MIST, a), null, 1, 0)
func _in(at: Vector2, w: float, k: float) -> Vector2:
	var s := Kit.safe(self); return Vector2(clampf(at.x, s.position.x + w * k, maxf(s.position.x + w * k, s.end.x - w * (1.0 - k))), at.y)

## The bar of a shot, on the side of him where there is room; it stays there until he has let go.
var meter_side := 1.0; var meter_tick := -99; var meter_box := Rect2()
func _meter(p: PlayerSim, ch: Vector3, k: float) -> void:
	if not show_timing or p.act != PlayerSim.Act.SHOT or p.info.has("rel"): return
	var o := view.cam.unproject_position(ch + Vector3(0, 1.1, 0)); var r := 46.0 * maxf(k, 0.8); var out := 62.0 * k + 30.0; var id := float(Moves.ideal(p)); var tot := id + 11.0; var a0 := PI * 0.42; var a1 := -PI * 0.42; var f := func(t: float) -> float: return lerpf(a0, a1, clampf(t / tot, 0.0, 1.0))
	var near := out - r * 0.76 - 6.0; var sz := Vector2(r * 0.76 + 16.0, r * 1.94 + 12.0); if absi(run.sim.tick - meter_tick) > 12: meter_side = _beside(o, near, sz)
	meter_tick = run.sim.tick; var q := meter_side; var c := o + Vector2(q * (out - r), 0); meter_box = Rect2(o + Vector2(near if q > 0.0 else -near - sz.x, -sz.y * 0.5), sz)
	var arc := func(w: float, col: Color, from: float, to: float) -> void: Ink.ring(self, c, r, w, col, from if q > 0.0 else PI - to, to if q > 0.0 else PI - from)
	arc.call(11.0, Color(Kit.INK, 0.75), a1, a0); arc.call(7.0, Color(Kit.TEAL, 0.9), f.call(id + 4.0), f.call(id - 4.0)); arc.call(11.0, Kit.GOLD, f.call(id + 1.5), f.call(id - 1.5))
	arc.call(7.0, Color(Kit.MIST, 0.38), f.call(float(Moves.JUMP_T)), f.call(0.0))          # let go in here and it is a fake (CR-068)
	var t := 0.0 if p.info.get("wait", false) else p.t + run.alpha(); var a: float = f.call(t); var u := Vector2(cos(a) * q, sin(a)); draw_line(c + u * (r - 10), c + u * (r + 10), Color.WHITE, 4.0, true)

## Close-up of a basket: a slanted frame that shoots in from the left; the net, then the one who scored. Whose basket it is shows from its first picture (CR-138): ours on blue, in a colour by kind of basket that is never red; theirs on red.
static func card_cols(kind: String, man: bool, foe: bool) -> Array:          # [the ground, the speed lines]
	if foe: return [Color("8a2f35") if man else Color("5a1a26"), Color("ff8d78")]          # a grey man has to stand out from it
	var col: Color = {"swish": Kit.TEAL, "three": Kit.GOLD, "rim": Kit.ORANGE, "layup": Color("6c7bd9"), "dunk": Kit.GOLD}[kind]; return [Color("1f4f78") if man else Color("1a2350").lerp(col, 0.10), col]
var close_pts := 2
## How high the card is. On a screen that is not wide it would reach the board, so the width counts there.
static func close_h(z: Vector2) -> float: return minf(z.y * 0.40, z.x * 0.20)
func _close() -> void:
	var t := view.close_t; if t >= view.CLOSE_LEN or view.orbit >= 0.0 or view.close_k == "warm": return
	var k := clampf(t / 0.10, 0.0, 1.0) * clampf((view.CLOSE_LEN - t) / 0.14, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0); var s := Kit.safe(self); var h := close_h(size); var w := h * 1.12; var sl := h * 0.16
	var o := Vector2(s.position.x + 10 - (1.0 - k) * (w + 90.0), s.position.y + 62); var cols := card_cols(view.close_k, view.close_man(), view.close_who >= 0 and run.sim.players[view.close_who].team != 0); var col: Color = cols[1]
	var f := func(g: float) -> PackedVector2Array: return PackedVector2Array([o + Vector2(sl - g, -g), o + Vector2(w + g * 1.2, -g), o + Vector2(w - sl + g, h + g), o + Vector2(-g * 1.2, h + g)])
	Ink.plate(self, f.call(9.0), Kit.INK); Ink.plate(self, f.call(5.0), Color.WHITE); Ink.plate(self, f.call(0.0), cols[0])
	var c := o + Vector2(w * 0.5, h * 0.40)
	for i in 18:                                           # speed lines behind the net, cut off at the frame
		var a := TAU * i / 18.0 + t * 0.25; var d := Vector2(cos(a), sin(a)); var far := minf((h * 0.60 if d.y > 0.0 else h * 0.40) / maxf(absf(d.y), 0.001), (w * 0.5 - sl) / maxf(absf(d.x), 0.001)) * 0.98; var n := d.orthogonal() * h * 0.028
		Ink.tri(self, c + d * h * 0.24, c + d * far + n, c + d * far - n, Color(col, 0.42))
	var tw := h * 0.98 * 560.0 / 500.0; var x0 := (w - tw) * 0.5; var pts: PackedVector2Array = f.call(0.0); var uv := PackedVector2Array()
	for q in pts: uv.append((q - o - Vector2(x0, 0)) / Vector2(tw, h))
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, view.close.get_texture())
	var cut_ := t - (0.0 if view.close_k == "dunk" or view.close_who < 0 else view.CLOSE_NET); var since := cut_ if cut_ >= 0.0 else t
	if since < 0.12: Ink.plate(self, f.call(0.0), Color(1, 1, 1, 0.55 * (1.0 - since / 0.12)))
	if view.close_man():                                   # whose it is and what it was worth
		var side: Color = Kit.TEAM[run.sim.players[view.close_who].team]; var b := Rect2(o + Vector2(w - sl - h * 0.34, h * 0.76), Vector2(h * 0.40, h * 0.20)); Kit.panel(self, b.grow(4.0), Kit.INK, 0.25); Kit.panel(self, b, side, 0.25); Kit.text(self, Tx.s("plus", [close_pts]), b.get_center(), int(h * 0.16), Color.WHITE, null, 1, 8, Kit.INK)

## Signature move: a band across the picture with the name, while the camera holds on the face.
var cut := {}
func _cut() -> void:
	if cut.is_empty(): return
	var t: float = cut.t; var k := 1.0 - pow(1.0 - clampf(t / 0.12, 0.0, 1.0), 3.0); var out := clampf((cut.d - t) / 0.16, 0.0, 1.0); var y := size.y * 0.735; var h := size.y * 0.20 * minf(k, out); var tilt := size.y * 0.035
	if h < 2.0: return
	Ink.plate(self, PackedVector2Array([Vector2(0, y - h * 0.5 + tilt), Vector2(size.x, y - h * 0.5 - tilt), Vector2(size.x, y + h * 0.5 - tilt), Vector2(0, y + h * 0.5 + tilt)]), Color(Kit.INK, 0.90))
	for q: float in [-1.0, 1.0]: draw_line(Vector2(0, y + q * h * 0.5 + tilt), Vector2(size.x, y + q * h * 0.5 - tilt), cut.col, 7.0, true)
	for i in 14: var x := fposmod(i * 173.0 + t * 2600.0, size.x + 300.0) - 150.0; var yy := y + (fposmod(i * 0.377, 1.0) - 0.5) * h * 0.86; draw_line(Vector2(x, yy), Vector2(x + 130.0, yy - tilt * 0.2), Color(cut.col, 0.35), 3.0)
	var x := size.x * 0.5 + (1.0 - k) * 500.0 - t * 26.0; Kit.text(self, cut.text, Vector2(x, y - h * 0.10), int(minf(66.0, h * 0.48)), Color.WHITE, null, 1, 10, Kit.INK, size.x * 0.8); Kit.text(self, cut.sub, Vector2(x, y + h * 0.29), int(minf(24.0, h * 0.18)), cut.col, null, 1, 6, Kit.INK, size.x * 0.8)
## Energy for keyboard and gamepad, where the round button of the touch controls is not on the screen.
var ult_key := ""
func _energy() -> void:
	if ult_key == "" or run.human < 0 or training and run.sim.players[run.human].energy <= 0.0: return
	var p := run.sim.players[run.human]; var s := Kit.safe(self); var full := p.energy >= Ult.FULL; var on := p.ult > 0; var c := Vector2(s.end.x - 78, s.end.y - 78); var v: float = p.ult / float(Ult.TICKS[Ult.kind(p)]) if on else p.energy / Ult.FULL; var col: Color = Fx.ULT_COL[Ult.kind(p)]
	Ink.disc(self, c, 46, Color(Kit.INK, 0.85)); Ink.ring(self, c, 40, 8.0, col if full or on else Kit.GOLD, -PI / 2, -PI / 2 + TAU * v)
	if full: Ink.ring(self, c, 50 + 4.0 * sin(Time.get_ticks_msec() * 0.009), 3.0, Color(col, 0.8))
	Kit.text(self, Tx.s("touch.ult"), c - Vector2(0, 8), 20, Kit.MIST if full or on else Kit.GREY, null, 1, 0, Kit.INK, 70.0); Kit.text(self, ult_key, c + Vector2(0, 17), 17, Kit.GOLD, null, 1, 0, Kit.INK, 70.0)

## The skills beside the energy, for keys and pads: which one, how long it still rests, and the button when it can be used now. On a telephone the buttons themselves show it (TouchControls).
const KEYS := {"shoot": ["shoot", "X"], "pass": ["pass", "A"], "skill": ["skill", "B"]}
func _carried() -> void:
	if ult_key == "" or carry.is_empty() or run.human < 0: return
	row(self, Kit.safe(self).end - Vector2(180, 74), carry, arts, Arts.ALL, Arts.DEFENCE, run.sim.offense != run.sim.players[run.human].team, ["lane", "wall"], device)
## end: the middle of the last one; held: skills of the button one holds down to guard. Both sports.
static func row(c: Control, end: Vector2, carry_: Array, arts_: Dictionary, all: Dictionary, defence: Array, def: bool, held: Array, device_: String) -> void:
	for i in carry_.size():
		var a: String = carry_[i][0]; var b: String = all[a]; var now: bool = arts_.get(b, "") == a; var o := end - Vector2(84.0 * (carry_.size() - 1 - i), 0)
		ArtGlyph.badge(c, a, o, 34.0, carry_[i][1], float(now), 1.0 if defence.has(a) == def else 0.45)
		if now: var k: String = ("LT" if a in held else KEYS[b][1]) if device_ == "pad" else OS.get_keycode_string(PlayerInput.binds["guard" if a in held else KEYS[b][0]][0]); Kit.text(c, Tx.s("art." + a), o - Vector2(0, 58), 20, Kit.GOLD, null, 1, 5); Kit.text(c, k, o + Vector2(0, 45), 18, Kit.GOLD, null, 1, 5)
func _pops() -> void:
	var y := size.y * 0.235; var px := size.x * (0.765 if view == null or view.party == null else 0.90)          # beside the winners, not over an arm (CR-132)
	for p in pops:
		var a := clampf(p.t * 9.0, 0.0, 1.0) * clampf((p.d - p.t) * 5.0, 0.0, 1.0); var z: int = int((50 if p.big else 32) * big_text * (1.0 + 0.35 * maxf(0.0, 1.0 - p.t * 8.0)))
		# who did it and for which side has to be read in a glance, over any street: solid plates, the side's colour behind the word, the names on dark
		var word: String = p.text if p.n < 2 else p.text + " ×%d" % p.n; var w := Kit.width(word, z) + z * 1.5; var sz := int(22 * minf(big_text, 1.2)); var sw := Kit.width(p.sub, sz) + 44 if p.sub != "" else 0.0
		var h := z * (1.24 if p.big else 1.3); var slide := Vector2((1.0 - a) * 40, 0)
		if p.has("face"):
			var all := ClipPlate.loud_size(word, p.sub, z, sz, p.big); var m := _in(Vector2(px, y), all.x + 12, 0.5) + slide; p["box"] = ClipPlate.loud(self, Vector2(m.x - all.x * 0.5, m.y - h * 0.5), p.face, p.them, word, p.sub, p.col, z, sz, p.big, a); y += all.y + 13.0; continue
		var c := _in(Vector2(px, y), maxf(w, sw) + 12, 0.5) + slide
		Kit.panel(self, Rect2(c.x - w / 2 + 5, c.y - h / 2 + 5, w, h), Color(Kit.INK, 0.55 * a), 0.3)
		Kit.panel(self, Rect2(c.x - w / 2, c.y - h / 2, w, h), Color(p.col if p.big else Kit.INK, 0.96 * a if p.big else 0.88 * a), 0.3)
		if not p.big: Kit.panel(self, Rect2(c.x - w / 2, c.y + h / 2 - 5, w * 0.96, 5), Color(p.col, a), 0.3)
		Kit.text(self, word, c, z, Color(Color.WHITE, a), null, 1, 10 if p.big else 0, Color(Kit.INK, a))
		if p.sub != "":
			var r := Rect2(c.x - sw / 2, c.y + h / 2 + 3, sw, sz * 1.5); Kit.panel(self, r, Color(Kit.INK, 0.88 * a), 0.3); Kit.text(self, p.sub, r.get_center(), sz, Color(Kit.MIST, a))
		y += h + (sz * 1.5 if p.sub != "" else 0.0) + 16
