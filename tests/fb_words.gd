extends "res://../tests/l10n.gd"
## CR-057, words of football: complete in both languages, with the same places, in letters the fonts have; every football page is opened in both languages, on three screen shapes, with enlarged text, new and after a long career, and every text on it is measured.
## godot --headless --path game -s ../tests/fb_words.gd ; exit 1 on failure
func _go() -> void:
	_words(); main = Main.new(); root.add_child(main); await frames(); main.set_process(false); await _pages(); await _beside_him()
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
	for id: String in of(Roster.LIST) + ["me"]: d.tops[id] = {"n": 900, "goals": 12, "assists": 11, "tackles": 14}; SaveGame.data.tops[id] = {"n": 900, "pts": 88, "reb": 26, "ast": 24}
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
				for s: String in ["menu", "fb_hub", "fb_league", "fb_chars", "fb_feats", "fb_records", "fb_setup", "fb_rules", "fb_train", "fb_duel", "fb_hold"]: await open(s, null, s + at)
				for k in 8: await open("card", {"sport": "football", "streak": k * 11 + 1, "me": "me" if full else "bao", "mates": ["mika", "rocco"], "cards": of(FbHold.CARDS).slice(0, k), "seed": k, "pitch": "areia"}, "card %d%s" % [k, at])          # CR-206
				main.screens.from_fb = true; var had: String = main.screens.who; for id: String in FbArts.OF: main.screens.who = id; await open("arts", null, "arts " + id + at)
				main.screens.from_fb = false; main.screens.who = had          # CR-142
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
## CR-086, 11: a word about what a man did stands beside that man and goes with him, off his body and off the other one's, off the scoreboard, the lesson, the pause and the buttons. Measured on the texts as they are drawn, in a match that goes on, at every picture from 0.15 s on; in units of a screen 720 high.
class Auto extends FbRunner:
	func tick() -> void: _snap(); ai.think(sim, intents, []); sim.step(intents); ball_now = sim.ball.pos; sim.events.clear()
const NEAR := 45.0                                       # from the words to his body; he is about 100 high
func _man(v: FbView, i: int) -> Rect2:                   # from the feet to the top of the head, 0.6 m wide
	var a := v.cam.unproject_position(v.chars[i].position); var b := v.cam.unproject_position(v.chars[i].position + Vector3.UP * v.chars[i].height); var w := absf(a.y - b.y) / v.chars[i].height * 0.3; return Rect2(minf(a.x, b.x) - w, b.y, absf(a.x - b.x) + 2.0 * w, a.y - b.y)
static func _gap(a: Rect2, b: Rect2) -> float: return Vector2(maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0), maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)).length()
func _beside_him() -> void:
	main.screens.go("none")
	for shape: Array in SHAPES:
		root.size = shape[0]; Kit.side = shape[1]; await frames()
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang); var f := FbMatch.new(); var run := Auto.new(); f.run = run; root.add_child(f); f.setup({"sport": "football", "kind": "football", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 3, "pitch": "tapseac", "time": 180.0, "target": 9, "seed": 11}, null); run.running = false
			for n: Node in [f, f.view, f.hud, f.touch]: n.set_process(false)
			f.touch.visible = true; f.hud.device = "touch"; f.hud.tip = ""; f.tips.now = FbTips.ALL[0]; f.tips.t = 1.0; var H := f.hud; var v := f.view; var n := 0; var out := 0; var far := 0; var most := 0.0; var on := {}; var lost := 0; var twice := 0
			for k in 48:          # of twenty-four, a single one was already 3 % (CR-236)
				for t in 45: run.tick(); v.draw(1.0 / 60.0)
				var type: String = ["STEAL", "BLOCK", "NUTMEG", "STEAL", "INTERCEPT", "FOUL", "STEAL", "BEAT"][k % 8]; var id: int = 0 if type in ["INTERCEPT", "BEAT"] or k % 8 == 3 else [4, 1, 5, 3, 2][k % 5]; if type == "STEAL" and id in [1, 2]: id += 2
				var other: int = 3 + k % 3 if id < 3 else 0; H.pops.clear(); if "tags" in H: H.tags.clear()
				var word := FbText.s({"STEAL": "steal", "BLOCK": "block", "NUTMEG": "nutmeg", "INTERCEPT": "cut", "FOUL": "foul", "BEAT": "beat"}[type]); H._on({"type": type, "id": id, "from": other, "on": other})
				for t in 48:
					if t == 6 and type == "STEAL": H._on({"type": type, "id": id, "from": other})          # the tackle and then the first touch: one theft
					run.tick(); v.draw(1.0 / 60.0); H._process(1.0 / 60.0); Kit.spy = []; H.queue_redraw(); await process_frame; var L: Array = Kit.spy.filter(func(d: Dictionary) -> bool: return d.c == H); Kit.spy = null
					if t < 9: continue
					var w: Array = L.filter(func(d: Dictionary) -> bool: return d.s == word); var him := _man(v, id); if not get_root().get_visible_rect().encloses(him): out += 1; continue
					n += 1; if w.is_empty(): lost += 1; continue
					if w.size() > 1: twice += 1
					var r: Rect2 = w[0].r; for d: Dictionary in L: if d.s == H._who(id) and d.r.get_center().distance_to(r.get_center()) < 60.0: r = r.merge(d.r)
					r = r.grow_individual(12, 6, 12, 6); var g := _gap(r, him); most = maxf(most, g); far += int(g > NEAR)
					var no := {"his body": him.grow(-4.0), "the other body": _man(v, other).grow(-4.0), "the board": Rect2(H.size.x / 2 - 268, Kit.safe(H).position.y, 536, 50), "the lesson": H.lesson, "the pause": H.pause_rect()}
					for b: String in f.touch.spots(): var s: Array = f.touch.spots()[b]; no["button " + b] = Rect2(s[0], Vector2.ZERO).grow(s[1] * 0.8)
					for b: String in no: if r.intersects(no[b]): on[b] = on.get(b, 0) + 1
					if not get_root().get_visible_rect().encloses(r): on["the edge"] = on.get("the edge", 0) + 1
			var at := " %s %s" % [shape[0], lang]; print("      words beside their man%s: %d pictures (%d more with him outside), farther than %d: %.1f %%, most %.0f; on something: %s; missing %d, twice %d" % [at, n, out, NEAR, 100.0 * far / maxi(n, 1), most, on, lost, twice])
			ok(n > 500 and lost == 0 and twice == 0, "CR-086 one word for one thing" + at, "%d %d %d" % [n, lost, twice]); ok(far <= n * 0.03, "CR-086 the word stands beside its man" + at, "%.1f %%" % (100.0 * far / maxi(n, 1))); ok(on.values().all(func(c: int) -> bool: return c <= n * 0.03), "CR-086 and on nothing one has to see" + at, str(on)); f.free(); await frames()
	Tx.set_lang("zh"); Kit.side = -1.0; Engine.time_scale = 1.0
