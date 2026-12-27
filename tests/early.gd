extends SceneTree
## A press while the pass is still in the air (CR-144). godot --headless --path game -s ../tests/early.gd   exit 1 on failure. SIMULATED fingers; no real phone.
## E1 held before the catch: he shoots, and sooner than with a press at the catch. E2 a tap before it is a shot too. E3 CALL pressed again never throws the ball away. E4 stolen on the way: the finger does not make him jump.
## E5 the skill is lit in the air and is the one he does. E6 nobody presses: tick by tick the same match.
const B := MatchSim.B
var n := 0
var bad := 0
func ok(c: bool, what: String, d := "") -> void:
	n += 1; bad += int(not c)
	if not c: print("FAIL ", what, "  ", d)
func _init() -> void: _go.call_deferred()
func man(id: String, arts := {}) -> Dictionary: var d: Dictionary = Roster.by_id(id).duplicate(true); d["arts"] = arts; return d
## Mika waits at `at`; Lok has the ball and throws it to her. steal: a man stands in the way.
func scene(at: Vector2, sd: int, arts := {}, steal := false) -> Array:
	var m := MatchSim.new(); var its := []; for i in 6: its.append(Intent.new())
	m.setup([man("mika", arts), man("lok"), man("chiu")], [man("rocco"), man("imani"), man("bao")], sd, {"first": 0, "shot_clock": false, "time": 900.0}); while m.phase != MatchSim.Phase.LIVE: m.step(its)
	var from := Vector2(-1.5, 7.4); var us := [at, from, Vector2(-5.5, 2.0)]; var them := [at * 0.45, Vector2(-1.2, 5.4), Vector2(-3.0, 1.2)]
	if steal: them[1] = from.lerp(at, 0.55)
	for i in 6:
		var p := m.players[i]; p.pos = us[i] if i < 3 else them[i - 3]; p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.air = false; p.y = 0.0; p.face = Court.yaw((from if i == 0 else Vector2.ZERO) - p.pos) if i < 3 else Court.yaw(from - p.pos)
	m.cleared = true; m.offense = 0; m.shot = {}; m.passing = {}; m.owner = -1; BallPlay.give(m, m.players[1]); m.ball.pos = BallPlay.hold_point(m.players[1]); m.hold_blend = 0; m.events.clear(); return [m, its]
## at_: ticks after the ball has left his hands (or, with "catch", after she has it) when the button goes down; held: for so long, -1 = until the game or she lets go near the top.
func play(at: Vector2, sd: int, b: String, at_: int, held: int, o := {}) -> Dictionary:
	var x := scene(at, sd, o.get("arts", {}), o.get("steal", false)); var m: MatchSim = x[0]; var its: Array = x[1]; var me := m.players[0]
	var pi := PlayerInput.new(); pi.device = o.get("dev", "touch"); pi.me = me; var clk := {"n": 0}; pi.clock = func() -> int: clk.n += 1; return clk.n * 16667
	var r := {"fly": -1, "catch": -1, "shot": -1, "fake": false, "gone": false, "jump": false, "art": "", "lit": "", "air": 0, "pass": false, "lost": false, "free": -1, "up": -1}; var down := -1
	for i in 240:
		its[1].pass_ball = i in [2, 3]; its[1].pass_to = 0; its[1].move = (at - m.players[1].pos).normalized() * 0.5
		if r.fly < 0 and m.coming(0): r.fly = i
		if m.coming(0): r.air += 1; if r.lit == "": r.lit = Arts.now(m, me).get("shoot", "")
		if down < 0 and (r.fly >= 0 and i >= r.fly + at_ if not o.has("catch") else r.catch >= 0 and i >= r.catch + at_): down = i
		var on: bool = down >= 0 and (i < down + held if held > 0 else not (me.act == PlayerSim.Act.SHOT and not me.info.get("wait", false) and me.t + 1 >= Moves.ideal(me)))
		if held < 0 and r.shot >= 0: on = false
		its[0] = Intent.new(); if b == "shoot": its[0].shoot = on
		elif b == "skill": its[0].skill = Intent.Skill.CROSS if on else 0
		pi.has_ball = m.owner == 0; pi.coming = m.coming(0); pi._keep(its[0]); pi._auto(its[0], pi._tick_us()); m.step(its)
		for e: Dictionary in m.events:
			if e.type == "CATCH" and e.who == 0 and r.catch < 0: r.catch = i
			if e.type == "SHOT" and e.who == 0: r.shot = i
			if e.type == "PUMP" and e.who == 0: r.fake = true
			if e.type == "ART" and e.who == 0: r.art = e.art
			if e.type == "PASS" and e.who == 0: r["pass"] = true
			if e.type in ["INTERCEPT", "DEFLECT"]: r.lost = true
		if r.catch >= 0 and r.free < 0 and (me.act != PlayerSim.Act.CATCH or me.info.get("wait", false)): r.free = i
		if r.up < 0 and me.act == PlayerSim.Act.SHOT and not me.info.get("wait", false): r.up = i
		m.events.clear(); if r.lost and me.act in [PlayerSim.Act.BLOCK, PlayerSim.Act.REBOUND]: r.jump = true
		if r.shot >= 0 and i > r.shot + 2 or m.phase != MatchSim.Phase.LIVE: break
	pi.free(); r["wait"] = r.shot - r.catch if r.shot >= 0 and r.catch >= 0 else -1; return r
const AT := [Vector2(6.95, 0.9), Vector2(3.9, 6.0), Vector2(-5.9, 3.6), Vector2(4.4, 2.6)]
func _mid(l: Array) -> int: l.sort(); return l[l.size() / 2] if l.size() else -1
func _go() -> void:
	await process_frame; var air := []; var early := []; var late := []; var tap := []
	for sd in 40:
		var at: Vector2 = AT[sd % 4] + Vector2.from_angle(sd * 2.4) * 0.25; var a := play(at, 300 + sd, "shoot", 2 + sd % 9, -1); air.append(a.air)
		ok(a.catch >= 0 and a.shot >= 0 and not a.fake, "E1 held in the air: he shoots", str(sd, " ", a)); ok(a.up - a.free <= 1, "E1 he starts as soon as the catch is over", str(sd, " ", a)); if a.wait >= 0: early.append(a.wait)
		var z := play(at, 300 + sd, "shoot", 15, -1, {"catch": true}); if z.wait >= 0: late.append(z.wait)          # a quarter of a second after the catch: a quick thumb
		var t := play(at, 300 + sd, "shoot", 2, 4); ok(t.shot >= 0 and not t.fake, "E2 a tap in the air is a shot", str(sd, " ", t)); if t.wait >= 0: tap.append(t.wait)
		var k := play(at, 300 + sd, "shoot", 2, 4, {"dev": "keys"}); ok(k.shot < 0, "E2 with keys letting go takes it back", str(sd, " ", k))
	ok(_mid(early) >= 0 and _mid(early) < _mid(late), "E1 sooner than a quick thumb after the catch", "%d against %d" % [_mid(early), _mid(late)])
	print("the ball is in the air for %d ticks (middle); from the catch to the shot: held early %d, tapped early %d, pressed a quarter of a second after the catch %d" % [_mid(air), _mid(early), _mid(tap), _mid(late)])
	var stolen := 0
	for sd in 40: var q := play(AT[sd % 4], 700 + sd, "shoot", 1, 200, {"steal": true}); if q.lost: stolen += 1; ok(not q.jump, "E4 the ball is lost: the finger that is still down does not jump", str(sd, " ", q))
	ok(stolen >= 10, "E4 enough of them are lost", str(stolen)); print("lost on the way: %d of 40" % stolen)
	for w: Array in [["corner", AT[0]], ["catch", AT[1]], ["glass", AT[3]]]:
		var lit := 0; var did := 0
		for sd in 20:
			var g := play(w[1], 500 + sd, "shoot", 6, -1, {"arts": {w[0]: 0}}); if g.lit == w[0]: lit += 1; did += int(g.art == w[0])
		ok(lit >= 15 and did == lit, "E5 %s is lit in the air, and it is what he does" % w[0], "%d lit, %d done" % [lit, did]); print("%-7s lit in the air %d of 20, done %d" % [w[0], lit, did])
	_thumbs(); _same(); print("early: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
## Real fingers on the real buttons: what they say, and what they do when the ball arrives in between.
func finger(t: TouchControls, b: String, down: bool, i := 1) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.pressed = down; e.position = t.spots()[b][0]; t._input(e)
func _thumbs() -> void:
	var t := TouchControls.new(); root.add_child(t); var pi := PlayerInput.new(); t.owner_input = pi; var it := Intent.new()
	t.mode = "mate"; ok(t.label("shoot") == "" and t.label("pass") == "call", "E3 a team-mate has it"); t.mode = "coming"; ok(t.label("shoot") == "shoot" and t.label("pass") == "call" and t.label("skill") == "skill", "E3 it is on its way", t.label("pass"))
	finger(t, "pass", true); it.clear(); t.fill(it, Vector2.ZERO, pi); ok(it.pass_ball, "E3 he calls again"); t.mode = "ball"; finger(t, "pass", false); it.clear(); t.fill(it, Vector2.ZERO, pi); ok(not it.pass_ball, "E3 a call that ends after the catch is no pass")
	t.mode = "coming"; finger(t, "shoot", true); it.clear(); t.fill(it, Vector2.ZERO, pi); ok(it.shoot, "E1 the button works in the air"); t.mode = "ball"; ok(t.held[1].ball, "E1 and is the same press after the catch"); finger(t, "shoot", false)
	t.mode = "coming"; finger(t, "skill", true); it.clear(); t.fill(it, Vector2.ZERO, pi); ok(not it.guard, "SKILL in the air is not GUARD"); finger(t, "skill", false); t.free(); pi.free()
## Without a press nothing is different, with and without the new flag.
func _same() -> void:
	for sd in 6:
		var h := []
		for w in 2:
			var x := scene(AT[sd % 4], 900 + sd); var m: MatchSim = x[0]; var its: Array = x[1]; var pi := PlayerInput.new(); pi.device = "touch"; pi.me = m.players[0]; pi.clock = func() -> int: return 0
			for i in 200:
				its[1].pass_ball = i in [2, 3]; its[1].pass_to = 0; its[0] = Intent.new(); if w: pi.has_ball = m.owner == 0; pi.coming = m.coming(0); pi._keep(its[0]); pi._auto(its[0], 0.0)
				m.step(its)
			h.append(hash([m.ball.pos, m.players.map(func(p: PlayerSim) -> Array: return [p.pos, p.act, p.t])])); pi.free()
		ok(h[0] == h[1], "E6 the same match", str(sd))
