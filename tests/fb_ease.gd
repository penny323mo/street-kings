extends SceneTree
## A hand for the person who plays football at the easy levels (CR-228): the bar, the shot, the tackle, JOCKEY without the stick, running at full tilt; and nothing of it at the hard levels or for the computer.
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _init() -> void: _go.call_deferred()
func sim(e: float, n := 1) -> FbSim:
	var all := FbRoster.all(); var m := FbSim.new(); m.setup(all.slice(0, n), all.slice(3, 3 + n), 7, {"human": 0, "ease": e})
	var its := []; for p in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	m.circle = -1; m.direct = -1; m.only = -1; m.began = -999; m.played = -999; return m
func give(m: FbSim, at: Array, i: int) -> void:
	for k in m.players.size(): m.players[k].pos = at[k]; m.players[k].vel = Vector2.ZERO; m.players[k].face = FbPitch.yaw(Vector2(FbPitch.ahead(m.players[k].team), 0)); m.players[k].look = m.players[k].face
	m.ball.place(m.players[i].pos + Vector2(0.45 * FbPitch.ahead(m.players[i].team), 0.13)); m.fresh(); m.owner = i; m.last_touch = i; m.players[i].touched = m.tick - 20; m.events.clear()
func _go() -> void:
	ok(FbEase.of(0) == 1.0 and FbEase.of(1) > FbEase.of(2) and FbEase.of(2) > 0.0 and FbEase.of(3) == 0.0 and FbEase.of(4) == 0.0, "E1 the hand grows less with the level, none at the two hard ones")
	for e: float in [0.0, 1.0]:
		var c := 0.0; for i in 90: c = FbKick.fill(c, e)
		ok(is_equal_approx(c, 1.2 if e == 0.0 else 1.0), "E2 help %.0f: the bar after a second and a half" % e, "%.2f" % c)
		var on := 0          # a shot with the stick a little beside the goal
		for s in 60:
			var m := sim(e); m.rng.seed = 40 + s; give(m, [Vector2(5.5, 1.0), Vector2(-9, 5)], 0); var its := [FbIntent.new(), FbIntent.new()]
			for t in 110:
				its[0].move = Vector2(1.0, -0.45).normalized(); its[0].shoot = t < 45; m.step(its)
				var hit := m.events.filter(func(x: Dictionary) -> bool: return x.type == "SHOT"); if not hit.is_empty(): on += int(hit[0].on); break
				m.events.clear()
		if e == 0.0: set_meta("on", on)
		else: ok(on > int(get_meta("on")) and on >= 40, "E3 held too long and not quite at the goal: on target", "%d of 60, without help %d" % [on, get_meta("on")])
	for lv in [0, 3]:
		var won := 0; var tries := 0; var e := FbEase.of(lv)
		for s in 40:          # TACKLE tapped once while the other man runs past with the ball
			var m := sim(e); m.rng.seed = 90 + s; give(m, [Vector2(0.0, 0.2), Vector2(2.6, 0.0)], 1); var its := [FbIntent.new(), FbIntent.new()]
			for t in 70:
				its[1].move = Vector2(-0.7, 0.0); its[0].tackle = t == 6; m.step(its)
				for x in m.events: if x.type == "TACKLE" and x.id == 0: tries += 1; won += int(x.ok)
				m.events.clear()
		if lv == 3: ok(won < int(get_meta("won")), "E4 one tap on TACKLE wins the ball more often with help", "%d of 40, without %d" % [get_meta("won"), won])
		else: set_meta("won", won)
	for e: float in [0.0, 1.0]:
		var m := sim(e); give(m, [Vector2(-3.0, 3.0), Vector2(3.0, 0.0)], 1); var its := [FbIntent.new(), FbIntent.new()]; its[0].shield = true
		for t in 120: its[1].move = Vector2(-0.45, 0.25); m.step(its)
		var c := m.players[1].pos; var own := FbPitch.own(0); var p := m.players[0].pos; var line := Geometry2D.get_closest_point_to_segment(p, c, own).distance_to(p)
		ok(line < 0.7 and p.distance_to(c) < 2.6, "E5 help %.0f: JOCKEY held without the stick, between him and the goal, at every level" % e, "%.2f beside the line, %.1f m off him" % [line, p.distance_to(c)])
		m = sim(e); give(m, [Vector2(-9.0, 5.0), Vector2(9.0, -5.0)], 1); its = [FbIntent.new(), FbIntent.new()]; its[0].move = Vector2.RIGHT
		for t in 60: m.step(its)
		ok((m.players[0].vel.length() > m.players[0].vmax * 0.8) == (e > 0.0), "E6 help %.0f: a stick pushed all the way runs" % e, "%.1f of %.1f m/s" % [m.players[0].vel.length(), m.players[0].vmax])
	for q: Array in [[0.0, 0.0], [0.0, 0.7], [-0.5, 0.7]]:          # passed by a step: round him and level again, not behind his back all the way (CR-234)
		var m := sim(q[1]); var u := FbPitch.own(0).normalized(); var at := -u * 5.0; give(m, [at - u * 0.9 + u.orthogonal() * float(q[0]), at], 1); var p := m.players[0]; var c := m.players[1]; p.vel = u * 3.0; c.vel = u * 4.0; var its := [FbIntent.new(), FbIntent.new()]; var most := -9.0
		for i in 90:
			for it: FbIntent in its: it.clear()
			its[1].move = u; its[1].sprint = true; its[0].shield = true; m.step(its); most = maxf(most, (p.pos - c.pos).dot(u))
			if m.owner == 0: most = 9.0; break
		ok(most > 0.2, "E8b help %.1f: JOCKEY gets level again with a man who has gone past" % q[1], "%.2f m ahead of him at best" % most)
	for e: float in [0.0, 1.0]:
		var m := sim(e); give(m, [Vector2(6.0, -3.0), Vector2(-2.0, 2.0)], 1); var its := [FbIntent.new(), FbIntent.new()]; var p := m.players[0]; var c := m.players[1]; its[0].shield = true          # far behind him, the thumb still on the stick
		for t in 200: its[1].move = Vector2(-0.4, 0.0); its[0].move = (c.pos - p.pos).normalized() * 0.6; m.step(its); if m.owner != 1: break
		ok(p.pos.distance_to(c.pos) < 2.4, "E8 help %.0f: JOCKEY runs after a man far away" % e, "%.1f m off him" % p.pos.distance_to(c.pos))
		var good := 0
		for s in 40:          # SHOOT while he runs away from the goal
			m = sim(e); m.rng.seed = 300 + s; give(m, [Vector2(4.0, 2.0), Vector2(-11, -6)], 0); its = [FbIntent.new(), FbIntent.new()]
			for t in 130:
				its[0].move = Vector2(-1.0, 0.1).normalized(); its[0].shoot = t > 5 and t < 20; m.step(its); var hit := m.events.filter(func(y: Dictionary) -> bool: return y.type == "SHOT"); if hit.is_empty(): m.events.clear(); continue
				var to := FbPitch.goal(0) - m.ball.flat(); good += int(absf(to.angle_to(Vector2(hit[0].dir.x, hit[0].dir.z))) < 0.35); break
		ok(good >= 36, "E9 help %.0f: SHOOT goes at the goal though the stick points away" % e, "%d of 40" % good)
		var past := 0
		for s in 24:          # SKILL at a run, a man 1.6 m in front
			m = sim(e); m.rng.seed = 70 + s; give(m, [Vector2(-2.0, 0.0), Vector2(-0.4, 0.1)], 0); p = m.players[0]; p.vel = Vector2.RIGHT * 3.0; m.ball.vel = FbPitch.up(p.vel); m.fresh(); its = [FbIntent.new(), FbIntent.new()]; var ai := FbAI.new(); ai.setup(m, [1, 1], s); ai.human = 0
			for t in 70: ai.think(m, its, [0]); its[0].clear(); its[0].move = Vector2.RIGHT; its[0].skill = FbIntent.Skill.AUTO if t == 2 else FbIntent.Skill.NONE; m.step(its); if m.owner == 1: break
			past += int(m.owner == 0 and p.pos.x > m.players[1].pos.x + 0.2)
		ok(past >= 10, "E10 help %.0f: SKILL takes him past the man" % e, "%d of 24" % past)
	for w: bool in [true, false]:          # the same in play: the computer plays until a man stands in the way, then a person presses SKILL (CR-229)
		var r := take_on(w); ok(r[0] >= 10 and r[1] * 100 >= r[0] * 50, "E12 in a match, stick %s: SKILL beats the man or shakes him off" % ("at the goal" if w else "let go"), "%d of %d, he reacts %d times" % [r[1], r[0], r[2]])
	for e: float in [0.0, 1.0]:
		var got := 0; var right := 0; var n := 0
		for k in 24:          # PASS with the stick anywhere: to a friend, and to the one he points at
			var m := sim(e, 3); m.rng.seed = 500 + k; give(m, [Vector2(0, 0), Vector2(4.5, 4.0), Vector2(4.5, -4.0), Vector2(-11, 6), Vector2(-11, 0), Vector2(-11, -6)], 0); var its := []; for i in 6: its.append(FbIntent.new())
			var w := Vector2.RIGHT.rotated(k * TAU / 24.0); n += 1
			for t in 90:
				its[0].move = w; its[0].pass_ball = t in [4, 5, 6]; m.step(its); var hit := m.events.filter(func(y: Dictionary) -> bool: return y.type == "PASS"); m.events.clear(); if hit.is_empty(): continue
				got += int(hit[0].to in [1, 2]); var a1 := absf(w.angle_to(m.players[1].pos)); var a2 := absf(w.angle_to(m.players[2].pos)); right += int(absf(a1 - a2) < 0.5 or hit[0].to == (1 if a1 < a2 else 2)); break
		ok(got == n and right == n, "E11 help %.0f: a pass finds a friend whichever way he points, the nearest to it" % e, "%d and %d of %d" % [got, right, n])
	var x := sim(1.0); ok(FbEase.on(x, x.players[0]) == 1.0 and FbEase.on(x, x.players[1]) == 0.0, "E7 only the person gets it"); ok(FbEase.me(x, x.players[0]) and not FbEase.me(x, x.players[1]), "E7 and only his buttons do things by themselves")
	print("fb_ease: %d failed" % bad); quit(1 if bad else 0)
## [presses, past him or well clear of him with the ball, how often he fell for it]
func take_on(stick: bool) -> Array:
	var n := 0; var good := 0; var fool := 0; var gl := FbPitch.goal(0)
	for g in 4:
		var all := FbRoster.all(); var m := FbSim.new(); m.setup([all[g], all[g + 1], all[g + 2]], [all[(g + 3) % 6], all[(g + 4) % 6], all[(g + 5) % 6]], 900 + g, {"first": 0, "human": 0, "ease": 0.7, "time": 400.0, "target": 0})
		var its := []; for i in 6: its.append(FbIntent.new())
		var ai := FbAI.new(); ai.setup(m, [2, 1], g); var t := {}; var wait := 0
		for j in 60 * 70:
			ai.human = -1 if t.is_empty() else 0; ai.think(m, its, [] if t.is_empty() else [0]); var p := m.players[0]; var it: FbIntent = its[0]; wait -= 1
			if not t.is_empty(): it.clear()
			elif wait <= 0 and m.owner == 0 and m.live() and m.dead.is_empty() and p.act == 0 and p.charge <= 0.0 and p.kick.is_empty() and p.pos.x < 8.5 and m.tick - p.skilled > 60:
				var o := FbSkill.marker(m, p, (gl - p.pos).normalized(), 2.6); if o != null: it.clear(); it.skill = FbIntent.Skill.AUTO; t = {"j": j, "o": o, "d": o.pos.distance_to(p.pos), "fool": 0, "ok": 0}
			if not t.is_empty() and stick: it.move = (gl - p.pos).normalized()
			m.step(its); if t.is_empty(): m.events.clear(); continue
			for x in m.events: if x.type == "FOOLED" and x.by == 0: t.fool = 1
			m.events.clear(); var d: float = p.pos.distance_to(t.o.pos)
			if (m.owner == 0 or m.owner < 0 and m.last_touch == 0) and (p.pos.distance_to(gl) < t.o.pos.distance_to(gl) - 0.3 or t.fool > 0 and d > maxf(2.2, t.d + 0.4)): t.ok = 1
			if j - t.j >= 75 or m.owner >= 3 or not m.dead.is_empty() or not m.live(): n += 1; good += t.ok; fool += t.fool; t = {}; wait = 30
	return [n, good, fool]
