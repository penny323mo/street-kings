extends SceneTree
## Does the body answer to its own speed, and the ball to its own spin? CR-035, from the Owner: "the physical moves still look a bit strange". Bodies are measured on what is drawn, in real play.
##   godot --headless --path game -s ../tests/weight.gd [-- first_seed]     exit 1 on failure
const A := PlayerSim.Act
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func pct(a: Array, k: float) -> float:
	if a.is_empty(): return NAN
	a.sort(); return a[mini(int(a.size() * k), a.size() - 1)]
func _go() -> void: _sprint(); _ball(); await _landing(); _play(); print("weight: %d failed" % bad); quit(1 if bad else 0)

# ---------------------------------------------------------------- the legs
func _sprint() -> void:
	for id: String in ["bao", "mika", "lok"]:
		var p := PlayerSim.new(); p.setup(0, 0, Roster.by_id(id)); p.intent.sprint = true; var at := {}; var v5 := 0; var first := 0.0; var last := 0.0
		for i in 240:
			var v := p.vel.y; p.motor(Vector2(0, p.vmax), 0.0); var a := (p.vel.y - v) * 60.0
			if i == 1: first = a
			if p.vel.y < p.vmax * 0.92: last = a
			for d: float in [5.0, 10.0]: if p.pos.y >= d and not at.has(d): at[d] = (i + 1) / 60.0
		ok(at[5.0] > 0.95 and at[5.0] < 1.40 and at[10.0] > 1.6 and at[10.0] < 2.35 and first > last * 1.8, "W4 %s starts hard and gains less and less" % id, "5 m %.2f s, 10 m %.2f s, push %.1f then %.1f m/s2, top %.1f m/s" % [at[5.0], at[10.0], first, last, p.vmax])
	var q := PlayerSim.new(); q.setup(0, 0, Roster.by_id("mika")); var n := 0; var over := 0.0
	while absf(wrapf(PI * 0.5 - q.face, -PI, PI)) > 0.05 and n < 60: q.motor(Vector2.ZERO, PI * 0.5); n += 1
	for i in 20: q.motor(Vector2.ZERO, PI * 0.5); over = maxf(over, q.face - PI * 0.5)
	ok(n >= 12 and n <= 24 and over < 0.09, "W3 a quarter turn takes a quarter of a second and stops where it should", "%d ticks, %.0f degrees too far" % [n, rad_to_deg(over)])

# ---------------------------------------------------------------- the ball
func _fall(v: Vector3, w: Vector3, h := 1.8) -> BallSolver:
	var b := BallSolver.new(); b.pos = Vector3(3, h + Court.R, 6); b.vel = v; b.rot = w
	for i in 480: b.step(1.0 / 240.0); if b.hit_floor: break
	return b
func _ball() -> void:
	var b := _fall(Vector3.ZERO, Vector3.ZERO); var top := 0.0
	for i in 200: b.step(1.0 / 240.0); top = maxf(top, b.pos.y - Court.R)
	ok(top >= 1.2 and top <= 1.4, "W7 dropped from 1.8 m it comes back to 1.2-1.4 m (FIBA)", "%.2f m" % top)
	var fwd := Vector3(0, 0, -4); var none := -_fall(fwd, Vector3.ZERO).vel.z; var tops := -_fall(fwd, Shooting.back(fwd, -40.0)).vel.z; var bk := -_fall(fwd, Shooting.back(fwd, 25.0)).vel.z
	ok(tops > none + 0.4 and bk < none - 0.4 and none < 4.0 and tops < 4.6, "W7 top spin runs on after a bounce, back spin holds the ball up", "from 4.0 m/s: top spin %.1f, none %.1f, back spin %.1f" % [tops, none, bk])
	var y := []
	for s: float in [0.0, 14.0]:
		b = BallSolver.new(); b.pos = Vector3(0, 3.7, 1.0); b.vel = Vector3(0, 0.6, -4); b.rot = Shooting.back(b.vel, s)
		for i in 240: b.step(1.0 / 240.0); if b.hit_board: break
		y.append(b.vel.y)
	ok(y[1] < y[0] - 0.4, "W7 back spin pulls the ball down off the glass", "%.1f -> %.1f m/s" % [y[0], y[1]])
	var worst := 0.0; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 400:
		b = BallSolver.new(); b.pos = Vector3(r.randf_range(-0.6, 0.6), 3.9, r.randf_range(-0.2, 0.8)); b.vel = Vector3(r.randf_range(-3, 3), r.randf_range(-6, 1), r.randf_range(-3, 3)); b.rot = Vector3(r.randf_range(-20, 20), r.randf_range(-20, 20), r.randf_range(-20, 20)); var e0 := _energy(b)
		for k in 480: b.step(1.0 / 240.0); worst = maxf(worst, _energy(b) - e0)
	ok(worst < 0.05, "W7 no touch ever adds energy", "%.3f J per kg" % worst)
func _energy(b: BallSolver) -> float: return b.vel.length_squared() * 0.5 + b.rot.length_squared() * Court.R * Court.R / 3.0 + Court.G * b.pos.y

# ---------------------------------------------------------------- landings: the same man off a low and off a high jump
func _landing() -> void:
	var deep := []; var back := []
	for h: float in [0.2, 0.5]:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.by_id("mika")], [Roster.by_id("bao")], [3, 3], 5, {"time": 9e9, "target": 0}); run.fixed_alpha = 1.0; var m := run.sim; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false)
		var p := m.players[0]; var an: Animator = v.anims[0]; m.phase = MatchSim.Phase.LIVE; m.owner = -1; var stand := 0.0; var lo := 9.0; var at := 0; var up := -1; var land := -1
		for i in 130:
			m.owner = -1; m.bstate = MatchSim.B.LOOSE; m.ball.pos = Vector3(6, 0.12, 9); m.ball.vel = Vector3.ZERO; p.pos = Vector2(-3, 5); m.players[1].pos = Vector2(5, 2)
			if i == 40: p.start(A.REBOUND); p.t = PlayerSim.LOAD; p.jump(h)
			run.hold = 0; run.tick(); v._process(1.0 / 60.0); var y := an.gp[0].y - p.y
			if i > 20 and i < 40: stand = maxf(stand, y)
			if land < 0 and i > 45 and not p.air: land = i
			if land > 0 and i < land + 24 and y < lo: lo = y; at = i
			if land > 0 and i > at and up < 0 and y > lo + (stand - lo) * 0.7: up = i - land
		deep.append((stand - lo) * 100.0); back.append(up / 60.0); run.free(); v.free(); await process_frame
	ok(deep[1] > deep[0] + 4.0 and deep[0] > 4.0, "W5 the harder he lands the further the knees give", "hips %.0f cm down after 0.2 m, %.0f cm after 0.5 m" % deep)
	ok(back[0] > 0.15 and back[1] < 0.75, "W5 and he is up again in time", "%.2f s, %.2f s" % back)

# ---------------------------------------------------------------- real play
func _play() -> void:
	var args := OS.get_cmdline_user_args(); var from := int(args[0]) if args.size() else 0; var sxy := 0.0; var sxx := 0.0; var n := 0; var fwd := []; var side := []; var foot := []; var ya := []; var knee := []; var trunk := []; var head := []
	for s in 6:          # six matches: with three the lean came out anywhere from 0.44 to 0.49 for the same bodies (CR-046)
		var l := Roster.LIST.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s + from]) < hash([y.id, s + from]))
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 700 + s + from); run.fixed_alpha = 1.0; var m := run.sim
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); var h := []; for k in 6: h.append([])
		for i in 60 * 80:
			if m.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); view._process(1.0 / 60.0)
			for k in 6:
				var p := m.players[k]; var an: Animator = view.anims[k]; var q: Array = h[k]; var ch := an.gp[2]
				q.append({"v": p.vel, "f": p.face, "air": p.air, "act": p.act, "loco": an.key == "loco", "hip": an.gp[0], "fl": an.gp[15], "fr": an.gp[18], "live": m.phase == MatchSim.Phase.LIVE, "free": not (p.stance or p.hands_up or p.calling > 0 or m.owner == k or an.taking)}); var z := q.size()
				if z < 31 or not q[-1].live: continue
				if p.act == 0 and q[-3].act == 0 and not p.air: ya.append(absf(wrapf(q[-1].f - q[-2].f, -PI, PI) - wrapf(q[-2].f - q[-3].f, -PI, PI)) * 3600.0)
				if q[-1].loco and q[-6].loco and not p.air and q[-1].free:
					var a: Vector2 = (q[-1].v - q[-7].v) * 10.0; var on: Array[Vector3] = []
					for f: int in [15, 18]:          # what holds him up is the foot on the floor, not the one that swings (CR-048)
						if minf((an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, -0.05)).y, (an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, 0.13)).y) < 0.02: on.append(an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, 0.08))
					if a.length() > 6.0 and on.size():
						var c := on[0] if on.size() == 1 else (on[0] + on[1]) * 0.5; var d := Vector2(ch.x - c.x, ch.z - c.z) / maxf(ch.y - c.y, 0.3)
						var u := a.normalized(); var t := rad_to_deg(atan(d.dot(u))); var vv: Vector2 = q[-4].v; sxy += d.dot(u) * a.length() / Court.G; sxx += pow(a.length() / Court.G, 2); n += 1
						if vv.length() < 2.0: fwd.append(t)
						elif absf(vv.normalized().dot(u)) < 0.5: side.append(t)
				if q[-1].loco and q[-20].v.length() > 4.5 and q[-1].v.length() < 1.0 and q[-2].v.length() >= 1.0:
					var u: Vector2 = q[-20].v.normalized(); var best := -9.0
					for j in range(z - 20, z): for f: String in ["fl", "fr"]: var e: Vector3 = q[j][f] - q[j].hip; best = maxf(best, Vector2(e.x, e.z).dot(u))
					foot.append(best)
				if p.act == A.CATCH and p.vel.length() < 1.0 and not p.air: knee.append(rad_to_deg(maxf(PI - (an.gp[13] - an.gp[14]).angle_to(an.gp[15] - an.gp[14]), PI - (an.gp[16] - an.gp[17]).angle_to(an.gp[18] - an.gp[17]))))
			if m.phase != MatchSim.Phase.LIVE: continue
			for k in 6: for j in range(k + 1, 6):
				if m.players[k].pos.distance_to(m.players[j].pos) > 1.3: continue
				var x: Animator = view.anims[k]; var y: Animator = view.anims[j]; var c := Geometry3D.get_closest_points_between_segments(x.gp[0], x.gp[3], y.gp[0], y.gp[3])
				trunk.append(maxf(0.27 + 0.0004 * (m.players[k].mass + m.players[j].mass) - c[0].distance_to(c[1]), 0.0)); head.append(maxf(0.21 - x.gp[4].distance_to(y.gp[4]), 0.0))
		view.free(); run.free()
	var share := sxy / sxx
	ok(share > 0.285 and share < 0.90 and pct(fwd, 0.5) >= 10.0 and pct(side, 0.5) >= 22.0, "W1 the body leans into what it does", "%.2f of atan(a / g); starting %.0f, turning %.0f degrees (medians), %d ticks" % [share, pct(fwd, 0.5), pct(side, 0.5), n])
	ok(foot.size() >= 8 and pct(foot, 0.5) >= 0.42, "W2 he brakes on a foot that is in front of him", "%.2f m, %d stops" % [pct(foot, 0.5), foot.size()])
	ok(pct(ya, 0.99) <= 200.0, "W3 nobody spins up at once", "P99 %.0f rad/s2" % pct(ya, 0.99))
	ok(knee.size() > 40 and pct(knee, 0.5) >= 45.0, "W6 a pass is taken on bent knees", "%.0f degrees" % pct(knee, 0.5))
	var over := func(z: Array, t: float) -> float: return 100.0 * z.filter(func(e: float) -> bool: return e > t).size() / z.size()
	ok(trunk.size() > 5000 and over.call(trunk, 0.04) <= 0.5 and over.call(trunk, 0.08) <= 0.1 and over.call(head, 0.02) <= 0.1, "W9 two bodies are not in one place", "of %d close pairs: chests more than 4 cm in each other %.2f %%, 8 cm %.2f %%, heads %.2f %%, deepest %.0f cm" % [trunk.size(), over.call(trunk, 0.04), over.call(trunk, 0.08), over.call(head, 0.02), trunk.max() * 100])
