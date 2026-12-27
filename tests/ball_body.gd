extends SceneTree
## A ball nobody holds does not go through anybody (CR-046). godot --headless --path game -s ../tests/ball_body.gd [-- seed] [list]
## The ball as it is drawn against the drawn legs, trunk and head, tick by tick, while nobody holds it; a visit is one ball in one man without a break; 5 matches.
## D1 few visits deeper than 6 cm. D2 where it comes off a man there is a man. D3 it is never drawn far from where it is. D4 the throw back to the start does not hold up play.
## B1 it is as big on the picture as in the simulation. D5 a dunker keeps his head out of the net. D6 nobody stands or walks in a crouch while play is dead.
const PART := [[13, 14, 0.080, "thigh"], [16, 17, 0.080, "thigh"], [14, 15, 0.055, "shin"], [17, 18, 0.055, "shin"], [0, 3, 0.125, "trunk"], [4, 4, 0.10, "head"]]
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func at(l: Array, q: float) -> float: l.sort(); return l[mini(int(l.size() * q), l.size() - 1)] if l.size() else -1.0
## Free space between the ball and the drawn man, arms and feet too.
func near(an: Animator, b: Vector3) -> float:
	var best := 9.0; var hs: float = an.model.height / 1.85
	for q: Array in PART + [[5, 6, 0.05, ""], [6, 7, 0.045, ""], [7, 8, 0.04, ""], [9, 10, 0.05, ""], [10, 11, 0.045, ""], [11, 12, 0.04, ""], [15, 15, 0.06, ""], [18, 18, 0.06, ""]]:
		var c := Geometry3D.get_closest_point_to_segment(b, an.gp[q[0]], an.gp[q[1]]) if q[0] != q[1] else an.gp[q[0]]
		best = minf(best, b.distance_to(c) - q[2] * hs - Court.R)
	return best
func _init() -> void: _go.call_deferred()
## B1 it is drawn as big as it is, from near and from far (CR-145).
func _true_size(v: MatchView) -> void:
	var m: ShaderMaterial = v.ball.material_override; var e: ShaderMaterial = m.next_pass; var b: SphereMesh = v.ball.mesh
	ok(is_equal_approx(b.radius, Court.R) and v.ball.scale.is_equal_approx(Vector3.ONE) and not m.shader.code.contains("grow"), "B1 the ball is as big as it is", str(b.radius))
	ok(e.get_shader_parameter("grow") == null and e.get_shader_parameter("wide") == null and e.next_pass == null and v.ball_through.material_override.get_shader_parameter("grow") == null, "B1 one thin line round it, and the disc does not grow")
func _go() -> void:
	var a_ := OS.get_cmdline_user_args(); var from := int(a_[0]) if a_.size() and a_[0] != "list" else 1; var L := Roster.LIST; var visits := []; var cur := {}; var free := 0; var gaps := []; var hits := []; var ticks := {}; var dead := 0; var live := 0; var checks := 0; var was := 0; var side := []; var dunk := []; var stood := []; var hung := {}
	for s in 5:
		var l := L.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s + from]) < hash([y.id, s + from]))
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 1700 + s + from); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false); cur.clear(); var ev := []; run.happened.connect(func(e: Dictionary) -> void: ev.append(e))
		if s == 0: _true_size(v)
		for i in 6000:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; ev.clear(); run.tick(); v._process(1.0 / 60.0); var m := run.sim
			var ball: Vector3 = v.ball.position; dead += int(m.phase != MatchSim.Phase.LIVE); live += int(m.phase == MatchSim.Phase.LIVE); checks += int(m.phase == MatchSim.Phase.LIVE and was != MatchSim.Phase.LIVE); was = m.phase
			for p in m.players:
				var an: Animator = v.anims[p.id]; var up_: bool = p.act == PlayerSim.Act.DUNK and p.info.has("hang")
				if up_ and not hung.get(p.id, false): dunk.append(Vector2(an.gp[4].x, an.gp[4].z).length())
				hung[p.id] = up_
				if m.phase == MatchSim.Phase.DEAD and m.phase_t > 40 and p.act == PlayerSim.Act.NONE and not p.air and p.vel.length() < 0.5 and p.ground > 60: stood.append((an.gp[0].y - p.y) / p.data.height)
			if m.owner >= 0: visits.append_array(cur.values()); cur.clear(); continue
			free += 1; if v.get("path") != null and v.path.off.length() > 0.02: side.append(v.path.off.length())
			var where: String = MatchSim.Phase.keys()[m.phase] + " " + ("TOSSED" if m.tossed else MatchSim.B.keys()[m.bstate]); ticks[where] = ticks.get(where, 0) + 1
			for e: Dictionary in ev:
				if e.type == "BODY": hits.append(e.v); gaps.append(near(v.anims[e.who], m.ball.pos)); if "list" in a_: print("  hit s%d t%d %s %s v %.1f ball %.2f gap %.0f cm" % [s, m.tick, m.players[e.who].data.id, PlayerSim.Act.keys()[m.players[e.who].act], e.v, m.ball.pos.y, gaps[-1] * 100.0])
			for p in m.players:
				var an: Animator = v.anims[p.id]; var hs: float = p.data.height / 1.85; var deep := 0.0; var part := ""
				if absf(ball.x - p.pos.x) + absf(ball.z - p.pos.y) < 2.0:
					for q: Array in PART:
						var c := Geometry3D.get_closest_point_to_segment(ball, an.gp[q[0]], an.gp[q[1]]) if q[0] != q[1] else an.gp[q[0]] + an.g[q[0]] * Vector3(0, 0.09 * hs, 0)
						var d: float = q[2] * hs + Court.R - ball.distance_to(c)
						if d > deep: deep = d; part = q[3]
				if deep > 0.0:
					var k: Dictionary = cur.get(p.id, {}); if k.is_empty(): k = {"deep": 0.0, "n": 0, "part": "", "st": "TOSSED" if m.tossed else MatchSim.B.keys()[m.bstate], "ph": MatchSim.Phase.keys()[m.phase], "act": PlayerSim.Act.keys()[p.act], "s": s, "tick": m.tick, "who": p.data.id, "air": p.air, "role": "picker" if p.id == m.picker and m.tossed and m.phase != MatchSim.Phase.LIVE else "starter" if p == m.handler(m.offense) or p == m.handler(m.next_offense) else "other", "real": "%s age %d" % [MatchSim.B.keys()[m.bstate], m.free_age], "y": m.ball.pos.y}; cur[p.id] = k
					k.n += 1; if deep > k.deep: k.deep = deep; k.part = part
				elif cur.has(p.id): visits.append(cur[p.id]); cur.erase(p.id)
		v.free(); run.free()
	var by := {}
	for k: Dictionary in visits:
		var key := "%s %s %s" % [k.ph, k.st, k.part]; if not by.has(key): by[key] = []
		by[key].append(k.deep)
		if "list" in a_ and k.deep > 0.06: print("  s%d t%d %s %s %s %s %s air %s deep %.0f cm, %d ticks, ball at %.2f %s %s" % [k.s, k.tick, k.who, k.act, k.ph, k.st, k.part, k.air, k.deep * 100.0, k.n, k.y, k.role, k.real])
	for key: String in by: print("  %-26s n %3d  deep %3d  p50 %4.1f  max %4.1f cm" % [key, by[key].size(), by[key].filter(func(x: float) -> bool: return x > 0.06).size(), at(by[key], 0.5) * 100.0, by[key][-1] * 100.0])
	print("  hits %d, gap to the drawn man p50 %.1f p90 %.1f max %.1f cm" % [hits.size(), at(gaps, 0.5) * 100.0, at(gaps, 0.9) * 100.0, at(gaps, 1.0) * 100.0])
	print("  free ticks by state: ", ticks)
	print("  dead %.2f s for each play; ball drawn aside in %d ticks, p50 %.0f p90 %.0f max %.0f cm" % [dead / 60.0 / maxi(checks, 1), side.size(), at(side, 0.5) * 100.0, at(side, 0.9) * 100.0, at(side, 1.0) * 100.0])
	var deep := visits.filter(func(k: Dictionary) -> bool: return k.deep > 0.06).size(); var wait := dead / 60.0 / maxi(checks, 1)
	ok(free > 3000 and deep <= 8, "D1 the ball goes round people", "%d times deeper than 6 cm in %d ticks (rc.25: about 69)" % [deep, free])
	ok(at(gaps, 1.0) <= 0.20, "D2 it comes off a body, not off the air", "%d touches, at most %.0f cm from the man" % [gaps.size(), at(gaps, 1.0) * 100.0])
	ok(at(side, 1.0) <= 0.33 and at(side, 0.9) <= 0.20, "D3 it is drawn near where it is", "aside by %.0f cm (p90), %.0f at most" % [at(side, 0.9) * 100.0, at(side, 1.0) * 100.0])
	ok(checks > 10 and wait <= 2.1, "D4 play goes on soon", "%.2f s dead for each play" % wait)
	ok(dunk.size() > 3 and at(dunk, 0.1) >= 0.30, "D5 the head stays out of the net", "%.2f m from the middle of the ring (p10), %.2f (median) of %d dunks" % [at(dunk, 0.1), at(dunk, 0.5), dunk.size()])
	ok(stood.size() > 60 and at(stood, 0.5) >= 0.48, "D6 they stand up when play is dead", "hips at %.2f of the height (median) in %d ticks" % [at(stood, 0.5), stood.size()])
	print("visits %d, free ticks %d" % [visits.size(), free]); print("ball_body: %d failed" % bad); quit(int(bad > 0))
