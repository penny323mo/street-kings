extends SceneTree
## Weight and flight in real matches (CR-025, from the Owner: "rebounds and blocks float"). Everything is measured on what is drawn, frame by frame.
##   godot --headless --path game -s ../tests/physics.gd [-- first_seed]
const A := PlayerSim.Act
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func pct(a: Array, k: float) -> float:
	if a.is_empty(): return NAN
	a.sort(); return a[mini(int(a.size() * k), a.size() - 1)]
func _go() -> void:
	var args := OS.get_cmdline_user_args(); var from := int(args[0]) if args.size() else 0; var dip := {}; var path := {}; var tuck := {}; var g := []; var entry := []; var pass_v := []; var high := []; var air := {}
	for s in 5:
		var l := Roster.LIST.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s + from]) < hash([y.id, s + from]))
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 700 + s + from); run.fixed_alpha = 1.0; var m := run.sim
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); var ev := []; run.happened.connect(func(e: Dictionary) -> void: ev.append(e))
		var h := []; for k in 6: h.append([])
		var v0 := Vector3.ZERO; var st := -1; var long := false
		for i in 60 * 70:
			if m.phase == MatchSim.Phase.OVER: break
			run.hold = 0; ev.clear(); run.tick(); view._process(1.0 / 60.0)
			if m.owner < 0 and m.bstate == st and st in [MatchSim.B.SHOT, MatchSim.B.PASS, MatchSim.B.REBOUND]:
				var a := (v0 - m.ball.vel) * 60.0; if absf(a.x) < 0.01 and absf(a.z) < 0.01: g.append(a.y)          # no contact in this tick
			v0 = m.ball.vel; st = m.bstate if m.owner < 0 else -1
			for e: Dictionary in ev:
				if e.type == "SHOT": long = m.players[e.who].pos.length() > Court.ARC and m.shot.get("kind", 0) == A.SHOT
				if e.type == "PASS": pass_v.append(m.ball.vel.length())
			if long and m.bstate == MatchSim.B.SHOT and v0.y < 0.0 and m.ball.pos.y < 3.4: long = false; entry.append(rad_to_deg(atan2(-v0.y, Vector2(v0.x, v0.z).length())))
			for k in 6:
				var p := m.players[k]; var an: Animator = view.anims[k]; var q: Array = h[k]; q.append([p.y, an.gp[0].y, minf(an.gp[15].y, an.gp[18].y) - an.model.ankle, p.air, A.keys()[p.act], p.info.has("hang")]); var n := q.size()
				if n > 40 and not q[-1][3] and q[-2][3]:          # he has just come down: look back over the jump
					var j := n - 2
					while j > 0 and q[j][3]: j -= 1
					if q.slice(j, n).any(func(x: Array) -> bool: return x[5]): continue
					var a: String = q[j + 1][4]; for d: Dictionary in [dip, path, tuck, air]: if not d.has(a): d[a] = []
					var stand := 0.0; var lo := 9.0; for z in range(maxi(j - 30, 0), maxi(j - 14, 1)): stand = maxf(stand, q[z][1])
					for z in range(maxi(j - 14, 0), j + 1): lo = minf(lo, q[z][1])
					var worst := 0.0; for z in range(j + 1, n - 1): worst = maxf(worst, absf(q[z][1] - q[z - 1][1] - q[z][0] + q[z - 1][0]) * 60.0)
					var off := 0.0; for z in range(j + 6, n - 1): off = maxf(off, q[z][2] - q[z][0])
					dip[a].append((stand - lo) * 100.0); path[a].append(worst)
					if not (a in ["REBOUND", "BLOCK"] and q.slice(j + 1, n - 1).any(func(x: Array) -> bool: return x[4] in ["LAYUP", "DUNK"])): tuck[a].append(off * 100.0)          # a man who puts the ball back up in the air lifts his knee: that part is a lay-up
					air[a].append((n - 1 - j) / 60.0)
		view.free(); run.free()
	for a: String in ["REBOUND", "BLOCK", "SHOT", "LAYUP", "DUNK"]:
		var n: int = path.get(a, []).size(); var hop: bool = a in ["REBOUND", "BLOCK"]
		if n == 0: ok(a == "DUNK", a + " was seen", "none"); continue
		ok(pct(path[a], 0.95) < (4.0 if hop or a == "SHOT" else 8.5), a + ": the body flies on its path, it is not lifted or dropped", "hips against the path P95 %.1f m/s, %d jumps" % [pct(path[a], 0.95), n])
		if hop:
			ok(pct(dip[a], 0.5) > 12.0 and pct(dip[a], 0.10) > 4.0, a + ": the knees load before it", "P10 %.0f cm, P50 %.0f cm" % [pct(dip[a], 0.10), pct(dip[a], 0.5)])
			ok(pct(tuck[a], 0.95) < 15.0 and pct(air[a], 1.0) < 0.80, a + ": legs hang down, time in the air is a man's", "feet P95 %.0f cm above where they hang, longest %.2f s" % [pct(tuck[a], 0.95), pct(air[a], 1.0)])
	ok(g.size() > 300 and absf(pct(g, 0.01) - 9.81) < 0.05 and absf(pct(g, 0.99) - 9.81) < 0.05, "a free ball falls with 9.81 m/s2", "P1 %.2f P99 %.2f, %d ticks" % [pct(g, 0.01), pct(g, 0.99), g.size()])
	ok(entry.size() > 10 and pct(entry, 0.5) > 40.0 and pct(entry, 0.5) < 53.0, "a three comes down at a shooter's angle", "P50 %.0f degrees, %d shots" % [pct(entry, 0.5), entry.size()])
	ok(pct(pass_v, 0.95) < 14.0 and pct(pass_v, 0.5) > 7.0, "passes are thrown as hard as people throw", "P50 %.1f, P95 %.1f m/s" % [pct(pass_v, 0.5), pct(pass_v, 0.95)])
	print("physics: %d failed" % bad); quit(1 if bad else 0)
