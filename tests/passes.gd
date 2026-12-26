extends SceneTree
## Passes as they look in matches (CR-041): the hand that throws goes after the ball. godot --headless --path game -s ../tests/passes.gd [-- seed]
## P1 arm: how straight the throwing arm is (shoulder to wrist, share of its length) 3 and 6 steps of 1/60 s after the release. P2 aim: the angle between that arm and the way the ball left. P3: a hand never jumps.
## P4: a man who brakes has one foot in front of him and the other under or behind him; with both together in front he looks as if he sat on a chair that is not there.
const ARM := 0.88
const AIM := 18.0
const SIT := 0.6                            # % of the braking ticks
const JUMP := 0.24                          # m in one step, seen from the hips: 14 m/s, the hand of a man who throws hard
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func med(l: Array) -> float: l.sort(); return l[l.size() / 2] if l.size() else -1.0
func p95(l: Array) -> float: l.sort(); return l[int(l.size() * 0.95)] if l.size() else -1.0
func _init() -> void: _go.call_deferred()
func _go() -> void:
	seed(37); var a_ := OS.get_cmdline_user_args(); var from := int(a_[0]) if a_.size() else 1; var L := Roster.LIST; var T := {}; var jump := []; var stop := 0; var sit := 0
	for s in 6:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], from + s); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false); var rel := {}; var held := {}; var was := {}; var last := {}
		for i in 6000:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); v._process(1.0 / 60.0); var m := run.sim
			for p in m.players:
				var dv: Vector2 = p.vel - last.get(p.id, p.vel); last[p.id] = p.vel; var sp := p.vel.length()
				if sp > 1.0 and not p.air and dv.dot(p.vel) / sp * 60.0 < -3.5 and p.act in [PlayerSim.Act.NONE, PlayerSim.Act.PASS, PlayerSim.Act.CATCH] and p.vel.dot(p.fwd()) > sp * 0.8:
					var g: Animator = v.anims[p.id]; var d3 := Vector3(p.vel.x, 0, p.vel.y) / sp; var a0 := (g.gp[15] - g.gp[0]).dot(d3); var a1 := (g.gp[18] - g.gp[0]).dot(d3); stop += 1; sit += int(minf(a0, a1) > 0.20 and absf(a0 - a1) < 0.16)
				if p.act != PlayerSim.Act.PASS: rel.erase(p.id); held.erase(p.id); was.erase(p.id); continue
				var an: Animator = v.anims[p.id]; var hands := []
				for k in 2: hands.append(an.gp[8 if k == 0 else 12] - an.gp[0])
				if was.has(p.id): for k in 2: jump.append((hands[k] as Vector3).distance_to(was[p.id][k]))
				was[p.id] = hands
				if m.owner == p.id: held[p.id] = true; continue
				if not held.has(p.id): continue
				if not rel.has(p.id): rel[p.id] = [m.tick, m.ball.vel.normalized()]
				var dt: int = m.tick - rel[p.id][0]; if dt != 3 and dt != 6: continue
				var st: String = p.info.get("st", "chest"); var sd: float = p.info.get("s", 1.0); var row: Array = T.get_or_add(st, {}).get_or_add(dt, [[], []])
				for k in 2:
					var sg := -1.0 if k == 0 else 1.0; if st in ["one", "nolook"] and sg != sd or st == "behind" and sg == sd: continue          # behind the back it is the far hand
					var sh: int = 6 if k == 0 else 10; var d: Vector3 = an.gp[sh + 2] - an.gp[sh]; row[0].append(d.length() / (an.rest[sh + 1].length() + an.rest[sh + 2].length())); row[1].append(rad_to_deg(d.angle_to(rel[p.id][1])))
		v.free(); run.free()
	for st: String in ["chest", "one", "over", "nolook", "behind"]:
		if not T.has(st) or not T[st].has(6): ok(st in ["behind", "nolook"], "%s: seen" % st, "none in these matches"); continue
		var r3: Array = T[st][3]; var r6: Array = T[st][6]; var free: bool = st == "behind"          # behind the back the arm stays bent round him
		if free: print("---- %s: the arm stays bent round him, not judged  %.2f of its length, %d arms" % [st, med(r6[0]), r6[0].size()]); continue
		ok(med(r3[0]) >= ARM and med(r6[0]) >= ARM, "P1 %s: the arm goes out after the ball" % st, "%.2f and %.2f of its length (medians, %d arms)" % [med(r3[0]), med(r6[0]), r3[0].size()])
		ok(med(r3[1]) <= AIM and med(r6[1]) <= AIM, "P2 %s: it points where the ball goes" % st, "%.0f and %.0f degrees off" % [med(r3[1]), med(r6[1])])
	ok(p95(jump) <= JUMP, "P3 no hand jumps", "p95 %.3f m, most %.3f" % [p95(jump), jump.max()]); ok(100.0 * sit / maxi(stop, 1) <= SIT, "P4 he does not sit when he stops", "%.1f %% of %d braking ticks" % [100.0 * sit / maxi(stop, 1), stop])
	print("passes: %d failed" % bad); quit(int(bad > 0))
