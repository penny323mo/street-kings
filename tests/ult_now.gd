extends SceneTree
## CR-125: while his signature move runs the player is told what to do with it.
## godot --headless --path game -s ../tests/ult_now.gd
##   U1 six moves, two languages, touch, keys and pad, three screens: one line, whole, beside the scoreboard, with the time that is left
##   U2 it is there while the move runs and his side has the ball, and only then; no lesson speaks against it
##   U3 the button that is lit is the one the line speaks of
##   U5 an opponent's move: how one defends against it, only while his side has the ball; the line fits like the other
##   U6 the banner with its name opens and closes without a text of no size (CR-160)
##   U4 alone the gift is for himself: he is told to shoot, the next shot is the better one, and with that shot the move is over; the computer uses it too
var done := 0; var fails := 0
func ok(c: bool, what: String, more := "") -> void: done += 1; if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func _go() -> void:
	SaveGame.path = "user://test_ult_now.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true
	var main := Main.new(); root.add_child(main); await frames(3); main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 1, "court": "macau", "seed": 9, "first": 0, "rules": RuleSet.make("street")}); await frames(3)
	main.set_physics_process(false); main.run.process_mode = Node.PROCESS_MODE_DISABLED; main.input.set_process(false); var m := main.run.sim; var p := m.players[0]; var h := main.hud; var was: Dictionary = p.data
	m.phase = MatchSim.Phase.LIVE; m.owner = 0; m.offense = 0; m.cleared = true
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(2)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang)
			for c: Dictionary in Roster.LIST:
				var k: String = c.ult; p.data = c; p.ult = int(Ult.TICKS[k] * 0.6); var away: bool = Ult.SIDE.get(k, "off") == "def"; m.owner = 3 if away else 0; m.offense = int(away)          # what the defence uses is said in defence (CR-226)
				for dev: String in ["touch", "keys", "pad"]:
					h.device = dev; h.lesson = Rect2(); Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame; var say := UltNow.words(k, dev); var r: Rect2 = h.lesson; var seen: Array = (Kit.spy as Array).filter(func(q: Variant) -> bool: return Tips.lines(say, r.size.x - 92.0)[0] in str(q)); Kit.spy = null
					ok(not seen.is_empty() and r.size.x > 0.0 and Kit.safe(h).grow(1.0).encloses(r) and not r.intersects(h.pause_rect()) and r.end.x < h.size.x / 2.0, "U1 %s %s %s %s is not whole" % [sz, lang, dev, k], str(r))
					ok(Tips.lines(say, r.size.x - 92.0).all(func(l: String) -> bool: return Kit.width(l, 22) <= r.size.x - 92.0) and not say.contains("{") and not say.contains("now.") and not say.contains("touch."), "U1 %s %s %s: %s" % [lang, dev, k, say])
			p.ult = 0; m.owner = 3; m.offense = 1; var q := m.players[4]; var qd: Dictionary = q.data
			for c: Dictionary in Roster.LIST:          # U5
				var k: String = c.ult; q.data = c; q.ult = int(Ult.TICKS[k] * 0.6); var away: bool = Ult.SIDE.get(k, "off") == "def"; m.owner = 0 if away else 3; m.offense = int(not away); h.lesson = Rect2(); h.queue_redraw(); await process_frame; await process_frame; var say := Tx.s("foe." + k, [Roster.title(c.id)]); var r: Rect2 = h.lesson; var ls := Tips.lines(say, r.size.x - 92.0)
				ok(r.size.x > 0.0 and Kit.safe(h).grow(1.0).encloses(r) and r.end.x < h.size.x / 2.0 and ls.size() <= 2 and ls.all(func(l: String) -> bool: return Kit.width(l, 22 if ls.size() == 1 else 17) <= r.size.x - 92.0) and not say.contains("foe."), "U5 %s %s %s is not whole" % [sz, lang, k], "%s %s" % [r, ls])
			q.data = qd; q.ult = 60; m.owner = 0; m.offense = 0; ok(UltNow.foe(m, p) == null, "U5 said while we have the ball"); m.owner = 3; m.offense = 1; ok(UltNow.foe(m, p) == q, "U5 not said while they have it"); q.ult = 0; ok(UltNow.foe(m, p) == null, "U5 said after it has ended"); q.data = qd; m.owner = 0; m.offense = 0
	Tx.set_lang("zh"); root.size = Vector2i(1558, 720); await frames(2); var least := 99; var drawn := 0          # U6
	for i in 96:
		h.cut = {"t": 0.95 * i / 96.0, "d": 0.95, "text": Tx.s("ult.phantom"), "sub": "阿樂", "col": Color.WHITE}; Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame
		for q: Dictionary in Kit.spy: least = mini(least, q.size); drawn += int(q.s == Tx.s("ult.phantom"))
		Kit.spy = null
	h.cut = {}; ok(drawn > 60, "U6 the banner was drawn", str(drawn)); ok(least >= 1, "U6 a text of no size: the engine reports an error", str(least))
	for c: Dictionary in Roster.LIST:          # U2, U3
		var side: String = Ult.SIDE.get(c.ult, "off")
		if side != "off":          # CR-226: said while the others have the ball (one of them at both ends); with the ball it lights no button of its own
			p.data = c; p.ult = 100; m.phase = MatchSim.Phase.LIVE; m.owner = 3; m.offense = 1; ok(UltNow.on(m, p) and UltNow.best(m, p) == "", "U2 %s runs in defence and nothing is said" % c.ult); m.owner = 0; m.offense = 0; ok(UltNow.on(m, p) == (side == "any"), "U2 %s with the ball" % c.ult)
			m.owner = 3; m.offense = 1; m.phase = MatchSim.Phase.DEAD; ok(not UltNow.on(m, p), "U2 %s: said between two plays" % c.ult); m.phase = MatchSim.Phase.LIVE; p.ult = 0; ok(not UltNow.on(m, p), "U2 %s: said after it has ended" % c.ult)
			if side == "def": continue
		var k: String = c.ult; p.data = c; p.ult = 100; m.phase = MatchSim.Phase.LIVE; m.owner = 0; m.offense = 0; ok(UltNow.on(m, p), "U2 %s runs and nothing is said" % k)
		m.owner = 1; ok(UltNow.on(m, p) and UltNow.best(m, p) == "", "U2 %s: a team-mate has the ball: said, no button lit" % k); m.owner = 3; m.offense = 1; ok(UltNow.on(m, p) == (side == "any"), "U2 %s: said on defence" % k); m.owner = 0; m.offense = 0; p.ult = 0; ok(not UltNow.on(m, p), "U2 %s: said after it has ended" % k); p.ult = 100
		m.phase = MatchSim.Phase.DEAD; ok(not UltNow.on(m, p), "U2 %s: said between two plays" % k); m.phase = MatchSim.Phase.LIVE
		p.pos = Vector2(0, 6.0); p.act = PlayerSim.Act.NONE; for o in m.opp_team(0): o.pos = p.pos + Vector2(0.6 * (o.id - 4), -1.6)
		main.touch.mode = "ball"; main.touch.finish = ""; main.touch.oop = false; var b := Advice.best(m, p, main.touch); var want: String = {"skill": "skill", "shoot": "shoot", "sprint": "sprint", "pass": "pass", "dunk": "sprint"}[UltNow.SAY[k][0]]
		ok(b == want, "U3 %s: the line speaks of %s, %s is lit" % [k, want, b]); main.touch.finish = "dunk"; ok(Advice.best(m, p, main.touch) == "shoot", "U3 %s: at the ring it is the finish" % k); main.touch.finish = ""
	p.data = was; p.ult = 200; var t := main.tips; t.rest = 0.0; t.now = {}; t.told.clear(); main.touch.look.best = "shoot"; main.touch.mode = "ball"
	for i in 120: main._teach(1.0 / 60.0)
	ok(t.now.is_empty(), "U2 a lesson speaks while the move runs", str(t.now)); p.ult = 0; for i in 120: main._teach(1.0 / 60.0)
	ok(not t.now.is_empty(), "U2 and after it the lessons go on")
	main.to_menu(); await frames(2); main.start_match({"kind": "quick", "home": ["chiu"], "away": ["mika"], "level": 1, "court": "macau", "rules": RuleSet.make("street")}); await frames(3); m = main.run.sim; m.phase = MatchSim.Phase.LIVE; m.owner = 0; m.offense = 0; m.players[0].ult = 100; var a := m.players[0]
	ok(m.n == 1 and UltNow.on(m, a) and UltNow.what(m, a) == "alone" and not "傳" in UltNow.words("alone", "touch"), "U4 alone he is told to pass")
	main.run.process_mode = Node.PROCESS_MODE_DISABLED; main.set_physics_process(false)
	for team in 2:          # his own, and the one the computer plays
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var L := [Roster.by_id("chiu"), Roster.by_id("mika")]; if team == 1: L.reverse()
		run.start([L[0]], [L[1]], [2, 2], 11); var s := run.sim; var c := s.players[team]; var seen := {}; run.happened.connect(func(e: Dictionary) -> void: if e.get("who", -1) == team and e.type in ["ULT", "MARKED", "SHOT", "ULT_END"]: seen[e.type] = seen.get(e.type, 0) + 1; if e.type == "ULT": seen.erase("SHOT"))
		for i in 60 * 150:
			if c.ult == 0 and c.energy < Ult.FULL and not seen.has("ULT"): c.energy = Ult.FULL
			run.tick(); if seen.has("ULT_END"): break
		ok(seen.has("ULT") and seen.has("MARKED") and seen.has("ULT_END"), "U4 team %d: the computer uses it one on one" % team, str(seen)); ok(c.ult == 0 and c.mark == 0 or not seen.has("SHOT"), "U4 team %d: after the shot it is over" % team, "%d %d %s" % [c.ult, c.mark, seen]); run.free()
	main.queue_free(); await frames(3); print("ult_now: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
