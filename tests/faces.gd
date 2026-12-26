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
	for p: String in ["setup", "clutch", "htc", "shoot", "world", "wear", "chars"]: main.screens.go(p); await frames(6); var b := buttons().filter(func(q: SlantButton) -> bool: return not q.them); ok(b.size() == all.size(), "%s: a face on every button" % p, str(b.size())); ok(b.all(func(q: SlantButton) -> bool: return q.room() > 40.0 and q.size.x > q.size.y * 1.44 + 40.0), "%s: and room for the name" % p)
	ok(Faces.made == n0, "the same pictures on all of them", "%d more" % (Faces.made - n0))
	SaveGame.data.wear["lok"] = Wear.of("lok"); SaveGame.data.wear.lok[Wear.SLOTS.keys()[0]] = 1; ok(Faces.of("lok") == null, "other clothes: the old picture is not shown"); await frames(4); ok(Faces.of("lok") != null and Faces.made == n0 + 1, "but a new one, of him alone"); SaveGame.data.wear.erase("lok")
	# whom one meets
	SaveGame.data.career = {"0": 3, "1": 2, "2": 1}; main.screens.go("career"); await frames(3); var open := range(Career.STAGES.size()).filter(Career.open_stage); ok(buttons().size() == open.size() and buttons().all(func(b: SlantButton) -> bool: return b.them), "every open stage shows who leads the others", str(buttons().size()))
	main.screens.go("stage", 3); await frames(2); var rows: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is FaceRow); ok(rows.size() == 1 and rows[0].ids == Career.STAGES[3].away and rows[0].them, "a stage shows all of them"); ok(buttons().all(func(b: SlantButton) -> bool: return not b.face in Career.STAGES[3].away), "and whoever is there cannot be chosen")
	# football pages
	SaveGame.data.last.sport = "football"; Keep.shaders = {}
	for p: String in ["fb_league", "fb_called", "fb_duel", "fb_train", "fb_setup", "fb_feats", "fb_records", "world", "settings"]: main.screens.go(p); await frames(3); ok(main.fb != null or main.screens.drawn() and not main.world.visible, "%s: no basketball court behind it" % p)
	SaveGame.data.last.sport = "basketball"; main.screens.go("setup"); await frames(3); ok(main.world.visible and not main.screens.drawn(), "and basketball has its own back")
	main.queue_free(); await frames(3); ok(Faces.pics.is_empty(), "nothing is held when the menus are gone"); print("faces: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
