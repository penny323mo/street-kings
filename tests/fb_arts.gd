extends SceneTree
## The skills of street football as one sees and chooses them (CR-142, S5 to S9): the page, the book, the golden buttons, the words. What they do on the pitch: tests/fb_skills.gd.
var done := 0
var fails := 0
func ok(good: bool, what: String, more := "") -> void:
	done += 1; if good: return
	fails += 1; print("FAIL ", what, "  ", more)
func frames(k := 3) -> void: for i in k: await process_frame
func _init() -> void: _run.call_deferred()
func fresh(at: String) -> void:
	SaveGame.path = at
	for x: String in SaveGame.COPIES + [".tmp"]: if FileAccess.file_exists(at + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(at + x))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
func grow(id: String, n: int) -> void: FbCareer.d().chars[id] = {"points": 0, "earned": n, "up": {}}
func _run() -> void:
	_tables(); _book(); await _pages(); await _match()
	print("fb_arts: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
func _tables() -> void:
	var seen := {}
	for id: String in FbArts.OF:
		ok(FbArts.OF[id].size() == 5, "S5 five for " + id); for a: String in FbArts.OF[id]: seen[a] = true; ok(FbArts.ALL.has(a), "S5 known: " + a)
	ok(seen.size() == FbArts.ALL.size(), "S5 every skill belongs to somebody", str(FbArts.ALL.keys().filter(func(a: String) -> bool: return not seen.has(a))))
	for a: String in FbArts.ALL:
		ok(not Arts.ALL.has(a), "S7 a name of its own: " + a); ok(FbArts.ALL[a] in ["shoot", "pass", "skill"], "S5 on one of the three buttons: " + a)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang); for k: String in ["art.", "art_w.", "art_d.", "art_x."]: var t := Tx.s(k + a); ok(t != "" and t != k + a, "S6 it is written down: %s%s %s" % [k, a, lang])
	Tx.set_lang("zh")
func _book() -> void:
	fresh("user://test_fb_arts.json"); var first: Array = FbArts.OF.lok.slice(0, 3); var four: String = FbArts.OF.lok[3]; var five: String = FbArts.OF.lok[4]; var bb := SkillBook.on("lok")
	ok(SkillBook.on("lok", true) == first and SkillBook.give("lok", false, true).keys() == first, "S7 the first three from the first match"); ok(SkillBook.need("lok", four) == 4 and SkillBook.need("lok", five) == 10, "S7 the others come with matches")
	Career.put("lok", {"points": 0, "earned": 30, "up": {}}); ok(SkillBook.need("lok", four) == 4, "S7 growing in basketball opens nothing here"); grow("lok", 4); ok(SkillBook.need("lok", four) == 0 and not SkillBook.turn("lok", four), "S7 three are the most")
	ok(SkillBook.turn("lok", first[0]) and SkillBook.turn("lok", four) and SkillBook.on("lok", true) == [first[1], first[2], four], "S7 one off, another on", str(SkillBook.on("lok", true))); ok(SkillBook.on("lok") == bb and SaveGame.data.arts == {}, "S7 those of basketball are not touched")
	ok(SkillBook.note("lok", {four: 14}, 4, true) == [] and SkillBook.note("lok", {four: 1}, 4, true).size() == 1 and SkillBook.give("lok", false, true)[four] == 1, "S7 fifteen times: a second star"); ok(SkillBook.note("lok", {}, 3, true).size() == 1, "S7 a new one is told")
	SkillBook.note("lok", {"cannon": 9, "needle": 9}, 4, true); ok(SkillBook.times("lok", "cannon") == 0 and SkillBook.times("lok", "needle") == 0, "S7 only his own are counted")
	var was: Dictionary = SaveGame.data.fb.arts.duplicate(true); SaveGame.store(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.load_all(); ok(FbCareer.d().get("arts") == was, "S7 the file", str(FbCareer.d().get("arts"), was))
	var code := SaveGame.to_code(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); ok(SaveGame.from_code(code) == "" and FbCareer.d().arts == was, "S7 a code")
	var junk := SkillBook.mend({"lok": {"on": ["spin", "spin", "x", 4, "needle", "burst", "chain", "givego"], "n": {"spin": 3.0, "needle": 4}}, "mika": 4}, ["lok", "mika"], true); ok(junk == {"lok": {"on": ["spin", "burst", "chain"], "n": {"spin": 3}}}, "S7 junk", str(junk))
	var old := SaveGame.data.duplicate(true); old.fb.erase("arts"); ok(FbCareer.mend(old.fb, ["lok"]).arts == {}, "S7 an older save"); SaveGame.data.fb.erase("arts"); ok(SkillBook.on("lok", true) == first, "S7 and one that was never mended")
	ok(SkillBook.pool(MyPlayer.ID, true) == FbArts.OF[MyPlayer.look()], "S7 one's own character has those of the body he chose")
func cards(main: Main) -> Array: return main.screens.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is ArtCard)
var main: Main
func _pages() -> void:
	fresh("user://test_fb_arts_page.json"); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); await frames(); var S := main.screens; var pool: Array = FbArts.OF.lok
	S.go("fb_hub"); await frames(); var l: Array = S.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is ModeButton and x.arts.size() > 0); ok(l.size() == 1 and l[0].arts == pool.slice(0, 3), "S7 the first page shows what he takes along")
	l[0].pressed.emit(); await frames(); ok(S.current == "arts" and cards(main).map(func(c: ArtCard) -> String: return c.art) == pool and cards(main).filter(func(c: ArtCard) -> bool: return c.on).size() == 3, "S7 five cards of football, three taken"); ok(S.char_view.football, "S7 he wears his football clothes")
	var c := cards(main); c[3].pressed.emit(); await frames(); ok(S.toast_l.s == Tx.s("arts.need", [4]), "S7 not his yet, and it is said"); grow("lok", 30); c[3].pressed.emit(); await frames(); ok(S.toast_l.s == Tx.s("arts.full"), "S7 a fourth is refused, and it is said")
	c[1].pressed.emit(); c[3].pressed.emit(); await frames(); ok(SkillBook.on("lok", true) == [pool[0], pool[2], pool[3]] and c[3].on and not c[1].on, "S7 one off, another on"); S.back(); await frames(); ok(S.current == "fb_hub", "S7 back to the first page of football")
	S.who = "lok"; S.go("fb_chars"); await frames(); var b: Array = S.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is SlantButton and x.label == Tx.s("arts.title")); ok(b.size() == 1, "S7 one button on his page leads there"); b[0].pressed.emit(); await frames(); ok(S.current == "arts" and cards(main)[0].art == pool[0], "S7 to those of football"); S.back(); await frames(); ok(S.current == "fb_chars", "S7 and back to his page")
	S.go("fb_hub"); await frames(); SaveGame.data.last.sport = "basketball"; S.go("menu"); await frames(); S.who = "lok"; S.go("chars"); await frames(); b = S.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is SlantButton and x.label == Tx.s("arts.title")); b[0].pressed.emit(); await frames(); ok(cards(main)[0].art == Arts.OF.lok[0], "S7 in basketball it still shows those of basketball")
func _match() -> void:
	SaveGame.data.last.sport = "football"; SaveGame.data.fb.arts = {}
	var cfg := {"sport": "football", "kind": "football", "home": ["lok", "rocco", "chiu"], "away": ["mika", "imani", "bao"], "level": 0, "mate_level": 1, "pitch": "tapseac", "seed": 7, "time": 180.0}
	main.start_match(cfg); await frames(5); var f: FbMatch = main.fb; var m := f.run.sim; var me := m.players[0]
	ok(me.data.arts.keys() == FbArts.OF.lok.slice(0, 3) and m.players[1].data.arts.size() == 3 and not m.players[3].data.has("arts"), "S4 his own three, his mates theirs, the easiest opponents none"); ok(not Roster.by_id("lok").has("arts"), "S1 the list of characters is not touched")
	ok(f.touch.carry.size() == 3 and f.touch.carry.all(func(q: Array) -> bool: return q[1] == 1.0), "S5 all three are ready at the start", str(f.touch.carry))
	while not m.live(): await physics_frame
	var a: String = me.data.arts.keys()[0]; FbArts.use(m, me, a, 3); for i in 4: await physics_frame
	await frames(); ok(f.hud.tags.filter(func(t: Dictionary) -> bool: return t.who == 0 and t.text == Tx.s("art." + a)).size() == 1, "S6 its name over his head, once", str(f.hud.tags)); ok(f.touch.carry[0][1] < 0.1 and f.touch.carry[1][1] == 1.0, "S5 what rests is seen", str(f.touch.carry)); ok(f.tips.knows("art"), "S8 who has used one is not told about it any more")
	ok(f.view.ults.shine.has(0) or f.view.ults.lit.get(0, "") == "art", "S6 his edge shines", str(f.view.ults.lit)); f.hud._on({"type": "GOAL", "team": 0, "id": 0, "assist": 1, "art": "cannon"}); ok(f.hud.pops[-1].text == Tx.s("pop.art", [Tx.s("art.cannon")]) and f.hud.tags.is_empty(), "S6 a goal by a skill says which one", str(f.hud.pops))
	var word := func() -> Array: return f.hud.tags.filter(func(t: Dictionary) -> bool: return t.who == 0).map(func(t: Dictionary) -> String: return t.text)
	f.hud.tags.clear(); f.hud._on({"type": "ART", "id": 0, "art": "hook"}); f.hud._on({"type": "STEAL", "id": 0, "from": 3}); ok(word.call() == [Tx.s("pop.art", [Tx.s("art.hook")])], "S6 it worked: his word stays and gets its mark", str(word.call())); f.hud._on({"type": "FOUL", "id": 0}); ok(word.call() == [FbText.s("foul")], "S6 but a foul is said at once", str(word.call()))
	f.hud.tags.clear(); f.hud._on({"type": "BLOCK", "id": 0, "art": "shutter"}); ok(word.call() == [Tx.s("pop.art", [Tx.s("art.shutter")])], "S6 a block by a skill says which one"); f.hud._on({"type": "BLOCK", "id": 1}); ok(f.hud.tags[-1].text == FbText.s("block"), "S6 any other block is a block"); f.hud.tags.clear()
	f.hud._on({"type": "GOAL", "team": 1, "id": 0, "own": true, "art": "cannon"}); ok(f.hud.pops[-1].text == FbText.s("goal.own"), "S6 but not an own goal"); f.hud.pops.clear()
	for lang: String in Tx.LANGS:
		Tx.set_lang(lang); for q: String in FbArts.SHOTS + ["nutmeg"]:
			var size := func(z: int) -> float: return ClipPlate.loud_size(Tx.s("pop.art", [Tx.s("art." + q)]), FbText.s("assist", ["橘 美嘉", "橘 美嘉"]), z, 24, true).x
			var wide: float = size.call(64); ok(wide < f.hud.size.x - 300.0 and size.call(86) < f.hud.size.x, "S6 the plate of a goal fits: %s %s" % [q, lang], "%.0f of %.0f" % [wide, f.hud.size.x])
	Tx.set_lang("zh")
	# the button: gold with its name while the moment lasts, then again what it was
	f.set_process(false); f.run.set_physics_process(false); f.input.set_process(false); f.input.set_physics_process(false); f.touch.visible = true; f.touch.mode = "ball"
	for k: String in ["shoot", "pass", "skill"]:
		var x: String = FbArts.ALL.keys().filter(func(q: String) -> bool: return FbArts.ALL[q] == k)[0]; f.touch.arts = {k: x}; f.touch._process(0.2); Kit.spy = []; f.touch.queue_redraw(); await frames(2); var drawn := str(Kit.spy); ok(Tx.s("art." + x) in drawn and not FbText.s("b." + k) in drawn, "S5 %s says what it does now" % k, drawn.left(300))
		f.touch.arts = {}; f.touch._process(0.3); Kit.spy = []; f.touch.queue_redraw(); await frames(2); drawn = str(Kit.spy); ok(FbText.s("b." + k) in drawn and not Tx.s("art." + x) in drawn, "S5 %s is what it was" % k, "%s %s" % [f.touch.look.gold(k), drawn.left(260)])
	f.touch.mode = "def"; f.touch.arts = {"shoot": "hook"}; f.touch._process(0.2); f.touch.mode = "ball"; f.touch.arts = {}; f.touch._process(0.001); ok(f.touch.look.gold("shoot")[1] == 0.0, "S5 he has won the ball: the button is a shot at once, no longer the skill of before")
	# keys and a pad: a row in the corner
	f.touch.visible = false; f.hud.carry = [["cannon", 1.0], ["anchor", 0.4], ["spin", 1.0]]; f.hud.arts = {"shoot": "cannon"}
	for dev: String in ["keys", "pad"]: f.hud.device = dev; Kit.spy = []; f.hud.queue_redraw(); await frames(2); var drawn := str(Kit.spy); ok(Tx.s("art.cannon") in drawn and not Tx.s("art.spin") in drawn and (dev != "pad" or "X" in drawn), "S5 " + dev, drawn.left(300))
	Kit.spy = null; f.set_process(true)
	# after the match it is counted
	var r := f.result(); ok(SkillBook.times("lok", a) == 1 and r.lines is Array, "S7 counted after the match", str(FbCareer.d().arts)); main.leave(); await frames()
	cfg.level = 2; main.start_match(cfg); await frames(5); ok(main.fb.run.sim.players[3].data.arts == FbArts.plain(Roster.by_id("mika")), "S4 the others have theirs, without stars"); main.leave(); await frames()
	main.start_match(FbDrill.cfg(FbDrill.LIST[0].id, "lok", "tapseac")); await frames(5); ok(not main.fb.run.sim.players[0].data.has("arts") and main.fb.touch.carry.is_empty(), "S4 an exercise is about something else"); main.leave(); await frames(); main.queue_free(); await frames()
