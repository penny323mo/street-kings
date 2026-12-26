extends SceneTree
## CR-055: names of team-mates outside the picture. godot --headless --path game -s ../tests/away_tags.gd ; exit 1 on failure.
## A1 wherever he is, the tag stands inside the free zone and beside the buttons, always at the edge, for both hands and three screens. A2 in matches: a tag for each team-mate outside the picture while my team attacks, none for one inside, none in defence, never for an opponent. A3 the arrow points to him. A4 tags do not jump.
var bad := 0
func ok(c: bool, n: String, s := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_away.json"; var rng := RandomNumberGenerator.new(); rng.seed = 55; var outside := []; var under := []; var inland := []; var n := 0; var touch := TouchControls.new(); var hud := Hud.new(); root.add_child(hud); root.add_child(touch); hud.touch = touch
	for sz: Vector2i in [Vector2i(1688, 780), Vector2i(2000, 1406), Vector2i(1280, 720)]:
		root.size = sz; await process_frame; await process_frame; var full := hud.get_viewport_rect()
		for flip in [false, true]:
			touch.flip = flip; var zone := hud.free_zone(); var keep := hud.taken()
			for i in 3000:
				var q := full.get_center() + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 2.5) * full.size.x * 0.5; if full.has_point(q): continue
				var w := rng.randf_range(40.0, 130.0); var p := AwayTags.place(q, w, zone, keep); var h := Vector2(w / 2.0 + AwayTags.TIP, AwayTags.TALL + AwayTags.TIP); n += 1
				if not zone.grow(0.5).encloses(Rect2(p - h, h * 2.0)): outside.append([sz, flip, q, p])
				var z := zone.grow_individual(-h.x, -h.y, -h.x, -h.y); if z.grow(-0.5).has_point(p): inland.append([sz, flip, q, p])
				for c: Array in keep: if ((c[0] as Vector2).clamp(p - h, p + h) - c[0]).length() < c[1] - 0.5: under.append([sz, flip, q, p, c])
	ok(n > 5000 and outside.is_empty(), "A1 inside the free zone", "%d places, outside %s" % [n, str(outside.slice(0, 2))]); ok(under.is_empty(), "A1 beside the buttons", "%d under a button %s" % [under.size(), str(under.slice(0, 2))]); ok(inland.is_empty(), "A1 always at the edge, never further in where it would name somebody else", "%d %s" % [inland.size(), str(inland.slice(0, 2))]); touch.flip = false
	# A tablet: since CR-087 the camera of a telephone keeps every team-mate in the picture (0 frames outside in six minutes), so there is nothing to see on one.
	root.size = Vector2i(1024, 768); await process_frame; var missing := 0; var extra := 0; var defence := 0; var foe := 0; var wrong := 0; var jump := 0.0; var some := 0; var total := 0; var need := 0; var faces := 0; var over := 0; var stick := Vector2.ZERO
	for sd in 6:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[sd], Roster.LIST[(sd + 2) % 6], Roster.LIST[(sd + 4) % 6]], [Roster.LIST[1], Roster.LIST[3], Roster.LIST[5]], [3, 3, 3, 3, 3, 3], sd + 11, {"human": 0}); run.human_input = func(it: Intent) -> void: it.clear(); it.move = stick
		var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); hud.run = run; hud.view = v; var a := AwayTags.new(); var since := 0; var face := 99; var before := PackedVector2Array(); var lit := PackedFloat32Array(); var full := hud.get_viewport_rect()
		if sd > 3: for o in run.sim.players: o.energy = Ult.FULL          # so that signature moves are seen
		for i in 60 * 60:
			if i % 50 == 0: stick = Vector2.ZERO if rng.randf() < 0.3 else Vector2.from_angle(rng.randf() * TAU) * 0.9
			if run.hold > 0: run.hold -= 1          # as in the game: everything stands while the camera is at the face
			else: run.tick()
			v._process(1.0 / 60.0); a.step(run, v, full, hud.free_zone(), hud.taken(), 1.0 / 60.0); var m := run.sim; var mine := m.phase == MatchSim.Phase.LIVE and m.offense == 0; since = maxi(since, 0) + 1 if mine else mini(since, 0) - 1; total += 1; var any := false; face = 0 if v.focus >= 0 else face + 1; faces += int(v.focus >= 0); over += int(v.focus >= 0 and Array(a.shown).max() > 0.0)
			for k in 6:
				var q := AwayTags.spot(v.cam, v.chars[k].position + Vector3(0, v.chars[k].height * 0.55, 0), full); var on := a.shown[k] > 0.5; var top := AwayTags.spot(v.cam, v.chars[k].position + Vector3(0, v.chars[k].height, 0), full)
				if k == 0 or k > 2: foe += int(a.shown[k] > 0.0); continue
				if since > 15 and face > 15 and not full.grow(60).has_point(q) and not full.grow(60).has_point(top): need += 1; missing += int(not on and a.shown[k] <= 0.0)
				if (full.grow(-60).has_point(q) or full.grow(-60).has_point(top)) and a.shown[k] >= 1.0: extra += 1
				if since < -20 and a.shown[k] > 0.0: defence += 1
				if on: any = true; wrong += int(a.aim_[k].dot((q - a.at[k]).normalized()) < 0.99); jump = maxf(jump, a.at[k].distance_to(before[k])) if lit.size() == 6 and lit[k] > 0.5 else jump
			some += int(any); before = a.at.duplicate(); lit = a.shown.duplicate()
		v.queue_free(); run.queue_free(); await process_frame
	hud.run = null; ok(need > 200 and missing == 0, "A2 every team-mate outside has one", "%d frames, %d without" % [need, missing]); ok(extra == 0, "A2 none for one in the picture", str(extra)); ok(defence == 0 and foe == 0, "A2 not in defence, not for me or an opponent", "%d, %d" % [defence, foe]); ok(faces > 30 and over == 0, "A2 none over the face of a signature move", "%d of %d frames" % [over, faces]); ok(wrong == 0, "A3 the arrow points to him", str(wrong)); ok(jump < 60.0, "A4 no jumps", "at most %.0f a frame" % jump)
	print("      some tag is seen in %.0f %% of the time" % (100.0 * some / total)); print("%d failed" % bad); quit(int(bad > 0))
