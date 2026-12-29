extends SceneTree
## CR-139: the most a man has done in one match, in both sports. godot --headless --path game -s ../tests/tops.gd
##   T1 the first match fills his page and says nothing; later only more than before, and enough to be worth a word     T2 whole matches of both sports write, each into its own book; a last-seconds situation, one against one and an exercise do not
##   T3 it lives through the file and a code; junk is dropped, a save without it loads     T4 the plate is beside the score, on nothing else, and the number stands on gold     T5 his page has his numbers, and nothing at all before his first match
var bad := 0; var n := 0
var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
const SHAPES := [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), 0.0], [Vector2i(1280, 720), 0.0]]
func _go() -> void:
	SaveGame.path = "user://test_tops.json"; for x: String in SaveGame.COPIES + [".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))          # what the last run has left
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	_book(); main = Main.new(); root.add_child(main); await frames(6); var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	await _matches(L); _file(); await _pages(L)
	print("tops: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _book() -> void:
	var b := {}
	ok(Tops.note(b, "lok", {"pts": 11, "reb": 2, "ast": 0}, Tops.BB) == [] and b.lok == {"n": 1, "pts": 11, "reb": 2}, "T1 the first match", str(b))
	ok(Tops.note(b, "lok", {"pts": 11, "reb": 2}, Tops.BB) == [], "T1 the same again is not more"); ok(Tops.note(b, "lok", {"pts": 14, "reb": 1, "ast": 1}, Tops.BB) == [["pts", 14, 11]], "T1 more points; one assist is not worth a word", str(b))
	ok(b.lok == {"n": 3, "pts": 14, "reb": 2, "ast": 1}, "T1 all of it is kept", str(b)); ok(Tops.note(b, "mika", {"pts": 30}, Tops.BB) == [], "T1 everybody for himself")
func _matches(L: Array) -> void:
	for foot: bool in [false, true]:
		for k in 2:
			await _play(L, foot, {}, 6 + k * 5); var r: Dictionary = main.screens.ctx; var key := "goals" if foot else "pts"
			ok(r.get("tops", []) == ([] if k == 0 else [[key, 11, 6]]), "T2 match %d, %s" % [k + 1, "football" if foot else "basketball"], str(r.get("tops"))); main.to_menu(); await frames()
	ok(SaveGame.data.tops.lok.pts == 11 and not SaveGame.data.tops.lok.has("goals") and SaveGame.data.fb.tops.lok.goals == 11 and not SaveGame.data.fb.tops.lok.has("pts"), "T2 two books", str(SaveGame.data.tops, SaveGame.data.fb.tops))
	var was := str(SaveGame.data.tops, SaveGame.data.fb.tops)
	await _play(L, true, {"kind": "duel", "home": ["lok"], "away": ["rocco"], "target": 3}, 40); ok(str(SaveGame.data.tops, SaveGame.data.fb.tops) == was, "T2 one against one in football stays out"); main.to_menu(); await frames()
	main.start_match(Clutch.cfg(Clutch.SITS[0].id, "lok", 0)); await frames(); main.run.sim.stats[0].pts = 40; main.run.sim.finish("TIME"); main.over_t = 3.3; await frames(4); ok(str(SaveGame.data.tops, SaveGame.data.fb.tops) == was, "T2 the last seconds stay out"); main.to_menu(); await frames()
func _play(L: Array, foot: bool, more: Dictionary, many: int) -> void:
	if foot: var c := {"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3}; c.merge(more, true); main.start_match(c)
	else: main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")})
	await frames()
	if foot: main.fb.run.sim.score = [5, 1]; main.fb.run.sim.players[0].stats.goals = many; main.fb.run.sim._over("goals"); main.fb.over_t = 4.1
	else: main.run.sim.score = [21, 3]; main.run.sim.stats[0].pts = many; main.run.sim.finish("TARGET"); main.over_t = 3.3
	await frames(4); var page := "fb_results" if foot else "results"
	if main.screens.current != page: main.screens.back(); await frames()
	ok(main.screens.current == page, "the page", main.screens.current)
func _file() -> void:
	var was := [SaveGame.data.tops.duplicate(true), SaveGame.data.fb.tops.duplicate(true)]; SaveGame.store(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.load_all(); ok([SaveGame.data.tops, SaveGame.data.fb.tops] == was, "T3 the file", str(SaveGame.data.tops, SaveGame.data.fb.tops))
	var code := SaveGame.to_code(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); ok(SaveGame.from_code(code) == "" and [SaveGame.data.tops, SaveGame.data.fb.tops] == was, "T3 a code")
	var ids := ["lok", "mika"]; var junk := {"lok": {"n": 2, "pts": 12.0, "reb": -4, "dunk": 9, "ast": "x", "blk": 1e9}, "mika": 7, "nobody": {"pts": 3}, 5: {}}
	ok(Tops.mend(junk, ids, Tops.BB) == {"lok": {"n": 2, "pts": 12}}, "T3 junk", str(Tops.mend(junk, ids, Tops.BB))); ok(Tops.mend(null, ids, Tops.BB) == {}, "T3 nothing there")
	var old := SaveGame.data.duplicate(true); old.erase("tops"); old.fb.erase("tops"); var d := SaveGame.legal(SaveGame.merge(SaveGame.DEFAULTS, old)); ok(d.tops == {} and d.fb.tops == {} and d.totals.games == SaveGame.data.totals.games, "T3 a save of before", str(d.tops))
func _plate() -> TopPlate:
	for c: Node in main.screens.box.get_children(): if c is TopPlate and not c.is_queued_for_deletion(): return c
	return null
func _pages(L: Array) -> void:
	L = L.slice(0, 6)          # those who play: the roster has twelve since CR-226
	var st := L.map(func(_i: String) -> Dictionary: return {"pts": 48, "fgm": 20, "fga": 32, "tpm": 8, "tpa": 12, "reb": 21, "ast": 14, "stl": 6, "blk": 5, "tov": 3, "goals": 12, "assists": 6, "shots": 20, "on_target": 15, "passes": 40, "completed": 31, "tackles": 9, "dribbles": 11})
	for sh: Array in SHAPES:
		root.size = sh[0]; Kit.side = sh[1]
		for lang: String in ["zh", "en"]: for big: float in [1.0, 1.4]:
			SaveGame.data.settings.lang = lang; SaveGame.data.settings.text = big; main.apply_settings(); await frames(); var at := " %s %s %.1f" % [sh[0], lang, big]
			for foot: bool in [false, true]:
				var tops := [["goals", 12, 10], ["assists", 6, 5], ["tackles", 9, 8], ["dribbles", 11, 10]] if foot else [["pts", 48, 36], ["reb", 21, 18], ["ast", 14, 12], ["tpm", 8, 7]]
				var r := {"cfg": {"kind": "football", "sport": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia"} if foot else {"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau"}, "won": true, "score": [21, 19], "stats": st, "ids": L, "teams": [0, 0, 0, 1, 1, 1], "mvp": 0, "why": "TARGET", "rec": null, "lines": [], "tape": [], "tops": tops}
				Kit.spy = []; main.screens.go("fb_results" if foot else "results", r); await frames(4); var said: Array = Kit.spy; Kit.spy = null; var p := _plate(); ok(p != null, "T4 there is a plate" + at)
				if p == null: continue
				var b := Rect2(p.position, p.size); ok(Kit.safe(main.screens).encloses(b), "T4 on the screen" + at, str(b)); ok(p.said.contains(TopPlate.word(tops[0][0])) and p.said.contains(str(tops[0][2])), "T4 what it was before" + at, p.said)
				for q: Dictionary in said:
					if not is_instance_valid(q.c) or q.c == p or not q.c is Control: continue
					var t: Rect2 = q.r; t.position += (q.c as Control).get_global_rect().position; ok(not t.intersects(b.grow(1.0)), "T4 over no other word" + at, "%s %s %s" % [q.s, t, b])
				for q: Dictionary in said: if is_instance_valid(q.c) and q.c == p: ok(q.size >= q.want * 0.8, "T4 large enough to read" + at, "%s %d of %d" % [q.s, q.size, q.want])
				ok(b.end.x < main.screens.char_view.get_global_rect().position.x + 1.0, "T4 beside the best man" + at, str(b.end.x)); ok(main.screens._is_top(r, tops[0][0]) and not main.screens._is_top(r, "tov"), "T4 the number on gold")
				for id: String in ["lok", "bao"]:
					main.screens.who = id; SaveGame.data.fb.tops = {"lok": {"n": 9, "goals": 12, "assists": 6, "tackles": 14}}; SaveGame.data.tops = {"lok": {"n": 9, "pts": 48, "reb": 21, "ast": 14, "blk": 5}}; main.screens.go("fb_chars" if foot else "chars"); await frames(3); p = _plate(); ok((p != null) == (id == "lok"), "T5 his page: %s" % id + at)
					if p == null: continue
					b = Rect2(p.position, p.size); ok(Kit.safe(main.screens).encloses(b) and p.said.contains("12" if foot else "48") and p.said.contains("14"), "T5 his numbers" + at, p.said)
					for c: Node in main.screens.box.get_children(): if c is SlantButton: ok(not Rect2((c as Control).position, (c as Control).size).intersects(b), "T5 on no button" + at, (c as SlantButton).label)
