extends SceneTree
## CR-086: what the player has to see on a telephone, in one match of the real simulation with the real camera (844 x 390, buttons on the right and on the left). Light: no batch, no rates of winning or scoring.
## godot --headless --path game -s ../tests/fb_seen.gd [-- seed=11 time=90]
##   S1 the goal he plays at (both posts and the bar) is clear of the buttons while his team has the ball less than 9 m from it or has shot at it
const SIZE := Vector2(844, 390)
const NEAR := 9.0
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var sd := 11; var secs := 90.0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("seed="): sd = int(x.get_slice("=", 1))
		elif x.begins_with("time="): secs = float(x.get_slice("=", 1))
	for side: float in [1.0, -1.0]: _match(sd, secs, side)
	print("fb_seen: %d failed" % bad); quit(1 if bad else 0)

static func mouth() -> Array[Vector3]:
	var l: Array[Vector3] = []; for z: float in [-FbPitch.POST_Z, FbPitch.POST_Z]: for y: float in [0.0, FbPitch.BAR_Y]: l.append(Vector3(FbPitch.HALF_L, y, z))
	return l
func _match(sd: int, secs: float, side: float) -> void:
	var L := Roster.LIST; var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {"time": secs})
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
		live += 1; px.append(FbPitch.R / (-(o * bp).z * th) * SIZE.y); var man := view.chars[0].position; tall.append(((at.call(man + Vector3.UP * FbCamera.TALL) as Vector2).y - (at.call(man) as Vector2).y) * 50.0)
		var from := view.cam.position; var hidden := false
		for i in 6: var q := view.chars[i].position; var d := bp - from; var k := clampf((q - from).dot(Vector3(d.x, 0, d.z)) / Vector3(d.x, 0, d.z).length_squared(), 0.0, 0.985); var w := from + d * k; hidden = hidden or Vector2(w.x - q.x, w.z - q.z).length() < 0.17 and w.y < q.y + 1.75
		hid += int(hidden)
		if shot[0] > 0 or s.owner >= 0 and s.players[s.owner].team == 0 and bp.distance_to(Vector3(FbPitch.HALF_L, 0, 0)) < NEAR:
			n += 1; var clear := true; var inside := true
			for q in mouth(): var p: Vector2 = at.call(q); clear = clear and FbCamera.clear(p, 1.0, side) or false; inside = inside and absf(p.x) < 1.0 and absf(p.y) < 1.0
			seen += int(clear); in_ += int(inside)
	px.sort(); tall.sort(); var t := "buttons %s" % ["right" if side > 0.0 else "left"]
	ok(seen >= n * 0.85, "S1 the goal is clear of the buttons", "%s: %.1f %% of %d ticks near it or after a shot (in the picture at all: %.1f %%)" % [t, 100.0 * seen / maxi(n, 1), n, 100.0 * in_ / maxi(n, 1)])
	print("     %s: %d live ticks; ball %.1f pixels wide in the middle, of 390; own man %.1f %% of the height; a body stands before the ball in %.1f %%" % [t, live, px[px.size() / 2], tall[tall.size() / 2], 100.0 * hid / maxi(live, 1)])
	for c in view.chars: c.free()
	view.chars.clear(); view.free(); run.free()
