class_name HoopEase
extends RefCounted
## A hand in defence for the person who plays basketball, most of it at the easy levels and none at the two hard ones (CR-234). Never for the computer: with ease 0 nothing here changes anything, and no chance is drawn.
const BY_LEVEL := [1.0, 0.7, 0.35, 0.0, 0.0]
static func of(level: int) -> float: return BY_LEVEL[clampi(level, 0, BY_LEVEL.size() - 1)]
static func on(m: MatchSim, p: PlayerSim) -> float: return m.ease if p.id == m.human_id else 0.0
## A hand in the face of the shooter, the reach of the arm that blocks, the chance of a steal, and that it is a foul.
static func contest(m: MatchSim, p: PlayerSim, o: PlayerSim) -> float: return 1.0 + (1.0 if p.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] else 0.45) * on(m, o)
## Beside the man who goes up his hand goes up as well, not only in front of him.
static func hand(m: MatchSim, o: PlayerSim) -> bool:
	if on(m, o) <= 0.0 or m.owner < 0 or o.act != PlayerSim.Act.NONE: return false
	var h := m.players[m.owner]; return h.team != o.team and h.act in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] and o.pos.distance_to(h.pos) < 1.5
static func arm(m: MatchSim, o: PlayerSim) -> float: return 1.0 + (0.35 if mine(m, o) else 0.0) + 0.75 * on(m, o)          # the person's hand meets more of the ball at every level (CR-237, the Owner: blocks should be stronger)
static func steal(m: MatchSim, p: PlayerSim) -> float: return 0.18 * on(m, p)
static func rough(m: MatchSim, p: PlayerSim) -> float: return 1.0 - 0.6 * on(m, p)

## ---- what GUARD does by itself, at every level: the eyes of PlayerInput give where he was a moment ago
const HOME := 5.3; const TOUCH := 1.15; const TIGHT := 0.74          # m from him: while he dribbles, and while he shoots
## Passed, or left behind: he stops sliding and runs back in front of him, as anybody would. It takes more to begin than to go on with it.
static func passed(at: Vector2, me: Vector2) -> bool: return me.length() > at.length() - 0.15 and at.length() < 9.0
static func run(at: Vector2, v: Vector2, p: PlayerSim, spot: Vector2, was: bool) -> bool:
	var me := p.pos; var off := me.distance_to(spot)
	if passed(at, me): return me.distance_to(at * 0.62) > 0.5
	if v.dot(-at.normalized()) > p.vmax * p.shuffle * 0.8 and Guard.at(at, me) < 0.6: return true          # he drives, and there is nobody in his way
	return off > (0.9 if was else 1.5)
## Where to run to: ahead of a man who drives. Behind his back there is no way through him: first beside him, on the side where one is, then across in front.
static func cut(at: Vector2, v: Vector2, me: Vector2, spot: Vector2) -> Vector2:
	var u := -at.normalized(); var goes := v.dot(u); var gone := passed(at, me); if goes < 2.0 and not gone: return spot
	var now := at + v * 0.12; var off := me - now; var ahead := off.dot(u); var side := off.dot(u.orthogonal())
	if ahead < 0.45 and off.length() < 2.2: return now + u.orthogonal() * (0.85 if side >= 0.0 else -0.85) + u * (1.4 if absf(side) > 0.55 else 0.5) + v * 0.15
	var on := at + v * clampf(me.distance_to(at) / 6.0 + 0.10, 0.1, 0.45); if on.length() > at.length() or on.dot(at) < 0.0: on = at * 0.5
	return on * (0.70 if gone else 0.82)
## Far from the ring one leaves him room, a good shooter less: who runs right up to him is passed.
static func gap(h: PlayerSim, far: float) -> float: return TOUCH + clampf((far - 5.6) * 0.45, 0.0, 1.1) * lerpf(1.0, 0.55, clampf((h.data.three - 60.0) / 30.0, 0.0, 1.0))
## The push of the stick that takes him there and lets him stop there. Who has been passed does not slow down.
static func push(p: PlayerSim, to: Vector2, all_out: bool) -> Vector2:
	var d := to - p.pos; var l := d.length(); if l < 0.12: return Vector2.ZERO
	return d / l if all_out else d / l * minf(1.0, sqrt(2.0 * 6.0 * l) / (p.vmax * p.shuffle if p.stance else p.vmax))
## He has to take the ball out first: wait for him inside, on his way back in.
static func wait_in(m: MatchSim, at: Vector2, spot: Vector2) -> Vector2: return spot if m == null or m.cleared else spot.limit_length(HOME) if at.length() > 1.0 else spot
## A man who drives with a body at his hip does not reach his top speed.
static func rub(m: MatchSim, p: PlayerSim) -> float:
	if m.ease <= 0.0 or m.owner != p.id or m.human_id < 0 or Ult.wild(p): return 1.0
	var o := m.players[m.human_id]; var d := o.pos - p.pos; if o.team == p.team or d.length() > 1.25 or o.act != PlayerSim.Act.NONE or not Guard.fit(o): return 1.0
	return 1.0 - 0.22 * m.ease * clampf(d.normalized().dot((Court.HOOP - p.pos).normalized()) + 0.75, 0.0, 1.0)
## How much wider he is in the lane of a man who wants to dunk: a body in the way makes it a lay-up, and that can be answered.
static func body(m: MatchSim, p: PlayerSim, o: PlayerSim) -> float: return (0.45 + (1.0 if o.pos.distance_to(p.pos) < 1.15 and (o.pos - p.pos).dot(-p.pos.normalized()) > -0.35 else 0.0)) * on(m, o)

## ---- BLOCK and STEAL pressed a little early wait for their moment (only with help)
const WAIT := 45; const NEAR := 3.4          # ticks at full help, m
static func patience(ease: float) -> int: return roundi(WAIT * ease)
static func shoots(h: PlayerSim) -> bool: return h.act == PlayerSim.Act.SHOT and not h.info.get("wait", false) and h.t > 5 or h.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] and not h.info.get("wait", false) and h.t > int(h.info.get("takeoff", 0)) - 9
static func loose(m: MatchSim, p: PlayerSim) -> bool: return m.bstate == MatchSim.B.DRIBBLE and m.db.air and p.hand(false).distance_to(m.ball.pos) < 1.0

## ---- the ball comes off the ring (CR-237): where it will fall, when to jump, and a body that goes there. The way and the moment are for everybody, the longer leap is help
const CATCH_T := 0.8          # of the way up
static func missed(m: MatchSim) -> bool: return m.phase == MatchSim.Phase.LIVE and m.owner < 0 and (m.bstate in [MatchSim.B.REBOUND, MatchSim.B.LOOSE, MatchSim.B.BLOCKED] or m.bstate == MatchSim.B.SHOT and m.free_age > 20)
static func low(m: MatchSim) -> bool: return m.ball.pos.y < 1.6 and m.bstate != MatchSim.B.SHOT
## Where he should be: under the ball as it comes down, at a low one a little ahead of it.
static func board_at(m: MatchSim, land: Vector2) -> Vector2: return Court.flat(m.ball.pos) + Court.flat(m.ball.vel) * 0.22 if low(m) else land
## With GUARD he puts his body between the nearest opponent and that place.
static func seal(m: MatchSim, p: PlayerSim, at: Vector2) -> Vector2:
	var foe: PlayerSim = null
	for o in m.opp_team(p.team): if o.pos.distance_to(at) < 3.0 and (foe == null or o.pos.distance_to(at) < foe.pos.distance_to(at)): foe = o
	return at if foe == null else at + (foe.pos - at).limit_length(0.55)
## Now: a jump that starts here meets the ball near its top.
static func leap(m: MatchSim, p: PlayerSim) -> bool:
	if m.bstate == MatchSim.B.SHOT or m.ball.vel.y > 1.0 or p.act != PlayerSim.Act.NONE or p.air: return false
	var th := sqrt(2.0 * p.hop_h() / Court.G) * CATCH_T + PlayerSim.LOAD * Court.TICK; var y := m.ball.pos.y + m.ball.vel.y * th - 0.5 * Court.G * th * th
	var over := Court.flat(m.ball.pos) + Court.flat(m.ball.vel) * th
	return y < p.grab + p.hop_h() * 0.95 and y > p.grab - 0.35 and over.distance_to(p.pos) < 1.15 + 0.55 * on(m, p)
static func far_leap(m: MatchSim, p: PlayerSim) -> float: return 1.4 * on(m, p)          # m/s more on the way under the ball
static func hands(m: MatchSim, p: PlayerSim) -> float: return 0.16 * on(m, p)          # two men at the ball: it is rather his

## ---- in the air the body still leans to the ball a little, whoever plays, and more with help: a block and a rebound miss by a hand's breadth, not by a metre
static func mine(m: MatchSim, p: PlayerSim) -> bool: return p.id == m.human_id and m.human_id >= 0
static func drift(m: MatchSim, p: PlayerSim) -> Vector2:
	if not mine(m, p): return p.vel
	var b := m.ball; var to := Court.flat(b.pos) + Court.flat(b.vel) * 0.10 - p.pos; var l := to.length()
	if l > 1.6 or l < 0.12 or p.intent.move.length() > 0.3 and p.intent.move.dot(to / l) < -0.35: return p.vel
	var keep := 0.30 if p.act == PlayerSim.Act.REBOUND else 0.42          # so far from him the hand is on it
	if m.owner >= 0: var o := m.players[m.owner]; keep = maxf(keep, 0.0); if o.pos.distance_to(p.pos) < o.radius + p.radius + 0.06: return p.vel          # not through the shooter
	var want := to / l * clampf((l - keep) * 5.0, -0.6, 2.0 + 1.4 * on(m, p)); return p.vel.move_toward(want, (3.0 + 7.0 * on(m, p)) * Court.TICK * 2.0)
static func reach(m: MatchSim, p: PlayerSim) -> Vector2: return Vector2(3.6, 3.4 + 1.2 * on(m, p)) if mine(m, p) else Vector2(3.0, 3.4)          # from how far a jump goes at the shooter, and how fast
