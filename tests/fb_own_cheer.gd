extends SceneTree
## CR-131: the cheer after a goal and after a win is one's own to choose. godot --headless --path game -s ../tests/fb_own_cheer.gd ; exit 1 on failure.
## R1 whom one beats, one learns from. R2 the page. R3 who does which in a match. R4 the line after the match. R5 what a file may say. R6 the match stays the same. (R7, all 36 of them drawn: fb_anim.gd with fb_anim_cheers.gd, fb_moments.gd -- styles)
var bad := 0; var n := 0; var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func fresh() -> void: SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true
func frames(k := 3) -> void: for i in k: await process_frame
func buttons() -> Array: return main.screens.find_children("*", "SlantButton", true, false).filter(func(b: SlantButton) -> bool: return not b.is_queued_for_deletion())
func press(t: String) -> bool:
	for b: SlantButton in buttons(): if b.label == t: b.pressed.emit(); await frames(); return true
	return false
func res(home: Array, away: Array, won: bool, goals: Array, kind := "football") -> Array:
	var st := []
	for i in home.size() + away.size():
		var s := {}
		for k: String in FbCareer.FROM_STATS: s[k] = 0
		s.goals = goals[i] if i < goals.size() else 0; st.append(s)
	return FbCareer.settle({"kind": kind, "home": home, "away": away, "level": 1, "called": "chase", "step": 0}, {"score": [2, 1] if won else [1, 2], "won": won, "mvp": 0, "kept": [600, 400], "gold": false, "stats": st})
func got() -> Array: return SaveGame.data.cheers.got.keys()
func said(l: Array) -> int: return l.filter(func(x: Array) -> bool: return x[0] == Tx.s("line.cheer")).size()
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_own_cheer.json"; Versus.off = true
	_learn(); _file(); await _page(); _match()
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("fb_own_cheer: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _learn() -> void:
	fresh(); var h := ["lok", "mika", "rocco"]; var a := ["imani", "chiu", "bao"]; var t := " after a goal"
	ok(FbCheer.ALL.all(func(c: String) -> bool: return FbCheer.RUN.has(c) and FbCheer.STAND.has(c)) and FbCheer.ALL.size() == Roster.LIST.size(), "everybody has made up one")
	ok(Cheers.of("lok") == "lok" and Cheers.knows("lok", "lok") and not Cheers.knows("lok", "bao") and not Cheers.choose("lok", "bao") and Cheers.of("lok") == "lok", "R1 at first everybody knows his own" + t)
	var l := res(h, a, false, [0, 0, 0, 2, 0, 0]); ok(got() == [] and said(l) == 0, "R1 a defeat teaches nothing", str(got()))
	l = res(h, a, true, [2, 0, 0, 0, 1, 0]); ok(got() == ["chiu"] and said(l) == 1, "R1 the one who scored most comes first", str(got())); ok(l.any(func(x: Array) -> bool: return Tx.s("cheer.chiu") in x[1] and Roster.title("chiu") in x[1]), "R4 the line names him and what he does", str(l))
	l = res(h, a, true, [2, 0, 0, 0, 1, 0]); ok(got() == ["chiu", "imani"] and said(l) == 1, "R1 then the first of the others, one a match", str(got()))
	l = res(h, a, true, []); l = res(h, a, true, []); ok(got().size() == 3 and said(l) == 0, "R1 nobody left to learn from", str(got()))
	l = res(["lok"], ["mika"], true, [3, 0], "duel"); ok("mika" in got() and said(l) == 1, "R1 one against one as well"); l = res(["lok"], ["rocco"], false, [1, 3], "duel"); ok(not "rocco" in got() and said(l) == 0, "R1 if one wins it")
	fresh(); var c := FbCalled.cfg("chase", "lok", 0); res(c.home, c.away, true, [], "sit"); ok(got() == [], "R1 half a match teaches nothing", str(got()))
	fresh()
	for won: bool in [false, true]:          # a win in basketball teaches as well
		var b := MatchSim.new(); b.setup(h.map(Roster.by_id), a.map(Roster.by_id), 5, RuleSet.opts(RuleSet.make("street"))); b.score = [21, 9] if won else [9, 21]; b.stats[5].pts = 7; b.winner = 0 if won else 1; var o := Records.finish({"kind": "quick", "home": h, "away": a, "level": 1, "court": "macau"}, b)
		ok(got() == (["bao"] if won else []) and said(o.lines) == int(won), "R1 basketball too", str(got(), o.lines)); ok(not won or said(o.lines.slice(0, 4)) == 1, "R4 among the lines one sees", str(o.lines))
	ok(Cheers.choose("lok", "lok") and SaveGame.data.cheers.use.is_empty(), "R2 his own needs no entry")
func _file() -> void:
	var m := func(x: Variant) -> Dictionary: return SaveGame.legal(SaveGame.merge(SaveGame.DEFAULTS, {"totals": {"games": 4}}.merged({"cheers": x} if x != null else {})))
	ok(m.call(null).cheers == {"got": {}, "use": {}} and m.call(null).totals.games == 4, "R5 a file from before")
	for x: Variant in [3, "a", [], {"got": 4, "use": []}, {"got": {"xx": 1, "bao": 7}, "use": {"lok": "xx", "zz": "bao", "mika": 4, "rocco": "bao"}}]: ok(m.call(x).cheers == {"got": {}, "use": {}}, "R5 broken", str(x, " ", m.call(x).cheers))
	var g := {"got": {"bao": 1, "xx": 1}, "use": {"lok": "bao", "mika": "chiu"}}; ok(m.call(g).cheers == {"got": {"bao": 1}, "use": {"lok": "bao"}}, "R5 what is sound is kept", str(m.call(g).cheers))
	fresh(); SaveGame.data.cheers.got["bao"] = 1; ok(Cheers.choose("lok", "bao"), "R2 a learnt one"); SaveGame.load_all(); ok(Cheers.of("lok") == "bao" and Cheers.of("mika") == "mika", "R5 it is there again after a restart", str(SaveGame.data.cheers))
	SaveGame.data.mine = {"made": true, "body": "rocco"}.merged(SaveGame.data.mine); ok(Cheers.of(MyPlayer.ID) == "rocco" and FbCheer.own("me") == "rocco", "R3 my own character does that of the one he looks like", Cheers.of(MyPlayer.ID))
func _page() -> void:
	fresh(); SaveGame.data.cheers.got["bao"] = 1; SaveGame.store(); main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.screens.who = "lok"; main.screens.go("fb_chars"); await frames()
	ok(await press(Tx.s("cheer.title")) and main.screens.current == "cheers", "R2 it opens from his page", main.screens.current); var v: FbCheerView = main.screens.char_view
	var tiles := buttons().filter(func(b: SlantButton) -> bool: return b.face in FbCheer.ALL and b.sub != ""); ok(tiles.size() == FbCheer.ALL.size(), "R2 all of them are there", str(tiles.size()))
	for b: SlantButton in tiles: ok(b.on == (b.face == "lok") and b.them == not b.face in ["lok", "bao"], "R2 what is learnt is in colour, his own is on", b.label)
	await press(Tx.s("cheer.imani")); ok(Cheers.of("lok") == "lok" and v.style == "imani" and v.foot.style == "imani", "R2 one that is not learnt is shown, not chosen", v.style)
	await press(Tx.s("cheer.bao")); ok(Cheers.of("lok") == "bao" and v.style == "bao" and buttons().filter(func(b: SlantButton) -> bool: return b.on and b.sub != "").map(func(b: SlantButton) -> String: return b.face) == ["bao"], "R2 a learnt one is chosen", Cheers.of("lok"))
	var ran := false; var stood := false; for i in 260: v._process(1.0 / 60.0); ran = ran or v.foot.cw > 0.9; stood = stood or v.foot.cheered and v.foot.plan.on
	ok(ran and stood, "R2 he runs and then does the whole of it", "%s %s" % [ran, stood]); ok(v.game.sim.score == [0, 0], "R2 nobody scores on the page", str(v.game.sim.score))
	ok(v.football, "R2 in his football clothes")
	main.screens.back(); await frames(); ok(main.screens.current == "fb_chars", "R2 back to his page", main.screens.current)
	main.screens.go("chars"); await frames(); ok(await press(Tx.s("cheer.title")) and main.screens.current == "cheers" and not main.screens.char_view.football, "R2 from basketball in those of basketball"); main.screens.back(); await frames(); ok(main.screens.current == "chars", "R2 and back there", main.screens.current); main.queue_free(); await frames()
func _match() -> void:
	var state := []
	for style: String in ["", "chiu"]:
		fresh(); SaveGame.data.cheers.got["chiu"] = 1; if style != "": Cheers.choose("lok", style); Cheers.choose("mika", style)
		var m := FbMatch.new(); root.add_child(m); m.setup({"sport": "football", "kind": "football", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 2, "mate_level": 2, "pitch": "areia", "time": 120.0, "target": 5, "seed": 11}, null); m.run.set_physics_process(false)
		var s: Array = m.view.anims.map(func(a: FbAnimator) -> String: return a.style); ok(s == ([style, style, "rocco", "", "", ""] if style != "" else ["lok", "mika", "rocco", "", "", ""]), "R3 my side as I chose, the others as always", str(s))
		var h := []; for i in 1800: m.run.tick(); if i % 60 == 0: h.append([m.run.sim.players.map(func(p: FbPlayer) -> Vector2: return p.pos), m.run.sim.ball.pos, m.run.sim.score.duplicate()])
		state.append(str(h)); m.queue_free()
	ok(state[0] == state[1], "R6 the match is the same")
