class_name Passing
## How a pass leaves the hands, and the pass that is finished in the air (CR-028 F1, F4).
const Act := PlayerSim.Act
## What each way of passing costs and gives: [spread, ticks in which the man who guards the passer cannot touch it]
const FEEL := {"chest": [1.0, 0], "over": [1.05, 1], "one": [1.05, 1], "behind": [1.30, 5], "nolook": [1.12, 4]}
const TICKS := {"behind": 15, "over": 10}                             # ticks to the release; all others 7
static var force := ""                                    # tests and films

## The way he throws it: where the man is, how good he is, never the same twice running when there is a choice.
static func choose(m: MatchSim, p: PlayerSim, to: PlayerSim, kind: int) -> String:
	if force != "": p.last_pass = force; return force
	if kind == 1 or kind == 3: return "over"
	var a := absf(wrapf(Court.yaw(to.pos - p.pos) - p.face, -PI, PI)); var pool := {}; var near := 9.0; var tall := false
	for o in m.opp_team(p.team): var l := o.pos.distance_to(p.pos); if l < near: near = l; tall = o.reach > p.reach + 0.05
	if a < 1.1 or a > 2.4: pool["chest"] = 1.0
	if a > 0.45 and a < 2.2: pool["one"] = 0.9
	if kind == 0:
		if p.data.passing >= 78 and a > 1.0 and a < 2.7: pool["behind"] = 0.8
		if p.data.passing >= 78 and a > 0.5 and a < 1.7 and near < 3.0: pool["nolook"] = 0.9
		if near < 2.0 and not tall and a < 1.2: pool["over"] = 0.7
	if pool.is_empty(): pool["chest"] = 1.0
	if pool.size() > 1: pool.erase(p.last_pass)
	var tot := 0.0
	for k: String in pool: tot += pool[k]
	var x := m.rng.randf() * tot; var got: String = pool.keys()[-1]
	for k: String in pool:
		x -= pool[k]
		if x <= 0.0: got = k; break
	p.last_pass = got; return got

static func ready(m: MatchSim, p: PlayerSim) -> void:
	var to := m.players[p.info.to]; var st := choose(m, p, to, p.info.kind); var r := (to.pos - p.pos).dot(p.right())
	p.info["st"] = st; p.info["s"] = 1.0 if r >= 0.0 else -1.0; p.info["rel"] = TICKS.get(st, 7) + (3 if st == "over" and m.bstate == MatchSim.B.DRIBBLE else 0); p.act_len = int(p.info.rel) + 11

## The way he faces while he throws: at the man, half towards him, or anywhere but at him.
static func look(m: MatchSim, p: PlayerSim) -> float:
	var at := Court.yaw(m.players[p.info.to].pos - p.pos); return at + p.info.get("s", 1.0) * {"one": 0.55, "behind": 1.95, "nolook": 1.15}.get(p.info.get("st", "chest"), 0.0)

## Where the ball is before it leaves. [right, up, forward], u = 0 at the gather, 1 at the release.
static func hold(p: PlayerSim, u: float) -> Vector3:
	var h: float = p.data.height; var s: float = p.info.get("s", 1.0)
	match p.info.get("st", "chest"):
		"over": return Vector3(0.0, h * 0.99, lerpf(0.27, 0.31, u))
		"one": return Vector3(lerpf(0.04, 0.32, u * u) * s, h * 0.66, lerpf(0.30, 0.42, u))
		"nolook": return Vector3(lerpf(0.06, 0.45, u) * s, h * 0.63, lerpf(0.33, 0.28, u))
		"behind": var a := round_back(p, u); return Vector3(sin(a) * lerpf(0.38, 0.34, u), h * lerpf(0.55, 0.50, u), cos(a) * lerpf(0.38, 0.34, u))          # round the back, away from the man in front
	return Vector3(0.0, h * 0.68, lerpf(0.30, 0.52, u))

## The angle of the ball round the body in a pass behind the back; 0 = in front, positive = to the right.
static func round_back(p: PlayerSim, u: float) -> float: return -p.info.get("s", 1.0) * lerpf(0.55, 2.7, smoothstep(0.38, 1.04, u))

## How a ball that has just reached him is taken (CR-028 F5): off the floor, in the air, high, with one hand far out, or at the chest.
static func take(to: PlayerSim, bp: Vector3) -> String:
	if to.air: return "jump"
	var h: float = to.data.height; var side := (Court.flat(bp) - to.pos).dot(to.right())
	return "low" if bp.y < h * 0.42 else "high" if bp.y > h else "one" if absf(side) > 0.36 else "chest"
const HOP := 10                                           # ticks before a high pass arrives at which he goes up for it

# ---------------------------------------------------------------- alley-oop
const BRAKE := 14.0                                       # Moves._approach
const LEAD := 10                                          # ticks between the catch in the air and the slam
## Is he on his way to the ring, with time and legs enough to finish a high pass in the air?
static func can_oop(m: MatchSim, by: PlayerSim, to: PlayerSim) -> bool:
	var d := to.pos.length()
	return m.cleared and not to.air and to.act in [Act.NONE, Act.CATCH] and not to.screening and d > 1.2 and d < 5.4 and to.pos.y > -0.1 and to.stamina > 14.0 and to.slow == 0 and by.pos.distance_to(to.pos) > 1.6 and by.pos.distance_to(to.pos) < 10.5 and to.vel.dot(-to.pos / d) > (1.4 if d > 2.4 else 0.4)

## Everything about it is planned at the release: where he jumps, when, and where his hands meet the ball.
static func plan(m: MatchSim, to: PlayerSim, from: Vector3) -> Dictionary:
	var slam := Moves.can_dunk(to) and Moves._lane(m, to, to.pos) > Moves.dunk_lane(to) * 0.8; var a := to.pos.normalized()
	if a.y < 0.25: a = Vector2(signf(a.x) * 0.97, 0.25)
	var spot := a * (0.42 if slam else 0.80); var h := maxf(to.jump_h * 1.12, 3.24 - to.reach) if slam else to.jump_h * 0.95; var up := int(sqrt(2.0 * h / Court.G) * 60.0 * (1.0 if slam else 0.95))
	var go := maxi(ceili(to.pos.distance_to(spot) / (to.vmax * 0.92) * 60.0) - up, 8); var least := int(60.0 * maxf(0.55, 0.42 + 0.055 * Court.flat(from).distance_to(spot))); go = maxi(go, least - up - 1 + LEAD)          # the ball needs its time as well: he waits for it with his jump
	if go > 48: return {}
	var end := go + up + 1; var way := spot - to.pos; var dist := maxf(way.length(), 0.01); var v0 := to.vel.dot(way / dist); var w := dist / (end / 60.0)
	for i in 6: var dv := v0 - w; w = lerpf(w, clampf((dist - dv * absf(dv) / (2.0 * (BRAKE if dv > 0.0 else to.acc))) / (end / 60.0), 0.3, to.vmax), 0.6)          # he comes in at full speed and needs time to slow down (or to get going)
	var v := way / dist * w; var tc := end - LEAD; var tau := (tc - go) / 60.0; var vy := sqrt(2.0 * Court.G * h * (1.0 - 0.15 * to.tired()))
	var p2 := spot - v * (LEAD / 60.0); var f := -p2.normalized(); var y := maxf(vy * tau - 0.5 * Court.G * tau * tau, 0.0)
	return {"slam": slam, "spot": spot, "h": h, "go": go, "end": end, "v": v, "tc": tc, "meet": Vector3(p2.x + f.x * 0.30, y + to.reach - 0.14, p2.y + f.y * 0.30)}

## 0..1, what the AI and the button think of it.
static func chance(m: MatchSim, by: PlayerSim, to: PlayerSim) -> float:
	if not can_oop(m, by, to): return 0.0
	var near := 9.0
	for o in m.opp_team(to.team): if o.act not in [Act.STUMBLE, Act.FALL]: near = minf(near, minf(o.pos.distance_to(to.pos), o.pos.distance_to(to.pos.normalized() * 1.0) + 0.3))
	return clampf(0.60 + 0.008 * (by.data.passing - 70) + 0.003 * (maxf(to.data.dunk, to.data.layup) - 80), 0.15, 0.85) * lerpf(0.35, 1.0, clampf((near - 0.6) / 1.2, 0.0, 1.0))

static func throw_oop(m: MatchSim, p: PlayerSim, to: PlayerSim) -> bool:
	var from := m.ball.pos; var q := plan(m, to, from)
	if q.is_empty(): return false
	var sd := 0.085 * Shooting.skill(p.data.passing) * (1.0 + 0.12 * BallPlay.contest(m, p)); var at: Vector3 = q.meet + Vector3(m.rng.randfn() * sd, m.rng.randfn() * sd * 0.8, m.rng.randfn() * sd)
	BallPlay.set_free(m, MatchSim.B.PASS, Shooting.timed(from, at, q.tc / 60.0))
	m.passing = {"by": p.id, "to": to.id, "aim": Court.flat(q.meet), "T": q.tc, "kind": 3, "meet": q.meet, "tick": m.tick, "sure": Ult.on(p, "gift"), "st": "over"}
	var side := 1.0 if m.rng.randf() < 0.7 else -1.0; var inf := {"takeoff": q.go, "side": side, "v": q.v, "h": q.h, "spot": q.spot, "assist": p.id, "feet": to.pos, "oop": q.tc}
	if q.slam: inf.merge({"slam": q.end, "st": "two" if to.data.strength > 78 or m.rng.randf() < 0.5 else "one", "two": true}); inf.two = inf.st == "two"; to.start(Act.DUNK, inf); to.act_len = q.go + 90
	else: inf.merge({"rel": q.end - 1, "st": "tip", "tap": true}); to.start(Act.LAYUP, inf); to.act_len = q.go + 60
	return true

## The moment his hands should meet it. A bad pass, a body against his or a hand in the way and it goes past him.
static func caught(m: MatchSim, to: PlayerSim) -> bool:
	if not to.act in [Act.DUNK, Act.LAYUP] or not to.info.has("oop") or not to.air: return false
	var near := 9.0
	for o in m.opp_team(to.team): if o.act not in [Act.STUMBLE, Act.FALL]: near = minf(near, o.pos.distance_to(to.pos) - 0.25 * float(o.act == Act.BLOCK and o.air))
	var f := to.fwd(); var hand := Vector3(to.pos.x + f.x * 0.30, to.y + to.reach - 0.14, to.pos.y + f.y * 0.30)
	var meet: Vector3 = m.passing.meet; var miss := m.ball.pos.distance_to(meet) + maxf(0.0, hand.distance_to(meet) - 0.10)          # he watches the ball and stretches for it: what a body cost him he makes up, up to 10 cm
	return miss < (0.118 + 0.0009 * (to.data.control - 70)) * lerpf(0.80, 1.0, clampf((near - 0.62) / 0.55, 0.0, 1.0)) * (3.0 if m.passing.get("sure", false) else 1.0)
