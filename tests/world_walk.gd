extends SceneTree
## Free roam inside the real application: map, street, a match at the court, back on the same spot, a match in the football cage, back, the bus to the map, the menu. godot --headless --path game -s ../tests/world_walk.gd ; exit 1 on failure.
## Shell is Main with the few lines that wire Explore in. When Main has them itself (WorldMap.walk, Main.street) the test runs with Main as it is.
class Shell extends Main:
	var street: Explore                          # while he walks about
	var on_foot := ""                            # the place he walks in: matches lead back there
	func open_map(who: String) -> void:
		if on_foot != "": open_street(on_foot, who); return
		street = null; super(who); map.explore.connect(open_street)
	func open_street(place: String, who: String) -> void:
		paused = false; get_tree().paused = false; _clear(); demo = false; show_rec = null; cfg = {}; hud.visible = false; touch.visible = false; on_foot = place; var W: Dictionary = SaveGame.data.world; W.me = who; SaveGame.data.last.me = who
		world = Node3D.new(); add_child(world); move_child(world, 0); street = Explore.new(); world.add_child(street); street.setup(who, place, "", Journey.of(W, who))
		street.play.connect(func(c: Dictionary) -> void: SaveGame.store(); street = null; start_match(c)); street.map.connect(func() -> void: SaveGame.store(); on_foot = ""; open_map(who))
		sound.play_music("menu"); sound.ambience(true); screens.go("none")
	func to_menu() -> void: street = null; on_foot = ""; super()
	func pause() -> void: if street == null: super()
	func _process(dt: float) -> void: if street == null: super(dt)
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void: SaveGame.path = "user://test_world_walk.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String, from: Node = null) -> void:
	var b := _find(from if from else main.screens, l); ok(b != null and not b.disabled, "button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func street() -> Explore: return main.get("street") as Explore
## He goes to the three of that sport and asks them.
func ask(sport: String) -> void:
	var e := street(); e.device = "touch"; var g := e.gang(sport); ok(not g.is_empty(), "nobody waits for " + sport); if g.is_empty(): return
	e._stand(e.street.push(Explore.middle(g.men) - Vector2(1.6, -0.6), Explore.BODY), 1.5, 1.5); await frames(20); ok(e.near().get("icon") == sport, "beside the three of " + sport, str(e.near())); e.act(); await frames(20); ok(e.sheet != null, "they ask for " + sport)
func _go() -> void:
	WorldMap.walk = true; var own: bool = (load("res://app/main.gd") as GDScript).get_script_property_list().any(func(q: Dictionary) -> bool: return q.name == "street"); main = Main.new() if own else Shell.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.open_map("lok"); await frames()
	ok(main.map != null and street() == null, "the map"); await press(Wx.s("card.walk"), main.map); ok(street() != null and main.map == null and main.run == null and not main.hud.visible and not main.touch.visible, "the street, and nothing of a match or the map"); if street() == null: _end(); return
	await frames(40); ok(not main.touch.visible, "the buttons of a match appear in the street"); main.pause(); main._page_hidden([]); ok(not main.paused, "the street pauses like a match"); var j: Dictionary = SaveGame.data.world.by.lok
	# the court
	await ask("basketball"); var at := street().me().pos; await press(Wx.s("street.yes"), street()); ok(street() == null and main.run != null and main.fb == null and main.cfg.kind == "world" and main.cfg.sport == "basketball" and main.cfg.court == "macau", "the match at the court", str(main.cfg)); ok(main.run.sim.players[0].data.id == "lok", "with him")
	main.pause(); await frames(1); ok(main.paused, "a match pauses"); main.leave(); await frames(); ok(street() != null and not main.paused and street().me().pos.distance_to(at) < 0.1, "leaving the match goes back to the same spot", str(street().me().pos if street() else at))
	await ask("basketball"); await press(Wx.s("street.yes"), street()); var s := main.run.sim; s.score = [15, 6]; s.clock = 0.01; main.run.human = -1; var n := 0
	while s.phase != MatchSim.Phase.OVER and n < 4000: main.run.tick(); n += 1
	main.run.tick(); main.over_t = 3.3; await frames()
	if main.screens.current == "clip": main.end_highlights(); await frames()
	ok(main.screens.current == "results" and Journey.rep(j, "tapseac") >= 20, "the win counts", "%s %s" % [main.screens.current, j.rep]); await press(Tx.s("res.map")); ok(street() != null and street().me().pos.distance_to(at) < 0.1 and main.screens.current == "none", "after the result he stands where he stood"); if street() == null: _end(); return
	# the cage
	await ask("football"); at = street().me().pos; await press(Wx.s("street.yes"), street()); ok(street() == null and main.fb != null and main.cfg.get("pitch") == "tapseac" and main.cfg.kind == "world", "the match in the cage", str(main.cfg)); if main.fb == null: _end(); return
	var r := main.fb.run; r.human = -1; r.sim.clock = minf(r.sim.clock, 20.0); n = 0
	while r.sim.phase != FbSim.Phase.OVER and n < 60 * 60 * 6: r.hold = 0; r.tick(); n += 1
	r.tick(); main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results" and int(j.won.get("tapseac/football", 0)) + int(j.lost.get("tapseac/football", 0)) == 1, "the football match counts", "%s %s %s" % [main.screens.current, j.won, j.lost]); await press(Tx.s("res.map")); ok(street() != null and main.fb == null and street().me().pos.distance_to(at) < 0.1, "back in the cage")
	# the bus, and home
	var e := street(); var b: Array = e.street.plan.bus; e._stand(e.street.push(Vector2(b[0], b[1]), Explore.BODY), 0.0, 0.0); await frames(4); e.act(); await frames(); ok(main.map != null and street() == null, "the bus goes to the map"); await press(Wx.s("card.walk"), main.map); ok(street() != null, "and he can walk again")
	street().map.emit(); await frames(); main.map.closed.emit(); await frames(); ok(main.screens.current == "menu" and main.demo and main.map == null, "back to the menu", main.screens.current); main._process(0.016); _end()
func _end() -> void: print("world_walk: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))
