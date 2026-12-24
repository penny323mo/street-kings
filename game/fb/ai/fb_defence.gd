class_name FbDefence
extends RefCounted
## Without the ball: one goes to the man on the ball, one shuts a lane, one stays between the ball and the goal. The jobs change hands as play moves (FbAI._jobs).
const A := FbPlayer.Act

static func play(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	q.plan = {"k": "none"}
	match ai.roles[p.team].get(p.id, "lane"):
		"press", "ball": _press(ai, m, q, p, it)
		"last": _last(ai, m, q, p, it)
		_: _lane(ai, m, q, p, it)

static func _carrier(m: FbSim, p: FbPlayer) -> FbPlayer:
	if m.owner >= 0: return m.players[m.owner] if m.players[m.owner].team != p.team else null
	if not m.passing.is_empty() and m.passing.to >= 0 and m.players[m.passing.by].team != p.team: return m.players[m.passing.to]
	return null

static func _press(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var c := _carrier(m, p); var b := m.ball.flat(); var own := FbPitch.own(p.team)
	if c == null: ai._go(p, it, FbAI.keep_off(m, p, b), 0.3, true); return
	var seen := c.pos + c.vel * 0.22 + q.err * 0.35; var gap := p.pos.distance_to(b)
	var way := (own - seen).normalized(); var stand := lerpf(1.0, 1.9, clampf((c.pos.distance_to(own) - 4.0) / 6.0, 0.0, 1.0)); var to := seen + way * stand
	it.shield = gap < 2.4 and p.pos.distance_to(own) < c.pos.distance_to(own) + 0.4          # in front of him he goes sideways, eyes on the ball
	ai._go(p, it, FbAI.keep_off(m, p, to), 0.15, gap > 2.2 or p.pos.distance_to(own) > c.pos.distance_to(own))
	if m.circle >= 0 or m.only >= 0 or p.act != A.NONE: return
	if (c.act in [A.SHOT, A.CHIP, A.VOLLEY] and c.t < c.info.hit - 3 or c.charge > 0.25) and gap < 3.2 and ai.rng.randf() < 0.10 * q.L.read: it.slide = true; return          # a leg that swings back is there to be seen
	if gap > 1.35 or m.tick - q.tackled < 42 or m.owner < 0: return
	var off := b.distance_to(c.pos); var next: int = c.next_touch.get("tick", m.tick + 20) - m.tick
	var good := (off > 0.62 or next > 14) and gap < 1.10 and absf(p.fwd().angle_to(b - p.pos)) < 0.8 and FbControl._clear(m, p, b) and not c.it.shield
	if good and ai.rng.randf() < 0.16 * q.L.read * (1.0 + 0.5 * float(p.data.fb.ai.press)) or ai.rng.randf() < q.L.bite * FbPitch.TICK: it.tackle = true; q.tackled = m.tick

## Goal side of the most dangerous man without the ball, a step into the lane to him.
static func _lane(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var b := m.ball.flat(); var own := FbPitch.own(p.team); var c := _carrier(m, p); var best := -INF; var man: FbPlayer = null
	for o in m.players:
		if o.team == p.team or o == c or o.out > 0: continue
		var v := FbAI.value(o.team, o.pos) * 3.0 + 0.5 * FbKick.lane(m, o.team, b, o.pos) - 0.06 * o.pos.distance_to(p.pos)
		if v > best: best = v; man = o
	if man == null: _last(ai, m, q, p, it); return
	var at := man.pos + man.vel * 0.25 + q.err * 0.5; var to := at + (own - at).normalized() * 1.2 + (b - at).normalized() * 1.1
	ai._go(p, it, FbAI.keep_off(m, p, to), 0.4, to.distance_to(p.pos) > 2.6); it.shield = to.distance_to(p.pos) < 1.0

## The last man: on the line from the ball to the middle of the goal, further out the further the ball is. He is a footballer, not a goalkeeper: he goes with the play.
static func _last(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var b := m.ball.flat() + q.err * 0.3; var own := FbPitch.own(p.team); var d := b - own; var l := d.length()
	var out := clampf(l * 0.46, 1.5, 9.0); var to := own + d / maxf(l, 0.1) * minf(out, maxf(l - 1.0, 0.9))
	var c := _carrier(m, p)
	if c != null and c.pos.distance_to(own) < 5.0 and p.pos.distance_to(c.pos) < 2.6 and ai.times.get(p.id, 99) < 20: _press(ai, m, q, p, it); return          # he is through: out to him
	ai._go(p, it, FbAI.keep_off(m, p, to), 0.25, to.distance_to(p.pos) > 1.8); it.shield = to.distance_to(p.pos) < 1.2 and l < 9.0
	if c != null and p.act == A.NONE and l < 8.0 and (c.act in [A.SHOT, A.VOLLEY] and c.t < c.info.hit - 2) and ai.rng.randf() < 0.05 * q.L.read: it.slide = true
