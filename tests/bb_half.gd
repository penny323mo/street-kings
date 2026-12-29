extends SceneTree
## CR-082: in basketball too, who is far from the ball is worked out in every second picture only. One match is drawn twice, by a view that works everybody out and by one that lets them wait, and the skeletons on the screen are compared for those who are drawn late.
##   godot --headless --path game -s ../tests/bb_half.gd [-- secs=60 seed=3 why]
var bad := 0; var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
static func at_(a: Array, q := 0.5) -> float: var b := a.duplicate(); b.sort(); return 0.0 if b.is_empty() else b[mini(int(b.size() * q), b.size() - 1)]
static func over(a: Array, lim: float) -> float:
	var n := 0
	for x: float in a: n += int(x > lim)
	return 100.0 * n / maxi(a.size(), 1)
const TIE := 0.05                             # m/s: the body holds a leg exactly at the limit, and the last digits fall to either side
const TRUNK := [1, 2, 4, 6, 7, 10, 11]
## what is on the screen: where he is, both ankles, how high they are over a standing one, the turns of trunk and arms against the bone before
static func seen(c: CharModel) -> Dictionary:
	var out := {"root": c.position, "foot": [], "up": [], "q": [], "arm": [], "shoe": []}; var hip := c.global_transform * c.skel.get_bone_global_pose(0).origin; var back := Quaternion(Vector3.UP, -c.rotation.y)
	for b in [7, 8, 11, 12]: out.arm.append(back * (c.global_transform * c.skel.get_bone_global_pose(b).origin - hip))
	out.trunk = (c.global_transform * c.skel.get_bone_global_pose(3).origin - hip).normalized()
	for f in [15, 18]: var t: Transform3D = c.global_transform * c.skel.get_bone_global_pose(f); out.foot.append(t.origin); out.shoe.append(t.basis.get_rotation_quaternion()); out.up.append(t.origin.y - c.position.y - c.ankle)
	for b: int in TRUNK: out.q.append(c.skel.get_bone_pose_rotation(b))
	return out
func rate(S: Dictionary, o: Dictionary, n: Dictionary, who: String) -> void:
	var v: float = (n.root - o.root).length() * 60.0          # as he is drawn: the simulation is a picture ahead of a man who is drawn late
	for k in 2:
		var d: Vector3 = n.foot[k] - o.foot[k]; if n.up[k] < 0.012 and o.up[k] < 0.012: S.slip.append(Vector2(d.x, d.z).length() * 1000.0)
		var by: float = (n.foot[k] - o.foot[k] - (n.root - o.root)).length() * 60.0 - 7.5 - 1.6 * v; S.quick.append(by)
		if why and by > TIE: print("  quick %s %s foot %d: %.1f over, v %.1f" % [S.name, who, k, by, v])
	for k in 2: S.flash.append(n.foot[k].distance_to(o.foot[k]) * 60.0); S.flip.append(rad_to_deg(2.0 * acos(clampf(absf((o.shoe[k] as Quaternion).normalized().dot((n.shoe[k] as Quaternion).normalized())), 0.0, 1.0))))
	for k in 4: S.arms.append((n.arm[k] as Vector3).distance_to(o.arm[k]) * 100.0)
	for k in 4:
		if why and S.arms[-4 + k] > 24.0: print("  arms %s %s bone %d: %.0f cm" % [S.name, who, [7, 8, 11, 12][k], S.arms[-4 + k]])
	for b in TRUNK.size():
		var a := rad_to_deg((o.q[b] as Quaternion).angle_to(n.q[b])); S.snap.append(a)
		if why and a > 32.0: print("  snap %s %s bone %d: %.0f" % [S.name, who, TRUNK[b], a])
func _go() -> void:
	var a := {"secs": 60, "seed": 3}
	for x in OS.get_cmdline_user_args():
		var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1])
		why = why or x == "why"
	var L := Roster.LIST; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], a.seed); run.fixed_alpha = 1.0
	var V: Array[MatchView] = []; for i in 2: var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); v.halves = i == 1; V.append(v)
	var S := []; for n in ["all", "half"]: S.append({"name": n, "slip": [], "quick": [], "snap": [], "arms": [], "flash": [], "flip": []})
	var lean := []; var same := []; var tip := 0.0; var last := [[], []]; var ms := [[], []]; var was: Array = []; var off := []; var wrong := {}; var twice := 0; var half := 0; var bodies := 0; var most := 0; var rings := 0.0
	for f in a.secs * 60:
		run.tick(); run.hold = 0; var sim := run.sim          # tick() does not count the still pictures of a dunk down
		for q in 2: var i: int = (f + q) % 2; var t := Time.get_ticks_usec(); V[i]._process(1.0 / 60.0); ms[i].append(Time.get_ticks_usec() - t)
		var now := []; var skipped := 0; var shown := [[], []]
		for i in 6:
			var p := sim.players[i]; var an := V[1].anims[i]; now.append([run.pos_of(i, 1.0), an.skipped]); bodies += 1; skipped += int(an.skipped)
			for k in 2: shown[k].append(seen(V[k].chars[i]))
			var ring := V[1].rings[i].position; rings = maxf(rings, Vector2(ring.x - V[1].chars[i].position.x, ring.z - V[1].chars[i].position.z).length())
			if an.skipped:
				var bp := run.ball_at(1.0); var no := "the player's man" if i == run.human else "has the ball" if sim.owner == i else "gets the ball" if sim.receiver() == i else "does something" if p.act != PlayerSim.Act.NONE or p.air or p.ult > 0 else "near the ball" if Vector2(p.pos.x - bp.x, p.pos.y - bp.z).length() < 2.45 else "no play" if sim.phase != MatchSim.Phase.LIVE else ""
				if no != "": wrong[no] = int(wrong.get(no, 0)) + 1
				if was.size() and was[i][1]: twice += 1
			var cut: bool = was.is_empty() or (was[i][0] as Vector3).distance_to(now[i][0]) > 1.0
			if cut: continue
			if an.behind >= 1.0 and not an.skipped: tip = maxf(tip, rad_to_deg(an.tip.distance_to(V[0].anims[i].tip)))
			if an.behind >= 1.0:
				var by := rad_to_deg((shown[1][i].trunk as Vector3).angle_to(last[0][i].trunk)); lean.append(by); if absf(wrapf(an.phase - V[0].anims[i].phase, -0.5, 0.5)) < 0.15: same.append(by)
				off.append(V[1].chars[i].position.distance_to(was[i][0]))
			if an.behind > 0.0: for k in 2: rate(S[k], last[k][i], shown[k][i], "%s tick %d behind %.2f%s %s%s%s%s" % [p.data.id, sim.tick, an.behind, " skipped" if an.skipped else "", an.key, "/run" if an.gait.on else "", "/step" if an.steps.on else "", "/slide" if an.slide.on else ""])
		was = now; last = shown; half += skipped; most = maxi(most, skipped)
	ok(off.size() > 1000 and at_(off, 1.0) <= 0.01, "BHP-A1 he is drawn where he was one picture ago", "most %.2f cm off (%d)" % [at_(off, 1.0) * 100.0, off.size()])
	var s0 := at_(S[0].slip, 0.95); var s1 := at_(S[1].slip, 0.95)
	ok(s1 <= 14.0 and s1 <= s0 * 1.1, "BHP-A2 a foot that stands", "slides %.1f mm in a picture (95 %%), worked out in every picture %.1f (%d and %d)" % [s1, s0, S[1].slip.size(), S[0].slip.size()])
	ok(over(S[1].quick, TIE) <= 0.10, "BHP-A3 no leg is too quick", "%.3f %% of the pictures, worked out in every one %.3f %%" % [over(S[1].quick, TIE), over(S[0].quick, TIE)])
	ok(over(S[1].snap, 32.0) <= over(S[0].snap, 32.0), "BHP-A3 trunk and arms do not snap", "%.4f %% over 32 degrees, worked out in every picture %.4f %%; most %.0f and %.0f" % [over(S[1].snap, 32.0), over(S[0].snap, 32.0), at_(S[1].snap, 1.0), at_(S[0].snap, 1.0)])
	for r: Array in [["arms", 30.0, "arms do not flash", "cm"], ["flash", 22.0, "feet do not flash", "m/s"], ["flip", 60.0, "shoes do not turn over", "degrees"]]:
		var h := over(S[1][r[0]], r[1]); var w := over(S[0][r[0]], r[1]); ok(h <= w * 1.1, "BHP-A8 " + r[2], "%.4f %% over %.0f %s, worked out in every picture %.4f %%; most %.0f and %.0f" % [h, r[1], r[3], w, at_(S[1][r[0]], 1.0), at_(S[0][r[0]], 1.0)])
	ok(tip <= 0.5, "BHP-A9 his weight is where it was", "most %.2f degrees from the one who is worked out in every picture" % tip)
	ok(same.size() > 0.6 * lean.size() and at_(same) <= 1.5 and at_(same, 0.95) <= 5.0, "BHP-A9 he leans as before", "%.2f degrees from him a picture ago, 95 %% %.2f, on the same foot (%d of %d); on either foot %.2f and %.2f" % [at_(same), at_(same, 0.95), same.size(), lean.size(), at_(lean), at_(lean, 0.95)])
	ok(wrong.is_empty() and twice == 0 and half > bodies * 0.18, "BHP-A4 only who may, and it is used", "%.0f %% of all bodies left out, at most %d in a picture, %d twice in a row, wrongly: %s" % [100.0 * half / bodies, most, twice, str(wrong)])
	ok(rings < 0.001, "BHP-04 the ring is under him", "%.2f cm off" % (rings * 100.0))
	var m0 := at_(ms[0]); var m1 := at_(ms[1]); print("%s BHP-A5 a picture asks for less  %.0f %% of the time (median %.2f and %.2f ms), slowest twentieth %.0f %%; not counted, the clock of a shared computer is good to 3 %% only" % ["met    " if m1 <= m0 * 0.85 else "NOT MET", 100.0 * m1 / m0, m1 / 1000.0, m0 / 1000.0, 100.0 * at_(ms[1], 0.95) / at_(ms[0], 0.95)])
	print("bb_half: %d failed" % bad); quit(int(bad > 0))
