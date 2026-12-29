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
			for done_: Dictionary in [{}, {"0": 2}, {"0": 3, "1": 3, "2": 2}]:          # before a season: the four districts in one row (CR-166)
				FbCareer.d().league = done_; FbCareer.d().season = {}; main.screens.district = -1; main.screens.go("fb_league"); await frames(); var cards := of(DistrictCard); var here := "%s: %d districts won" % [at, done_.size()]; ok(cards.size() == 4 and cards.filter(func(q: DistrictCard) -> bool: return not q.disabled).size() == done_.size() + 1, "%s: four, and as many open as it should be" % here)
				var boxes := cards.map(func(q: DistrictCard) -> Rect2: return Rect2(q.position, q.size)); ok(boxes.all(func(r: Rect2) -> bool: return is_equal_approx(r.position.y, boxes[0].position.y) and r.size.is_equal_approx(boxes[0].size) and r.size.x >= 150.0 and r.size.y >= 190.0 and main.screens.area().grow(2.0).encloses(r)) and range(3).all(func(q: int) -> bool: return boxes[q].end.x + 8.0 <= boxes[q + 1].position.x), "%s: one row of the same size" % here, str(boxes)); ok(boxes[3].end.x > main.screens.area().end.x - 40.0, "%s: as far as the right edge" % here, str(boxes[3]))
				var below := of(SlantButton).filter(func(q: SlantButton) -> bool: return not q is DistrictCard and q.position.y > 60.0).map(func(q: SlantButton) -> Rect2: return Rect2(q.position, q.size)); ok(below.size() >= 7 and below.all(func(r: Rect2) -> bool: return r.position.y >= boxes[0].end.y + 20.0 and below.filter(func(o: Rect2) -> bool: return o.intersects(r)).size() == 1 and main.screens.area().grow(2.0).encloses(r)), "%s: the buttons below are free" % here, str(below))
				for q: DistrictCard in cards: var w := await words(q); var room := q.size.x - q.size.y * DistrictCard.CUT - 32.0; ok(w.all(func(d: Dictionary) -> bool: return d.size >= 18 and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)) and w.size() == 2 + DistrictCard.lines(q.label, room, 19).size() + DistrictCard.lines(q.shut, room, 18, Kit.body).size() and q.disabled == (q.shut != ""), "%s: what stands on number %d" % [here, q.n], str(w.map(func(d: Dictionary) -> String: return "%s %d %.0f/%.0f" % [d.s, d.size, d.r.size.x, d.max])))
			SaveGame.data.fb = FbCareer.FRESH.duplicate(true)
			for i in FbCareer.DISTRICTS.size():          # a season: where, who with whom
				FbCareer.d().season = FbCareer.new_season(i, "lok"); main.screens.go("fb_league"); await frames(); var rows := of(FaceRow); var pic: PlaceView = of(PlaceView)[0]; var m := FbCareer.cfg(FbCareer.d().season); var here := "%s: district %d" % [at, i + 1]; ok(rows.size() == 2 and rows[0].ids == m.home and not rows[0].them and rows[1].ids == m.away and rows[1].them and pic.id == "fb_" + str(m.pitch), "%s: where, and both sides" % here)
				var r := Rect2(pic.position, pic.size); ok(main.screens.area().grow(2.0).encloses(r) and r.size.x >= 240.0 and rows.all(func(q: FaceRow) -> bool: return not Rect2(q.position, Vector2(q.ids.size() * q.step(), q.h + 14.0)).intersects(r)) and rows[0].position.x + rows[0].ids.size() * rows[0].step() < rows[1].position.x and rows[1].position.y + 100.0 < main.screens.first.position.y, "%s: clear of each other" % here, str(r))
			await _balls(at); await _near(at); await _setup(at); await _quick(at); await _mine(at); await _wide(at); await _duel(at); await _duel_bb(at); await _called(at); await _hold(at); await _moments(at)
			main.screens.go("shoot"); await frames(); var line: PicLine = of(PicLine)[0]; var said_ := await words(line); ok(said_.size() == 5 and said(said_, Tx.s("shoot.time", [int(Shootout.SECONDS)])) and main.screens.first != null, "%s: the rules of the shooting contest" % at); ok(said_.all(func(d: Dictionary) -> bool: return d.max <= 0.0 or d.r.size.x <= d.max + 0.5), "%s: they fit" % at); apart("%s: the shooting contest" % at)
	Kit.side = -1.0; SaveGame.data.settings.lang = "zh"; main.apply_settings(); await _true()
	var run := run_of(1, 2); main.screens.go("card", run); await frames(); var one: StreetCard = of(StreetCard)[1]; var id := one.id; one.pressed.emit(); await frames(); ok(run.cards == ["legs", id] and main.run != null and not main.demo, "a card taken: it counts and the next match starts", str(run.cards)); main.to_menu(); await frames()
	main.screens.go("tutorial_done"); await frames(); main.screens.first.pressed.emit(); await frames(); ok(main.run != null and not main.demo and main.cfg.kind == "quick", "after the training straight into a match", str(main.cfg.get("kind", ""))); main.to_menu(); await frames()
	SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true); main.screens.who = ""; main.screens.go("stage", 3); await frames(); var side: Array = of(FaceRow)[0].ids.duplicate(); of(ModeButton).filter(func(q: ModeButton) -> bool: return q.big)[0].pressed.emit(); await frames(); ok(main.cfg.kind == "career" and main.cfg.home == side and side.size() == 3, "those who were shown are those who play", str(side, main.cfg.home)); main.to_menu(); await frames()
	FbCareer.d().season = FbCareer.new_season(0, "mika"); main.screens.go("fb_league"); await frames(); var both := of(FaceRow).map(func(q: FaceRow) -> Array: return q.ids.duplicate()); main.screens.first.pressed.emit(); await frames(); ok(main.fb != null and main.cfg.home == both[0] and main.cfg.away == both[1], "the league match has those who were shown", str(both)); main.to_menu(); await frames()
	ok(Tx.TABLE["menu.tutorial_sub"][1].begins_with(str(Coach.STEPS.size())), "the first page says how many steps the training has", Tx.TABLE["menu.tutorial_sub"][1])
	print("pages: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
## CR-171: the five balls are there to be seen; one tap takes one, and those that are locked say what they cost.
func _balls(at: String) -> void:
	var was: Dictionary = SaveGame.data.career.duplicate(); var skin: String = SaveGame.data.settings.ball
	for n: int in [0, 13, 36]:
		SaveGame.data.career = {"0": n}; SaveGame.data.settings.ball = "classic"; main.screens.go("chars"); await frames(); var l := of(BallButton); var here := "%s: balls with %d stars" % [at, Career.stars()]; var page: Rect2 = main.screens.area().grow(2.0)
		ok(l.map(func(b: BallButton) -> String: return b.look.id) == Career.BALLS.map(func(b: Dictionary) -> String: return b.id) and l.filter(func(b: BallButton) -> bool: return b.on).map(func(b: BallButton) -> String: return b.look.id) == ["classic"], "%s, all five, one of them in use" % here)
		ok(l.all(func(b: BallButton) -> bool: return b.disabled == (Career.stars() < b.look.need) and b.need == (int(b.look.need) if b.disabled else 0)), "%s: open and locked" % here)
		var all_ := of(SlantButton).map(func(b: SlantButton) -> Rect2: return Rect2(b.position, b.size)); ok(l.all(func(b: BallButton) -> bool: var r := Rect2(b.position, b.size); return page.encloses(r) and minf(r.size.x, r.size.y) >= 50.0 and all_.filter(func(o: Rect2) -> bool: return o.intersects(r)).size() == 1), "%s: nothing lies on them" % here)
		for b: BallButton in l: var w := await words(b); ok(said(w, "★%d" % b.look.need) == b.disabled and w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: %s says its price" % [here, b.look.id])
		if n == 13: l[2].pressed.emit(); ok(SaveGame.data.settings.ball == "gold" and l[2].on and not l[0].on, "%s: one tap takes it" % here)
	SaveGame.data.career = was; SaveGame.data.settings.ball = skin
## CR-172: a goal that is still open says how near one has come; the best match counts, and it goes when the goal is reached.
func _near(at: String) -> void:
	SaveGame.data.challenges = {}; SaveGame.data.near = {}; SaveGame.data.fb = FbCareer.FRESH.duplicate(true); var keep := SaveGame.data.duplicate(true); var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var six := Roster.LIST.duplicate(); run.start(six.slice(0, 3), six.slice(3, 6), [2, 2, 2, 2, 2, 2], 5); var m := run.sim; var c := {"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["rocco", "imani", "chiu"], "level": 2}
	m.winner = 1; m.score = [5, 9]; m.stats[0].merge({"tpm": 2, "ast": 4, "pts": 6}, true); await _close(Career.settle(c, m), Career.CHALLENGES[1], 4, at); ok(SaveGame.data.near == {"tri3": 2, "ast5": 4, "pts11": 6} and SaveGame.data.challenges.is_empty(), "%s: a match that falls short is remembered" % at, str(SaveGame.data.near))
	m.stats[0].merge({"tpm": 1, "ast": 0, "pts": 9}, true); await _close(Career.settle(c, m), Career.CHALLENGES[7], 9, at); ok(SaveGame.data.near == {"tri3": 2, "ast5": 4, "pts11": 9}, "%s: only the best of each" % at, str(SaveGame.data.near))
	m.winner = 0; m.score = [9, 5]; m.stats[0].merge({"tpm": 3, "tov": 1}, true); Career.settle(c, m); var N: Dictionary = SaveGame.data.near; ok(SaveGame.data.challenges.keys() == ["tri3"] and not N.has("tri3") and N.lead8 == 4 and not N.has("l4") and not N.has("htc5") and not N.has("clean"), "%s: reached, and gone from the list" % at, str(N))
	m.stats[0].merge({"pts": 6}, true); ok(Career.settle(c, m).all(func(l: Array) -> bool: return l.size() == 2), "%s: half way is not nearly" % at)
	var foot := FbCareer.settle({"kind": "football", "home": ["lok"], "level": 2}, {"score": [2, 1], "won": true, "mvp": 1, "kept": [600, 400], "gold": false, "stats": [{"goals": 2, "assists": 0, "completed": 9, "nutmegs": 1}]}); await _close(foot, FbCareer.FEATS[7], 9, at, true); var F: Dictionary = FbCareer.d().near; ok(F == {"hat": 2, "pass10": 9, "lead3": 1} and FbCareer.d().feats.keys() == ["meg"], "%s: football keeps its own" % at, str(F))
	for q: Array in [["challenges", Career.CHALLENGES, SaveGame.data.near], ["fb_feats", FbCareer.FEATS, F]]:
		main.screens.go(q[0]); await frames(); var l := of(Badge); var right := true; var fits := true
		for i in l.size():
			var x: Dictionary = q[1][i]; var b: Badge = l[i]; var w := await words(b); var open_: bool = not b.done and x.n > 1 and x.k != "level"; right = right and said(w, "%d/%d" % [q[2].get(x.id, 0), x.n]) == open_
			fits = fits and w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)) and w.all(func(d: Dictionary) -> bool: return w.filter(func(e: Dictionary) -> bool: return e.r.intersects(d.r.grow(-3.0))).size() == 1)
		ok(l.size() == 12 and right, "%s: %s say how near" % [at, q[0]]); ok(fits, "%s: %s, all words fit and stand apart" % [at, q[0]])
	run.free(); SaveGame.data = keep
## CR-176: the page after a match says which open goal was nearly reached: one line, the last, in another colour, whatever else there is to say.
func _close(l: Array, x: Dictionary, v: int, at: String, foot := false) -> void:
	var near := l.filter(func(q: Array) -> bool: return q.size() > 2); var name_ := FbText.s("feat." + x.id) if foot else Career.challenge_title(x); ok(near.size() == 1 and near[0][1].begins_with("%s %d/%d" % [name_, v, x.n]), "%s: nearly reached: %s" % [at, x.id], str(near)); if near.is_empty(): return
	var ids := Roster.LIST.slice(0, 6).map(func(q: Dictionary) -> String: return q.id); var zero := ids.map(func(_q: String) -> Dictionary: return {"pts": 9, "fgm": 4, "fga": 9, "tpm": 1, "tpa": 3, "reb": 2, "ast": 4, "stl": 1, "blk": 1, "tov": 1, "goals": 2, "assists": 1, "shots": 5, "on_target": 3, "passes": 12, "completed": 9, "tackles": 2, "dribbles": 3})
	for more: int in [0, 5]:
		var lines: Array = [near[0]] + range(more).map(func(i: int) -> Array: return [Tx.s("line.chem"), "%d" % i]); var r := {"cfg": {"kind": "football", "sport": "football", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "pitch": "areia"} if foot else {"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau"}, "won": true, "score": [5, 3], "stats": zero, "ids": ids, "teams": [0, 0, 0, 1, 1, 1], "mvp": 0, "why": "TARGET", "rec": null, "lines": lines, "tape": []}
		Kit.spy = []; main.screens.go("fb_results" if foot else "results", r); await frames(3); var said_: Array = Kit.spy.filter(func(q: Dictionary) -> bool: return is_instance_valid(q.c) and q.c is Control); Kit.spy = null; var here := "%s: %s with %d other lines" % [at, x.id, more]
		var head_ := said_.filter(func(q: Dictionary) -> bool: return q.s == Tx.s("line.near")); var body := said_.filter(func(q: Dictionary) -> bool: return q.s == near[0][1]); ok(not head_.is_empty() and not body.is_empty() and body[0].size >= 15, "%s: it is there" % here, str(body)); if head_.is_empty(): continue
		var y: float = head_[0].c.position.y; ok(said_.filter(func(q: Dictionary) -> bool: return q.s == Tx.s("line.chem")).all(func(q: Dictionary) -> bool: return q.c.position.y < y - 20.0), "%s: the last of them" % here); var low := of(SlantButton).filter(func(b: SlantButton) -> bool: return b.position.x < 700.0 and b.position.y > 200.0).map(func(b: SlantButton) -> float: return b.position.y); ok(low.all(func(q: float) -> bool: return y + 28.0 < q), "%s: above the buttons" % here, "%.0f, %s" % [y, low])
## CR-173: the football quick match: everybody in one row, a big picture of the pitch, nothing on anything.
func _setup(at: String) -> void:
	for own: bool in [false, true]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true); main.screens.go("fb_setup"); await frames(4); var here := "%s: quick football, %s" % [at, "thirteen" if own else "twelve"]; var page: Rect2 = main.screens.area().grow(2.0)
		var who := of(SlantButton).filter(func(b: SlantButton) -> bool: return b.face != ""); ok(who.size() == Roster.LIST.size() + int(own) and who.all(func(b: SlantButton) -> bool: return is_equal_approx(b.position.y, who[0].position.y) and b.faced()), "%s in one row, with their faces" % here, str(who.size()))
		var all_ := (who + of(SetRow) + of(PlaceCard) + of(MateRow) + of(CharView) + [main.screens.first]).map(func(c: Control) -> Rect2: return Rect2(c.position, c.size)); var go_: SlantButton = of(SlantButton).filter(func(b: SlantButton) -> bool: return b.label == FbText.s("setup.start"))[0]; var g := Rect2(go_.position, go_.size)
		var card: PlaceCard = of(PlaceCard)[0]; ok(card.size.x >= 410.0 and is_equal_approx(card.size.y / card.size.x, 0.5625), "%s: the pitch is big" % here, str(card.size))
		var bad := []; for i in all_.size(): for k in i: if all_[i] != all_[k] and all_[i].grow(-2.0).intersects(all_[k]): bad.append([all_[i], all_[k]])
		ok(bad.is_empty() and all_.all(func(r: Rect2) -> bool: return page.encloses(r) and not r.intersects(g)), "%s: nothing lies on anything" % here, str(bad))
		var w := []; for b: SlantButton in who: w += await words(b)
		ok(w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: the names fit" % here)
	SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true)
## CR-178: the basketball quick match: nothing on anything, and on a tablet a large picture and team-mates with their names.
func _quick(at: String) -> void:
	var L: Dictionary = SaveGame.data.last; var was: int = L.mode; var tab: bool = main.screens.area().size.y > 800.0
	for own: bool in [false, true]: for m: int in [3, 2, 1]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true); L.mode = m; main.screens.go("setup"); await frames(4); var here := "%s: quick basketball, %s, %d" % [at, "thirteen" if own else "twelve", m]; var page: Rect2 = main.screens.area().grow(2.0)
		var go_: SlantButton = of(SlantButton).filter(func(b: SlantButton) -> bool: return b.label == Tx.s("setup.start"))[0]; var who := of(SlantButton).filter(func(b: SlantButton) -> bool: return b.face != ""); var rows := of(MateRow)
		var all_ := (who + of(SetRow) + of(PlaceCard) + rows + of(CharView) + [go_]).map(func(c: Control) -> Rect2: return Rect2(c.position, c.size)); var bad := []; for i in all_.size(): for k in i: if all_[i] != all_[k] and all_[i].grow(-2.0).intersects(all_[k]): bad.append([all_[i], all_[k]])
		ok(who.size() == Roster.LIST.size() + int(own) and rows.size() == int(m > 1) and bad.is_empty() and all_.all(func(r: Rect2) -> bool: return page.encloses(r)), "%s: nothing lies on anything" % here, str(bad))
		if not tab: continue
		var card: PlaceCard = of(PlaceCard)[0]; ok(card.size.x >= 480.0 and card.size.y >= 240.0, "%s: the court is big" % here, str(card.size)); ok(rows.all(func(r: MateRow) -> bool: return r.named and r.size.x >= 480.0), "%s: the team-mates have names" % here)
		for r: MateRow in rows: var w := await words(r); ok(w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: and the names fit" % here, str(w.map(func(d: Dictionary) -> Array: return [d.s, d.size])))
	L.mode = was; SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true)
## CR-186: his own player: the whole width, every trait says what it gives and what it costs, at most four, and he stays on the one he pressed.
func _mine(at: String) -> void:
	var was: Dictionary = SaveGame.data.mine; SaveGame.data.mine = {"made": true, "body": "chiu", "style": 2, "traits": [], "kit": 1, "name": 3}; main.screens.go("mine"); await frames(4); var page: Rect2 = main.screens.area().grow(2.0); var here := "%s: his own player" % at
	var t := of(TraitTile); var go_: SlantButton = of(SlantButton).filter(func(b: SlantButton) -> bool: return b.label == Tx.s("mine.use"))[0]; var all_ := (t + of(SetRow) + of(CharView) + [go_]).map(func(c: Control) -> Rect2: return Rect2(c.position, c.size)); var bad := []
	for i in all_.size(): for k in i: if all_[i].grow(-2.0).intersects(all_[k]): bad.append([all_[i], all_[k]])
	ok(t.size() == MyPlayer.TRAITS.size() and bad.is_empty() and all_.all(func(r: Rect2) -> bool: return page.encloses(r)), "%s: nothing lies on anything" % here, str(bad)); ok(t.any(func(b: TraitTile) -> bool: return b.position.x + b.size.x > page.end.x - 24.0), "%s: to the edge of the page" % here)
	for i in t.size(): var w := await words(t[i]); ok(w.size() == 3 and said(w, t[i].gives) and said(w, t[i].costs) and str(MyPlayer.TRAITS[i].n) in t[i].gives and w.all(func(d: Dictionary) -> bool: return d.size >= 16 and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: %s" % [here, t[i].label], str(w.map(func(d: Dictionary) -> Array: return [d.s, d.size])))
	for i in 5: of(TraitTile)[i].pressed.emit(); await frames(4); ok(SaveGame.data.mine.traits.size() == mini(i + 1, 4) and (i == 4 or of(TraitTile)[i].on and of(TraitTile)[i].has_focus()), "%s: %d chosen" % [here, mini(i + 1, 4)], str(SaveGame.data.mine.traits))
	of(TraitTile)[1].pressed.emit(); await frames(4); ok(SaveGame.data.mine.traits.size() == 3 and not of(TraitTile)[1].on, "%s: one is given back" % here); SaveGame.data.mine = was
## CR-175: the pages of abilities and of exercises use the whole width; nothing lies on anything, every word has its room.
func _wide(at: String) -> void:
	var was: Dictionary = SaveGame.data.mine
	for own: bool in [false, true]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true)
		for id: String in ["chars", "fb_chars", "fb_train", "arts", "cheers", "wear", "world", "clutch"]:
			main.screens.who = "lok"; main.screens.go(id); await frames(3); var here := "%s: %s, %d players" % [at, id, Roster.LIST.size() + int(own)]; var page: Rect2 = main.screens.area().grow(2.0)
			var l := of(SlantButton); var r := l.map(func(c: Control) -> Rect2: return Rect2(c.position, c.size)); var low: float = l.map(func(c: Control) -> float: return c.position.y).max()
			var far: float = r.filter(func(q: Rect2) -> bool: return q.position.y > 140.0).map(func(q: Rect2) -> float: return q.end.x).max(); ok(far > page.end.x - 20.0 and low < page.end.y, "%s: as wide as the page" % here, "%.0f of %.0f" % [far, page.end.x])
			var bad := []; for i in r.size(): for k in i: if r[i].grow(-2.0).intersects(r[k]): bad.append([l[i].get("label"), l[k].get("label")])
			ok(bad.is_empty() and r.all(func(q: Rect2) -> bool: return page.encloses(q)), "%s: nothing lies on anything" % here, str(bad))
			var small := []; for b: Control in l: if b is AbilityButton or b is DrillTile: for d: Dictionary in await words(b): if d.size < 16 or (d.max > 0.0 and d.r.size.x > d.max + 0.5) or d.size < d.want: small.append("%s %d/%d" % [d.s, d.size, d.want])
			if id == "clutch": ok(of(MomentTile).size() == 6 and of(MomentTile).map(func(b: MomentTile) -> float: return b.position.x + b.size.x).max() > page.end.x - 20.0, "%s: the six moments reach the edge" % here)
			for s: PlaceStrip in of(PlaceStrip): var q := Rect2(s.position, s.size); ok(page.encloses(q) and q.end.x > page.end.x - 20.0 and not r.any(func(o: Rect2) -> bool: return o.intersects(q)) and range(8).all(func(i: int) -> bool: return s.cell(i).size.x > 200.0 and s.cell(i).size.y > 88.0), "%s: the places are big and clear of all buttons" % here, "%s %s" % [q, s.cell(0).size])
			ok(small.is_empty() and of(DrillTile).all(func(b: DrillTile) -> bool: return b.fits()), "%s: every word at its full size" % here, str(small))
	SaveGame.data.mine = was
## CR-169: the crew that calls one out stands on its own ground; of a match half way the board.
func _called(at: String) -> void:
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true); SaveGame.data.last.me = "lok"; FbCareer.d().called = {"quick": 3, "gate": 1, "guns": 1, "weave": 1, "tie": 1}
	for d: Dictionary in FbCalled.CREWS + FbCalled.sits():
		main.screens.call_id = d.id; main.screens.call_step = -1; main.screens.go("fb_called"); await frames(); var here := "%s: %s" % [at, d.id]; var crew := FbCalled.is_crew(d.id); var po: CalledPoster = of(CalledPoster)[0]; var team := po.get_children().filter(func(q: Node) -> bool: return q is TeamView)
		ok(po.place == "fb_" + (str(d.pitch) if crew else str(main.screens._pitch())) and team.size() == int(crew) and (not crew or team[0].models.map(func(q: CharModel) -> String: return q.body.trim_suffix("_fb")) == FbCalled.crew(d.id, "lok") and Rect2(Vector2.ZERO, po.size).encloses(Rect2(team[0].position, team[0].size))), "%s: those three, on their own ground" % here)
		var page: Rect2 = main.screens.area().grow(2.0); var r := Rect2(po.position, po.size); var all := rooms(); var over := all.keys().filter(func(k: String) -> bool: return not k.begins_with("CalledPoster") and (all[k] as Rect2).intersects(r)); ok(page.encloses(r) and r.size.x >= 440.0 and r.size.y >= 250.0 and over.is_empty(), "%s: nothing lies on the poster" % here, "%s %s" % [r, over])
		var below := of(Label).filter(func(q: Label) -> bool: return q.text in [FbText.s("ca_t." + d.id), FbText.s("ca_s." + str(d.get("third", "sit")))]).map(func(q: Label) -> Rect2: return Rect2(q.position, q.size)); var go_ := Rect2(main.screens.first.position, main.screens.first.size); ok(below.size() == 2 and below[0].end.y <= below[1].position.y + 0.5 and below.all(func(q: Rect2) -> bool: return page.encloses(q) and q.position.y >= r.end.y and not q.intersects(go_)), "%s: the rules stand under it, above the button" % here, "%s %s" % [below, go_])
		var w := await words(po.get_children()[-1]); ok(said(w, FbText.s("ca." + d.id)) and w.size() == (3 if crew else 5) and w.all(func(q: Dictionary) -> bool: return q.size >= 16 and (q.max <= 0.0 or q.r.size.x <= q.max + 0.5)), "%s: the words on it fit" % here, str(w.map(func(q: Dictionary) -> String: return "%s %d" % [q.s, q.size])))
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true)
## CR-168: two men face to face, and between them who it may be and what each of them is good at.
func _duel(at: String) -> void:
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true); SaveGame.data.last.me = "lok"; main.screens.rival = "bao"; FbCareer.d().duel = {"bao": 3}
	for own: bool in [false, true]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true); main.screens.go("fb_duel"); await frames(4); var here := "%s: %s" % [at, "thirteen to choose from" if own else "twelve"]; var men := of(CharView); var tiles := of(FaceTile); var sh: DuelSheet = of(DuelSheet)[0]; var page: Rect2 = main.screens.area().grow(2.0)
		ok(men.size() == 2 and men[0].id == "lok" and not men[0].them and men[1].id == "bao" and men[1].them and men[0].yaw > 0.0 and men[1].yaw < 0.0 and men[0].size.is_equal_approx(men[1].size), "%s, the two of them face to face, on one scale" % here)
		var a := Rect2(men[0].position, men[0].size); var b := Rect2(men[1].position, men[1].size); var mid := tiles.map(func(q: FaceTile) -> Rect2: return Rect2(q.position, q.size)) + [Rect2(sh.position, sh.size)] + of(SetRow).map(func(q: Control) -> Rect2: return Rect2(q.position, q.size)); var go_: Rect2 = Rect2(main.screens.first.position, main.screens.first.size)
		ok(page.encloses(a) and page.encloses(b) and mid.all(func(r: Rect2) -> bool: return page.encloses(r) and r.position.x >= a.end.x and r.end.x <= b.position.x and not r.intersects(go_) and mid.filter(func(o: Rect2) -> bool: return o.intersects(r)).size() == 1) and b.end.y <= go_.position.y, "%s: nothing lies on anything" % here, "%s %s %s %s" % [a, b, go_, mid])
		ok(tiles.size() == 2 * Roster.LIST.size() - 1 + int(own) and tiles.filter(func(q: FaceTile) -> bool: return q.star).map(func(q: FaceTile) -> String: return q.face) == ["bao"] and tiles.filter(func(q: FaceTile) -> bool: return q.on).map(func(q: FaceTile) -> String: return q.face) == ["lok", "bao"], "%s: who is chosen, and who was beaten" % here, str(tiles.size()))
		var w := await words(sh); var his: Dictionary = FbRoster.by_id("bao").fb; var mine: Dictionary = FbCareer.rated("lok").fb; ok(DuelSheet.WHAT.all(func(k: String) -> bool: return said(w, FbText.s("grow." + k)) and said(w, str(roundi(his[k]))) and said(w, str(roundi(mine[k])))) and w.any(func(d: Dictionary) -> bool: return d.s.contains(FbText.s("duel.beaten", [Tx.s("level.2")]))), "%s: the figures of the match itself" % here)
		for q: FaceTile in tiles: w += await words(q)
		ok(w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: all words fit" % here, str(w.filter(func(d: Dictionary) -> bool: return d.size < Kit.SMALL or d.max > 0.0 and d.r.size.x > d.max + 0.5).map(func(d: Dictionary) -> String: return d.s)))
	of(FaceTile).filter(func(q: FaceTile) -> bool: return q.them and q.face == "mika")[0].pressed.emit(); await frames(4); ok(of(CharView)[1].id == "mika" and of(DuelSheet)[0].foe == "mika" and SaveGame.data.last.me == "lok", "%s: another opponent" % at)
	of(FaceTile).filter(func(q: FaceTile) -> bool: return not q.them and q.face == "mika")[0].pressed.emit(); await frames(4); var two := of(CharView).map(func(q: CharView) -> String: return q.id); ok(two[0] == "mika" and two[1] != "mika" and of(DuelSheet)[0].me == "mika" and of(DuelSheet)[0].foe == two[1], "%s: nobody against himself" % at, str(two))
	SaveGame.data.last.me = "lok"; SaveGame.data.fb = FbCareer.FRESH.duplicate(true); SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true)
func _duel_bb(at: String) -> void:
	SaveGame.data.fb = FbCareer.FRESH.duplicate(true); SaveGame.data.last.me = "lok"; main.screens.rival = "bao"; SaveGame.data.duel = {"bao": 3}
	for own: bool in [false, true]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true); main.screens.go("duel"); await frames(4); var here := "%s: %s" % [at, "thirteen to choose from" if own else "twelve"]; var men := of(CharView); var tiles := of(FaceTile); var sh: DuelSheet = of(DuelSheet)[0]; var page: Rect2 = main.screens.area().grow(2.0)
		ok(men.size() == 2 and men[0].id == "lok" and not men[0].them and men[1].id == "bao" and men[1].them and men[0].yaw > 0.0 and men[1].yaw < 0.0 and men[0].size.is_equal_approx(men[1].size), "%s, the two of them face to face, on one scale" % here)
		var a := Rect2(men[0].position, men[0].size); var b := Rect2(men[1].position, men[1].size); var mid := tiles.map(func(q: FaceTile) -> Rect2: return Rect2(q.position, q.size)) + [Rect2(sh.position, sh.size)] + of(SetRow).map(func(q: Control) -> Rect2: return Rect2(q.position, q.size)); var go_: Rect2 = Rect2(main.screens.first.position, main.screens.first.size)
		ok(page.encloses(a) and page.encloses(b) and mid.all(func(r: Rect2) -> bool: return page.encloses(r) and r.position.x >= a.end.x and r.end.x <= b.position.x and not r.intersects(go_) and mid.filter(func(o: Rect2) -> bool: return o.intersects(r)).size() == 1) and b.end.y <= go_.position.y, "%s: nothing lies on anything" % here, "%s %s %s %s" % [a, b, go_, mid])
		ok(tiles.size() == 2 * Roster.LIST.size() - 1 + int(own) and tiles.filter(func(q: FaceTile) -> bool: return q.star).map(func(q: FaceTile) -> String: return q.face) == ["bao"] and tiles.filter(func(q: FaceTile) -> bool: return q.on).map(func(q: FaceTile) -> String: return q.face) == ["lok", "bao"], "%s: who is chosen, and who was beaten" % here, str(tiles.size()))
		var w := await words(sh); var his: Dictionary = Roster.by_id("bao"); var mine: Dictionary = Career.rated("lok"); ok(DuelSheet.HOOPS.all(func(k: String) -> bool: return said(w, Tx.s("rate." + k)) and said(w, str(roundi(his[k]))) and said(w, str(roundi(mine[k])))) and w.any(func(d: Dictionary) -> bool: return d.s.contains(FbText.s("duel.beaten", [Tx.s("level.2")]))), "%s: the figures of the match itself" % here)
		for q: FaceTile in tiles: w += await words(q)
		ok(w.all(func(d: Dictionary) -> bool: return d.size >= Kit.SMALL and (d.max <= 0.0 or d.r.size.x <= d.max + 0.5)), "%s: all words fit" % here, str(w.filter(func(d: Dictionary) -> bool: return d.size < Kit.SMALL or d.max > 0.0 and d.r.size.x > d.max + 0.5).map(func(d: Dictionary) -> String: return d.s)))
	of(FaceTile).filter(func(q: FaceTile) -> bool: return q.them and q.face == "mika")[0].pressed.emit(); await frames(4); ok(of(CharView)[1].id == "mika" and of(DuelSheet)[0].foe == "mika" and SaveGame.data.last.me == "lok", "%s: another opponent" % at)
	of(FaceTile).filter(func(q: FaceTile) -> bool: return not q.them and q.face == "mika")[0].pressed.emit(); await frames(4); var two := of(CharView).map(func(q: CharView) -> String: return q.id); ok(two[0] == "mika" and two[1] != "mika" and of(DuelSheet)[0].me == "mika" and of(DuelSheet)[0].foe == two[1], "%s: nobody against himself" % at, str(two))
	SaveGame.data.last.me = "lok"; SaveGame.data.duel = {}; SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true)
## Everything on the page that has words or faces, with the room it takes.
func rooms() -> Dictionary:
	var o := {}; for n: Node in main.screens.box.get_children():
		if n is Label and n.text != "": o["words " + n.text.left(14)] = Rect2(n.position, Vector2(minf(n.size.x, n.get_line_count() * 9999.0) if n.autowrap_mode != TextServer.AUTOWRAP_OFF else n.get_minimum_size().x, n.get_minimum_size().y))
		elif n is FaceRow: o["faces %s" % n.them] = Rect2(n.position, Vector2(n.ids.size() * n.step(), n.h + 14.0))
		elif n is SlantButton or n is PicLine or n is MomentBoard or n is MomentWays: o["%s %d" % [n.get_script().get_global_name(), n.get_index()]] = Rect2(n.position, n.size)
	return o
func apart(at: String) -> void:
	var R := rooms(); var K := R.keys(); var hit := ""; var out := ""; var page := main.screens.area().grow(12.0)
	for i in K.size():
		if not page.encloses(R[K[i]]): out += " %s %s" % [K[i], R[K[i]]]
		for j in i: if R[K[i]].grow(-2.0).intersects(R[K[j]].grow(-2.0)): hit += " %s on %s" % [K[i], K[j]]
	ok(hit == "", "%s: nothing lies on anything" % at, hit); ok(out == "", "%s: all of it on the page" % at, out)
## CR-118: the hold. The rules are those of the table, and who is shown is who plays.
func _hold(at: String) -> void:
	for own: bool in [false, true]:
		SaveGame.data.mine = {"made": true} if own else SaveGame.DEFAULTS.mine.duplicate(true); main.screens.go("htc"); await frames(); var here := "%s: the hold, %d faces" % [at, main.screens.people().size()]; var rows := of(FaceRow); var m := Career.run_match(main.screens.next_run); var w := await words(of(PicLine)[0]); var r := RuleSet.make("hold")
		ok(rows.size() == 2 and rows[0].ids == m.home and not rows[0].them and rows[1].ids == m.away and rows[1].them, "%s: both sides are those who play" % here); ok(w.size() == 4 and said(w, Tx.s("first_to", [r.target])) and said(w, Tx.s("hold.time", [int(r.time / 60.0)])), "%s: the rules in four pictures" % here, str(w.map(func(d: Dictionary) -> String: return d.s)))
		ok(w.all(func(d: Dictionary) -> bool: return d.max <= 0.0 or d.r.size.x <= d.max + 0.5), "%s: they fit" % here); apart(here)
	SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true)
## CR-118: the last seconds.
func _moments(at: String) -> void:
	for d: Dictionary in Clutch.SITS:
		main.screens.clu = d.id; main.screens.go("clutch"); await frames(); var here := "%s: %s" % [at, d.id]; var way: MomentWays = of(MomentWays)[0]; var w := await words(way); ok(of(MomentBoard)[0].theirs == (int(d.start.first) == 1), "%s: the right side has the ball" % here); ok(way.rows.size() in [2, 3] and way.rows.all(func(q: Array) -> bool: return said(w, q[1]) and said(w, MomentWays.say(q[3])) and drawn(q[0])), "%s: what a basket means" % here, str(way.rows))
		ok(w.all(func(q: Dictionary) -> bool: return q.size >= Kit.SMALL and (q.max <= 0.0 or q.r.size.x <= q.max + 0.5)), "%s: it fits" % here, str(w.filter(func(q: Dictionary) -> bool: return q.max > 0.0 and q.r.size.x > q.max).map(func(q: Dictionary) -> String: return q.s))); apart(here)
## What the page promises is what the match does with such a basket.
func _true() -> void:
	for d: Dictionary in Clutch.SITS:
		main.start_match(Clutch.cfg(d.id, "lok", 0)); await frames(); var m := main.run.sim; var rows := MomentWays.ways(d.start.score, int(d.start.first), d.start.get("golden", false)); ok(m.score == d.start.score, "%s begins with this score" % d.id)
		for q: Array in rows:
			if q[1] == Tx.s("mom.hold"): ok(q[2] == "%d–%d" % d.start.score and q[3] == ("win" if m.score[0] > m.score[1] else "tie"), "%s: held to the end" % d.id, str(q)); continue
			var us: bool = q[1] == Tx.s("mom.any") or q[1] in [Tx.s("mom.two", [2]), Tx.s("mom.two", [3])]; var pts := 3 if q[1] == Tx.s("mom.two", [3]) else 2; var t := 0 if us else 1; var was: Array = m.score.duplicate(); m.score[t] += pts; var gap: int = m.score[0] - m.score[1]; var over := m.decided_by(t) != ""
			var want := ("win" if us else "lost") if over else "lead" if gap > 0 else "tie" if gap == 0 else "behind" if us else "passed"; ok(q[3] == want and (q[2] == "" or q[2] == "%d–%d" % m.score), "%s: %s" % [d.id, q[1]], "%s, the match says %s %s" % [q, want, m.score]); m.score = was
		main.to_menu(); await frames()
