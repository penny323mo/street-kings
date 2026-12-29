extends SceneTree
## CR-132: the winners of a basketball match, seen from the front. godot --headless --path game -s ../tests/party.gd [-- why]
##   R1 the deciding basket is seen first     R2 the hero is the right one, everybody does his cheer to the end in the time there is     R3 from the feet to the raised hands in the picture, nobody before them     R5 the match knows nothing of it     R6 the other side as well, with their own cheers     (R4: fb_anim.gd -- scenes=res://../tests/party_scenes.gd)
const SHAPES := [Vector2i(1558, 720), Vector2i(1280, 960), Vector2i(1280, 720)]
const DT := 1.0 / 60.0
const TIME := 3.2                            # s from the end to the next page (Main)
var bad := 0; var n := 0; var why := false
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func state(m: MatchSim) -> String: return str(m.tick, m.score, m.stats, m.players.map(func(p: PlayerSim) -> Array: return [p.pos, p.face, p.act]), m.ball.pos)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	why = "why" in OS.get_cmdline_user_args(); SaveGame.path = "user://test_party.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.cheers.got = {"bao": 1}; SaveGame.data.cheers.use = {"mika": "bao"}
	var i := 0
	for men: int in [3, 2, 1]:
		for winner: int in [0, 1]:
			await _match(men, winner, SHAPES[i % 3], i); i += 1
	await _match(3, 0, SHAPES[1], 7); await _match(3, 0, SHAPES[0], 8, true); _hero()
	print("party: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _hero() -> void:
	var m := MatchSim.new(); m.setup(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), 5, {}); m.winner = 1; m.stats[1].pts = 30; m.stats[4].pts = 9; m.stats[5].pts = 11
	ok(Party.hero(m, -1) == 5 and Party.hero(m, 4) == 4 and Party.hero(m, 1) == 5, "R2 who the hero is", str(Party.hero(m, -1), Party.hero(m, 4), Party.hero(m, 1)))
func _match(men: int, winner: int, size: Vector2i, k: int, clock := false) -> void:
	var L := Roster.LIST; var home := []; var away := []; for j in men: home.append(L[(k + j) % 6]); away.append(L[(k + j + 3) % 6])
	var what := "%d against %d, %s win, %s%s" % [men, men, "we" if winner == 0 else "they", size, " by the clock" if clock else ""]; var lv := []; lv.resize(men * 2); lv.fill(3); var ends := []
	for on in [true, false]:
		var sv := SubViewport.new(); sv.size = size; root.add_child(sv); var run := MatchRunner.new(); sv.add_child(run); run.set_physics_process(false); run.start(home, away, lv, 40 + k, RuleSet.opts(RuleSet.make("street")).merged({"human": 0}, true)); run.human = -1
		var view := MatchView.new(); view.parties = on; sv.add_child(view); view.setup(run); view.set_process(false); view.cam.current = true; var m := run.sim          # the computer plays for the human until the end: a man who stands still loses or never ends a match of one against one
		var by := [-1]; run.happened.connect(func(e: Dictionary) -> void: if e.type == "BASKET" and Replay.decisive(e, m): by[0] = e.who; view.orbit_in = 0.4)
		for t in 200: run.tick()
		m.score = [20, 3] if winner == 0 else [3, 20]; if clock: m.score = [9, 3]; m.clock = 0.5
		var guard := 0
		while m.phase != MatchSim.Phase.OVER and guard < 9000: run.tick(); run.hold = maxi(run.hold - 1, 0); view._process(DT); guard += 1; if m.score[winner] < m.score[1 - winner]: m.score[1 - winner] = 3
		ok(m.phase == MatchSim.Phase.OVER and m.winner == winner, "it ends " + what, "after %d" % guard)
		run.human = 0; run.human_input = func(_it: Intent) -> void: pass
		var cut := -1.0; var done := {}; var out := 0; var before := 0; var pics := 0; var who := {}
		for f in int(TIME * 60.0):
			run.tick(); run.hold = maxi(run.hold - 1, 0); view._process(DT)          # tick() leaves out the count of MatchRunner._physics_process: without it the face of a signature move would stay for ever
			if view.party == null: continue
			if cut < 0.0: cut = f * DT
			var P := view.party; pics += 1
			for j in P.men.size():
				var a := P.figures[j]; if a.cheered and not a.plan.on and not done.has(j): done[j] = f * DT
				who[P.men[j]] = a._whose(P.sim.players[j])
				if f * DT > cut + 0.5:
					for b: int in [0, 4, 8, 12, 15, 18]:          # hips, head, hands, feet
						var q := a.gp[b]; var s := view.cam.unproject_position(q); if view.cam.is_position_behind(q) or not Rect2(Vector2.ZERO, size).grow(-2.0).has_point(s): out += 1; if why: print("   out ", what, " man ", j, " bone ", b, " ", s, " at ", f)
			for c in view.chars.size(): if view.chars[c].visible and not c in P.men and not P.behind(view.chars[c].position): before += 1
		if on:
			ok(cut >= (0.0 if clock else 0.35) and cut < 0.6, "R1 the basket first, then they " + what, "%.2f s" % cut); ok(view.party != null and view.party.men.size() == men and view.party.men.all(func(c: int) -> bool: return m.players[c].team == winner), "R2 all who have won " + what)
			if view.party == null: continue
			ok(view.party.men[0] == Party.hero(m, by[0]) and (clock or by[0] == view.party.men[0]), "R2 the hero " + what, "%d %d" % [by[0], view.party.men[0]]); ok(done.size() == men and done.values().max() <= TIME - 0.15, "R2 everybody shows all of it " + what, str(done))
			ok(out == 0 and before == 0 and pics > 120, "R3 in the picture and nobody before them " + what, "%d points outside, %d before them, %d pictures" % [out, before, pics])
			for c: int in who: var id: String = m.players[c].data.id; ok(who[c] == ("bao" if id == "mika" and winner == 0 else id), "R2, R6 whose cheer " + what, "%s does %s" % [id, who[c]])
		else: ok(view.party == null, "only the application asks for it")
		ends.append(state(m)); sv.queue_free(); await process_frame
	ok(ends.size() < 2 or ends[0] == ends[1], "R5 the match is the same " + what)
