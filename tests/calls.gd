extends SceneTree
## The player calls for the ball and his team-mate hears it (CR-146). godot --headless --path game -s ../tests/calls.gd   exit 1 on failure. SIMULATED: the shout is a press in the intent; no real phone.
## C1 a free lane: the ball is on its way within 0.6 s. C2 a man in the lane: never thrown into him, he says so once, however often it is pressed. C3 the lane opens while the shout lasts: then it comes.
## C4 alone under the hoop he finishes himself. C5 in the middle of a string of moves: after the one he is in. (C6, the same match as before when nobody calls, was compared between two builds: see the CR.)
const B := MatchSim.B
var n := 0
var bad := 0
func ok(c: bool, what: String, d := "") -> void:
	n += 1; bad += int(not c)
	if not c: print("FAIL ", what, "  ", d)
func _init() -> void: _go.call_deferred()
func man(id: String) -> Dictionary: var d: Dictionary = Roster.by_id(id).duplicate(true); d["arts"] = {}; return d
## I am Mika and stand at `at`; Lok has the ball at `from`; Bao, one of the others, stands at `wall`. taps: ticks at which I press. o: "open" the tick from which the wall is gone, "plan" what Lok is doing at the start, "walls" the other two.
func play(at: Vector2, from: Vector2, wall: Vector2, sd: int, taps: Array, o := {}) -> Dictionary:
	var m := MatchSim.new(); var its := []; for i in 6: its.append(Intent.new())
	m.setup([man("mika"), man("lok"), man("chiu")], [man("rocco"), man("imani"), man("bao")], sd, {"first": 0, "shot_clock": false, "time": 900.0, "human": 0}); var ai := AIDirector.new(); ai.setup(m, [3, 3, 3, 3, 3, 3], sd); while m.phase != MatchSim.Phase.LIVE: m.step(its)
	var us := [at, from, Vector2(-6.4, 0.8)]; var them: Array = [at * 0.35, Vector2(-5.0, 0.8), wall] if not o.has("walls") else [o.walls[0], o.walls[1], wall]
	for i in 6:
		var p := m.players[i]; p.pos = us[i] if i < 3 else them[i - 3]; p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.air = false; p.y = 0.0; p.face = Court.yaw(at - p.pos) if i == 1 else Court.yaw(from - p.pos)
	m.cleared = true; m.offense = 0; m.shot = {}; m.passing = {}; m.owner = -1; BallPlay.give(m, m.players[1]); m.ball.pos = BallPlay.hold_point(m.players[1]); m.hold_blend = 0; m.events.clear()
	var r := {"fly": -1, "no": 0, "shot": -1, "moves": 0, "kind": -1, "sure": -1.0}; var hold := [3, 4, 5]; var q: AIDirector.Mind = ai.minds[1]; q.next = 200; q.goal = from; q.plan = o.get("plan", {"k": "hold"}).duplicate(); q.plan["t0"] = m.tick
	for i in 130:
		ai.think(m, its, [0, 2] + hold)
		if r.sure < 0.0 and q.plan.k == "pass": r.sure = maxf(ai.pass_safety(m, m.players[1], m.players[0]), ai.pass_safety(m, m.players[1], m.players[0], 1) - 0.05)          # how safe it was when he made up his mind
		its[0] = Intent.new(); its[0].pass_ball = i in taps
		for k: int in hold:
			its[k] = Intent.new(); var p := m.players[k]; var to: Vector2 = them[k - 3]
			if k == 5 and o.has("on"): to = m.players[1].pos.lerp(at, float(o.on)) if i < int(o.get("open", 999)) else Vector2(6.8, 9.5)          # he stays between the two of us, until he goes
			if k == 5 and o.has("on") and i < int(o.get("open", 999)): p.pos = to; p.vel = m.players[1].vel; continue
			its[k].move = (to - p.pos).limit_length(1.0); its[k].sprint = k == 5
		m.step(its)
		for e: Dictionary in m.events:
			if e.type == "NO_LANE" and e.who == 1: r.no += 1
			if e.type == "SHOT" and e.who == 1 and r.shot < 0: r.shot = i
			if e.type == "MOVE" and e.who == 1: r.moves += 1
		m.events.clear()
		if m.coming(0) and r.fly < 0: r.fly = i; r.kind = m.passing.get("kind", -1)
	return r
func _go() -> void:
	var at := Vector2(4.6, 5.4); var from := Vector2(-2.0, 7.0); var away := Vector2(0.4, 2.2); var mid := from.lerp(at, 0.3)          # two metres in front of him: neither flat nor high (AIDirector.pass_safety); half way a high ball goes over him, and he throws it
	var c1 := 0; var t := []; var quiet := 0
	for s in 40:
		var a := at + Vector2(sin(s * 1.7), cos(s * 2.3)) * 0.7; var r := play(a, from, away, 100 + s, [10]); if r.fly >= 0 and r.fly - 10 <= 36: c1 += 1
		if r.fly >= 0: t.append(r.fly - 10)
		var z := play(a, from, away, 100 + s, []); quiet += int(z.fly >= 0 and z.fly - 10 <= 36)
	t.sort(); print("C1 free lane: on its way within 0.6 s %d of 40 (without the shout %d), %s ticks after it in the middle, at least %s" % [c1, quiet, str(t[t.size() / 2]) if t.size() else "-", str(t[0]) if t.size() else "-"]); ok(c1 >= 36, "C1 he hears it", str(t)); ok(t.is_empty() or t[0] >= 12, "C1 nobody hears it at once", str(t))
	var gone := 0; var walked := 0; var no := []; var many := []; var opened := 0; var early := 0; var late := []
	for s in 30:
		var b := at + Vector2(sin(s * 1.7), cos(s * 2.3)) * 0.6
		var r := play(b, from, mid, 200 + s, [10], {"on": 0.3}); gone += int(r.fly >= 0 and r.sure < AIOffense.GETS_THERE); no.append(r.no); walked += int(r.fly >= 0)
		var r2 := play(b, from, mid, 200 + s, [10, 20, 30, 40, 50], {"on": 0.3}); many.append(r2.no)
		var r3 := play(b, from, mid, 200 + s, [10], {"on": 0.3, "open": 34}); opened += int(r3.fly >= 34 and r3.fly <= 82); early += int(r3.fly >= 0 and r3.fly < 34); if r3.fly >= 0: late.append(r3.fly)
	print("C2 a man in the lane: thrown into him %d of 30, thrown after he had found a way %d, said so %s, pressed five times %s" % [gone, walked, str(no), str(many)]); print("C3 the lane opens at tick 34: thrown %d of 30, before that %d, at %s" % [opened, early, str(late)])
	ok(gone == 0, "C2 never into the man", str(gone)); ok(no.all(func(v: int) -> bool: return v == 1), "C2 he says so once", str(no)); ok(many.all(func(v: int) -> bool: return v == 1), "C2 five presses, one answer", str(many)); ok(opened >= 27, "C3 it comes when there is a way", str(late)); ok(early == 0, "C3 not before", str(late))
	var own := 0; var gave := 0
	for s in 20: var r := play(Vector2(5.6, 6.2), Vector2(0.3, 1.5), Vector2(-3.0, 6.0), 300 + s, [6], {"walls": [Vector2(5.2, 5.0), Vector2(-5.6, 1.4)], "plan": {"k": "drive", "side": 1.0, "t0": 0}}); own += int(r.shot >= 0); gave += int(r.fly >= 0 and r.shot < 0)
	print("C4 alone under the hoop: finishes %d of 20, gives it away %d" % [own, gave]); ok(gave == 0 and own >= 18, "C4 he finishes himself", "%d %d" % [own, gave])
	var cut := []; var full := []
	for s in 20:
		var plan := {"k": "move", "skill": Intent.Skill.CROSS, "dir": Vector2(-0.6, 0.2), "left": 4}
		var r := play(at, from, away, 400 + s, [4], {"plan": plan}); cut.append(r.moves if r.fly >= 0 else 99); var z := play(at, from, away, 400 + s, [], {"plan": plan}); full.append(z.moves)
	print("C5 five moves in a row: with the shout he makes %s and throws it, without it %s" % [str(cut), str(full)]); ok(cut.all(func(v: int) -> bool: return v <= 2), "C5 he breaks off", str(cut)); ok(full.min() >= 3, "C5 otherwise he goes on", str(full))
	print("calls: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
