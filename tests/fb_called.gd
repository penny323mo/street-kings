extends SceneTree
## CR-083: five crews to beat and the matches that begin half way. godot --headless --path game -s ../tests/fb_called.gd [-- rate from=0 to=18 n=60 seed=8300] ; exit 1 on failure.
## Without rate: A1 who plays, A2 how it begins and that it ends, A3 stars and points, A4 what stays out of the records, A5 saves, A8 an ordinary match is the same, A9 the pages. With rate: A6 and A7, how often a computer of level 3 does it, and somebody who stands still.
var bad := 0; var n := 0; var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func same(a: Variant, b: Variant) -> bool: return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
func frames(k := 3) -> void: for i in k: await process_frame
func _initialize() -> void: Versus.off = true; _go.call_deferred()
func arg(k: String, d: int) -> int:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return int(a.get_slice("=", 1))
	return d
func _go() -> void:
	SaveGame.path = "user://test_fb_called_%d.json" % OS.get_process_id(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
	if "rate" in OS.get_cmdline_user_args(): _rate()
	else: _who(); _begin(); _stars(); _saves(); _as_before(); await _pages()
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("fb_called: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func twin(id: String) -> String: return id if id != MyPlayer.ID else MyPlayer.look()

func _who() -> void:
	var wrong := []; var me: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id) + [MyPlayer.ID]
	for d: Dictionary in FbCalled.CREWS + FbCalled.SITS + FbCalled.GAMES:
		for m: String in me:
			var c := FbCalled.cfg(d.id, m, 1); var all := {}; for i: String in c.home + c.away: all[twin(i)] = 1
			if c.home[0] != m or all.size() != c.home.size() + c.away.size() or c.away.size() != 3 or c.home.size() != int(d.get("home", 3)): wrong.append([d.id, m, c.home, c.away])
	ok(wrong.is_empty(), "A1 nobody is there twice and I come first", str(wrong)); ok(me.all(func(m: String) -> bool: return FbCalled.crew("gate", m).size() == 3 and FbCalled.crew("gate", m) == FbCalled.crew("gate", m)), "A1 a crew is always the same one")
	for d: Dictionary in FbCalled.CREWS: ok(FbStage.PITCHES.has(d.pitch) and d.lv in range(5), "A1 they have a ground " + d.id, d.pitch)

func start(c: Dictionary, seed_: int, lv := -1) -> FbRunner:
	var r := FbRunner.new(); var o := {"time": float(c.time), "target": int(c.target)}; o.merge(c.get("start", {})); var levels := []
	for i in c.home.size(): levels.append(int(c.mate_level) if i > 0 or lv < 0 else lv)
	for i in c.away.size(): levels.append(int(c.level))
	r.start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), levels, seed_, o); return r
func _begin() -> void:
	for d: Dictionary in FbCalled.SITS + FbCalled.CREWS:
		for step in 3 if not FbCalled.is_crew(d.id) else 1:
			var c := FbCalled.cfg(d.id, Roster.LIST[step].id, step); var r := start(c, 830 + step); var s := r.sim; var q: Dictionary = c.get("start", {}); var near := INF
			for a in s.players: for b in s.players: if a.id < b.id: near = minf(near, a.pos.distance_to(b.pos))
			ok(s.score == q.get("score", [0, 0]) and absf(s.clock - float(d.time)) < 0.01 and s.golden == q.get("golden", false) and s.players.size() == c.home.size() + 3 and (not q.has("first") or s.starts == int(q.first)) and near >= 0.8, "A2 it begins as it says %s %d" % [d.id, step + 1], "%s, %.0f s, nearest two %.2f m" % [s.score, s.clock, near])
			var t := 0; var out := 0
			while s.phase != FbSim.Phase.OVER and t < 60 * 420:
				r.tick(); t += 1; for p in s.players: out += int(not is_finite(p.pos.x + p.pos.y) or absf(p.pos.x) > FbPitch.HALF_L + 1.0 or absf(p.pos.y) > FbPitch.HALF_W + 1.0)
			ok(s.phase == FbSim.Phase.OVER and out == 0 and s.winner in [0, 1], "A2 and comes to an end", "%d ticks, %s, %s" % [t, s.score, s.over_reason]); r.free()
	var r := start(FbCalled.cfg("thirty", "lok"), 3); r.sim.phase = FbSim.Phase.LIVE; r.sim.clock = 0.0; r.sim.circle = -1; r.sim._full_time(); ok(r.sim.phase == FbSim.Phase.OVER and r.sim.winner == 1 and not r.sim.golden, "A2 a draw after thirty seconds is a defeat", r.sim.over_reason); r.free()

func res(a: int, b: int, more := {}) -> Dictionary:
	var s := {}; for k: String in FbCareer.FROM_STATS: s[k] = int(more.get(k, 0))
	return {"score": [a, b], "won": a > b, "mvp": 1, "kept": [500, 600] if not more.has("kept") else more.kept, "gold": false, "stats": [s]}
func _stars() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); FbCareer.d(); var early := FbCalled.SITS.filter(func(d: Dictionary) -> bool: return d.get("waits", false))
	for d: Dictionary in early: FbCareer.settle(FbCalled.cfg(d.id, "lok"), res(4, 3)); ok(not FbCalled.open(d.id) and not d in FbCalled.sits() and FbCalled.total() == 0 and FbCareer.sheet("lok").points == 0, "A6 what is not good enough yet is neither played nor paid: " + d.id)
	ok(FbCalled.sits().size() + early.size() == FbCalled.SITS.size() and FbCalled.sits().size() >= 4, "A6 the others are there", str(FbCalled.sits().size())); var before := SaveGame.data.duplicate(true)
	ok(FbCalled.open("hold", 0) and not FbCalled.open("hold", 1) and not FbCalled.open("crown"), "A3 one begins with the first step, the last crew does not answer yet")
	FbCareer.settle(FbCalled.cfg("hold", "lok", 1), res(3, 2)); ok(FbCalled.stars("hold") == 0, "A3 no step can be left out"); FbCareer.settle(FbCalled.cfg("hold", "lok", 0), res(2, 3)); ok(FbCalled.stars("hold") == 0 and FbCareer.sheet("lok").points == 0, "A3 a defeat brings nothing")
	for k in 3: FbCareer.settle(FbCalled.cfg("hold", "lok", k), res(3, 2, {"goals": 3})); ok(FbCalled.stars("hold") == k + 1 and FbCareer.sheet("lok").points == k + 1, "A3 step %d: a star and a point" % (k + 1))
	for k in 3: FbCareer.settle(FbCalled.cfg("hold", "mika", k), res(3, 2, {"goals": 3}))
	ok(FbCalled.stars("hold") == 3 and FbCareer.sheet("mika").points == 0, "A3 the same star brings nothing again"); var now := SaveGame.data.duplicate(true)
	for k: String in ["totals", "feats", "league", "season", "past", "duel", "drill", "best"]: ok(same(now.fb[k], before.fb[k]), "A4 a situation is not in the records: " + k)
	before.erase("fb"); now.erase("fb"); ok(same(before, now), "A4 basketball is as it was")
	var c := FbCalled.cfg("quick", "chiu"); FbCareer.settle(c, res(3, 2)); ok(FbCalled.stars("quick") == 1 and FbCareer.d().totals.games == 1 and FbCareer.d().totals.wins == 1, "A4 a crew is a match like any other"); FbCareer.settle(c, res(3, 1)); ok(FbCalled.stars("quick") == 2, "A3 by two goals, two stars")
	FbCareer.settle(c, res(3, 2, {"tackles": 1, "interceptions": 1})); ok(FbCalled.stars("quick") == 3, "A3 with what they do not like, three"); FbCareer.settle(c, res(3, 2)); ok(FbCalled.stars("quick") == 3, "A3 stars are not lost again"); var g: int = FbCareer.sheet("chiu").earned; ok(g == 3 + 2 * 4, "A3 points: one a star, two a win", str(g))
	for q: Array in [["gate", res(2, 0), 3], ["gate", res(2, 1), 1], ["guns", res(3, 2, {"goals": 2}), 3], ["guns", res(3, 1, {"goals": 1}), 2], ["weave", res(3, 2, {"kept": [601, 600]}), 3], ["weave", res(3, 2), 1], ["crown", res(5, 4, {"goals": 1, "assists": 2}), 3], ["crown", res(5, 3), 2], ["crown", res(4, 5, {"goals": 4}), 0]]: ok(FbCalled.earned(FbCalled.cfg(q[0], "lok"), q[1]) == q[2], "A3 judged right %s %d" % [q[0], q[2]])
	ok(not FbCalled.open("crown"), "A3 the last crew waits"); for i: String in ["gate", "guns", "weave"]: FbCareer.settle(FbCalled.cfg(i, "bao"), res(3, 2))
	ok(FbCalled.open("crown"), "A3 and answers when the four are beaten"); ok(FbCareer.stars() == FbCalled.total() + FbCareer.d().feats.size() and FbCalled.total() == 3 + 3 + 3, "A3 the stars count with the others", str(FbCalled.total()))
	FbCareer.d().chars["bao"] = {"points": FbCareer.GROW_TOTAL, "earned": FbCareer.GROW_TOTAL, "up": {}}; FbCareer.settle(FbCalled.cfg("tie", "bao"), res(4, 3)); ok(FbCareer.sheet("bao").points == FbCareer.GROW_TOTAL and FbCalled.stars("tie") == 1, "A3 nobody grows past the limit")

func _saves() -> void:
	var a: Dictionary = SaveGame.decode(SaveGame.encode(SaveGame.data)).data; var b: Dictionary = SaveGame.decode(SaveGame.encode(a)).data; ok(same(a.fb, SaveGame.data.fb) and same(a, b), "A5 saving again and again changes nothing")
	ok(FbCareer.mend({"totals": {"games": 4}}, ["lok"]).called == {}, "A5 a file from before this opens"); var m := FbCareer.mend({"totals": {"games": 4}, "drill": {"keep": 2}, "called": {"quick": 3, "nobody": 2, "chase": 9, "tie": "x", "gate": 1}}, ["lok"])
	ok(m.called == {"quick": 3, "gate": 1} and m.totals.games == 4 and m.drill == {"keep": 2}, "A5 only what is broken goes", str(m.called)); ok(FbCareer.mend({"totals": {}, "called": [1]}, ["lok"]).called == {}, "A5 and nothing of the wrong kind stays")

## What these numbers have to be was computed on code without CR-083, five matches of three against three: every place and the ball at every tick. Taken from alpha.20 first (1879394210, 3262958077, 4183141868, 4115169027, 3953109198; passed); since levels 2 and 3 are weaker on purpose (CR-072 part 4), from 4e7977e, which has those levels and nothing of CR-083. Played with FbAI.apart off: that team-mates make room for each other is a change on purpose (CR-086, 7).
## Changed once more on 2026-12-28: 5c655fe (CR-204, CR-205: crosses are met in the air, no long shot from the kick-off) plays football differently on purpose. The commit before it still gave the old numbers (3989401344, 1411843570, 773941296, 2335277276, 2056149548), with everything about called-out matches in it, so nothing else had crept in; it gives these, and so does the code with free kicks (CR-223).
const BEFORE := [767110327, 2404520463, 1013286569, 1690946752, 2461326648]
func _as_before() -> void:
	var L := Roster.LIST; var got := []
	for k in 5:
		var r := FbRunner.new(); r.start([L[k], L[(k + 1) % 6], L[(k + 2) % 6]], [L[(k + 3) % 6], L[(k + 4) % 6], L[(k + 5) % 6]], [k, 2, 2, k, 2, 2], 4400 + k, {"time": 60.0, "target": 3}); r.ai.apart = false; var h := 17; var t := 0
		while r.sim.phase != FbSim.Phase.OVER and t < 60 * 200: r.tick(); t += 1; h = hash([h, r.sim.ball.pos, r.sim.players.map(func(p: FbPlayer) -> Vector2: return p.pos)])
		got.append(h); r.free()
	ok(got == BEFORE, "A8 an ordinary match is the same at every tick", str(got))

func _find(q: Node, l: String) -> SlantButton:
	if q is SlantButton and q.label.begins_with(l) and not q.is_queued_for_deletion() and q.is_visible_in_tree(): return q
	for c in q.get_children(): var r := _find(c, l); if r: return r
	return null
func _label(t: String, q: Node = null) -> Label:
	if q == null: q = main.screens
	if q is Label and q.text == t and not q.is_queued_for_deletion() and q.is_visible_in_tree(): return q
	for c in q.get_children(): var r := _label(t, c); if r: return r
	return null
func press(l: String) -> void:
	var b := _find(main.screens, l); ok(b != null and not b.disabled, "A9 button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func _pages() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(); main.screens.go("fb_hub"); await frames(); await press(FbText.s("hub.called")); ok(main.screens.current == "fb_called", "A9 the page")
	var shut := _find(main.screens, FbText.s("ca.crown")); ok(shut != null and shut.disabled, "A9 the last crew cannot be pressed yet")
	main.screens.call_id = "crown"; main.screens.go("fb_called"); await frames(); shut = _find(main.screens, FbText.s("ca.crown")); var on := _find(main.screens, FbText.s("ca.quick")); ok(not shut.on and on.on and _label(FbText.s("ca_t.quick")) != null, "A9 one that is shut is neither marked nor described")
	for l: String in Tx.LANGS:                                  # what is to be done and what the stars ask for do not run into each other, nor into the button
		SaveGame.data.settings.lang = l; main.apply_settings(); FbCareer.d().called = {"quick": 1, "gate": 1, "guns": 1, "weave": 1}
		for d: Dictionary in FbCalled.CREWS + FbCalled.sits() + FbCalled.GAMES:
			main.screens.call_id = d.id; main.screens.go("fb_called"); await frames(); var t := _label(FbText.s("ca_t." + d.id)); var st := _label(FbText.s("ca_s." + str(d.get("third", "sit")))); var go := _find(main.screens, FbText.s("setup.start"))
			ok(t != null and st != null and t.get_global_rect().end.y <= st.global_position.y and not st.get_global_rect().intersects(go.get_global_rect()), "A9 the lines of %s stand apart (%s)" % [d.id, l], "" if t == null or st == null else "%s %s" % [t.get_global_rect(), st.get_global_rect()])
			var b := _find(main.screens, FbText.s("ca." + d.id)) as MomentTile; var g: Array = d.get("start", {}).get("score", [0, 0]); ok(b != null and b.fits() and b.stars == FbCalled.stars(d.id) and (b.who == FbCalled.crew(d.id, SaveGame.data.last.me) if FbCalled.is_crew(d.id) else [b.home, b.away] == g and b.time == MomentTile.clock(d.time) and b.first == int(d.start.get("first", -1))), "CR-105 the tile of %s shows who or what one meets (%s)" % [d.id, l])
			var at_: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c.has_meta("place") and not c.is_queued_for_deletion()).map(func(c: Node) -> String: return c.get_meta("place")); ok(at_ == ["fb_" + (str(d.pitch) if FbCalled.is_crew(d.id) else str(main.screens._pitch()))], "CR-105 %s: the picture of its own pitch, or of the one where it is played (CR-169)" % d.id, str(at_))
	SaveGame.data.settings.lang = "zh"; main.apply_settings(); FbCareer.d().called = {}; main.screens.call_id = "quick"
	main.screens.go("fb_called"); await frames(); await press(FbText.s("ca.sits")); ok(FbCalled.SITS.all(func(d: Dictionary) -> bool: return (_find(main.screens, FbText.s("ca." + d.id)) != null) == (d in FbCalled.sits())), "A9 the page shows what can be played and nothing else"); main.screens.call_id = "quick"
	for d: Dictionary in [FbCalled.CREWS[1], FbCalled.SITS[1]]:
		var crew := FbCalled.is_crew(d.id); main.screens.go("fb_called"); await frames(); await press(FbText.s("ca.crews" if crew else "ca.sits")); await press(FbText.s("ca." + d.id)); await press(FbText.s("setup.start"))
		ok(main.fb != null and main.fb.run.sim.players.size() == (6 if crew else 5) and main.fb.run.human == 0 and main.fb.run.sim.score == d.get("start", {}).get("score", [0, 0]) and main.fb.hud.tip == FbText.s("ca_t." + d.id), "A9 it starts and says what is to be done " + d.id)
		var s := main.fb.run.sim; var games: int = FbCareer.d().totals.games; s.score = [2, 0]; s._over("goals"); main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results" and FbCalled.stars(d.id) > 0 and FbCareer.d().totals.games == games + int(crew), "A9 its result " + d.id, str(main.screens.ctx.get("lines")))
		await press(FbText.s("again" if crew else "ca.next")); ok(main.fb != null and main.fb.cfg.called == d.id and int(main.fb.cfg.get("step", 1)) == 1, "A9 and on from there"); main.leave(); await frames()
	main.screens.go("fb_called"); await frames(); main.screens.back(); await frames(); ok(main.screens.current == "fb_hub", "A9 and back", main.screens.current); main.queue_free(); await frames()

## A6, A7. Every situation at every step: a computer of level 3 in the place of the player, and one who stands still.
func _rate() -> void:
	var N := arg("n", 60); var s0 := arg("seed", 8300)
	for j in range(arg("from", 0), arg("to", 18)):
		var d: Dictionary = FbCalled.SITS[j / 3]; var step := j % 3
		for still in [false, true] if step == 0 else [false]:
			var won := 0
			for i in N:
				seed(s0 * 1000 + j * 100 + i); var c := FbCalled.cfg(d.id, Roster.LIST[i % 6].id, step); var r := start(c, s0 * 1000 + j * 100 + i, 3); var t := 0
				if still: r.human = 0; r.ai.human = 0
				while r.sim.phase != FbSim.Phase.OVER and t < 60 * 420: r.tick(); t += 1
				won += int(r.sim.winner == 0); r.free()
			print("rate %s step %d %s %d of %d" % [d.id, step + 1, "still" if still else "plays", won, N])
