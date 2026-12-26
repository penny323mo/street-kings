extends SceneTree
## CR-069: a fake must be worth making. One man with the ball fakes in front of one computer defender, at every level. SIMULATED.
## godot --headless --path game -s ../tests/fake_bite.gd [-- tries=20]   exit 1 on failure
var bad := 0; var n := 0; var told := 0; var jumps := 0; var paid := 0; var wrong := 0          # CR-074: jumps after a fake, how many the game noticed and paid for, and notices without a jump
const A := PlayerSim.Act
func ok(c: bool, what: String, more := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", what, more])
func _init() -> void: _go.call_deferred()
## The man catches, waits, fakes `fakes` times and then drives past his man's side. Returns [did the last fake lift him, metres nearer to the basket than his man after the drive].
func one(who: String, lv: int, sd: int, at: Vector2, fakes := 1, far := 1.05) -> Array:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.by_id(who)], [Roster.by_id("lok")], [3, lv], sd, {"human": 0, "first": 0}); var m := run.sim; var G := {"it": Intent.new()}
	run.human_input = func(it: Intent) -> void: it.move = G.it.move; it.shoot = G.it.shoot; it.sprint = G.it.sprint
	for i in 400: run.tick(); if m.phase == MatchSim.Phase.LIVE and m.owner == 0: break
	var p := m.players[0]; var d := m.players[1]; p.pos = at; p.vel = Vector2.ZERO; d.pos = at - at.normalized() * far; d.vel = Vector2.ZERO; p.act = A.NONE; d.act = A.NONE; m.owner = 0; m.bstate = MatchSim.B.HELD; m.dribble_used = false; m.cleared = true; m.hold_blend = 0
	for i in 45: run.tick(); d.pos = p.pos - p.pos.normalized() * far if d.act == A.NONE else d.pos          # he has settled in front of him
	var up := false
	var said := []; run.happened.connect(func(e: Dictionary) -> void: if e.type == "FOOLED": said.append([e.who, e.on]))
	for k in fakes:
		up = false; d.act = A.NONE if d.act == A.BLOCK else d.act; said.clear(); p.energy = 0.0; p.ult = 0
		for i in 34: G.it.shoot = i < 4; run.tick(); up = up or d.act == A.BLOCK
		jumps += int(up); told += int(up and said == [[0, 1]]); paid += int(up and p.energy >= Moves.FOOL_PAY); wrong += int(not up and not said.is_empty())
		if k < fakes - 1: for i in 40: run.tick()
	var side := Vector2(-at.y, at.x).normalized() * 0.55; G.it.move = (-at.normalized() + side).normalized(); G.it.sprint = true; var gain := -9.0
	for i in 45: run.tick(); if m.owner == 0: gain = maxf(gain, d.pos.length() - p.pos.length())
	run.free(); return [up, gain]
func share(who: String, lv: int, at: Vector2, tries: int, fakes := 1, far := 1.05) -> Array:
	var up := 0; var g := [[], []]
	for i in tries: var r := one(who, lv, 900 + i * 7 + lv * 131, at, fakes, far); up += int(r[0]); g[int(r[0])].append(r[1])
	return [100.0 * up / tries, g]
## He shoots for real and his man goes up with him: that is a contest, nobody was fooled. Returns [jumps, notices].
func honest(t: int) -> Array:
	var c := [0, 0]
	for i in t:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.by_id("mika")], [Roster.by_id("bao")], [3, 4], 4000 + i * 11, {"human": 0, "first": 0}); var m := run.sim; var G := {"on": false}
		run.human_input = func(it: Intent) -> void: it.shoot = G.on
		run.happened.connect(func(e: Dictionary) -> void: c[1] += int(e.type == "FOOLED"))
		for k in 400:
			run.tick()
			if m.phase == MatchSim.Phase.LIVE and m.owner == 0: break
		var p := m.players[0]; var d := m.players[1]; p.pos = Vector2(1.2, 5.0); p.vel = Vector2.ZERO; d.pos = p.pos - p.pos.normalized() * 0.95; d.vel = Vector2.ZERO; p.act = A.NONE; d.act = A.NONE; m.owner = 0; m.bstate = MatchSim.B.HELD; m.dribble_used = false; m.cleared = true; m.hold_blend = 0; G.on = true; var up := false
		for k in 45: run.tick(); up = up or d.act == A.BLOCK
		c[0] += int(up); run.free()
	return c
func mid(a: Array) -> float: a.sort(); return a[a.size() / 2] if a.size() else NAN
func _go() -> void:
	var t := 20
	for x in OS.get_cmdline_user_args(): if x.begins_with("tries="): t = int(x.split("=")[1])
	var three := Vector2(1.2, 7.1); var by := []; var stay := []; var jump := []
	for lv in 5: var r := share("mika", lv, three, t); by.append(r[0]); stay.append_array(r[1][0]); jump.append_array(r[1][1])
	print("a fake by the best shooter behind the arc lifts him: ", by.map(func(x: float) -> String: return "%.0f %%" % x), " levels 0 to 4")
	var want := [95.0, 79.5, 58.2, 37.2, 23.9]; var room := 100.0 * 2.0 * sqrt(0.25 / t) + 3.0
	for lv in 5: ok(absf(by[lv] - want[lv]) <= room, "level %d is taken in as docs/08 section 6 says" % lv, "%.0f %%, written %.0f, room %.0f" % [by[lv], want[lv], room])
	ok(by[0] > by[4] + 30.0, "the best defender much less often than the first one")
	ok(jump.size() > 5 and stay.size() > 5 and mid(jump) > mid(stay) + 0.4, "the drive after it is freer when he jumped", "%.2f m past him against %.2f m" % [mid(jump), mid(stay)])
	var bao: float = share("bao", 1, three, t)[0]; ok(bao <= by[1] * 0.65, "nobody believes a man who cannot shoot from there", "%.0f %% against %.0f %%" % [bao, by[1]])
	var again: float = share("mika", 1, three, t, 3)[0]; ok(again <= by[1] * 0.75, "the third one in a row works less often", "%.0f %%" % again)
	var away: float = share("mika", 0, three, t, 1, 3.0)[0]; ok(away == 0.0, "from three metres away he stays down", "%.0f %%" % away)
	ok(jumps > 20 and told == jumps, "every jump after a fake is noticed once (CR-074)", "%d of %d" % [told, jumps]); ok(paid == jumps, "and the man who made it is paid", "%d of %d" % [paid, jumps]); ok(wrong == 0, "nobody is called fooled who stayed down", str(wrong))
	var h := honest(t); ok(h[0] >= 3 and h[1] == 0, "a jump at a real shot is no fooling", "%d jumps, %d notices" % h)
	print("fake_bite: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
