extends SceneTree
## FB-ANIM-01: do the feet of the footballers really meet the ball, stand still, and move like feet? Numbers from the drawn skeleton, 60 pictures a second, one for every tick.
## godot --headless --path game -s ../tests/fb_anim.gd [-- seconds=90 seed=5 why]              matches of the real simulation, AI against AI
## godot --headless --path game -s ../tests/fb_anim.gd -- halves [seconds= seed= why]        the same rules for those who are worked out in every second picture only (CR-078), measured on the skeleton that is drawn
## godot --headless --path game -s ../tests/fb_anim.gd -- scenes=/path/scenes.gd [only=name] [log]     a scripted stand-in: a script with NAMES and make(name)
##   A1 distance between the shoe (skin of the character) and the ball in the picture of the contact: median <= 6 cm, worst twentieth <= 12 cm; no shoe more than 2 cm in the ball in more than 1 % of the frames
##   A2 a foot that stands slides less than 14 mm a frame in 95 % of them
##   A3 no foot passes the body faster than 7.5 m/s and 1.6 times his speed, a striking one 22 m/s
##   A4 joints inside the ranges of tests/anatomy.gd (1 % of the frames may be out by more than 5 degrees)
##   A5 shins do not cross, nobody runs on his knees or drags both feet, no foot in the floor
##   A6 nothing snaps: no joint of the trunk or the arms turns more than 32 degrees in one frame, the hips do not jump more than 5 cm against the body (going down in a slide, a fall or a bicycle kick, and getting up: 9 cm, which is a body falling at 5.4 m/s)
var bad := 0; var S := {}; var worst := {}; var log_ := false; var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
var halves := false; var mute := false          # halves (CR-078): only who is drawn late, as he is in the picture
var by := {}; var act_ := ""; const LIM := {"slip": 14.0, "jump": 60.0, "quick": 0.3, "strike": 22.0, "kneel": 0.5, "trail": 0.5, "in_floor": 1.5, "in_ball": 2.0, "shins": 2.0, "snap": 32.0, "hips": 5.0, "hips_down": 9.0, "float": 9.5}          # frames over the limit, by what he was doing
func put(k: String, v: float, who: String) -> void:
	if mute: return
	if LIM.has(k) and v > LIM[k]: var b: Dictionary = by.get(k, {}); b[act_] = int(b.get(act_, 0)) + 1; by[k] = b
	if not S.has(k): S[k] = PackedFloat32Array(); worst[k] = [-1e9, ""]
	S[k].append(v)
	if v > worst[k][0]: worst[k] = [v, who]
func pct(k: String, q: float) -> float:
	if not S.has(k): return 0.0
	var a: PackedFloat32Array = S[k].duplicate(); a.sort(); return a[clampi(int(a.size() * q), 0, a.size() - 1)]
func share(k: String, lim: float) -> float:
	if not S.has(k): return 0.0
	var n := 0; for x: float in S[k]: n += int(x > lim)
	return 100.0 * n / S[k].size()
static func over(v: float, lo: float, hi: float) -> float: return maxf(maxf(lo - v, v - hi), 0.0)
static func turned(u: Vector3, bend: Vector3) -> float: return rad_to_deg(((Quaternion(Vector3.DOWN, u) if u.y < 0.999 else Quaternion(Vector3.RIGHT, PI)) * Vector3(0, 0, 1)).signed_angle_to(bend, u))
static func twist(q: Quaternion, axis: Vector3) -> float: return rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI))

var was := {}; var cuts := 0; var hang := {}          # pictures in a row without a foot on the floor
func look(an: FbAnimator, p: FbPlayer, bp: Vector3, tag: String) -> void:
	var g := an.g; var gp := an.gp; var hs := an.model.height / 1.85; var A: Array = FbPlayer.Act.keys(); var act: String = A[p.act]; var who := "%s %s %s t%d v%.1f" % [tag, p.data.id, act, p.t, p.vel.length()]; var root_ := an.model.position if halves else Vector3(p.pos.x, p.y, p.pos.y); var down: bool = p.act in [FbPlayer.Act.SLIDE, FbPlayer.Act.FALL, FbPlayer.Act.GETUP, FbPlayer.Act.BICYCLE]
	if was.has(p.id) and (was[p.id].root as Vector3).distance_to(root_) > 1.0: was.erase(p.id); cuts += 1          # put to another place for a kick-off: a cut, not a movement
	act_ = act + ("/plan" if an.plan.on else "/run" if an.gait.on else "/step" if an.steps.on else "/slide" if an.slide.on else "") + ("" if not halves else "/on the way in or out" if an.behind < 1.0 else "/as worked out" if an.skipped else "/between")
	# A4 joints
	var pel := g[0].inverse(); var che := g[2].inverse(); var sp := pel * g[2]; var up := sp * Vector3.UP
	put("J spine_bend", over(rad_to_deg(atan2(up.z, up.y)), -30, 75), who); put("J spine_side", over(rad_to_deg(atan2(up.x, up.y)), -35, 35), who); put("J spine_twist", over(twist(sp, Vector3.UP), -50, 50), who); var ne := che * g[4]; put("J neck_twist", over(twist(ne, Vector3.UP), -80, 80), who); put("J neck_bend", over(rad_to_deg((ne * Vector3.UP).angle_to(Vector3.UP)), 0, 60), who)
	for k in 2:
		var s := 1.0 if k == 0 else -1.0; var f := Vector3(s, 1, 1); var a := 6 if k == 0 else 10; var l := 13 if k == 0 else 16; var sd := " L" if k == 0 else " R"
		var ua := (che * (gp[a + 1] - gp[a])).normalized() * f; var fa := (che * (gp[a + 2] - gp[a + 1])).normalized() * f; put("J elbow", over(rad_to_deg(ua.angle_to(fa)), 0, 150), who + sd); put("J arm_back", over(rad_to_deg(asin(clampf(-ua.z, -1, 1))), -90, 60), who + sd + " %s" % ua.snapped(Vector3.ONE * .01)); put("J arm_cross", over(rad_to_deg(asin(clampf(-ua.x, -1, 1))), -90, 45), who + sd)
		var th := (pel * (gp[l + 1] - gp[l])).normalized() * f; var sh := (pel * (gp[l + 2] - gp[l + 1])).normalized() * f; var kn := rad_to_deg(th.angle_to(sh)); put("J knee", over(kn, 0, 150), who + sd + " %.0f" % kn); var fl := rad_to_deg(atan2(th.z, -th.y)); put("J hip_flex", over(fl, -35, 130), who + sd + " %.0f" % fl); var ab := rad_to_deg(asin(clampf(th.x, -1, 1))); put("J hip_side", over(ab, -35, 55), who + sd + " %.0f" % ab)
		if kn > 15.0:
			var kb := -(sh - th * sh.dot(th)).normalized(); var to_ := (th * an.rest[l + 1].length() + sh * an.rest[l + 2].length()).normalized(); var r := turned(to_, (kb - to_ * kb.dot(to_)).normalized()); put("J hip_roll", over(r, -50, 60), who + sd + " %.0f" % r)
			var lb := g[l].inverse() * (gp[l + 2] - gp[l + 1]); lb.y = 0.0; put("J knee_hinge", over(rad_to_deg(lb.angle_to(Vector3(0, 0, -1))), 0, 35), who + sd)
		var to := (g[l + 1].inverse() * g[l + 2]) * Vector3(0, 0, 1); put("J ankle_bend", over(rad_to_deg(asin(clampf(to.y, -1, 1))), -60, 40), who + sd + " %.0f" % rad_to_deg(asin(clampf(to.y, -1, 1)))); put("J ankle_turn", over(rad_to_deg(atan2(to.x * s, to.z)), -35, 45) if to.y > -0.9 else 0.0, who + sd + " %.0f" % rad_to_deg(atan2(to.x * s, to.z)))
	# A5 shins, knees, floor
	var gap := 9.0; for i in 5: gap = minf(gap, minf(Animator._near(gp[14].lerp(gp[15], i * 0.25), gp[17], gp[18]), Animator._near(gp[17].lerp(gp[18], i * 0.25), gp[14], gp[15])))
	put("shins", (0.085 * hs - gap) * 100.0, who)
	if p.act == 0 and not p.air and p.vel.length() > 2.0: var fw := Vector3(sin(an.face_now), 0, cos(an.face_now)); put("kneel", 1.0 if minf(gp[14].y, gp[17].y) < 0.16 * p.data.height else 0.0, who); put("trail", 1.0 if maxf((gp[15] - gp[0]).dot(fw), (gp[18] - gp[0]).dot(fw)) < -0.17 * p.data.height else 0.0, who)
	var strike: bool = an.plan.on and an.plan.strike and absf(an.now - an.plan.T) < 0.17
	for k in 2:
		var f := 15 if k == 0 else 18; put("in_ball", -FbFoot.gap(an.model, k, gp[f], g[f], bp) * 100.0 if gp[f].distance_to(bp) < 0.5 else -9.0, who + (" L" if k == 0 else " R") + " at %.3f" % (an.now - an.plan.T if an.plan.on else 0.0))
		if gp[f].y < 0.25:
			var lo := 9.0
			for q: Vector3 in FbFoot.shape(an.model)[k]: lo = minf(lo, gp[f].y + (g[f] * q).y)
			if an.toe_w[k] > 0.5 or gp[f].y < an.model.ankle + 0.02: put("in_floor", -lo * 100.0, who + (" L" if k == 0 else " R"))
		# A2 A3
		if was.has(p.id):
			var o: Dictionary = was[p.id]; var d: Vector3 = gp[f] - o.foot[k]; var ball_ := gp[f] + g[f] * Vector3(0, -an.model.ankle, Gait.BALL); var db: Vector3 = ball_ - o.ball[k]
			if ball_.y < 0.010 and o.ball[k].y < 0.010 and not down:          # on the floor in both pictures; a foot that comes down is 12 mm over it or more
				put("slip", Vector2(db.x, db.z).length() * 1000.0, who + (" L" if k == 0 else " R")); put("jump", Vector2(db.x, db.z).length() * 1000.0, who)
			var rel: float = (d - (root_ - (o.root as Vector3))).length() * 60.0
			if strike and k == an.plan.kick: put("strike", rel, who)
			elif not down: put("quick", rel - 7.5 - 1.6 * p.vel.length(), who + (" L" if k == 0 else " R") + " %.1f m/s" % rel)
	if was.has(p.id):
		var o: Dictionary = was[p.id]
		for b: int in [1, 2, 4, 6, 7, 10, 11]: var q0: Quaternion = o.g[Animator.PAR[b]].inverse() * o.g[b]; put("snap", rad_to_deg(q0.angle_to(g[Animator.PAR[b]].inverse() * g[b])), who + " bone %d" % b)
		put("snap_pelvis", rad_to_deg((o.g[0] as Quaternion).angle_to(g[0])), who); put("hips_down" if down or an.pw > 0.0 and an.plan.floor_ else "hips", ((gp[0] - root_) - (o.hips as Vector3)).length() * 100.0, who)
	# A7 somebody holds him up
	var sole := 9.0; for k in 2: for q: Vector3 in FbFoot.shape(an.model)[k]: sole = minf(sole, (g[15 if k == 0 else 18] * q).y + gp[15 if k == 0 else 18].y)
	var hangs: bool = sole > 0.012 and not p.air and not down and not an.plan.on; hang[p.id] = hang.get(p.id, 0) + 1 if hangs else 0; if not down and not p.air: put("float", hang[p.id], who)
	var feet_ball := []; for k in 2: feet_ball.append(gp[15 if k == 0 else 18] + g[15 if k == 0 else 18] * Vector3(0, -an.model.ankle, Gait.BALL))
	was[p.id] = {"foot": [gp[15], gp[18]], "ball": feet_ball, "root": root_, "g": g.duplicate(), "hips": gp[0] - root_}
	if log_: print("%s  now-T %.3f  gapL %.3f gapR %.3f  yL %.3f yR %.3f hip %.3f  L %.3f R %.3f body %.3f  %s" % [who, an.now - an.plan.T if an.plan.on else 9.0, FbFoot.gap(an.model, 0, gp[15], g[15], bp), FbFoot.gap(an.model, 1, gp[18], g[18], bp), gp[15].y, gp[18].y, gp[0].y, gp[15].x, gp[18].x, p.pos.x, [an.fg.down, an.fg.after.get("t", -1.0), an.gait.on, an.steps.on, an.slide.on]])

var got := []                                # contacts of this tick
func _event(e: Dictionary) -> void: if e.type in ["TOUCH", "PASS", "SHOT", "TRAP", "STEAL"] and e.has("foot") and int(e.foot) != 0: got.append(e)
func contacts(anims: Array, bp: Vector3, tag: String, sim: FbSim) -> void:
	for e: Dictionary in got:
		var an: FbAnimator = anims[e.id]; var k := 1 if int(e.foot) > 0 else 0; var f := 15 if k == 0 else 18; var act: String = FbPlayer.Act.keys()[sim.players[e.id].act]; var gap := FbFoot.gap(an.model, k, an.gp[f], an.g[f], bp) * 100.0
		if act == "BLOCK": continue
		var hs := an.model.height / 1.85; var part: String = "head" if act == "HEADER" else str(sim.players[e.id].info.get("kind", "")) if act == "TRAP" else ""          # the part of him that has to be there instead of a shoe
		if part == "head": gap = (bp.distance_to(an.head_mid()) - 0.112 * hs - FbPitch.R) * 100.0
		elif part == "chest": gap = (bp.distance_to(an.gp[2].lerp(an.gp[3], 0.45)) - 0.125 * hs - FbPitch.R) * 100.0
		elif part == "thigh": var l := 13 if k == 0 else 16; gap = (bp.distance_to(an.gp[l].lerp(an.gp[l + 1], 0.68)) - 0.078 * hs - FbPitch.R) * 100.0
		if part in ["chest", "thigh"]: act += " " + part
		put("touch", absf(gap), "%s %s %s tick %d v%.1f gap %.1f" % [tag, e.type, act, sim.tick, sim.players[e.id].vel.length(), gap]); put("touch " + (act if act != "NONE" else "DRIBBLE"), absf(gap), "%s tick %d gap %.1f" % [tag, sim.tick, gap])
	got.clear()

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var secs := 90; var sd := 5; var scenes := ""; var only := ""
	for x in OS.get_cmdline_user_args():
		var k := x.get_slice("=", 0); var v := x.get_slice("=", 1)
		match k:
			"seconds": secs = int(v)
			"seed": sd = int(v)
			"scenes": scenes = v
			"only": only = v
			"log": log_ = true
			"halves": halves = true
			"why": why = true          # what he was doing in the frames over a limit
	if scenes != "":
		var lib = load(scenes)
		if lib == null or not lib.can_instantiate(): print("FAIL no scenes in " + scenes); quit(1); return
		for n: String in lib.NAMES:
			if only != "" and only != n: continue
			for who in (6 if only == "" else 1):
				var run: Node = lib.make(n, who)
				if run == null or run.get("sim") == null: print("FAIL the scene %s does not start" % n); quit(1); return
				_play(run, "%s" % n, int(lib.NAMES[n]))
	else:
		if not ResourceLoader.exists("res://fb/app/fb_runner.gd"): print("FAIL there is no football simulation yet, and no stand-in was named (scenes=...)"); quit(1); return
		var left := secs * 60; var L := Roster.LIST
		while left > 0: var run: Node = load("res://fb/app/fb_runner.gd").new(); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {}); left -= _play(run, "seed %d" % sd, left); sd += 1
	_report()
## The match drawn by the view itself. The animator's own joints are those of the last time he was worked out: here they are the ones in the picture while somebody looks.
func _drawn(run: Node, tag: String, ticks: int) -> int:
	root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; was.clear(); var v := FbView.new(); root.add_child(v); v.setup(run); v.set_process(false); v.size_ = Vector2(1280, 720); var done := 0
	for i in ticks:
		if run.sim.phase == FbSim.Phase.OVER: break
		run.tick(); run.hold = 0; done += 1; v.draw(1.0 / 60.0)
		for j in v.anims.size():
			var an := v.anims[j]; var c := v.chars[j]; var g := an.g.duplicate(); var gp := an.gp.duplicate(); var tw := an.toe_w.duplicate(); if g.is_empty(): continue
			for b in Animator.NB: var t := c.global_transform * c.skel.get_bone_global_pose(b); an.gp[b] = t.origin; an.g[b] = t.basis.get_rotation_quaternion()
			mute = an.behind <= 0.0 or i <= 20; look(an, run.sim.players[j], v.ball_at, "%s@%d" % [tag, run.sim.tick]); mute = false; an.g = g; an.gp = gp; an.toe_w = tw
	v.free(); run.free(); return maxi(done, 1)
func _play(run: Node, tag: String, ticks: int) -> int:
	if halves: return _drawn(run, tag, ticks)
	root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.happened.connect(_event); was.clear(); got.clear(); var ch := []; var an := []; var done := 0
	for p: FbPlayer in run.sim.players: var c := CharModel.new().build(p.data.id); root.add_child(c); ch.append(c); an.append(FbAnimator.new(c))
	an[0].style = run.get_meta("cheer", "")          # CR-131
	for i in ticks:
		if run.sim.phase == FbSim.Phase.OVER: break
		run.tick(); done += 1; var bp: Vector3 = run.ball_at(1.0)
		for j in ch.size():
			var at: Vector3 = run.pos_of(j, 1.0); var f: float = run.face_of(j, 1.0); ch[j].position = at; ch[j].rotation.y = f; an[j].show(run.sim, run.sim.players[j], at, f, bp, 1.0, 1.0 / 60.0)
			if i > 20: look(an[j], run.sim.players[j], bp, "%s@%d" % [tag, run.sim.tick])
		if i > 20: contacts(an, bp, tag, run.sim)
		else: got.clear()
	for c: Node in ch: c.free()
	run.free(); return maxi(done, 1)
func _report() -> void:
	if not S.has("in_ball"): print("FAIL nothing was measured"); quit(1); return
	for k: String in S:
		if k.begins_with("touch "): print("     %-18s n %4d  median %4.1f cm  p95 %5.1f  max %5.1f  %s" % [k, S[k].size(), pct(k, 0.5), pct(k, 0.95), worst[k][0], worst[k][1]])
	if S.has("touch"): ok(pct("touch", 0.5) <= 6.0 and pct("touch", 0.95) <= 12.0, "A1 the foot is at the ball", "median %.1f cm, worst twentieth %.1f, max %.1f of %d contacts, %s" % [pct("touch", 0.5), pct("touch", 0.95), worst["touch"][0], S["touch"].size(), worst["touch"][1]])
	ok(share("in_ball", 2.0) <= 1.0, "A1 and not inside it", "%.2f %% of the frames deeper than 2 cm, deepest %.1f, %s" % [share("in_ball", 2.0), worst["in_ball"][0], worst["in_ball"][1]])
	ok(pct("slip", 0.95) <= 14.0, "A2 a foot that stands does not slide", "p95 %.1f mm a frame, p99 %.1f, max %.1f %s" % [pct("slip", 0.95), pct("slip", 0.99), worst["slip"][0], worst["slip"][1]])
	ok(share("slip", 60.0) <= 0.10, "A2 nor does it jump to another place", "%.3f %% of the frames further than 60 mm" % share("slip", 60.0))
	ok(share("quick", 0.3) <= 0.1, "A3 feet do not flash", "%.2f %% of the frames too fast; most %s" % [share("quick", 0.3), worst["quick"][1]])
	if S.has("strike"): ok(worst["strike"][0] <= 22.0, "A3 nor does the one that strikes", "%.1f m/s at most %s" % [worst["strike"][0], worst["strike"][1]])
	var out := 0; var kinds := 0
	for k: String in S:
		if not k.begins_with("J "): continue
		kinds += 1; var sh := share(k, 5.0); if sh > 1.0: out += 1
		if sh > 0.2: print("     %-18s %.2f %% of the frames out of range, by %.0f at most: %s" % [k, sh, worst[k][0], worst[k][1]])
	ok(out == 0, "A4 joints a body has", "%d of %d ranges broken in more than 1 %% of the frames" % [out, kinds])
	ok(share("shins", 2.0) <= 0.5, "A5 legs do not pass through each other", "%.2f %% deeper than 2 cm, deepest %.1f %s" % [share("shins", 2.0), worst["shins"][0], worst["shins"][1]])
	if S.has("kneel"): ok(100.0 - share("kneel", -1.0) + share("kneel", 0.5) <= 2.0 and share("trail", 0.5) <= 9.0, "A5 nobody runs on his knees or drags his feet", "%.1f %% and %.1f %% of the running frames %s" % [share("kneel", 0.5), share("trail", 0.5), worst["kneel"][1]])
	if S.has("in_floor"): ok(share("in_floor", 1.5) <= 1.0, "A5 no shoe in the floor", "%.2f %% deeper than 1.5 cm, deepest %.1f %s" % [share("in_floor", 1.5), worst["in_floor"][0], worst["in_floor"][1]])
	ok(share("snap", 32.0) <= 0.05 and share("snap_pelvis", 25.0) <= 0.05 and share("hips", 5.0) <= 0.05 and share("hips_down", 9.0) <= 0.05, "A6 nothing snaps", "joint %.0f deg %s; pelvis %.0f deg %s; hips %.1f cm %s; going down %.1f cm %s" % [worst["snap"][0], worst["snap"][1], worst["snap_pelvis"][0], worst["snap_pelvis"][1], worst["hips"][0], worst["hips"][1], worst["hips_down"][0] if S.has("hips_down") else 0.0, worst["hips_down"][1] if S.has("hips_down") else ""])
	ok(share("float", 9.5) <= 0.05, "A7 nobody hangs in the air", "%.3f %% of the frames after more than 9 without a foot on the floor, longest %d %s" % [share("float", 9.5), int(worst["float"][0]), worst["float"][1]])
	if why:
		for k: String in by: print("     over the limit, %s: %s" % [k, by[k]])
	print("     %d times a player was put to another place: not counted as a movement" % cuts)
	print("fb_anim: %d failed" % bad); quit(1 if bad else 0)
