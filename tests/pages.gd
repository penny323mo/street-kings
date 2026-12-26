extends SceneTree
## The pages after a match and after the training (CR-114) that of a stage (CR-115), after an exercise and of a season in football (CR-116): each thing has a picture that exists, the cards stand clear of each other, and what is pressed does what it says.
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("%s %s  %s" % ["PASS" if c else "FAIL", m, d]) if not c else null
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
## A name nobody drew falls through to a dot, without any complaint: so ask the scripts themselves.
func drawn(k: String) -> bool:
	var src := FileAccess.get_file_as_string("res://ui/glyph.gd" if k in Badge.PLAIN else "res://ui/touch_glyph.gd"); return src.contains("\t\t\"%s\"" % k) or src.contains(", \"%s\":" % k) or src.contains(", \"%s\", " % k)
func run_of(n: int, streak: int) -> Dictionary: return {"streak": streak, "me": "lok", "mates": ["mika", "rocco"], "cards": Career.CARDS.slice(0, n).map(func(c: Dictionary) -> String: return c.id), "seed": 3}
func of(t: Variant) -> Array: return main.screens.box.get_children().filter(func(q: Node) -> bool: return is_instance_of(q, t))
func said(l: Array, s: String) -> bool: return l.any(func(d: Dictionary) -> bool: return d.s == s)
## What was drawn on it, each text once although it is drawn in several frames.
func words(c: CanvasItem) -> Array:
	Kit.spy = []; c.queue_redraw(); await frames(); var one := {}
	for d: Dictionary in Kit.spy: if d.c == c: one["%s %s" % [d.s, d.r]] = d
	Kit.spy = null; return one.values()
func _go() -> void:
	SaveGame.path = "user://test_pages.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); await frames()
	ok(not drawn("nothing_like_this"), "the check can fail"); var tones := {}
	for c: Dictionary in Career.CARDS: ok(StreetCard.LOOK.has(c.id) and drawn(StreetCard.LOOK[c.id][0]), "card %s has a picture" % c.id); tones[StreetCard.tone(c.id)] = 1
	ok(tones.size() == Career.CARDS.size() and StreetCard.LOOK.size() == Career.CARDS.size(), "a colour of its own for each card", str(tones.size()))
	for k: String in EndScreens.LEARNT + EndScreens.NEW: ok(k == "ult" or drawn(k), "after the training: a picture for %s" % k)
	var found := FileAccess.get_file_as_string("res://app/tape.gd"); var kinds := RegEx.create_from_string("add\\.call\\([^\"]+\"(\\w+)\"").search_all(found).map(func(m: RegExMatch) -> String: return m.get_string(1)); ok(kinds.size() >= 7, "the kinds of findings", str(kinds))
	for k: String in kinds: ok(ExtraScreens.TAPE_ICON.has(k) and drawn(ExtraScreens.TAPE_ICON[k]), "finding %s has a picture" % k)
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = shape[0]; Kit.side = shape[1]
		for lang: String in Tx.LANGS:
			SaveGame.data.settings.lang = lang; main.apply_settings(); var at := "%s %s" % [shape[0], lang]; var page := Rect2(Vector2.ZERO, main.screens.size)
			for n: int in [0, 2, 5, 6]:
				main.screens.go("card", run_of(n, n + 1)); await frames(); var l := of(StreetCard); ok(l.size() == mini(3, 7 - n), "%s: the cards offered" % at, "%d of %d" % [l.size(), n]); ok(main.screens.first == l[0], "%s: the first one is chosen" % at)
				for i in l.size():
					var r := Rect2(l[i].position, l[i].size); ok(page.encloses(r.grow(4.0)), "%s: card %d on the page" % [at, i], str(r)); if i > 0: ok(not r.intersects(Rect2(l[i - 1].position, l[i - 1].size)), "%s: clear of the one before" % at)
					var w := await words(l[i]); ok(said(w, "+%d" % l[i].add) and said(w, Career.card_title(l[i].id)), "%s: %s says what it gives" % [at, l[i].id]); ok(w.all(func(d: Dictionary) -> bool: return d.s != "" and d.size >= Kit.SMALL), "%s: %s can be read" % [at, l[i].id])
			main.screens.go("tutorial_done"); await frames(); ok(main.screens.first is ModeButton and main.screens.first.big and main.screens.first.label == Tx.s("tut.play"), "%s: the big button plays" % at)
			for me: String in ["lok", "bao"]:          # the table of the shooting contest, in both of its sizes
				var fd := ShootField.new(me, 1, 5); while not fd.done(): fd.work(50.0)
				fd.mine = {"pts": fd.best() + 1, "got": fd.turns[0].sim.contest.got}
				for q: Array in [["shoot_end", 1, true], ["shoot_end", 3, false]]:
					main.screens.go(q[0], {"cfg": {"field": fd, "home": [me]}, "rank": q[1], "pts": fd.mine.pts, "new": q[2], "table": fd.table()}); await frames(); var b: Control = main.screens.board; var w := await words(b); var first: ModeButton = main.screens.first; var low: float = b.position.y + w.reduce(func(m: float, d: Dictionary) -> float: return maxf(m, d.r.end.y), 0.0)
					ok(first is ModeButton and first.big and first.label == Tx.s("shoot.again"), "%s: %s once more" % [at, q[0]]); ok(w.size() == 12, "%s: place, name and points of four" % at, str(w.size())); ok(low < main.screens.area().end.y - 70.0, "%s: the table ends above the buttons" % at, str(low))
					var side: float = b.position.x + w.reduce(func(m: float, d: Dictionary) -> float: return maxf(m, d.r.end.x), 0.0); ok(side < first.position.x, "%s: and left of the big one" % at, "%.0f, %.0f" % [side, first.position.x]); var cut := w.filter(func(d: Dictionary) -> bool: return d.max > 0.0 and d.r.size.x > d.max + 0.5).map(func(d: Dictionary) -> String: return d.s); ok(cut.is_empty(), "%s: the names fit" % at, str(cut))
			for i in Career.STAGES.size():          # the page of a stage
				main.screens.who = ""; SaveGame.data.career = {str(i): i % 4}; SaveGame.data.mine = {"made": true} if i % 5 == 0 else SaveGame.DEFAULTS.mine.duplicate(true);          # on the pages with the most faces one more of his own
				main.screens.go("stage", i); await frames(); var sh: StageSheet = of(StageSheet)[0]; var go_: ModeButton = of(ModeButton).filter(func(q: ModeButton) -> bool: return q.big)[0]; var rows := of(FaceRow); var w := await words(sh); var here := "%s: stage %d" % [at, i + 1]
				ok(said(w, Career.goal_text(i)) and said(w, Tx.s("road.win")) and w.size() == 5, "%s: what each star is for" % here, str(w.map(func(d: Dictionary) -> String: return d.s))); var cut := w.filter(func(d: Dictionary) -> bool: return d.size < 17 or d.r.size.x > d.max + 0.5).map(func(d: Dictionary) -> String: return "%s %d" % [d.s, d.size]); ok(cut.is_empty(), "%s: it can be read" % here, str(cut))
				ok(rows.size() == 2 and rows[1].ids == Career.STAGES[i].away and rows[1].them and not rows[0].them and rows[0].ids[0] == main.screens.who and rows[0].ids.size() == Career.STAGES[i].n, "%s: both sides" % here); var end_: float = rows[1].position.x + rows[1].ids.size() * rows[1].step(); ok(rows[0].position.x + rows[0].ids.size() * rows[0].step() < rows[1].position.x and end_ < go_.position.x + 40.0, "%s: side by side" % here, str(end_, " ", go_.position.x))
				var faces := of(SlantButton).filter(func(q: SlantButton) -> bool: return q.face != ""); var low: float = faces.reduce(func(m: float, q: SlantButton) -> float: return maxf(m, q.position.y + q.size.y), 0.0); var right: float = faces.reduce(func(m: float, q: SlantButton) -> float: return maxf(m, q.position.x + q.size.x), 0.0); ok(low <= main.screens.area().end.y and right <= go_.position.x, "%s: all who can be chosen are on the page" % here, "%.0f %.0f" % [low, right])
			for k: Dictionary in FbDrill.LIST:          # after an exercise, with nothing, in between, with all of it and with more
				for n: int in [0, k.stars[1], k.stars[2], k.stars[2] + 5]:
					SaveGame.data.fb = FbCareer.FRESH.duplicate(true); main.screens.go("fb_results", {"cfg": FbDrill.cfg(k.id, "lok", "areia"), "drill": FbDrill.settle(k.id, n, "lok"), "n": n, "won": true, "lines": []}); await frames(); var sh: DrillSheet = of(DrillSheet)[0]; sh.t = 1.1; var w := await words(sh); var first: ModeButton = main.screens.first; var here := "%s: %s %d" % [at, k.id, n]
					ok(first.big and first.label == FbText.s("tr.again") and k.stars.all(func(q: int) -> bool: return said(w, str(q))), "%s: what each star asks for, and once more" % here); ok(w.any(func(d: Dictionary) -> bool: return d.s.begins_with(FbText.s("line.points", [FbDrill.stars(k.id, n)]))) == (n > 0), "%s: what it brought" % here, str(w.map(func(d: Dictionary) -> String: return d.s)))
					ok(sh.position.x + sh.size.x < first.position.x and sh.position.y + 282.0 < main.screens.area().end.y - 70.0 and w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: it fits" % here)
			SaveGame.data.fb = FbCareer.FRESH.duplicate(true)
			for i in FbCareer.DISTRICTS.size():          # a season: where, who with whom
				FbCareer.d().season = FbCareer.new_season(i, "lok"); main.screens.go("fb_league"); await frames(); var rows := of(FaceRow); var pic: PlaceView = of(PlaceView)[0]; var m := FbCareer.cfg(FbCareer.d().season); var here := "%s: district %d" % [at, i + 1]; ok(rows.size() == 2 and rows[0].ids == m.home and not rows[0].them and rows[1].ids == m.away and rows[1].them and pic.id == "fb_" + str(m.pitch), "%s: where, and both sides" % here)
				var r := Rect2(pic.position, pic.size); ok(main.screens.area().grow(2.0).encloses(r) and r.size.x >= 240.0 and rows.all(func(q: FaceRow) -> bool: return not Rect2(q.position, Vector2(q.ids.size() * q.step(), q.h + 14.0)).intersects(r)) and rows[0].position.x + rows[0].ids.size() * rows[0].step() < rows[1].position.x and rows[1].position.y + 100.0 < main.screens.first.position.y, "%s: clear of each other" % here, str(r))
	Kit.side = -1.0; SaveGame.data.settings.lang = "zh"; main.apply_settings()
	var run := run_of(1, 2); main.screens.go("card", run); await frames(); var one: StreetCard = of(StreetCard)[1]; var id := one.id; one.pressed.emit(); await frames(); ok(run.cards == ["legs", id] and main.run != null and not main.demo, "a card taken: it counts and the next match starts", str(run.cards)); main.to_menu(); await frames()
	main.screens.go("tutorial_done"); await frames(); main.screens.first.pressed.emit(); await frames(); ok(main.run != null and not main.demo and main.cfg.kind == "quick", "after the training straight into a match", str(main.cfg.get("kind", ""))); main.to_menu(); await frames()
	SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true); main.screens.who = ""; main.screens.go("stage", 3); await frames(); var side: Array = of(FaceRow)[0].ids.duplicate(); of(ModeButton).filter(func(q: ModeButton) -> bool: return q.big)[0].pressed.emit(); await frames(); ok(main.cfg.kind == "career" and main.cfg.home == side and side.size() == 3, "those who were shown are those who play", str(side, main.cfg.home)); main.to_menu(); await frames()
	FbCareer.d().season = FbCareer.new_season(0, "mika"); main.screens.go("fb_league"); await frames(); var both := of(FaceRow).map(func(q: FaceRow) -> Array: return q.ids.duplicate()); main.screens.first.pressed.emit(); await frames(); ok(main.fb != null and main.cfg.home == both[0] and main.cfg.away == both[1], "the league match has those who were shown", str(both)); main.to_menu(); await frames()
	ok(Tx.TABLE["menu.tutorial_sub"][1].begins_with(str(Coach.STEPS.size())), "the first page says how many steps the training has", Tx.TABLE["menu.tutorial_sub"][1])
	print("pages: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
