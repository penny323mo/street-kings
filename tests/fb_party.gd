extends SceneTree
## CR-133: the winners of a football match, seen from the front. godot --headless --path game -s ../tests/fb_party.gd [-- why]
##   R1 how the match has ended is seen first     R2 the right man in front, everybody does his cheer to the end in the time there is     R3 from the feet to the raised hands in the picture, nobody and no ball before them     R4 the match knows nothing of it, and a goal shown once more shows the men of the match     R5 not in training nor behind the first page
const SHAPES := [Vector2(1558, 720), Vector2(1280, 960), Vector2(1280, 720)]
const DT := 1.0 / 60.0
const TIME := 4.0                            # s from the end to the next page (FbMatch)
var bad := 0; var n := 0; var why := false
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func state(m: FbSim) -> String: return str(m.tick, m.score, m.winner, m.mvp, m.players.map(func(p: FbPlayer) -> Array: return [p.pos, p.face, p.act, p.stats]), m.ball.pos)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	why = "why" in OS.get_cmdline_user_args(); SaveGame.path = "user://test_fbparty.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.cheers.got = {"bao": 1}; SaveGame.data.cheers.use = {"mika": "bao"}
	var i := 0
	for men: int in [3, 2, 1]:
		for winner: int in [0, 1]:
			await _match(men, winner, SHAPES[i % 3], i, i % 2 == 0); i += 1
	await _match(3, 0, SHAPES[1], 7, true); await _match(3, 1, SHAPES[0], 8, false)
	print("fb_party: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _match(men: int, winner: int, size: Vector2, k: int, clock: bool) -> void:
	var L := Roster.LIST; var home := []; var away := []; for j in men: home.append(L[(k + j) % 6]); away.append(L[(k + j + 3) % 6])
	var what := "%d against %d, %s win, %s, %s" % [men, men, "we" if winner == 0 else "they", size, "by the clock" if clock else "by a goal"]; var lv := []; lv.resize(men * 2); lv.fill(3); var ends := []
	for on in [true, false]:
		var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start(home, away, lv, 40 + k, {"time": 300.0, "target": 9}); var m := run.sim
		var view := FbView.new(); view.parties = on; root.add_child(view); view.set_process(false); view.size_ = size; view.setup(run); var goals := [-1]
		run.happened.connect(func(e: Dictionary) -> void: if e.type == "GOAL": goals[0] = -1 if e.get("own", false) else int(e.id))
		for t in 200: run.tick()
		m.score = [0, 0]; m.score[winner] = 3
		if clock: m.clock = 0.4
		else: m.target = 4
		var guard := 0
		while m.phase != FbSim.Phase.OVER and guard < 30000:
			run.hold = 0; run.tick(); guard += 1; if m.phase == FbSim.Phase.GOAL or guard % 6 == 0 or m.clock < 2.0: view.draw(DT)
			if m.score[1 - winner] > 0 and m.phase == FbSim.Phase.LIVE: m.score[1 - winner] = 0          # only the side that shall win gets to its goals
		ok(m.phase == FbSim.Phase.OVER and m.winner == winner, "it ends " + what, "after %d, winner %d" % [guard, m.winner])
		var cut := -1.0; var done := {}; var out := 0; var before := 0; var pics := 0; var who := {}; var end := state(m)
		for f in int(TIME * 60.0):
			run.hold = 0; run.tick(); view.draw(DT)
			if view.party == null: continue
			if cut < 0.0: cut = f * DT
			var P := view.party; pics += 1; var inv := view.cam.transform.affine_inverse(); var th := tan(deg_to_rad(view.cam.fov * 0.5)); var asp := size.x / size.y
			for j in P.men.size():
				var a := P.figures[j]; if a.cheered and not a.plan.on and not done.has(j): done[j] = f * DT
				who[P.men[j]] = a._whose(P.sim.players[j])
				if f * DT > cut + 0.5:
					for b: int in [0, 4, 8, 12, 15, 18]:          # hips, head, hands, feet
						var q := inv * a.gp[b]
						if q.z > -0.2 or absf(q.x) > -q.z * th * asp * 0.995 or absf(q.y) > -q.z * th * 0.995: out += 1; if why: print("   out ", what, " man ", j, " bone ", b, " ", q, " at ", f)
			for c in view.chars.size(): if view.chars[c].visible and not c in P.men and not P.behind(view.chars[c].position): before += 1
			if view.ball.visible and not P.behind(view.ball_at): before += 1
		if on:
			ok(cut >= (0.8 if clock else 0.4) and cut < 1.1, "R1 the end first, then they " + what, "%.2f s" % cut); ok(view.party != null and view.party.men.size() == men and view.party.men.all(func(c: int) -> bool: return m.players[c].team == winner), "R2 all who have won " + what)
			if view.party == null: continue
			var first := view.party.men[0]; var most := 0; for p in m.players: if p.team == winner: most = maxi(most, p.stats.goals)
			ok(first == goals[0] if not clock and goals[0] >= 0 and m.players[goals[0]].team == winner else m.players[first].stats.goals == most, "R2 the man in front " + what, "%d, the last goal was of %d" % [first, goals[0]])
			ok(done.size() == men and done.values().max() <= TIME - 0.15, "R2 everybody shows all of it " + what, str(done))
			ok(out == 0 and before == 0 and pics > 120, "R3 in the picture and nobody before them " + what, "%d points outside, %d before them, %d pictures" % [out, before, pics])
			for c: int in who: var id: String = m.players[c].data.id; ok(who[c] == id, "R2 whose cheer " + what, "%s does %s" % [id, who[c]])
			_again(view, what)
		else: ok(view.party == null, "only the match on the screen asks for it")
		ends.append(end + state(m)); view.queue_free(); run.queue_free(); await process_frame
	ok(ends.size() < 2 or ends[0] == ends[1], "R4 the match is the same " + what)
## A goal shown once more after all this: everybody is there again, and the ball; then the winners are back.
func _again(v: FbView, what: String) -> void:
	if v.moments.reel.is_empty(): return
	v.moments.play(v, v.moments.reel[0], func() -> void: pass); for f in 20: v.draw(DT)
	var P := v.party; ok(v.ball.visible and v.moments.away() and not v.gathered(), "R4 the goal has the ball " + what); var near := 0
	for c in v.chars.size(): near += int(v.chars[c].visible)
	ok(near >= v.chars.size() - 2, "R4 and the men of the match " + what, "%d of %d" % [near, v.chars.size()])
	v.moments.leave(v); v.draw(DT); ok(v.gathered() and P.men.all(func(i: int) -> bool: return v.chars[i].visible and v.chars[i].position.distance_to(P.pos_of(P.men.find(i), P.left)) < 0.01), "R4 then the winners again " + what)
