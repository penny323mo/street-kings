extends SceneTree
## CR-120: the bar of a shot and the word about it stand beside him, never under the buttons or the stick. godot --headless --path game -s ../tests/shot_words.gd ; exit 1 on failure.
## W1 the bar, W2 the word, from everywhere on the court, for both hands, also while the camera is still on its way, three screens, both languages in turn. W3 each thing that is said fits on its plate. W5 (CR-156) while the picture moves on and he comes to the buttons, the word goes out of their way and does not jump. W6 (CR-157) the word of the coach and the word for practice lie beside the backboard. W4 the check can fail: on the right of him there would be a button in some of these places.
var fails := 0; var done := 0
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func under(r: Rect2, keep: Array) -> bool: return keep.any(func(q: Array) -> bool: return (q[0] as Vector2).clamp(r.position, r.end).distance_to(q[0]) < q[1] - 1.0)
func _go() -> void:
	SaveGame.path = "user://test_shot_words.json"; var touch := TouchControls.new(); var hud := Hud.new(); root.add_child(hud); root.add_child(touch); hud.touch = touch; touch.mode = "ball"; touch.visible = true; var left := 0; var right := 0; var would := 0; var n := 0; var words_left := 0
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 7, {"human": 0}); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); hud.run = run; hud.view = v; hud.show_timing = true; hud.set_process(false); var m := run.sim; var p := m.players[0]
	for sz: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = sz[0]; Kit.side = sz[1]; await process_frame
		for how: Array in [[false, false], [true, false], [false, true], [true, true]]:          # left-handed; the camera is late, so he may stand right beside the buttons
			var flip: bool = how[0]; touch.flip = flip; v.thumb = 0.0 if how[1] else -1.0 if flip else 1.0
			for at: Vector2 in [Vector2(6.9, 1.0), Vector2(6.6, 4.5), Vector2(4.5, 6.8), Vector2(0, 7.4), Vector2(-4.5, 6.8), Vector2(-6.6, 4.5), Vector2(-6.9, 1.0), Vector2(1.5, 2.0), Vector2(6.8, 8.4), Vector2(-6.8, 8.4)]:
				p.pos = at; p.vel = Vector2.ZERO; m.owner = 0; m.ball.pos = Vector3(at.x, 1.9, at.y); v.chars[0].position = Vector3(at.x, 0, at.y); for i in 40: v._camera(m.ball.pos, 1.0 / 12.0)
				hud.size = hud.get_viewport_rect().size; var keep := touch.taken(); var here := "%s %s %s" % [sz[0], ("left-handed " if flip else "") + ("late" if how[1] else ""), at]
				p.act = PlayerSim.Act.SHOT; p.t = 6; p.info = {}; hud.meter_tick = -99; hud.timing = {}; hud.queue_redraw(); await process_frame
				ok(hud.meter_box.size.x > 10.0 and Kit.safe(hud).grow(1.0).encloses(hud.meter_box) and not under(hud.meter_box, keep), "W1 the bar: " + here, str(hud.meter_box)); left += int(hud.meter_side < 0.0); right += int(hud.meter_side > 0.0)
				var there := hud.meter_box; there.position.x = v.cam.unproject_position(v.chars[0].position + Vector3(0, 1.1, 0)).x * 2.0 - there.end.x; would += int(hud.meter_side < 0.0 and (under(there, keep) or not Kit.safe(hud).encloses(there))); p.act = PlayerSim.Act.NONE
				for turn in 2:          # two of eight words and languages in every place, others in the next: a picture takes a tenth of a second in the queue of this machine
					n += 1; var lang: String = Tx.LANGS[n / 4 % 2]; Tx.set_lang(lang)
					for t: Array in [[[0, 0.0, 0.0, false], [1, -20.0, 0.9, false], [1, 20.0, 0.0, true], [2, 80.0, 0.0, false]][n % 4]]:
						hud.timing = {"t": 0.12, "tc": t[0], "ms": t[1], "c": t[2], "far": false, "weak": t[3]}; Kit.spy = []; hud.queue_redraw(); await process_frame; var said: Array = Kit.spy.filter(func(d: Dictionary) -> bool: return d.c == hud); Kit.spy = null; var plate: Rect2 = hud.said[-1]; words_left += int(hud.timing.side < 0.0)
						ok(not under(plate, keep) and Kit.safe(hud).grow(1.0).encloses(plate), "W2 the word: " + here, "%s %s %s" % [lang, t, plate]); var mine := said.filter(func(d: Dictionary) -> bool: return plate.grow(-2.0).has_point(d.r.get_center()))
						ok(mine.size() >= (1 if t[0] != 1 else 2) and mine.all(func(d: Dictionary) -> bool: return plate.encloses(d.r.grow_individual(0, -6, 0, -6)) and d.size >= Kit.SMALL), "W3 it fits: " + here, "%s %s" % [plate, mine.map(func(d: Dictionary) -> String: return "%s %s" % [d.s, d.r])])
				hud.timing = {}
	await _moving(hud, v, touch, p); _coach(hud, v)
	ok(left > 0 and right > left and would == left and words_left > 0, "W4 left only where the right has no room", "%d left, %d right, %d without room, %d words left" % [left, right, would, words_left]); print("shot_words: %d checks, %d failed; bar left %d, right %d; words left %d of %d" % [done, fails, left, right, words_left, n]); quit(1 if fails else 0)
## CR-156: 1.1 s of a word, the camera goes sideways and he comes from the middle to the buttons (or, for the left hand, to the other side).
func _moving(hud: Hud, v: MatchView, touch: TouchControls, p: PlayerSim) -> void:
	var old := 0; var pictures := 0; Tx.set_lang("zh")
	for sz: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = sz[0]; Kit.side = sz[1]; await process_frame
		for flip: bool in [false, true]:
			for deep: float in [3.0, 5.5, 7.5]:
				touch.flip = flip; p.pos = Vector2(0, deep); v.chars[0].position = Vector3(0, 0, deep); for i in 40: v._camera(Vector3(0, 1.9, deep), 1.0 / 12.0)
				hud.size = hud.get_viewport_rect().size; var keep := touch.taken(); var home := v.cam.position; var wide := hud.size.x; hud.timing = {"t": 0.0, "tc": 1, "ms": 20.0, "c": 0.9, "far": false, "weak": false}
				var hid := 0; var jump := 0.0; var last := Vector2.INF; var side := 0.0; var per := absf(v.cam.unproject_position(v.chars[0].position + Vector3(1, 0, 0)).x - v.cam.unproject_position(v.chars[0].position).x); var far := wide * 0.30 / per
				for i in 60:
					hud.timing.t = 0.05 + i / 60.0; v.cam.position = home + v.cam.global_basis.x * far * smoothstep(0.0, 1.0, i / 59.0) * (1.0 if flip else -1.0); hud.said.clear(); hud.queue_redraw(); await process_frame
					var plate: Rect2 = hud.said[-1]; var foot := v.cam.unproject_position(v.chars[0].position); pictures += 1; hid += int(under(plate, keep) or not Kit.safe(hud).grow(1.0).encloses(plate))
					if last != Vector2.INF: jump = maxf(jump, (plate.position - foot).distance_to(last))
					last = plate.position - foot; var tall := foot.y - v.cam.unproject_position(v.chars[0].position + Vector3(0, v.chars[0].height, 0)).y; var near := 26.0 + tall * 0.22; var o := foot - Vector2(0, tall * 0.78 + 14.0)
					if i == 0: side = hud._beside(o, near, plate.size)
					old += int(under(Rect2(o.x + near if side > 0.0 else o.x - near - plate.size.x, o.y - plate.size.y * 0.5, plate.size.x, plate.size.y), keep))
				ok(hid == 0, "W5 the word stays in sight: %s%s from %.1f m" % [sz[0], " left-handed" if flip else "", deep], "hidden in %d of 60 pictures" % hid); ok(jump < 90.0, "W5 it slides: %s%s from %.1f m" % [sz[0], " left-handed" if flip else "", deep], "%.0f points in one picture" % jump)
	hud.timing = {}; ok(old > 60, "W5 can fail", "chosen once, as before, it is under a button in %d of %d pictures" % [old, pictures]); print("W5: chosen once it would be hidden in %d of %d pictures" % [old, pictures])
## CR-157: how much of the backboard this lies on, from ten places on the court.
func _coach(hud: Hud, v: MatchView) -> void:
	var was := 0; var n := 0
	for sz: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = sz[0]; Kit.side = sz[1]; hud.size = hud.get_viewport_rect().size
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang); var lines: Array = Coach.STEPS.map(func(q: Dictionary) -> String: return Tx.s("coach.count", [9, 9, Tx.s("step." + q.id + "_touch"), 2, 3])); var longest := ""
			for q: String in lines: longest = q if Kit.width(q, 22) > Kit.width(longest, 22) else longest
			hud.hint = longest; var box := hud.hint_box(); var tip := hud.corner_box(Tx.s("practice.tip.touch")); var here := "%s %s" % [sz[0], lang]
			ok(Kit.safe(hud).encloses(box) and not box.intersects(hud.pause_rect()) and Kit.width(longest, 22) * 18.0 / 22.0 <= box.size.x - 50.0, "W6 the coach is read: " + here, str(box)); ok(Kit.safe(hud).encloses(tip) and not tip.intersects(hud.pause_rect()) and not tip.intersects(Rect2(hud.size.x / 2 - 120, Kit.safe(hud).position.y, 240, 46)), "W6 the tip has its corner: " + here, str(tip))
			for at: Vector2 in [Vector2(6.9, 1.0), Vector2(6.6, 4.5), Vector2(4.5, 6.8), Vector2(0, 7.4), Vector2(-4.5, 6.8), Vector2(-6.6, 4.5), Vector2(-6.9, 1.0), Vector2(1.5, 2.0), Vector2(6.8, 8.4), Vector2(-6.8, 8.4)]:
				v.chars[0].position = Vector3(at.x, 0, at.y); for i in 40: v._camera(Vector3(at.x, 1.9, at.y), 1.0 / 12.0)
				var a := v.cam.unproject_position(Vector3(-Court.BOARD_HW, Court.BOARD_Y1, Court.BOARD_Z)); var b := v.cam.unproject_position(Vector3(Court.BOARD_HW, Court.BOARD_Y0, Court.BOARD_Z)); var board := Rect2(a, Vector2.ZERO).expand(b); var part := func(r: Rect2) -> float: return r.intersection(board).get_area() / maxf(board.get_area(), 1.0)
				ok(part.call(box) < 0.1, "W6 the coach is not on the board: %s %s" % [here, at], "%.0f %% of it" % (100.0 * part.call(box))); ok(part.call(tip) < 0.1, "W6 the tip is not on the board: %s %s" % [here, at], "%.0f %% of it" % (100.0 * part.call(tip))); n += 1; was += int(part.call(Rect2(box.position + Vector2(0, 78), Vector2(box.size.x, 62))) > 0.4)
	hud.hint = ""; ok(was > 10, "W6 can fail", "78 points lower it was on the board in %d of %d" % [was, n]); print("W6: 78 points lower it is on more than 40 %% of the board in %d of %d places" % [was, n])
