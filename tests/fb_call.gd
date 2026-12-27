extends SceneTree
## CR-086: a man who calls for the ball looks like one from the match camera, whichever way he runs, and not like one who holds his head.
## godot --headless --path game -s ../tests/fb_call.gd [-- why]        about 10 s
##   K1 while he calls his raised hand is at least 0.22 of his height away from the middle of his head in the picture, in all eight directions
##   K2 it waves: up and down or from side to side by at least 0.10 of his height
##   K3 nobody calls while a shot of his team is on its way
##   K4 a man stays in the way: every call gets an answer. He who has the ball tries it, or he says no: once, however often it is pressed, not sooner than 0.4 s after the call, to who has called; and after a no he does not pass into that man in the same call (CR-153)
##   K5 the way is free: the ball comes and nobody says no
##   K6 nobody calls: nobody says no
var bad := 0
var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
## I (0) call from the side; he (1) has the ball. wall: how far in front of the ball a man stays between us, 0 for nobody.
func _ask(sd: int, wall: float, taps: Array) -> Dictionary:
	var L := Roster.LIST; var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {"human": 0, "time": 60.0}); var m := r.sim; var s := 1.0 if sd % 2 == 0 else -1.0
	var me := Vector2(1.0 + 0.1 * (sd % 7), 4.6 * s); var him := Vector2(-4.0, -1.5 * s); var far := [Vector2(-11, 5.5 * s), Vector2(11, -6), Vector2(12, 0), Vector2(11, 6)]; m.arrange([me, him, far[0], far[1], far[2], far[3]], him + (me - him).normalized() * 0.4, 0); m.began = m.tick - 400
	var o := {"no": 0, "first": -1, "came": -1, "into": 0, "look": 0.0}; var v := {}
	for i in 90:
		r._snap(); r.ai.think(m, r.intents, [0, 2, 3, 4, 5]); for k: int in [0, 2, 3, 4, 5]: (r.intents[k] as FbIntent).clear()
		(r.intents[0] as FbIntent).pass_ball = i in taps; var q: FbAI.Mind = r.ai.minds[1]
		if o.no > 0 and m.players[0].calling > 0 and q.plan.k == "pass" and q.plan.to == 0 and q.plan.sure < FbAttack.NO_WAY: o.into += 1
		m.step(r.intents)
		if wall > 0.0: var w := m.players[3]; var u := (me - m.ball.flat()).normalized(); w.pos = m.ball.flat() + u * wall; w.vel = m.players[1].vel; w.lock = m.tick + 5
		for e: Dictionary in m.events: if e.type == "NO_LANE": o.no += 1; if o.first < 0: o.first = i; v = {"id": e.id, "to": m.players[1].refuse_to}
		m.events.clear(); if o.came < 0 and (m.coming(m.players[0]) or m.owner == 0): o.came = i
	o["who"] = v; r.free(); return o
func _answer() -> void:
	var said := []; var many := []; var into := 0; var soon := 999; var right := 0; var free := 0; var wrong := 0; var quiet := 0; var heard := 0
	for sd in 20:
		var a := _ask(100 + sd, 1.3, [10]); said.append(a.no); into += a.into; heard += int(a.no > 0 or a.came >= 0); if a.first >= 0: soon = mini(soon, a.first - 10); right += int(a.who == {"id": 1, "to": 0})
		var b := _ask(100 + sd, 1.3, [10, 18, 26, 34, 42]); many.append(b.no); into += b.into
		var c := _ask(100 + sd, 0.0, [10]); free += int(c.came >= 0); wrong += c.no
		quiet += int(_ask(100 + sd, 1.3, []).no)
	print("     a man in the way: answered %d of 20, said no %s, pressed five times %s, at least %d ticks after it; free: came %d of 20, said no %d; nobody calls: %d" % [heard, said, many, soon, free, wrong, quiet])
	ok(heard == 20 and said.count(1) >= 5 and said.max() == 1 and right == said.count(1), "K4 every call gets an answer", "%d of 20, %d times no" % [heard, said.count(1)]); ok(many.max() == 1, "K4 five presses, one answer", str(many)); ok(soon >= 24, "K4 not before he can have thought about it", "%d ticks" % soon); ok(into == 0, "K4 and he does not pass into the man", "%d ticks" % into)
	ok(free >= 18 and wrong == 0, "K5 a free way: it comes", "%d of 20, %d times no" % [free, wrong]); ok(quiet == 0, "K6 nobody calls, nobody answers", str(quiet))
static func lift(a: FbAnimator, y: float) -> float: return maxf(a.gp[8].y, a.gp[12].y) - y
func _go() -> void:
	why = "why" in OS.get_cmdline_user_args(); var L := Roster.LIST; var near := INF; var least := INF; var worst := ""; var n_ := 0; var after := 0
	for k in 9:
		var dir := Vector2.from_angle(k * TAU / 8.0); var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.fixed_alpha = 1.0; r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 7, {"time": 60.0}); var v := FbView.new(); root.add_child(v); v.set_process(false); v.size_ = Vector2(844, 390); v.setup(r); v.halves = false; r.human = 1
		r.sim.arrange([Vector2(-6, 5), Vector2(0, 0), Vector2(-9, -5), Vector2(11, 6), Vector2(12, 0), Vector2(11, -6)], Vector2(-5.6, 5), 0); var n := [0]; r.human_input = func(it: FbIntent) -> void: it.move = dir * 0.7; it.pass_ball = n[0] == 20
		var a := v.anims[1]; var pts: Array = []; var h := v.chars[1].height
		while n[0] < 62:
			n[0] += 1; r.tick(); v.draw(1.0 / 60.0); r.hold = 0; var p := r.sim.players[1]
			if k == 8 and n[0] == 34: r.sim.shot = {"by": 0, "tick": r.sim.tick, "on": true, "from": Vector2.ZERO, "dir": Vector3(20, 0, 0)}; r.sim.owner = -1; r.sim.last_touch = 0; r.sim.ball.vel = Vector3(20, 2.5, 0); r.sim.fresh()          # the ninth time somebody shoots meanwhile
			if k == 8: after += int(n[0] > 50 and lift(a, v.chars[1].position.y) > 0.85 * h and p.act == FbPlayer.Act.NONE); continue
			if p.calling <= 0 or p.act != FbPlayer.Act.NONE or n[0] < 34 or n[0] > 56: continue
			var hand: Vector3 = a.gp[8] if a.gp[8].y > a.gp[12].y else a.gp[12]; var b := FbCamera.basis_of(0.0); var o: Vector3 = hand - a.gp[4]; var q := Vector2(o.dot(b.x), o.dot(b.y)) / h; pts.append(q)
		if k < 8 and pts.size() > 10:
			n_ += 1; var d: float = pts.map(func(q: Vector2) -> float: return q.length()).min(); var xs := pts.map(func(q: Vector2) -> float: return q.x); var ys := pts.map(func(q: Vector2) -> float: return q.y); var span := maxf(xs.max() - xs.min(), ys.max() - ys.min()); if d < near: near = d; worst = "%d degrees" % (k * 45)
			least = minf(least, span); if why: print("     runs at %d degrees: hand %.2f of his height from his head, waves %.2f" % [k * 45, d, span])
		v.free(); r.free()
	ok(n_ == 8 and near >= 0.22, "K1 the hand is not at the head", "%d directions, %.2f of his height at least (%s)" % [n_, near, worst]); ok(least >= 0.10, "K2 it waves", "%.2f of his height at least" % least); ok(after == 0, "K3 not during a shot", "%d pictures" % after)
	_answer()
	print("fb_call: %d failed" % bad); quit(1 if bad else 0)
