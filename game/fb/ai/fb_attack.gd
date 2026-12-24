class_name FbAttack
extends RefCounted
## With the ball: the man on it, the man it comes to, and the two who offer themselves.
const A := FbPlayer.Act
const K := FbIntent.PassKind

# ---- the man on the ball ----
static func ball(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	if not q.plan.k in ["drive", "shoot", "pass", "hold"] or m.tick >= q.next and q.plan.k in ["drive", "hold", "none"] or m.tick >= q.plan.get("to_tick", 0): decide(ai, m, q, p)
	act(ai, m, q, p, it)

static func act(_ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var pl := q.plan
	match pl.k:
		"shoot":
			var d: Vector2 = pl.aim - m.ball.flat(); it.move = d.normalized(); it.shoot = m.tick < pl.go; it.curl = pl.get("curl", 0.0); it.chip = pl.get("chip", false)
		"pass":
			it.move = pl.dir; it.pass_ball = m.tick < pl.go; it.pass_to = pl.to; it.pass_kind = pl.kind
		"hold": it.shield = true; it.move = pl.dir * 0.5
		"drive": it.move = pl.dir; it.sprint = pl.fast

static func decide(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer) -> void:
	var L := q.L; var at := m.ball.flat(); var t := p.team; var goal := FbPitch.goal(t); var taste: Dictionary = p.data.fb.ai; var near := FbAI.room(m, t, p.pos); var own := FbAI.value(t, at); var opts := []
	q.next = m.tick + int(L.think); var late: bool = m.clock < 25.0 and m.score[t] < m.score[1 - t]
	# shoot
	if m.direct < 0 and at.distance_to(goal) < 13.0:
		var pw := clampf(0.30 + at.distance_to(goal) * 0.045, 0.35, 0.85); var c := FbAI.chance(m, p, at + p.vel * 0.15, pw, q.err * 0.3); var v: float = c.p * 1.05 + 0.05 * taste.shoot + (0.05 if late else 0.0)
		opts.append([v, {"k": "shoot", "aim": c.aim + Vector2(0, q.err.y * 0.25), "go": m.tick + maxi(int(pw * FbKick.FULL), 6), "to_tick": m.tick + maxi(int(pw * FbKick.FULL), 6) + 30, "curl": 0.0}])
	# pass
	for o in m.players:
		if o.team != t or o.id == p.id or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		for kind: int in [K.GROUND, K.THROUGH, K.LOFTED]:
			var to: Vector2 = FbKick.lead(m, p, o, kind, 0.3).p; var l := to.distance_to(at)
			if l < 2.2 or l > 15.0 or kind == K.LOFTED and l < 5.0 or kind == K.THROUGH and (o.vel.x * FbPitch.ahead(t) < 1.2): continue
			var lane := FbKick.lane(m, t, at + q.err * 0.2, to, kind == K.LOFTED); if kind == K.GROUND: lane = maxf(lane, 0.85 if lane < 0.5 and not FbKick.bank(m, p, at, to, Vector2.ZERO).is_empty() else 0.0)
			var free := FbAI.room(m, t, to); var sure := lane * clampf(0.35 + free * 0.32, 0.0, 1.0) * lerpf(0.72, 0.97, p.r.passing) * (0.72 if kind == K.LOFTED else 1.0)
			var v := sure * (FbAI.value(t, to) * lerpf(0.75, 1.25, clampf(free / 3.0, 0.0, 1.0)) + 0.05) - (1.0 - sure) * (0.10 + FbAI.value(1 - t, at) * 0.5)
			v += 0.03 * float(taste["pass"]) + (0.05 if near < 1.5 else 0.0) + (0.02 if o.calling > 0 else 0.0) - (0.05 if m.tick - ai.minds[o.id].gave < 50 and to.x * FbPitch.ahead(t) < at.x * FbPitch.ahead(t) else 0.0)
			if at.distance_to(goal) < 9.0: v += 0.35 * FbAI.chance(m, o, to, 0.5).p * sure          # a team-mate with an open goal
			opts.append([v, {"k": "pass", "to": o.id, "kind": kind, "dir": (to - at).normalized(), "go": m.tick + (3 if l < 6.0 else 10), "to_tick": m.tick + 34}])
	# run with it
	if m.direct < 0 or m.tick % 2 == 0:
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0) if i > 0 else (goal - at).normalized(); var to := at + d * 2.6
			if absf(to.x) > FbPitch.HALF_L - 0.7 or absf(to.y) > FbPitch.HALF_W - 0.7: continue
			var clear := 9.0
			for o in m.players:
				if o.team == t or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
				clear = minf(clear, Geometry2D.get_closest_point_to_segment(o.pos + o.vel * 0.3 + q.err * 0.4, at, to).distance_to(o.pos + o.vel * 0.3 + q.err * 0.4))
			var risk := clampf((1.35 - clear) / 1.1, 0.0, 1.0) * lerpf(0.9, 0.45, p.r.dribbling); var turn := absf((p.vel if p.vel.length() > 1.0 else p.fwd()).angle_to(d))
			var fast := clear > 1.9 and turn < 0.7 and p.stamina > 0.2 and FbAI.room(m, t, to) > 2.2
			var v := FbAI.value(t, to) * (1.0 - risk) - risk * (0.10 + own * 0.4 + FbAI.value(1 - t, at) * 0.6) + 0.035 * float(taste.dribble) - 0.012 * turn + (0.012 if fast else 0.0)
			opts.append([v, {"k": "drive", "dir": d, "fast": fast, "to_tick": m.tick + int(L.think)}])
	opts.append([own * 0.5 - 0.02, {"k": "hold", "dir": (p.pos - at).normalized(), "to_tick": m.tick + 24}])
	var best := -INF; var pick := {}
	for o: Array in opts:
		var v: float = o[0] + rng_n(ai) * float(L.temp)
		if v > best: best = v; pick = o[1]
	q.why = opts; q.plan = pick
	if pick.k == "pass": q.gave = m.tick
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
		if at.distance_to(FbPitch.goal(p.team)) < 10.0 and c.p > 0.30: q.plan = {"k": "shoot", "aim": c.aim, "go": m.tick + clampi(f.k - 8, 4, 16), "to_tick": m.tick + 44, "first": true}; return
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
	for i in 16:
		var to := Vector2.ZERO
		if role == "run" or just: to = Vector2(b.x + s * ai.rng.randf_range(1.0, 7.5), ai.rng.randf_range(-6.2, 6.2)); to.x = clampf(to.x * s, -6.0, FbPitch.HALF_L - 2.2) * s
		else: to = Vector2(b.x - s * ai.rng.randf_range(-0.5, 5.0), clampf(b.y + ai.rng.randf_range(-6.5, 6.5), -6.0, 6.0)); to.x = clampf(to.x * s, -FbPitch.HALF_L + 2.5, FbPitch.HALF_L - 4.5) * s
		if i == 0: to = q.goal
		var l := to.distance_to(b); var v := 0.9 * FbKick.lane(m, t, b, to) + 0.30 * clampf(FbAI.room(m, t, to), 0.0, 3.0) - 0.16 * absf(l - 5.5) - 0.05 * to.distance_to(p.pos) + 2.2 * FbAI.value(t, to) * (1.0 if role == "run" else 0.3)
		if other != null: v -= 0.8 * clampf((3.8 - to.distance_to(other.pos)) / 3.8, 0.0, 1.0) + 0.5 * float(absf(to.y - other.pos.y) < 1.6)
		if l < 2.6: v -= 1.0
		if i == 0: v += 0.12
		if v > best: best = v; pick = to
	q.goal = FbPitch.clamp_in(pick, 0.8); var far := pick.distance_to(p.pos); q.fast = (role == "run" or just) and far > 2.5 and ai.rng.randf() < q.L.run or far > 6.0
	q.goal_to = m.tick + ai.rng.randi_range(35, 70)
