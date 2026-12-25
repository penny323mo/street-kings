extends SceneTree
## CR-049: he goes left with his left hand and right with his right one, and keeps the ball away from the man who guards him.
##   D1 alone on the court, running along the baseline and back: the hand after each turn, and how long the change takes
##   D2 the same with quick turns, half a second each way: no more than one change for a turn
##   D3 real AI matches: share of the dribbling in which a defender within 1.8 m stands clearly on the side of the ball
##   D4 the same matches: he does not juggle: changes of hand outside of the dribble moves, for a minute with the ball bouncing (crossing over included), and how many of them go back within a second
## Usage: godot --headless --path game -s ../tests/dribble_hand.gd [-- seed seconds]
var bad := 0
func _initialize() -> void: _run.call_deferred()
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _alone(who: String, each: int, turns: int) -> Dictionary:          # runs to and fro in front of the hoop
	var m := MatchSim.new(); m.setup([Roster.by_id(who)], [], 3, RuleSet.opts(RuleSet.make("practice"))); var it := Intent.new(); var its: Array = []
	for p in m.players: its.append(it if p.id == 0 else Intent.new())
	var r := {"right": 0, "wrong": 0, "wait": [], "swaps": 0, "n": 0}
	for i in 90: m.step(its)
	m.events.clear(); m.players[0].pos = Vector2(0, 6.5); m.owner = 0; m.ball.pos = Vector3(0.3, 0.9, 6.5); BallPlay.start_dribble(m, m.players[0])
	for k in turns:
		var dir := 1.0 if k % 2 == 0 else -1.0; var since := 0
		for i in each:
			it.clear(); it.move = Vector2(dir, 0); m.step(its)
			for e in m.events: if e.type == "HAND": r.swaps += 1
			m.events.clear()
			if m.owner != 0 or m.bstate != MatchSim.B.DRIBBLE: continue
			var p := m.players[0]; var good: bool = signf((Court.flat(m.ball.pos) - p.pos).dot(p.right())) == signf((p.pos).dot(p.right())); r.n += 1          # away from the hoop
			if not good: since = i + 1
			if i > each - 12: r.right += int(good); r.wrong += int(not good)
		if k > 0: r.wait.append(since / 60.0)
	return r
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() > 0 else 5; var secs := int(a[1]) if a.size() > 1 else 2700          # a quarter of an hour was too little: 12.7 % there and 10.8 % over an hour of the same version (2026-12-25)
	for who: String in ["lok", "chiu", "bao"]:
		var r := _alone(who, 75, 12); var w: Array = r.wait; w.sort()
		ok(r.right + r.wrong > 60 and r.wrong <= (r.right + r.wrong) * 0.1, "D1 %s changes hands when he turns round" % who, "wrong hand at the end of %.0f %% of the runs, the ball is over %.2f s after the stick (median), %.2f at worst" % [100.0 * r.wrong / maxf(r.right + r.wrong, 1), w[w.size() / 2] if w.size() else -1.0, w[-1] if w.size() else -1.0])
	var q := _alone("lok", 34, 20); ok(q.n > 300 and q.swaps <= 21, "D2 one change for a turn", "%d changes in 20 quick turns" % q.swaps)
	var near := 0; var all := 0; var open := 0; var swaps := 0; var back := 0; var last := {}; var left := secs * 60; var L := Roster.LIST
	while left > 0:
		var run := MatchRunner.new(); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd); sd += 1; run.happened.connect(func(e: Dictionary) -> void: if e.type == "HAND": run.set_meta("n", run.get_meta("n", 0) + 1); run.set_meta("b", run.get_meta("b", 0) + int(run.sim.tick - int(last.get(e.who, -999)) < 60)); last[e.who] = run.sim.tick)
		while run.sim.phase != MatchSim.Phase.OVER and left > 0:
			run.tick(); left -= 1; var m := run.sim
			if m.owner < 0 or m.bstate != MatchSim.B.DRIBBLE: continue
			all += 1
			if m.db.get("to", 0) != m.db.get("hand", 0): continue
			var p := m.players[m.owner]; if p.act != PlayerSim.Act.NONE: continue
			var d := 9.0; var o: PlayerSim = null
			for x in m.players: if x.team != p.team and x.pos.distance_to(p.pos) < d: d = x.pos.distance_to(p.pos); o = x
			if o == null or d > 1.8: continue
			var s := (o.pos - p.pos).normalized().dot(p.right()); near += 1
			if absf(s) > 0.5 and signf(s) == float(m.db.hand): open += 1
		swaps += run.get_meta("n", 0); back += run.get_meta("b", 0); last.clear(); run.free()
	ok(near > 1000 and 100.0 * open / near <= 12.0, "D3 the ball is away from the man", "on his side in %.1f %% of %d guarded ticks" % [100.0 * open / maxi(near, 1), near])
	ok(swaps * 60.0 / maxf(all / 60.0, 1.0) <= 40.0 and back * 60.0 / maxf(all / 60.0, 1.0) <= 4.0, "D4 he does not juggle", "%d changes in %.0f s of dribbling, %.0f a minute, %d of them back within a second" % [swaps, all / 60.0, swaps * 60.0 / maxf(all / 60.0, 1.0), back])
	print("dribble_hand: %d failed" % bad); quit(1 if bad else 0)
