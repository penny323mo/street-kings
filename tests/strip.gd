extends SceneTree
## Film strip of one action for visual review: godot --path game -s ../tests/strip.gd -- out.png act seed frames step
## Finds the first occurrence of an event (SHOT, DUNK, LAYUP, BLOCK, MOVE, DRIBBLE, PASS, STEAL, REBOUND, ANKLES) and shoots a close camera.
var run: MatchRunner; var view: MatchView; var out := ""; var act := ""; var n := 12; var stp := 4; var who := -1; var at := -1; var imgs: Array[Image] = []; var wait := 0; var k := 0; var phase := 0; var sd := 0; var skipn := 0
func _mk() -> void:
	if view: view.queue_free(); run.queue_free()
	run = MatchRunner.new(); root.add_child(run); run.set_physics_process(false)
	var order := [0, 3, 5, 1, 2, 4]; var h := []; var a := []
	for i in 3: h.append(Roster.LIST[order[i]]); a.append(Roster.LIST[order[i + 3]])
	run.start(h, a, [3, 3, 3, 3, 3, 3], sd); view = MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; act = a[1]; sd = int(a[2]); n = int(a[3]); stp = int(a[4]); if a.size() > 5: skipn = int(a[5])
	root.add_child(Stage.new().build()); _mk(); var left := skipn
	while at < 0 and run.sim.tick < 200000:
		if run.sim.phase == MatchSim.Phase.OVER: sd += 1000; _mk()
		run.sim.events.clear(); var s := run.sim
		run.before.clear(); run._snap(); run.ai.think(s, run.intents); s.step(run.intents)
		for e in s.events:
			var ty: String = e.type
			if ty == "SHOT" and e.kind == PlayerSim.Act.LAYUP: ty = "LAYUP"
			if ty == "GAIN": ty = e.how
			if ty == "DRIBBLE_CATCH": ty = "DRIBBLE"
			if ty == act and s.tick > 200:
				if left > 0: left -= 1; continue
				at = s.tick; who = e.who; break
	_mk()
	print(act, " tick ", at, " player ", who)
	while run.sim.tick < at - (30 if act in ["SHOT", "LAYUP", "DUNK", "BLOCK", "REBOUND"] else 8): run.tick(); view._process(1.0 / 60.0)
func _process(_d: float) -> bool:
	view.set_process(false)
	if wait > 0:
		wait -= 1
		if wait == 0:
			var im := root.get_texture().get_image(); im.crop(im.get_width(), im.get_height()); var w := 420; im = im.get_region(Rect2i((im.get_width() - w) / 2, 30, w, 660)); imgs.append(im)
			if imgs.size() == n:
				var cols := 6; var r := (n + cols - 1) / cols; var s := Image.create(w * cols, 660 * r, false, im.get_format())
				for i in n: s.blit_rect(imgs[i], Rect2i(0, 0, w, 660), Vector2i((i % cols) * w, (i / cols) * 660))
				s.save_png(out); quit()
		return false
	for i in stp: run.tick(); view._process(1.0 / 60.0)
	var c := view.chars[who].position; c.y = 1.45; var f := atan2(-c.x, -c.z) + 1.9
	view.cam.fov = 32; view.cam.look_at_from_position(c + Vector3(sin(f) * 5.4, 0.35, cos(f) * 5.4), c); wait = 3
	return false
