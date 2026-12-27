extends SceneTree
## The time to shoot stands at the end of those who attack and is not taken for points (CR-163). godot --headless --path game -s ../tests/dial.gd   exit 1 on failure.
## D1 on the side of those who attack, over a played match, and never without its dial. D2 in the way of nothing: names, points, pause button, advice, the small picture. D3 red for the last four seconds only. D4 not there in practice and when it is switched off.
## D5 the points stand on the board in every picture of the match, also while the small picture of a basket is up (CR-164).
## D6 every word of the board can be read on a phone, in both sports and languages: none under 16, none on another, the red plate of the match point clear of the dots of the fouls (CR-174).
var n := 0
var bad := 0
var main: Main
func ok(c: bool, what: String, d := "") -> void:
	n += 1; if not c: bad += 1
	if not c: print("FAIL ", what, "  ", d)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_dial.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); for i in 6: await process_frame
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), 0.0]]:
		Kit.side = shape[1]; root.size = shape[0]; await _match(shape[0]); await _captions(shape[0])
	await _without({"kind": "quick", "home": ["lok"], "away": ["mika"], "level": 2, "court": "macau", "seed": 3, "rules": RuleSet.make("street").merged({"shot_clock": false}, true)}, "switched off")
	Kit.spy = null; Kit.side = -1.0; print("dial: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _start(c: Dictionary) -> MatchRunner:
	main.start_match(c); for i in 12: await process_frame
	var run := main.run; run.human_input = func(_it: Intent) -> void: run.ai.think(run.sim, run.intents, range(1, 6))
	run.set_physics_process(false); return run          # the match goes on only when the test says so: what was drawn is what is asked for
func _match(z: Vector2i) -> void:
	var run := await _start({"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "court": "macau", "seed": 5, "rules": RuleSet.make("street")}); var hud := main.hud; var sides := [0, 0]; var wrong := 0; var missing := 0; var over := ""; var colour := 0; var hot := 0; var guard := 0; var gone := 0; var small := 0
	while guard < 5000 and (sides[0] < 60 or sides[1] < 60 or hot < 1):
		guard += 1; if paused: main.resume()
		for i in 3: run.tick()
		if hot < 1 and guard > 200 and guard % 40 == 0 and run.sim.phase == MatchSim.Phase.LIVE: run.sim.shot_clock = minf(run.sim.shot_clock, 3.5)          # the computer seldom waits that long
		Kit.spy = []; hud.queue_redraw(); await process_frame; var m := run.sim; if m.phase == MatchSim.Phase.OVER: break
		if hud.is_visible_in_tree(): var said: Array = Kit.spy.filter(func(t: Dictionary) -> bool: return t.c == hud).map(func(t: Dictionary) -> String: return t.s); small += int(main.view.close_t < main.view.CLOSE_LEN); gone += int(not (said.has(hud.names[0]) and said.has(hud.names[1]) and said.has(str(m.score[0])) and said.has(str(m.score[1]))))
		if m.phase != MatchSim.Phase.LIVE or not hud.is_visible_in_tree(): continue
		if hud.dial.is_empty(): missing += 1; continue
		var d: Dictionary = hud.dial; var at: Vector2 = d.at; sides[d.side] += 1; wrong += int(d.side != m.offense or (at.x < hud.size.x * 0.5) != (m.offense == 0)); hot += int(d.hot); colour += int(d.hot != (m.shot_clock <= 4.0))
		var me := Rect2(at - Vector2.ONE * Hud.DIAL, Vector2.ONE * Hud.DIAL * 2.0)
		if me.intersects(hud.pause_rect()): over = "the pause button"
		if hud.lesson.has_area() and me.intersects(hud.lesson): over = "the advice"
		if not Rect2(Vector2.ZERO, hud.size).encloses(me.grow(-3.0)): over = "the edge of the picture"
		for t: Dictionary in Kit.spy:
			if t.c != hud or (t.r as Rect2).get_center().distance_to(at) < 6.0: continue
			if absf((t.r as Rect2).get_center().y - at.y) < 40.0 and me.grow(-2.0).intersects(t.r): over = "the word " + str(t.s)
	ok(sides[0] >= 60 and sides[1] >= 60, "D1 both have attacked, %s" % z, str(sides)); ok(wrong == 0, "D1 at the end of those who attack, %s" % z, "%d wrong" % wrong); ok(missing == 0, "D1 it is there, %s" % z, "%d times not" % missing); ok(over == "", "D2 in the way of nothing, %s" % z, over); ok(hot > 0 and colour == 0, "D3 red for the last four seconds, %s" % z, "%d red, %d wrong" % [hot, colour]); ok(small > 0 and gone == 0, "D5 the points are there, %s" % z, "%d pictures without, %d with the small picture" % [gone, small])
func _captions(z: Vector2i) -> void:
	for lang: String in Tx.LANGS:
		SaveGame.data.settings.lang = lang; main.apply_settings(); var run := await _start({"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "court": "macau", "seed": 5, "rules": RuleSet.make("street")}); var m := run.sim; var full := m.target
		for q: Array in [["first to", full, false, "golden", Tx.s("first_to", [full])], ["timed", 0, false, "golden", Tx.s("hud.timed")], ["the next one", full, true, "golden", Tx.s("hud.next")], ["four more", full, true, "four", Tx.s("rule.ot.four")]]:
			m.target = q[1]; m.overtime = q[2]; m.over_kind = q[3]; m.score = [maxi(full - 1, 1), maxi(full - 1, 1)]; m.fouls = [m.foul_limit, m.foul_limit]; await _board(main.hud, "%s %s %s" % [z, lang, q[0]], q[4], 2 if m.match_point(0) and m.match_point(1) else 0)
		main.to_menu(); await process_frame; main.start_match({"sport": "football", "kind": "football", "home": ["mika", "lok", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "mate_level": 2, "pitch": "areia", "seed": 4, "time": 120.0, "target": 3}); for i in 12: await process_frame
		var h: FbHud = main.fb.hud; main.fb.run.set_physics_process(false)
		for q: Array in [["first to", 3, false, FbText.s("first", [3])], ["timed", 0, false, FbText.s("timed")], ["golden goal", 3, true, FbText.s("golden")]]: h.target = q[1]; h.run.sim.golden = q[2]; await _board(h, "football %s %s %s" % [z, lang, q[0]], q[3], 0)
		main.to_menu(); await process_frame
	SaveGame.data.settings.lang = "zh"; main.apply_settings()
func _board(hud: Control, what: String, word: String, points: int) -> void:
	await process_frame; Kit.spy = []; await process_frame; var c := hud.size.x * 0.5;          # it draws itself in every frame; asked for as well it would be there twice
	var top := Kit.safe(hud).position.y; var l: Array = Kit.spy.filter(func(t: Dictionary) -> bool: return t.c == hud and absf((t.r as Rect2).get_center().x - c) < 268.0 and (t.r as Rect2).get_center().y < top + 80.0); Kit.spy = null
	ok(l.any(func(t: Dictionary) -> bool: return t.s == word), "D6 it says what is played for, " + what, str(l.map(func(t: Dictionary) -> String: return t.s))); var tiny := l.filter(func(t: Dictionary) -> bool: return t.size < 16).map(func(t: Dictionary) -> String: return "%s %d" % [t.s, t.size]); ok(tiny.is_empty(), "D6 no small print, " + what, str(tiny))
	var cross := []; for i in l.size(): for k in i: if (l[i].r as Rect2).grow(-1.0).intersects(l[k].r): cross.append([l[i].s, l[k].s])
	ok(cross.is_empty(), "D6 no word on another, " + what, str(cross)); var pt := l.filter(func(t: Dictionary) -> bool: return t.s == Tx.s("hud.point")); ok(pt.size() == points and pt.all(func(t: Dictionary) -> bool: var x: float = (t.r as Rect2).position.x - (c - 268.0 if t.r.position.x < c else c + 62.0); return x > 110.0 and t.r.end.x < c + 268.0), "D6 the match point beside the dots, " + what, str(pt.map(func(t: Dictionary) -> Rect2: return t.r)))
func _without(c: Dictionary, what: String) -> void:
	var run := await _start(c); var there := 0
	for i in 60: run.tick(); run.tick(); main.hud.queue_redraw(); await process_frame; there += int(not main.hud.dial.is_empty())
	ok(there == 0, "D4 no dial when it is " + what, str(there))
