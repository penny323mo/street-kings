extends SceneTree
## CR-064: a court that is not here yet. godot --headless --path game -s ../tests/wait_court.gd   Exit 1 on failure.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void: done += 1; if not c: fails += 1; print("FAIL ", n, " ", info)
func _initialize() -> void:
	SaveGame.path = "user://test_wait.json"
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	_go.call_deferred()
func press(l: String) -> void:
	var l_ := main.screens.box.get_children().filter(func(n: Node) -> bool: return n is SlantButton and n.label == l); ok(l_.size() == 1, "one button " + l)
	if l_: l_[0].pressed.emit()
func said() -> String: return " ".join(main.screens.box.get_children().filter(func(n: Node) -> bool: return n is Label).map(func(n: Label) -> String: return n.text))
func rest(s := 0.5) -> void: await create_timer(s).timeout
func _go() -> void:
	for lang: String in ["zh", "en"]:
		if main: main.free()
		Packs.gone = {}; for c: String in Packs.LATER: Packs.gone[c] = 0.0
		SaveGame.load_all(); SaveGame.data.settings.lang = lang; SaveGame.data.last.court = "harbor"; SaveGame.store()
		main = Main.new(); root.add_child(main); await process_frame; await process_frame
		ok(Stage.now == "macau" and main.demo, "behind the title stands Tap Seac while the court of last time is missing", Stage.now)
		var c := {"kind": "quick", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 2, "mate_level": 2, "rules": RuleSet.make("street"), "court": "coloane"}
		main.screens.go("setup"); main.start_match(c); await rest(0.3); ok(main.screens.current == "wait" and main.demo, "a missing court is waited for", main.screens.current)
		Packs.gone.coloane = 0.42; await rest(); ok("42" in said() and Tx.s("court.coloane") in said(), "which one and how far", said())
		# CR-117: what it looks like, how many MB of how many, something to learn, and nothing over anything else
		ok(not "MB" in said(), "no size is made up when the page does not know it", said()); Packs.big = {"coloane": 7.6e6}; await rest(); ok(Tx.s("wait.mb", ["3.2", "7.6"]) in said(), "how much has come and how much there is", said())
		var kids: Array = main.screens.box.get_children(); var tip: Array = kids.filter(func(n: Node) -> bool: return n is TipLine); var view: Array = kids.filter(func(n: Node) -> bool: return n is PlaceView)
		ok(view.size() == 1 and tip.size() == 1 and BbTips.words(tip[0].tip.id, main.input.device) == tip[0].say, "a picture of the place and one lesson of this sport")
		if view and tip: var go: Array = kids.filter(func(n: Node) -> bool: return n is SlantButton); ok(view[0].position.y >= 0.0 and view[0].position.y + view[0].size.y <= tip[0].position.y and tip[0].position.y + tip[0].size.y <= go[0].position.y and go[0].position.y + go[0].size.y <= main.screens.size.y, "picture, lesson and button stand under each other")
		Packs.big = {}
		main.screens.go("wait", main.screens.ctx); await rest(0.1); ok(main.screens.current == "wait" and main.screens.ctx.from == "setup", "turning the phone keeps it")
		Packs.gone["offline"] = 1.0; await rest(); ok(Tx.s("wait.off") in said(), "no net is said", said()); Packs.gone.erase("offline")
		Packs.gone.coloane = -1.0; await rest(); ok(Tx.s("wait.bad") in said(), "a failure is said", said())
		press(Tx.s("wait.stop")); await rest(0.1); ok(main.screens.current == "setup" and main.demo, "cancel goes back to where it was asked", main.screens.current)
		Packs.gone.coloane = 2.0; await rest(); ok(main.demo and main.screens.current == "setup", "nothing starts after cancel")
		Packs.gone.coloane = 0.9; main.start_match(c); await rest(0.3); Packs.gone.coloane = 2.0; await rest(); ok(not main.demo and main.screens.current == "none" and Stage.now == "coloane" and main.run.sim.players.size() == 6, "it starts by itself", Stage.now)
		main.to_menu(); await process_frame; SaveGame.data.world.me = "lok"; main.open_map("lok"); await rest(0.2); var m := main.map; c.court = "kuniam"; m.play.emit(c); await rest(0.3)
		ok(main.screens.current == "wait" and not m.can_process(), "from the map: it waits and the map behind takes no taps"); ok(not m.ui.visible, "CR-117 the names and the card of the map do not lie over the page"); main.screens.back(); await rest(0.1); ok(m.ui.visible, "and they come back"); ok(main.map == m and m.can_process() and main.screens.current == "none", "cancel goes back to the map")
		m.play.emit(c); await rest(0.2); Packs.gone.kuniam = 2.0; await rest(); ok(Stage.now == "kuniam" and main.map == null and not main.demo, "and from the map it starts by itself", Stage.now)
		# a football pitch, and a street that needs two packs
		main.to_menu(); await process_frame; var f := {"sport": "football", "kind": "football", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 2, "mate_level": 2, "pitch": "taipa", "time": 120, "target": 3}
		main.screens.go("fb_hub"); main.start_match(f); await rest(0.3); ok(main.screens.current == "wait" and main.fb == null and FbStage.title("taipa", lang) in said(), "a missing pitch is waited for", said()); Packs.gone.fb_taipa = 2.0; await rest(); ok(main.fb == null and main.screens.current == "wait", "the pitch is here, the football clothes are not (CR-088)"); Packs.gone.fb_kit = 2.0; await rest(); ok(main.fb != null and main.screens.current == "none", "the football match starts by itself")
		# CR-225: who came later is waited for as well, and shows himself in a menu when he has come
		main.to_menu(); await process_frame; Packs.gone["cast"] = 0.4; var q := c.merged({"home": ["hoi", "mika", "rocco"], "court": "macau"}, true); main.screens.go("setup"); main.start_match(q); await rest(0.3)
		ok(main.screens.current == "wait" and main.screens.ctx.need == ["cast", "macau"] and Roster.title("hoi") in said() and "70" in said(), "somebody who is not here is waited for by name", said()); Packs.gone.cast = -1.0; await rest(); ok(Tx.s("wait.who_bad") in said(), "and it is not the court that could not be had", said())
		Packs.gone.cast = 2.0; await rest(); ok(not main.demo and main.screens.current == "none", "his match starts by itself"); main.to_menu(); await process_frame
		ok(Packs.of_match(f.merged({"away": ["imani", "lou", "bao"]}, true)) == ["cast", "cast_fb", "fb_kit", "fb_taipa"] and Packs.of_match(f) == ["fb_kit", "fb_taipa"], "and in football his clothes for it; without him nothing more than before")
		for foot: bool in [false, true]:
			var p := "cast_fb" if foot else "cast"; Packs.gone[p] = 0.5; var at: Array[CharView] = [FbHero.new(Vector2(300, 500)) if foot else HeroView.new(Vector2(300, 500)), FbCheerView.new(Vector2(300, 500)), CharView.new(Vector2(300, 500))]
			for w: CharView in at: w.football = foot; main.add_child(w); w.show_char("mika"); w.show_char("lou")
			var tv := TeamView.new(Vector2(400, 400)); main.add_child(tv); tv.show_team(["lok", "lou", "teo"], true, foot, 1.0); await rest(0.4)
			ok(at.all(func(w: CharView) -> bool: return w.model == null and w.late != null and not w.holder.visible) and tv.models.is_empty(), "nobody else stands there meanwhile", str(foot)); at[2].show_char("mika"); ok(at[2].model != null and at[2].late == null and at[2].holder.visible, "somebody who is here is shown at once")
			if not foot: ok(Faces.of("lou") == null, "no face before he has come")
			Packs.gone[p] = 2.0; await rest(0.5); ok(at.slice(0, 2).all(func(w: CharView) -> bool: return w.model != null and w.model.body == ("lou_fb" if foot else "lou") and w.late == null and w.holder.visible) and tv.models.size() == 3 and tv.models[2].body == ("teo_fb" if foot else "teo"), "then he stands there, in the right clothes", str(foot))
			for w: CharView in at: w.queue_free()
			tv.queue_free(); await process_frame
		Faces.of("lou"); await rest(0.3); ok(Faces.of("lou") != null, "and his face is taken")
		main.to_menu(); await process_frame; main.on_foot = ""; main.open_map("lok"); await rest(0.2); m = main.map; m.explore.emit("tapseac", "lok"); await rest(0.3); ok(main.screens.current == "wait" and Places.title("tapseac") in said(), "a missing street is waited for", said())
		Packs.gone.street_tapseac = 0.5; await rest(); ok(main.street == null and "75" in said(), "of two things one is here and the other half", said()); main.screens.back(); await rest(0.1); ok(main.map == m and m.can_process() and main.on_foot == "", "cancel goes back to the map")
		m.explore.emit("tapseac", "lok"); await rest(0.2); Packs.gone.street_tapseac = 2.0; await rest(); ok(main.street != null and main.street.can_process() and main.screens.current == "none", "he stands in the street by himself"); main.on_foot = ""; main.to_menu(); await process_frame
		Packs.gone.kuniam = 0.0; Packs.gone.coloane = 0.0; SaveGame.data.career = Dictionary(SaveGame.data.career); for i in 12: SaveGame.data.career[str(i)] = 3
		var seen := {}; for i in 40: var r := Career.new_run("lok", ["mika", "rocco"]); r.seed = i * 7919; seen[Career.run_match(r).court] = 1
		ok(seen.keys() == ["macau"], "a run of matches takes only courts that are here", str(seen.keys()))
	# what one sees on foot is cut into the pack that is asked for there
	var py := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/packs.py")); var walk: Dictionary = JSON.parse_string(py.get_slice("WALK = ", 1).get_slice("}", 0).replace("'", '"') + "}")
	for P: Dictionary in Places.LIST: if Places.has_street(P.id): ok(Packs.of_street(P.id).back() == ("street_" + P.id if Street.PLAN.has(P.id) else walk.get(P.id)), "the ground of " + P.id, str(Packs.of_street(P.id)))
	Packs.gone = {}; ok(Packs.LATER.all(Packs.has), "off the web everything is here"); main.free(); await process_frame
	print("wait_court: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
