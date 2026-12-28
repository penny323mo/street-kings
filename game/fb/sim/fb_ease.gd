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

## What the buttons of a person do by themselves, at every level (CR-228): SHOOT goes at the goal, JOCKEY goes after the man, SKILL takes him past somebody. The level only says how much help comes on top.
static func me(m: FbSim, p: FbPlayer) -> bool: return p.id == m.human_id

## Before anything is done with what he presses.
static func hands(m: FbSim, p: FbPlayer) -> void:
	if not me(m, p) or not m.live() or not m.dead.is_empty() or m.circle >= 0 or m.only >= 0: return
	if m.owner != p.id: p.burst = 0
	if p.burst > 0 and p.act == FbPlayer.Act.NONE: _past(m, p)
	if on(m, p) > 0.0:
		p.tilt = p.tilt + 1 if p.it.move.length() > FULL_TILT and not p.it.shield else 0
		if p.tilt > RUN_ON and p.stamina > 0.30 and p.charge <= 0.0 and _room(m, p): p.it.sprint = true
	if p.act != FbPlayer.Act.NONE: return
	var c := target(m, p); if c == null: return
	if p.it.shield: _chase(p, c)
	elif p.hunt > 0:          # he goes for the ball he was sent for, unless the thumb pulls him away
		var b := m.ball_at(m.tick + 8); var way := Vector2(b.x, b.z) - p.pos
		if p.it.move.length() < 0.3 or absf(p.it.move.angle_to(way)) < 1.6: p.it.move = way.normalized() * clampf(way.length() / 0.7, 0.4, 1.0); p.it.sprint = way.length() > 1.0

## The man to go after: who has the ball, or whom their pass is meant for.
static func target(m: FbSim, p: FbPlayer) -> FbPlayer:
	if m.owner >= 0: return m.players[m.owner] if m.players[m.owner].team != p.team else null
	if m.passing.is_empty() or m.passing.to < 0 or m.players[m.passing.by].team == p.team: return null
	return m.players[m.passing.to]
## JOCKEY held: far from him he runs to cut him off, close to him he stays between him and the goal, step by step. The stick shifts his place by a step; only a stick pulled right away from the man is obeyed instead.
const OFF := 1.2                             # m he stands off
const CLOSE := 2.4                           # from here on he faces him and moves sideways
static func _chase(p: FbPlayer, c: FbPlayer) -> void:
	var own := FbPitch.own(p.team); var gap := p.pos.distance_to(c.pos); var stick := p.it.move
	if stick.length() > 0.5 and absf(stick.angle_to(c.pos - p.pos)) > 2.3: return
	var soon := clampf(gap / 7.0, 0.15, 0.8); var at := c.pos + c.vel * soon; var to := at + (own - at).normalized() * minf(OFF, at.distance_to(own) * 0.6) + stick * 0.5; var d := to - p.pos
	if gap > CLOSE and d.length() > 0.8: p.it.shield = false; p.it.sprint = p.stamina > 0.08; p.it.move = d.normalized(); return
	var v := c.vel * 0.85 + d * 3.0; p.it.sprint = v.length() > p.vmax * 0.5 and p.stamina > 0.08; p.it.move = (v / (p.vmax * (0.8 if p.it.sprint else 0.56))).limit_length(1.0)

## SKILL without another wish: a move that carries the ball past the man, not one done on the spot.
static func trick(p: FbPlayer, o: FbPlayer, d: float) -> int:
	var K := FbIntent.Skill; var v := p.vel.length()
	if o == null: return K.BODY_FEINT if v > 2.0 else K.CROQUETA
	if d < 1.2: return K.ROULETTE if v > 1.5 else K.CROQUETA
	if d < 2.0: return K.ELASTICO if p.r.technique > 0.7 and v > 1.0 else K.CROQUETA
	return K.STEP_OVER if v > 2.5 else K.ELASTICO
const BURST := 34                            # ticks after the last touch in which he gets away
## How much more likely a man is to fall for it.
static func fools(m: FbSim, p: FbPlayer) -> float: return 0.15 + 0.20 * m.ease if me(m, p) else 0.0
static func daze(m: FbSim, p: FbPlayer) -> float: return 1.25 + 0.35 * m.ease if me(m, p) else 1.0
const WIDE := 0.85                           # rad: round the man, not into him
## The man in front of him has to look at a move before he can answer it: until the moment of truth he does not back away at full pace. Who has seen the same one twice hardly stops any more.
static func freeze(m: FbSim, p: FbPlayer, o: FbPlayer, k: int) -> void:
	if not me(m, p) or o == null or FbUlt.on(o, "shadow") or absf(o.fwd().angle_to(p.pos - o.pos)) > 1.3: return
	var seen: int = p.shown.get(o.id * 100 + k, 0); o.slow = maxi(o.slow, roundi((int(p.info.tell) + 14) * maxf(1.0 - 0.3 * seen, 0.1)))
static func moved(m: FbSim, p: FbPlayer) -> void:
	if not me(m, p): return
	var u: Vector2 = p.info.u; var exit: Vector2 = p.info.exit; p.burst = BURST; p.burst_to = exit if absf(u.angle_to(exit)) > WIDE else u.rotated(WIDE * float(p.info.side)); p.boost = maxi(p.boost, BURST); p.zip = maxi(p.zip, BURST)
## He gets away round the man, and then it is the way to the goal. A stick that points elsewhere leads.
static func _past(m: FbSim, p: FbPlayer) -> void:
	p.burst -= 1; var to: Vector2 = p.burst_to; var goal := (FbPitch.goal(p.team) - p.pos).normalized()
	var o := m.nearest(p, 1 - p.team); var by := o == null or (o.pos - p.pos).dot(goal) < 0.1 or o.pos.distance_to(p.pos) > 2.6
	if by and p.burst < BURST - 6 and absf(to.angle_to(goal)) < 1.8: to = goal
	if p.it.move.length() < 0.3: p.it.move = to
	elif absf(p.it.move.angle_to(to)) < 1.0: p.it.move = FbControl.turned(to, p.it.move, 0.4)
	p.it.sprint = true

## How much of the usual error a pass of his has.
static func true_pass(m: FbSim, p: FbPlayer) -> float: return 0.75 - 0.35 * m.ease if me(m, p) else 1.0

## SHOOT let go while he still faces another way: he takes the ball round to the goal first, a third of a second at most, less with a man on him.
static func turns(m: FbSim, p: FbPlayer) -> bool:
	if not me(m, p) or m.owner != p.id or p.kick.get("k", "") != "shot" or not m.dead.is_empty() or p.it.aim != Vector2.ZERO: return false
	return p.kick.left > (46 - 24 if m.pressure(p) < 0.5 else 46 - 12) and absf(p.fwd().angle_to(p.kick.aim)) > 0.7

## SHOOT: always at the goal. The stick up or down chooses the corner, a stick let go the widest gap.
static func aim(m: FbSim, p: FbPlayer) -> Vector2:
	var from := m.ball.flat(); var goal := FbPitch.goal(p.team); var half := FbPitch.GOAL_W * 0.5 - 0.50 - 0.15 * m.ease; var w := p.it.move; var z := 0.0
	if w.length() <= 0.3:          # nobody in the way: the middle
		if m.players.any(func(o: FbPlayer) -> bool: return o.team != p.team and o.out <= 0 and Geometry2D.get_closest_point_to_segment(o.pos, from, goal).distance_to(o.pos) < 1.4): z = clampf((FbAI.chance(m, p, p.pos).aim as Vector2).y, -half, half)
	else:
		var x := w.normalized().x * FbPitch.ahead(p.team); z = signf(w.y) * half if absf(w.normalized().y) > 0.2 else 0.0
		if x > 0.2: z = clampf(from.y + w.y / absf(w.x) * absf(goal.x - from.x), -half, half)
	return (Vector2(goal.x, z) - from).normalized()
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
