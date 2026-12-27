extends SceneTree
## CR-195: the end of the street road and of the four leagues. It comes once, when the last star is won and not before; everybody is on the picture, gets his colours back and says a word of his own; the way on leads where one came from.
##   godot --headless --path game -s ../tests/finale.gd [-- shape=1558x720|1280x960|1280x720]
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func frames(n := 4) -> void: for i in n: await process_frame
func _initialize() -> void: _go.call_deferred()
func fresh() -> void: SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true
func stage(i: int, won: bool) -> Dictionary:
	var s: Dictionary = Career.STAGES[i]; var home := ["lok", "mika", "chiu", "bao", "imani", "rocco"].filter(func(q: String) -> bool: return not q in s.away).slice(0, s.n)
	var c := {"kind": "career", "stage": i, "home": home, "away": s.away.duplicate(), "level": s.lv, "mate_level": s.lv, "court": s.court}; var r := MatchRunner.new(); root.add_child(r); r.set_physics_process(false); r.start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), range(s.n * 2).map(func(_k: int) -> int: return 1), 3, RuleSet.make("road", s))
	r.sim.score = [5, 3] if won else [3, 5]; r.sim.winner = 0 if won else 1; var out := Records.finish(c, r.sim, r.rec); r.queue_free(); return out
func button(what: String) -> Array: return main.screens.box.find_children("*", "SlantButton", true, false).filter(func(b: SlantButton) -> bool: return b.label == what)
func view() -> FinaleView: return main.screens.box.get_children().filter(func(q: Node) -> bool: return q is FinaleView)[0]
func _go() -> void:
	SaveGame.path = "user://finale.json"; Versus.off = true; main = Main.new(); root.add_child(main); await frames(6); fresh(); var last := Career.STAGES.size() - 1
	# when it comes
	ok(not FinaleView.open(false) and not FinaleView.open(true), "nobody begins at the end"); for i in last: SaveGame.data.career[str(i)] = 3
	ok(not stage(last - 1, true).finale, "the last but one is not the end"); ok(not stage(last, false).finale, "who loses the last one has not come to it"); var r := stage(last, true); ok(r.finale and FinaleView.open(false), "who wins it has"); ok(not stage(last, true).finale, "it comes once")
	main.screens.go("results", r); await frames(2); ok(button(Tx.s("res.finale")).size() == 1, "the big button of the results leads there")
	r.finale = false; main.screens.go("results", r); await frames(2); ok(button(Tx.s("res.finale")).is_empty(), "and not on any other day")
	var D := FbCareer.d(); for i in 3: D.league[str(i)] = 3
	D.league["3"] = 2; ok(not FinaleView.open(true), "second in the last district is not all four"); var se := FbCareer.new_season(3, "lok"); se.round = FbCareer.FINAL; se.foe = 1; FbCareer.play(se, 3, 1, false); ok(FinaleView.open(true), "champion of all four")
	# and what stays of it: a crown before his name, on the card before a match
	for foot: bool in [false, true]:
		var cfg := {"kind": "football" if foot else "quick", "sport": "football" if foot else "basketball", "home": ["lok"], "away": ["mika"], "level": 1, "pitch": "areia", "court": "macau"}; var had := SaveGame.data.duplicate(true); var one := Versus.open(main, cfg, ["", ""], "", ""); ok(one.king, "%s: a crown before his name" % cfg.sport); one.free(); fresh(); var two := Versus.open(main, cfg, ["", ""], "", ""); ok(not two.king, "%s: none before that" % cfg.sport); two.free(); SaveGame.data = had
	# what it looks like
	SaveGame.data.mine = {"made": true, "body": "rocco"}.merged(SaveGame.data.mine); var only := "".join(OS.get_cmdline_user_args()); var n := 0
	for sh: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), -1.0], [Vector2i(1280, 720), -1.0]]:
		if not only.is_empty() and only != "shape=%dx%d" % [sh[0].x, sh[0].y]: continue
		root.size = sh[0]; Kit.side = sh[1]; await frames(2)
		for me: String in FinaleView.ORDER + [MyPlayer.ID]: for l: String in Tx.LANGS:
			n += 1; var foot := n % 2 == 0; Tx.set_lang(l); main.screens.go("finale", {"foot": foot, "me": me}); await frames(2); var v := view(); var here := "%d x %d %s %s %s" % [sh[0].x, sh[0].y, l, me, "football" if foot else "basketball"]; var a: Rect2 = main.screens.area(); var said := {}; var page := Rect2(Vector2.ZERO, main.screens.size)
			ok(v.lot.size() == (7 if me == MyPlayer.ID else 6) and v.lot[0] == me and v.lot.all(func(q: String) -> bool: return v.lot.count(q) == 1), "%s: everybody is there once" % here, str(v.lot)); var H := v.heads(); ok(H.all(func(h: Rect2) -> bool: return page.encloses(h)), "%s: all heads are in the picture" % here, str(H))
			ok(H.all(func(h: Rect2) -> bool: return H.all(func(k: Rect2) -> bool: return h == k or not h.grow(-h.size.x * 0.12).intersects(k.grow(-k.size.x * 0.12)))), "%s: nobody stands before the face of another" % here, str(H)); ok(v.tone[0] == 0.0 and v.tone.slice(1).all(func(q: float) -> bool: return q == 1.0), "%s: he has colour, the others not yet" % here)
			for i in range(1, v.lot.size()):
				v.step(); await process_frame; var q: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is Quip and not c.is_queued_for_deletion()); ok(v.joined == i and q.size() == 1, "%s: %s says something" % [here, v.lot[i]], str(q.size())); if q.size() != 1: continue
				var b := Rect2(q[0].position, q[0].size); said["".join(q[0].ls)] = true; ok(a.grow(1.0).encloses(b) and b.end.y < a.end.y - 90.0, "%s: %s on the page" % [here, v.lot[i]], "%s in %s" % [b, a]); ok(not H.any(func(h: Rect2) -> bool: return h.intersects(b)), "%s: %s covers no head" % [here, v.lot[i]], str(b))
				var tip: Vector2 = b.position + q[0].tip; ok(range(H.size()).all(func(k: int) -> bool: return tip.distance_to(H[k].get_center()) >= tip.distance_to(H[i].get_center()) - 0.1), "%s: it is %s who talks" % [here, v.lot[i]], "%s, %s" % [tip, H]); ok(q[0].fs >= 21, "%s: it can be read" % here)
			ok(said.size() == v.lot.size() - 1, "%s: nobody repeats another" % here, str(said.keys())); ok(not v.shot, "%s: no picture before the last word" % here); v.step(); ok(v.shot, "%s: then the picture" % here); v.t += 0.0; for i in 40: v._process(0.05)
			ok(v.tone.all(func(k: float) -> bool: return k == 0.0), "%s: at the end everybody has his colours" % here, str(v.tone)); ok(main.screens.box.get_children().filter(func(c: Node) -> bool: return c is Quip and not c.is_queued_for_deletion()).is_empty(), "%s: and nothing covers the picture" % here)
			button(Tx.s("end.on"))[0].pressed.emit(); await process_frame; ok(main.screens.current == ("fb_league" if foot else "career"), "%s: on to where he came from" % here, main.screens.current); ok(button(Tx.s("end.again")).size() == 1, "%s: from there it can be seen again" % here)
	fresh(); main.screens.go("career"); await frames(1); ok(button(Tx.s("end.again")).is_empty(), "who has not been there does not see that there is one"); main.screens.go("fb_league"); await frames(1); ok(button(Tx.s("end.again")).is_empty(), "nor in football")
	print("finale: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
