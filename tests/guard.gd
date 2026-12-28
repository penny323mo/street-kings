extends SceneTree
## CR-222 / CR-224: the fan in front of the man with the ball, a drive that is stopped, the foul of the attack. Short: only set scenes, no whole match.
const Act = PlayerSim.Act
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what, "  ", more)
func _init() -> void: _go()
func scene(att: String, def_: String, at := Vector2(0, 6.0)) -> MatchSim:          # 1 against 1, the ball in the hands of player 0, both on their feet
	var m := MatchSim.new(); m.setup([Roster.by_id(att)], [Roster.by_id(def_)], 7, {"first": 0}); var its := [Intent.new(), Intent.new()]
	for i in 400: if m.phase != MatchSim.Phase.LIVE: m.step(its)
	var p := m.players[0]; var o := m.players[1]; m.cleared = true; p.pos = at; p.vel = Vector2.ZERO; o.vel = Vector2.ZERO; o.pos = at * (1.0 - 1.0 / at.length()); p.face = Court.yaw(-at); o.face = Court.yaw(at); m.events.clear(); return m
func _go() -> void:
	# G1 the fan points at the ring; the picture and the rule use the same numbers
	var b := Vector2(3, 5); var u := (Court.HOOP - b).normalized()
	ok(Guard.at(b, b + u) == 1.0, "in front of him"); ok(Guard.at(b, b - u) == 0.0, "behind him"); ok(Guard.at(b, b + u.orthogonal()) == 0.0, "beside him")
	ok(Guard.at(b, b + u.rotated(Guard.HALF * 0.9)) == 1.0 and Guard.at(b, b + u * (Guard.FAR + Guard.SOFT_R)) == 0.0, "to its edge and no further")
	# G2 the same distance is worth more in front than beside him, and his hands go up by themselves
	var m := scene("mika", "rocco"); var p := m.players[0]; var o := m.players[1]; var front := BallPlay.contest(m, p); o.pos = p.pos + (p.pos - Court.HOOP).normalized().orthogonal(); var beside := BallPlay.contest(m, p)
	ok(front > beside * 1.25, "a hand from the front counts more", "%.2f and %.2f" % [front, beside])
	m = scene("mika", "rocco"); p = m.players[0]; o = m.players[1]; var its := [Intent.new(), Intent.new()]; its[0].shoot = true; var up := false; var tired := false
	for i in 30: m.step(its); up = up or o.hands_up; tired = tired or o.act != Act.NONE
	ok(up and not tired, "the hands go up without a button when he shoots in front of them")
	# G3 a shoulder into a man who was there first: the ball goes over. Not when he has just come, not when he is still moving, not under the ring, not in a signature move
	var ram := func(ready: bool, far := 6.0, ult := false) -> Dictionary:
		var s := scene("rocco", "chiu", Vector2(0.0, far)); var a := s.players[0]; var d := s.players[1]; var it := [Intent.new(), Intent.new()]; it[1].guard = true
		for i in 26 if ready else 0: s.step(it)
		if not ready: d.set_t = 0
		if ult: a.ult = 200
		a.pos = d.pos + (a.pos - Court.HOOP).normalized() * 0.85; s.events.clear(); var t := d.set_t; a.start(Act.BULL); a.act_len = 25; Moves._bump(s, a, (Court.HOOP - a.pos).normalized(), 1.0)
		var r := {"set": t, "over": s.next_offense == 1 and s.phase == MatchSim.Phase.DEAD, "fouls": s.fouls[0], "pts": s.score.duplicate()}; for e: Dictionary in s.events: r[e.type] = true
		return r
	var r: Dictionary = ram.call(true); ok(r.has("CHARGE") and r.over and r.fouls == 1 and r.pts == [0, 0], "he was there first: foul of the attack, ball over, no points", str(r))
	r = ram.call(false); ok(not r.has("CHARGE") and r.has("SHOVE"), "he has only just come: play on, he is pushed", str(r))
	r = ram.call(true, 1.9); ok(not r.has("CHARGE"), "nobody is charged under the ring", str(r))
	r = ram.call(true, 6.0, true); ok(not r.has("CHARGE"), "a signature move is out of the comic", str(r))
	# G4 a drive into a man in his stance stops there, once a second; into one who only stands about it does not
	var run_in := func(guard: bool) -> Array:
		var s := scene("lok", "rocco"); var a := s.players[0]; var d := s.players[1]; var it := [Intent.new(), Intent.new()]; it[1].guard = guard; var k := 0; var least := 9.0
		for i in 24: s.step(it)
		a.pos = d.pos + (a.pos - Court.HOOP).normalized() * 1.6; it[0].sprint = true
		for i in 50:
			it[0].move = (d.pos - a.pos).normalized(); s.step(it); for e: Dictionary in s.events: k += int(e.type == "STOPPED")
			s.events.clear(); if k: least = minf(least, a.vel.length())
		return [k, least]
	var w: Array = run_in.call(true); ok(w[0] == 1 and w[1] < 1.6, "a drive stops at a man who guards", str(w)); w = run_in.call(false); ok(w[0] == 0, "and not at one who does not", str(w))
	# G5 the forearm meets the ball too, the air beside it does not
	o = scene("mika", "bao").players[1]; o.y = 0.3; o.air = true; var h := o.hand_up(); ok(o.off_arm(h) < 0.001 and o.off_arm(h - Vector3(0, 0.2, 0)) < 0.09 and o.off_arm(h - Vector3(0, 0.7, 0)) > 0.25 and o.off_arm(h + Vector3(0, 0.2, 0)) > 0.19, "hand and forearm, no more")
	# G6 the computer sees who stands there already, the better it is the more; and does not run into him twice (CR-227)
	var cost := []
	for lv: int in [0, 2, 4]:
		m = scene("lok", "rocco"); p = m.players[0]; o = m.players[1]; var ai := AIDirector.new(); ai.setup(m, [lv, lv], 5); o.set_t = 0; var free: float = AIOffense._lane(ai, m, p, 1.0).beat; o.set_t = Guard.SET_T; cost.append(free - float(AIOffense._lane(ai, m, p, 1.0).beat))
	ok(cost[0] < 0.06 and cost[1] > cost[0] and cost[2] > cost[1] and cost[2] > 0.12, "a man who is set makes the way worth less to who sees it", str(cost))
	var twice := 0; var went := 0
	for k in 12:
		m = scene("lok", "rocco"); p = m.players[0]; o = m.players[1]; var ai := AIDirector.new(); ai.setup(m, [3, 3], 20 + k); var q := ai.minds[0]; q.plan = {"k": "drive", "side": 1.0, "t0": m.tick}; q.next = m.tick + 999; p.halted = m.tick; its = [Intent.new(), Intent.new()]
		for i in q.react + 2: m.tick += 1; its[0] = Intent.new(); AIOffense._handler(ai, m, q, p, its[0]); went += int(i < q.react - 1 and q.plan.k != "drive")
		twice += int(q.plan.k == "drive" and q.plan.t0 < p.halted + 1)
	ok(twice == 0 and went == 0, "stopped: another way, and not before he can have noticed", "%d of 12 went on, %d too early" % [twice, went])
	print("guard: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
