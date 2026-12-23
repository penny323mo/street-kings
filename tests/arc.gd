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
	_length(); _point(); _decisive(); _follow(); await _finale()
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
func _finale() -> void:
	SaveGame.path = "user://arc_%d.json" % OS.get_process_id(); SaveGame.load_all(); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await process_frame
	for win: bool in [true, false]:
		main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 1, "court": "macau", "seed": 9, "rules": RuleSet.make("street")}); var games: int = SaveGame.data.totals.games
		for i in 400: main.run.tick()
		var s := main.run.sim; s.score = [19, 18] if win else [18, 19]; var it := 0; score(s, 0 if win else 1); main.run.tick(); var t0 := Time.get_ticks_msec()
		ok(s.phase == MatchSim.Phase.OVER and Engine.time_scale < 0.6, "B3 the winning basket is slowed down", str(Engine.time_scale)); ok(main.hud.pops.size() == 1 and main.hud.pops[0].big, "B3 and named", str(main.hud.pops.map(func(p: Dictionary) -> String: return p.text + " " + p.sub)))
		while main.screens.current == "none" and Time.get_ticks_msec() - t0 < 9000: await process_frame; it += 1
		var took := (Time.get_ticks_msec() - t0) / 1000.0; ok(main.screens.current == ("clip" if win else "results") and took < 5.5, "B3 %s" % ("then it is shown again" if win else "a lost match goes straight to the result"), "%s after %.1f s" % [main.screens.current, took]); ok(SaveGame.data.totals.games == games + 1, "B3 the result is already saved")
		if win: main.screens.back(); await process_frame; ok(main.screens.current == "results" and main.screens.ctx.won and main.screens.ctx.score == [21, 18], "B3 one press skips it")
		ok(is_equal_approx(Engine.time_scale, 1.0), "B3 time runs normally again")
	var keep := main.run.rec; keep.marks.append({"tick": 200, "v": 9.0, "k": "basket", "win": true, "who": 0}); main.play_highlights(keep, main.screens.ctx, "macau", [keep.marks[-1]]); await process_frame; ok(main.screens.current == "clip", "B3 a replay is on the screen")
	main.start_match({"kind": "quick", "home": ["lok"], "away": ["mika"], "level": 1, "court": "macau", "rules": RuleSet.make("street")}); await process_frame; ok(main.show_rec == null and not main.demo and main.run.play_until < 0 and main.run.sim.n == 1, "B3 a new match can start from there")
	main.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))
	for x: String in SaveGame.COPIES: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
