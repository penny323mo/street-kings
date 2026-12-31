extends SceneTree
## CR-098: the settings page; CR-103: choosing a match; CR-108: team-mates by their faces. A finger chooses what it presses, a key the next one, and what is chosen is in the save and on the page. godot --headless --path game -s ../tests/settings.gd
var done := 0
var fails := 0
var main: Main
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n := 2) -> void: for i in n: await process_frame
func row(name_: String) -> SetRow:
	for l in main.screens.box.get_children():
		if l is Label and l.text == name_:
			for b in main.screens.box.get_children(): if b is SetRow and absf(b.position.y + 10 - l.position.y) < 2.0 and b.position.x > l.position.x and b.position.x - l.position.x < 200.0: return b
	return null
func six_of(u: Dictionary) -> int:          # how many different people
	var d := {}
	for q: String in u.home + u.away: d[q] = 1
	return d.size()
func tap(b: SlantButton, x: float) -> void:          # a finger on the screen, x of its width from the left
	var p := b.get_global_transform_with_canvas() * Vector2(b.size.x * x, b.size.y * 0.5)
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = p; e.global_position = p; root.push_input(e); await process_frame
func _go() -> void:
	SaveGame.path = "user://settings_test.json"; for q in DirAccess.get_files_at("user://"): if q.begins_with("settings_test"): DirAccess.remove_absolute("user://" + q)          # what an earlier run has left would be read again
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; root.size = Vector2i(1558, 720); main = Main.new(); root.add_child(main); await frames(4)
	var S := func(k: String) -> Variant: return SaveGame.data.settings[k]
	main.screens.go("settings"); await frames(4); var m := row(Tx.s("set.music")); ok(m != null and m.kind == SetRow.Kind.STEPS, "the music is a bar")
	var b := m.bar(); await tap(m, (b.position.x + b.size.x * 0.3) / m.size.x); ok(is_equal_approx(S.call("music"), 0.4) and m.label == "40%", "the second bar is 40 %", "%s %s" % [S.call("music"), m.label])
	await tap(m, 0.05); ok(is_equal_approx(S.call("music"), 0.2), "- is one less"); await tap(m, 0.05); await tap(m, 0.05); ok(S.call("music") == 0.0 and m.label == Tx.s("off"), "down to nothing and not round to the top", str(S.call("music"))); await tap(m, 0.96); ok(is_equal_approx(S.call("music"), 0.2), "+ is one more")
	m.pressed.emit(); ok(is_equal_approx(S.call("music"), 0.4), "a key goes to the next one")
	var a := row(Tx.s("set.touch_alpha")); await tap(a, 0.9); ok(is_equal_approx(S.call("touch_alpha"), 0.8), "the third of three is chosen at once", str(S.call("touch_alpha"))); await tap(a, 0.9); ok(is_equal_approx(S.call("touch_alpha"), 0.8), "pressed again it stays")
	var f := row(Tx.s("set.flip")); await tap(f, 0.2); ok(S.call("flip") == true, "a switch turns wherever it is pressed"); await tap(f, 0.9); ok(S.call("flip") == false, "and back")
	var d := row(Tx.s("set.offset")); ok(S.call("offset_ms") == 0.0, "a fresh save"); await tap(d, 0.96); ok(S.call("offset_ms") == 25.0, "the delay", str(S.call("offset_ms")))
	var views: Array = main.screens.box.get_children().filter(func(q: Node) -> bool: return q is TouchView and q.visible); ok(views.size() == 1 and views[0].size.x > 220.0, "on a telephone the buttons are shown as they are set")
	var q := row(Tx.s("set.quality")); await tap(q, 0.9); await frames(4); ok(S.call("quality") == 2 and not S.call("auto_quality") and row(Tx.s("set.auto_quality")).label == Tx.s("off"), "a level of one's own turns the automatic one off, and the page shows it")
	await tap(row(Tx.s("set.lang")), 0.8); await frames(4); ok(Tx.en() and row("Music") != null, "the language is there at once"); Tx.set_lang("zh"); SaveGame.data.settings.lang = "zh"
	main.screens.go("rules"); await frames(4); var L: Dictionary = SaveGame.data.last; var rows: Array = main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SetRow); ok(rows.size() == 5, "every street rule shows its choices (CR-101)", str(rows.size()))
	await tap(rows[0], 0.95); ok(int(L.shot) == 0, "no shot clock, with one press", str(L.shot)); await tap(rows[1], 0.8); ok(L.keep == true, "make it, take it"); await tap(rows[4], 0.42); ok(L.house == "long", "the long day", str(L.house))
	main.screens.who = "lok"; main.screens.go("wear"); await frames(4); rows = main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SetRow); await tap(rows[1], 0.6); await frames(2); ok(rows.size() == 3 and Wear.SLOTS.arm[Wear.of("lok").arm] == "sleeve", "one arm sleeve, with one press", str(Wear.of("lok")))
	await tap(rows[1], 0.05); await frames(2); ok(Wear.of("lok").arm == 0, "and off again")
	# choosing a match (CR-103)
	var opt := func(first_: String) -> SetRow: var l_ := main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SetRow and n.opts[0] == first_); return l_[0] if l_ else null
	main.screens.go("setup"); await frames(4); var lv: SetRow = opt.call(Tx.s("level.0")); ok(lv != null, "a telephone shows all the levels at once"); await tap(lv, 0.95); ok(int(SaveGame.data.settings.level) == Screens.LEVELS - 1, "the last one with one press", str(SaveGame.data.settings.level))
	await tap(opt.call(Tx.s("setup.target_n", [RuleSet.TARGETS[0]])), 0.05); ok(int(L.target) == RuleSet.TARGETS[0] and main.screens.current == "setup", "and the score", str(L.target))
	# team-mates by their faces (CR-108)
	var mr := func() -> MateRow: var l_ := main.screens.box.get_children().filter(func(n: Node) -> bool: return n is MateRow and not n.is_queued_for_deletion()); return l_[0] if l_ else null
	# eleven are too many for a thumb in one row: the places in the team are shown, and a press opens a page with all of them (CR-226)
	L.me = "lok"; L.mode = 3; L.mates = []; main.screens.go("setup"); await frames(4); var t_: MateRow = mr.call(); ok(t_ != null and t_.ids.size() == Roster.LIST.size() - 1 and not "lok" in t_.ids and t_.label == Tx.s("setup.auto"), "all the others can play along, nobody chosen: automatic")
	await tap(t_, 0.5); ok(main.screens.current == "mates", "a press opens the page", main.screens.current); var on_page := func() -> Array: return main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SlantButton and n.face != "" and not n.is_queued_for_deletion())
	var all_: Array = on_page.call().map(func(b: SlantButton) -> String: return b.face); ok(all_.size() == Roster.LIST.size() - 1 and not "lok" in all_, "everybody but himself is there", str(all_))
	for i in [0, 3, 4]: var id_: String = all_[i]; on_page.call().filter(func(b: SlantButton) -> bool: return b.face == id_)[0].pressed.emit(); await frames(3)
	ok(L.mates == [all_[3], all_[4]], "three presses for two places: who was taken first goes", str(L.mates)); var u := main.screens.lineup(); ok(u.home == ["lok"] + L.mates and u.away.size() == 3, "they play", str(u))
	on_page.call().filter(func(b: SlantButton) -> bool: return b.face == all_[3])[0].pressed.emit(); await frames(3); ok(L.mates == [all_[4]], "pressed again he is let go"); var fair := true
	for i in 30: u = main.screens.lineup(); fair = fair and u.home.size() == 3 and u.home[1] == all_[4] and u.away.size() == 3 and six_of(u) == 6
	ok(fair, "one is chosen, the other place is filled, nobody plays twice", str(u))
	SaveGame.data.mine = {"made": true, "body": "bao", "style": 1, "traits": ["glue", "eyes", "lock", "deep"], "kit": 6, "name": 1}; L.me = "me"
	for n_: int in [1, 2, 3]:
		L.mode = n_; main.screens.go("setup"); await frames(4); t_ = mr.call(); ok((t_ == null) == (n_ == 1) and (t_ == null or t_.most == n_ - 1 and not "bao" in t_.ids), "with a player of one's own, %d against %d" % [n_, n_])
		for w: Array in [[], ["mika"], ["mika", "rocco"], ["bao", "mika"]]: L.mates = w; u = main.screens.lineup(); ok(u.home.size() == n_ and u.away.size() == n_ and u.home[0] == "me" and six_of(u) == 2 * n_ and (w.is_empty() or not "bao" in u.home + u.away), "%d against %d with %s" % [n_, n_, w], str(u))
	# and in football, kept apart from basketball
	main.screens.go("fb_setup"); await frames(4); t_ = mr.call(); ok(t_ != null and t_.ids.size() == Roster.LIST.size() - 1 and not "bao" in t_.ids and FbCareer.d().mates == [], "the football page has them too, nobody chosen yet"); L.mates = ["mika"]
	var pal: String = t_.ids[1]; await tap(t_, 0.5); on_page.call().filter(func(b: SlantButton) -> bool: return b.face == pal)[0].pressed.emit(); await frames(3); ok(FbCareer.d().mates == [pal] and L.mates == ["mika"], "football keeps its own choice", "%s %s" % [FbCareer.d().mates, L.mates]); fair = true
	for i in 30: u = main.screens.crew(); fair = fair and u.home.size() == 3 and u.home.slice(0, 2) == ["me", pal] and u.away.size() == 3 and six_of(u) == 6 and not "bao" in u.home + u.away
	ok(fair, "one is chosen, the third is anybody, nobody plays twice", str(u)); var old := FbCareer.d().duplicate(true); old.erase("mates"); ok(FbCareer.mend(old, ["lok"]).mates == [], "an older save has nobody chosen")
	old.mates = ["zzz", 4, "mika", "mika", "bao", "lok"]; ok(FbCareer.mend(old, ["lok"]).mates == ["mika", "bao"], "a damaged choice is repaired", str(FbCareer.mend(old, ["lok"]).mates)); FbCareer.d().mates = []
	SaveGame.data.mine = SaveGame.DEFAULTS.mine.duplicate(true); L.me = "lok"; L.mode = 3; L.mates = []
	main.screens.go("fb_setup"); await frames(4); await tap(opt.call(Tx.s("minutes", [FbScreens.TIMES[0] / 60])), 0.95); ok(int(FbCareer.d().setup.time) == FbScreens.TIMES.size() - 1, "football: the longest match", str(FbCareer.d().setup))
	Kit.spy = []; main.screens.go("fb_setup"); await frames(4); var fb_said := str(Kit.spy); Kit.spy = null; var rd: Dictionary = FbCareer.rated(L.me).fb; ok(FbCareer.GROW.all(func(g: String) -> bool: return FbText.s("grow." + g) in fb_said and str(int(rd[g])) in fb_said), "and what he can do in football")
	SaveGame.data.mine = {}; main.screens.go("mine"); await frames(4); await tap(opt.call(Tx.s("kit.plain")), 0.95); await frames(3); ok(int(SaveGame.data.mine.kit) == MyPlayer.KITS.size() - 1, "his own player: the last jersey", str(SaveGame.data.mine)); await tap(opt.call(Tx.s("meters", ["%.2f" % Roster.LIST[0].height])), 0.95); await frames(3); ok(SaveGame.data.mine.body == Roster.LIST[-1].id, "the biggest body", str(SaveGame.data.mine))
	Tx.set_lang("en"); root.size = Vector2i(1024, 768); await frames(3); main.screens.go("setup"); await frames(4); ok(opt.call(Tx.s("level.0")) == null and opt.call(Tx.s("minutes", [2])) != null, "where not all of them can be read the button goes to the next one, as before"); Tx.set_lang("zh"); root.size = Vector2i(1558, 720); await frames(3)
	var bad := ""
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(3); main.screens.go("settings"); await frames(4); var all: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return (c is SlantButton or c is TouchView) and c.visible); var here: Rect2 = main.screens.area().grow(1.0)
		for i in all.size():
			var r := Rect2(all[i].position, all[i].size); if not here.encloses(r): bad = "%s outside %s" % [sz, r]
			for j in i: if r.grow(-1.0).intersects(Rect2(all[j].position, all[j].size)): bad = "%s %s on %s" % [sz, r, Rect2(all[j].position, all[j].size)]
	ok(bad == "", "nothing lies on anything else, on every screen", bad)
	var text := FileAccess.get_file_as_string("res://ui/screens.gd"); text = text.substr(text.find("func _s_settings")); text = text.left(text.find("func version")); var gone := []
	for k: String in SaveGame.DEFAULTS.settings: if not text.contains("\"%s\"" % k) and not k in ["ball", "level", "binds"]: gone.append(k)          # those three have pages of their own
	ok(gone.is_empty(), "every setting of the save can be set here", str(gone)); ok(main.input.device == "touch" or main.screens.box.get_children().any(func(q: Node) -> bool: return q is SlantButton and q.label == Tx.s("set.keys")), "and the keys have their page")
	main.queue_free(); await frames(3); print("settings: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
