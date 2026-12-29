extends SceneTree
## Free roam inside the real application: map, street, a match at the court, back on the same spot, a match in the football cage, back, the bus stop and back, the map, the menu. godot --headless --path game -s ../tests/world_walk.gd ; exit 1 on failure.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void: Versus.off = true; SaveGame.path = "user://test_world_walk.json"; _wipe(); _go.call_deferred()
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
## How high the wrist is when the arm hangs quite straight, as a share of the height of the hip. The arms come from the listed wingspan: who is broad with short legs has his wrists as high as his hips (Teo).
static func _straight(c: CharModel) -> float:
	var at := func(n: String) -> Vector3: var q: Array = c.head.bind[c.head.bones.find(n)]; return Vector3(q[9], q[10], q[11])
	var a: Vector3 = at.call("uarmL"); var b: Vector3 = at.call("farmL"); return (a.y - a.distance_to(b) - b.distance_to(at.call("handL"))) / c.hip
## Out for a walk he stands at ease: hands beside the thighs, knees nearly straight, both feet down, and his shoulders rise when he breathes in. With the ball he is the man of the matches again.
func at_ease() -> void:
	for x: int in Roster.LIST.size() * 2:          # each of them twice: for five seconds, then the ball; and for fifteen, long enough to see what he does with himself
		var id: String = Roster.LIST[x / 2].id; var long := x % 2 == 1; var m := MatchSim.new(); m.setup([Roster.by_id(id)], [], 5, {"practice": true}); m.owner = -1; m.bstate = MatchSim.B.DEAD; var p := m.players[0]; p.pos = Vector2.ZERO; p.was = p.pos; p.vel = Vector2.ZERO; p.face = 0.0
		var c := CharModel.new().build(id); var c2 := CharModel.new().build(id); root.add_child(c); root.add_child(c2); var w := StreetView.Walker.new(c); var a := Animator.new(c2); var far := Vector3(0, 0.12, 60); var lo := 9.0; var hi := -9.0; var most := 0.0; var worst := [0.0, 0.0, 0.0, 9.0]; var habit: Dictionary = StreetView.Walker.HABIT[id]; var held := [9.0, 0.0, 9.0, 0.0]; var there := 0; var carry := 0.0; var out := 0.0; var slid := 0.0
		var tick := func() -> void: m.tick += 1; w.update(m, p, Vector3.ZERO, 0.0, far, 1.0, 1.0 / 60.0); a.update(m, p, Vector3.ZERO, 0.0, far, 1.0, 1.0 / 60.0)
		w.eye = Vector3(3.0, 1.6, 3.0); for i in 60: tick.call()
		var feet := [w.gp[15], w.gp[18]]
		for i in 900 if long else 300:
			var was: Vector3 = w.gp[8]; tick.call(); most = maxf(most, was.distance_to(w.gp[8])); lo = minf(lo, w.gp[6].y); hi = maxf(hi, w.gp[6].y)
			for k in 2:
				var h: Vector3 = w.gp[8 if k == 0 else 12]; var s := 1.0 if k == 0 else -1.0
				if habit.hands[k] == 1:          # that hand goes to his hip and stays there
					if w.hip_w < 1.0: continue
					var el: Vector3 = w.gp[7 if k == 0 else 11]; var d: Vector3 = w.g[0].inverse() * (h - w.gp[0]); there += 1; held[0] = minf(held[0], h.y / c.hip); held[1] = maxf(held[1], h.y / c.hip); held[2] = minf(held[2], (el.x - h.x) * s); held[3] = maxf(held[3], maxf(absf(d.x * s - StreetView.Walker.HIP.x * w.wide() * c.height / 1.85), absf(d.z)))
				else: worst[0] = maxf(worst[0], h.y / c.hip); worst[1] = maxf(worst[1], absf(h.z - w.gp[0].z)); worst[3] = minf(worst[3], absf(h.x))
			for k in 2:
				var toe_: Vector3 = w.g[15 if k == 0 else 18] * Vector3.BACK; out = maxf(out, atan2(toe_.x * (1.0 if k == 0 else -1.0), toe_.z)); var at: Vector3 = w.gp[15 if k == 0 else 18]; if maxf(at.y, feet[k].y) - c.ankle < 0.002: slid = maxf(slid, at.distance_to(feet[k]))
				feet[k] = at; var th: Vector3 = w.gp[14 if k == 0 else 17] - w.gp[13 if k == 0 else 16]; worst[2] = maxf(worst[2], th.angle_to(w.gp[15 if k == 0 else 18] - w.gp[14 if k == 0 else 17]))
			carry = maxf(carry, absf(w.gp[0].x - (w.gp[15].x + w.gp[18].x) * 0.5))
		var head: Vector3 = w.g[4] * Vector3.BACK; var toe := maxf(w.gp[15].y, w.gp[18].y) - c.ankle; if OS.has_environment("PART"): print("%s hand %.2f of hip, %.2f m before him, %.2f beside; knees %.2f; feet %.3f; breath %.4f; step %.4f; head %.2f" % [id, worst[0], worst[1], worst[3], worst[2], toe, hi - lo, most, atan2(head.x, head.z)])
		ok(worst[0] < _straight(c) + 0.05 and worst[1] < 0.12 and worst[3] > 0.16, id + ": his hands do not hang beside him", str(worst)); ok(worst[2] < 0.45 and toe < 0.01, id + ": he does not stand on both feet with straight knees", "%s %.3f" % [worst, toe]); ok(hi - lo > 0.008 and hi - lo < 0.04 and most < 0.02, id + ": his breath", "%.4f %.4f" % [hi - lo, most]); ok(absf(atan2(head.x, head.z) - PI / 4) < 0.25, id + ": he does not turn his head to who speaks", str(head))
		if OS.has_environment("PART"): print("  hips %.3f m to one side, a foot turned out %.2f, feet slide %.4f, hand on the hip %d %s" % [carry, out, slid, there, held])
		# each in his own way: the weight on one leg or rocking on both, a foot turned out, a hand on the hip
		if long: ok(carry > 0.03 and carry < 0.12 and out > 0.25 and out < 0.80 and slid < 0.004, id + ": he stands like a doll, or his feet slide", "%.3f %.2f %.4f" % [carry, out, slid]); if 1 in habit.hands: ok(there > 100 and held[0] > 1.0 and held[1] < 1.2 and held[2] > 0.08 and held[3] < 0.06, id + ": the hand is not on his hip", "%d %s" % [there, held])
		if long: c.queue_free(); c2.queue_free(); continue
		w.plays = true; w.eye = Vector3.INF; most = 0.0
		for i in 90: var was: Vector3 = w.gp[8]; tick.call(); most = maxf(most, was.distance_to(w.gp[8]))
		var off := 0.0; for k: int in [0, 4, 8, 12]: off = maxf(off, absf(w.gp[k].y - a.gp[k].y))
		if OS.has_environment("PART"): print("  playing: %.3f m off, hand at most %.3f a frame" % [off, most])
		ok(off < 0.05 and most < 0.08, id + ": with the ball he is not the one of the matches", "%.3f %.3f" % [off, most]); c.queue_free(); c2.queue_free()
func _go() -> void:
	at_ease(); if OS.has_environment("PART"): _end(); return
	main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.open_map("lok"); await frames()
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
	var e := street(); var b: Array = e.street.plan.bus; e._stand(e.street.push(Vector2(b[0], b[1]), Explore.BODY), 0.0, 0.0); await frames(4); e.act(); await frames(); ok(main.map != null and street() == null and main.map.stop == "tapseac", "the stop opens the map to choose a stop"); at = Vector2(b[0], b[1]); await press(Wx.s("map.back"), main.map); ok(street() != null and main.map == null and street().me().pos.distance_to(at) < 1.2, "back from the map he stands at the stop"); if street() == null: _end(); return          # the ride itself: world_ride.gd
	street().map.emit(); await frames(); main.map.closed.emit(); await frames(); ok(main.screens.current == "menu" and main.demo and main.map == null, "back to the menu", main.screens.current); main._process(0.016); _end()
func _end() -> void: print("world_walk: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))
