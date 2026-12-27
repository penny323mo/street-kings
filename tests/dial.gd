extends SceneTree
## The time to shoot stands at the end of those who attack and is not taken for points (CR-163). godot --headless --path game -s ../tests/dial.gd   exit 1 on failure.
## D1 on the side of those who attack, over a played match, and never without its dial. D2 in the way of nothing: names, points, pause button, advice, the small picture. D3 red for the last four seconds only. D4 not there in practice and when it is switched off.
## D5 the points stand on the board in every picture of the match, also while the small picture of a basket is up (CR-164).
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
		Kit.side = shape[1]; root.size = shape[0]; await _match(shape[0])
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
func _without(c: Dictionary, what: String) -> void:
	var run := await _start(c); var there := 0
	for i in 60: run.tick(); run.tick(); main.hud.queue_redraw(); await process_frame; there += int(not main.hud.dial.is_empty())
	ok(there == 0, "D4 no dial when it is " + what, str(there))
