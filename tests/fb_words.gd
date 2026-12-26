extends "res://../tests/l10n.gd"
## CR-057, words of football: complete in both languages, with the same places, in letters the fonts have; every football page is opened in both languages, on three screen shapes, with enlarged text, new and after a long career, and every text on it is measured.
## godot --headless --path game -s ../tests/fb_words.gd ; exit 1 on failure
func _go() -> void:
	_words(); main = Main.new(); root.add_child(main); await frames(); main.set_process(false); await _pages()
	ok(log.n == 0, "no script error", "%d, last %s" % [log.n, log.last]); OS.remove_logger(log); print("fb_words: %d keys, %d texts measured, %d passed, %d failed" % [FbText.TABLE.size(), seen, passed, fails]); quit(1 if fails else 0)
func _holes(t: String) -> Array:
	var o := {}
	for m in RegEx.create_from_string("\\{\\d+\\}").search_all(t): o[m.get_string()] = 1
	return o.keys()
func _words() -> void:
	var fonts := [Kit.bold, Kit.body]
	for k: String in FbText.TABLE:
		var row: Array = FbText.TABLE[k]; var a := _holes(row[0]); var b := _holes(row[1]); a.sort(); b.sort(); ok(row.size() == 2 and row[0] != "" and row[1] != "" and a == b, "words of " + k, str(row)); ok(cjk(row[1]) == "", "English of " + k, row[1]); var none := ""
		for f: FontFile in fonts: for t: String in row: for i in t.length(): if t.unicode_at(i) > 32 and not f.has_char(t.unicode_at(i)) and not t[i] in none: none += t[i]
		ok(none == "", "letters of %s; run tools/pipeline/fonts.py" % k, none)
	var r := RegEx.create_from_string("FbText\\.s\\(\"([\\w.]+)\"[,)]")
	for dir: String in ["res://fb/app/", "res://fb/ui/"]:
		for f in DirAccess.get_files_at(dir): if f.ends_with(".gd"): for m in r.search_all(FileAccess.get_file_as_string(dir + f)): ok(FbText.TABLE.has(m.get_string(1)), "%s asks for %s" % [f, m.get_string(1)])
func _long() -> void:                                    # everything won, large numbers, seven people
	rich(); var d := FbCareer.d()
	for k: String in FbCareer.TOTALS: d.totals[k] = 88888
	for i in 4: d.league[str(i)] = 3
	for f: Dictionary in FbCareer.FEATS: d.feats[f.id] = 1
	for i in 20: d.past.append({"d": i % 4, "me": Roster.LIST[i % 6].id, "place": i % 4, "w": 4, "l": 3, "gf": 12, "ga": 11})
	for id: String in of(Roster.LIST) + ["me"]: d.chars[id] = {"points": 14, "earned": 30, "up": {"pace": 8, "weak_foot": 8}}
func _pages() -> void:
	for full in [false, true]:
		for shape: Array in SHAPES:
			root.size = shape[0]; Kit.side = shape[1]
			for lang: String in Tx.LANGS:
				SaveGame.data = SaveGame.DEFAULTS.duplicate(true); if full: _long()
				SaveGame.data.settings.lang = lang; SaveGame.data.settings.text = 1.4; main.apply_settings(); var at := " %s %s" % [shape[0], "full" if full else "new"]; main.screens.who = "me" if full else "lok"; main.screens.district = -1; SaveGame.data.last.me = "me" if full else "bao"
				for s: String in ["menu", "fb_hub", "fb_league", "fb_chars", "fb_feats", "fb_records", "fb_setup", "fb_train", "fb_duel"]: await open(s, null, s + at)
				for d: Dictionary in FbCalled.CREWS + FbCalled.SITS:
					if full: FbCareer.d().called = {"quick": 3, "gate": 3, "guns": 3, "weave": 3, "crown": 3, "chase": 3, "hold": 2, "golden": 1}
					main.screens.call_id = d.id; main.screens.call_step = -1; await open("fb_called", null, "called out %s%s" % [d.id, at]); main.screens.call_id = "quick"
				for i in 4:
					seed(i); var se := FbCareer.new_season(i, SaveGame.data.last.me); FbCareer.d().season = se
					for m in 4:
						if FbCareer.d().season.is_empty(): break
						await open("fb_league", null, "season %d.%d%s" % [i, m, at]); FbCareer.play(se, 3, 1, m == 1)
					await open("fb_hub", null, "football page %d%s" % [i, at])
				FbCareer.d().season = FbCareer.new_season(3, SaveGame.data.last.me); await open("fb_hub", null, "football page in a season" + at); main.screens.go("fb_league"); await frames(2)
				for b: Node in all_items(main.screens): if b is SlantButton and b.label == FbText.s("lg.quit"): b.pressed.emit()
				await check("giving up" + at, main.screens)
				for k: Dictionary in FbDrill.LIST:
					for n: int in [0, k.stars[2]]:
						SaveGame.data.fb = FbCareer.FRESH.duplicate(true); if full: _long()
						var me: String = SaveGame.data.last.me; await open("fb_results", {"cfg": FbDrill.cfg(k.id, me, "areia"), "drill": FbDrill.settle(k.id, n, me), "n": n, "won": true, "lines": []}, "exercise %s %d%s" % [k.id, n, at])
				for won in [true, false]:
					for kind: String in ["league", "football", "duel"]:
						SaveGame.data.fb = FbCareer.FRESH.duplicate(true); if full: _long(); FbCareer.d().feats = {}
						for id: String in FbCareer.d().chars: FbCareer.d().chars[id] = {"points": 0, "earned": 3, "up": {}}
						FbCareer.d().season = FbCareer.new_season(1, SaveGame.data.last.me)
						for m in 3: FbCareer.play(FbCareer.d().season, 3, 0, false)
						var c := FbCareer.cfg(FbCareer.d().season); c.kind = kind; var st := []
						for i in 6: st.append({"goals": 11, "assists": 11, "shots": 28, "on_target": 25, "passes": 88, "completed": 77, "tackles": 12, "dribbles": 18, "nutmegs": 3, "interceptions": 8, "blocks": 8})
						var r := {"cfg": c, "stats": st, "score": [12, 11] if won else [11, 12], "won": won, "mvp": 0, "kept": [900, 800], "gold": false, "ids": c.home + c.away, "teams": [0, 0, 0, 1, 1, 1], "rec": null, "tape": []}; var aim := FbGoals.next(); r.lines = FbCareer.settle(c, r); r["goal"] = Goals.moved(aim, FbGoals.next()); await open("fb_results", r, "results %s %s%s" % [kind, won, at])
	Kit.side = -1.0
