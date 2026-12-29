class_name FbDefence
extends RefCounted
## Without the ball: one goes to the man on the ball, one shuts a lane, one stays between the ball and the goal. The jobs change hands as play moves (FbAI._jobs).
const A := FbPlayer.Act
const WAIT := 50                             # ticks he leaves a man alone who stands still with the ball, and the time he needs to notice

static func play(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent, stay := false) -> void:
	q.plan = {"k": "none"}
	if stay: _last(ai, m, q, p, it); return
	match ai.roles[p.team].get(p.id, "lane"):
		"press", "ball": _press(ai, m, q, p, it)
		"last": _last(ai, m, q, p, it)
		_: _lane(ai, m, q, p, it)

static func _carrier(m: FbSim, p: FbPlayer) -> FbPlayer:
	if m.owner >= 0: return m.players[m.owner] if m.players[m.owner].team != p.team else null
	if not m.passing.is_empty() and m.passing.to >= 0 and m.players[m.passing.by].team != p.team: return m.players[m.passing.to]
	return null

## To the man on the ball. Beaten: the shortest way to where he can still be cut off. In front of him: stay there at his pace, eyes on the ball, and go in when it is away from his feet.
static func _press(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var hunt := float(p.data.fb.ai.get("hunt", 0.0))          # a team that was announced as pressing: goes for the ball sooner and again (CR-231)
	var c := _carrier(m, p); var b := m.ball.flat(); var own := FbPitch.own(p.team); var L := q.L
	if c == null: ai._go(p, it, FbAI.keep_off(m, p, b), 0.3, true); return
	var seen := c.pos + c.vel * 0.12 + q.err * 0.35; var u := (own - seen).normalized(); var rel := p.pos - seen; var on := rel.dot(u); var off := absf(rel.cross(u)); var gap := p.pos.distance_to(b)
	q.stood = q.stood + 1 if c.vel.length() < 1.2 and gap < 3.4 and m.owner == c.id and m.circle < 0 else maxi(q.stood - 4, 0); var come := clampf((q.stood - WAIT - float(L.react)) / 45.0, 0.0, 1.0)          # he waits for him to do something, but not for ever: then he comes closer and goes for the ball
	var pace := maxf(c.vel.dot(u), 0.0); var top := p.vmax * 0.92
	if on < 0.5 or off > 0.7 + 0.45 * on:                     # he is past him, or not yet in his way
		var to := own + (seen - own).normalized() * 1.3; var far := seen.distance_to(own)
		for i in 14:
			var d := 0.9 + float(L.space) * 0.5 + i * 0.8
			if d > far - 0.8: break
			if (seen + u * d).distance_to(p.pos) / top + 0.10 < d / maxf(pace, 1.6): to = seen + u * d; break
		ai._go(p, it, FbAI.keep_off(m, p, to), 0.15, true); it.move *= float(L.back)
	else:
		var far := seen.distance_to(own); var high := clampf((far - 12.0) / 4.0, 0.0, 1.0); var stand := 0.95 + 0.7 * clampf((far - 4.0) / 5.0, 0.0, 1.0) * (1.0 - high) + float(L.space); stand = lerpf(stand, 0.80, come)          # high up the pitch he may lose him: there he goes close
		var to := FbAI.keep_off(m, p, seen + u * stand); var v := c.vel * 0.85 * clampf(1.6 - 0.2 * on, 0.0, 1.0) + (to - p.pos) * 3.2          # with him, step by step
		it.sprint = v.length() > p.vmax * 0.66; it.move = (v / (p.vmax * (1.0 if it.sprint else 0.7))).limit_length(1.0); it.shield = gap < 2.6 and v.length() < p.vmax * (0.5 if ai.leans(p, ["anchor"]) <= 0.0 else 0.75)          # who can stand firm is ready for the feint earlier
	if m.circle >= 0 or m.only >= 0 or p.act != A.NONE: return
	if not p.lit.is_empty() and _own(ai, m, q, p, it, c, on < 0.5): return
	if gap < 3.2 and _block(m, p, c) and ai.rng.randf() < 0.6 * L.read: it.slide = true; return
	if m.tick - q.tackled < (42 if hunt <= 0.0 else 30) or m.owner < 0: return
	var n := FbPitch.TICK * 8.0; var bb := m.ball_at(m.tick + 8); var then := Vector2(bb.x, bb.z); var way := then - p.pos - p.vel * n * 0.6
	if way.length() > 1.25: return
	var away := maxf(then.distance_to(c.pos + c.vel * n), b.distance_to(c.pos)); var next: int = c.next_touch.get("tick", m.tick + 20) - m.tick
	var good := (away > 0.60 or next > 12) and way.length() < 1.0 and absf(p.fwd().angle_to(then - p.pos)) < 1.2 and FbControl._clear(m, p, then) and (not c.guard or come >= 1.0 and ai.rng.randf() < 0.3)
	if good and ai.rng.randf() < L.read * (1.0 - 0.4 * FbEase.on(m, c)) * (1.0 + 0.5 * float(p.data.fb.ai.press) + 0.8 * hunt) * (1.5 if seen.distance_to(own) > 13.0 else 1.0) * (1.0 + 2.0 * come) or ai.rng.randf() < L.bite * (1.0 + 1.5 * hunt) * FbPitch.TICK: it.tackle = true; q.tackled = m.tick

## One of his own skills is there for the taking (CR-142): he sees that sooner the better he is. beaten: the man is past him; only then he throws himself after the ball.
static func _own(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent, c: FbPlayer, beaten: bool) -> bool:
	var L: float = q.L.lean
	if p.lit.has("shutter") and (c.charge > 0.15 or c.act in [A.SHOT, A.VOLLEY]) and ai.rng.randf() < 0.25 * L: it.slide = true; return true
	if m.tick - q.tackled < 42 or m.owner < 0: return false
	if (p.lit.has("hook") or p.lit.has("recover")) and ai.rng.randf() < 0.10 * L and FbControl._clear(m, p, m.ball.flat()): it.tackle = true; q.tackled = m.tick; return true
	if p.lit.has("sweep") and beaten and p.pos.distance_to(m.ball.flat()) < 2.2 and ai.rng.randf() < 0.15 * L: it.slide = true; q.tackled = m.tick; return true
	return false

## Goal side of the most dangerous man without the ball, a step into the lane to him.
static func _lane(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var b := m.ball.flat(); var own := FbPitch.own(p.team); var c := _carrier(m, p); var best := -INF; var man: FbPlayer = null
	for o in m.players:
		if o.team == p.team or o == c or o.out > 0: continue
		var v := FbAI.value(o.team, o.pos) * 3.0 + 0.5 * FbKick.lane(m, o.team, b, o.pos) - 0.06 * o.pos.distance_to(p.pos)
		if v > best: best = v; man = o
	if man == null: _last(ai, m, q, p, it); return
	var at := man.pos + man.vel * 0.25 + q.err * 0.5; var near := clampf((9.0 - at.distance_to(own)) / 5.0, 0.0, 1.0); var to := at + (own - at).normalized() * lerpf(1.3, 0.75, near) + (b - at).normalized() * lerpf(1.1, 0.55, near) + (at - own).normalized() * float(q.L.space) * 0.5          # the nearer to the goal, the closer to the man
	ai._go(p, it, FbAI.keep_off(m, p, to), 0.4, to.distance_to(p.pos) > 2.6); it.shield = to.distance_to(p.pos) < 1.0

## The last man: on the line from the ball to the middle of the goal, further out the further the ball is. He is a footballer, not a goalkeeper: he goes with the play.
static func _last(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var b := m.ball.flat() + q.err * 0.3; var own := FbPitch.own(p.team); var d := b - own; var l := d.length()
	var out := clampf(l * 0.46, 1.5, 5.6); var foe := FbAI.deepest(m, p.team); if foe != null and foe.id != m.owner: out = lerpf(out, minf(out, maxf(foe.pos.distance_to(own) - 0.5, 2.6)), q.L.guard)
	var to := own + d / maxf(l, 0.1) * minf(out, maxf(l - 1.0, 0.9))
	var c := _carrier(m, p)
	if c != null and p.pos.distance_to(c.pos) < 3.0 and FbAI.goalside(m, p, c) == 0: _press(ai, m, q, p, it); return          # he is through: out to him
	ai._go(p, it, FbAI.keep_off(m, p, to), 0.25, to.distance_to(p.pos) > 1.8); if to.distance_to(p.pos) > 1.8: it.move *= float(q.L.back)
	it.shield = to.distance_to(p.pos) < 1.2 and l < 9.0
	if c != null and l < 8.0 and _block(m, p, c) and ai.rng.randf() < 0.3 * q.L.read: it.slide = true


## Throw himself in the way? A leg that swings back is there to be seen. Only who stands in the line of the shot, and only one of them: somebody has to be on his feet for the rebound.
static func _block(m: FbSim, p: FbPlayer, c: FbPlayer) -> bool:
	if p.act != A.NONE or not c.act in [A.SHOT, A.VOLLEY] or c.t >= c.info.hit - 2: return false
	for o in m.players: if o.team == p.team and o.id != p.id and o.act in [A.BLOCK, A.SLIDE] and o.t < 14: return false
	var b := m.ball.flat(); var u := (FbPitch.own(p.team) - b).normalized(); var d := p.pos - b; return d.dot(u) > 0.3 and absf(d.cross(u)) < 0.35 + 0.14 * d.dot(u)

## A shot is on its way: to the first place on its path he can be at in time. Bodies stop balls, and a foot that is there takes it down.
static func save(ai: FbAI, m: FbSim, p: FbPlayer, it: FbIntent) -> bool:
	var own := FbPitch.own(p.team); if m.ball.vel.x * FbPitch.ahead(p.team) > -1.0: return false
	var best := INF; var to := Vector2.ZERO
	for k in range(2, 80, 2):
		var b := m.ball_at(m.tick + k); var f := Vector2(b.x, b.z)
		if absf(b.x) > absf(own.x) - 0.1: break
		if b.y > 1.7: continue
		var late := (f.distance_to(p.pos + p.vel * 0.1) - 0.3) / (p.vmax * 0.75) + 0.08 - k * FbPitch.TICK
		if late < best: best = late; to = f
		if late < 0.0: break
	if best > 0.45: return false
	ai._go(p, it, to, 0.05, true); return true
