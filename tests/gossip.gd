extends SceneTree
## CR-200: the neighbours have heard how his last match went. They say it over their heads as he walks by, once each.
##   godot --headless --path game -s ../tests/gossip.gd [-- book | phone | tab]
##   G1 what is kept, and when it is news     G2 the save: kept, carried in the code, rubbish thrown out     G3 both sports write it down
##   G4 at every place every neighbour says it as he comes by, in both languages: in the picture, over his own head and nobody's face, long enough to be read, and gone afterwards; not twice; never together with somebody who calls him over; a story comes first; who is spoken to says the same on the sheet
const DT := 1.0 / 60.0
var bad := 0; var n := 0; var e: Explore; var place := ""
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
func _go() -> void:
	SaveGame.path = "user://test_gossip.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var a := Array(OS.get_cmdline_user_args())
	if a.is_empty() or "book" in a: _book(); _lines(); await _played()
	if a.is_empty() or "phone" in a: await _walk(Vector2i(1558, 720), 54.0)
	if a.is_empty() or "tab" in a: await _walk(Vector2i(1280, 960), -1.0)
	print("gossip: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _book() -> void:
	var b := {}; ok(not Gossip.has(b, "lok", "kid"), "G1 nothing yet"); Gossip.note(b, "lok", ["bao", "mika"], true); ok(Gossip.has(b, "lok", "kid") and Gossip.words(b, "lok", "kid") == ["news.kid.g", "bao"], "G1 a win is news"); ok(not Gossip.has(b, "mika", "kid"), "G1 it is about him, not about another one"); ok(not Gossip.has(b, "lok", "cat"), "G1 the cat does not speak")
	Gossip.told(b, "lok", "kid"); ok(not Gossip.has(b, "lok", "kid") and Gossip.has(b, "lok", "keeper"), "G1 once from each"); Gossip.note(b, "lok", ["bao"], true); ok(not Gossip.has(b, "lok", "kid"), "G1 the same again is no news"); Gossip.note(b, "lok", ["bao"], false); ok(Gossip.has(b, "lok", "kid") and Gossip.words(b, "lok", "kid")[0] == "news.kid.s", "G1 a defeat is")
	Gossip.told(b, "lok", "kid"); Gossip.note(b, "lok", ["chiu"], false); ok(Gossip.has(b, "lok", "kid"), "G1 so is another one"); var was := str(b); Gossip.note(b, "lok", [], true); Gossip.note(b, "lok", ["nobody"], true); ok(str(b) == was, "G1 a match against nobody changes nothing", str(b))
	SaveGame.data.gossip = b.duplicate(true); var got := SaveGame.decode(SaveGame.encode(SaveGame.data)); ok(got.ok and var_to_str(got.data.gossip) == var_to_str(b), "G2 carried in the code", str(got.get("data", {}).get("gossip"))); SaveGame.data.gossip = {}
	var good := {"who": "bao", "won": true, "told": {"kid": "bao1"}}; var r := Gossip.mend({"lok": good, "ghost": good, "mika": {"who": "x", "won": true}, "chiu": {"who": "bao", "won": 3}, "rocco": {"who": "bao", "won": false, "told": {"kid": 5, 7: "a", "mei": "bao0"}}, 4: 1}, Roster.LIST.map(func(c: Dictionary) -> String: return c.id))
	ok(r.keys() == ["lok", "rocco"] and r.lok.hash() == good.hash() and r.rocco.told.hash() == {"mei": "bao0"}.hash(), "G2 rubbish is thrown out", str(r)); ok(Gossip.mend("x", []).is_empty() and Gossip.mend(null, []).is_empty(), "G2 no dictionary at all")
	for k: String in folk(): for q: String in ["g", "s"]: ok(Wx.TABLE.has("news.%s.%s" % [k, q]) and "{0}" in Wx.TABLE["news.%s.%s" % [k, q]][0] and "{0}" in Wx.TABLE["news.%s.%s" % [k, q]][1], "G1 %s has words, and they name him" % k)
## Every line about every one of them fits into the bubble without getting smaller.
func _lines() -> void:
	for lang: String in Tx.LANGS:
		Tx.set_lang(lang)
		for k: String in folk(): for q: String in ["g", "s"]: for c: Dictionary in Roster.LIST: var say := Wx.s("news.%s.%s" % [k, q], [Roster.title(c.id)]); var b := Quip.of(say, 430.0, 22); ok(b.fs == 22, "G4 %s fits: %s" % [lang, say], str(b.fs)); b.free()
	Tx.set_lang("zh")
## Everybody with a name, wherever he lives.
func folk() -> Array:
	var L := []
	for k: String in Wx.TABLE: if k.begins_with("by.") and Wx.TABLE.has("say.%s.0" % k.substr(3)) and k != "by.cat": L.append(k.substr(3))
	return L
func _played() -> void:
	var main := Main.new(); root.add_child(main); await frames(6); var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")}); await frames(4); main.run.running = false; var s := main.run.sim; s.phase = MatchSim.Phase.OVER; s.winner = 0; Records.finish(main.cfg, s); ok(SaveGame.data.gossip.keys() == [L[0]] and SaveGame.data.gossip[L[0]].who == L[3] and SaveGame.data.gossip[L[0]].won, "G3 basketball", str(SaveGame.data.gossip))
	main.to_menu(); await frames(); main.start_match({"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3}); await frames(4); main.fb.run.running = false; var f := main.fb.run.sim; f.winner = 1; f.score = [1, 2]; main.fb.result(); ok(not SaveGame.data.gossip[L[0]].won, "G3 football", str(SaveGame.data.gossip)); main.to_menu(); await frames(); main.queue_free(); await frames()
func make(d: Dictionary) -> void:
	if e: e.queue_free(); await frames(2)
	e = Explore.new(); root.add_child(e); e.setup("lok", place, "", d); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"; e.clock = Explore.ARRIVE + 1.0; e.calls = 1; e.d.won["tapseac/basketball"] = 1          # nobody has to call him over any more
func go(t: float) -> void: for i in roundi(t * 60.0): e.tick(); e.view._process(DT); e._process(DT)
## Somewhere in front of him, free to stand, from where he is in the picture: 4 to 6 m away.
func before(k: String) -> bool:
	var at: Vector2 = e.scene.locals[k].p
	for r: float in [4.5, 5.5, 3.6, 6.4]: for i in 16:
		var q := at + Vector2.from_angle(TAU * i / 16.0) * r; if not e._inside(q) or not e.street.free_at(q, Explore.BODY): continue
		SaveGame.data.gossip = {}; e._stand(q, Court.yaw(at - q), Court.yaw(at - q)); go(0.05); var h := Vector3(at.x, e.scene.locals[k].eye, at.y)
		if not e.view.cam.is_position_behind(h) and Kit.safe(e.over).grow_individual(-160.0, -190.0, -160.0, -160.0).has_point(e.view.cam.unproject_position(h)) and e.street.sight(e.view.cam.position, h, 0.02) > 0.99 and not e.street.hides(e.view.cam.position, h) and Folk.sees(e.scene.locals[k], q) and e.scene.locals.keys().all(func(o: String) -> bool: return o == k or (e.scene.locals[o].p as Vector2).distance_to(q) > Explore.HEAR): return true
	return false
func _walk(shape: Vector2i, side: float) -> void:
	root.size = shape; Kit.side = side; var spoken := {}; var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var i := 0; var called := 0
	for p: String in Places.ids():
		if not Places.has_street(p): continue
		place = p; var d := Journey.fresh("lok"); for s in Journey.stories(): d.seen.append(s.id)
		await make(d)
		for k: String in e.scene.locals:
			if k == "cat": continue
			for lang: String in Tx.LANGS:
				Tx.set_lang(lang); i += 1; var won := i % 4 < 2; var them: String = L[1 + i % 5]; var here := "%s %s %s %s" % [shape, p, k, lang]; if not before(k): ok(false, here + ": there is nowhere to hear him from"); break
				Gossip.note(SaveGame.data.gossip, "lok", [them], won); go(0.4); ok(not e.hail.is_empty() and e.hail.k == k, here + ": he says it", str(e.hail)); if e.hail.is_empty(): continue
				await process_frame; var q: Quip = e.hail.q; var b := Rect2(q.position, q.size); var say := "".join(q.ls).replace(" ", ""); spoken[k] = 1; ok(Roster.title(them).replace(" ", "") in say and not "{" in say, here + ": whom", say); ok(Kit.safe(e.over).grow(1.0).encloses(b) and q.fs >= 20, here + ": in the picture and not too small", "%s %d" % [b, q.fs])
				var l: Dictionary = e.scene.locals[k]; var eyes := e.view.cam.unproject_position(Vector3(l.p.x, l.eye, l.p.y)); ok(not b.has_point(eyes) and b.end.y < eyes.y and absf(eyes.x - b.get_center().x) < b.size.x * 0.6 + 30.0, here + ": over his own head", "%s, %s" % [b, eyes]); var mine := e.view.cam.unproject_position(e.view.chars[0].position + Vector3(0, 1.55, 0)); ok(not b.has_point(mine), here + ": not over the face of the player", "%s, %s" % [b, mine])
				var long: float = e.hail.long; ok(long >= 2.6 and long * (22.0 if lang == "en" else 9.0) >= say.length(), here + ": time to read it", "%.1f s for %d" % [long, say.length()]); go(long + 0.5); ok(e.hail.is_empty(), here + ": and it is gone"); go(0.5); ok(e.hail.is_empty(), here + ": he does not say it twice", str(e.hail))
				# spoken to while he says it, and without having said it
				Gossip.note(SaveGame.data.gossip, "lok", [them], not won); go(0.3); ok(not e.hail.is_empty(), here + ": the next match is news again"); e.talk(k); ok(Roster.title(them) in e.words, here + ": the same on the sheet", e.words); go(0.1); ok(e.hail.is_empty(), here + ": the bubble makes room for the sheet"); e.close_sheet(); go(0.3); ok(e.hail.is_empty(), here + ": and that was it"); e.talk(k); ok(not Roster.title(them) in e.words and e.words != "", here + ": then the words of every day", e.words); e.close_sheet()
		# somebody who calls him over waits until the neighbour has finished: never two bubbles
		for k: String in e.scene.locals:
			if k == "cat" or e.gangs.is_empty() or not before(k): continue
			e.calls = 0; e.call_t = 0.0; e.caller = {}; e.d.won = {}; e.d.lost = {}; Gossip.note(SaveGame.data.gossip, "lok", ["bao"], true); var first := 0; var both := 0
			for j in 480: go(DT); first += int(not e.hail.is_empty()); both += int(not e.hail.is_empty() and not e.caller.is_empty()); called += int(not e.caller.is_empty())
			ok(first > 60 and both == 0, "%s %s %s: one bubble at a time" % [shape, p, k], "%d, %d" % [first, both]); break
		# with a story to tell he keeps to that
		await make(Journey.fresh("lok")); var due := e.scene.locals.keys().filter(func(k: String) -> bool: return k != "cat" and not Journey.story(e.d, p, k).is_empty())
		if due.size() and before(due[0]): Gossip.note(SaveGame.data.gossip, "lok", ["bao"], true); go(0.5); ok(e.hail.is_empty() or e.hail.k != due[0], "%s %s: a story comes first" % [p, due[0]])
	ok(called > 60, "%s: and somebody calls him over afterwards" % shape, str(called))
	ok(spoken.size() == folk().size(), "%s: everybody with a name has spoken" % shape, "%d of %d" % [spoken.size(), folk().size()]); Tx.set_lang("zh")
