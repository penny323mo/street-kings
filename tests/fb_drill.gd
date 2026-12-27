extends SceneTree
## Football skill training and one against one (CR-062). godot --headless --path game -s ../tests/fb_drill.gd ; exit 1 on failure.
## D1 everybody in place. D2 an exercise ends by itself and adds up. D3 the judgements. D4 stars, points and what a file may say. D5 one against one. D6 through the menus. D7 standing still brings no star, and a better player does better (SIMULATED).
## "-- 40 attack 3" prints how the computer does at that level in 40 rounds, and decides nothing.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void: Versus.off = true; SaveGame.path = "user://test_fb_drill.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame

## One exercise played by the computer at a level; -1: by somebody who does nothing. Returns [drill, ticks].
func play(id: String, me: String, lv: int, seed_: int, each := Callable(), why := {}) -> Array:
	seed(seed_); var c := FbDrill.cfg(id, me, "areia"); var r := FbRunner.new(); var levels := [lv]; for i in c.home.size() + c.away.size() - 1: levels.append(FbDrill.LEVEL)
	r.start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), levels, seed_, {"free": true, "target": 0, "time": 0.0, "human": 0 if lv < 0 else -1}); var d := FbDrill.new(); d.begin(r, id, seed_); d.judged.connect(func(good: bool, w: String) -> void: var x := w if good or w != "goal" else "conceded"; why[x] = int(why.get(x, 0)) + 1); var n := 0
	while not d.over and n < 60 * 120:
		if each.is_valid(): each.call(r.sim, d)
		r.tick(); n += 1
	r.before_tick = Callable(); r.free(); return [d, n]

func _table(n: int, id: String, lv: int) -> void:
	var sum := 0.0; var st := [0, 0, 0, 0]; var t := 0.0; var why := {}
	for i in n:
		var q := play(id, Roster.LIST[i % 6].id, lv, 9000 + i * 7, Callable(), why); var d: FbDrill = q[0]; sum += d.score; st[FbDrill.stars(id, d.score)] += 1; t += q[1] / 60.0
	print("%-7s level %d  mean %.2f  stars 0/1/2/3 %s  %.0f s  %s" % [id, lv, sum / n, str(st), t / n, str(why)]); quit()

func _go() -> void:
	var u := OS.get_cmdline_user_args(); if u.size() == 3: _table(int(u[0]), u[1], int(u[2])); return
	_places(); _judge(); _stars(); _duels(); _better(); await _menus()
	print("fb_drill: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))

func _places() -> void:
	for k: Dictionary in FbDrill.LIST:
		var seen := {"live": true, "near": INF, "out": 0, "new": 0, "kick": 0}; var last := [-1]
		var each := func(s: FbSim, d: FbDrill) -> void:
			if s.phase == FbSim.Phase.KICKOFF: seen.kick += 1
			if s.began == last[0]: return
			last[0] = s.began; seen.new += 1; seen.live = seen.live and s.phase == FbSim.Phase.LIVE
			for p in s.players:
				if p.pos != FbPitch.clamp_in(p.pos): seen.out += 1
				for o in s.players: if o.id < p.id: seen.near = minf(seen.near, o.pos.distance_to(p.pos))
		var r := play(k.id, "lok", 2, 41, each); var d: FbDrill = r[0]
		ok(seen.live and seen.kick == 0, "D1 it goes on at once, without a kick-off", k.id); ok(seen.out == 0 and seen.near > 1.5, "D1 nobody outside or inside another " + k.id, "%.2f" % seen.near)
		ok(d.over and r[1] <= ((k.time * maxi(k.tries, 1)) + 1.2 * (maxi(k.tries, 30) + 1)) * 60, "D2 it ends by itself " + k.id, "%d ticks" % r[1]); ok(d.marks.size() == k.tries and (k.tries == 0 or d.score == d.marks.count(true)), "D2 the marks add up " + k.id, str(d.marks))
		ok(k.tries == 0 or seen.new == k.tries, "D2 as many new places as tries " + k.id, str(seen.new))
		var twice := play(k.id, "lok", 2, 41); ok(twice[1] == r[1] and twice[0].score == d.score, "D2 the same seed gives the same exercise " + k.id)

## The judge alone: the simulation is put into a state, not played.
func _judge() -> void:
	var made := []; var set_up := func(id: String) -> FbDrill:
		var c := FbDrill.cfg(id, "lok", "areia"); var r := FbRunner.new(); made.append(r); r.start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), [2, 2, 2, 2, 2], 5, {"free": true, "target": 0, "time": 0.0}); var d := FbDrill.new(); d.begin(r, id, 5); return d
	for q: Array in [["finish", 0, true], ["attack", 0, true], ["attack", 1, false], ["defend", 1, false], ["defend", 0, true]]:
		var d: FbDrill = set_up.call(q[0]); d.hear({"type": "GOAL", "team": q[1]}); d.step(); ok(d.marks == ([q[2]] as Array[bool]), "D3 a goal by %d in %s" % [q[1], q[0]], str(d.marks))
	for q: Array in [["attack", 1, false], ["defend", 0, true]]:
		var d: FbDrill = set_up.call(q[0]); d.sim.owner = 0 if q[1] == 0 else 1
		for i in FbDrill.HELD - 1: d.step()
		ok(d.marks.is_empty(), "D3 a touch is not possession " + q[0]); d.step(); ok(d.marks == ([q[2]] as Array[bool]), "D3 the ball changed hands in " + q[0], str(d.marks))
	for q: Array in [["finish", false], ["attack", false], ["defend", true]]:
		var d: FbDrill = set_up.call(q[0])
		for i in roundi(d.k.time * 60.0) - 1: d.step()
		ok(d.marks.is_empty(), "D3 there is time until the last tick " + q[0]); d.step(); ok(d.marks == ([q[1]] as Array[bool]), "D3 time is up in " + q[0], str(d.marks))
	var f: FbDrill = set_up.call("finish"); f.sim.owner = 0; f.sim.ball.place(Vector2(FbPitch.HALF_L - FbPitch.AREA - 0.1, 0.0)); f.step(); ok(f.marks.is_empty(), "D3 up to the painted area one may carry it"); f.sim.ball.place(Vector2(FbPitch.HALF_L - FbPitch.AREA + 0.1, 0.0)); f.step(); ok(f.marks == ([false] as Array[bool]), "D3 into it does not count")
	var p: FbDrill = set_up.call("keep"); p.sim.players[0].stats.completed += 3; p.sim.players[1].stats.completed += 5; p.step(); ok(p.score == 3, "D3 only passes of one's own count", str(p.score))
	var l := p.left; p.sim.owner = 3; for i in FbDrill.HELD: p.step()
	ok(p.wait > 0 and not p.over and p.left < l, "D3 a lost ball sets them up again, the time goes on"); for i in FbDrill.GAP: p.step()
	ok(p.wait == 0 and p.sim.owner == -1 and p.score == 3, "D3 with the passes so far")
	for r: FbRunner in made: r.before_tick = Callable(); r.free()

func _stars() -> void:
	SaveGame.load_all(); var D := FbCareer.d(); var before: Dictionary = SaveGame.data.duplicate(true)
	for k: Dictionary in FbDrill.LIST: ok(k.stars[0] > 0 and k.stars[0] < k.stars[1] and k.stars[1] < k.stars[2] and (k.tries == 0 or k.stars[2] <= k.tries), "D4 the stars can be reached one after another " + k.id); ok(range(3).all(func(i: int) -> bool: return FbDrill.stars(k.id, k.stars[i]) == i + 1 and FbDrill.stars(k.id, k.stars[i] - 1) == i or k.stars[i] - 1 == (k.stars[i - 1] if i > 0 else -1)), "D4 thresholds " + k.id)
	var s: Array = FbDrill.by_id("finish").stars; var a := FbDrill.settle("finish", s[1], "mika"); ok(a.stars == 2 and a.points == 2 and FbCareer.sheet("mika").points == 2 and a.record, "D4 two stars, two points", str(a))
	a = FbDrill.settle("finish", s[1], "lok"); ok(a.points == 0 and FbCareer.sheet("lok").points == 0 and not a.record, "D4 the same stars bring nothing again", str(a)); a = FbDrill.settle("finish", s[2], "lok"); ok(a.points == 1 and FbCareer.sheet("lok").points == 1, "D4 only the new one", str(a)); a = FbDrill.settle("finish", 0, "lok"); ok(a.stars == 0 and int(D.drill.finish) == 3 and int(D.best.finish) == s[2], "D4 a bad day takes nothing away")
	D.chars["bao"] = {"points": 0, "earned": FbCareer.GROW_TOTAL, "up": {}}; a = FbDrill.settle("attack", 6, "bao"); ok(a.stars == 3 and a.points == 0, "D4 nobody grows past the limit", str(a)); D.chars.erase("bao")
	ok(D.totals == before.fb.totals and D.feats == before.fb.feats, "D4 the records do not know of it"); for k: String in before: if k != "fb": ok(JSON.stringify(before[k]) == JSON.stringify(SaveGame.data[k]), "D4 basketball is left alone", k)
	SaveGame.store(); var held := JSON.stringify(SaveGame.data.fb.drill, "", true); SaveGame.load_all(); ok(JSON.stringify(SaveGame.data.fb.drill, "", true) == held and int(FbCareer.d().best.finish) == s[2], "D4 it is kept", held)
	var bad := FbCareer.mend({"totals": {"games": 4}, "drill": {"finish": 9, "keep": 2, "fly": 1, "attack": "x"}, "best": 7, "duel": {"rocco": 3, "nobody": 2, "bao": 99}}, ["lok"]); ok(bad.drill == {"keep": 2} and bad.best == {} and bad.duel == {"rocco": 3} and bad.totals.games == 4, "D4 what is broken goes, the rest stays", str([bad.drill, bad.best, bad.duel]))
	var old := FbCareer.mend({"totals": {"games": 4}}, ["lok"]); ok(old.drill == {} and old.best == {} and old.duel == {}, "D4 a file from before training opens")

func _duels() -> void:
	var goals := 0
	for i in 5:
		var r := FbRunner.new(); r.start([Roster.LIST[i]].map(func(c: Dictionary) -> Dictionary: return Roster.by_id(c.id)), [Roster.by_id(Roster.LIST[i + 1].id)], [i, i], 60 + i, {"time": 120.0, "target": 3}); var n := 0
		while r.sim.phase != FbSim.Phase.OVER and n < 60 * 400: r.tick(); n += 1
		ok(r.sim.phase == FbSim.Phase.OVER and r.sim.players.size() == 2, "D5 one against one comes to an end, level %d" % i, str(n)); goals += r.sim.score[0] + r.sim.score[1]; r.free()
	ok(goals >= 5, "D5 with goals", str(goals)); var D := FbCareer.d(); var t: Dictionary = D.totals.duplicate(); var p: int = FbCareer.sheet("chiu").points
	var c := {"kind": "duel", "home": ["chiu"], "away": ["rocco"], "level": 2}; var res := {"won": true, "score": [3, 0], "mvp": 0, "kept": [10, 5], "stats": [{"goals": 3}]}
	var got: Array = FbCareer.settle(c, res); ok(got.size() == 3 and got.filter(func(x: Array) -> bool: return x[0] == Tx.s("line.cheer")).size() == 1 and SaveGame.data.cheers.got.has("rocco"), "D5 what it brought, his cheer among it (CR-131)", str(got)); ok(int(D.duel.rocco) == 3 and FbCareer.sheet("chiu").points == p + 1, "D5 whom one has beaten, and at which level", str(D.duel)); ok(FbCareer.settle(c, res).is_empty() and FbCareer.sheet("chiu").points == p + 1, "D5 once"); res.won = false; c.level = 4; ok(FbCareer.settle(c, res).is_empty() and int(D.duel.rocco) == 3, "D5 not for a defeat"); ok(D.totals == t and D.feats.is_empty(), "D5 the records do not know of it", str(D.feats))

func _better() -> void:
	for k: Dictionary in FbDrill.LIST:
		var idle := 0.0; for i in 6: idle += play(k.id, Roster.LIST[i].id, -1, 500 + i)[0].score / 6.0
		ok(idle < k.stars[0], "D7 who does nothing gets no star in " + k.id, "%.2f" % idle)
	for id: String in ["finish", "defend"]:
		var sum := [0, 0]; for i in 12: for q in 2: sum[q] += play(id, Roster.LIST[i % 6].id, [0, 4][q], 300 + i)[0].score
		ok(sum[1] > sum[0], "D7 the best level does better than the lowest in " + id, str(sum))

func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String) -> void: var b := _find(main.screens, l); ok(b != null and not b.disabled, "D6 button " + l, main.screens.current); if b: b.pressed.emit(); await frames()
func _menus() -> void:
	SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(); main.screens.go("fb_hub"); await frames(); await press(FbText.s("hub.train")); ok(main.screens.current == "fb_train", "D6 the page of training")
	for l: String in Tx.LANGS:                                  # CR-106: what is drawn is what is played, and it can be read
		SaveGame.data.settings.lang = l; main.apply_settings(); FbCareer.d().drill = {"finish": 3, "attack": 1}; FbCareer.d().best = {"finish": 12, "keep": 14}; main.screens.go("fb_train"); await frames()
		for k: Dictionary in FbDrill.LIST:
			var b := _find(main.screens, FbText.s("dr." + k.id)) as DrillTile; var p: Dictionary = DrillTile.PLANS[k.id]; ok(b != null and b.fits() and b.plan == k.id and b.need == k.stars and b.stars == int({"finish": 3, "attack": 1}.get(k.id, 0)), "D6 the tile of %s: its stars, and room for its words (%s)" % [k.id, l])
			var lines := DrillTile.broken(b.about, b.say(), b.text_w()); ok("".join(lines).replace(" ", "") == b.about.replace(" ", "") and Array(lines).all(func(q: String) -> bool: return Kit.width(q, b.say(), Kit.body) <= b.text_w()) and (l != "zh" or range(lines.size()).all(func(j: int) -> bool: return not lines[j].trim_suffix("。").contains("。"))), "D6 all of it, within the tile; in Chinese no sentence begins at the end of a line (%s %s)" % [k.id, l], str(lines))
			ok(1 + p.get("mates", []).size() == k.home and p.get("foes", []).size() == k.away, "D6 as many men on the board as in the exercise " + k.id)
	SaveGame.data.settings.lang = "zh"; main.apply_settings(); FbCareer.d().drill = {}; FbCareer.d().best = {}
	for k: Dictionary in FbDrill.LIST:
		main.screens.go("fb_train"); await frames(); await press(FbText.s("dr." + k.id)); ok(main.fb != null and main.fb.drill != null and main.fb.drill.k.id == k.id and main.fb.run.human == 0 and main.fb.run.sim.players.size() == k.home + k.away, "D6 it starts " + k.id)
		main.pause(); await frames(1); main.resume(); await frames(); main.fb.run.human = -1; var n := 0
		while not main.fb.drill.over and n < 60 * 120: main.fb.run.hold = 0; main.fb.run.tick(); n += 1
		await frames(); main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results" and main.screens.ctx.drill.stars == FbDrill.stars(k.id, main.screens.ctx.n), "D6 the result " + k.id, main.screens.current)
	await press(FbText.s("tr.again")); ok(main.fb != null and main.fb.drill != null and main.fb.drill.marks.is_empty(), "D6 once more"); main.leave(); await frames(); main.screens.go("fb_train"); await frames(); main.screens.back(); await frames(); ok(main.screens.current == "fb_hub", "D6 back")
	var g: int = FbCareer.d().totals.games; await press(FbText.s("hub.duel")); await press(FbText.s("setup.start")); ok(main.fb != null and main.fb.run.sim.players.size() == 2 and main.fb.drill == null, "D6 one against one starts"); main.fb.run.human = -1; var m := 0
	while main.fb.run.sim.phase != FbSim.Phase.OVER and m < 60 * 400: main.fb.run.hold = 0; main.fb.run.tick(); m += 1
	main.fb.run.human = 0; main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results" and FbCareer.d().totals.games == g, "D6 its result, outside the records"); await press(FbText.s("duel.back")); ok(main.screens.current == "fb_duel", "D6 back to the choice", main.screens.current); ok(Engine.time_scale == 1.0, "D6 at the ordinary speed")
