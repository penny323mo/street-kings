extends SceneTree
## CR-084: the computer knows how much time is left, and six matches that are taken over near their end. godot --headless --path game -s ../tests/last_seconds.gd [-- clock lv=2 ahead=0 n=60 | rate from=0 to=18 n=60 seed=8400] ; exit 1 on failure.
## With clock: A1 a shot before the horn, A2 a three when only a three helps, A3 who is ahead keeps it. With nothing: A4 the rest of a match as before, A5 the situations, A6 stars and records, A7 saves, A10 the pages. With rate: A8 and A9, how often a computer of level 3 does it, and somebody who stands still.
var bad := 0; var n := 0; var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func same(a: Variant, b: Variant) -> bool: return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
func frames(k := 3) -> void: for i in k: await process_frame
func _initialize() -> void: _go.call_deferred()
func arg(k: String, d: int) -> int:
	for a in OS.get_cmdline_user_args(): if a.begins_with(k + "="): return int(a.get_slice("=", 1))
	return d
func _go() -> void:
	SaveGame.path = "user://test_last_seconds_%d.json" % OS.get_process_id(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
	if "rate" in OS.get_cmdline_user_args(): _rate()
	elif "clock" in OS.get_cmdline_user_args(): _clock(arg("lv", 2))
	elif "called" in OS.get_cmdline_user_args(): _called()
	else: _as_before(); _called(); _begin(); _stars(); _saves(); await _pages()
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("last_seconds: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))

func teams(k: int) -> Array: var L := Roster.LIST; return [[L[k % 6], L[(k + 1 + k / 6 % 2) % 6], L[(k + 3) % 6]], [L[(k + 2 - k / 6 % 2) % 6], L[(k + 4) % 6], L[(k + 5) % 6]]]
func start(home: Array, away: Array, levels: Array, seed_: int, more: Dictionary, r := RuleSet.make("street")) -> MatchRunner:
	var o := RuleSet.opts(r); o.merge(more, true); var m := MatchRunner.new(); m.start(home, away, levels, seed_, o); return m
func over(r: MatchRunner) -> bool: return r.sim.phase == MatchSim.Phase.OVER

## Our ball, `secs` left, ahead by `by`: how often we shoot before the horn, how many of those are threes, how often we win, how often it goes to overtime.
func close(lv: int, by: int, secs: float, count: int, old := []) -> Dictionary:          # old: the teams that play as before
	AIOffense.no_clock = old; var got := {"shot": 0, "three": 0, "all": 0, "won": 0, "over": 0}
	for i in count:
		var w := teams(i); var r := start(w[0], w[1], [lv, lv, lv, lv, lv, lv], 7100 + i, {"score": [14 + by, 14], "first": 0}, RuleSet.make("street", {"time": secs})); var mine := []; var need := []; var gap := [by]; var t := 0          # gap: before this tick, for a dunk counts in the tick it is made
		r.happened.connect(func(e: Dictionary) -> void:
			if e.type in ["SHOT", "DUNK"] and not r.sim.overtime and r.sim.players[e.by].team == 0:
				mine.append(e.pts); if gap[0] == by: need.append(int(e.pts) == 3)
				if "why" in OS.get_cmdline_user_args() and by == -3 and gap[0] == by and int(e.pts) == 2: print("  two: match %d, %.1f s left, score %s, %s from %.1f m, %s" % [i, r.sim.clock, r.sim.score, e.type, float(e.d), "before" if old.size() else "now"]))
		while not over(r) and not r.sim.overtime and t < 60 * 240: gap[0] = r.sim.score[0] - r.sim.score[1]; r.tick(); t += 1
		got.all += need.size(); got.three += need.count(true)          # shots while it is still as far as it was
		got.shot += int(not mine.is_empty()); got.over += int(r.sim.overtime); got.won += int(over(r) and r.sim.winner == 0); r.free()
	AIOffense.no_clock = []; return got
func _clock(lv: int) -> void:
	var N := arg("n", 60)
	if arg("ahead", 0) == 0:
		var a := 0; var b := 0
		for by: int in [0, -1, -2]: a += int(close(lv, by, 8.0, N).shot); b += int(close(lv, by, 8.0, N, [0, 1]).shot)
		ok(a >= 0.85 * 3 * N, "A1 level %d, eight seconds, level or behind: a shot before the horn" % lv, "%.0f %% of %d (before: %.0f %%)" % [100.0 * a / (3 * N), 3 * N, 100.0 * b / (3 * N)])
		var c := close(lv, -3, 8.0, N); var d := close(lv, -3, 8.0, N, [0, 1]); ok(c.three >= 0.75 * c.all and c.all > 0, "A2 level %d, three behind: threes" % lv, "%d of %d shots (before: %d of %d)" % [c.three, c.all, d.three, d.all])
	else:
		N *= 2; var e := close(lv, 1, 10.0, N); var f := close(lv, 1, 10.0, N, [0]); var g := close(lv, 1, 10.0, N, [0, 1])
		ok(e.won >= f.won, "A3 level %d, one ahead with the ball: who knows the time wins no less often than who does not, against the same opponents" % lv, "%d and %d of %d, %d and %d overtimes (when nobody knew: %d, %d)" % [e.won, f.won, N, e.over, f.over, g.won, g.over])

## One ahead, five and a half seconds left (all three levels have noticed), a team-mate has the ball, nobody is near him and I stand free: when I call for it I get it, when I do not he keeps it.
func _called() -> void:
	for lv: int in [1, 2, 4]:
		var got := [0, 0]
		for i in 40:
			var w := teams(i / 2); var r := start(w[0], w[1], [lv, lv, lv, lv, lv, lv], 7400 + i / 2, {"score": [15, 14], "first": 0, "human": 0}, RuleSet.make("street", {"time": 30.0})); var m := r.sim; var t := 0; var sent := [false]
			while (m.bstate == MatchSim.B.DEAD or m.phase != MatchSim.Phase.LIVE) and t < 600: r.tick(); t += 1
			var at := [Vector2(3.4, 6.6), Vector2(-3.2, 6.4), Vector2(-6.4, 3.2), Vector2(2.0, 3.4), Vector2(-1.7, 3.2), Vector2(-4.6, 2.3)]
			for k in 6: var p := m.players[k]; p.pos = at[k]; p.was = at[k]; p.vel = Vector2.ZERO; p.act = PlayerSim.Act.NONE; p.face = Court.yaw(-p.pos)
			BallPlay.give(m, m.players[1]); m.ball.pos = BallPlay.hold_point(m.players[1]); m.cleared = true; m.clock = 5.5; m.shot_clock = 12.0
			r.happened.connect(func(e: Dictionary) -> void: if e.type == "PASS" and e.who == 1 and e.to == 0: sent[0] = true)
			for k in 80:
				if i % 2: m.players[0].calling = maxi(m.players[0].calling, 2)
				r.tick()
			got[i % 2] += int(sent[0]); r.free()
		ok(got[1] >= 16 and got[1] > got[0], "A12 level %d, one ahead: who calls for the ball gets it" % lv, "%d of 20 (without a call %d)" % [got[1], got[0]])
## Every place and the ball at every tick for as long as more than twelve seconds are left, first taken from 1.1.0-alpha.20 and taken anew from 1.1.0-alpha.78, after the rules and the computer had changed on purpose (CR-221, 222, 227, 230), and once more after the touch of ball and ring was reckoned anew (CR-235). It says that the last seconds change nothing before them; it does not say that a match is what it was in alpha.20.
const BEFORE := [529067068, 4279185987, 59485104, 3579451281, 1517670439]
func _as_before() -> void:
	var got := []; var last := []
	for k in 5:
		var w := teams(k); var r := start(w[0], w[1], [k, 2, 2, k, 2, 2], 4600 + k, {}, RuleSet.make("street", {"time": 60.0 if k < 4 else 180.0, "target": 0 if k < 4 else 3})); var h := 17; var t := 0
		while not over(r) and t < 60 * 300 and (r.sim.clock >= 12.0 or r.sim.overtime): r.tick(); t += 1; h = hash([h, r.sim.ball.pos, r.sim.players.map(func(p: PlayerSim) -> Vector2: return p.pos)])
		got.append(h); last.append(over(r)); r.free()
	ok(got == BEFORE and last[4], "A4 a match is the same at every tick until twelve seconds are left", str(got, last))

func _begin() -> void:
	for d: Dictionary in Clutch.SITS:
		for step in 3:
			var c := Clutch.cfg(d.id, Roster.LIST[step].id, step); var r := begin(c, 850 + step); var s := r.sim; var g: bool = d.start.get("golden", false); var who := {}; for i: String in c.home + c.away: who[i] = 1
			ok(s.score == d.start.score and s.offense == int(d.start.first) and s.overtime == g and (g or absf(s.clock - float(d.secs)) < 0.01) and s.target == 21 and who.size() == 6 and c.home[0] == Roster.LIST[step].id and c.level == Clutch.STEPS[step], "A5 it begins as it says %s %d" % [d.id, step + 1], "%s, %.0f s, %d has it" % [s.score, s.clock, s.offense])
			var t := 0; var out := 0
			while not over(r) and t < 60 * 420: r.tick(); t += 1; for p in s.players: out += int(not is_finite(p.pos.x + p.pos.y) or p.pos.length() > 30.0)
			var again := r.rec.sim_at(r.rec.ticks); ok(over(r) and out == 0 and s.winner in [0, 1] and again.state_hash() == s.state_hash(), "A5 it comes to an end and the recording is the same match", "%d ticks, %s, %s" % [t, s.score, s.over_reason]); r.free()
	var me := Clutch.cfg("last", MyPlayer.ID, 0); ok(me.home[0] == MyPlayer.ID and not MyPlayer.look() in me.home + me.away, "A5 nobody is there twice, my own player neither")
func begin(c: Dictionary, seed_: int, lv := -1, human := -1) -> MatchRunner:
	var levels := []; for i in 3: levels.append(int(c.mate_level) if i > 0 or lv < 0 else lv)
	for i in 3: levels.append(int(c.level))
	var o: Dictionary = c.start.duplicate(true); o["human"] = human; return start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), levels, seed_, o, c.rules)

func _stars() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var before := SaveGame.data.duplicate(true)
	ok(Clutch.open("two", 0) and not Clutch.open("two", 1), "A6 one begins with the first step"); Clutch.settle(Clutch.cfg("two", "lok", 1), true); ok(Clutch.stars("two") == 0, "A6 no step can be left out")
	Clutch.settle(Clutch.cfg("two", "lok", 0), false); ok(Clutch.stars("two") == 0 and Career.sheet("lok").points == 0, "A6 a defeat brings nothing")
	for k in 3: Clutch.settle(Clutch.cfg("two", "lok", k), true); ok(Clutch.stars("two") == k + 1 and Career.sheet("lok").points == k + 1, "A6 step %d: a star and a point" % (k + 1))
	for k in 3: Clutch.settle(Clutch.cfg("two", "mika", k), true)
	Clutch.settle(Clutch.cfg("two", "lok", 0), false); ok(Clutch.stars("two") == 3 and Career.sheet("mika").points == 0, "A6 the same star brings nothing again, and none is lost")
	Career.put("bao", {"points": 0, "earned": Career.GROW_TOTAL, "up": {}}); Clutch.settle(Clutch.cfg("last", "bao", 0), true); ok(Career.sheet("bao").points == 0 and Career.sheet("bao").earned == Career.GROW_TOTAL and Clutch.stars("last") == 1, "A6 nobody grows past the limit")
	# a whole one through the book of results: nothing else moves
	SaveGame.data = before.duplicate(true); var c := Clutch.cfg("last", "lok", 0); var r := begin(c, 41, 3, -1); while not over(r): r.tick()
	r.sim.winner = 0; var res := Records.finish(c, r.sim, r.rec); var now := SaveGame.data.duplicate(true); ok(res.won and res.lines.size() == 2 and now.clutch == {"last": 1}, "A6 the result says what it brought", str(res.lines)); var used: Dictionary = r.sim.players[0].used.duplicate(); r.free()
	ok(same(now.arts, {"lok": {"n": used}}), "A6 the skills he has used are counted, as after every match (CR-141), and nothing else in that book", "%s, used %s" % [now.arts, used])
	for b: String in ["clutch", "chars", "arts"]: now.erase(b); before.erase(b)
	ok(same(now, before), "A6 totals, chemistry, challenges, the road, the hold, the shootout and football are as they were")

func _saves() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.clutch = {"last": 3, "three": 1}; var a: Dictionary = SaveGame.decode(SaveGame.encode(SaveGame.data)).data; var b: Dictionary = SaveGame.decode(SaveGame.encode(a)).data; ok(a.clutch == {"last": 3, "three": 1} and same(a, b), "A7 saving again and again changes nothing", str(a.clutch))
	var old := SaveGame.data.duplicate(true); old.erase("clutch"); old.totals.games = 7; var o: Dictionary = SaveGame.decode(SaveGame.encode(old)).data; ok(o.clutch == {} and o.totals.games == 7, "A7 a file from before this opens")
	old["clutch"] = {"last": 2, "nobody": 1, "two": 9, "three": "x"}; o = SaveGame.decode(SaveGame.encode(old)).data; ok(o.clutch.get("last") == 2 and not o.clutch.has("nobody") and not o.clutch.has("three") and int(o.clutch.get("two", 1)) in [1, 2, 3] and o.totals.games == 7, "A7 only what is broken goes", str(o.clutch))

func _find(q: Node, l: String) -> SlantButton:
	if q is SlantButton and q.label == l and not q.is_queued_for_deletion() and q.is_visible_in_tree(): return q
	for c in q.get_children(): var r := _find(c, l); if r: return r
	return null
func _label(t: String, q: Node = null) -> Label:
	if q == null: q = main.screens
	if q is Label and q.text == t and not q.is_queued_for_deletion() and q.is_visible_in_tree(): return q
	for c in q.get_children(): var r := _label(t, c); if r: return r
	return null
var _hit := ""
func _all(q: Node, out: Array) -> Array:
	if (q is Label and q.text != "" or q is SlantButton) and not q.is_queued_for_deletion() and q.is_visible_in_tree(): out.append(q)
	for c in q.get_children(): _all(c, out)
	return out
func _apart() -> bool:
	_hit = ""; var all := _all(main.screens, [])
	for a: Control in all: for b: Control in all: if a is Label and a != b and a.get_global_rect().grow(-3.0).intersects(b.get_global_rect()): _hit += "%s / %s  " % [a.text, b.text if b is Label else b.label]
	return _hit == ""
func press(l: String) -> void:
	var b := _find(main.screens, l); ok(b != null and not b.disabled, "A10 button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func _pages() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames()
	for l: String in Tx.LANGS:                                  # the lines do not run into each other, nor into the button
		SaveGame.data.settings.lang = l; main.apply_settings()
		for d: Dictionary in Clutch.SITS:
			main.screens.clu = d.id; main.screens.go("clutch"); await frames(); var t := _label(Tx.s("clu_t." + d.id)); var s := _label(ClutchScreens.whole(d)); var go := _find(main.screens, Tx.s("clutch.start"))
			ok(t != null and s != null and s.get_global_rect().end.y <= t.global_position.y + 4.0 and not t.get_global_rect().intersects(go.get_global_rect()) and not s.get_global_rect().intersects(go.get_global_rect()), "A10 the lines of %s stand apart (%s)" % [d.id, l], "" if t == null or s == null else "%s %s %s" % [s.get_global_rect(), t.get_global_rect(), go.get_global_rect()])
		for d: Dictionary in Clutch.SITS: var b := _find(main.screens, Tx.s("clu." + d.id)) as MomentTile; ok(b != null and [b.home, b.away] == d.start.score and b.first == int(d.start.first) and b.time == (Tx.s("clutch.extra") if d.start.get("golden", false) else MomentTile.clock(d.secs)) and b.fits(), "CR-105 the board of %s says what the match begins with (%s)" % [d.id, l])
		SaveGame.data.clutch = {"last": 3, "two": 1}; main.screens.go("clutch"); await frames(); ok((_find(main.screens, Tx.s("clu.last")) as MomentTile).stars == 3 and (_find(main.screens, Tx.s("clu.stop")) as MomentTile).stars == 0, "CR-105 the stars that were won"); ok(_apart(), "A10 no word lies on a button (%s)" % l, _hit); SaveGame.data.clutch = {}
	SaveGame.data.settings.lang = "zh"; main.apply_settings(); main.screens.go("menu"); await frames(); await press(Tx.s("menu.clutch")); ok(main.screens.current == "clutch", "A10 the page"); await press(Tx.s("clu.two"))
	var shut := _find(main.screens, Tx.s("clutch.step", [2, Tx.s("level.2")])); ok(shut != null and shut.disabled, "A10 the second step cannot be pressed yet"); await press(Tx.s("clutch.start")); var m := main.run.sim
	ok(m.score == [15, 17] and absf(m.clock - 20.0) < 0.1 and m.human_id == 0 and main.hud.visible and main.hud.tip == Tx.s("clu_g.two"), "A10 it starts and says what is to be done", "%s %.1f %s" % [m.score, m.clock, main.hud.tip])
	m.score = [18, 17]; m.finish("TIME"); main.over_t = 60.0; var i := 0
	while main.screens.current != "results" and i < 900: await process_frame; i += 1; if main.show_rec: main.end_highlights()
	ok(main.screens.current == "results" and Clutch.stars("two") == 1 and SaveGame.data.totals.games == 0, "A10 its result", "%s after %d frames" % [main.screens.current, i]); ok(_apart(), "A10 no word of the result lies on a button", _hit); await press(Tx.s("clutch.next"))
	ok(main.cfg.get("clutch", "") == "two" and int(main.cfg.get("step", -1)) == 1 and main.run.sim.score == [15, 17], "A10 and on from there"); main.leave(); await frames(); main.screens.go("clutch"); await frames(); main.screens.back(); await frames(); ok(main.screens.current == "menu", "A10 and back", main.screens.current); main.queue_free(); await frames()

## A8, A9. Every situation at every step: a computer of level 3 in the place of the player, and one who stands still.
func _rate() -> void:
	var N := arg("n", 60); var s0 := arg("seed", 8400)
	for j in range(arg("from", 0), arg("to", 18)):
		var d: Dictionary = Clutch.SITS[j / 3]; var step := j % 3
		for still in [false, true] if step == 0 else [false]:
			var won := 0; var extra := 0
			for i in N:
				seed(s0 * 1000 + j * 100 + i); var r := begin(Clutch.cfg(d.id, Roster.LIST[i % 6].id, step), s0 * 1000 + j * 100 + i, 3, 0 if still else -1); var t := 0
				while not over(r) and t < 60 * 420: r.tick(); t += 1
				won += int(r.sim.winner == 0); extra += int(r.sim.overtime); r.free()
			print("rate %s step %d %s %d of %d, %d overtimes" % [d.id, step + 1, "still" if still else "plays", won, N, extra])
