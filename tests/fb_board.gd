extends SceneTree
## CR-086: the scoreboard at the top edge does not cut the men at the far side. The real camera on short matches played by the computer, no picture is drawn.
## godot --headless --path game -s ../tests/fb_board.gd [-- seed=11 time=60 why]
##   B1 who matters, a man within 8.5 m of the ball or the player's own man: the board, or the lesson to the left of it while one is there, covers something of him 2 % of the time at most
##      The lessons are those of somebody who plays for the first time, FbTips itself says when; the strip is where FbHud._lesson draws it.
##   B2 the ball is under the board 0.5 % of the time at most
##   B3 the same men are not cut at the lower edge instead: their feet are out of the picture 3 % of the time at most
##   Anybody else is only printed: a man far from the play may stand under it, the camera does not leave the ball for him.
const SEEDS := [11, 5]
const SIZES := [Vector2(844, 390), Vector2(1024, 768)]
const NEAR := 8.5
var bad := 0; var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var seeds: Array = SEEDS; var secs := 60.0
	for x in OS.get_cmdline_user_args():
		if x.begins_with("seed="): seeds = [int(x.get_slice("=", 1))]
		elif x.begins_with("time="): secs = float(x.get_slice("=", 1))
		elif x == "why": why = true
	for sd: int in seeds: for z: Vector2 in SIZES: for side: float in [1.0, -1.0]: _match(sd, secs, side, z)
	print("fb_board: %d failed" % bad); quit(int(bad > 0))
## The board as FbHud._score draws it, in -1..1 from the middle, y up. The screen is stretched from 1280 x 720, the longer side grows; no notch.
static func board(z: Vector2) -> Rect2:
	var k := minf(z.x / 1280.0, z.y / 720.0); var s := z / k; return Rect2(-268.0 / (s.x * 0.5), 1.0 - 68.0 / (s.y * 0.5), 536.0 / (s.x * 0.5), 68.0 / (s.y * 0.5))
## The strip of a lesson, in the same measure: from the button at the left to the board.
static func strip(z: Vector2, id: String) -> Rect2:
	var k := minf(z.x / 1280.0, z.y / 720.0); var s := z / k; var say := FbTips.words(id, "touch"); var from := 18.0 + 52.0 + 8.0; var room := s.x / 2 - 268.0 - 4.0 - from; var ls := Tips.lines(say, room - 104.0)
	var w := minf(room, Tips.wide(say) if ls.size() == 1 else ls.reduce(func(a: float, l: String) -> float: return maxf(a, Kit.width(l, 17)), 0.0) + 104.0)
	return Rect2(from / (s.x * 0.5) - 1.0, 1.0 - 63.0 / (s.y * 0.5), w / (s.x * 0.5), 63.0 / (s.y * 0.5))
func _match(sd: int, secs: float, side: float, z: Vector2) -> void:
	var L := Roster.LIST; var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {"time": secs})
	var view := FbView.new(); view.run = run; view.thumb = side; view.size_ = z; root.add_child(view); view.add_child(view.cam); view.set_process(false); for p in run.sim.players: view.chars.append(CharModel.new())
	var th := tan(deg_to_rad(FbCamera.FOV * 0.5)); var asp := z.x / z.y; var b := board(z); var live := 0; var cut := 0; var far_ := 0; var ball := 0; var low := 0; var from_ := -99; var tips := FbTips.new({}); var told := 0; var by_strip := 0
	run.happened.connect(func(e: Dictionary) -> void: tips.heard(e, 0))
	while run.sim.phase != FbSim.Phase.OVER and run.sim.tick < 60 * 300:
		run.tick(); var s := run.sim; var bp: Vector3 = run.ball_at(1.0)
		for i in 6: view.chars[i].position = run.pos_of(i, 1.0)
		var shown := strip(z, tips.now.id) if not tips.now.is_empty() else Rect2(); view.cam.strip = Vector2(shown.position.x, shown.end.x)          # as FbMatch does
		run.human = 0; view._camera(s, bp, 1.0 / 60.0); run.human = -1; tips.step(1.0 / 60.0, FbInput.role(s, 0), FbInput.best(s, 0), s.live()); if s.phase != FbSim.Phase.LIVE: continue
		live += 1; var o := view.cam.transform.affine_inverse(); var at := func(q: Vector3) -> Vector2: var l := o * q; return Vector2(l.x / (-l.z * th * asp), l.y / (-l.z * th)) if l.z < -0.1 else Vector2(9, 9)
		var near := false; var other := false; var plate := strip(z, tips.now.id) if not tips.now.is_empty() else Rect2(); told += int(not tips.now.is_empty()); var under := false
		for i in 6:
			var q := view.chars[i].position; var foot: Vector2 = at.call(q); var head: Vector2 = at.call(q + Vector3.UP * FbCamera.TALL); var half := (head.y - foot.y) * 0.13 / asp
			var on_board := head.x + half > b.position.x and head.x - half < b.end.x and head.y > b.position.y and foot.y < 1.0
			var on_strip := plate.size.x > 0.0 and head.x + half > plate.position.x and head.x - half < plate.end.x and head.y > plate.position.y and foot.y < 1.0
			if on_strip and not on_board and (i == 0 or Vector2(q.x - bp.x, q.z - bp.z).length() < NEAR): under = true
			if on_board or on_strip:
				if i == 0 or Vector2(q.x - bp.x, q.z - bp.z).length() < NEAR: near = true; if why and s.tick - from_ > 20: print("     tick %d: man %d at %s, head %.2f feet %.2f, ball %s, %.1f m" % [s.tick, i, FbPitch.flat(q).snappedf(0.1), head.y, foot.y, FbPitch.flat(bp).snappedf(0.1), view.cam.dist])
				if near: from_ = s.tick
				else: other = true
		for i in 6: var q := view.chars[i].position; var foot: Vector2 = at.call(q); if absf(foot.x) < 1.0 and foot.y < -1.0 and (i == 0 or Vector2(q.x - bp.x, q.z - bp.z).length() < NEAR): low += 1; break
		by_strip += int(under); cut += int(near); far_ += int(other and not near); var bb: Vector2 = at.call(bp); ball += int(b.has_point(bb))
	var t := "seed %d, %dx%d buttons %s" % [sd, z.x, z.y, "right" if side > 0.0 else "left"]; var n := maxi(live, 1)
	ok(live > 600 and cut <= n * 0.02, "B1 nobody who matters is cut by the board", "%s: %.1f %% of %d ticks; somebody else %.1f %%; by the lesson %.1f %%, which is there %.1f %% of the time" % [t, 100.0 * cut / n, live, 100.0 * far_ / n, 100.0 * by_strip / n, 100.0 * told / n])
	ok(ball <= n * 0.005, "B2 the ball is not under it", "%s: %.1f %%" % [t, 100.0 * ball / n])
	ok(low <= n * 0.03, "B3 nor at the lower edge", "%s: %.1f %%" % [t, 100.0 * low / n])
	for c in view.chars: c.free()
	view.chars.clear(); view.free(); run.free()
