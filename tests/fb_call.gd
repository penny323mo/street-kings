extends SceneTree
## CR-086: a man who calls for the ball looks like one from the match camera, whichever way he runs, and not like one who holds his head.
## godot --headless --path game -s ../tests/fb_call.gd [-- why]        about 10 s
##   K1 while he calls his raised hand is at least 0.22 of his height away from the middle of his head in the picture, in all eight directions
##   K2 it waves: up and down or from side to side by at least 0.10 of his height
##   K3 nobody calls while a shot of his team is on its way
var bad := 0
var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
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
	print("fb_call: %d failed" % bad); quit(1 if bad else 0)
