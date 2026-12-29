extends SceneTree
## CR-129: the best goals of a football match once more when it is over, from the pictures the match has left behind.
##   godot --headless --path game -s ../tests/fb_reel.gd [-- seed=5]
##   R1 no goal, no reel; otherwise the best three at most, in their order, the one that decided the match among them
##   R2 ball and men where they were drawn in the match, within 1.5 cm, but for those far from the ball who were drawn a picture late then; the state of the match is the same afterwards
##   R3 each begins 0.6 s before the touch when the tape goes back that far, and shows the ball behind the line; the last goal of the match as well
##   R6 the page: the next one, back, by itself to the end; always back to the result      R7 twelve at most are kept
const DT := 1.0 / 60.0
var bad := 0
var n := 0
func ok(c: bool, t: String, s := "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
static func state(sim: FbSim) -> String:
	var s := "%d %s %s %d %d" % [sim.tick, sim.score, sim.ball.pos, sim.owner, sim.phase]
	for p in sim.players: s += " %s %.5f %d" % [p.pos, p.face, p.act]
	return s
var main: Main
var most := [0.0, 0.0]
var late := 0.0
var drawn := {}                              # time of the match -> [ball, places] as drawn, near the goals

## One frame of the match on the screen, as fast as the machine can.
func step(v: FbView, run: FbRunner) -> void:
	if run.hold > 0: run.hold -= 1; run._snap()
	else: run.tick()
	run.fixed_alpha = 1.0; v.draw(DT)
	if v.moments.s == FbMoments.S.NONE or v.moments.s == FbMoments.S.NET:
		var at := FbMoments.time(run.sim, 1.0)          # a picture that stands still for a few frames is taken once, the first of them
		if not drawn.has(at): drawn[at] = [run.sim.ball.pos, joints(v), v.anims.map(func(an: FbAnimator) -> bool: return an.skipped or an.behind > 0.0)]
## Hips and both feet of every man, where they are on the screen.
static func joints(v: FbView) -> PackedVector3Array:
	var o := PackedVector3Array()
	for c in v.chars: for b: int in [0, 15, 18]: o.append(c.global_transform * c.skel.get_bone_global_pose(b).origin)
	return o

func _go() -> void:
	Kit.side = 54.0; SaveGame.path = "user://test_fb_reel.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	main = Main.new(); root.add_child(main); await frames(6)
	var seeds := [5, 34] + range(35, 47); for x in OS.get_cmdline_user_args(): if x.begins_with("seed="): seeds = [int(x.trim_prefix("seed="))]
	var many := 0
	for seed_: int in seeds:          # two matches, and on until one of them had more than one goal
		if seed_ > 34 and seeds.size() > 1 and many > 0: break
		drawn.clear(); main.start_match({"sport": "football", "kind": "quick", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 3, "pitch": "areia", "time": 60.0, "target": 3, "seed": seed_}); await frames(4)
		var fb := main.fb; var run := fb.run; var v := fb.view; run.human = -1; run.running = false; v.set_process(false); fb.set_process(false); var k := 0
		while run.sim.phase != FbSim.Phase.OVER and k < 60 * 240: step(v, run); k += 1
		for i in 60: step(v, run)
		var m := v.moments; var goals: int = run.sim.score[0] + run.sim.score[1]; print("seed %d: %s, %s, kept %d" % [seed_, run.sim.score, run.sim.over_reason, m.reel.size()])
		ok(m.s == FbMoments.S.NONE, "the match is over and so is the cheer", str(m.s)); ok(m.reel.size() == goals and goals > 0, "R1 every goal is kept", "%d of %d" % [m.reel.size(), goals]); if m.reel.is_empty(): continue
		var l := m.best(run.sim); ok(l.size() == mini(3, goals), "R1 three at most"); for i in l.size() - 1: ok(float(l[i].line) < float(l[i + 1].line), "R1 in their order")
		var up := absi(run.sim.score[0] - run.sim.score[1]); if up == 1 or run.sim.over_reason == "golden": ok(l.any(func(g: Dictionary) -> bool: return g.get("win", false)) or int(m.reel[-1].team) != run.sim.winner, "R1 the one that decided it")
		var before := state(run.sim); var own := m.tape
		for g in l:
			var ends := [0]; m.play(v, g, func() -> void: ends[0] += 1); ok(m.away() and not m.can_skip(), "R6 the page alone decides when it ends")
			ok(m.now <= float(g.touch) - 0.6 or m.now <= m.tape.from() + 1e-4, "R3 begins before the touch", "%.2f, touch %.2f" % [m.now, g.touch]); ok(m.till >= float(g.line) + 0.12, "R3 goes on after the line", "%.2f" % (m.till - float(g.line)))
			var worst := 0.0; var man := 0.0; var hit := 0; var there := false; var f := 0
			while ends[0] == 0 and f < 60 * 12:
				v.draw(DT); f += 1; if f % 20 == 0: await process_frame
				var a := INF; for x: float in drawn: if absf(x - m.now) < absf(a - m.now): a = x
				if absf(a - m.now) < 0.0005:
					hit += 1; worst = maxf(worst, (drawn[a][0] as Vector3).distance_to(m.tape.ball(m.now))); var j := joints(v)
					for i in j.size():
						var off := (drawn[a][1][i] as Vector3).distance_to(j[i])
						if drawn[a][2][i / 3]: late = maxf(late, off)          # far from the ball he was drawn up to one picture late (CR-078); the tape has put him where he belongs
						else: man = maxf(man, off)
				ok(v.chars.all(func(c: CharModel) -> bool: return c.visible == (Vector2(c.position.x - v.cam.position.x, c.position.z - v.cam.position.z).length() > FbMoments.CLOSE)), "R3 nobody fills the picture")
				there = there or absf(m.tape.ball(m.now).x) > FbPitch.HALF_L; if m.now >= m.till: await process_frame
			ok(ends[0] == 1, "R6 it ends by itself, once", str(ends[0])); ok(there, "R3 the ball is behind the line"); ok(f * DT > 1.2 and f * DT < 7.0, "R3 its length", "%.1f s" % (f * DT)); ok(hit > 5 and worst < 0.015 and man < 0.015, "R2 as it was drawn", "ball %.3f m, men %.3f m in %d pictures" % [worst, man, hit]); most = [maxf(most[0], worst), maxf(most[1], man)]
		m.leave(v); v.draw(DT); ok(state(run.sim) == before and m.tape == own and m.s == FbMoments.S.NONE and v.fx.visible, "R2 the match is as it was")
		var P := v.party; ok(P != null and v.gathered() and is_equal_approx(v.cam.fov, MatchView.FOV) and range(v.chars.size()).all(func(i: int) -> bool: return v.chars[i].visible == P.seen(v, i)), "R2 the picture is that of the winners again (CR-133)", str(v.cam.fov))
		v.party = null; m.play(v, l[0], func() -> void: pass); v.draw(DT); m.leave(v); v.draw(DT)          # and where nobody has gathered
		ok(is_equal_approx(v.cam.fov, FbCamera.FOV) and v.chars.all(func(c: CharModel) -> bool: return c.visible), "R2 the match camera has its angle back, and everybody is there", str(v.cam.fov)); v.party = P
		# the page
		v.set_process(true); fb.set_process(true); fb.over_t = 4.1; await frames(6); ok(main.screens.current == "fb_results", "R6 the result", main.screens.current); await press(Tx.s("clips.title")); ok(main.screens.current == "fb_clip" and int(main.screens.ctx.i) == 0, "R6 the reel opens", main.screens.current)
		ok(plate() != null and plate().c.score == l[0].score and plate().c.team == int(l[0].team), "R4 the plate says who and how it stood")
		if l.size() > 1: await press(Tx.s("clip.next")); ok(main.screens.current == "fb_clip" and int(main.screens.ctx.i) == 1, "R6 the next one", str(main.screens.ctx.get("i")))
		many += int(l.size() > 1); await press(Tx.s("back" if l.size() > 1 else "clip.skip")); ok(main.screens.current == "fb_results" and m.s == FbMoments.S.NONE, "R6 back to the result", main.screens.current)
		await press(Tx.s("clips.title")); main.screens.back(); await frames(); ok(main.screens.current == "fb_results" and m.s == FbMoments.S.NONE, "R6 back by key or pad", main.screens.current)
		if seed_ == 5:
			await press(Tx.s("clips.title")); m.play(v, m.best(run.sim)[-1], main.screens._reel.bind(main.screens.ctx.r, 3)); m.now = m.till; m.stay = 9.0; await frames(8); ok(main.screens.current == "fb_results", "R6 after the last one the result comes by itself", main.screens.current)
			for i in 20: m.kept = {"line": m.line_t}; var c := FbTape.new(); m.tape = own; m._keep(); m.kept = {}
			ok(m.reel.size() <= FbMoments.GOALS, "R7 twelve at most", str(m.reel.size())); m.reel.clear(); main.screens.go("fb_results", main.screens.ctx); await frames(); ok(find(Tx.s("clips.title")) == null, "R1 without a goal there is no button")
		main.to_menu(); await frames()
	if seeds.size() > 1: ok(many > 0, "R6 at least one match had more than one goal to show", str(many))
	print("fb_reel: ball at most %.3f m, joints %.3f m from where they were drawn" % most + "; those who were drawn a picture late %.3f m" % late); print("fb_reel: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
func plate() -> ClipPlate:
	for c in main.screens.box.get_children(): if c is ClipPlate: return c
	return null
func find(t: String, from: Node = null) -> SlantButton:
	for c in (from if from else main.screens).get_children():
		if c is SlantButton and c.label.begins_with(t) and not c.is_queued_for_deletion() and c.is_visible_in_tree(): return c
		var d := find(t, c); if d != null: return d
	return null
func press(t: String) -> void:
	var b := find(t); ok(b != null and not b.disabled, "a button '%s' on %s" % [t, main.screens.current]); if b == null: return
	b.pressed.emit(); await frames()
