extends SceneTree
## The map inside the real application (CR-050): menu, choice of character, map, match, result, back to the map, save. godot --headless --path game -s ../tests/world_flow.gd ; exit 1 on failure.
## W1 the way through: every button leads on, the right court is built, the result tells what it brought. W2 every character keeps a journey of their own. W3 old, damaged and foreign saves.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void:
	SaveGame.path = "user://test_world_flow.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String, from: Node = null) -> void:
	var b := _find(from if from else main.screens, l); ok(b != null and not b.disabled, "button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func win(yes := true) -> void:
	ok(not main.demo and main.run != null and main.run.sim.human_id == 0, "a match is running"); var s := main.run.sim
	s.score = [15, 6] if yes else [4, 11]; s.clock = 0.01; main.run.human = -1; var n := 0
	while s.phase != MatchSim.Phase.OVER and n < 4000: main.run.tick(); n += 1
	main.run.tick(); ok(s.phase == MatchSim.Phase.OVER and (s.winner == 0) == yes, "it ends as set up", "%s %d" % [s.score, s.winner]); main.over_t = 3.3; Kit.spy = drawn; drawn.clear(); await frames()
	if main.screens.current == "clip": main.end_highlights(); await frames()
	ok(main.screens.current == "results", "results appear", main.screens.current); await frames(4); Kit.spy = null
var drawn := []                              # what the page of the results has really drawn: its lines are no labels any more
func texts() -> String:
	var o := drawn.map(func(t: Dictionary) -> String: return t.s) if main.screens.current == "results" else []; for c in main.screens.box.find_children("*", "Label", true, false): o.append(c.text)
	return "\n".join(o)
## The pictures of the places on the first page (CR-112): as many as can be played, and what is open is that character's own.
func wall(open: int, crowned: int, why: String) -> void:
	var all := main.screens.find_children("*", "PlaceStrip", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()); ok(all.size() == 1, "W4 one wall of pictures: " + why, str(all.size())); if all.is_empty(): return
	var s: PlaceStrip = all[0]; var ids := PlaceStrip.places(); var have := ids.filter(func(i: String) -> bool: return Journey.is_open(s.d, i)).size()
	ok(ids.size() == Places.ids().filter(func(i: String) -> bool: return Places.built(i, "basketball") or Places.built(i, "football")).size() and ids.all(func(i: String) -> bool: return PlaceStrip.shot(i) in PlaceCard.ORDER), "W4 every place one can play at has its picture", str(ids.map(PlaceStrip.shot)))
	ok(have == open and Journey.crowns(s.d) == crowned and "%d/%d" % [open, ids.size()] in texts(), "W4 " + why, "%d open, %d crowns" % [have, Journey.crowns(s.d)]); ok(s.mouse_filter == Control.MOUSE_FILTER_IGNORE and s.cell(ids.size() - 1).end.y <= s.size.y + 1.0, "W4 it is only to be looked at")
func _go() -> void:
	main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.screens.go("menu"); await frames()
	await press("澳門街場"); ok(main.screens.current == "world", "W1 the choice of character"); await press("橘 美嘉"); wall(1, 0, "a new player has one place"); await press("出發")
	ok(main.map != null and main.map.who == "mika" and main.screens.current == "none" and not main.demo, "W1 the map is on the screen"); ok(main.run == null and not main.touch.visible and not main.hud.visible, "W1 and nothing of a match")
	main._page_hidden([]); main.pause(); ok(not main.paused, "W1 the map does not pause")
	ok(_find(main.map, "四處走走") != null, "W1 there is a street to walk in"); await press("開波：籃球", main.map)
	ok(main.map == null and main.run != null and main.cfg.court == "macau" and main.run.sim.players[0].data.id == "mika" and main.run.sim.target == 11, "W1 the match of that place", str(main.cfg)); main.pause(); await frames(1); ok(main.paused and main.screens.current == "pause", "W1 a match pauses"); main.leave(); await frames()
	ok(main.map != null and main.map.who == "mika" and Journey.rep(SaveGame.data.world.by.mika, "tapseac") == 0, "W1 leaving goes back to the map and brings nothing"); await press("開波：籃球", main.map); await win()
	var j: Dictionary = SaveGame.data.world.by.mika; ok(Journey.rep(j, "tapseac") >= 20, "W1 a win brings reputation", str(j.rep)); ok("塔石球場" in texts() and "松山天台" in texts(), "W1 the result tells it and names the new place", texts()); await press("返回地圖"); ok(main.map != null, "W1 back to the map"); ok(Journey.is_open(j, "guia"), "W1 the roof is open")
	await press("開波：籃球", main.map); await win(false); ok(Journey.rep(j, "tapseac") > 20, "W1 a defeat brings a little", str(j.rep)); await press("再打一場" if _find(main.screens, "返回地圖") == null else "返回地圖")
	await press("開波：籃球", main.map); await win(); await press("返回地圖"); ok(Journey.king_ready(j, "tapseac", "basketball"), "W1 the king accepts", str(j.rep)); await press("挑戰籃球場主", main.map); ok(main.cfg.king and main.run.sim.target == 15, "W1 the match for the crown"); await win(); ok(Journey.is_king(j, "tapseac", "basketball") and "場主" in texts(), "W1 the crown", texts())
	main.to_menu(); await frames(); main.screens.go("world"); await frames(); ok(_find(main.screens, "繼續") != null, "W2 the one who walked last is ready to go on"); wall(Journey.open_places(j).filter(func(i: String) -> bool: return not Places.ready(i).is_empty()).size(), 1, "the one who has been out sees how far"); await press("阿樂"); wall(1, 0, "another character begins with one"); await press("出發"); ok(main.map.who == "lok" and Journey.crowns(SaveGame.data.world.by.lok) == 0 and Journey.crowns(SaveGame.data.world.by.mika) == 1, "W2 every character has a journey of their own")
	main.map.closed.emit(); await frames(); ok(main.screens.current == "menu" and main.demo, "W1 back to the menu")
	var was: Dictionary = SaveGame.data.world.duplicate(true); SaveGame.store(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.load_all(); ok(Journey.crowns(SaveGame.data.world.by.mika) == 1 and SaveGame.data.world.me == "lok" and SaveGame.data.world == was, "W3 it is in the save", "%s\n%s" % [SaveGame.data.world, was])
	# a save from before the map, one with nonsense in it, one from a save code
	var old := SaveGame.DEFAULTS.duplicate(true); old.erase("world"); old.totals.games = 41; old.career = {"0": 3.0}; var r := SaveGame.decode(SaveGame.encode(old)); ok(r.ok and r.data.world == {"me": "", "by": {}} and r.data.totals.games == 41 and int(r.data.career["0"]) == 3, "W3 a save from before the map keeps everything", str(r))
	for bad: Variant in [5, "x", [], {"me": 4, "by": 3}, {"me": "nobody", "by": {"nobody": {}, "lok": 7, "mika": {"rep": {"tapseac": 900, "moon": 3}, "kings": ["moon/chess", 4], "at": 3, "who": "bao"}}}]:
		var b := SaveGame.DEFAULTS.duplicate(true); b["world"] = bad; r = SaveGame.decode(SaveGame.encode(b)); ok(r.ok and r.data.world.by.keys().all(func(k: String) -> bool: return Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == k) and r.data.world.by[k].who == k and Journey.rep(r.data.world.by[k], "tapseac") <= 100) and r.data.world.me == "", "W3 nonsense is mended", str(bad))
	var code: String = SaveGame.to_code(); print("      save code %d letters" % code.length())
	print("world_flow: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))
