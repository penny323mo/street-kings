extends SceneTree
## CR-127: while a signature move of football runs, the player is told what to do with it, or how one defends against it.
## godot --headless --path game -s ../tests/fb_now.gd
##   F1 his own: fourteen lines, two languages, touch, keys and pad, three screens: whole, beside the scoreboard in the place of the lessons, with the time that is left
##   F2 an opponent's: twelve lines, the same, with his face
##   F3 it is there when it is of use and only then: his side has the ball (iron: also when it has not); nothing alone, without mates or in an exercise without shots; what a dribbler, a passer and a man of iron can do only while he has the ball himself
##   F4 the button that is lit is the one the line speaks of, and never one it warns of
##   F5 no lesson speaks at the same time and none counts as told; the camera knows the place; a pass between them does not make it blink
##   F6 the lines are true: the rules they speak of are asked
var MEN: Array = Roster.LIST.map(FbRoster.of)          # with what they are in football
var done := 0; var fails := 0
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func has(kind: String) -> Dictionary: return MEN.filter(func(c: Dictionary) -> bool: return c.fb.ult == kind)[0]
## The ball at the foot of one man, everybody somewhere sensible.
func give(m: FbSim, i: int) -> void:
	m.phase = FbSim.Phase.LIVE; m.owner = i; m.last_touch = i; m.passing = {}; m.shot = {}; m.ball.pos = Vector3(m.players[i].pos.x + 0.4 * FbPitch.ahead(m.players[i].team), FbPitch.R, m.players[i].pos.y); m.ball.vel = Vector3.ZERO; m.fresh()
func sim(home: int, away: int) -> FbSim:
	var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); var L := Roster.LIST; var lv := []; for i in home + away: lv.append(2)
	r.start(L.slice(0, home), L.slice(3, 3 + away), lv, 5, {"time": 60.0, "free": away == 0}); var m := r.sim; r.set_meta("keep", m); m.phase = FbSim.Phase.LIVE; return m
func _go() -> void:
	SaveGame.path = "user://test_fb_now.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true
	await _match(); await _alone(); _when(); _true_(); print("fb_now: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
func _match() -> void:
	var main := Main.new(); root.add_child(main); await frames(3)
	main.start_match({"sport": "football", "kind": "football", "home": ["lok", "rocco", "chiu"], "away": ["mika", "imani", "bao"], "level": 1, "mate_level": 1, "pitch": "tapseac", "seed": 7}); await frames(5)
	var f: FbMatch = main.fb; var m := f.run.sim; var h := f.hud; var me := m.players[0]; var was := me.data; var q := m.players[4]; var wq := q.data; f.set_process(false); f.run.set_physics_process(false); f.input.set_process(false); f.touch.set_process(false); h.set_process(false); f.tips.now = {}
	me.pos = Vector2(2, 0); q.pos = Vector2(4, 1)
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(2)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang)
			for dev: String in ["touch", "keys", "pad"]:
				h.device = dev; f.touch.visible = dev == "touch"
				for k: String in FbNow.SAY:          # F1
					if k == "lone": continue          # _alone
					me.data = has({"win": "iron", "air": "sky"}.get(k, k)); me.ult = 200; give(m, 0 if not k in ["win", "air", "shadow", "net", "gate"] else 1 if k == "air" else 4); h.said = {}          # CR-226: three are for the side without the ball
					ok(FbNow.mine(m, me) == k, "F1 %s is not what is said" % k, FbNow.mine(m, me)); await _look(h, FbNow.words(k, dev), "F1 %s %s %s %s" % [sz, lang, dev, k])
				me.ult = 0; me.data = was
				for c: Dictionary in MEN:          # F2
					q.data = c; q.ult = 200; give(m, 4 if FbUlt.side(q) != "def" else 0); h.said = {}; ok(FbNow.foe(m, me) == q, "F2 %s: nothing about it" % c.fb.ult); await _look(h, FbNow.against(c.fb.ult, Roster.title(c.id), dev), "F2 %s %s %s %s" % [sz, lang, dev, c.fb.ult])
				q.ult = 0; q.data = wq
	Tx.set_lang("zh"); root.size = Vector2i(844, 390); h.device = "touch"; f.touch.visible = true; await frames(2)
	# F5
	var t := f.tips; me.data = has("bend"); me.ult = 300; give(m, 0); t.rest = 0.0; t.now = {}; t.told.clear(); me.pos = Vector2(FbPitch.HALF_L - 5.0, 0.0); give(m, 0); ok(FbInput.best(m, 0) == "shoot", "F5 the button is lit", FbInput.best(m, 0))
	for i in 120: f._teach(1.0 / 60.0)
	ok(t.now.is_empty() and t.told.is_empty(), "F5 a lesson speaks while the move runs", "%s %s" % [t.now, t.told]); h.queue_redraw(); await frames(2); f._process(1.0 / 60.0); ok(f.view.cam.strip.y > f.view.cam.strip.x, "F5 the camera does not know the plate is there", str(f.view.cam.strip))
	m.owner = -1; m.last_touch = 3; m.passing = {}; h._process(0.1); h.queue_redraw(); await frames(2); ok(h.lesson.size.x > 0.0, "F5 it blinks"); h._process(0.5); h.queue_redraw(); await frames(2); ok(h.lesson.size.x <= 0.0 and h.said.is_empty(), "F5 it stays when it is of no more use")
	give(m, 4); q.ult = 100; q.data = has("iron"); h.queue_redraw(); await frames(2); ok(h.said.get("k", "") == "iron", "F5 his iron: nothing is said", str(h.said.get("k", ""))); m.owner = -1; m.ball.pos = Vector3(me.pos.x + 1.0, FbPitch.R, me.pos.y); h.queue_redraw(); await frames(2); ok(FbInput.role(m, 0) == "loose" and h.said.is_empty(), "F5 he has lost the ball: a button is named that is not there"); q.ult = 0; q.data = wq
	me.ult = 0; give(m, 0)
	for i in 120: f._teach(1.0 / 60.0)
	ok(not t.now.is_empty(), "F5 after it the lessons go on"); me.data = was; main.leave(); await frames(3); main.queue_free(); await frames(3)
## KI-100: one against one the tide has other lines, his own and theirs; and an exercise in which a move can do nothing does not offer the button.
func _alone() -> void:
	var main := Main.new(); root.add_child(main); await frames(3)
	main.start_match({"sport": "football", "kind": "football", "home": ["chiu"], "away": ["imani"], "level": 1, "mate_level": 1, "pitch": "tapseac", "seed": 7}); await frames(5)
	var f: FbMatch = main.fb; var m := f.run.sim; var h := f.hud; var me := m.players[0]; var q := m.players[1]; f.set_process(false); f.run.set_physics_process(false); f.input.set_process(false); f.touch.set_process(false); h.set_process(false); if f.tips != null: f.tips.now = {}
	ok(FbNow.key(m, me) == "lone" and FbNow.key(m, q) != "lone", "F1 one against one: which line")
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(2)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang)
			for dev: String in ["touch", "keys", "pad"]:
				h.device = dev; f.touch.visible = dev == "touch"; me.pos = Vector2(2, 0); q.pos = Vector2(4, 1)
				me.ult = 200; give(m, 0); h.said = {}; ok(FbNow.mine(m, me) == "lone" and FbInput.best(m, 0) == "shoot", "F1 the tide alone: %s, lit %s" % [FbNow.mine(m, me), FbInput.best(m, 0)]); await _look(h, FbNow.words("lone", dev), "F1 %s %s %s lone" % [sz, lang, dev]); me.ult = 0
				for c: Dictionary in MEN: if c.fb.ult == "tide": q.data = c; q.ult = 200; give(m, 1); h.said = {}; ok(FbNow.foe(m, me) == q, "F2 the tide alone: nothing about it"); await _look(h, FbNow.against("lone", Roster.title(c.id), dev), "F2 %s %s %s lone" % [sz, lang, dev]); q.ult = 0
	Tx.set_lang("zh"); root.size = Vector2i(844, 390); h.device = "touch"; f.touch.visible = true; main.leave(); await frames(3)
	for d: Dictionary in FbDrill.LIST:
		for c: Dictionary in MEN:
			if c.id != "chiu" and c.id != "rocco": continue
			main.start_match(FbDrill.cfg(d.id, c.id, "tapseac")); await frames(4); f = main.fb; var no: bool = c.fb.ult in FbDrill.IDLE[d.id]; f.run.sim.players[0].energy = 100.0; f.touch.visible = true; f.input.device = "touch"; f._process(1.0 / 60.0)
			var it := FbIntent.new(); f.touch.fresh.ult = true; f.input.fill(it); ok(f.touch.idle == no and (f.touch.label("ult") == "") == no and it.ult == not no, "F3 %s in %s: the button of the move is there, or not" % [c.fb.ult, d.id], "%s %s %s" % [f.touch.idle, f.touch.label("ult"), it.ult]); main.leave(); await frames(3)
	main.queue_free(); await frames(3)
func _look(h: FbHud, say: String, what: String) -> void:
	h.lesson = Rect2(); Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame; var drawn: Array = Kit.spy.map(func(d: Dictionary) -> String: return d.s); Kit.spy = null; var r := h.lesson; var s := Kit.safe(h); var ls := Tips.lines(say, r.size.x - 92.0); var big := 22 if ls.size() == 1 else 17
	ok(r.size.x > 0.0 and s.grow(1.0).encloses(r) and not r.intersects(h.pause_rect()) and not r.intersects(Rect2(h.size.x / 2 - 268.0, s.position.y, 536.0, 50.0)), what + ": its place", str(r))
	ok(ls.size() <= 2 and ls.all(func(l: String) -> bool: return l in drawn and Kit.width(l, big) <= r.size.x - 92.0) and not say.contains("{") and not say.contains("now.") and not say.contains("foe.") and not say.contains("b."), what + ": the line", "%s %s" % [r.size.x - 92.0, ls.map(func(l: String) -> String: return "%s %.0f" % [l, Kit.width(l, big)])])
func _when() -> void:
	var m := sim(3, 3); var me := m.players[0]; var q := m.players[3]; var r := m.players[4]
	for c: Dictionary in MEN:          # F3, F4: his own
		var k: String = c.fb.ult; me.data = c; if FbUlt.side(me) == "def": continue          # below
		 me.pos = Vector2(FbPitch.HALF_L - 6.0, 0.0); q.pos = me.pos + Vector2(1.0, 0.6); r.pos = Vector2(-4, 0); give(m, 0); me.ult = 0; ok(FbNow.mine(m, me) == "", "F3 %s: said before it runs" % k); me.ult = 100
		ok(FbNow.mine(m, me) == k and FbInput.best(m, 0) == FbNow.LIT[k], "F4 %s: the line speaks of %s, lit is %s" % [k, FbNow.LIT[k], FbInput.best(m, 0)]); m.phase = FbSim.Phase.GOAL; ok(FbNow.mine(m, me) == "", "F3 %s: said while the ball is dead" % k); give(m, 0)
		if k in ["bend", "quake", "still"]: ok(FbNow.mine(m, me, true) == "" and FbInput.best(m, 0, true) != "shoot", "F3 %s: he is told to shoot where nobody shoots" % k, FbInput.best(m, 0, true))
		give(m, 4); ok(FbNow.mine(m, me) == ("win" if k == "iron" else "glide" if k == "glide" else ""), "F3 %s: the others have the ball" % k, FbNow.mine(m, me)); me.ult = 0
	me.data = has("iron"); me.ult = 100; r.pos = me.pos + Vector2(1.0, 0.0); give(m, 4); m.ball.pos = Vector3(me.pos.x + 0.8, FbPitch.R, me.pos.y); ok(FbInput.best(m, 0) == "shoot", "F4 iron without the ball: the tackle is lit", FbInput.best(m, 0)); me.ult = 0
	for k: String in ["shadow", "net", "gate"]:          # CR-226: of the defence. His own: only while they have the ball, and the button of the line when he is near enough. Theirs: only while we have it, and never the button it warns of
		me.data = has(k); me.ult = 100; r.pos = me.pos + Vector2(1.0, 0.0); give(m, 4); m.ball.pos = Vector3(me.pos.x + 0.8, FbPitch.R, me.pos.y); if k == "net": r.charge = 0.5; me.face = FbPitch.yaw(Vector2.RIGHT)
		ok(FbNow.mine(m, me) == k and FbInput.best(m, 0) == FbNow.LIT[k], "F4 %s: the line speaks of %s, lit is %s" % [k, FbNow.LIT[k], FbInput.best(m, 0)]); r.charge = 0.0; m.phase = FbSim.Phase.GOAL; ok(FbNow.mine(m, me) == "", "F3 %s: said while the ball is dead" % k); give(m, 0); ok(FbNow.mine(m, me) == "", "F3 %s: said while we have the ball" % k); me.ult = 0; me.data = MEN[0]
		r.data = has(k); r.ult = 100; q.pos = Vector2(-4, 3); r.pos = me.pos + Vector2(1.0, 0.0)
		for by: int in [0, 1]: give(m, by); ok(FbNow.foe(m, me) == r, "F3 %s of theirs: nothing is said while %d has the ball" % [k, by]); var on := FbInput.best(m, 0); ok(on == "" or by == 1 or on in FbNow.ANSWER[k], "F4 %s of theirs: %s is lit" % [k, on])
		give(m, 4); ok(FbNow.foe(m, me) == null, "F3 %s of theirs: said while they have the ball themselves" % k); r.ult = 0
	for c: Dictionary in MEN:          # theirs
		var k: String = c.fb.ult; r.data = c; if FbUlt.side(r) == "def": continue
		 r.ult = 100; q.pos = Vector2(-4, 3); r.pos = me.pos + Vector2(1.0, 0.0); give(m, 4); m.ball.pos = Vector3(me.pos.x + 0.9, FbPitch.R, me.pos.y); var lit := FbInput.best(m, 0); ok(FbNow.foe(m, me) == r, "F3 %s of theirs: nothing is said" % k)
		ok(lit == {"phantom": "skill", "iron": "pass", "comet": "skill"}.get(k, "shoot"), "F4 %s of theirs, a metre away: %s is lit" % [k, lit]); r.pos = me.pos + Vector2(2.6, 0.0); give(m, 4); m.ball.pos = Vector3(me.pos.x + 2.6, FbPitch.R, me.pos.y); lit = FbInput.best(m, 0); ok(lit in ["", {"tackle": "shoot", "slide": "pass", "jockey": "skill"}.get(FbNow.FOE[k][0], FbNow.FOE[k][0])], "F4 %s of theirs, further away: the line speaks of %s, %s is lit" % [k, FbNow.FOE[k][0], lit]); give(m, 3); ok((FbNow.foe(m, me) != null) == (k in ["bend", "quake", "sky", "comet", "glide"]), "F3 %s of theirs, another one has the ball" % k); give(m, 0); ok(FbNow.foe(m, me) == null, "F3 %s of theirs: said while we have the ball" % k); r.ult = 0
	var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); var L := Roster.LIST; run.start(L.slice(0, 3), L.slice(3, 6), [2, 2, 2, 2, 2, 2], 21, {"time": 300.0, "target": 0}); var g := run.sim; var up := 0; var on := 0; var bad := []
	for t in 14400:          # F4 in a match, each of the twelve in turn, his own and one of theirs
		if t % 600 == 0: g.players[0].data = MEN[t / 1200 % 12]; g.players[3 + t / 600 % 3].data = MEN[(t / 600 + 2) % 12]
		for i: int in [0, 3 + t / 600 % 3]: g.players[i].ult = 100 if (i == 0) == (t / 600 % 2 == 0) else 0
		run.tick(); var k := FbNow.mine(g, g.players[0]); var o := FbNow.foe(g, g.players[0]); if k == "" and o == null: continue
		var lit := FbInput.best(g, 0); up += 1; on += int(lit != ""); if lit != "" and not lit in ([FbNow.LIT[k], "shoot"] if k != "" else FbNow.ANSWER[o.data.fb.ult]): bad.append([t, k if k != "" else "their " + o.data.fb.ult, lit])
	print("     a match of 240 s: a line in %d ticks, a button lit in %d of them" % [up, on]); ok(up > 1500 and on > 300 and bad.is_empty(), "F4 in a match another button is lit than the line speaks of", "%d of %d, %s" % [bad.size(), up, bad.slice(0, 5)])
	m = sim(1, 0); me = m.players[0]; me.ult = 100          # alone before the goal
	for c: Dictionary in MEN: me.data = c; give(m, 0); ok((FbNow.mine(m, me) != "") == (c.fb.ult in ["bend", "quake", "sky", "tide", "still", "comet", "glide"]), "F3 %s alone before the goal: %s" % [c.fb.ult, FbNow.mine(m, me)])
	m = sim(1, 1); me = m.players[0]; q = m.players[1]          # one against one
	for c: Dictionary in MEN:
		me.data = c; me.ult = 100; give(m, 0 if FbUlt.side(me) != "def" else 1); ok(FbNow.mine(m, me) == ("lone" if c.fb.ult == "tide" else c.fb.ult), "F3 %s one on one: %s" % [c.fb.ult, FbNow.mine(m, me)]); me.ult = 0; q.data = c; q.ult = 100; give(m, 1 if FbUlt.side(q) != "def" else 0); ok(FbNow.foe(m, me) == q, "F3 %s of his one on one" % c.fb.ult); q.ult = 0
func _true_() -> void:
	var m := sim(3, 3); var a := m.players[0]; var o := m.players[3]; a.pos = Vector2(0, 0); o.pos = Vector2(1.2, 0); a.data = has("phantom"); give(m, 0); var move := FbSkill.K.STEP_OVER; var odd := func() -> float: return FbSkill.odds(a, o, move)
	a.ult = 0; var plain: float = odd.call(); a.ult = 100; var runs: float = odd.call(); ok(runs > plain + 0.05, "F6 phantom: he beats men more easily", "%.2f %.2f" % [plain, runs]); o.stance = true; var stands: float = odd.call(); o.stance = false; o.start(FbPlayer.Act.TACKLE, 25, {}); var lunges: float = odd.call(); o.finish(); ok(stands < runs and lunges >= runs, "F6 phantom: standing in front of him helps, a leg stretched out does not", "%.2f %.2f %.2f" % [stands, runs, lunges])
	a.ult = 100
	for k: String in ["bend", "sky", "tide", "quake", "iron"]:
		a.data = has(k); match k:
			"bend": ok(FbUlt.stray(a, FbPlayer.Act.SHOT) < 0.5 and FbUlt.curl(m, a, a.pos, Vector2.RIGHT, 0.0) != 0.0, "F6 bend: true, and round the man")
			"sky": ok(FbUlt.pace(a) > 1.0 and FbUlt.stray(a, FbPlayer.Act.VOLLEY) < 0.5 and FbUlt.force(a, FbPlayer.Act.HEADER) > 1.0, "F6 sky: quicker, and clean in the air")
			"tide": ok(FbUlt.stray(a, FbPlayer.Act.PASS) < 0.5 and FbUlt.force(a, FbPlayer.Act.PASS) > 1.0, "F6 tide: true and quick passes")
			"quake": ok(FbUlt.force(a, FbPlayer.Act.SHOT) > 1.1, "F6 quake: harder")
			"iron": ok(FbUlt.tackle(a, o) > 0.2 and FbUlt.tackle(o, a) < -0.2 and FbUlt.weight(a) > 1.5 and FbUlt.firm(a), "F6 iron: he wins it, and stands")
	a.data = has("tide"); var y := sim(1, 1); y.players[0].data = a.data; y.players[0].ult = 100; ok(FbUlt.lone(y, y.players[0]) and not FbUlt.lone(m, a) and FbUlt.stray(a, FbPlayer.Act.SHOT, true) < 0.5 and FbUlt.stray(a, FbPlayer.Act.SHOT) == 1.0, "F6 tide: alone it is his shot that is true")
	o.pos = Vector2(0.9, 0); var close := m.pressure(a); o.pos = Vector2(5, 0); ok(close > 0.5 and m.pressure(a) == 0.0, "F6 bend, sky: who is close bothers him", "%.2f" % close)
	var won := {"TACKLE": 0, "SLIDE": 0}          # iron: on his feet he is hard to rob, a slide goes for the ball
	for how: String in won:
		for sd in 40:
			var x := sim(1, 1); var c := x.players[0]; var d := x.players[1]; x.rng.seed = 900 + sd; c.data = has("iron"); c.ult = 300; x.arrange([Vector2(0, 0), Vector2(1.45, 0.25)], Vector2(0.35, 0.0), 0); x.owner = 0; x.last_touch = 0; var it: Array[FbIntent] = [FbIntent.new(), FbIntent.new()]; it[1].move = Vector2(-1, 0)
			for t in 40:
				it[1].tackle = how == "TACKLE" and t == 1; it[1].slide = how == "SLIDE" and t == 1; x.step(it)
				if x.events.any(func(e: Dictionary) -> bool: return e.type == "STEAL" and e.id == 1): won[how] += 1; break
				x.events.clear()
	ok(won.SLIDE > won.TACKLE, "F6 iron: a slide gets the ball more often than a standing tackle", str(won)); print("     iron, 40 tries each: ", won)
