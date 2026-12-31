extends SceneTree
## Everybody scores (CR-241): who gets his light, what comes on top, what is said and drawn, and whether the computer looks for the one still without. Part "ai": whole matches of the computer.
const Act = PlayerSim.Act
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1; if not b: bad += 1; print("FAIL ", what, "  ", more)
func fresh(opts := {}, size := 3) -> MatchSim:
	var L := Roster.LIST; var m := MatchSim.new(); m.setup(L.slice(0, size), L.slice(size, size * 2), 5, {"target": 0, "house": "share", "first": 0}.merged(opts, true)); m.phase = MatchSim.Phase.LIVE; m.cleared = true; m.events.clear(); return m
func said(m: MatchSim, t: String) -> Array: return m.events.filter(func(e: Dictionary) -> bool: return e.type == t)
func put(m: MatchSim, who: int, pts := 2) -> Dictionary: m.scored(pts, who, {"assist": -1, "swish": true, "kind": Act.SHOT, "three": pts == 3}); m.phase = MatchSim.Phase.LIVE if m.phase != MatchSim.Phase.OVER else m.phase; return said(m, "BASKET")[-1]
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var only := OS.get_cmdline_user_args(); if only.is_empty() or "rules" in only: _rules(); await _hud()
	if only.is_empty() or "ai" in only: _ai()
	print("bb_share: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
func _rules() -> void:
	var m := fresh(); var e := put(m, 0); ok(m.score == [2, 0] and e.lit == 1 and e.share == 0 and m.lit == [[0], []], "S1 the first one gets his light", str(m.lit))
	e = put(m, 0, 3); ok(m.score == [5, 0] and not e.has("lit") and m.lit[0] == [0], "S1 a second basket of his adds nothing", str(m.score))
	put(m, 4); ok(m.lit == [[0], [4]] and m.score == [5, 2], "S1 the others have their own, and take nothing away", str(m.lit))
	put(m, 1); e = put(m, 2, 3); ok(m.score == [13, 2] and e.share == 3 and e.lit == 3 and e.pts == 6 and m.stats[2].pts == 6 and m.lit == [[], [4]], "S2 with the last one three on top, and it starts again", "%s %s" % [m.score, m.lit])
	e = put(m, 2); ok(e.lit == 1 and m.score == [15, 2], "S2 the next round", str(m.score))
	m = fresh({"target": 11}); m.score = [7, 9]; m.lit = [[0, 1], []]; put(m, 2); ok(m.phase == MatchSim.Phase.OVER and m.winner == 0, "S3 it can win the match", str(m.score))
	m = fresh(); m.fouls = [0, 4]; m.lit = [[1, 2], []]; m.foul(m.players[3], m.players[0]); ok(m.score == [1, 0] and m.lit[0] == [1, 2], "S3 a bonus point is no basket", str(m.score))
	m = fresh({}, 2); put(m, 0); e = put(m, 1); ok(e.share == 3 and m.score == [7, 0], "S3 two of them: three points as well, as the page says", str(m.score))
	m = fresh({}, 1); e = put(m, 0); ok(not e.has("lit") and m.score == [2, 0] and m.house == "" and m.rules().house == "", "S3 alone there is nothing to share, and nobody says so", str(m.score))
	for h: String in Hype.HOUSE:
		if h == "share": continue
		m = fresh({"house": h}); for i in 3: put(m, i)
		ok(m.lit == [[], []] and m.score[0] == 6 and Hype.pull(m, m.players[0]) == 0.0, "S4 no lights on the day '%s'" % h, str(m.score))
	var L: Dictionary = SaveGame.DEFAULTS.last.duplicate(true); L.house = "share"; for k: int in [3, 2, 1]: L.mode = k; ok(RuleSet.agreed(L).house == ("share" if k > 1 else "") and RuleSet.odd(RuleSet.agreed(L)).is_empty() == (k == 1) and (RuleSet.name_of(L) == "std") == (k == 1), "S4 the page for %d a side says what will be played" % k)
	m = fresh({"practice": true}); ok(not Hype.dark(m, m.players[0]), "S4 nor in practice"); ok(RuleSet.make("street", {"house": "share"}).house == "share", "S4 the rule can be asked for")
	m = fresh(); ok(Hype.pull(m, m.players[0]) == 0.0, "S5 nobody first at the start"); m.lit = [[0], []]; ok(Hype.pull(m, m.players[0]) == 0.0 and Hype.pull(m, m.players[1]) > 0.0, "S5 then those without"); m.lit = [[0, 1], []]; ok(Hype.last(m, m.players[2]) and Hype.pull(m, m.players[2]) > 1.0 and not Hype.last(m, m.players[3]), "S5 most of all the last one")
	m.overtime = true; m.over_kind = "golden"; ok(Hype.pull(m, m.players[2]) == 0.0, "S5 not when the next basket ends it")

## Whole matches: they end, the points add up, and the computer finds the last one more often than on an ordinary day.
func _ai() -> void:
	var R := {}
	for h: String in ["", "share"]:
		var c := {"over": 0, "odd": 0, "made": 0, "full": 0, "asked": 0, "his": 0, "secs": 0.0}
		for g in 8:
			var L := Roster.LIST.duplicate(); var r := RandomNumberGenerator.new(); r.seed = 90 + g; for i in range(L.size() - 1, 0, -1): var j := r.randi() % (i + 1); var x: Dictionary = L[i]; L[i] = L[j]; L[j] = x
			var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(L.slice(0, 3), L.slice(3, 6), 300 + g, {"target": 0, "time": 180.0, "house": h}); ai.setup(m, [2, 2, 2, 2, 2, 2], 400 + g); var its := []; for i in 6: its.append(Intent.new())
			var lit := [[], []]          # counted here by itself, so that both days are measured the same way
			while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
				ai.think(m, its); m.step(its)
				for e: Dictionary in m.events:
					if e.type == "SHOT" or e.type == "DUNK": var s: Array = lit[m.players[e.who].team]; if s.size() == 2: c.asked += 1; c.his += int(not e.who in s)
					if e.type == "BASKET" and e.who >= 0:
						c.made += 1; var s: Array = lit[e.team]; if not e.who in s: s.append(e.who)
						if s.size() == 3: s.clear(); c.full += 1
						if h == "share" and s != m.lit[e.team]: c.odd += 1
				m.events.clear()
			c.over += int(m.phase == MatchSim.Phase.OVER); c.secs += m.tick / 60.0; var sum := 0; for s in m.stats: sum += int(s.pts)
			c.odd += int(sum != m.score[0] + m.score[1])
		R[h] = c; print("  day '%s': 8 matches, %d baskets, all lit %d times, of %d shots with one missing %d were his" % [h, c.made, c.full, c.asked, c.his])
	ok(R.share.over == 8 and R.share.odd == 0, "S6 every match ends and the score is the sum of its players", str(R.share)); ok(R.share.full >= 8, "S6 it comes up about once a match", str(R.share.full))
	ok(float(R.share.his) / R.share.asked > float(R[""].his) / R[""].asked, "S6 the computer looks for the last one")

## What is said of it by the real events of a real match, and that nothing breaks while it is drawn.
func _hud() -> void:
	SaveGame.path = "user://test_bb_share.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	var main := Main.new(); root.add_child(main); for i in 6: await process_frame
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); main.start_match({"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau", "seed": 21, "first": 0, "rules": RuleSet.make("street", {"house": "share"})}); for i in 4: await process_frame
	main.run.running = false; var h := main.hud; h.set_process(false); var m := main.run.sim; m.phase = MatchSim.Phase.LIVE
	for t in 2:
		for i in 4:
			var who: int = t * 3 + [0, 0, 1, 2][i]; h.pops.clear(); h.tags.clear(); m.events.clear(); var e := put(m, who); h._on(e); var want: String = [Tx.s("share.n", [1, 3]), "", Tx.s("share.n", [2, 3]), Tx.s("share.all", [3])][i]
			ok(h.pops.size() == 1 and (want in h.pops[0].sub if want != "" else not Tx.s("share.n", ["", 3]).left(2) in h.pops[0].sub), "S7 one plate says it, basket %d of side %d" % [i, t], str(h.pops)); h.queue_redraw(); await process_frame
	h.pops.clear(); h._on({"type": "BASKET", "who": 0, "team": 0, "loose": true, "lit": 2, "share": 0, "pts": 2}); ok(Tx.s("share.n", [2, 3]) in h.pops[0].sub, "S7 also of a ball that fell in by itself")
	ok(h.low() > 60.0, "S7 the advice keeps clear of the faces"); main.queue_free(); await process_frame
