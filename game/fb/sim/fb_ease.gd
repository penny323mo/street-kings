class_name FbEase
extends RefCounted
## A hand for the person who plays, most of it at the easy levels and none at the two hard ones (CR-228). Never for the computer: with ease 0 nothing here changes anything, and no chance is drawn.
const BY_LEVEL := [1.0, 0.7, 0.35, 0.0, 0.0]
const HUNT := 40                             # ticks a press on TACKLE waits for a good moment, at full help
const NEAR := 2.4                            # m to the ball within which it does
const FULL_TILT := 0.92                      # of the stick
const RUN_ON := 18                           # ticks of it before he runs by himself
static func of(level: int) -> float: return BY_LEVEL[clampi(level, 0, BY_LEVEL.size() - 1)]
static func on(m: FbSim, p: FbPlayer) -> float: return m.ease if p.id == m.human_id else 0.0

## Before anything is done with what he presses: a stick pushed all the way runs, and who holds JOCKEY without the stick stays between his man and the goal.
static func hands(m: FbSim, p: FbPlayer) -> void:
	if on(m, p) <= 0.0 or not m.live() or not m.dead.is_empty(): return
	p.tilt = p.tilt + 1 if p.it.move.length() > FULL_TILT and not p.it.shield else 0
	if p.tilt > RUN_ON and p.stamina > 0.30 and p.charge <= 0.0 and _room(m, p): p.it.sprint = true
	if m.owner < 0 or m.players[m.owner].team == p.team or p.act != FbPlayer.Act.NONE: return
	var c := m.players[m.owner]; var own := FbPitch.own(p.team)
	if p.it.shield and p.it.move.length() < 0.2:
		var to := c.pos + c.vel * 0.2 + (own - c.pos).normalized() * 1.25; var v := c.vel * 0.85 + (to - p.pos) * 3.0
		if p.pos.distance_to(c.pos) < 7.0: p.it.sprint = v.length() > p.vmax * 0.5; p.it.move = (v / (p.vmax * (0.8 if p.it.sprint else 0.56))).limit_length(1.0)
	elif p.hunt > 0:          # he goes for the ball he was sent for, unless the thumb pulls him away
		var b := m.ball_at(m.tick + 8); var way := Vector2(b.x, b.z) - p.pos
		if p.it.move.length() < 0.3 or absf(p.it.move.angle_to(way)) < 1.6: p.it.move = way.normalized() * clampf(way.length() / 0.7, 0.4, 1.0); p.it.sprint = way.length() > 1.0
## With the ball he only runs when nobody is in front of him: a long touch would be theirs.
static func _room(m: FbSim, p: FbPlayer) -> bool:
	if m.owner != p.id: return true
	for o in m.players: if o.team != p.team and o.out <= 0 and o.pos.distance_to(p.pos) < 3.2 and absf(p.it.move.angle_to(o.pos - p.pos)) < 1.2: return false
	return true

## TACKLE pressed: does the leg go now? A press that comes too early is kept and used when the ball is within reach and away from the other man's feet. If that moment does not come nothing happens, and nothing is lost.
static func tackles(m: FbSim, p: FbPlayer, pressed: bool) -> bool:
	var e := on(m, p); if e <= 0.0: return pressed
	if m.owner < 0 or m.players[m.owner].team == p.team: p.hunt = 0; return pressed
	if pressed and p.pos.distance_to(m.ball.flat()) < NEAR: p.hunt = maxi(p.hunt, roundi(HUNT * maxf(e, 0.5)))
	elif pressed: return true
	if p.hunt <= 0: return false
	p.hunt -= 1; if not _good(m, p): return false
	p.hunt = 0; return true
static func _good(m: FbSim, p: FbPlayer) -> bool:
	var c := m.players[m.owner]; var b := m.ball_at(m.tick + 7); var then := Vector2(b.x, b.z); var way := then - p.pos - p.vel * FbPitch.TICK * 4.0; var next: int = c.next_touch.get("tick", m.tick + 20) - m.tick
	return way.length() < 1.0 and absf(p.fwd().angle_to(then - p.pos)) < 1.2 and FbControl._clear(m, p, then) and (then.distance_to(c.pos + c.vel * FbPitch.TICK * 7.0) > 0.5 or next > 10)
