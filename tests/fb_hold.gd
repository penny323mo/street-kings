extends SceneTree
## CR-206: hold the pitch. Two goals and the losers go off.   godot --headless --path game -s ../tests/fb_hold.gd [-- part=rules|play|pages|styles] [style=press …]     exit 1 on failure; styles only when asked for, about a minute each
##   H1 the steps, the ways of playing, the cards: each does what it says and only to one side     H2 the way through the menu: start, win, card, next team, lose
##   H3 leaving and starting again are a defeat     H4 the save     H5 basketball is untouched     H6 the pages on a telephone, 16:9 and a tablet, in both languages
##   H8 when everything else is done the card on the first page asks for one more team than ever
##   H7 a team plays the way that was announced: the same four matches with and without it, counted (SIMULATED, says nothing about who wins)
var main: Main
var n := 0; var bad := 0
func ok(c: bool, t: String, s := "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL %s  %s" % [t, s])
func frames(k := 2) -> void: for i in k: await process_frame
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_fb_hold.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var part := ""
	for x in OS.get_cmdline_user_args(): if x.begins_with("part="): part = x.trim_prefix("part=")
	if part == "styles":
		var only := ""; for x in OS.get_cmdline_user_args(): if x.begins_with("style="): only = x.trim_prefix("style=")
		var plain := counts(""); for s: Dictionary in FbHold.STYLES: if only in ["", s.id]: _style(s.id, plain, counts(s.id))
		print("fb_hold: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0); return
	if part in ["", "rules"]: _rules(); _aim(); _save()
	main = Main.new(); root.add_child(main); await frames(4)
	if part in ["", "play"]: await _play()
	if part in ["", "pages"]: await _pages()
	print("fb_hold: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
func run_of(streak: int, cards := [], seed_ := 7) -> Dictionary: var r := FbHold.new_run("lok", ["bao", "mika"], "areia"); r.streak = streak; r.cards = cards; r.seed = seed_; return r

func _rules() -> void:
	var was := FbRoster.FB.hash(); var levels := []
	for k in 12: var m := FbHold.run_match(run_of(k)); levels.append(int(m.level)); ok(m.level == HoldLadder.grade(k) or m.boost > 0 and HoldLadder.grade(k) == 5, "H1 the step the ladder shows", str([k, m.level, m.boost])); ok(m.away.size() == 3 and not m.away.any(func(x: String) -> bool: return x in m.home), "H1 two teams of three", str(m.away)); ok(m.mate_level <= 3, "H1 my own do not win it for me")
	ok(levels[0] == 0 and levels[-1] == 4 and range(11).all(func(i: int) -> bool: return levels[i] <= levels[i + 1]), "H1 never easier than before", str(levels))
	for sd in 20:          # five ways of playing before one comes again
		var l := range(10).map(func(k: int) -> String: return FbHold.style(run_of(k, [], sd)).id); var a := {}; var b := {}
		for i in 5: a[l[i]] = 1; b[l[i + 5]] = 1
		ok(a.size() == 5 and b.size() == 5, "H1 all five, then all five again", str(l))
	for c: Dictionary in FbHold.CARDS:
		var m := FbHold.run_match(run_of(0, [c.id])); var home := FbMatch._with(m, 0); var away := FbMatch._with(m, 1); var plain := FbHold.run_match(run_of(0)); var h0 := FbMatch._with(plain, 0); var a0 := FbMatch._with(plain, 1)
		for i in 3:
			for k: String in FbRoster.KEYS: ok(int(home[i].fb[k]) == mini(99, int(h0[i].fb[k]) + int(c.k.get(k, 0))) and away[i].fb[k] == a0[i].fb[k], "H1 the card %s helps us and nobody else" % c.id, "%s %s" % [home[i].id, k])
		ok(not Career.card_title(c.id).is_empty() and str(c.k.values()[0]) in Career.card_text(c) and c.k.values().all(func(v: int) -> bool: return v == c.k.values()[0]), "H1 the card says what it does", Career.card_text(c)); ok(StreetCard.FOOT.has(c.id) and not StreetCard.LOOK.has(c.id), "H1 a picture of its own", c.id)
	var tones := {}; for k: String in StreetCard.FOOT: tones[StreetCard.FOOT[k][1]] = 1
	ok(tones.size() == FbHold.CARDS.size() and StreetCard.FOOT.size() == FbHold.CARDS.size(), "H1 each its own colour")
	var late := FbHold.run_match(run_of(9)); var tough := FbMatch._with(late, 1); ok(late.boost == Career.hold_boost(9) and late.boost > 0 and range(3).all(func(i: int) -> bool: return FbRoster.KEYS.all(func(k: String) -> bool: return int(tough[i].fb[k]) == mini(99, int(FbRoster.FB[late.away[i]][k]) + int(late.boost)))), "H1 after eight wins they are better men, too", str(late.boost))
	for k in 5:
		var r := run_of(k); var s := Career.scout(r); var st := FbHold.style(r); var m := FbHold.run_match(r); var who: Dictionary = FbMatch._with(m, 1)[m.away.find(s.id)]
		ok(s.kind == st.id and s.key in st.keys and int(who.fb[s.key]) == int(s.value) and s.level == m.level and FbText.TABLE.has("scout." + s.kind) and FbText.TABLE.has("grow." + s.key), "H1 what is said of the next team is so", str(s))
		for key: String in st.ai: ok(absf(float(who.fb.ai[key]) - clampf(float(FbRoster.FB[s.id].ai.get(key, 0.0)) + float(st.ai[key]), -1.0, 1.0)) < 0.001, "H1 and it plays that way", key)
	ok(FbRoster.FB.hash() == was, "H1 the table of the players stays as it is"); var r := run_of(3, ["dash"]); var o := Career.offer(r); ok(o.size() == 3 and o.all(func(c: Dictionary) -> bool: return FbHold.is_card(c.id) and c.id != "dash"), "H1 three cards of football, none twice", str(o)); ok(Career.offer(run_of(8, FbHold.CARDS.map(func(c: Dictionary) -> String: return c.id))).is_empty(), "H1 and none when one has them all")
	# basketball as it was
	var b := Career.new_run("lok", ["bao", "mika"]); b.seed = 5; b.streak = 2; var bm := Career.run_match(b); ok(bm.kind == "htc" and not bm.has("sport") and bm.away.size() == 3 and Career.offer(b).all(func(c: Dictionary) -> bool: return StreetCard.LOOK.has(c.id)) and Career.again(b).streak == 0 and not Career.again(b).has("sport"), "H5 the hold of basketball is its own")
func counts(st: String) -> Dictionary:
	var c := {"shots": 0, "far": 0, "passes": 0, "skills": 0, "tackles": 0, "with": 0, "without": 0, "wants": 0.0, "k": 0}
	for sd in 16:          # five matches have some twenty shots: too few to compare (CR-231)
		var m := FbSim.new(); m.setup(["lok", "bao", "mika"].map(FbRoster.by_id), ["rocco", "imani", "chiu"].map(func(x: String) -> Dictionary: return FbHold.foe(x, {"style": st})), 100 + sd, {"time": 90.0, "target": 0}); var ai := FbAI.new(); ai.setup(m, [3, 3, 3, 3, 3, 3], 100 + sd); var its := []; var won := -1; var t := 0; var was := {}
		for i in 6: its.append(FbIntent.new())
		while m.phase != FbSim.Phase.OVER and t < 6600:
			t += 1; ai.think(m, its); m.step(its); if m.phase != FbSim.Phase.LIVE: won = -1; continue
			if m.owner >= 3:
				c["with"] += 1
				if won < 0: won = t
			elif m.owner >= 0:
				c.without += 1; won = -1
			for i in [3, 4, 5]:
				var a: int = m.players[i].act; if a == was.get(i, 0): continue
				was[i] = a
				if a in [FbPlayer.Act.SHOT, FbPlayer.Act.CHIP]: c.shots += 1; c.far += int(m.players[i].pos.distance_to(FbPitch.goal(1)) > 8.0)
				elif a == FbPlayer.Act.PASS: c.passes += 1
				elif a == FbPlayer.Act.SKILL: c.skills += 1
				elif a in [FbPlayer.Act.TACKLE, FbPlayer.Act.SLIDE]: c.tackles += 1
			if won > 0 and t - won == 60 and not m.opens(): for i in [3, 4, 5]: if i != m.owner: c.wants += m.ball.flat().x - ai.minds[i].goal.x; c.k += 1
	return c
func _style(st: String, p: Dictionary, c: Dictionary) -> void:
	var per := func(x: Dictionary, k: String, of_: String) -> float: return float(x[k]) / maxf(float(x[of_]), 1.0)
	var v: Array = {"press": [per.call(c, "tackles", "without"), per.call(p, "tackles", "without"), 1.15], "shots": [per.call(c, "far", "with"), per.call(p, "far", "with"), 1.3], "passes": [per.call(c, "passes", "shots"), per.call(p, "passes", "shots"), 1.3],
		"tricks": [per.call(c, "skills", "with"), per.call(p, "skills", "with"), 1.3], "rush": [6.0 + per.call(c, "wants", "k"), 6.0 + per.call(p, "wants", "k"), 1.25]}[st]
	print("     %s: %.4f, without it %.4f, that is %.2f times" % [st, v[0], v[1], v[0] / v[1]]); ok(v[0] >= v[1] * v[2], "H7 %s: they play the way it was said" % st, "%s against %s" % [c, p])
func _aim() -> void:
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true); var D := FbCareer.d(); ok(FbGoals.next().go == "fb_league", "H8 the league first")
	for i in FbCareer.DISTRICTS.size(): D.league[str(i)] = 3
	ok(FbGoals.next().go == "fb_feats", "H8 then the feats")
	for f: Dictionary in FbCareer.FEATS: D.feats[f.id] = 1
	D.hold.best = 4; var g := FbGoals.next()
	ok(g.go == "fb_hold" and g.have == 4 and g.need == 5, "H8 and then one more team than ever", str(g)); SaveGame.data.fb = FbCareer.FRESH.duplicate(true)
func _save() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); FbCareer.d().hold.best = 6; var code := SaveGame.encode(SaveGame.data); var back: Dictionary = SaveGame.decode(code).data; ok(int(back.fb.hold.best) == 6 and int(back.htc.best) == 0, "H4 the best goes along in the code", str(back.fb.hold))
	for x: Variant in [null, 5, [], {}, {"best": -1}, {"best": "9"}, {"best": NAN}, {"best": 1e12}, {"best": []}]: var g := FbCareer.mend({"hold": x}, ["lok"]); ok(g.hold == {"best": 0}, "H4 nonsense is nothing", str(x))
	ok(FbCareer.mend({}, ["lok"]).hold == {"best": 0}, "H4 a save from before"); SaveGame.data = SaveGame.DEFAULTS.duplicate(true)

func find(t: String, c: Node = main.screens) -> SlantButton:
	if c is SlantButton and c.label == t and not c.is_queued_for_deletion(): return c
	for x in c.get_children(): var b := find(t, x); if b != null: return b
	return null
func press(t: String) -> void:
	var b := find(t); ok(b != null and not b.disabled, "a button '%s' on %s" % [t, main.screens.current]); if b == null: return
	b.pressed.emit(); await frames(3)
## Straight to the end of the match that is on, with this score.
func end(us: int, them: int) -> void:
	var m := main.fb.run.sim; ok(main.fb.run.human == 0 and m.target == FbHold.TARGET and absf(m.clock - FbHold.TIME) < 1.0, "H2 two goals, two minutes", str([m.target, m.clock])); m.score = [us, them]; m.winner = 0 if us > them else 1; m.over_reason = "goals"; m.phase = FbSim.Phase.OVER; main.fb.over_t = 4.1; await frames(4)
	if main.screens.current == "fb_clip": await press(Tx.s("clip.skip"))
	ok(main.screens.current == "fb_results", "H2 the result", main.screens.current)
func _play() -> void:
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true)          # the parts before this one have settled matches of their own
	SaveGame.data.last.sport = "football"; SaveGame.data.last.me = "lok"; var bb: Dictionary = SaveGame.data.totals.duplicate(true); var htc: Dictionary = SaveGame.data.htc.duplicate(true); main.screens.go("fb_hub"); await frames(3)
	await press(Tx.s("menu.hold")); ok(main.screens.current == "fb_hold", "H2 the page", main.screens.current); await press(Tx.s("hold.start")); var run: Dictionary = main.cfg.run; ok(main.cfg.kind == "hold" and main.fb != null and main.fb.hud.names == [Tx.s("hold.champ"), Tx.s("hold.team", [1])], "H2 the first team", str(main.fb.hud.names))
	await end(2, 0); ok(run.streak == 1 and FbHold.best() == 1 and main.screens.ctx.lines.any(func(l: Array) -> bool: return l[0] == FbText.s("line.hold")), "H2 a win counts, and it is my best"); await press(Tx.s("res.card")); ok(main.screens.current == "card", "H2 a card"); var o := Career.offer(run); ok(find(o[0].t) != null and find(o[2].t) != null, "H2 three to choose from")
	await press(o[1].t); ok(main.cfg.run.cards == [o[1].id] and main.cfg.home == [run.me] + run.mates and main.cfg.pitch == run.pitch, "H2 the same three on the same pitch"); var k: String = Career.offer(run_of(0)).front().k.keys()[0]; ok(k != "", "a key"); var c: Dictionary = FbHold.CARDS.filter(func(x: Dictionary) -> bool: return x.id == o[1].id)[0]
	for key: String in c.k: ok(int(main.fb.run.sim.players[0].data.fb[key]) == mini(99, int(FbRoster.FB.lok[key]) + int(c.k[key])), "H2 the card is on the pitch", key)
	ok(main.fb.hud.names[1] == Tx.s("hold.team", [2]), "H2 the second team"); await end(0, 2); ok(run.over and run.streak == 1 and FbHold.best() == 1, "H2 a defeat ends it"); await press(Tx.s("res.hold")); ok(main.screens.current == "fb_hold", "H2 and another try")
	var g := int(FbCareer.d().totals.games); ok(g == 2 and int(FbCareer.d().totals.wins) == 1, "H2 both count as matches", str(FbCareer.d().totals))
	await press(Tx.s("hold.start")); main.cfg.run.streak = 3; main.pause(); await frames(3); var b := find(Tx.s("pause.leave")); ok(b != null and b.sub == Tx.s("pause.loses", [3]), "H3 it is said before"); await press(Tx.s("pause.restart")); ok(main.cfg.run.streak == 0 and main.cfg.kind == "hold" and FbHold.is_run(main.cfg.run) and main.cfg.run.pitch == _pitch(), "H3 again: from the first team"); main.pause(); await frames(3); await press(Tx.s("pause.leave")); ok(int(FbCareer.d().totals.games) == g + 2 and int(FbCareer.d().totals.row) == 0, "H3 both are defeats", str(FbCareer.d().totals.games))
	ok(SaveGame.data.totals.hash() == bb.hash() and SaveGame.data.htc.hash() == htc.hash(), "H5 nothing of it in the books of basketball"); main.screens.go("htc"); await frames(3); ok(not FbHold.is_run(main.screens.next_run), "H5 the page of basketball makes a run of basketball"); main.screens.go("fb_hold"); await frames(3); ok(FbHold.is_run(main.screens.next_run) and main.screens.char_view.football, "H5 and the other way round"); main.screens.back(); await frames(3); ok(main.screens.current == "fb_hub", "H2 back to football", main.screens.current)
	main.screens.go("card", run_of(2)); await frames(3); main.screens.back(); await frames(3); ok(main.screens.current == "fb_hub", "H2 from the cards as well", main.screens.current)
func _pitch() -> String: return main.screens._pitch()
func buttons(c: Node, l := []) -> Array:
	if c is SlantButton and c.is_visible_in_tree() and not c.is_queued_for_deletion(): l.append(c)
	for x in c.get_children(): buttons(x, l)
	return l
func _pages() -> void:
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = shape[0]; Kit.side = shape[1]
		for lang: String in Tx.LANGS:
			for own in [false, true]:
				SaveGame.data.settings.lang = lang; SaveGame.data.mine = {"made": true, "body": "chiu"} if own else SaveGame.DEFAULTS.mine.duplicate(true); SaveGame.data.last.me = "me" if own else "lok"; SaveGame.data.last.sport = "football"; FbCareer.d().hold.best = 12 if own else 0; main.apply_settings()
				for page: String in ["fb_hub", "fb_hold", "card"]:
					main.screens.go(page, run_of(3, ["dash", "eye", "body"]) if page == "card" else null); await frames(3); var at := "H6 %s %s %s%s" % [page, shape[0], lang, " own" if own else ""]; var l := buttons(main.screens); var all := Rect2(Vector2.ZERO, main.screens.size); ok(l.size() >= 3, at)
					for i in l.size():
						var r := Rect2(l[i].global_position, l[i].size); ok(all.grow(1.0).encloses(r), at + ": on the page", "%s %s" % [l[i].label, r])
						for j in i: ok(not r.grow(-3.0).intersects(Rect2(l[j].global_position, l[j].size).grow(-3.0)), at + ": clear of each other", "%s / %s" % [l[i].label, l[j].label])
