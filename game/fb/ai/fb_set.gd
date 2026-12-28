class_name FbSet
extends RefCounted
## What the computer does with a dead ball (CR-223): the man who takes it, his friends who offer themselves, the one in the wall, and those behind it.
const A := FbPlayer.Act
const K := FbIntent.PassKind
const SHOOTS := 0.20                         # chance of a shot from which on he takes it himself instead of passing

static func think(ai: FbAI, m: FbSim, intents: Array, skip: Array) -> void:
	var d: Dictionary = m.dead; ai.side = d.team; ai.side_at = m.tick; var wall := _wall(ai, m)
	for q in ai.minds:
		q.sees = d.team; q.next = m.tick; q.goal_to = 0          # whose ball it is needs no noticing
		if q.id in skip: continue
		var it: FbIntent = intents[q.id]; it.clear(); var p := m.players[q.id]
		if d.kicked >= 0 or p.act in [A.FALL, A.GETUP, A.STUMBLE, A.SLIDE] or d.cut >= 0 and m.phase == FbSim.Phase.DEAD: q.plan = {"k": "none"}
		elif p.id == d.by: _takes(ai, m, q, p, it)
		elif d.k == "pen": pass
		else: ai._go(p, it, _place(ai, m, p, wall), 0.25, m.phase == FbSim.Phase.DEAD)

# ---- the others ----
## One man stands in the line to the goal, if he has a friend to stay behind him: one against one there is no wall. Never the person: he goes where he likes.
static func _wall(ai: FbAI, m: FbSim) -> int:
	var d: Dictionary = m.dead; var best := INF; var who := -1; if d.k != "free" or m.n < 2: return -1
	for p in m.players:
		if p.team == d.team or p.id == ai.human or p.act in [A.FALL, A.GETUP]: continue
		var c := p.pos.distance_to(_in_line(m)); if c < best: best = c; who = p.id
	return who
static func _in_line(m: FbSim) -> Vector2: return m.dead.at + (FbPitch.goal(m.dead.team) - m.dead.at).normalized() * FbDead.WALL
static func _place(ai: FbAI, m: FbSim, p: FbPlayer, wall: int) -> Vector2:
	var d: Dictionary = m.dead; var at: Vector2 = d.at; var goal := FbPitch.goal(d.team); var u := (goal - at).normalized(); var side := 1.0 if at.y < 0.0 else -1.0          # where there is more room
	var men := m.players.filter(func(o: FbPlayer) -> bool: return o.team == p.team and o.id != d.by and o.id != wall and o.id != ai.human); men.sort_custom(func(a: FbPlayer, b: FbPlayer) -> bool: return a.pos.distance_to(goal) < b.pos.distance_to(goal)); var i := men.find(p)
	if p.team == d.team:          # one up the pitch beside the wall, one behind the ball
		return FbPitch.clamp_in(at + Vector2(u.x * clampf(absf(goal.x - at.x) - 3.0, 1.5, 6.0), side * 3.4), 1.0) if i == 0 else FbPitch.clamp_in(at + Vector2(-u.x * 3.2, side * 2.2), 1.0)
	if p.id == wall: return _in_line(m)
	if i == 0: return goal + ((at - goal).normalized() * 1.7).rotated(0.45 * side * signf(u.x)) if m.n > 1 else goal + (at - goal).normalized() * 2.2 + Vector2(0.0, side * 0.9)          # in front of the goal, on the side the wall leaves open
	var o: FbPlayer = null; for x in m.players: if x.team == d.team and x.id != d.by and (o == null or x.pos.distance_to(goal) < o.pos.distance_to(goal)): o = x
	return FbAI.keep_off(m, p, o.pos + (goal - o.pos).normalized() * 1.2 if o != null else goal)

# ---- the man who takes it ----
static func _takes(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	if m.phase == FbSim.Phase.DEAD: q.plan = {"k": "none"}; return
	if m.dead.k == "pen": _penalty(ai, m, q, p, it); return
	if q.plan.k != "set": q.plan = _free(ai, m, q, p)
	var pl := q.plan; it.move = pl.dir; it.aim = pl.dir
	if pl.shot: it.shoot = m.tick >= pl.from and m.tick < pl.go; it.curl = pl.curl
	else: it.pass_ball = m.tick >= pl.go and m.tick < pl.go + 4; it.pass_to = pl.to; it.pass_kind = pl.kind
static func _free(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer) -> Dictionary:
	var at := m.ball.flat(); var goal := FbPitch.goal(p.team); var far := at.distance_to(goal); var wait := 6 + int(q.L.react * 0.4); var best := {}; var top := 0.0
	if m.dead.k == "free" and far < 15.0 and not ai.only_passes:
		var pw := clampf(0.22 + far * 0.045, 0.35, 0.80); var c := FbAI.chance(m, p, at, pw, q.err * 0.2); var luck: float = c.p + 0.10 * ai.leans(p, FbArts.SHOTS)
		if luck >= SHOOTS: var aim: Vector2 = c.aim + Vector2(0, ai.rng.randfn() * float(q.L.aim) * FbAttack.strays(far)); return {"k": "set", "shot": true, "dir": (aim - at).normalized(), "from": m.tick + wait, "go": m.tick + wait + maxi(int(pw * FbKick.FULL), 6), "curl": 0.0}
	for o in m.players:
		if o.team != p.team or o.id == p.id or o.act in [A.FALL, A.GETUP]: continue
		for kind: int in [K.GROUND, K.LOFTED]:
			var w := FbAttack.pass_odds(m, p, o, kind, at, q.err * 0.2); if w.l < 1.5: continue
			var v: float = float(w.sure) * (0.35 + FbAI.worth(p.team, w.to)) + (0.15 if o.id == ai.human and o.calling > 0 else 0.0); if v > top: top = v; best = {"k": "set", "shot": false, "to": o.id, "kind": kind, "dir": ((w.to as Vector2) - at).normalized(), "go": m.tick + wait}
	return best if not best.is_empty() else {"k": "set", "shot": true, "dir": (goal - at).normalized(), "from": m.tick + wait, "go": m.tick + wait + 16, "curl": 0.0}          # alone: at the goal, over everything
## He lets go when the place he aims at swings over the middle of the goal, sooner or later by as much as his timing is off.
static func _penalty(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	const HOLD := 14
	if q.plan.k != "pen":
		var t := m.tick + HOLD + 8 + int(q.L.react * 0.3); var n := t; while n < t + 80 and FbDead.sway(m, p, n - 1) * FbDead.sway(m, p, n) > 0.0: n += 1
		q.plan = {"k": "pen", "go": maxi(n + roundi(ai.rng.randfn() * (2.5 + 12.0 * float(q.L.aim))), m.tick + 8)}
	it.shoot = m.tick >= q.plan.go - HOLD and m.tick < q.plan.go
