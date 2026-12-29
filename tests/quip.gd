extends SceneTree
## CR-192: the best man of the match says something out of his own life. Every line fits its bubble, the bubble stays clear of the table, his name, the record and the buttons, and the same page says the same thing when it is drawn again.
var fails := 0; var done := 0; var main: Node
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func frames(n := 4) -> void: for i in n: await process_frame
func bubble() -> Quip:
	for c: Node in main.screens.find_children("*", "Quip", true, false): if not c.is_queued_for_deletion(): return c
	return null
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://quip.json"; Versus.off = true; main = load("res://main.tscn").instantiate(); root.add_child(main); await frames(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
	# what fits the score
	for foot: bool in [false, true]:
		var k := "football" if foot else "basketball"
		ok(Quip.key("lok", true, Quip.CLOSE[k], foot, 0.9) == "lok.g1", "%s: a near thing" % k); ok(Quip.key("lok", false, Quip.FAR[k], foot, 0.9) == "lok.s2", "%s: no question" % k); ok(Quip.key("lok", true, Quip.CLOSE[k] + 1, foot, 0.9) == "lok.g0", "%s: neither" % k); ok(Quip.key("lok", false, 0, foot, 0.0) == "lok.s0", "%s: what always fits" % k)
	var ids: Array = Roster.LIST.slice(0, 6).map(func(q: Dictionary) -> String: return q.id)
	var z := ids.map(func(_q: String) -> Dictionary: return {"pts": 9, "fgm": 4, "fga": 9, "tpm": 1, "tpa": 3, "reb": 2, "ast": 4, "stl": 1, "blk": 1, "tov": 1, "goals": 2, "assists": 1, "shots": 5, "on_target": 3, "passes": 12, "completed": 9, "tackles": 2, "dribbles": 3})
	# his side has won or lost, whoever the player is with
	for m in 6: for won: bool in [true, false]:
		var r := {"mvp": m, "ids": ids, "teams": [0, 0, 0, 1, 1, 1], "won": won, "score": [21, 5] if won else [5, 21], "cfg": {}}; var one := Quip.words(r); ok((r.quip as String).begins_with("%s.%s" % [ids[m], "g" if won == (m < 3) else "s"]), "%s talks as one who has %s" % [ids[m], "won" if won == (m < 3) else "lost"], r.quip)
		var same := true; for i in 20: same = same and Quip.words(r) == one
		ok(same, "%s does not change his mind" % ids[m])
	ok(Quip.words({"mvp": -1}) == "", "nobody, no words")
	# on the page
	var seen := 0; var none := 0; var only := "".join(OS.get_cmdline_user_args())          # shape=1558x720: that screen alone, so that the parts can run side by side
	for sh: Array in [[Vector2i(1558, 720), 54.0, "zh"], [Vector2i(1558, 720), 54.0, "en"], [Vector2i(1280, 960), -1.0, "zh"], [Vector2i(1280, 960), -1.0, "en"], [Vector2i(1280, 720), -1.0, "en"]]:
		if not only.is_empty() and only != "shape=%dx%d" % [sh[0].x, sh[0].y]: continue
		root.size = sh[0]; Kit.side = sh[1]; var l: String = sh[2]; Tx.set_lang(l); await frames(); var had := seen
		for foot: bool in [false, true]: for full: bool in [false, true]: for m in 6: for k: String in ["g0", "g1", "g2", "s0", "s1", "s2"]:
			var r := {"cfg": {"kind": "football", "sport": "football", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "pitch": "areia"} if foot else {"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau"}, "won": (k[0] == "g") == (m < 3), "score": [21, 19], "stats": z, "ids": ids, "teams": [0, 0, 0, 1, 1, 1], "mvp": m, "why": "TARGET", "rec": null, "lines": [], "tape": [], "quip": "%s.%s" % [ids[m], k]}
			if full: r.goal = FbGoals.next() if foot else Goals.next(); r.tops = [["goals" if foot else "pts", 9, 6]]
			main.screens.go("fb_results" if foot else "results", r); await frames(1); var here := "%d x %d %s %s %s%s" % [sh[0].x, sh[0].y, l, r.quip, "football" if foot else "basketball", ", full page" if full else ""]; var q := bubble()
			if q == null: none += 1; ok(sh[0].x != 1558 and (full or not main.screens.char_view is WinView), "%s: on a phone always, elsewhere when he has won and there is no card below him" % here); continue
			seen += 1; var a: Rect2 = main.screens.area(); var b := Rect2(q.position, q.size); var end := a.position.x + 16.0 + (736.0 if foot else 752.0)
			ok(a.grow(1.0).encloses(b), "%s: on the page" % here, "%s in %s" % [b, a]); ok(b.position.x >= end + 4.0 or b.end.y <= a.position.y + 96.0, "%s: clear of the table" % here, "%s, table ends at %d" % [b, end])
			ok(q.ls.all(func(s: String) -> bool: return Kit.width(s, q.fs) <= q.size.x - 38.0) and q.fs >= 19, "%s: the words fit and can be read" % here, "%s at %d in %s" % [q.ls, q.fs, q.size]); ok("".join(q.ls).replace(" ", "") == Tx.s("quip." + r.quip).replace(" ", ""), "%s: all of it" % here, str(q.ls))
			var v: CharView = main.screens.char_view; var from: Vector2 = (v.get_parent() as Control).position + v.position; var hx := from.x + v.size.x * 0.5; var hy := from.y + v.cam.unproject_position(Vector3(0, float(Roster.by_id(ids[m]).height) * 0.93, 0)).y * v.size.y / float(v.vp.size.y); var tip := q.position + q.tip; var px := (v.cam.unproject_position(Vector3.ZERO).y - v.cam.unproject_position(Vector3(0, 1.0, 0)).y) * v.size.y / float(v.vp.size.y) * 0.12; var face := Rect2(hx - px, hy - px, px * 2.0, px * 2.0)          # 24 cm of him
			ok(not b.intersects(face) and not face.has_point(tip), "%s: his face is free" % here, "%s, tip %s, face %s" % [b, tip, face]); ok(tip.distance_to(Vector2(hx, hy)) < 110.0 and tip.distance_to(tip.clamp(b.position, b.end)) < 90.0, "%s: it is he who talks" % here, "tip %s, face %s, bubble %s" % [tip, face, b])
			for c: Node in main.screens.find_children("*", "TopPlate", true, false) + main.screens.find_children("*", "SlantButton", true, false): if not c.is_queued_for_deletion(): ok(not Rect2(c.position, c.size).intersects(b), "%s: clear of %s" % [here, c.get_class()], "%s and %s" % [Rect2(c.position, c.size), b])
		ok(seen > had, "%s %s: he says something" % [sh[0], l])
	print("quip: %d checks, %d failed; %d pages with a bubble, %d without room" % [done, fails, seen, none]); quit(1 if fails else 0)
