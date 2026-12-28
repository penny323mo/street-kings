class_name FbControl
extends RefCounted
## Ball at the feet. The ball is always free: a man changes its way only by a touch, and he can only touch what his foot gets to at that tick.
## Between two touches his legs work to be in the right place for the next one; the ball never comes to him, he goes to it.
const LOW := 0.42                            # middle of the ball: higher than this it is not a dribble touch
const CHEST := 1.45                          # and up to here he can kill it with foot, thigh or chest
const AHEAD := 0.45; const SIDE := 0.13
const CLOSE := 1.05                          # a ball this near to its man is his: only a tackle takes it off him
const SLIDE := FbBall.MU * FbPitch.G         # m/s2 a sliding ball loses

static func place_for(b: Vector3, u: Vector2, f: int, ahead := AHEAD, side := SIDE) -> Vector2: return Vector2(b.x, b.z) - u * ahead - Vector2(-u.y, u.x) * (side * f)
static func turned(from: Vector2, to: Vector2, most: float) -> Vector2: return from.rotated(clampf(from.angle_to(to), -most, most))
## How hard it is for him to be at p in so many ticks: 1 is all his legs can do, INF more than he can run.
static func effort(p: FbPlayer, at: Vector2, ticks: int) -> float:
	var end := (at - p.pos) * 2.0 / (ticks * FbPitch.TICK) - p.vel
	if end.length() > p.vmax * 1.04 or absf(at.x) > FbPitch.HALF_L - 0.1 or absf(at.y) > FbPitch.HALF_W - 0.1: return INF
	var a := p.pull_to(at, ticks); return a.length() / maxf(p.legs(p.vel, a, a.dot(p.vel) < 0.0), 0.1)

## The earliest tick from k0 on at which a foot of his can be at the ball. free: any foot (he has not just touched it); else the feet take turns in whole steps.
static func find(m: FbSim, p: FbPlayer, dir: Vector2, k0: int, k1: int, high := LOW, free := false, most := 0.92) -> Dictionary:
	var ahead := Vector2.ZERO; var st := 0.0; var aim := dir; var u1 := Vector2.ZERO; var most_v := p.vmax * 1.04 + 0.001
	for k in range(k0, k1 + 1):
		var b := m.ball_at(m.tick + k)
		if b.y > high: continue
		var flat := Vector2(b.x, b.z); var go := flat - p.pos; var far := go.length()
		if far > 0.6 + p.vmax * (k + 1) * FbPitch.TICK: continue
		var s := (k + 1) * FbPitch.TICK; if (go * 2.0 / s - p.vel).length() - 0.94 / s > most_v: continue          # he stands within 47 cm of the ball whichever way he takes it: wherever that is, he would have to run faster than he can (see effort)
		if st == 0.0: ahead = p.fwd(); st = p.step_ticks(maxf(p.vel.length(), 1.5)); aim = dir if dir != Vector2.ZERO else ahead; u1 = turned(ahead, aim, 0.9)          # only now: mostly the ball is out of reach in every tick
		var n := (m.tick + k - p.touched) / st; var whole := maxf(roundf(n), 1.0); var any := free or whole > 3.0
		if not any and absf(n - whole) > 0.2 * whole: continue
		var feet: Array = [1, -1] if any else [p.foot_last if int(whole) % 2 == 0 else -p.foot_last]
		var drift := flat - p.pos - p.vel * ((k + 1) * FbPitch.TICK * 0.6); var u0 := drift.normalized() if drift.length() > 0.3 else ahead; var ways: Array[Vector2] = []
		for u: Vector2 in [u1, turned(u0, aim, 0.45), u0]: if absf(ahead.angle_to(u)) <= 0.12 * k + 0.3: ways.append(u)
		var best := most; var out := {}
		for f: int in feet:
			for u in ways:
				var at := place_for(b, u, f); var e := effort(p, at, k + 1)
				if e < best: best = e; out = {"k": k, "tick": m.tick + k, "foot": f, "p": at, "u": u, "at": b}
		if not out.is_empty(): return out
	return {}

# ---- the man on the ball ----
static func dribble(m: FbSim, p: FbPlayer) -> void:
	var sv := p.it.move * p.top(true); var nt := p.next_touch; var go := sv.normalized() if sv.length() > 0.3 else Vector2.ZERO
	p.guard = p.it.shield; if p.it.shield: sv = _guard(m, p, sv)
	if nt.is_empty() or nt.path != m.path_no or nt.tick < m.tick:
		var b := m.ball.flat_vel().length()
		if go == Vector2.ZERO and b < 0.6 and m.ball.flat().distance_to(p.pos) < FbPlayer.REACH: p.want = Vector2.ZERO; p.next_touch = {}; p.spot = {}; return          # it lies at his feet
		_plan(m, p, go, FbPlayer.LEAD, 70)
	else:
		var left: int = nt.tick - m.tick; var a: Vector2 = nt.asked
		var change: bool = (a == Vector2.ZERO) != (go == Vector2.ZERO) or (go != Vector2.ZERO and absf(a.angle_to(go)) > 0.35) or (p.it.sprint and not nt.sprint)
		if change:                                             # another way or another pace: the next touch comes sooner, if a foot gets there
			nt.asked = go; nt.sprint = p.it.sprint; nt.dir = go
			if left > FbPlayer.LEAD + 2: _plan(m, p, go, FbPlayer.LEAD, left - 1, true)
		elif p.zip > 0 and left > FbPlayer.LEAD + 2 and m.tick % 3 == 0: _plan(m, p, go, FbPlayer.LEAD, left - 1, true)          # he does not wait for his stride: at the ball as soon as his legs get him there
	_follow(m, p, sv)

static func _plan(m: FbSim, p: FbPlayer, go: Vector2, k0: int, k1: int, keep := false) -> void:
	var f := find(m, p, go, k0, k1)
	if f.is_empty() and not keep: f = find(m, p, go, k0, k1, LOW, true)
	if f.is_empty():
		if not keep: p.next_touch = {}; p.spot = {}
		return
	p.next_touch = {"foot": f.foot, "tick": f.tick, "at": f.at, "dir": go, "asked": go, "sprint": p.it.sprint, "path": m.path_no}; p.spot = {"p": f.p, "u": f.u, "tick": f.tick}

## His run between two touches: the way he wants to go, bent just so much that he meets the ball.
static func _follow(m: FbSim, p: FbPlayer, sv: Vector2) -> void:
	if p.spot.is_empty():                                      # it has run away from him: after it
		var b := m.ball_at(m.tick + 14); p.want = (Vector2(b.x, b.z) - p.pos).normalized() * p.vmax * (1.0 if p.it.sprint else 0.85); p.look = FbPitch.yaw(p.want); return
	var left: int = p.spot.tick - m.tick + 1; var at: Vector2 = p.spot.p; p.look = FbPitch.yaw(p.spot.u); p.want = sv
	var q: Vector2 = p.foresee(sv, left)[0]; var e := at - q; var s := left * FbPitch.TICK
	if e.length() < (0.25 if p.zip <= 0 else 2.0): p.pull = p.push(p.vel, sv) / FbPitch.TICK + e * 2.0 / (s * s)
	else: p.pull = p.pull_to(at, left)
	p.pulled = true

## With SHIELD he puts his body between the ball and the nearest man and walks.
static func _guard(m: FbSim, p: FbPlayer, sv: Vector2) -> Vector2:
	var o := m.nearest(p, 1 - p.team); if o == null or o.pos.distance_to(p.pos) > 2.6: return sv
	var away := (p.pos - o.pos).normalized(); return (sv.limit_length(p.vmax * 0.38) + away * 0.5).limit_length(p.vmax * 0.42)

## The contact of a dribble touch: he sends the ball to where his other foot will be some whole steps later.
static func touch(m: FbSim, p: FbPlayer) -> void:
	var nt := p.next_touch; var f: int = nt.foot; var rel := m.ball.flat() - p.pos
	p.next_touch = {}; p.spot = {}
	if rel.length() > FbPlayer.REACH + 0.03 or m.ball.pos.y > LOW + 0.05: return
	m.touched(p, f)
	send_on(m, p, f, 0.0)

## err: how much of a first touch went wrong (0 for a touch of a running dribble).
## out: the speed he wants after it, if not what the stick says (the last touch of a skill move).
static func send_on(m: FbSim, p: FbPlayer, f: int, err: float, out := Vector2.ZERO) -> void:
	var sv := p.it.move * p.top(true); if p.it.shield: sv = _guard(m, p, sv)
	if out != Vector2.ZERO: sv = out
	var go := sv.normalized() if sv.length() > 0.3 else Vector2.ZERO; var fast := p.it.sprint and p.charge <= 0.0 and sv.length() > p.vmax * 0.75          # who is about to shoot keeps it close, else his foot has to run after it first
	if p.charge > 0.0 and not p.it.shield: sv *= 0.85
	var press := m.pressure(p)
	if go == Vector2.ZERO:                                     # he stops it
		m.ball.vel = FbPitch.up(p.vel * 0.12) + _off(m, p, err); m.ball.spin = FbBall.rolling(m.ball.flat_vel()); m.fresh()
		if p.vel.length() > 0.8 or err > 0.25: _plan(m, p, go, FbPlayer.LEAD, 60)
		return
	var st := p.step_ticks(maxf(p.vel.length() * 0.5 + sv.length() * 0.5, 1.5)); var steps := 3 if fast and p.vel.length() > p.vmax * 0.55 else 1
	var ticks := maxi(roundi(st * steps * (lerpf(1.14, 0.92, p.r.dribbling) if fast else 1.0)), FbPlayer.LEAD)
	var q := p.foresee(sv, ticks + 0); var run: Vector2 = q[1]; var u := run.normalized() if run.length() > 1.0 else turned(p.fwd(), go, 1.6)
	if p.it.shield: var o := m.nearest(p, 1 - p.team); if o != null and o.pos.distance_to(p.pos) < 2.6: u = turned(p.fwd(), (p.pos - o.pos).normalized(), 1.2)
	var nf := -f if steps % 2 == 1 else f; var at: Vector2 = q[0]
	var raw := at + u * (AHEAD + (0.05 if fast else 0.0)) + Vector2(-u.y, u.x) * (SIDE * nf); var to := FbPitch.clamp_in(raw, FbPitch.R + 0.02)
	if _over(m, p, raw, go): return
	send(m.ball, to, ticks)
	# no touch is perfect: the faster he runs and the closer they are, the more it strays
	var v := m.ball.flat_vel(); var wild := lerpf(5.0, 1.2, p.r.dribbling) * (0.5 + 0.10 * v.length()) * (1.0 + 0.6 * press) * (1.0 + 0.5 * p.tired())
	var long_ := 1.0 + m.rng.randfn() * lerpf(0.055, 0.015, p.r.dribbling)
	if fast and m.rng.randf() < lerpf(0.13, 0.02, p.r.dribbling) * (1.0 + press): long_ += m.rng.randf_range(0.10, 0.28)          # a heavy one
	v = v.rotated(deg_to_rad(m.rng.randfn() * wild)) * long_
	m.ball.vel = Vector3(v.x, 0.0, v.y) + _off(m, p, err); m.fresh()
	p.next_touch = {"foot": nf, "tick": m.tick + ticks, "at": m.ball_at(m.tick + ticks), "dir": go, "asked": go, "sprint": p.it.sprint, "path": m.path_no}
	var b: Vector3 = p.next_touch.at; p.spot = {"p": place_for(b, u, nf, AHEAD + (0.05 if fast else 0.0)), "u": u, "tick": m.tick + ticks}
	if effort(p, p.spot.p, ticks + 0) > 1.3 or b.y > LOW: p.next_touch = {}; p.spot = {}          # too far off: he will have to look for it

## The next touch would be behind the goal line and the way there leads between the posts: he pushes it in, he does not stop it in front of the line as he would in front of the boards.
static func _over(m: FbSim, p: FbPlayer, raw: Vector2, go: Vector2) -> bool:
	var s := FbPitch.ahead(p.team); var b := m.ball.flat(); var gap := FbPitch.HALF_L - b.x * s; var d := raw - b
	if raw.x * s < FbPitch.HALF_L - FbPitch.R or go.x * s < 0.5 or d.x * s < 0.05 or gap < 0.0: return false
	var cross := b.y + d.y * gap / (d.x * s); var most := FbPitch.GOAL_W * 0.5 - FbPitch.R - 0.06
	if absf(cross) > most + 0.45: return false          # not between the posts
	var way := (Vector2(FbPitch.HALF_L * s, clampf(cross, -most, most)) - b).normalized().rotated(deg_to_rad(m.rng.randfn() * lerpf(5.0, 1.2, p.r.dribbling))); var v := maxf(p.vel.length() * 1.1, 4.0)
	m.ball.vel = FbPitch.up(way * v); m.ball.spin = FbBall.rolling(way * v); m.fresh(); return true
static func _off(m: FbSim, _p: FbPlayer, err: float) -> Vector3:
	if err <= 0.0: return Vector3.ZERO
	var a := m.rng.randf_range(-PI, PI); var s := err * m.rng.randf_range(1.0, 3.6); return Vector3(sin(a) * s, 0.0, cos(a) * s)

static var _g := FbBall.new()
## Speed and spin for a ball on the ground that has to be at a place in so many ticks. A push slides first: that is why a ball runs away from the foot and then waits for the next one.
static func send(ball: FbBall, to: Vector2, ticks: int) -> void:
	var from := ball.pos; var d := to - Vector2(from.x, from.z); var l := d.length(); var s := ticks * FbPitch.TICK
	ball.pos.y = maxf(ball.pos.y, FbPitch.R)
	if l < 0.04: ball.vel = Vector3.ZERO; ball.spin = Vector3.ZERO; return
	var on := d / l; var v := l / s + 0.5 * SLIDE * minf(s, 0.45); var roll := clampf(1.0 - FbBall.STICK * SLIDE * s / v, -0.5, 0.6)
	for i in 3:
		_g.pos = from; _g.vel = FbPitch.up(on * v); _g.spin = FbBall.rolling(on * v * roll); _g.area = -1; var free := true
		for k in ticks: _g.step(); free = free and _g.hits.is_empty()
		if not free: break
		v = maxf(v + (l - (_g.flat() - Vector2(from.x, from.z)).dot(on)) / s * 1.15, 0.05)
	ball.vel = FbPitch.up(on * v); ball.spin = FbBall.rolling(on * v * roll)

# ---- a ball that is nobody's, or on its way ----
## May he go for it now? Never through a man who has it at his feet.
static func open(m: FbSim, p: FbPlayer) -> bool:
	if m.tick < p.lock or m.tick < p.aware or p.out > 0 or p.fooled > 0 or (m.only >= 0 and m.only != p.team) or not m.dead.is_empty(): return false
	if m.circle == p.team and p.it.move.length() < 0.2 and p.kick.is_empty(): return false          # a kick-off waits until he wants it
	if m.owner < 0: return true
	var o := m.players[m.owner]
	if o.team == p.team: return false
	var next: int = o.next_touch.get("tick", m.tick + 40); return m.ball.flat().distance_to(o.pos) > CLOSE and next - m.tick > 6 and o.act != FbPlayer.Act.SKILL
## Looks for the ball on its way and starts to take it down when it is near enough.
static func take(m: FbSim, p: FbPlayer) -> bool:
	if not open(m, p): return false
	var f := find(m, p, p.it.move, FbPlayer.HIT_MIN[FbPlayer.Act.TRAP], 13, CHEST, true, 0.85)
	if f.is_empty(): return false
	if m.owner < 0 and f.at.y > 0.35 and not _clear(m, p, Vector2(f.at.x, f.at.z)): return false          # a ball that comes down: who stands in front of him has it, nobody reaches through a man
	if m.owner >= 0:                                          # the foot of the man on the ball is there first
		var o := m.players[m.owner]; if o.next_touch.get("tick", 1 << 30) <= f.tick or not _clear(m, p, Vector2(f.at.x, f.at.z)): return false
	p.start(FbPlayer.Act.TRAP, f.k + 5, {"foot": f.foot, "hit": f.k, "at": f.at, "kind": "foot" if f.at.y < 0.6 else ("thigh" if f.at.y < 1.0 else "chest"), "power": 0.0, "path": m.path_no}); p.spot = {"p": f.p, "u": f.u, "tick": f.tick}
	return true
static func _clear(m: FbSim, p: FbPlayer, to: Vector2) -> bool:          # no opponent's body stands between him and the ball
	for o in m.players:
		if o.team != p.team and Geometry2D.get_closest_point_to_segment(o.pos, p.pos, to).distance_to(o.pos) < (0.40 if not m.passing.is_empty() and m.passing.to == o.id and o.vel.length() < 2.0 else 0.22): return false          # who waits for the ball makes himself broad
	return true

## The contact of a first touch.
static func trap(m: FbSim, p: FbPlayer) -> void:
	var rel := m.ball.flat() - p.pos
	if rel.length() > FbPlayer.REACH + 0.05 or m.ball.pos.y > CHEST + 0.1: p.finish(); return
	var foe := m.last_touch >= 0 and m.players[m.last_touch].team != p.team; var v := m.ball.vel - FbPitch.up(p.vel); var s := v.length(); var h := maxf(m.ball.pos.y - 0.3, 0.0)
	var round_ := absf(p.fwd().angle_to(Vector2(-v.x, -v.z))) if s > 2.0 else 0.0
	# what makes a ball hard to kill: its speed, its height, coming from the side or from behind, a man close by, his own run; it is easier for a man who has seen it come and waits for it
	var hard := 0.055 * maxf(s - 3.0, 0.0) + 0.22 * h + 0.10 * maxf(round_ - 0.9, 0.0) + 0.18 * m.pressure(p) + 0.022 * p.vel.length() + 0.15 * p.tired() + (0.10 if foe else 0.0) - (0.14 if not m.passing.is_empty() and m.passing.to == p.id and m.tick - m.passing.tick > 30 and p.vel.length() < 2.0 else 0.0) - (0.25 if not m.passing.is_empty() and m.players[m.passing.by].team == p.team and FbUlt.on(m.players[m.passing.by], "tide") else 0.0)
	var fail: float = 1.0 / (1.0 + exp((lerpf(0.30, 0.80, p.r.control) + 0.20 - hard) / 0.12)); var err: float = absf(m.rng.randfn()) * 0.30 * (1.0 - 0.75 * p.r.control) * (0.4 + hard)
	if foe and FbUlt.on(p, "net"): fail *= 0.25; err *= 0.5
	var bad := m.rng.randf() < fail; var was := m.ball.vel; m.took(p, not bad); m.touched(p, p.info.foot, "TRAP" if not bad else "")
	if bad:                                                   # it comes off him
		m.emit("TRAP", p.id, {"foot": p.info.foot, "ok": false}); m.owner = -1; m.loose(p, 10)
		var back := Vector2(was.x, was.z).normalized(); var a := m.rng.randf_range(-1.1, 1.1); var out := (-back).rotated(a) if m.rng.randf() < 0.6 else back.rotated(a)
		m.ball.vel = FbPitch.up(out * clampf(s * m.rng.randf_range(0.18, 0.42), 1.2, 7.0) + p.vel * 0.5, m.rng.randf_range(0.0, 2.2)); m.ball.spin *= 0.3; m.fresh(); p.lock = m.tick + 14; p.slow = 8; p.stats.lost += 1; return
	m.emit("TRAP", p.id, {"foot": p.info.foot, "ok": true})
	if m.ball.pos.y > LOW:                                    # out of the air it drops in front of him first
		var to := p.fwd() * 0.25; m.ball.vel = FbPitch.up(p.vel + to + Vector2(m.rng.randfn(), m.rng.randfn()) * err * 1.2, -0.5); m.ball.spin = Vector3.ZERO; m.fresh(); return
	send_on(m, p, p.info.foot, err * 0.7)
