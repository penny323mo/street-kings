extends SceneTree
## The shape of a match (CR-029): match point, the last ten seconds, the winning basket and its replay. godot --headless --path game -s ../tests/arc.gd ; exit 1 on failure.
const Act = PlayerSim.Act
var n_ok := 0; var n_bad := 0; var main: Main
func ok(v: bool, what: String, d := "") -> void:
	if v: n_ok += 1
	else: n_bad += 1
	print("%s  %s  %s" % ["PASS" if v else "FAIL", what, d])
func _init() -> void: _all.call_deferred()
func _all() -> void:
	if "replay" in OS.get_cmdline_user_args(): _follow(); _pressed(); print("arc: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(int(n_bad > 0)); return          # only that part
	_length(); _point(); _decisive(); _follow(); _pressed(); await _finale()
	print("arc: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(1 if n_bad else 0)
static func live(opts := {}) -> MatchSim:
	var m := MatchSim.new(); m.setup(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), 3, {"first": 0}.merged(opts)); var its := []; for p in m.players: its.append(Intent.new())
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.events.clear(); return m
func count(m: MatchSim, t: String) -> int: return m.events.filter(func(e: Dictionary) -> bool: return e.type == t).size()
func score(m: MatchSim, team: int, pts := 2) -> void: m.phase = MatchSim.Phase.LIVE; m.scored(pts, team * 3, {"assist": -1, "swish": true, "kind": Act.SHOT})

# ---------------------------------------------------------------- A: how long it is
func _length() -> void:
	ok(RuleSet.SETS.street.target == 21 and RuleSet.SETS.street.time == 180.0 and MatchSim.new().target == 21 and SaveGame.DEFAULTS.last.target == 21, "A1 a quick match goes to 21 in three minutes")
	var got := func(last: Variant, v: int) -> Variant: return SaveGame.migrate({"last": last}, v).last
	ok(got.call({"time": 180, "target": 11}, 2).target == 21 and got.call({"time": 180.0, "target": 11.0}, 2).target == 21 and got.call({"time": 180, "target": 11}, 1).target == 21, "A2 the old default becomes the new one")
	ok(got.call({"time": 300, "target": 11}, 2).target == 11 and got.call({"time": 180, "target": 7}, 2).target == 7 and got.call({"time": 180, "target": 15}, 2).target == 15, "A2 any other choice stays")
	ok(got.call({"time": 180, "target": 11}, SaveGame.VERSION).target == 11 and got.call(5, 2) == 5, "A2 eleven chosen from now on stays, and rubbish does no harm")

# ---------------------------------------------------------------- B1
func _point() -> void:
	var m := live({"target": 7}); score(m, 0); score(m, 0); ok(count(m, "MATCH_POINT") == 0 and not m.match_point(0), "B1 four of seven is not match point")
	score(m, 0, 1); ok(count(m, "MATCH_POINT") == 1 and m.match_point(0) and not m.match_point(1) and m.events[-1].type != "GAME_OVER", "B1 five of seven is", str(m.score))
	score(m, 0, 1); ok(count(m, "MATCH_POINT") == 1, "B1 said once for a side")
	score(m, 1, 3); score(m, 1); var ev := m.events.filter(func(e: Dictionary) -> bool: return e.type == "MATCH_POINT"); ok(ev.size() == 2 and ev[1].team == 1 and ev[1].both and not ev[0].both, "B1 the other side has its own call, and it is known that both are there", str(m.score))
	score(m, 1); ok(m.phase == MatchSim.Phase.OVER and m.winner == 1 and count(m, "MATCH_POINT") == 2 and not m.match_point(0), "B1 the end is not a match point")
	m = live({"target": 0}); for i in 12: score(m, 0, 3)
	ok(count(m, "MATCH_POINT") == 0 and not m.match_point(0), "B1 a match on time alone has none")
	m = live({"target": 7, "practice": true}); score(m, 0, 3); score(m, 0, 3); ok(count(m, "MATCH_POINT") == 0, "B1 nor has practice")
	m = live({"target": 7}); m.score = [4, 0]; m.fouls[1] = 4; m.foul(m.players[3], m.players[0]); ok(m.score[0] == 5 and count(m, "MATCH_POINT") == 1, "B1 a point from fouls can bring it")
	m = live({"target": 7, "house": "lock"}); m.score = [4, 0]; Hype.stop(m, m.players[0]); ok(m.score[0] == 5 and count(m, "MATCH_POINT") == 1, "B1 so can a stop on defence day")

# ---------------------------------------------------------------- B3
func _decisive() -> void:
	var was := func(m: MatchSim) -> Array: return m.events.filter(func(e: Dictionary) -> bool: return e.type == "BASKET").map(func(e: Dictionary) -> bool: return Replay.decisive(e, m))
	var m := live({"target": 7}); m.score = [5, 6]; score(m, 0); ok(was.call(m) == [true], "B3 the basket that reaches the target decides")
	m = live({"target": 0}); m.score = [10, 11]; m.clock_pending = true; score(m, 0); ok(m.phase == MatchSim.Phase.OVER and was.call(m) == [true], "B3 so does one at the horn that turns the match")
	m = live({"target": 0}); m.score = [18, 11]; m.clock_pending = true; score(m, 0); ok(was.call(m) == [false], "B3 not one that was not needed")
	m = live({"target": 0}); m.score = [18, 11]; m.clock_pending = true; score(m, 1); ok(m.winner == 0 and was.call(m) == [false], "B3 and never one of the losers")
	m = live({"target": 0}); m.overtime = true; score(m, 1); ok(was.call(m) == [true], "B3 the golden basket does")
## The copy that runs behind the match arrives at exactly the state a replay from the start has.
func _follow() -> void:
	var L: Array = Roster.LIST; var r := MatchRunner.new(); r.start(L.slice(0, 3), L.slice(3, 6), [3, 3, 3, 3, 3, 3], 5, {"target": 7})
	while r.sim.phase != MatchSim.Phase.OVER and r.sim.tick < 40000:
		r.tick(); if r.sim.tick > 900: r.rec.follow(3, r.sim.tick - 140)
	var fin := r.sim.tick; ok(r.rec.early != null and r.rec.early.tick <= fin - 140 and r.rec.early.tick > fin - 150, "B3 the copy has caught up", "%d of %d" % [r.rec.early.tick if r.rec.early else -1, fin])
	var other := Replay.new(); other.setup = r.rec.setup; other.log = r.rec.log; other.ticks = r.rec.ticks; other.n = r.rec.n; var a := r.rec.sim_at(fin - 100); var b := other.sim_at(fin - 100); ok(a.state_hash() == b.state_hash() and a.tick == b.tick, "B3 and is the same match", str(a.tick))
	var c := r.rec.sim_at(300); ok(c.tick == 300 and c.state_hash() == other.sim_at(300).state_hash(), "B3 an earlier moment is still found"); r.free()
## With a person who presses at random: the replay is the same match, tick by tick, in everything a player is (CR-160). A team-mate's raised hand was not in the record, and a pass without a direction goes to a raised hand.
func _pressed() -> void:
	var L: Array = Roster.LIST; var passes := [0]; var hands := 0; var no := 0
	for sd in [1001, 1003, 1007, 2002, 2006, 3001, 3004]:
		var r := MatchRunner.new(); var g := RandomNumberGenerator.new(); g.seed = sd; r.start(L.slice(0, 3), L.slice(3, 6), [2, 2, 2, 1, 1, 1], sd, {"target": 7, "human": 0}); var st := {"mv": Vector2.ZERO, "till": 0, "shoot": 0, "pass": 0}
		r.human_input = func(it: Intent) -> void:
			var k := r.sim.tick
			if k >= st.till: st.till = k + g.randi_range(10, 60); st.mv = Vector2.from_angle(g.randf() * TAU) * float(g.randi() % 2)
			for b: String in ["shoot", "pass"]: if st[b] > 0: st[b] -= 1
			if st.shoot + st["pass"] == 0: if g.randf() < 0.01: st.shoot = g.randi_range(2, 40)
			if st.shoot + st["pass"] == 0: if g.randf() < 0.03: st["pass"] = g.randi_range(1, 8)
			it.move = st.mv; it.shoot = st.shoot > 0; it.pass_ball = st["pass"] > 0
		r.happened.connect(func(e: Dictionary) -> void: if e.type == "PASS" and e.who == 0: passes[0] += 1)
		var again := r.rec._new_sim(); var its := []; var bad := ""
		for i in 6: its.append(Intent.new())
		while r.sim.phase != MatchSim.Phase.OVER and r.sim.tick < 6000 and bad == "":
			r.tick(); r.rec.intents(again.tick, its); again.step(its); again.events.clear()
			for i in 6:
				var a := r.sim.players[i]; var b := again.players[i]; hands += int(a.calling > 0 and i > 0); no += int(a.refuses > 0)
				if a.pos != b.pos or a.act != b.act or a.calling != b.calling or a.refuses != b.refuses: bad = "tick %d, player %d: %s / %s, hand %d / %d, no %d / %d" % [again.tick, i, a.pos, b.pos, a.calling, b.calling, a.refuses, b.refuses]; break
			if bad == "" and r.sim.state_hash() != again.state_hash(): bad = "tick %d: another match" % again.tick
		ok(bad == "", "B5 the replay of a match with a person is the same match, seed %d" % sd, bad if bad != "" else "%d ticks" % again.tick); r.free()
	ok(passes[0] > 20 and hands > 500 and no > 0, "B5 and there was something to get wrong", "%d passes by the person, %d ticks with a hand up, %d of a shaken head" % [passes[0], hands, no])
func _finale() -> void:
	SaveGame.path = "user://arc_%d.json" % OS.get_process_id(); SaveGame.load_all(); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await process_frame
	for win: bool in [true, false]:
		main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 1, "court": "macau", "seed": 9, "rules": RuleSet.make("street")}); var games: int = SaveGame.data.totals.games
		for i in 400: main.run.tick()
		var s := main.run.sim; s.score = [19, 18] if win else [18, 19]; var it := 0; score(s, 0 if win else 1); main.run.tick(); var t0 := Time.get_ticks_msec()
		ok(s.phase == MatchSim.Phase.OVER and Engine.time_scale < 0.6, "B3 the winning basket is slowed down", str(Engine.time_scale)); ok(main.hud.pops.size() == 1 and main.hud.pops[0].big, "B3 and named", str(main.hud.pops.map(func(p: Dictionary) -> String: return p.text + " " + p.sub)))
		var took := 0.0          # by the clock of the game, without the slow motion: on a Mac that is busy with other things a picture takes 0.2 s, the game is given 0.13 of them, and the clock on the wall says nothing about the game (same limit as before)
		var copy := -1; var rec := main.run.rec; var fell := s.tick
		while main.screens.current == "none" and Time.get_ticks_msec() - t0 < 40000: copy = rec.early.tick if rec.early else -1; await process_frame; it += 1; took += root.get_process_delta_time() / Engine.time_scale
		ok(main.screens.current == ("clip" if win else "results") and took < 5.5, "B3 %s" % ("then it is shown again" if win else "a lost match goes straight to the result"), "%s after %.1f s in %d pictures (%.1f s on the wall)" % [main.screens.current, took, it, (Time.get_ticks_msec() - t0) / 1000.0]); ok(SaveGame.data.totals.games == games + 1, "B3 the result is already saved")
		if win: ok(copy <= fell - 135 and copy > fell - 160, "B4 the copy waits where the replay begins, nothing is worked out again", "%d ticks before the basket" % (fell - copy))
		if win: main.screens.back(); await process_frame; ok(main.screens.current == "results" and main.screens.ctx.won and main.screens.ctx.score == [21, 18], "B3 one press skips it")
		ok(is_equal_approx(Engine.time_scale, 1.0), "B3 time runs normally again")
	var keep := main.run.rec; keep.marks.append({"tick": 200, "v": 9.0, "k": "basket", "win": true, "who": 0}); main.play_highlights(keep, main.screens.ctx, "macau", [keep.marks[-1]]); await process_frame; ok(main.screens.current == "clip", "B3 a replay is on the screen")
	main.start_match({"kind": "quick", "home": ["lok"], "away": ["mika"], "level": 1, "court": "macau", "rules": RuleSet.make("street")}); await process_frame; ok(main.show_rec == null and not main.demo and main.run.play_until < 0 and main.run.sim.n == 1, "B3 a new match can start from there")
	await _advice(); await _camera(); await _replays(); _guard()
	main.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))
	for x: String in SaveGame.COPIES: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))

# ---------------------------------------------------------------- C1
## Wherever the player and the man with the ball stand: once the camera has settled their shoes are in the picture, and no button covers the ball.
func _camera() -> void:
	root.size = Vector2i(1280, 592); await process_frame          # the shape of a phone: a squarer window hides nothing
	for flip: bool in [false, true]:
		SaveGame.data.settings.flip = flip; main.apply_settings(); main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 1, "court": "macau", "seed": 9, "rules": RuleSet.make("street")}); await process_frame
		main.set_physics_process(false); main.run.set_physics_process(false); main.touch.visible = true; main.touch.mode = "def"; var m := main.run.sim; while m.phase != MatchSim.Phase.LIVE: main.run.tick()
		main._physics_process(0.016); var cut := ""; var under := ""; var lost := ""; var n := 0; var vs := root.get_visible_rect().size; var cam: Camera3D = main.view.cam
		for mx: float in [-6.0, 0.0, 6.0]:
			for mz: float in [1.0, 5.0, 8.6]:
				for ox: float in [-6.2, -3.0, 0.0, 3.0, 6.2]:
					for oz: float in [1.0, 4.0, 7.0, 8.8]:
						var me := m.players[0]; var o := m.players[3]; me.pos = Vector2(mx, mz); o.pos = Vector2(ox, oz); m.owner = 3; m.bstate = MatchSim.B.HELD; m.ball.pos = Vector3(ox, 1.1, oz - 0.35); main.run.ball_now = m.ball.pos; main.run._snap(); n += 1
						for k in 100: main.view._process(1.0 / 60.0)
						var at := "me %.0f,%.0f ball %.0f,%.0f" % [mx, mz, ox, oz]; var a := cam.unproject_position(main.view.chars[0].position); var b := cam.unproject_position(main.view.chars[3].position); var c := cam.unproject_position(main.view.ball.position)
						if a.y > vs.y or b.y > vs.y: cut = at
						if a.x < 0.0 or a.x > vs.x or b.x < 0.0 or b.x > vs.x: lost = at
						for k: String in main.touch.spots(): if main.touch.label(k) != "" and c.distance_to(main.touch.spots()[k][0]) < main.touch.spots()[k][1]: under = at + " " + k
		ok(cut == "", "C1 the shoes are in the picture from %d places%s" % [n, ", buttons on the left" if flip else ""], cut); ok(lost == "", "C1 and nobody of the two is beside it", lost); ok(under == "", "C1 and no button covers the ball", under)
		main.set_physics_process(true)
	SaveGame.data.settings.flip = false

# ---------------------------------------------------------------- A6
## CR-032: nobody stands between the camera and the man of a highlight. Six matches, their six best moments each; what is hidden from the usual side and from the chosen one.
func _replays() -> void:
	var usual := []; var chosen := []; var moved := 0; var gone := 0
	for sd in 6:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var o := [0, 3, 5, 1, 2, 4]; run.start(o.slice(0, 3).map(func(i: int) -> Dictionary: return Roster.LIST[i]), o.slice(3).map(func(i: int) -> Dictionary: return Roster.LIST[i]), [3, 3, 3, 3, 3, 3], 70 + sd, {"target": 11})
		while run.sim.phase != MatchSim.Phase.OVER and run.sim.tick < 20000: run.tick()
		for i in 60: run.tick()
		var again := run.rec.sim_at(run.sim.tick / 2 / Replay.STEP * Replay.STEP); for p in again.players: gone += int(run.rec._at(again.tick, 1 + p.id).distance_to(Vector3(p.pos.x, p.y, p.pos.y)) > 0.01)
		for m: Dictionary in run.rec.best(6): var side := run.rec.best_side(m); usual.append(run.rec.hidden(m, 0.95 if int(m.tick) % 2 else -0.95)); chosen.append(run.rec.hidden(m, side[0], side[1])); moved += int(usual[-1] != chosen[-1])
		run.free()
	var mean := func(a: Array) -> float: return a.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / a.size()
	ok(gone == 0, "R1 the noted places are those of the replay", "%d wrong" % gone)
	ok(usual.size() >= 24 and mean.call(chosen) <= 0.12 and chosen.max() <= 0.45, "R2 the man of a replay is in the open", "hidden %.0f %% of the time, worst %.0f %% (from the usual side %.0f and %.0f), %d of %d moved" % [100.0 * mean.call(chosen), 100.0 * chosen.max(), 100.0 * mean.call(usual), 100.0 * usual.max(), moved, usual.size()])

## An attacker with the ball plays against the player's man for eight seconds, through the real input: GUARD held, nothing pressed, or the stick pushed as well.
func _guard() -> void:
	var share := {}; var gap := {}
	for how: String in ["held", "idle"]:
		var good := 0; var n := 0; var g := 0.0
		for sd in 6:
			main.start_match({"kind": "quick", "home": ["lok"], "away": ["mika"], "level": 2, "court": "macau", "seed": 40 + sd, "first": 1, "rules": RuleSet.make("street")}); await process_frame
			main.set_physics_process(false); main.run.set_physics_process(false); main.touch.visible = true; var m := main.run.sim; var t := 0
			while t < 480 and m.phase != MatchSim.Phase.OVER:
				main._physics_process(1.0 / 60.0); main.touch.held = {5: {"b": "skill", "o": Vector2.ZERO, "p": Vector2.ZERO, "used": false, "ball": false}} if how == "held" and main.touch.mode == "def" else {}; main.run.tick(); t += 1
				if m.phase == MatchSim.Phase.LIVE and m.owner == 1 and m.cleared and m.players[1].pos.length() > 2.0:
					var o := m.players[1].pos; var d := m.players[0].pos; n += 1; g += d.distance_to(o); good += int(d.length() < o.length() and absf(o.angle_to(d)) * o.length() < 1.3 and d.distance_to(o) < 2.6)
		share[how] = float(good) / maxi(n, 1); gap[how] = g / maxi(n, 1)
	ok(share.held >= 0.70 and share.idle <= 0.40, "A6 GUARD alone keeps him in front of his man", "%.0f %% of the time, %.2f m away; without it %.0f %%, %.2f m" % [100.0 * share.held, gap.held, 100.0 * share.idle, gap.idle])
	var inp := main.input; var m2 := main.run.sim; inp.man = m2.players[1]; inp.me = m2.players[0]; inp.me.pos = Vector2(0, 2); inp.man.pos = Vector2(4, 5); inp.man.vel = Vector2.ZERO; inp.seen.clear(); var it := Intent.new(); main.touch.mode = "def"
	main.touch.held = {5: {"b": "skill", "o": Vector2.ZERO, "p": Vector2.ZERO, "used": false, "ball": false}}; inp.fill(it); ok(it.guard and it.move.x > 0.5 and not it.sprint and not it.shoot and not it.pass_ball, "A6 he goes to his man, and does nothing else by himself", str(it.move))
	main.touch.stick_id = 3; main.touch.stick_v = Vector2(-1, 0); it.clear(); inp.fill(it); ok(it.move.x < -0.9, "A6 a push of the stick takes over at once", str(it.move)); main.touch.stick_id = TouchControls.NONE; main.touch.stick_v = Vector2.ZERO
	main.touch.held = {}; it.clear(); inp.fill(it); ok(it.move == Vector2.ZERO, "A6 without GUARD nothing moves by itself")
	inp.man = null; main.touch.held = {5: {"b": "skill", "o": Vector2.ZERO, "p": Vector2.ZERO, "used": false, "ball": false}}; it.clear(); inp.fill(it); ok(it.move == Vector2.ZERO, "A6 nor when he has nobody to guard"); main.touch.held = {}; main.set_physics_process(true)

# ---------------------------------------------------------------- A7
func _advice() -> void:
	var play := func(lv: int, res: String, kind := "quick") -> int:
		SaveGame.data.totals = SaveGame.DEFAULTS.totals.duplicate(true); var c := {"kind": kind, "level": lv, "home": ["lok"], "away": ["mika"], "stage": 0}
		for x in res: var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[1]], 1, {}); m.score = [21, 3] if x == "W" else [3, 21]; m.finish("TARGET"); Records.finish(c, m)
		return Records.advice(c)
	ok(play.call(2, "L") == 2 and play.call(2, "LL") == 1 and play.call(2, "LWL") == 2 and play.call(0, "LLLL") == 0, "A7 one level down after two defeats in a row, never below the first")
	ok(play.call(2, "WW") == 2 and play.call(2, "WWW") == 3 and play.call(2, "WWLW") == 2 and play.call(4, "WWWWW") == 4, "A7 one up after three wins in a row, never above the last")
	ok(play.call(1, "LL", "career") == 1, "A7 only in a quick match"); play.call(3, "LL"); ok(Records.advice({"kind": "quick", "level": 1}) == 1, "A7 another level starts to count afresh")
	play.call(2, "LL"); var cfg := {"kind": "quick", "level": 2, "mate_level": 3, "home": ["lok"], "away": ["mika"], "court": "macau", "rules": RuleSet.make("street")}; main.start_match(cfg); await process_frame; main.run.sim.score = [0, 21]; main.run.sim.finish("TARGET"); var res := Records.finish(cfg, main.run.sim, main.run.rec); main.screens.go("results", res); await process_frame
	var b: Array = main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SlantButton and n.label == Tx.s("res.easier", [Tx.s("level.1")])); ok(b.size() == 1, "A7 the result offers it")
	if b.size() == 1: b[0].pressed.emit(); await process_frame; ok(main.screens.current == "none" and not main.demo and main.cfg.level == 1 and SaveGame.data.settings.level == 1 and main.run.ai.minds[1].level == 1 and main.run.ai.minds[0].level == 3, "A7 one press starts a match on that level")
