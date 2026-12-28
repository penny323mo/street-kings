extends SceneTree
## A tablet is a third higher than a phone (CR-210): the pages use that height.
##   T1 what is on the page reaches 80 % of its height   T2 buttons and tiles do not lie on each other   T3 and stay on the page
##   T4 a phone is not touched: there nothing is spread
##   T5 the page after a match (CR-214): on a tablet the table and the news are larger and reach down over half of the page; words fit, clear of the best man and the buttons; a phone as it was
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
func solid(c: Node) -> bool: return (c is Button or c is Badge or c is TraitTile or c is Swatch or c is FaceRow) and not c is HeroPad
func _go() -> void:
	SaveGame.path = "user://test_tall.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true; main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true
	for shape: Array in [[Vector2i(1280, 960), -1.0], [Vector2i(1558, 720), 54.0]]:
		root.size = shape[0]; Kit.side = shape[1]; await frames()
		for lang: String in Tx.LANGS:
			SaveGame.data.settings.lang = lang; main.apply_settings()
			for n: String in ["career"] + Screens.TALL:
				main.screens.go(n); await frames(); var a := main.screens.area(); var at := "%s %s %s" % [shape[0], lang, n]; var l: Array = main.screens.box.get_children().filter(solid); var low := 0.0
				var tall := a.size.y > 800.0; ok(tall == (shape[0].y > 800), "%s: the size of the page" % at, str(a))
				for i in l.size():
					var r := Rect2(l[i].position, l[i].size); low = maxf(low, r.end.y); ok(Rect2(Vector2.ZERO, main.screens.size).encloses(r), "T3 %s: on the page" % at, "%s %s" % [l[i].get_class(), r])
					for j in i: ok(not r.grow(-1.0).intersects(Rect2(l[j].position, l[j].size).grow(-1.0)), "T2 %s: clear of each other" % at, "%s %s" % [r, Rect2(l[j].position, l[j].size)])
				for c: Control in main.screens.box.get_children(): if c is Label and c.text != "": low = maxf(low, c.position.y + c.size.y)          # a line of text at the bottom is on the page as well
				if tall: ok(low >= main.screens.size.y * 0.80, "T1 %s: the height is used" % at, "%.0f of %.0f" % [low, main.screens.size.y])
				else: var was := l.map(func(c: Control) -> Vector2: return Vector2(c.position.y, c.size.y)); main.screens._spread(); ok(was == l.map(func(c: Control) -> Vector2: return Vector2(c.position.y, c.size.y)), "T4 %s: as it was" % at)
			for foot: bool in [false, true]:
				for many: int in [6, 2]: await _after(foot, many, "%s %s %s, %d of them" % [shape[0], lang, "football" if foot else "basketball", many])
	print("tall: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
func _after(foot: bool, many: int, at: String) -> void:
	var all := Roster.LIST.slice(0, 6).map(func(q: Dictionary) -> String: return q.id); var ids: Array = all if many == 6 else [all[0], all[5]]; var h := many / 2
	var st := ids.map(func(_q: String) -> Dictionary: return {"pts": 21, "fgm": 10, "fga": 19, "tpm": 1, "tpa": 3, "reb": 12, "ast": 4, "stl": 1, "blk": 1, "tov": 1, "goals": 2, "assists": 1, "shots": 15, "on_target": 13, "passes": 32, "completed": 29, "tackles": 2, "dribbles": 3})
	var cfg := {"kind": "football", "sport": "football", "home": ids.slice(0, h), "away": ids.slice(h), "level": 1, "pitch": "areia"} if foot else {"kind": "quick", "home": ids.slice(0, h), "away": ids.slice(h), "level": 1, "court": "macau"}
	var lines := range(4).map(func(i: int) -> Array: return [Tx.s("line.chem"), Roster.title(all[i])]) + [[Tx.s("line.near"), Career.challenge_title(Career.CHALLENGES[3]), 1]]
	Kit.spy = []; main.screens.go("fb_results" if foot else "results", {"cfg": cfg, "won": true, "score": [21, 15], "stats": st, "ids": ids, "teams": range(many).map(func(i: int) -> int: return int(i >= h)), "mvp": 0, "why": "TARGET", "rec": null, "lines": lines, "tape": [], "goal": Goals.next()}); await frames()
	var said: Array = Kit.spy.filter(func(q: Dictionary) -> bool: return is_instance_valid(q.c) and q.c is Control); Kit.spy = null; var tall := main.screens.area().size.y > 800.0; var last: Array = said.filter(func(q: Dictionary) -> bool: return q.s == Tx.s("line.near")); var table: Array = said.filter(func(q: Dictionary) -> bool: return q.s == Roster.title(ids[-1]) and q.c.position.x < main.screens.size.x * 0.3 and q.r.position.y > 60.0)
	ok(not last.is_empty() and not table.is_empty(), "T5 %s: table and news are there" % at); if last.is_empty() or table.is_empty(): return
	var low: float = last[-1].c.position.y + last[-1].r.end.y; ok(last[-1].size == (23 if tall else 19) and table[0].size == (int(20.0 * main.screens._grown()) if tall else 20), "T5 %s: the size of the words" % at, "%s %s" % [last[-1].size, table[0].size])
	if tall and many == 6: ok(low > main.screens.size.y * 0.75, "T5 %s: the height is used" % at, "%.0f of %.0f" % [low, main.screens.size.y])
	for q: Dictionary in said: ok(q.max <= 0.0 or q.r.size.x <= q.max + 0.5, "T5 %s: %s fits" % [at, q.s], "%s in %s" % [q.r.size.x, q.max])
	var bs: Array = main.screens.box.get_children().filter(solid)
	for q: Dictionary in said:
		if q.c is Button or q.c.get_parent() != main.screens.box or q.s in ["", " "]: continue
		var r := Rect2(q.c.position + q.r.position, q.r.size); for b: Control in bs: ok(not r.grow(-2.0).intersects(Rect2(b.position, b.size)), "T5 %s: %s clear of the buttons" % [at, q.s], str(r))
