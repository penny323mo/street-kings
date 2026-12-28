extends SceneTree
## CR-226: twelve to choose from. Nobody has more than the others, everybody has something of his own, and each of the six new signature moves does what it says and has its answer. Short: set scenes and one minute of play.
const Act = PlayerSim.Act
const RATE := ["speed", "accel", "agility", "strength", "vertical", "handle", "passing", "control", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound"]
const NEW := ["ning", "nuno", "hoi", "teo", "sena", "lou"]
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what, "  ", more)
func _init() -> void: _go()
func scene(home: Array, away: Array, seed_ := 7) -> MatchSim:
	var m := MatchSim.new(); m.setup(home.map(Roster.by_id), away.map(Roster.by_id), seed_, {"first": 0}); var its := idle(m)
	for i in 400: if m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.cleared = true; m.events.clear(); return m
func idle(m: MatchSim) -> Array: return m.players.map(func(_p: PlayerSim) -> Intent: return Intent.new())
func put(p: PlayerSim, at: Vector2, look: Vector2) -> void: p.pos = at; p.vel = Vector2.ZERO; p.face = Court.yaw(look - at)
func sum(d: Dictionary) -> int: return RATE.reduce(func(s: int, k: String) -> int: return s + int(d[k]), 0)
func count(m: MatchSim, its: Array, ticks: int, kinds: Array, each := Callable()) -> Dictionary:
	var r := {}; for k: String in kinds: r[k] = 0
	for i in ticks:
		if each.is_valid(): each.call(i)
		m.step(its); for e: Dictionary in m.events: if e.type in kinds: r[e.type] += 1
		m.events.clear()
	return r
func _go() -> void:
	# S1 twelve, all different, none of the new ones above or below what there was
	var ids := Roster.LIST.map(func(d: Dictionary) -> String: return d.id); var one := func(f: Callable) -> int:
		var s := {}
		for d: Dictionary in Roster.LIST: s[f.call(d)] = 1
		return s.size()
	ok(ids.size() == 12 and one.call(func(d: Dictionary) -> int: return d.num) == 12 and one.call(func(d: Dictionary) -> String: return d.ult) == 12, "twelve people, twelve numbers, twelve signature moves")
	var old := Roster.LIST.slice(0, Roster.FIRST).map(sum); var add := Roster.LIST.slice(Roster.FIRST).map(sum); ok(add.min() >= old.min() and add.max() <= old.max(), "the new ones lie inside the range of the first six", "%s %s" % [old, add])
	ok(ids.all(func(i: String) -> bool: return Arts.OF[i].size() == 5 and Arts.OF[i].all(func(a: String) -> bool: return Arts.ALL.has(a))) and one.call(func(d: Dictionary) -> String: return str(Arts.OF[d.id])) == 12, "five skills for everybody, no two sets alike")
	ok(ids.all(func(i: String) -> bool: return Arts.OF[i].slice(0, 3).any(func(a: String) -> bool: return not a in Arts.DEFENCE)) and NEW.filter(func(i: String) -> bool: return Arts.OF[i].slice(0, 3).any(func(a: String) -> bool: return a in Arts.DEFENCE)).size() >= 5, "something to do at both ends")
	for d: Dictionary in Roster.LIST: ok(Ult.TICKS.has(d.ult) and Tx.TABLE.has("ult." + d.ult) and Tx.TABLE.has("ult_d." + d.ult) and Tx.TABLE.has("foe." + d.ult) and Tx.TABLE.has("char." + d.id), "words for %s" % d.id)
	# S2 when it can be used: a defender while the others have the ball, the one for both ends always, the rest with the ball
	for i: String in NEW:
		var m := scene([i], ["lok"]); var p := m.players[0]; p.energy = Ult.FULL; var mine := Ult.ready(m, p); BallPlay.give(m, m.players[1]); var theirs := Ult.ready(m, p); var s := Ult.side(p)
		ok(mine == (s != "def") and theirs == (s != "off"), "%s: when it is there" % i, "%s %s %s" % [s, mine, theirs])
	# S3 shadow: the same move, she with her weight on the wrong side: it shakes her, but not in her moment
	var shaken := func(ult: bool) -> Array:
		var m := scene(["lok"], ["ning"]); var a := m.players[0]; var d := m.players[1]; put(a, Vector2(0, 6), Vector2.ZERO); put(d, Vector2(0, 4.6), a.pos); d.balance = 1.0; d.slow = 0; d.vel = Vector2(-3.0, 0); if ult: d.ult = 360
		a.act = Act.CROSS; Moves._punish(m, a, Vector2(0, -1), Vector2(1, 0)); return [d.slow > 0 or d.balance < 1.0 or d.act != Act.NONE, d.act]
	var w: Array = [shaken.call(false), shaken.call(true)]; ok(w[0][0] and not w[1][0], "shadow: his move shakes her, not in her moment", str(w))
	# S4 still: the ones beside him lag, the next jump shot is not blocked, and then it is over
	var m4 := scene(["nuno"], ["bao"]); var p4 := m4.players[0]; var o4 := m4.players[1]; put(p4, Vector2(0, 5), Vector2.ZERO); put(o4, Vector2(0, 4), p4.pos); p4.energy = Ult.FULL; Ult.fire(m4, p4); ok(o4.slow >= Ult.LAG - 1, "still: he lags")
	var i4 := idle(m4); var r4 := count(m4, i4, 90, ["BLOCK", "SHOT"], func(i: int) -> void: i4[0].shoot = i < 26; if i == 14: o4.start(Act.BLOCK))
	ok(r4.BLOCK == 0 and p4.ult == 0 and not Ult.wild(p4), "still: his shot is not blocked and ends it", "%s ult %d" % [r4, p4.ult])
	# S5 net: a pass that comes past her
	var taken := func(ult: bool) -> int:
		var k := 0
		for sd in 8:
			var m := scene(["lok", "mika"], ["hoi", "bao"], 40 + sd); var its := idle(m); put(m.players[0], Vector2(-3, 6), Vector2.ZERO); put(m.players[1], Vector2(3, 6), Vector2.ZERO); put(m.players[2], Vector2(0.4, 5.15), Vector2(0, 7)); put(m.players[3], Vector2(4, 1), Vector2.ZERO)
			BallPlay.give(m, m.players[0]); if ult: m.players[2].ult = 360
			count(m, its, 60, [], func(i: int) -> void: its[0].pass_ball = i in range(1, 6); its[0].pass_to = 1); k += m.stats[2].stl
		return k
	w = [taken.call(false), taken.call(true)]; ok(w[1] >= 6 and w[0] <= w[1] - 4, "net: passes past her are hers", str(w))
	# S6 gate: not even the bull runs through him
	var through := func(ult: bool) -> Array:
		var m := scene(["rocco"], ["teo"]); var its := idle(m); var a := m.players[0]; var d := m.players[1]; put(a, Vector2(0, 7), Vector2.ZERO); put(d, Vector2(0, 5), a.pos); a.ult = 300; if ult: d.ult = 480
		its[0].move = Vector2(0, -1); its[0].sprint = true; its[1].guard = true; var r := count(m, its, 45, ["STOPPED"]); return [r["STOPPED"], d.act in [Act.STUMBLE, Act.FALL], snappedf(a.pos.y, 0.1)]
	w = through.call(false); ok(w[1] or w[2] < 4.6, "without the gate the bull goes through", str(w)); w = through.call(true); ok(w[0] >= 1 and not w[1] and w[2] > 4.6, "gate: he stops there", str(w))
	# S7 comet: the whole side runs, and a man in the way still stops it
	var m7 := scene(["sena", "lok", "bao"], ["mika", "rocco", "chiu"]); var v7 := m7.players.map(func(p: PlayerSim) -> float: return p.top_speed(false)); BallPlay.give(m7, m7.players[0]); m7.players[0].energy = Ult.FULL; Ult.fire(m7, m7.players[0]); var g7 := range(6).map(func(i: int) -> float: return m7.players[i].top_speed(false) / v7[i])
	ok(g7.slice(0, 3).all(func(x: float) -> bool: return x > 1.08) and g7.slice(3).all(func(x: float) -> bool: return is_equal_approx(x, 1.0)) and not Ult.wild(m7.players[0]), "comet: her side is quicker, the others are not", str(g7))
	# S8 glide: a centre as quick as a guard, and no quicker
	var m8 := scene(["lou"], ["ning"]); var p8 := m8.players[0]; p8.ult = 300; ok(p8.top_speed(false) > m8.players[1].top_speed(false) * 0.92 and p8.top_speed(false) < m8.players[1].top_speed(false) * 1.05 and not Ult.wild(p8), "glide: as quick as a guard", "%.2f %.2f" % [p8.top_speed(false), m8.players[1].top_speed(false)])
	# S9 the computer finds the moment for each of them
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(["ning", "nuno", "teo"].map(Roster.by_id), ["hoi", "sena", "lou"].map(Roster.by_id), [3, 3, 3, 3, 3, 3], 11, {"time": 240.0, "target": 0}); var used := {}; run.happened.connect(func(e: Dictionary) -> void: if e.type == "ULT": used[e.kind] = true)
	for i in 60 * 120:
		if i % 600 == 0: for p in run.sim.players: if p.ult <= 0: p.energy = Ult.FULL
		run.tick()
	ok(used.size() == 6, "all six are used by the computer", str(used.keys()))
	print("six: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
