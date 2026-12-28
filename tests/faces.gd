extends SceneTree
## Faces in the menus (CR-092): everybody has one, it is taken once, again after a change of clothes; opponents have their own; and behind the football pages there is no basketball court.
## godot --headless --path game -s ../tests/faces.gd ; exit 1 on failure
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func buttons() -> Array: return main.screens.box.get_children().filter(func(c: Node) -> bool: return c is SlantButton and c.face != "")
func _go() -> void:
	SaveGame.path = "user://test_faces.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(4)
	var all: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var n0 := Faces.made; main.screens.go("chars"); await frames(20)
	ok(buttons().map(func(b: SlantButton) -> String: return b.face) == all, "a face on every button"); ok(Faces.made == n0 + all.size(), "each taken once", "%d" % (Faces.made - n0)); ok(all.all(func(i: String) -> bool: return Faces.of(i) != null and Faces.of(i, true) == null), "without colour is another picture"); await frames(12)
	n0 = Faces.made
	for p: String in ["setup", "clutch", "htc", "shoot", "world", "wear", "chars"]:
		main.screens.go(p); await frames(6); var b := buttons().filter(func(q: SlantButton) -> bool: return not q.them); ok(b.size() == all.size(), "%s: a face on every button" % p, str(b.size())); var bare := func(q: SlantButton) -> bool: return q is FaceTile and not q.named
		ok(b.all(func(q: SlantButton) -> bool: return q.faced() and (bare.call(q) or q.room() >= 50.0)), "%s: and room for the name, where there is one" % p); ok(p in ["setup", "htc"] or b.any(func(q: SlantButton) -> bool: return q.on and not bare.call(q)), "%s: whoever is chosen has his name (CR-226)" % p)
	ok(Faces.made == n0, "the same pictures on all of them", "%d more" % (Faces.made - n0))
	SaveGame.data.wear["lok"] = Wear.of("lok"); SaveGame.data.wear.lok[Wear.SLOTS.keys()[0]] = 1; ok(Faces.of("lok") == null, "other clothes: the old picture is not shown"); await frames(4); ok(Faces.of("lok") != null and Faces.made == n0 + 1, "but a new one, of him alone"); SaveGame.data.wear.erase("lok")
	# the first page takes them ahead of time, an open page goes first
	Faces.pics.clear(); main.screens.go("menu"); await frames(3); ok(Faces.pics.size() <= 1, "not in the moment the page opens, only the one that stands on it", str(Faces.pics.keys())); await create_timer(1.0 + Faces.PAUSE * (all.size() * 2 + 2)).timeout; ok(all.all(func(i: String) -> bool: return Faces.of(i) != null and Faces.of(i, true) != null), "after a few seconds everybody is there, the opponents as well", str(Faces.pics.keys()))
	Faces.pics.clear(); main.screens.go("menu"); await frames(2); main.screens.go("records"); await create_timer(1.6).timeout; ok(Faces.pics.is_empty() and Faces.later.size() == all.size() * 2, "on another page it waits", str(Faces.pics.keys())); await frames(2)
	# whom one meets
	SaveGame.data.career = {"0": 3, "1": 2, "2": 1}; main.screens.go("career"); await frames(3); var road: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is RoadTile); ok(road.size() == Career.STAGES.size(), "the whole road is there (CR-093)", str(road.size()))
	for i in road.size(): var b: RoadTile = road[i]; ok(b.face == Career.STAGES[i].away[0] and b.them and b.n == i + 1 and b.disabled != Career.open_stage(i) and b.stars == int(SaveGame.data.career.get(str(i), 0)) and b.boss == Career.STAGES[i].has("boss"), "stage %d shows who waits there, the stars and whether it is open" % (i + 1))
	ok(road.filter(func(b: RoadTile) -> bool: return b.next).map(func(b: RoadTile) -> int: return b.n) == [4] and main.screens.first == road[3], "one arrow: where one goes on"); var all_in := main.screens.area(); ok(road.all(func(b: RoadTile) -> bool: return all_in.encloses(Rect2(b.position, b.size))), "all of it on the screen")
	for i in road.size(): for k in i: ok(not Rect2(road[i].position, road[i].size).intersects(Rect2(road[k].position, road[k].size)), "%d and %d do not cover each other" % [i + 1, k + 1])
	main.screens.go("stage", 3); await frames(2); var rows: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is FaceRow); ok(rows.size() == 2 and rows[1].ids == Career.STAGES[3].away and rows[1].them, "a stage shows all of them"); ok(not rows[0].them and rows[0].ids.size() == 3 and rows[0].ids[0] == main.screens.who, "and those who play on your side (CR-115)"); ok(buttons().all(func(b: SlantButton) -> bool: return not b.face in Career.STAGES[3].away), "and whoever is there cannot be chosen")
	# medals and records (CR-094)
	var badges := func() -> Array: return main.screens.box.get_children().filter(func(c: Node) -> bool: return c is Badge)
	var inside := func(l: Array) -> bool: return l.all(func(b: Badge) -> bool: return main.screens.area().grow(1.0).encloses(Rect2(b.position, b.size)) and l.all(func(q: Badge) -> bool: return q == b or not Rect2(q.position, q.size).intersects(Rect2(b.position, b.size))))
	SaveGame.data.challenges = {Career.CHALLENGES[2].id: 1}; FbCareer.d().feats = {FbCareer.FEATS[1].id: 1, FbCareer.FEATS[5].id: 1}
	main.screens.go("challenges"); await frames(2); var m: Array = badges.call(); ok(m.size() == Career.CHALLENGES.size() and range(m.size()).all(func(i: int) -> bool: return m[i].done == (i == 2) and m[i].title == Career.challenge_title(Career.CHALLENGES[i])), "a medal for every challenge, gold when it is won"); ok(inside.call(m), "medals on the screen, side by side")
	var track: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is StarTrack); ok(track.size() == 1 and track[0].stars == Career.stars(), "the stars one has"); var g := StarTrack.gifts()
	for k: String in Career.COURT_NEED: ok(Career.COURT_NEED[k] == 0 or g[Career.COURT_NEED[k]].get("court", "") == k, "%s is on the way of the stars" % k)
	for b: Dictionary in Career.BALLS: ok(b.need == 0 or g[b.need].ball.id == b.id, "the %s ball is on the way of the stars" % b.id)
	main.screens.go("fb_feats"); await frames(2); m = badges.call(); ok(m.size() == FbCareer.FEATS.size() and range(m.size()).all(func(i: int) -> bool: return m[i].done == (i in [1, 5])) and inside.call(m), "football has its own medals")
	SaveGame.data.totals.merge({"games": 4, "wins": 3}, true); FbCareer.d().totals.merge({"games": 2, "shots": 8, "on_target": 2}, true)
	main.screens.go("records"); await frames(2); m = badges.call(); ok(m.size() == 15 and inside.call(m) and m[0].number == "4" and is_equal_approx(m[2].share, 0.75) and main.screens.char_view != null, "basketball records with oneself beside them"); main.screens.go("fb_records"); await frames(2); m = badges.call(); ok(m.size() == 16 and inside.call(m) and m[0].number == "2" and is_equal_approx(m[8].share, 0.25) and main.screens.char_view.football, "football records are football's own")
	# the match so far, beside the pause (CR-095)
	Versus.off = true
	for c: Dictionary in [{"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "mate_level": 2, "court": "macau", "seed": 4}, {"sport": "football", "kind": "football", "home": ["mika", "lok", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "mate_level": 2, "pitch": "areia", "seed": 4}]:
		main.start_match(c.duplicate(true)); await frames(3); var foot := main.fb != null
		if foot: main.fb.run.sim.score = [2, 1]; main.fb.run.sim.players[1].stats.goals = 2
		else: main.run.sim.score = [7, 5]; main.run.sim.stats[1].pts = 7
		main.pause(); await frames(2); var sf: Array = main.screens.box.get_children().filter(func(q: Node) -> bool: return q is SoFar); ok(sf.size() == 1, "the pause shows the match so far"); if sf.is_empty(): continue
		var says := func(q: Node) -> String: return q.text if q is Label else ""
		var words := "|".join(main.screens.box.get_children().map(says)); ok(words.contains(FbText.s("tip." + main.input.device) if foot else Tx.s("help." + main.input.device)) and words.contains(Tx.s("tactic")) == not foot, "the controls of this sport and no orders that do nothing")
		var o: SoFar = sf[0]; var ids := func(tm: int) -> Array: return o.sides[tm].map(func(q: Array) -> String: return q[0])
		ok(ids.call(0) == c.home and ids.call(1) == c.away and o.score == ([2, 1] if foot else [7, 5]) and o.sides[0][1][1] == (2 if foot else 7) and o.sides[0][0][3] and not o.sides[0][1][3], "who has done what, and which one is oneself")
		var rs := Rect2(o.position, o.size); ok(main.screens.area().grow(1.0).encloses(rs) and main.screens.box.get_children().all(func(q: Node) -> bool: return not q is SlantButton or not rs.intersects(Rect2(q.position, q.size))), "beside the buttons", str(rs)); main.leave(); await frames(3)
	Versus.off = false
	# places (CR-096)
	ok(PlaceCard.ORDER == Stage.COURTS.keys() + FbStage.PITCHES.keys().map(func(k: String) -> String: return "fb_" + k) or PlaceCard.ORDER.size() == Stage.COURTS.size() + FbStage.PITCHES.size() and Stage.COURTS.keys().all(func(k: String) -> bool: return k in PlaceCard.ORDER) and FbStage.PITCHES.keys().all(func(k: String) -> bool: return "fb_" + k in PlaceCard.ORDER), "every court and every pitch has its picture")
	var small := PlaceCard.TEX.get_size(); var old: Texture2D = PlaceCard.fine; PlaceCard.fine = null; Packs.gone = {"pictures": 0.4}; ok(PlaceCard.sheet() == PlaceCard.TEX, "the small pictures until the sharp ones are here (CR-167)"); Packs.gone = {}; var big := PlaceCard.sheet(); ok(big != PlaceCard.TEX and big.get_size() == small * 2.0 and PlaceCard.sheet() == big, "then the sharp ones, in the same places", "%s %s" % [small, big.get_size()])
	var a_ := PlaceCard.TEX.get_image(); var b_ := big.get_image(); for im: Image in [a_, b_]: im.decompress(); im.convert(Image.FORMAT_RGB8); im.resize(96, 54, Image.INTERPOLATE_LANCZOS)
	var off := 0.0; for y in 54: for x in 96: var u := a_.get_pixel(x, y); var v := b_.get_pixel(x, y); off += absf(u.get_luminance() - v.get_luminance())
	ok(off / 5184.0 < 0.03, "the same nine pictures", "%.3f" % (off / 5184.0)); if old != null: PlaceCard.fine = old
	var cards := func() -> Array: return main.screens.box.get_children().filter(func(q: Node) -> bool: return q is PlaceCard)
	SaveGame.data.career = {}; SaveGame.data.challenges = {}; SaveGame.data.last.court = "macau"; main.screens.go("setup"); await frames(3); var one: PlaceCard = cards.call()[0]
	ok(one.id == "macau" and one.n == 1 and one.all == Stage.COURTS.size() and one.note.contains(str(Career.COURT_NEED.harbor)), "a new player: one court, and what opens the next", one.note); one.pressed.emit(); ok(one.id == "macau" and SaveGame.data.last.court == "macau", "a press does not leave the only court")
	SaveGame.data.career = {"0": 3, "1": 3, "2": 3}; main.screens.go("setup"); await frames(3); var three: PlaceCard = cards.call()[0]; var went := []; for q in 3: three.pressed.emit(); went.append(SaveGame.data.last.court)
	ok(three.n == 3 and went == ["harbor", "kuniam", "macau"] and three.id == "macau" and three.label == Tx.s("court.macau"), "every press is the next open court, picture and name with it", str(went))
	main.screens.go("fb_setup"); await frames(3); var foot_: PlaceCard = cards.call()[0]; var was: int = FbCareer.d().setup.pitch; foot_.pressed.emit(); var ks := FbStage.PITCHES.keys()
	ok(FbCareer.d().setup.pitch == (was + 1) % ks.size() and foot_.id == "fb_" + ks[FbCareer.d().setup.pitch] and foot_.n == ks.size(), "the pitches too")
	main.screens.go("fb_league"); await frames(3); ok(main.screens.box.get_children().filter(func(q: Node) -> bool: return q is SlantButton and q.place != "").map(func(q: SlantButton) -> String: return q.place) == FbCareer.DISTRICTS.map(func(q: Dictionary) -> String: return "fb_" + q.pitch), "each district of the league shows its pitch")
	main.screens.go("stage", 5); await frames(3); ok(main.screens.box.get_children().any(func(q: Node) -> bool: return q is PlaceView and q.id == Career.STAGES[5].court), "a stage shows where it is played")
	# football pages
	SaveGame.data.last.sport = "football"; Keep.shaders = {}
	for p: String in ["fb_league", "fb_hold", "fb_called", "fb_duel", "fb_train", "fb_setup", "fb_feats", "fb_records", "world", "settings"]: main.screens.go(p); await frames(3); ok(main.fb != null or main.screens.drawn() and not main.world.visible, "%s: no basketball court behind it" % p)
	SaveGame.data.last.sport = "basketball"; main.screens.go("setup"); await frames(3); ok(main.world.visible and not main.screens.drawn(), "and basketball has its own back")
	main.queue_free(); await frames(3); ok(Faces.pics.is_empty(), "nothing is held when the menus are gone"); print("faces: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
