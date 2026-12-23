extends SceneTree
## The overlay is drawn from one small picture (CR-043). godot --headless --path game -s ../tests/ink.gd
## I1 the picture holds the shapes at the places game/ui/ink.gd cuts them out. I2 a line is never more than a tenth thicker or thinner than asked for, and no piece reaches into the next shape. I3 what is drawn in every frame of a match does not use the engine's shapes that build a mesh each time.
## I4 the mark of a player is over the head that is drawn, also when he crouches or leans.
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var im := Ink.TEX.get_image(); if im.is_compressed(): im.decompress()
	var n := im.get_width(); var c := n / 4.0; var worst := 0.0
	var at := func(i: int, r: float, a: float) -> float: var p := (Vector2(i % 4 + 0.5, i / 4 + 0.5) + Vector2.from_angle(a) * r) * c; return im.get_pixel(clampi(int(p.x), 0, n - 1), clampi(int(p.y), 0, n - 1)).a
	for i in 12:
		var half := Ink.RING * Ink.RATIO0 * pow(Ink.STEP, i) * 0.5; var px := 1.5 / c
		for q in 16: var a := TAU * q / 16.0; worst = maxf(worst, maxf(1.0 - at.call(i, Ink.RING, a), maxf(at.call(i, Ink.RING + half + px, a), at.call(i, Ink.RING - half - px, a))))
	for i in 2:
		var r: float = [Ink.BIG, Ink.SMALL][i]
		for q in 16: worst = maxf(worst, maxf(1.0 - at.call(12 + i, r - 1.5 / c, TAU * q / 16.0), at.call(12 + i, r + 1.5 / c, TAU * q / 16.0)))
	ok(worst < 0.10 and im.get_pixelv(Vector2i(Ink.SOLID * n)).a == 1.0, "I1 rings and discs are where they are cut out", "worst difference %.2f of full" % worst)
	var off := 0.0
	for k in 200: var w := lerpf(0.035, 0.26, k / 199.0); off = maxf(off, absf(Ink.RATIO0 * pow(Ink.STEP, Ink.cell(1.0, w)) / w - 1.0))
	var far := (Ink.RING * (1.0 + 0.5 * Ink.RATIO0 * pow(Ink.STEP, 11)) + 0.01) / cos(PI / 8.0)
	ok(off <= 0.105 and far < 0.5, "I2 lines as thick as asked for, no piece reaches into the next shape", "%.0f %% off at most; %.3f of 0.5" % [off * 100, far])
	var found := []
	for f: String in ["hud", "touch_controls", "kit"]:
		var t := FileAccess.get_file_as_string("res://ui/%s.gd" % f)
		for b: String in ["draw_circle(", "draw_arc(", "draw_colored_polygon("]: if t.contains(b): found.append(f + " " + b)
	ok(found.is_empty(), "I3 no mesh is built for a shape in every frame", str(found))
	var hud := Hud.new(); root.add_child(hud); var over := 0; var side := 0; var high := 0; var was := 0; var total := 0
	for s in 2:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var L := Roster.LIST; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 61 + s); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); hud.view = v; hud.run = run; hud.over.clear()
		for i in 4000:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); v._process(1.0 / 60.0)
			for k in 6:
				var ch: Vector3 = v.chars[k].position; var m := ch + hud._over(k, ch, 1.0 / 60.0); var h: Vector3 = v.anims[k].gp[4]; total += 1
				over += int(m.y - h.y < 0.12); high += int(m.y - h.y > 0.50); side += int(Vector2(m.x - h.x, m.z - h.z).length() > 0.30); was += int(ch.y + v.chars[k].height + 0.12 - h.y > 0.50 or Vector2(ch.x - h.x, ch.z - h.z).length() > 0.30)
		v.free(); run.free()
	var pc := func(x: int) -> float: return 100.0 * x / total
	ok(pc.call(over) < 1.0 and pc.call(high) < 1.0 and pc.call(side) < 1.0, "I4 the mark is over the head", "touching it %.2f %%, more than half a metre above %.2f %%, beside it %.2f %% of %d; the old place was off in %.1f %%" % [pc.call(over), pc.call(high), pc.call(side), total, pc.call(was)])
	print("ink: %d failed" % bad); quit(int(bad > 0))
