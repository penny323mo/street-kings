extends "res://../tests/fb_play.gd"
## Free kicks and penalties (CR-223). R1 the free kick: where, who, how far the others are, how soon. R2 the man in the wall, none one against one. R3 four seconds. R4 which foul is a penalty. R5 the penalty: everybody behind the ball, one kick, the clock stands. R6 what may go in directly.
## R7 exercises keep their own rule. R8 matches of every size end, the same for the same seed. R9 a person's buttons. How many penalties an average computer scores is printed, not judged.
##   godot --headless --path game -s ../tests/fb_restarts.gd [-- show]
var show := false
func _go() -> void:
	show = OS.get_cmdline_user_args().has("show"); _free_kick(); _alone(); _four(); _which(); _penalty(); _direct(); _drill(); _matches(); _person(); print("fb_restarts: %d failed" % bad); quit(1 if bad else 0)
## A match in play, everybody somewhere, the ball with one of team 0; then the foul as FbDuel does it.
func fouled(n: int, i: int, at: Vector2, opts := {}, fall := true) -> Array:
	var all := FbRoster.all(); var L := []; for k in 6: L.append(all[(i + k) % 6])
	var m := FbSim.new(); var o := {"first": 0, "time": 120.0}; o.merge(opts, true); m.setup(L.slice(0, n), L.slice(3, 3 + n), 700 + i, o); its = []; for p in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	var ai := FbAI.new(); ai.setup(m, [2, 2, 2, 2, 2, 2], 800 + i); ai.human = m.human_id; m.circle = -1; m.direct = -1; m.began = m.tick - 600; var rr := RandomNumberGenerator.new(); rr.seed = i * 13 + 5
	for p in m.players: put(m, p.id, FbPitch.clamp_in(at + Vector2(rr.randf_range(-7.0, 7.0), rr.randf_range(-5.0, 5.0)), 0.6), Vector2.RIGHT)
	put(m, 0, at, Vector2.RIGHT); put(m, n, at + Vector2(-0.5, 0.1), Vector2.RIGHT); give(m, 0); m.events.clear()
	if fall: FbDuel.fall(m, m.players[0])
	FbDuel.foul(m, m.players[n], m.players[0]); return [m, ai]

func _free_kick() -> void:
	var late := []; var ready := []; var near := []; var men := {}; var wall := 0; var odd := []; var shots := 0; var n := 24; var rr := RandomNumberGenerator.new(); rr.seed = 9
	for i in n:
		var at := Vector2(rr.randf_range(-11.0, 7.5), rr.randf_range(-6.8, 6.8)); var x := fouled(3, i, at, {}, i % 3 != 0); var m: FbSim = x[0]; var ai: FbAI = x[1]; var e := first(m.events, "FOUL"); m.events.clear()
		if e.get("kind", "") != "free" or m.dead.is_empty(): odd.append("no free kick %s" % at); continue
		var spot: Vector2 = m.dead.at; if spot.distance_to(at) > 1.6 and at.distance_to(FbPitch.goal(1)) > 3.6 or absf(spot.x) > FbPitch.HALF_L - 0.8 or absf(spot.y) > FbPitch.HALF_W - 0.8 or minf(spot.distance_to(FbPitch.goal(0)), spot.distance_to(FbPitch.goal(1))) < 2.99: odd.append("the spot %s for %s" % [spot, at])
		m.players[0].ult = 200; var k := 0; var set_ := -1; var c := m.clock; var least := 9.0; var by := -1; var stood := false
		while not m.dead.is_empty() and k < 500:
			var in_line := false; for p in m.players: in_line = in_line or p.team == 1 and Geometry2D.get_closest_point_to_segment(p.pos, spot, FbPitch.goal(0)).distance_to(p.pos) < 0.5
			ai.think(m, its); m.step(its); k += 1
			for ev in m.events: if ev.type == "SET": set_ = k; by = ev.id
			if FbDead.waits(m) and m.live(): stood = in_line; if m.ball.flat().distance_to(spot) > 0.02: odd.append("the ball moved")
			if FbDead.waits(m) and m.live() and k > set_ + 12: for p in m.players: if p.team == 1: least = minf(least, p.pos.distance_to(spot))
			if m.players.any(func(p: FbPlayer) -> bool: return p.out > 0): odd.append("somebody sits out")
			shots += int(has(m.events, "SHOT")); m.events.clear()
		late.append(k); ready.append(set_); near.append(least); men[m.players[maxi(by, 0)].id] = men.get(m.players[maxi(by, 0)].id, 0) + 1; wall += int(stood); if m.clock < c - 0.02: odd.append("the clock ran")
		if m.owner >= 0 or m.only >= 0: odd.append("not in play")
		if m.players[0].ult < 199: odd.append("his signature move ran out meanwhile")
	ok(odd.is_empty(), "R1 the ball lies where it was, inside the boards and 3 m from a goal; nobody is sent off, the clock stands, and so does a signature move", "%s" % [odd.slice(0, 5)])
	ok(late.max() <= 150, "R1 whistle to ball in play at most 2.5 s with the computer", "ready after %d (median, last %d), in play after %d, last %d ticks; %d of %d were shots" % [pct(ready, 0.5), ready.max(), pct(late, 0.5), late.max(), shots, n]); ok(near.min() >= FbPitch.CIRCLE - 0.12, "R1 the others are 3 m away", "%.2f m" % near.min())
	ok(men.get(0, 0) >= n * 0.6 and men.keys().all(func(q: int) -> bool: return q < 3), "R1 the man who was fouled takes it, or a friend", str(men)); ok(wall >= n * 0.85, "R2 one man in the line to the goal", "%d of %d" % [wall, n])
func _alone() -> void:
	var odd := 0; var done := 0
	for i in 8:
		var x := fouled(1, i, Vector2(-4.0 + i, 2.0 - i * 0.5)); var m: FbSim = x[0]; var spot: Vector2 = m.dead.at; var k := 0
		while not m.dead.is_empty() and k < 400:
			x[1].think(m, its); m.step(its); k += 1; var o := m.players[1]
			if m.live() and FbDead.waits(m) and k > 80 and Geometry2D.get_closest_point_to_segment(o.pos, spot, FbPitch.goal(0)).distance_to(o.pos) < 0.5 and o.pos.distance_to(spot) < 4.0: odd += 1
		done += int(k < 200)
	ok(odd == 0 and done == 8, "R2 one against one nobody stands in the wall, and it is taken", "%d, %d of 8" % [odd, done])
func _four() -> void:
	var x := fouled(3, 1, Vector2(0.0, 2.0), {"human": 0}, false); var m: FbSim = x[0]; var k := 0; var set_ := -1; var off := -1; var got := -1
	while k < 700 and got < 0:
		x[1].think(m, its, [0]); its[0].clear(); m.step(its); k += 1; if has(m.events, "SET"): set_ = k
		if set_ >= 0 and off < 0 and m.dead.is_empty(): off = k
		if m.owner > 2: got = k
		m.events.clear()
	ok(off - set_ == FbDead.FOUR and m.only < 0, "R3 four seconds, then the ball is free for all", "%d ticks" % (off - set_)); ok(got > 0, "R3 and the others take it", "%d ticks later" % (got - off))
func _which() -> void:
	var kinds := []
	for at: Vector2 in [Vector2(12.0, 0.4), Vector2(10.0, -2.0), Vector2(8.0, 0.0), Vector2(-11.5, 0.5)]: kinds.append(fouled(3, 2, at)[0].dead.k)
	ok(kinds == ["pen", "pen", "free", "free"], "R4 inside the area of the side that fouled: a penalty; elsewhere, also in one's own: a free kick", str(kinds)); var l := []
	for had in 6: var x := fouled(3, 2, Vector2.ZERO); var m: FbSim = x[0]; m.dead = {}; m.phase = FbSim.Phase.LIVE; m.fouls = [5, had]; FbDuel.foul(m, m.players[3], m.players[0]); l.append(m.dead.k)
	ok(l == ["free", "free", "free", "pen", "pen", "pen"], "R4 the fourth foul of a team and every one after it", str(l))
func _penalty() -> void:
	var goals := 0; var n := 60; var odd := []; var late := []; var kick_off := 0; var goal_kick := 0; var first_touch := 0
	for i in n:
		var x := fouled(3, i, Vector2(11.0, 1.0 - (i % 3))); var m: FbSim = x[0]; var ai: FbAI = x[1]; var c := m.clock; var k := 0; var kicked := -1; var miss := false; var up := 1.0; m.events.clear()
		while k < 420 and m.phase != FbSim.Phase.GOAL and m.dead.get("k", "") == "pen":
			ai.think(m, its); m.step(its); k += 1; if has(m.events, "SHOT") and kicked < 0: kicked = k
			miss = miss or has(m.events, "PEN_MISS"); m.events.clear()
			if m.live(): for p in m.players: if p.id != m.dead.get("by", p.id) and p.pos.x * up > -0.85: odd.append("in front of the ball")
			if m.live() and m.dead.get("k", "") == "pen" and kicked > 0 and m.owner >= 0: odd.append("somebody took it")
		late.append(kicked); if m.clock != c: odd.append("the clock ran")
		if m.phase == FbSim.Phase.GOAL: goals += 1; kick_off += int(m.score == [1, 0] and m.starts == 1 and not miss)
		else:
			goal_kick += int(miss and m.dead.get("k", "") == "goal" and m.dead.team == 1 and m.dead.at.distance_to(FbPitch.own(1)) < 3.1); var t := -1
			for j in 260: ai.think(m, its); m.step(its); for e in m.events: if t < 0 and e.type in ["PASS", "SHOT"]: t = m.players[e.id].team
			m.events.clear(); first_touch += int(t == 1)
	ok(odd.is_empty() and late.max() <= 210, "R5 everybody stays behind the ball, nobody follows it, the clock stands", "%s kicked after %d ticks (median), last %d" % [odd.slice(0, 4), pct(late, 0.5), late.max()])
	ok(kick_off == goals and goal_kick == n - goals and first_touch == n - goals, "R5 a goal counts and the others kick off; a miss is theirs at their own goal", "%d goals, %d goal kicks, %d played by them" % [goals, goal_kick, first_touch])
	ok(goals > 0 and goals < n, "R5 it can go in and it can miss"); print("      SIMULATED: level 2 scored %d of %d penalties" % [goals, n])
func _direct() -> void:
	var r := []
	for k: String in ["free", "goal"]:
		var x := fouled(1, 3, Vector2(7.0, 1.0), {}, false); var m: FbSim = x[0]; put(m, 1, Vector2(-9.0, 6.0), Vector2.RIGHT); FbDead.begin(m, k, 0, Vector2(7.0, 1.0)); var ev := []; var i := 0
		while i < 400 and not has(ev, "GOAL") and not has(ev, "NO_GOAL"):
			i += 1; for it: FbIntent in its: it.clear()
			var t: int = 0 if not m.live() or m.dead.is_empty() else m.phase_t; its[0].shoot = t > 4 and t < 14; m.step(its); ev.append_array(m.events); m.events.clear()
		r.append("GOAL" if has(ev, "GOAL") else ("NO_GOAL" if has(ev, "NO_GOAL") else "nothing"))
	ok(r == ["GOAL", "NO_GOAL"], "R6 straight from a free kick it counts, from a goal kick it does not", str(r))
func _drill() -> void:
	var x := fouled(2, 4, Vector2(2.0, 0.0), {"free": true}); var m: FbSim = x[0]; ok(m.live() and m.dead.is_empty() and m.players[2].out == 180 and m.only == 0, "R7 in an exercise play goes on and he sits out as before")
func _matches() -> void:
	var line := []; var good := true
	for z: Array in [[1, 1], [3, 3], [2, 3], [3, 3]]:
		var sum := []; var seed_ := 90 + line.size()
		for again in 2:
			var all := FbRoster.all(); var m := FbSim.new(); var ai := FbAI.new(); m.setup(all.slice(0, z[0]), all.slice(3, 3 + z[1]), seed_, {"time": 60.0, "target": 0}); ai.setup(m, [2, 2, 2, 2, 2, 2], 91); its = []; for p in m.players: its.append(FbIntent.new())
			var h := 0; var f := 0; var i := 0; var due := 300
			while m.phase != FbSim.Phase.OVER and i < 14000:
				i += 1; ai.think(m, its); m.step(its); if i >= due and m.live() and m.owner >= 0 and m.dead.is_empty(): due = i + 700; var on := m.players[m.owner]; FbDuel.foul(m, m.nearest(on, 1 - on.team), on)
				f += int(has(m.events, "FOUL")); m.events.clear(); for p in m.players: h = hash([h, p.pos, p.vel, m.ball.pos])
			good = good and m.phase == FbSim.Phase.OVER and f >= 3; sum.append(h); if again == 0: line.append("%dv%d: %d fouls, %d ticks" % [z[0], z[1], f, i])
		good = good and sum[0] == sum[1]
	ok(good, "R8 matches with fouls come to their end, the same one for the same seed", str(line))
## What a thumb does: it waits as long as he likes within the four seconds, aims with the stick, and both buttons play the ball.
func _person() -> void:
	var r := []
	for b: String in ["shoot", "pass"]:
		var x := fouled(3, 5, Vector2(4.0, 2.0), {"human": 0}); var m: FbSim = x[0]; var ev := []; var set_ := -1
		for i in 420:
			x[1].think(m, its, [0]); its[0].clear(); its[0].move = Vector2(0.9, -0.2) if b == "shoot" else Vector2(-0.6, 0.6)
			var press := set_ >= 0 and i > set_ + 90 and i < set_ + 106; its[0].shoot = press and b == "shoot"; its[0].pass_ball = press and b == "pass"
			m.step(its); if has(m.events, "SET"): set_ = i
			ev.append_array(m.events); m.events.clear(); if m.dead.is_empty(): break
		var e := first(ev, "SHOT" if b == "shoot" else "PASS"); r.append(not e.is_empty() and e.id == 0 and e.tick > set_)
	ok(r == [true, true], "R9 he aims with the stick; SHOOT shoots and PASS passes", str(r))
	var hits := [0, 0]          # let go at the right moment, and just anywhere
	for i in 40:
		var x := fouled(3, i, Vector2(11.0, 0.0), {"human": 0}); var m: FbSim = x[0]; var me := m.players[0]; var go_ := -1; var j := 0
		while j < 420 and m.phase != FbSim.Phase.GOAL and m.dead.get("k", "") == "pen":
			j += 1; x[1].think(m, its, [0]); its[0].clear()
			if m.live() and m.dead.kicked < 0: if go_ < 0: go_ = m.phase_t + 14 if i % 2 == 1 else (m.phase_t + 12 if absf(FbDead.sway(m, me, m.tick + 12)) < 0.25 else -1)
			its[0].shoot = go_ >= 0 and m.phase_t < go_ and m.live() and m.dead.kicked < 0; m.step(its); m.events.clear()
		hits[i % 2] += int(m.phase == FbSim.Phase.GOAL)
	ok(hits[0] > hits[1] and hits[0] >= 15, "R9 a penalty is timing: let go when the mark is in the goal", "%d of 20, without looking %d of 20" % hits)
