extends SceneTree
## godot --headless --path game -s ../tests/world_map.gd   The map: keys, pad and thumbs lead to the same places, only open places are entered, every button says what it does, and the words fit on every screen.
var good := 0; var bad := 0; var map: WorldMap; var got := []; var spy: Array = []; var d0 := {}
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func _initialize() -> void: WorldMap.walk = true; _all.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func make(d: Dictionary, who := "lok") -> void:
	if map: map.queue_free(); await frames(2)
	got = []; map = WorldMap.new(); root.add_child(map); map.setup(who, d); map.play.connect(func(c: Dictionary) -> void: got.append(["play", c])); map.explore.connect(func(p: String, w: String) -> void: got.append(["explore", p, w])); map.closed.connect(func() -> void: got.append(["closed"])); await frames(3)
func settle_() -> void: for i in 1500: map._process(1.0 / 60.0); if not map.walking and map.news_t < 0.0 and map.news.is_empty() and map.intro >= 1.0 and i > 60: break
func key(k: Key) -> void: for down: bool in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func pad(b: JoyButton) -> void: for down: bool in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func tap(p: Vector2, id := 0) -> void: for down: bool in [true, false]: var e := InputEventScreenTouch.new(); e.index = id; e.position = root.get_final_transform() * p; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
func button(word: String) -> SlantButton:
	for c in map.card.get_children(): if c is SlantButton and word in c.label: return c
	return null
func rich(n := 60) -> Dictionary:
	var d := Journey.fresh("lok")
	for i: String in Places.ids(): d.rep[i] = n
	return d
func _all() -> void:
	SaveGame.path = "user://test_world_map.json"; SaveGame.load_all(); root.size = Vector2i(1280, 720); Tx.set_lang("zh")
	await make(Journey.fresh("lok")); settle_(); ok(map.at == "tapseac", "starts at Tap Seac"); await key(KEY_UP); settle_(); ok(map.at == "tapseac" and map.look == "guia", "a closed place is shown and not entered (%s %s)" % [map.at, map.look]); ok(button("") == null, "a closed place offers no match")
	await key(KEY_ENTER); ok(got.is_empty(), "nothing to choose on a closed place"); await make(rich()); settle_(); await key(KEY_UP); ok(map.walking, "arrow up walks"); settle_(); ok(map.at == "guia" and map.d.at == "guia", "arrow up leads to Guia: " + map.at); await key(KEY_ENTER); ok(map.in_card, "Enter goes to the card")
	await key(KEY_ENTER); ok(got == [["explore", "guia", "lok"]], "Enter on the first button walks there, as at Tap Seac: %s" % [got]); got = []; await key(KEY_UP)
	await key(KEY_ENTER); ok(got.size() == 1 and got[0][0] == "play" and got[0][1].court == "rooftop" and got[0][1].home[0] == "lok" and got[0][1].sport == "basketball", "Enter on the button above it starts a match: %s" % [got]); await key(KEY_ESCAPE); ok(not map.in_card and got.size() == 1, "Esc leaves the card first"); await key(KEY_ESCAPE); ok(got.size() == 2 and got[1][0] == "closed", "Esc closes the map")
	var tris := 0; for k: String in WorldMap.kit.m: if WorldMap.kit.m[k] is ArrayMesh: tris += (WorldMap.kit.m[k] as ArrayMesh).surface_get_array_index_len(0) / 3
	ok(tris > 5000 and tris <= 30000, "the model has %d triangles: a menu may not weigh more than 30,000 (45,000 with him, the markers and the words)" % tris)
	# every arrow leads somewhere, and every path can be walked with arrows
	for id: String in Places.ids(): for n: String in Places.by_id(id).next:
		map.at = id; var hit := false; for a in 16: if map.towards(Vector2.from_angle(TAU * a / 16.0)) == n: hit = true
		ok(hit, "from %s nobody can steer to %s" % [id, n]); var four := false; for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: if map.towards(v) == n: four = true
		ok(four, "from %s no arrow key leads to %s" % [id, n]); var P := map._between(id, n); ok(P.size() > 3 and P[0].distance_to(map._node_at(id)) < 0.3 and P[-1].distance_to(map._node_at(n)) < 0.3, "the path %s - %s does not join them" % [id, n])
	await make(rich()); settle_(); await pad(JOY_BUTTON_DPAD_RIGHT); settle_(); ok(map.at == "kuniam", "the pad leads to Kun Iam: " + map.at); await pad(JOY_BUTTON_B); ok(got.size() == 1 and got[0][0] == "closed", "B closes")
	for wh: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(2400, 1080)]:
		root.size = wh; await make(rich()); settle_(); var vis: Array = Places.ids().filter(func(i: String) -> bool: var q := map._screen(map._node_at(i)); return q.x > 160 and q.x < map._box().position.x - 20 and q.y > 90 and q.y < map.over.size.y - 80 and i != "tapseac"); ok(vis.size() >= 1, "%s: only %d other places in sight" % [wh, vis.size()])
		for i: String in vis: ok(map.pick(map._screen(map._node_at(i))) == i, "%s: a thumb on %s picks %s" % [wh, i, map.pick(map._screen(map._node_at(i)))])
		await tap(map._screen(map._node_at(vis[0]))); settle_(); ok(map.at == vis[0], "%s: tapped %s, stands at %s" % [wh, vis[0], map.at]); map.go("tapseac"); settle_(); await frames(3); var b := button("四處"); ok(b != null and b.size.y >= 58.0, "%s: walk around" % wh); await tap(b.get_global_rect().get_center(), -1879); ok(got.size() == 1 and got[0] == ["explore", "tapseac", "lok"], "%s: walk around by thumb %s" % [wh, got])
		var p := button("開波：籃球"); await tap(p.get_global_rect().get_center()); ok(got.size() == 2 and got[1][0] == "play" and got[1][1].court == "macau", "%s: play by thumb" % wh); ok(map.at == "tapseac" and not map.walking, "a tap on the card moved him"); map.overview(); settle_(); await frames(2)
		if float(wh.x) / wh.y > 1.7: for i: String in Places.ids(): var q := map._screen(map._node_at(i)); ok(q.x > 0 and q.x < map.over.size.x and q.y > 0 and q.y < map.over.size.y, "%s: %s is not on the overview" % [wh, i])
	# the line at the bottom: keys for keys, pad for a pad, a short word for thumbs that goes away
	# CR-122: from every place, near and far, on every screen and in both languages: a name is whole on the picture and under no button, title, help or card; whose ring one sees has a name
	var shown := 0; var moved := 0; var none := 0
	for l: String in Tx.LANGS:
		Tx.set_lang(l)
		for wh: Vector2i in [Vector2i(1558, 720), Vector2i(1280, 720), Vector2i(1280, 960)]:
			root.size = wh; await make(rich()); settle_(); map.device = "touch"
			for id: String in Places.ids() + ["all"]:
				if id == "all": map.overview()
				else: map.at = id; map.look = id; map.pos = map._node_at(id); map._card()
				map.hint_t = 0.0; map.walked = false; settle_(); map.hint_t = 0.0; var busy := map.taken(); ok(busy.size() >= (4 if id == "all" else 5), "%s: only %d things lie over the map" % [id, busy.size()]); var f := 17 if id == "all" else 21; var full := Rect2(Vector2.ZERO, map.over.size)
				for q: String in Places.ids():
					var r := map.plate(q, f, busy); var c := map._screen(map._node_at(q))
					if r.size.x <= 0.0:
						none += int(full.grow(-60.0).has_point(c) and not busy.any(func(b: Rect2) -> bool: return b.grow(60.0).has_point(c))); continue
					shown += 1; moved += int(r.position.distance_to(map.plate_home(q, f).position) > 1.0)
					ok(full.encloses(r) and not busy.any(func(b: Rect2) -> bool: return b.intersects(r)), "%s %s, looking at %s: the name of %s is cut or covered: %s" % [l, wh, id, q, r]); ok(absf(r.get_center().x - c.x) < r.size.x * 0.5 + 21.0 and absf(r.get_center().y - c.y) <= absf(map.plate_home(q, f).get_center().y - c.y) + 1.0, "%s %s: the name of %s is far from its ring" % [l, wh, q])
	Tx.set_lang("zh"); ok(none == 0, "%d rings in plain sight have no name" % none); ok(moved > 10 and shown > moved * 2, "of %d names %d step aside" % [shown, moved]); print("names: %d shown, %d step aside" % [shown, moved])
	await make(rich()); map.device = ""; ok(map.hint_now() == "", "a hint before anything was touched"); await key(KEY_M); ok(map.hint_now() == Wx.s("map.keys"), "keys are not explained: " + map.hint_now()); await pad(JOY_BUTTON_Y); ok(map.hint_now() == Wx.s("map.pad"), "the pad is not explained"); await tap(Vector2(700, 60)); ok(map.hint_now() == Wx.s("map.touch"), "thumbs: " + map.hint_now()); map.hint_t = WorldMap.HINT; ok(map.hint_now() == "", "the hint for thumbs stays")
	map.hint_t = 0.0; settle_(); map.go("guia"); ok(map.hint_now() == "", "he walks already and is still told how")
	# what cannot be played yet says so, has no button and a paler marker; where he is king the next rival and the gain are told
	d0 = rich(); d0.kings = ["guia/basketball"]; await make(d0); settle_(); for id: String in Places.ids():
		map.at = id; map.look = id; map._card(); var n := map.card.get_children().filter(func(c: Node) -> bool: return c is SlantButton and not c.is_queued_for_deletion()).size(); var live := not Places.ready(id).is_empty(); ok((n > 0) == (live or Places.has_street(id)), "%s: %d buttons, playable %s" % [id, n, live]); ok(live == (map.tint(id) in [Kit.ORANGE, Kit.GOLD]), id + ": the marker does not tell whether he can play")
	ok(Wx.s("card.soon", ["籃球"]).contains("即將開放"), "coming soon"); map.at = "guia"; map.look = "guia"; map._card(); var kb := button("開波：籃球"); ok(kb != null and "挑戰者" in kb.sub and "名聲" in kb.sub, "the king is told: " + (kb.sub if kb else "nothing")); ok(Journey.cfg(d0, "guia", "basketball").level == Places.rivals("guia", "basketball").level, "a king meets better teams")
	d0.rep.guia = 100; map._card(); kb = button("開波：籃球"); ok("王座" in kb.sub and not "+0" in kb.sub, "with full reputation: " + kb.sub)
	# far away: through open places only
	var d := rich(0); await make(d); settle_(); ok(map.find("tapseac", "guia").is_empty() and map.find("tapseac", "hacsa").is_empty(), "no way into a closed place"); d.rep.tapseac = 60; ok(map.find("guia", "sankio") == ["tapseac", "sankio"], "the way leads through open places"); d = rich(); await make(d); ok(map.find("tapseac", "hacsa").size() >= 4, "to the last place")
	# news are shown once
	d = Journey.fresh("lok"); d.rep.tapseac = 25; d.news = ["guia", "sankio"]; await make(d); ok(not map.shown_open("guia"), "news wait for their moment"); settle_(); ok(map.shown_open("guia") and map.shown_open("sankio") and d.news.is_empty(), "news were shown and forgotten")
	# words
	for l: String in Tx.LANGS:
		Tx.set_lang(l)
		for k: String in Wx.TABLE: ok(Wx.TABLE[k].size() == Tx.LANGS.size(), k + " is not there in every language")
		for wh: Vector2i in [Vector2i(844, 390), Vector2i(1024, 768)]:
			root.size = wh; var d2 := rich(); d2.kings = ["guia/basketball"]; d2.won = {"tapseac/basketball": 2}; await make(d2, "mika"); settle_()
			for id: String in Places.ids():
				map.at = id; map.look = id; map.pos = map._node_at(id); map.focus = map.pos; map._card(); spy = []; Kit.spy = spy; map._aim(0.01); map.card.queue_redraw(); map.over.queue_redraw(); await frames(2); Kit.spy = null; var full := Rect2(Vector2.ZERO, map.over.size)
				for t: Dictionary in spy:
					if t.c == map.card: ok(map._box().grow(-8).encloses(t.r), "%s %s %s: '%s' leaves the card" % [l, wh, id, t.s])
					if t.max > 0.0: ok(t.r.size.x <= t.max + 0.5, "%s %s: '%s' is too long" % [l, id, t.s])
					ok(t.size >= Kit.SMALL and (t.c != map.card or full.encloses(t.r)), "%s: '%s' is off the screen or too small" % [l, t.s])
				var low := map.about.position.y + map.about.get_combined_minimum_size().y; for c in map.card.get_children(): if c is SlantButton: ok(c.position.y > low + 60.0, "%s %s %s: buttons cover the text" % [l, wh, id]); for t: Dictionary in spy: if t.c == map.card: ok(not c.get_rect().grow(-3).intersects(t.r), "%s %s %s: button over '%s'" % [l, wh, id, t.s])
	ok(Wx.missing.is_empty(), "no text for %s" % [Wx.missing.keys()]); Tx.set_lang("zh"); print("world_map: %d checks, %d failed" % [good + bad, bad]); quit(1 if bad else 0)
