extends SceneTree
## FB-CAM-01: does the camera show what the player needs? Matches of the real simulation, AI against AI, with the camera told that somebody plays man 0.
## godot --headless --path game -s ../tests/fb_cam.gd [-- matches=3 seed=11 time=60 why]
##   C1 ball and own man (his feet and his head) are both 8 % away from the edges and clear of the thumbs in 97 % of the live ticks
##   C2 the ball is in the picture in 99 % of them
##   C3 it never flips or jumps: its right side stays +x, not faster than 24 m/s
##   C4 the own man is about a fifth of the height of the picture: median 17 % to 27 %
##   C5 after a goal the scorer is in the picture from head to foot, from the goal to the end of his celebration, in 95 % of the ticks
##   C6 at the far touchline and in its corner he is as easy to see as elsewhere (CR-123): with the ball at his foot and the others in front of him he is 21 % of the height on a telephone, 18 % on a tablet, and the middle of him is between 35 % and 55 % from the top
##   C7 and the ball that crosses the pitch at 16 m/s does not jerk the picture: 24 m/s at most as in C3, no change of that faster than 900 m/s2 (0 to 15 m/s in one picture), it turns by 20 degrees a second at most, and his head never gets under the scoreboard
##   C8 with the ball in a near corner the picture moves over and not down: the ground outside the near touchline fills more than 35 % of the height in 1 % of the live ticks at most, and never more than 50 % (CR-152)
##   C9 the moment this was found at: the ball in the near corner under the buttons, his man 16 m away. No more than 40 % of the height is outside, the ball is clear of the thumbs and his man is in the picture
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
			var cheers := 0; var hero := 0; var n := 0; var both := 0; var ball_in := 0; var man_in := 0; var fast := 0.0; var right := 1.0; var tall := PackedFloat32Array(); var far_ := PackedFloat32Array(); var lost := {}; var outside := PackedFloat32Array(); var asp := z.x / z.y; var th := tan(deg_to_rad(FbCamera.FOV * 0.5))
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
					outside.append(empty(c, th))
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
			outside.sort(); var much := 0; for v in outside: much += int(v > 0.35)
			ok(much <= n * 0.01 and outside[-1] <= 0.5, "C8 the picture is not half empty", "%s: more than 35 %% of the height outside in %.2f %% of the ticks; median %.0f %%, most %.0f %%" % [t, 100.0 * much / maxi(n, 1), outside[outside.size() / 2] * 100.0, outside[-1] * 100.0])
			if why: print("     lost: ", lost)
	for z: Vector2 in [Vector2(844, 390), Vector2(1024, 768)]: for side: float in [1.0, -1.0]: _far(z, side)
	for side: float in [1.0, -1.0]: _corner(side)
	print("fb_cam: %d failed" % bad); quit(1 if bad else 0)

## How much of the height, counted from the lower edge in the middle of the picture, is ground outside the near touchline.
func empty(c: Transform3D, th: float) -> float:
	var f := -c.basis.z; var k := (c.origin.y) / maxf(-f.y, 0.01); var x := c.origin.x + f.x * k; var l := c.affine_inverse() * Vector3(x, 0, FbPitch.HALF_W); return clampf((l.y / (-l.z * th) + 1.0) * 0.5, 0.0, 1.0) if l.z < -0.1 else 0.0
## A match that stands still: the men are where the test puts them.
func _place(z: Vector2, side: float) -> Array:
	var L := Roster.LIST; var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 3, {"time": 60.0}); run.sim.phase = FbSim.Phase.LIVE; run.human = 0
	var view := FbView.new(); view.run = run; view.thumb = side; view.size_ = z; root.add_child(view); view.add_child(view.cam); view.set_process(false); for p in run.sim.players: view.chars.append(CharModel.new())
	return [run, view]
func _put(run: FbRunner, view: FbView, i: int, p: Vector2, v := Vector2.ZERO) -> void: run.sim.players[i].pos = p; run.sim.players[i].vel = v; view.chars[i].position = Vector3(p.x, 0, p.y)
func _done(run: FbRunner, view: FbView) -> void:
	for c in view.chars: c.free()
	view.chars.clear(); view.free(); run.free()
## His feet and his head in the picture: -1..1 from the middle, y up.
static func _him(cam: Camera3D, man: Vector3, asp: float) -> Array[Vector2]:
	var th := tan(deg_to_rad(FbCamera.FOV * 0.5)); var o := cam.transform.affine_inverse(); var out: Array[Vector2] = []
	for q: Vector3 in [man, man + Vector3.UP * FbCamera.TALL]: var l := o * q; out.append(Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th)))
	return out
## The ball in the near corner under the buttons, his man far away (CR-152).
func _corner(side: float) -> void:
	var asp := 844.0 / 390.0; var th := tan(deg_to_rad(FbCamera.FOV * 0.5)); var o := _place(Vector2(844, 390), side); var run: FbRunner = o[0]; var view: FbView = o[1]; var k := 0
	for q: Vector2 in [Vector2(-3.4, 3.4), Vector2(11.4, 5.7), Vector2(3.8, -2.6), Vector2(12.2, 5.4), Vector2(9.4, 4.2), Vector2(10.3, 2.4)]: _put(run, view, k, Vector2(q.x * side, q.y)); k += 1
	run.sim.owner = 3; run.sim.last_touch = 3; run.sim.ball.pos = Vector3(12.6 * side, FbPitch.R, 5.8); run.sim.ball.vel = Vector3.ZERO
	for i in 360: view._camera(run.sim, run.sim.ball.pos, 1.0 / 60.0)
	var e := empty(view.cam.transform, th); var l := view.cam.transform.affine_inverse() * run.sim.ball.pos; var b := Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th)); var h := _him(view.cam, view.chars[0].position, asp)
	ok(e <= 0.40 and FbCamera.clear(b, 1.0, side) and absf(h[0].x) < 1.0 and absf(h[1].x) < 1.0 and absf(h[0].y) < 1.0 and absf(h[1].y) < 1.0, "C9 the ball in the corner, his man far away", "buttons %s: %.0f %% outside, the ball at %.2f, %.2f, his man at %.2f, %.2f" % ["right" if side > 0.0 else "left", e * 100.0, b.x, b.y, h[0].x, h[0].y]); _done(run, view)
func _far(z: Vector2, side: float) -> void:
	var asp := z.x / z.y; var t := "%dx%d buttons %s" % [z.x, z.y, "right" if side > 0.0 else "left"]; var least := 0.21 if asp > 1.7 else 0.18; var said := []; var good := true
	for me: Vector2 in [Vector2(-3, -7), Vector2(-6, -7), Vector2(-12, -6.8)]:
		var o := _place(z, side); var run: FbRunner = o[0]; var view: FbView = o[1]; var k := 0
		for q: Vector2 in [Vector2.ZERO, Vector2(5, 2.4), Vector2(8, 5.4), Vector2(2.5, 1.2), Vector2(6, 3.6), Vector2(9, 3)]: _put(run, view, k, me + q); k += 1
		run.sim.owner = 0; run.sim.last_touch = 0; run.sim.ball.pos = Vector3(me.x + 0.5, FbPitch.R, me.y + 0.3); run.sim.ball.vel = Vector3.ZERO
		for i in 360: view._camera(run.sim, run.sim.ball.pos, 1.0 / 60.0)
		var h := _him(view.cam, view.chars[0].position, asp); var tall := (h[1].y - h[0].y) * 0.5; var mid := 0.5 - (h[1].y + h[0].y) * 0.25; good = good and tall >= least and mid >= 0.35 and mid <= 0.55 and FbCamera.clear(h[0], 1.0, side, asp) and FbCamera.clear(h[1], 1.0, side, asp); said.append("at %s %.1f %% tall, %.0f %% from the top" % [me, tall * 100.0, mid * 100.0]); _done(run, view)
	ok(good, "C6 he is easy to see at the far touchline", "%s: %s" % [t, "; ".join(said)])
	var o := _place(z, side); var run: FbRunner = o[0]; var view: FbView = o[1]; var me := Vector2(-2, 5); var b := Vector2(0, 7); var was := Transform3D.IDENTITY; var fast := 0.0; var acc := 0.0; var vel := Vector3.ZERO; var turn := 0.0; var under := 0; var edge := FbCamera.board(asp)
	for i in range(1, 6): _put(run, view, i, Vector2(i * 2.0 - 5.0, 0))
	run.sim.owner = -1; run.sim.last_touch = 0
	for i in 600:          # over to the far touchline, two seconds there, and back; he runs after it
		var v := Vector2(0, -16) if i >= 120 and i < 360 and b.y > -7.0 else Vector2(0, 16) if i >= 360 and b.y < 7.0 else Vector2.ZERO; b += v / 60.0; var go := (b + Vector2(-2, 0) - me).limit_length(0.1); me += go; _put(run, view, 0, me, go * 60.0)
		run.sim.ball.pos = Vector3(b.x, FbPitch.R, b.y); run.sim.ball.vel = Vector3(v.x, 0, v.y); view._camera(run.sim, run.sim.ball.pos, 1.0 / 60.0); var c := view.cam.transform
		if i > 60: fast = maxf(fast, c.origin.distance_to(was.origin) * 60.0); turn = maxf(turn, rad_to_deg(c.basis.z.angle_to(was.basis.z)) * 60.0); var h := _him(view.cam, view.chars[0].position, asp)[1]; under += int(absf(h.x) < edge.x and h.y > edge.y)
		var u := (c.origin - was.origin) * 60.0; if i > 62: acc = maxf(acc, (u - vel).length() * 60.0)
		vel = u; was = c
	ok(fast <= 24.0 and acc <= 900.0 and turn <= 20.0 and under == 0, "C7 a ball across the pitch does not jerk it", "%s: %.1f m/s, %.0f m/s2, %.0f degrees a second at most, %d pictures with his head under the scoreboard" % [t, fast, acc, turn, under]); _done(run, view)
