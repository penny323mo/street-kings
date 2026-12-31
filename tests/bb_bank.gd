extends SceneTree
## The trick bank in basketball (CR-240): what goes in, who gets it, what is left of it. Part "ai": whole matches of the computer.
const Act = PlayerSim.Act
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1; if not b: bad += 1; print("FAIL ", what, "  ", more)
func fresh(opts := {}) -> MatchSim:
	var L := Roster.LIST; var m := MatchSim.new(); m.setup(L.slice(0, 3), L.slice(3, 6), 5, {"target": 0, "house": "bank", "first": 0}.merged(opts, true)); m.phase = MatchSim.Phase.LIVE; m.cleared = true; m.events.clear(); return m
func said(m: MatchSim, t: String) -> Array: return m.events.filter(func(e: Dictionary) -> bool: return e.type == t)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var only := OS.get_cmdline_user_args(); if only.is_empty() or "rules" in only: _rules(); await _hud()
	if only.is_empty() or "ai" in only: _ai()
	print("bb_bank: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
func _rules() -> void:
	var m := fresh(); Hype.add(m, m.players[0], "ankles"); Hype.add(m, m.players[1], "fooled"); ok(m.bank == [3, 0] and said(m, "BANK").size() == 2 and said(m, "BANK")[1].n == 3, "B1 ankles 2, a fake 1", str(m.bank))
	Hype.add(m, m.players[0], "chain"); Hype.add(m, m.players[0], "dunk"); ok(m.bank == [3, 0], "B1 nothing else puts points by", str(m.bank))
	Hype.add(m, m.players[0], "ankles"); Hype.add(m, m.players[0], "ankles"); ok(m.bank == [5, 0] and said(m, "BANK").size() == 3, "B1 five at most, no word when nothing is added", str(m.bank))
	var k := fresh(); Hype.tick(k); for i in 3: Hype.trick(k, k.players[0], "combo")
	for i in 2: Hype.trick(k, k.players[1], "pass")
	ok(k.bank == [3, 0], "B1 two for a combination and one for a pass in each attack", str(k.bank)); k.offense = 1; Hype.tick(k); k.offense = 0; Hype.tick(k); Hype.trick(k, k.players[1], "pass"); ok(k.bank == [4, 0], "B1 and the next attack counts anew", str(k.bank))
	m.scored(2, 1, {"assist": -1, "swish": true, "kind": Act.SHOT}); var e: Dictionary = said(m, "BASKET")[0]; ok(m.score == [7, 0] and m.bank == [0, 0] and m.stats[1].pts == 7 and e.pts == 7 and e.bank == 5 and not Hype.is_three(e.merged({"three": false})), "B2 my basket brings it all", str(m.score))
	m = fresh(); m.bank = [4, 1]; m.scored(2, 3, {"assist": -1, "swish": true, "kind": Act.SHOT}); ok(m.score == [0, 3] and m.bank == [0, 0], "B2 theirs takes mine away", str(m.score))
	m = fresh(); m.bank = [1, 0]; m.scored(2, 0, {"loose": true, "swish": false}); ok(m.score == [3, 0] and m.players[0].energy == 28.0, "B2 two and one is no three", "%s %s" % [m.score, m.players[0].energy])
	m = fresh(); m.bank = [4, 2]; Hype.stop(m, m.players[4]); ok(m.bank == [0, 5] and m.score == [0, 0] and said(m, "BANK")[-1].add == 3, "B3 a stop takes it over, five at most", str(m.bank))
	m = fresh(); m.bank = [0, 2]; Hype.stop(m, m.players[4]); ok(m.bank == [0, 2] and said(m, "BANK").is_empty(), "B3 nothing there, nothing said", str(m.bank))
	m = fresh({"target": 11}); m.score = [7, 9]; m.bank = [2, 0]; m.scored(2, 0, {"assist": -1, "swish": true, "kind": Act.SHOT}); ok(m.phase == MatchSim.Phase.OVER and m.winner == 0, "B4 it can win the match", str(m.score))
	m = fresh(); m.fouls = [0, 4]; m.bank = [2, 1]; m.foul(m.players[3], m.players[0]); ok(m.score == [1, 0] and m.bank == [2, 1], "B4 a bonus point is no basket", "%s %s" % [m.score, m.bank])
	for h: String in Hype.HOUSE:
		if h == "bank": continue
		m = fresh({"house": h}); Hype.add(m, m.players[0], "ankles"); Hype.stop(m, m.players[3]); m.scored(2, 0, {"assist": -1, "swish": true, "kind": Act.SHOT}); ok(m.bank == [0, 0] and said(m, "BANK").is_empty() and m.score[0] == 2, "B5 no bank on the day '%s'" % h, str(m.score))
	m = fresh({"practice": true}); Hype.add(m, m.players[0], "ankles"); ok(m.bank == [0, 0], "B5 nor in practice")
	ok(RuleSet.make("street", {"house": "bank"}).house == "bank", "B5 the rule can be asked for")
## Whether it comes up often enough to be a game: whole matches, short, by every size.
func _ai() -> void:
	var c := {"in": 0, "take": 0, "cash": 0, "pts": 0, "all": 0, "lost": 0}; var games := 0; var over := 0; var odd := 0; var secs := 0.0
	for size: int in [1, 2, 3, 3]:
		for g in 2:
			var L := Roster.LIST.duplicate(); var r := RandomNumberGenerator.new(); r.seed = 90 + games; for i in range(L.size() - 1, 0, -1): var j := r.randi() % (i + 1); var x: Dictionary = L[i]; L[i] = L[j]; L[j] = x
			var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(L.slice(0, size), L.slice(size, size * 2), 300 + games, {"target": 21, "time": 180.0, "house": "bank"}); var lv := []; lv.resize(size * 2); lv.fill(2); ai.setup(m, lv, 400 + games); var its := []; for i in size * 2: its.append(Intent.new())
			var had := [0, 0]
			while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
				had = m.bank.duplicate(); ai.think(m, its); m.step(its)
				for e: Dictionary in m.events:
					if e.type == "BANK": if e.of == "stop": c.take += 1
					if e.type == "BANK" and e.of != "stop": c["in"] += 1
					if e.type == "BASKET": c.all += 1; c.cash += int(e.has("bank")); c.pts += e.get("bank", 0); c.lost += int(had[1 - e.team] > 0)
				m.events.clear()
			games += 1; over += int(m.phase == MatchSim.Phase.OVER); secs += m.tick / 60.0; var sum := 0; for s in m.stats: sum += int(s.pts)
			odd += int(sum != m.score[0] + m.score[1])
	print("  %d matches, %.0f s each: tricks %d, taken over %d, cashed %d of %d baskets, %d points, gone %d" % [games, secs / games, c["in"], c.take, c.cash, c.all, c.pts, c.lost]); ok(over == games and odd == 0, "B6 every match ends and the score is the sum of its players", "%d %d" % [over, odd]); ok(c["in"] > 0 and c.cash > 0, "B6 it does come up")

## What is said of it, by the real events in a real match: one plate for the deed and its worth.
func _hud() -> void:
	SaveGame.path = "user://test_bb_bank.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	var main := Main.new(); root.add_child(main); for i in 6: await process_frame
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); main.start_match({"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau", "seed": 21, "first": 0, "rules": RuleSet.make("street", {"house": "bank"})}); for i in 4: await process_frame
	main.run.running = false; var h := main.hud; h.set_process(false); var m := main.run.sim; m.phase = MatchSim.Phase.LIVE
	for who: int in [0, 4]:
		for k: String in ["combo", "pass", "fooled", "ankles", "block", "steal"]:
			h.tags.clear(); h.pops.clear(); m.events.clear(); m.tricks = []; m.tick += 1; m.bank = [0, 0]; var p := m.players[who]; p.chain = 2
			match k:
				"combo": m.emit("MOVE", who, {"act": PlayerSim.Act.CROSS, "chain": 2, "place": false, "sig": false}); Hype.trick(m, p, k)
				"pass": Hype.trick(m, p, k)
				"fooled": m.emit("FOOLED", who, {"on": 3 if who == 0 else 1}); Hype.add(m, p, k)
				"ankles": m.emit("ANKLES", who, {"on": 3 if who == 0 else 1, "down": false}); Hype.add(m, p, k)
				"block": m.bank[1 - p.team] = 3; m.emit("BLOCK", who, {"on": 3 if who == 0 else 1, "st": "swat"}); Hype.stop(m, p)
				"steal": m.bank[1 - p.team] = 3; Hype.stop(m, p); m.emit("STEAL", who, {"on": 3 if who == 0 else 1})
			for e: Dictionary in m.events.duplicate(): h._on(e)
			m.events.clear(); var want := Tx.s("bank.take", [3]) if k in ["block", "steal"] else Tx.s("bank.n", [2 if k == "ankles" else 1])
			var words: Array = h.tags.map(func(t: Dictionary) -> String: return t.text) + h.pops.map(func(q: Dictionary) -> String: return q.text + " / " + q.sub)
			ok(words.size() == 1 and want in words[0], "B7 one plate says what %s by %d is worth" % [k, who], str(words))
	main.queue_free(); await process_frame
