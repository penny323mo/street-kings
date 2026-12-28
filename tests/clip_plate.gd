extends SceneTree
## CR-129: the page of a play shown once more, the same for both sports.
##   godot --headless --path game -s ../tests/clip_plate.gd
##   R4 face, name, what it was and the score; the colour of the team, gold for the one that decided the match; nothing over anything else, on three screens, in two languages
##   R5 in basketball the other side is grey, as in the match        R6 to the next one and back, large enough for a thumb
var bad := 0
var n := 0
func ok(c: bool, t: String, s := "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
var main: Main
func buttons() -> Array: return main.screens.box.get_children().filter(func(c: Node) -> bool: return c is SlantButton and not c.is_queued_for_deletion())
func plate() -> ClipPlate:
	for c in main.screens.box.get_children(): if c is ClipPlate and not c.is_queued_for_deletion(): return c
	return null
func grey_of(c: CharModel) -> float: return float(c.body_mat.get_shader_parameter("grey"))

func _go() -> void:
	SaveGame.path = "user://test_clip_plate.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	main = Main.new(); root.add_child(main); await frames(6); main.show_ret = "results"
	for s: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), 0.0], [Vector2i(1280, 720), 0.0]]:
		root.size = s[0]; Kit.side = s[1]; await frames()
		for lang: String in ["zh", "en"]:
			SaveGame.data.settings.lang = lang
			for w: Array in [["lok", 0, [0, 2], false], ["mika", 0, [21, 19], true], ["bao", 1, [18, 21], true], ["imani", 1, [], false]]:
				for k: String in ["dunk", "and_one", "ankles", "assist", "oop"]:
					var c := {"i": 0, "n": 3, "id": w[0], "name": Roster.title(w[0]), "t": Replay.title({"k": k, "win": w[3]}), "team": w[1], "score": w[2], "win": w[3]}; main.screens.go("clip", c); await frames(2)
					var at := "%s %s %s %s" % [s[0], lang, w[0], k]; var p := plate(); ok(p != null, "R4 no plate " + at); if p == null: continue
					var r := Rect2(p.position, p.size); ok(Rect2(Vector2.ZERO, main.screens.size).encloses(r), "R4 inside the picture " + at, str(r)); var b := buttons(); ok(b.size() == 2, "R6 two buttons " + at, str(b.size()))
					for x: SlantButton in b: var q := Rect2(x.position, x.size); ok(not q.intersects(r) and q.size.y >= 56.0 and Rect2(Vector2.ZERO, main.screens.size).encloses(q), "R6 a button %s %s" % [x.label, at], "%s %s" % [q, r])
					if b.size() == 2: ok(not Rect2(b[0].position, b[0].size).intersects(Rect2(b[1].position, b[1].size)), "R6 the buttons apart " + at)
					ok(p.c.score == w[2] and p.c.win == w[3] and p.c.team == w[1] and p.c.id == w[0], "R4 what it says " + at)
	SaveGame.data.settings.lang = "zh"; root.size = Vector2i(1280, 720)
	# basketball: a real match, its best plays
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); main.start_match({"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 3, "court": "macau", "seed": 21, "first": 0, "rules": RuleSet.make("street")}); await frames()
	ok(grey_of(main.view.chars[0]) == 0.0 and grey_of(main.view.chars[4]) == 1.0, "R5 in the match")
	var run := main.run; run.human = -1; run.running = false; var t := 0; while t < 60 * 180 and (t < 60 * 60 or run.rec.marks.size() < 3) and run.sim.phase != MatchSim.Phase.OVER: run.tick(); t += 1          # a minute, and on until there are three plays: how many there are in the first minute changes with the opponents
	var rec := run.rec; ok(rec.marks.size() >= 3, "plays to show", str(rec.marks.size())); main.screens.go("menu"); main.play_highlights(rec, {}, "macau", rec.best(), "menu"); await frames()
	for i in main.show_list.size():
		ok(main.show_i == i and main.screens.current == "clip", "R6 play %d" % i, "%d %s" % [main.show_i, main.screens.current]); var m: Dictionary = main.show_list[i]; var p := plate()
		for q in 6: ok(is_equal_approx(grey_of(main.view.chars[q]), float(q >= 3)), "R5 play %d, man %d" % [i, q], str(grey_of(main.view.chars[q])))
		ok(p != null and p.c.team == int(m.who >= 3) and p.c.score == m.score and p.c.score.size() == 2, "R4 play %d" % i, str(m)); var b := buttons(); ok(b.size() == (2 if i < main.show_list.size() - 1 else 1), "R6 the last one has no next", str(b.size()))
		b[0].pressed.emit(); await frames()
	ok(main.show_rec == null and main.screens.current == "menu", "R6 after the last one it goes back", main.screens.current)
	var old: Dictionary = rec.best()[0].duplicate(); old.erase("score"); main.play_highlights(rec, {}, "macau", [old], "menu"); await frames(); ok(plate() != null and plate().c.score.is_empty(), "R4 an older recording has no score"); main.end_highlights(); await frames()
	print("clip_plate: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
