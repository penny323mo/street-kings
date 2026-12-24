extends SceneTree
## FB-CAM-01: does the camera show what the player needs? Matches of the real simulation, AI against AI, with the camera told that somebody plays man 0.
## godot --headless --path game -s ../tests/fb_cam.gd [-- matches=3 seed=11 time=60 why]
##   C1 ball and own man (his feet and his head) are both 8 % away from the edges and clear of the thumbs in 97 % of the live ticks
##   C2 the ball is in the picture in 99 % of them
##   C3 it never flips or jumps: its right side stays +x, not faster than 24 m/s
##   C4 the own man is about a fifth of the height of the picture: median 17 % to 27 %
##   C5 after a goal the scorer is in the picture from head to foot, from the goal to the end of his celebration, in 95 % of the ticks
const SIZES := [Vector2(844, 390), Vector2(932, 430)]
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var matches := 3; var sd := 11; var secs := 60.0; var why := false
	for x in OS.get_cmdline_user_args():
		var v := x.get_slice("=", 1)
		match x.get_slice("=", 0):
			"matches": matches = int(v)
			"seed": sd = int(v)
			"time": secs = float(v)
			"why": why = true
	if not ResourceLoader.exists("res://fb/app/fb_runner.gd"): print("FAIL there is no football simulation yet"); quit(1); return
	var L := Roster.LIST
	for z: Vector2 in SIZES:
		for side: float in [1.0, -1.0]:
			var cheers := 0; var hero := 0; var n := 0; var both := 0; var ball_in := 0; var man_in := 0; var fast := 0.0; var right := 1.0; var tall := PackedFloat32Array(); var far_ := PackedFloat32Array(); var lost := {}; var asp := z.x / z.y; var th := tan(deg_to_rad(FbCamera.FOV * 0.5))
			for m in matches:
				var run: Node = load("res://fb/app/fb_runner.gd").new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd + m, {"time": secs})
				var view := FbView.new(); view.run = run; view.thumb = side; view.size_ = z; root.add_child(view); view.add_child(view.cam); view.set_process(false)
				for p in run.sim.players: view.chars.append(CharModel.new())
				run.happened.connect(func(e: Dictionary) -> void:          # as FbView does it on these events
					if e.type == "GOAL": view.goal_t = 0.0; view.scorer = e.id if not e.get("own", false) else -1; view.cam.push_in(Vector3(run.sim.ball.pos.x, 0.9, run.sim.ball.pos.z * 0.6), 1.0)
					elif e.type == "KICKOFF": view.scorer = -1)
				var was := Vector3.INF
				while run.sim.phase != FbSim.Phase.OVER and run.sim.tick < 60 * 400:
					run.tick(); var bp: Vector3 = run.ball_at(1.0)
					for i in view.chars.size(): view.chars[i].position = run.pos_of(i, 1.0)
					run.human = 0; view._camera(run.sim, bp, 1.0 / 60.0); run.human = -1
					var c := view.cam.transform; right = minf(right, c.basis.x.x)
					if was != Vector3.INF: fast = maxf(fast, was.distance_to(c.origin) * 60.0)
					if why and was != Vector3.INF and was.distance_to(c.origin) * 60.0 > 24.0: print("     fast: %.0f m/s, tick %d, phase %d, %.2f s after a goal" % [was.distance_to(c.origin) * 60.0, run.sim.tick, run.sim.phase, view.cam.push_t])
					was = c.origin
					if run.sim.phase == FbSim.Phase.GOAL and view.scorer >= 0:
						var h: Vector3 = view.chars[view.scorer].position; var in_ := true; view.goal_t += 1.0 / 60.0
						for y: float in [0.0, FbCamera.TALL]: var l := c.affine_inverse() * (h + Vector3(0, y, 0)); in_ = in_ and l.z < -0.1 and absf(l.x) < -l.z * th * asp and absf(l.y) < -l.z * th
						cheers += 1; hero += int(in_)
					if run.sim.phase != FbSim.Phase.LIVE: continue
					var man: Vector3 = view.chars[0].position; var pts: Array[Vector2] = []
					for q: Vector3 in [bp, man, man + Vector3.UP * FbCamera.TALL]: var l := c.affine_inverse() * q; pts.append(Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th)) if l.z < -0.1 else Vector2(9, 9))
					n += 1; var b_ok := FbCamera.clear(pts[0], 1.0, side); var m_ok := FbCamera.clear(pts[1], 1.0, side) and FbCamera.clear(pts[2], 1.0, side); both += int(b_ok and m_ok); man_in += int(m_ok); ball_in += int(absf(pts[0].x) < 1.0 and absf(pts[0].y) < 1.0)
					tall.append((pts[2].y - pts[1].y) * 0.5); far_.append(view.cam.dist)
					if not (b_ok and m_ok): var k := "%s%s, %s, %d m apart" % ["ball " if not b_ok else "", "man" if not m_ok else "", "no room for both" if not view.cam.fits else "late", int(Vector2(man.x - bp.x, man.z - bp.z).length() / 5.0) * 5]; lost[k] = int(lost.get(k, 0)) + 1
				for c in view.chars: c.free()
				view.chars.clear(); view.free(); run.free()
			tall.sort(); far_.sort(); var t := "%dx%d buttons %s" % [z.x, z.y, "right" if side > 0.0 else "left"]
			ok(both >= n * 0.97, "C1 ball and own man free of thumbs", "%s: %.1f %% of %d live ticks (own man alone %.1f %%)" % [t, 100.0 * both / maxi(n, 1), n, 100.0 * man_in / maxi(n, 1)])
			ok(ball_in >= n * 0.99, "C2 the ball is in the picture", "%s: %.2f %%" % [t, 100.0 * ball_in / maxi(n, 1)])
			ok(right > 0.9 and fast <= 24.0, "C3 no flip, no jump", "%s: right side %.2f at least, %.1f m/s at most" % [t, right, fast])
			ok(tall[tall.size() / 2] >= 0.17 and tall[tall.size() / 2] <= 0.27, "C4 how tall he is", "%s: median %.1f %% of the height, worst twentieth %.1f %%; camera %.1f m, at most %.1f" % [t, tall[tall.size() / 2] * 100.0, tall[tall.size() / 20] * 100.0, far_[far_.size() / 2], far_[-1]])
			ok(cheers > 0 and hero >= cheers * 0.95, "C5 the scorer is in the picture when he has scored", "%s: %.1f %% of %d ticks" % [t, 100.0 * hero / maxi(cheers, 1), cheers])
			if why: print("     lost: ", lost)
	print("fb_cam: %d failed" % bad); quit(1 if bad else 0)
