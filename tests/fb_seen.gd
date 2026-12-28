extends SceneTree
## CR-086: what the player has to see on a telephone, in one match of the real simulation with the real camera (844 x 390 and a tablet of 1024 x 768, buttons on the right and on the left). Light: no batch, no rates of winning or scoring.
## godot --headless --path game -s ../tests/fb_seen.gd [-- seed=11 time=90 why] [close]
##   Without a seed it plays SEEDS, and S1 to S3 hold for each of them: seed 11 alone said 100 % while others had 75 %. close: with FbAI.apart off, as before CR-086, 7.
##   S1 the goal he plays at (both posts and the bar) is in the part of the picture that is free of thumbs while his team has the ball less than 9 m from it or has shot at it
##   S2 no button as FbTouch draws it lies on any part of the mouth of the goal then
##   S4 (CR-209) my own goal, both posts and the bar, is in the picture while the others have the ball less than 9 m from it: 90 % of the time (before: 22 to 58 % on a phone, 5 to 17 % on a tablet)
##   S3 the ball is drawn at least 3.6 % of the height wide in the middle of the match (14 of 390 pixels; a ball of its true size: 11)
const SIZES := [Vector2(844, 390), Vector2(1024, 768)]
const NEAR := 9.0
const SEEDS := [11, 5, 19, 31]
var apart := true
var bad := 0
var why := false                              # says what was the matter in the moments that do not count as seen
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var seeds: Array = SEEDS; var secs := 90.0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("seed="): seeds = [int(x.get_slice("=", 1))]
		elif x.begins_with("time="): secs = float(x.get_slice("=", 1))
		elif x == "why": why = true
		elif x == "close": apart = false
	for sd: int in seeds: for z: Vector2 in SIZES: for side: float in [1.0, -1.0]: _match(sd, secs, side, z)
	print("fb_seen: %d failed" % bad); quit(1 if bad else 0)

static func from_eye(o: Transform3D, p: Vector3) -> float: return (o * p).length()
static func mouth() -> Array[Vector3]:
	var l: Array[Vector3] = []; for z: float in [-FbPitch.POST_Z, FbPitch.POST_Z]: for y: float in [0.0, FbPitch.BAR_Y]: l.append(Vector3(FbPitch.HALF_L, y, z))
	return l
## The buttons and the stick at rest as FbTouch places them on a screen of this size without a notch: [middle, radius] in pixels.
static func buttons(z: Vector2, side: float) -> Array:
	var u := minf(z.y, z.x * 0.46) / 100.0; var l := []
	for b: Array in [[11.5, 16.0, 10.5], [29.6, 11.0, 8.0], [27.0, 30.0, 8.0], [9.5, 37.0, 7.6], [24.0, 47.0, 5.8], [9.5, 54.0, 6.6], [z.x / u - 17.0, 22.0, 9.0]]: var x: float = z.x - b[0] * u; l.append([Vector2(x if side > 0.0 else z.x - x, z.y - b[1] * u), b[2] * u])
	return l
func _match(sd: int, secs: float, side: float, SIZE: Vector2) -> void:
	var circles := buttons(SIZE, side); var free_ := 0; var causes := {}; var from_ := -99; var near_mine := 0; var mine := 0
	var L := Roster.LIST; var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {"time": secs}); run.ai.apart = apart
	var view := FbView.new(); view.run = run; view.thumb = side; view.size_ = SIZE; root.add_child(view); view.add_child(view.cam); view.set_process(false); for p in run.sim.players: view.chars.append(CharModel.new())
	var th := tan(deg_to_rad(FbCamera.FOV * 0.5)); var asp := SIZE.x / SIZE.y; var n := 0; var seen := 0; var in_ := 0; var shot := [0]; var live := 0; var hid := 0; var px := PackedFloat32Array(); var tall := PackedFloat32Array()
	run.happened.connect(func(e: Dictionary) -> void:
		if e.type == "SHOT" and run.sim.players[e.id].team == 0: shot[0] = 45
		elif e.type in ["BLOCK", "INTERCEPT", "STEAL", "TRAP", "WALL", "GOAL", "KICKOFF"]: shot[0] = 0)
	while run.sim.phase != FbSim.Phase.OVER and run.sim.tick < 60 * 300:
		run.tick(); var s := run.sim; var bp: Vector3 = run.ball_at(1.0); shot[0] = maxi(shot[0] - 1, 0)
		for i in 6: view.chars[i].position = run.pos_of(i, 1.0)
		run.human = 0; view._camera(s, bp, 1.0 / 60.0); run.human = -1; if s.phase != FbSim.Phase.LIVE: continue
		var o := view.cam.transform.affine_inverse(); var at := func(q: Vector3) -> Vector2: var l := o * q; return Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th)) if l.z < -0.1 else Vector2(9, 9)
		live += 1; px.append(FbBallView.size_at(from_eye(o, bp)) / (-(o * bp).z * th) * SIZE.y); var man := view.chars[0].position; tall.append(((at.call(man + Vector3.UP * FbCamera.TALL) as Vector2).y - (at.call(man) as Vector2).y) * 50.0)
		var from := view.cam.position; var hidden := false
		for i in 6: var q := view.chars[i].position; var d := bp - from; var k := clampf((q - from).dot(Vector3(d.x, 0, d.z)) / Vector3(d.x, 0, d.z).length_squared(), 0.0, 0.985); var w := from + d * k; hidden = hidden or Vector2(w.x - q.x, w.z - q.z).length() < 0.17 and w.y < q.y + 1.75
		hid += int(hidden)
		if s.owner >= 0 and s.players[s.owner].team == 1 and bp.distance_to(Vector3(-FbPitch.HALF_L, 0, 0)) < NEAR:
			near_mine += 1; mine += int(mouth().all(func(q: Vector3) -> bool: var p: Vector2 = at.call(Vector3(-q.x, q.y, q.z)); return absf(p.x) < 1.0 and absf(p.y) < 1.0))
		if shot[0] > 0 or s.owner >= 0 and s.players[s.owner].team == 0 and bp.distance_to(Vector3(FbPitch.HALF_L, 0, 0)) < NEAR:
			n += 1; var clear := true; var inside := true
			for q in mouth(): var p: Vector2 = at.call(q); clear = clear and FbCamera.clear(p, 1.0, side, asp); inside = inside and absf(p.x) < 1.0 and absf(p.y) < 1.0
			seen += int(clear); in_ += int(inside); var none := inside
			if s.tick - from_ > 1 and why: print("     from tick %d: ball %s, own man %s, %s" % [s.tick, FbPitch.flat(bp).snappedf(0.1), FbPitch.flat(man).snappedf(0.1), "after a shot" if shot[0] > 0 else "with the ball"])
			from_ = s.tick
			if not clear: var c := "ball and own man do not fit" if not view.cam.fits else "the goal does not fit with them" if not view.cam.room_for else "on the way (aimed %d of 10)" % int(view.cam.aimed * 10.0) if view.cam.aimed < 1.0 else "follows late"; causes[c] = causes.get(c, 0) + 1
			if not clear and why: print("     tick %d late: at %s wants %s, %.1f m wants %.1f, corners %s" % [s.tick, view.cam.at.snappedf(0.1), (view.cam.look.at as Vector3).snappedf(0.1), view.cam.dist, view.cam.look.dist, mouth().map(func(q: Vector3) -> Vector2: return (at.call(q) as Vector2).snappedf(0.01))])
			for a in 5: for b in 4: var p: Vector2 = at.call(Vector3(FbPitch.HALF_L, FbPitch.BAR_Y * b / 3.0, lerpf(-FbPitch.POST_Z, FbPitch.POST_Z, a / 4.0))); var w := Vector2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5) * SIZE; for c: Array in circles: none = none and w.distance_to(c[0]) > c[1]
			free_ += int(none)
	px.sort(); tall.sort(); var t := "seed %d, %dx%d buttons %s" % [sd, SIZE.x, SIZE.y, "right" if side > 0.0 else "left"]
	ok(seen >= n * 0.85, "S1 the goal is in the free part", "%s: %.1f %% of %d ticks near it or after a shot (in the picture at all: %.1f %%)" % [t, 100.0 * seen / maxi(n, 1), n, 100.0 * in_ / maxi(n, 1)])
	ok(free_ >= n * 0.95, "S2 no button lies on the goal", "%s: %.1f %%" % [t, 100.0 * free_ / maxi(n, 1)])
	ok(mine >= near_mine * 0.90, "S4 my own goal is in the picture", "%s: %.1f %% of %d ticks" % [t, 100.0 * mine / maxi(near_mine, 1), near_mine])
	ok(px[px.size() / 2] >= SIZE.y * 0.036, "S3 the ball is easy to find", "%s: %.1f of %d pixels wide" % [t, px[px.size() / 2], SIZE.y])
	print("     %s: %d live ticks; own man %.1f %% of the height; a body stands before the ball in %.1f %%" % [t, live, tall[tall.size() / 2], 100.0 * hid / maxi(live, 1)])
	if why: print("     why not: ", causes)
	for c in view.chars: c.free()
	view.chars.clear(); view.free(); run.free()
