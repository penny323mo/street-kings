extends SceneTree
## CR-065: rules that people on a court agree on. Whole matches, AI against AI, under every choice: they end, for the reason the rules give, and the ball goes to the right side.
var bad := 0; var n_ := 0
func ok(c: bool, what: String, more := "") -> void: n_ += 1; if not c: bad += 1; print("FAIL %s  %s" % [what, more])
func last(ch := {}) -> Dictionary: var d: Dictionary = SaveGame.DEFAULTS.last.duplicate(true); d.merge(ch, true); return d

## One match; what happened in it.
func play(ch: Dictionary, seed_: int, n := 3) -> Dictionary:
	var L := Roster.LIST; var r := MatchRunner.new(); root.add_child(r); r.set_physics_process(false)
	r.start(L.slice(0, n), L.slice(3, 3 + n), [2, 2, 2, 2, 2, 2].slice(0, n * 2), seed_, RuleSet.opts(RuleSet.agreed(last(ch))))
	var m := r.sim; var o := {"wrong": 0, "baskets": 0, "late": 0, "stuck": 0, "past": 0, "holds": [], "deuce": 0, "ot": false, "base": [0, 0], "long": 0.0}; var st := {"by": -1, "t0": 0}; var k := 0
	r.happened.connect(func(e: Dictionary) -> void:
		if e.type == "BASKET":
			st.by = e.team; o.baskets += 1
			if st.t0 > 0: o.holds.append((m.tick - st.t0) * Court.TICK)
			st.t0 = 0
		elif e.type == "LIVE":
			if st.by >= 0 and (m.players[e.who].team == st.by) != bool(m.keep): o.wrong += 1
			st.by = -1; st.t0 = m.tick
		elif e.type in ["FOUL", "VIOLATION", "OVERTIME", "STEAL"]:
			st.by = -1; st.t0 = 0; o.late += int(e.type == "VIOLATION" and e.why == "SHOT_CLOCK")
		elif e.type == "CHECK_TIMEOUT": o.stuck += 1
		elif e.type == "DEUCE": o.deuce += 1)
	while m.phase != MatchSim.Phase.OVER and k < 90000:
		r.tick(); k += 1
		if m.overtime and not o.ot: o.ot = true; o.base = m.score.duplicate()
	o["over"] = m.phase == MatchSim.Phase.OVER; o["why"] = m.over_reason; o["score"] = m.score.duplicate(); o["win"] = m.winner; o["sim_time"] = m.tick * Court.TICK; r.free(); return o

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var part := "all"; for a in OS.get_cmdline_user_args(): part = a
	if part in ["all", "data"]: _data()
	if part in ["all", "a"]: _choices([{}, {"keep": true}, {"shot": 8}, {"shot": 24}], 40)
	if part in ["all", "b"]: _choices([{"shot": 0}, {"margin": 2}, {"shot": 0, "keep": true, "margin": 2}, {"ot": "four", "house": "lock"}], 80)
	if part in ["all", "ends"]: _ends(); await _screens()
	print("court_rules %s: %d checks, %d failed" % [part, n_, bad]); quit(1 if bad else 0)

func _data() -> void:
	ok(RuleSet.agreed(last()) == RuleSet.SETS.street, "the standard is the street set", str(RuleSet.agreed(last()))); ok(RuleSet.name_of(last()) == "std", "and is called so")
	for a: Dictionary in RuleSet.AGREED: ok(RuleSet.name_of(last(a)) == a.id, "a preset knows its name: " + a.id, RuleSet.name_of(last(a)))
	ok(RuleSet.name_of(last({"shot": 24})) == "", "a mixture has none"); var o := RuleSet.agreed(last({"shot": 0, "margin": 2, "keep": true, "ot": "four"})); ok(not o.shot_clock and o.margin == 2 and o.keep and o.overtime == "four", "every choice arrives", str(o))
	ok(RuleSet.make("street", {"margin": 7, "keep": 3, "shot_seconds": -1}) == RuleSet.SETS.street, "nonsense is dropped"); ok(RuleSet.opts({"time": 60.0, "target": 7, "shot_clock": true, "practice": false, "overtime": "golden"}).shot_seconds == 12.0, "an old recording has the old rules")
	var d := SaveGame.legal(_with({"shot": 13, "margin": 5, "ot": "penalties", "keep": true})); ok(d.last.shot == 12 and d.last.margin == 0 and d.last.ot == "golden" and d.last.keep == true, "a bad value becomes the standard, the ones beside it stay", str(d.last))
	for id: String in RuleSet.SETS: ok(id == "street" or not RuleSet.SETS[id].keep and RuleSet.SETS[id].margin == 0 and RuleSet.SETS[id].shot_seconds == (9.0 if id == "train" else 12.0), "the other modes keep their rules: " + id)
	# rules that no screen offers, but that are data all the same
	var L := Roster.LIST; var m := MatchSim.new(); m.setup([L[0]], [L[1]], 5, RuleSet.opts(RuleSet.make("street", {"clear": false, "fouls": 2}))); m.phase = MatchSim.Phase.LIVE; m.offense = 0; m.players[1].pos = Vector2(0, 2); BallPlay.gain(m, m.players[1], "STEAL"); ok(m.cleared and m.offense == 1, "without the clearing rule a ball won under the ring can go straight in")
	m.foul(m.players[0], m.players[1]); ok(m.score == [0, 0], "one foul of two"); m.phase = MatchSim.Phase.LIVE; m.foul(m.players[0], m.players[1]); ok(m.score == [0, 1], "the second gives a point", str(m.score)); m = MatchSim.new(); m.setup([L[0]], [L[1]], 5, RuleSet.opts(RuleSet.make("street"))); m.phase = MatchSim.Phase.LIVE; m.offense = 0; m.players[1].pos = Vector2(0, 2); BallPlay.gain(m, m.players[1], "STEAL"); ok(not m.cleared, "by the standard rule it has to go out")
func _with(ch: Dictionary) -> Dictionary: var d: Dictionary = SaveGame.DEFAULTS.duplicate(true); d.last.merge(ch, true); return d

func _choices(list: Array, seed_: int) -> void:
	for ch: Dictionary in list:
		var hold := []; var sum := {"wrong": 0, "stuck": 0, "late": 0, "baskets": 0, "deuce": 0}; var over := 0; var close := 0; var why := {}
		for k in 9:
			var c := ch.duplicate(); c["target"] = [11, 7, 21][k % 3]; c["time"] = [180, 120, 300][k % 3]; var o := play(c, seed_ + k, 3 - k / 3); over += int(o.over); hold += o.holds; why[o.why] = why.get(o.why, 0) + 1
			for x: String in sum: sum[x] += o[x]
			if o.why == "TARGET" and ch.get("margin", 0) > absi(o.score[0] - o.score[1]): close += 1
		hold.sort(); var mid: float = hold[hold.size() / 2] if hold.size() else 0.0; var s := str(ch) if ch.size() else "standard"; print("     %s: %s, median attack %.1f s, %s" % [s, why, mid, sum])
		ok(over == 9, s + ": every match ends"); ok(sum.wrong == 0 and sum.baskets > 40, s + ": after a basket the right side starts", str(sum)); ok(sum.stuck == 0, s + ": nobody waits for ever for the ball", str(sum)); ok(close == 0, s + ": won by enough")
		if ch.get("shot", 12) == 0: ok(sum.late == 0 and mid <= 14.0, s + ": no whistle for time, and nobody dribbles for ever", "%.1f" % mid)

## The ends themselves, on set scores: a basket is given to a side and the simulation decides.
func _at(ch: Dictionary, a: int, b: int, ot := false) -> MatchSim:
	var L := Roster.LIST; var m := MatchSim.new(); m.setup([L[0]], [L[1]], 5, RuleSet.opts(RuleSet.agreed(last(ch)))); m.phase = MatchSim.Phase.LIVE; m.score = [a, b]; if ot: m.score = [9, 9]; m._end_period(); m.phase = MatchSim.Phase.LIVE; m.score = [9 + a, 9 + b]
	return m
func _ends() -> void:
	var by2 := {"margin": 2, "target": 21}; var m := _at(by2, 19, 20); m.scored(2, 0); ok(m.phase != MatchSim.Phase.OVER and m.events.any(func(e: Dictionary) -> bool: return e.type == "DEUCE"), "21:20 is not enough, and it is said"); m.phase = MatchSim.Phase.LIVE; m.scored(2, 0); ok(m.phase == MatchSim.Phase.OVER and m.winner == 0 and m.over_reason == "TARGET", "23:20 is")
	m = _at(by2, 19, 20); m.scored(2, 0); m.phase = MatchSim.Phase.LIVE; m.scored(2, 1); ok(m.phase != MatchSim.Phase.OVER, "21:22 is not"); m.phase = MatchSim.Phase.LIVE; m.clock_pending = true; m._end_period(); ok(m.phase == MatchSim.Phase.OVER and m.winner == 1 and m.over_reason == "TIME", "when the time is up one point is enough")
	m = _at(by2, 20, 20); ok(m.match_point(0) and m.match_point(1), "20:20: the next basket wins, for both"); m = _at(by2, 19, 20); ok(not m.match_point(0) and m.match_point(1), "19:20: only for the one in front"); m = _at({"target": 21}, 19, 20); ok(m.match_point(0), "by the standard rule for both")
	m = _at({"ot": "four"}, 0, 0, true); m.scored(3, 0); ok(m.phase != MatchSim.Phase.OVER, "three points of overtime are not four"); m.phase = MatchSim.Phase.LIVE; m.scored(2, 1); ok(m.phase != MatchSim.Phase.OVER, "nor are two for the others"); m.phase = MatchSim.Phase.LIVE; m.scored(2, 1); ok(m.phase == MatchSim.Phase.OVER and m.winner == 1 and m.over_reason == "GOLDEN", "four are, whoever led before")
	m = _at({}, 0, 0, true); m.scored(2, 1); ok(m.phase == MatchSim.Phase.OVER and m.winner == 1, "by the standard rule the next basket wins")
	m = _at(by2, 20, 20); m.fouls = [4, 0]; m.foul(m.players[0], m.players[1]); ok(m.score == [20, 21] and m.phase != MatchSim.Phase.OVER, "a bonus point alone does not win by two", str(m.score)); m = _at({"margin": 2, "target": 21, "house": "lock"}, 20, 20); Hype.stop(m, m.players[0]); Hype.decided(m); ok(m.phase != MatchSim.Phase.OVER, "nor does a point for a stop"); Hype.stop(m, m.players[0]); Hype.decided(m); ok(m.phase == MatchSim.Phase.OVER and m.winner == 0, "two of them do")

## The way a player goes: quick match, rules, a set, one change, start. What was chosen is what is played, seen and kept.
func _press(n: Node, l: String) -> bool:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion(): n.pressed.emit(); return true
	return n.get_children().any(func(c: Node) -> bool: return _press(c, l))
func _wait(n := 3) -> void: for i in n: await process_frame
func _screens() -> void:
	SaveGame.path = "user://test_rules.json"
	for f: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + f): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + f))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var main := Main.new(); root.add_child(main); await _wait(6); var S := main.screens; var L: Dictionary = SaveGame.data.last
	S.go("setup"); await _wait(); ok(_press(S, Tx.s("agreed.std") + Tx.s("gap")), "the quick match has a button for the rules"); await _wait(); ok(S.current == "rules", "and it opens them", S.current)
	ok(_press(S, Tx.s("agreed.old")), "a set can be chosen"); await _wait(); ok(RuleSet.name_of(L) == "old", "and is kept", str(L)); ok(_press(S, Tx.s("rule.ot.golden")), "one rule can be changed"); await _wait(); ok(L.ot == "four" and RuleSet.name_of(L) == "" and L.keep, "alone", str(L))
	SaveGame.load_all(); L = SaveGame.data.last; ok(L.ot == "four" and L.keep and int(L.shot) == 0 and int(L.margin) == 2, "after a restart it is still there", str(L)); S.go("rules"); await _wait(); ok(_press(S, Tx.s("rules.done")), "done"); await _wait(); ok(S.current == "setup", "leads back", S.current)
	S.quick(); await _wait(8); var m := main.run.sim; ok(not main.demo and not m.use_shot_clock and m.keep and m.margin == 2 and m.over_kind == "four", "the match has the rules that were chosen", str(m.rules())); ok(main.hud.pops.size() == 1 and main.hud.pops[0].sub == RuleSet.words(["shot.0", "keep.true", "margin.2", "ot.four"]), "and says so at the start", str(main.hud.pops)); main.to_menu(); await _wait()
	main.start_match({"kind": "career", "stage": 0, "home": ["lok"], "away": ["mika"], "level": 0, "mate_level": 2, "court": "macau", "rules": RuleSet.make("road", {"target": 7})}); await _wait(8); m = main.run.sim; ok(m.use_shot_clock and not m.keep and m.margin == 0 and main.hud.pops.is_empty(), "the street road keeps its own", str(m.rules())); main.free()
