class_name FbAttack
extends RefCounted
## With the ball: the man on it, the man it comes to, and the two who offer themselves.
const A := FbPlayer.Act
const K := FbIntent.PassKind

# ---- the man on the ball ----
static func ball(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	for o in m.players: if o.id == ai.human and o.calling > 57 and o.team == p.team and (q.plan.k in ["drive", "hold"] or q.plan.k == "shoot" and m.tick < q.plan.go and q.plan.p < 0.6): q.next = mini(q.next, m.tick + 5); if q.plan.k == "shoot": q.plan.to_tick = mini(q.plan.to_tick, m.tick + 5)          # somebody shouts for it
	if not q.plan.k in ["drive", "shoot", "pass", "hold"] or m.tick >= q.next and q.plan.k in ["drive", "hold", "none"] or m.tick >= q.plan.get("to_tick", 0): decide(ai, m, q, p)
	act(ai, m, q, p, it)

static func act(_ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var pl := q.plan
	match pl.k:
		"shoot":
			var d: Vector2 = pl.aim - m.ball.flat(); it.move = d.normalized(); it.sprint = m.tick < pl.go and pl.get("run", false); it.shoot = m.tick < pl.go; it.curl = pl.get("curl", 0.0); it.chip = pl.get("chip", false)
		"pass":
			it.move = pl.dir; it.pass_ball = m.tick < pl.go; it.pass_to = pl.to; it.pass_kind = pl.kind
		"hold": it.shield = true; it.move = pl.dir * 0.5
		"drive": it.move = pl.dir; it.sprint = pl.fast

static func decide(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer) -> void:
	var L := q.L; var at := m.ball.flat(); var t := p.team; var goal := FbPitch.goal(t); var taste: Dictionary = p.data.fb.ai; var near := FbAI.room(m, t, p.pos); var own := FbAI.value(t, at); var opts := []
	q.next = m.tick + int(L.think); var late: bool = m.clock < 25.0 and m.score[t] < m.score[1 - t]
	# shoot
	var fresh: bool = m.tick - m.began < 240
	if m.direct < 0 and at.distance_to(goal) < 13.0:
		var pw := clampf(0.22 + at.distance_to(goal) * 0.040, 0.28, 0.75); var c := FbAI.chance(m, p, at + p.vel * 0.3, pw, q.err * 0.3, 0.18 + pw * 0.5); var v: float = c.p * 1.05 + 0.05 * taste.shoot + (0.05 if late else 0.0)
		if fresh and (c.p < 0.75 or at.distance_to(goal) > 6.0 or q.level < 3 and near < 2.5): v = -1.0          # nobody shoots straight from a kick-off unless the way is really open
		opts.append([v, {"k": "shoot", "aim": c.aim + Vector2(0, rng_n(ai) * float(L.aim)), "go": m.tick + maxi(int(pw * FbKick.FULL), 6), "to_tick": m.tick + maxi(int(pw * FbKick.FULL), 6) + 30, "curl": 0.0, "p": c.p, "run": at.distance_to(goal) > 3.5 and near > 0.9}])
	# pass
	for o in m.players:
		if o.team != t or o.id == p.id or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		for kind: int in [K.GROUND, K.THROUGH, K.LOFTED]:
			var to: Vector2 = FbKick.lead(m, p, o, kind, 0.3).p; var l := to.distance_to(at)
			if l < 2.2 or l > 15.0 or kind == K.LOFTED and l < 5.0 or kind == K.THROUGH and (o.vel.x * FbPitch.ahead(t) < 1.2): continue
			var lane := FbKick.lane(m, t, at + q.err * 0.2, to, kind == K.LOFTED); if kind == K.GROUND: lane = maxf(lane, 0.85 if lane < 0.5 and not FbKick.bank(m, p, at, to, Vector2.ZERO).is_empty() else 0.0)
			var free := FbAI.room(m, t, to); var sure := lane * clampf(0.35 + free * 0.32, 0.0, 1.0) * lerpf(0.72, 0.97, p.r.passing) * (0.72 if kind == K.LOFTED else 1.0)
			var v := sure * (FbAI.value(t, to) * lerpf(0.75, 1.25, clampf(free / 3.0, 0.0, 1.0))) - (1.0 - sure) * (0.08 + own * 0.35 + FbAI.value(1 - t, at) * 0.6 + (0.5 if fresh else 0.0)) - 0.012
			v += 0.03 * float(taste["pass"]) + (0.05 if near < 1.5 else 0.0) + ((0.60 * sure * clampf(free, 0.3, 1.0) if o.calling > 0 else 0.04 * clampf(free - 1.0, 0.0, 2.0)) if o.id == ai.human else (0.02 if o.calling > 0 else 0.0)) - (0.05 if m.tick - ai.minds[o.id].gave < 50 and to.x * FbPitch.ahead(t) < at.x * FbPitch.ahead(t) else 0.0)
			if m.direct == p.id: v += 0.05 * float((to.x - at.x) * FbPitch.ahead(t) < -1.0)          # a kick-off goes back to somebody who has room
			if at.distance_to(goal) < 9.0: v += 0.35 * FbAI.chance(m, o, to, 0.5).p * sure          # a team-mate with an open goal
			opts.append([v, {"k": "pass", "to": o.id, "kind": kind, "dir": (to - at).normalized(), "go": m.tick + (3 if l < 6.0 else 10), "to_tick": m.tick + 34}])
	# run with it
	if m.direct < 0 or m.tick % 2 == 0:
		var lose: float = 0.08 + own * 0.35 + FbAI.value(1 - t, at) * 0.6; var foes := m.players.filter(func(o: FbPlayer) -> bool: return o.team != t and o.out <= 0 and not o.act in [A.FALL, A.GETUP]); var v0 := p.vel
		for i in 14:
			var d := (goal - at).normalized() if i == 0 else ((goal - at).normalized().rotated(0.38) if i == 13 else Vector2.from_angle(TAU * i / 12.0)); var turn := absf((p.vel if p.vel.length() > 1.0 else p.fwd()).angle_to(d)); var on := maxf(v0.dot(d), 0.0); var risk := 0.0; var got := -INF; var far := 0.0
			for step in 4:                                     # how far does he get on this way before somebody is there?
				var l := 2.0 + 1.9 * step; var to := at + d * l
				if absf(to.x) > FbPitch.HALF_L - 0.7 or absf(to.y) > FbPitch.HALF_W - 0.7: break
				var s := l / lerpf(p.vmax * 0.80, on, clampf(0.4 - l * 0.03, 0.0, 1.0) if on < p.vmax * 0.8 else 0.0) + turn * 0.10
				for o: FbPlayer in foes: risk = maxf(risk, _there(o, to + q.err * 0.4, s) * lerpf(0.92, 0.62, p.r.dribbling))
				var worth := FbAI.value(t, to); var left := to.distance_to(goal)
				if left < 8.0 and risk < 0.7:                      # and what would he have there: a man in the way, or the open goal?
					var open := 0.0
					for o: FbPlayer in foes: open = maxf(open, _there(o, to.lerp(goal, 0.45), s + 0.25))
					worth = maxf(worth, 0.80 * (1.0 - 0.75 * open) * clampf(1.25 - left / 10.0, 0.0, 1.0) * clampf(absf(goal.x - to.x) / maxf(left, 0.1) * 1.4, 0.0, 1.0))
				var v := worth * (1.0 - risk) - risk * lose
				if v > got: got = v; far = l
			if got == -INF: continue
			opts.append([got + 0.030 * float(taste.dribble) - 0.010 * turn, {"k": "drive", "dir": d, "fast": far > 3.0 and turn < 0.9 and p.stamina > 0.15, "to_tick": m.tick + int(L.think)}])
	opts.append([own * 0.5 - 0.02, {"k": "hold", "dir": (p.pos - at).normalized(), "to_tick": m.tick + 24}])
	var best := -INF; var pick := {}
	for o: Array in opts:
		var v: float = o[0] + rng_n(ai) * float(L.temp) * (0.35 + own * 2.0)          # far from the goal the ideas differ by little, and so does his judgement
		if v > best: best = v; pick = o[1]
	q.why = opts; q.plan = pick
	if pick.k == "pass": q.gave = m.tick
## 0..1: is that opponent at a place in so many seconds?
static func _there(o: FbPlayer, to: Vector2, s: float) -> float:
	var l := (to - o.pos - o.vel * minf(s, 0.35)).length() - 0.75; var need := l / (o.vmax * 0.80) + 0.22
	return 1.0 / (1.0 + exp((need - s) / 0.11)) if l > 0.0 else 1.0
static func rng_n(ai: FbAI) -> float: return ai.rng.randfn()

# ---- the man the ball comes to ----
static func meet(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	if q.plan.k in ["shoot", "pass"] and m.tick < q.plan.get("to_tick", 0) and q.plan.get("first", false): act(ai, m, q, p, it); _reach(m, p, it); return
	if not p.kick.is_empty() or p.act != A.NONE and p.info.has("aim"): it.move = p.info.get("aim", p.kick.get("aim", Vector2.ZERO)); return
	var f := _reach(m, p, it)
	if f.is_empty(): return
	# time to think about playing it first time
	if f.k < 26 and f.k > 7 and m.tick >= q.next and not m.passing.is_empty() and m.only < 0:
		q.next = m.tick + 40
		if ai.rng.randf() > q.L.one: return
		var at := Vector2(f.at.x, f.at.z); var c := FbAI.chance(m, p, at, 0.55, q.err * 0.3)
		if at.distance_to(FbPitch.goal(p.team)) < 10.0 and c.p > 0.30 and m.tick - m.began > 240: q.plan = {"k": "shoot", "aim": c.aim, "go": m.tick + clampi(f.k - 8, 4, 16), "to_tick": m.tick + 44, "first": true}; return
		if FbAI.room(m, p.team, at) < 1.6:
			for o in m.players:
				if o.team != p.team or o.id == p.id or o.out > 0: continue
				var to: Vector2 = FbKick.lead(m, p, o, K.GROUND, 0.2).p
				if to.distance_to(at) > 2.5 and FbKick.lane(m, p.team, at, to) > 0.8 and FbAI.value(p.team, to) > FbAI.value(p.team, at) - 0.03: q.plan = {"k": "pass", "to": o.id, "kind": K.GROUND, "dir": (to - at).normalized(), "go": m.tick + 4, "to_tick": m.tick + 40, "first": true}; q.gave = m.tick; return

static func _reach(m: FbSim, p: FbPlayer, it: FbIntent) -> Dictionary:
	var f := FbControl.find(m, p, Vector2.ZERO, 6, 90, FbControl.CHEST, true, 0.8)
	if f.is_empty(): var b := m.ball_at(m.tick + 20); it.move = (Vector2(b.x, b.z) - p.pos).normalized(); it.sprint = true; return f
	var d: Vector2 = f.p - p.pos; var need := d.length() / maxf(f.k * FbPitch.TICK, 0.05); it.move = d.normalized() * clampf(need / (p.vmax * 0.70), 0.0, 1.0) if d.length() > 0.12 else Vector2.ZERO; it.sprint = need > p.vmax * 0.68
	return f

# ---- the two without the ball ----
static func support(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	q.plan = {"k": "none"}; var role: String = ai.roles[p.team].get(p.id, "back")
	if m.tick >= q.goal_to or p.pos.distance_to(q.goal) < 0.5 and m.tick >= q.goal_to - 25: _spot(ai, m, q, p, role)
	ai._go(p, it, q.goal, 0.35, q.fast)
	var c := m.players[m.owner] if m.owner >= 0 else null
	if c != null and c.team == p.team and m.tick % 50 == p.id * 7 and FbAI.room(m, p.team, p.pos) > 2.2 and FbKick.lane(m, p.team, m.ball.flat(), p.pos) > 0.8: it.pass_ball = true          # he is free and says so

## A place where he can be found: open to the ball, away from opponents and from his team-mate, one ahead of the ball and one behind it.
static func _spot(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, role: String) -> void:
	var t := p.team; var s := FbPitch.ahead(t); var b := m.ball.flat(); var other: FbPlayer = null; var best := -INF; var pick := p.pos
	for o in m.players: if o.team == t and o.id != p.id and o.id != m.owner: other = o
	var just := m.tick - q.gave < 70                            # he has just given it: he goes on towards the goal (give and go)
	var foe: FbPlayer = null if role == "run" and not just else FbAI.deepest(m, t); var own := FbPitch.own(t)
	for i in 16:
		var to := Vector2.ZERO
		if role == "run" or just: to = Vector2(b.x + s * ai.rng.randf_range(1.0, 7.5), ai.rng.randf_range(-6.2, 6.2)); to.x = clampf(to.x * s, -6.0, FbPitch.HALF_L - 2.2) * s
		else: to = Vector2(b.x - s * ai.rng.randf_range(-0.5, 5.0), clampf(b.y + ai.rng.randf_range(-6.5, 6.5), -6.0, 6.0)); to.x = clampf(to.x * s, -FbPitch.HALF_L + 2.5, FbPitch.HALF_L - 4.5) * s
		if i == 0: to = q.goal
		elif i < 4 and role == "run": to = Vector2(minf(b.x * s + ai.rng.randf_range(4.0, 7.0), 10.2) * s, -signf(b.y + 0.01) * ai.rng.randf_range(0.6, 3.4))          # the man in front of the goal, away from the side the ball is on
		var l := to.distance_to(b); var v := 0.9 * FbKick.lane(m, t, b, to) + 0.30 * clampf(FbAI.room(m, t, to), 0.0, 3.0) - 0.16 * absf(l - 6.5) - 0.05 * to.distance_to(p.pos) + 4.4 * FbAI.value(t, to) * (1.0 if role == "run" else 0.15)
		if other != null: v -= 0.8 * clampf((5.0 - to.distance_to(other.pos)) / 5.0, 0.0, 1.0) + 0.5 * float(absf(to.y - other.pos.y) < 1.6)
		if l < 3.2: v -= 1.0
		if foe != null and role != "run": v -= float(q.L.guard) * (1.1 * clampf((to.distance_to(own) - foe.pos.distance_to(own) + 0.6) / 2.0, 0.0, 1.0) + 0.10 * maxf(to.distance_to(foe.pos) - 3.0, 0.0))          # the last man keeps the other side's front man in view
		if i == 0: v += 0.12
		if v > best: best = v; pick = to
	q.goal = FbPitch.clamp_in(pick, 0.8); var far := pick.distance_to(p.pos); q.fast = (role == "run" or just) and far > 2.5 and ai.rng.randf() < q.L.run or far > 6.0
	q.goal_to = m.tick + ai.rng.randi_range(35, 70)
