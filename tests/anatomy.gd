extends SceneTree
## Is every shown pose one a human body can take? Joint angles, limbs through the body, balance, in real AI matches and in every forced finish. CR-027.
## godot --headless --path game -s ../tests/anatomy.gd -- [seconds=300] [seed=5] [act=NAME] ; exit 1 when a limit is broken. Limits and sources: docs/06.
## Every value is an excess over the range of the joint in degrees (or cm for `in_`), so 0 is a possible pose.
const NAMES := ["NONE", "SHOT", "LAYUP", "DUNK", "PASS", "PUMP", "CROSS", "HESI", "BEHIND", "SPIN", "STEPBACK", "STEAL", "BLOCK", "REBOUND", "CATCH", "STUMBLE", "LAND", "FALL", "CELEBRATE", "LEGS", "INOUT", "HOP", "SIDE", "BULL", "POST"]
var raw := false; var S := {}; var worst := {}; var only := ""; var N := {}
static func over(v: float, lo: float, hi: float) -> float: return maxf(maxf(lo - v, v - hi), 0.0)
func put(k: String, act: String, v: float, who: String) -> void:
	var key := k + " " + act
	if not S.has(key): S[key] = PackedFloat32Array(); worst[key] = [-1.0, ""]
	S[key].append(v)
	if v > worst[key][0]: worst[key] = [v, who]
## Rotation of the lower bone about the upper one, measured from the pose reached by the shortest way from a hanging limb. fw: where a hinge points when nothing is turned.
static func turned(u: Vector3, bend: Vector3, fw: Vector3) -> float:
	var sw := Quaternion(Vector3.DOWN, u) if u.y < 0.999 else Quaternion(Vector3.RIGHT, PI)
	return rad_to_deg((sw * fw).signed_angle_to(bend, u))
static func dir_out(q: Quaternion, axis: Vector3) -> float:          # twist of q about axis, degrees
	return rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI))
static func seg(p: Vector3, a: Vector3, b: Vector3) -> Vector3: var d := b - a; return a + d * clampf((p - a).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0)
func look(an: Animator, p: PlayerSim, has: bool, ball: Vector3) -> void:
	var act: String = NAMES[p.act] if p.act != 0 else ("DRIBBLE" if has else "GUARD" if p.stance else "HANDSUP" if p.hands_up else "CALL" if p.calling > 0 else "SCREEN" if p.screening else "MOVE")
	if only != "" and act != only: return
	N[act] = N.get(act, 0) + 1; var g := an.g; var gp := an.gp; var hs := an.model.height / 1.85; var st: String = p.info.get("st", "") if p.act in [2, 3] else ""
	var who := "%s t%d %s v%.1f%s" % [p.data.id, p.t, st, p.vel.length(), " air" if p.air else ""]; var pel := g[0].inverse(); var che := g[2].inverse()
	# spine and neck
	var sp := pel * g[2]; var up := sp * Vector3.UP; var tw := dir_out(sp, Vector3.UP)
	put("spine_bend", act, over(rad_to_deg(atan2(up.z, up.y)), -30, 75), who + " %.0f" % rad_to_deg(atan2(up.z, up.y))); put("spine_side", act, over(rad_to_deg(atan2(up.x, up.y)), -35, 35), who + " %.0f" % rad_to_deg(atan2(up.x, up.y))); put("spine_twist", act, over(tw, -50, 50), who + " %.0f" % tw)
	var ne := che * g[4]; var nu := ne * Vector3.UP; put("neck_twist", act, over(dir_out(ne, Vector3.UP), -80, 80), who); put("neck_bend", act, over(rad_to_deg(nu.angle_to(Vector3.UP)), 0, 60), who)
	for k in 2:
		var s := 1.0 if k == 0 else -1.0; var side := "L " if k == 0 else "R "; var a := 6 if k == 0 else 10; var l := 13 if k == 0 else 16
		# arm, seen from the chest: x outwards, y up, z forwards
		var f := Vector3(s, 1, 1); var ua := (che * (gp[a + 1] - gp[a])).normalized() * f; var fa := (che * (gp[a + 2] - gp[a + 1])).normalized() * f; var el := rad_to_deg(ua.angle_to(fa))
		put("elbow", act, over(el, 0, 150), who + " %s%.0f" % [side, el])
		put("arm_back", act, over(rad_to_deg(asin(clampf(-ua.z, -1, 1))), -90, 60), who + " %s%s" % [side, ua.snapped(Vector3.ONE * .01)])                # the upper arm goes 60 degrees behind the chest
		put("arm_cross", act, over(rad_to_deg(asin(clampf(-ua.x, -1, 1))), -90, 45), who + " %s%s" % [side, ua.snapped(Vector3.ONE * .01)])               # and 45 across it
		put("arm_behind_head", act, over(rad_to_deg(asin(clampf(-ua.z, -1, 1))), -90, 25) if ua.y > 0.15 else 0.0, who + " %s%s" % [side, ua.snapped(Vector3.ONE * .01)])
		if el > 25.0:
			var be := (fa - ua * fa.dot(ua)).normalized()
			if ua.y < 0.80 and not (ua.y > 0.15 and ua.z < -0.35): var r := -turned(ua, be, Vector3(0, 0, 1)); put("arm_roll", act, over(r, -100, 95), who + " %s%.0f ua%s fa%s" % [side, r, ua.snapped(Vector3.ONE * .01), fa.snapped(Vector3.ONE * .01)])
			var lb := g[a].inverse() * (gp[a + 2] - gp[a + 1]); lb.x = 0.0; put("elbow_hinge", act, over(rad_to_deg(lb.angle_to(Vector3(0, 0, 1))), 0, 45), who + " %s%.0f" % [side, rad_to_deg(lb.angle_to(Vector3(0, 0, 1)))])          # the joint of the model bends where an elbow bends
		var wq := g[a + 1].inverse() * g[a + 2]; var fi := (Quaternion(Vector3.RIGHT, -2.0 * atan2(wq.x, wq.w)) * wq) * Vector3(s, 0, 0); put("wrist_bend", act, over(rad_to_deg(asin(clampf(fi.y, -1, 1))), -80, 80), who + " " + side); put("wrist_side", act, over(rad_to_deg(asin(clampf(fi.z, -1, 1))), -40, 40), who + " %s%.0f" % [side, rad_to_deg(asin(clampf(fi.z, -1, 1)))])
		var wt := absf(dir_out(wq, Vector3(1, 0, 0))); put("wrist_twist", act, over(wt, 0, 60), who + " %s%.0f" % [side, wt])
		var ft := absf(dir_out(g[a].inverse() * g[a + 2], Vector3(1, 0, 0))) if el < 100.0 else 0.0; put("forearm_turn", act, over(ft, 0, 100), who + " %s%.0f" % [side, ft])
		# leg, seen from the pelvis
		var th := (pel * (gp[l + 1] - gp[l])).normalized() * f; var sh := (pel * (gp[l + 2] - gp[l + 1])).normalized() * f; var kn := rad_to_deg(th.angle_to(sh))
		put("knee", act, over(kn, 0, 150), who + " %s%.0f" % [side, kn]); var fl := rad_to_deg(atan2(th.z, -th.y)); put("hip_flex", act, over(fl, -35, 130), who + " %s%.0f" % [side, fl]); var ab := rad_to_deg(asin(clampf(th.x, -1, 1))); put("hip_side", act, over(ab, -35, 55), who + " %s%.0f" % [side, ab])
		if kn > 15.0:          # the turn of the leg: the plane of thigh and shin against the front of the pelvis
			var kb := -(sh - th * sh.dot(th)).normalized(); var to_ := (th * an.rest[l + 1].length() + sh * an.rest[l + 2].length()).normalized(); var r := turned(to_, (kb - to_ * kb.dot(to_)).normalized(), Vector3(0, 0, 1)); put("hip_roll", act, over(r, -50, 60), who + " %s%.0f kn%.0f" % [side, r, kn])
			var lb := g[l].inverse() * (gp[l + 2] - gp[l + 1]); lb.y = 0.0; put("knee_hinge", act, over(rad_to_deg(lb.angle_to(Vector3(0, 0, -1))), 0, 35), who + " %s%.0f kn%.0f" % [side, rad_to_deg(lb.angle_to(Vector3(0, 0, -1))), kn])
		var fq := g[l + 1].inverse() * g[l + 2]; var to := fq * Vector3(0, 0, 1); var pi_ := rad_to_deg(asin(clampf(to.y, -1, 1))); put("ankle_bend", act, over(pi_, -60, 40), who + " %s%.0f" % [side, pi_]); var ya := rad_to_deg(atan2(to.x * s, to.z)); put("ankle_turn", act, over(ya, -35, 45), who + " %s%.0f" % [side, ya])
		# limbs inside the body: the trunk is a flat box with round edges around the spine, the head a ball
		var r_ := 0.115 * hs * (1.15 if p.data.id == "bao" else 1.0)
		for q: Vector3 in [gp[a + 2], gp[a + 1].lerp(gp[a + 2], 0.5), gp[a + 1]]:
			var c := seg(q, gp[0], gp[3]); var d: Vector3 = (g[1] if q.y < gp[2].y else g[2]).inverse() * (q - c); d.x = maxf(absf(d.x) - 0.05 * hs, 0.0); put("in_trunk_cm", act, maxf(r_ - d.length(), 0.0) * 100.0, who + " %s%s" % [side, ["wrist", "forearm", "elbow"][[gp[a + 2], gp[a + 1].lerp(gp[a + 2], 0.5), gp[a + 1]].find(q)]])
			put("in_head_cm", act, maxf(0.125 * hs - q.distance_to(gp[4] + g[4] * Vector3(0, 0.10 * hs, 0.01)), 0.0) * 100.0, who + " " + side)
	if ball != Vector3.INF:          # nor is the ball in the chest: its centre stays a ball away from the trunk
		var c := seg(ball, gp[0], gp[3]); var d: Vector3 = (g[1] if ball.y < gp[2].y else g[2]).inverse() * (ball - c); d.x = maxf(absf(d.x) - 0.05 * hs, 0.0); put("in_ball_cm", act, maxf(0.115 * hs + Court.R - d.length(), 0.0) * 100.0, who)
	var gap := 9.0
	for i in 5: var q := gp[14].lerp(gp[15], i * 0.25); gap = minf(gap, q.distance_to(seg(q, gp[17], gp[18]))); q = gp[17].lerp(gp[18], i * 0.25); gap = minf(gap, q.distance_to(seg(q, gp[14], gp[15])))
	put("in_shins_cm", act, maxf(0.085 * hs - gap, 0.0) * 100.0, who)
func _initialize() -> void: _go.call_deferred()
## Every dribble move by every player, on its own, into a jump shot and into a lay-up: some of them come up only a few times an hour in a match (CR-029 D3).
func _moves() -> void:
	for who in 6:          # and everybody falls three times: a rare thing in a match, seen from close by (KI-54)
		for z in 3:
			var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[who]], [], [0], 5 + z, {"human": 0, "first": 0, "practice": true}); run.fixed_alpha = 1.0; run.human_input = func(it: Intent) -> void: it.clear()
			var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); var p := run.sim.players[0]; for i in 30 + z * 17: run.tick(); view._process(1.0 / 60.0)
			run.sim.owner = -1; run.sim.bstate = MatchSim.B.LOOSE; run.sim.ball.pos = Vector3(6.0 - 6.0 * z, 1.0, -2.0 + 5.0 * z); p.start(PlayerSim.Act.FALL)
			for i in 75: run.tick(); view._process(1.0 / 60.0); look(view.anims[0], p, false, Vector3.INF)
			view.free(); run.free()
	for who in 6:
		for a: int in PlayerSim.DRIBBLES:
			for end in 3:
				var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[who]], [Roster.LIST[(who + 1) % 6]], [3, 3], 60 + who); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false)
				var m := run.sim; var p := m.players[0]; var its := [Intent.new(), Intent.new()]
				while m.phase != MatchSim.Phase.LIVE: m.step(its)
				m.players[1].pos = Vector2(-6.8, 9.0); m.players[1].was = m.players[1].pos; p.pos = Vector2(1.2 - who * 0.4, 6.2 if end == 2 else 7.6); p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.face = Court.yaw(-p.pos); m.owner = 0; BallPlay.give(m, p); m.cleared = true; m.ball.pos = BallPlay.hold_point(p); m.hold_blend = 0; m.use_shot_clock = false
				for i in 150:
					its[0].move = -p.pos.normalized() * ([0.6, 0.5, 1.0][end] if i < 60 or end != 1 else 0.0); if i == 40 + who * 3: p.last_moves = {}; Moves._begin(m, p, {"k": "skill", "act": a})
					its[0].shoot = end > 0 and p.act != PlayerSim.Act.LAND and (p.act == a and Moves.move_done(p) or p.act == PlayerSim.Act.SHOT and p.t < Moves.ideal(p)); m.step(its); v._process(1.0 / 60.0); m.events.clear()
					if i >= 40: look(v.anims[0], p, m.owner == 0 and m.bstate == MatchSim.B.DRIBBLE, v.ball.position if m.owner == 0 else Vector3.INF)
				v.free(); run.free()
func _go() -> void:
	var secs := 300; var sd := 5
	for x in OS.get_cmdline_user_args():
		var v := x.get_slice("=", 1); var k := x.get_slice("=", 0)
		if k == "seconds": secs = int(v)
		if k == "seed": sd = int(v)
		if k == "act": only = v
		if k == "raw": raw = true
		if k == "moves": secs = 0
	if secs == 0: _moves()
	var left := secs * 60
	while left > 0:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var o := [0, 3, 5, 1, 2, 4]; var h := []; var w := []
		for i in 3: h.append(Roster.LIST[o[i]]); w.append(Roster.LIST[o[i + 3]])
		run.start(h, w, [3, 3, 3, 3, 3, 3], sd); run.fixed_alpha = 1.0; sd += 1
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); var after := 120
		while after > 0 and left > 0:
			after -= int(run.sim.phase == MatchSim.Phase.OVER); run.tick(); view._process(1.0 / 60.0); left -= 1
			for p in run.sim.players: look(view.anims[p.id], p, run.sim.owner == p.id and run.sim.bstate == MatchSim.B.DRIBBLE, view.ball.position if run.sim.owner == p.id else Vector3.INF)
		view.free(); run.free()
	var bad := 0; var ks := S.keys(); ks.sort(); var tol := {"in_ball_cm": 6.0, "in_trunk_cm": 2.0, "in_head_cm": 1.0, "in_shins_cm": 2.0}
	for k: String in ks:
		var v: PackedFloat32Array = S[k]; v.sort(); var n := v.size(); var kind := k.get_slice(" ", 0); var out := 0; var lim: float = tol.get(kind, 5.0)
		for x in v: out += int(x > lim)
		if raw: print("RAW|%s|%d|%d|%.1f|%.1f|%s" % [k, out, n, v[int(n * 0.95)], v[n - 1], worst[k][1]]); continue
		var share := 100.0 * out / n; var ok := share <= 1.0 or n < 40; bad += int(not ok)
		if share > 0.3: print("%-6s %-24s %5.1f %% of %-6d p95 %5.1f  max %5.1f  %s" % ["ok" if ok else "FAIL", k, share, n, v[int(n * 0.95)], v[n - 1], worst[k][1]])
	if raw: quit(0); return
	print("anatomy: %d of %d kinds of pose out of the range of a human joint in more than 1 %% of the frames" % [bad, ks.size()]); quit(1 if bad else 0)
