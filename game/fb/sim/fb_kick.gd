class_name FbKick
extends RefCounted
## Passes and shots. A kick is asked for, finds its moment (when a foot can be at the ball), swings, and meets the ball where it really is. If the ball is no longer there, he kicks air.
const A := FbPlayer.Act
const G := FbPitch.G
const FULL := 26                             # ticks of holding SHOOT for full power
const WILD := [5.0, 1.6]                     # degrees a shot strays, worst and best shooter, with nothing against him
const TURN := 2.05                           # rad: a kick further round than this goes with the heel
const FOLLOW := {A.PASS: 9, A.SHOT: 16, A.CHIP: 13, A.VOLLEY: 18, A.HEADER: 12, A.BICYCLE: 40, A.BACKHEEL: 9}

const EARLY := 0.3                           # what a tap is worth that comes before the ball has left his friend's foot
## Buttons. SHOOT fills the bar while it is held and kicks on release, PASS goes at once and gets its weight from how long it is held during the swing.
## The bar in the next tick. With a hand it fills more slowly and stops when it is full: holding on costs nothing (CR-228).
static func fill(c: float, e: float) -> float: return minf(c + 1.0 / (FULL * (1.0 + 0.4 * e)), 1.2 if e <= 0.0 else 1.0)
static func buttons(m: FbSim, p: FbPlayer) -> void:
	if not p.it.shoot and p.charge <= 0.0 and p.kick.is_empty() and (not p.it.pass_ball or p.prev_pass):          # nothing pressed, nothing waiting: most men in most ticks. Whether the ball comes to him need not be asked
		p.off = false; p.charge = 0.0; return
	var has := m.owner == p.id or m.coming(p) or _near(m, p); var mine := has or p.lit.has("onetouch")          # the button is gold already while his friend swings: the press is his
	if p.charge > 0.0 and p.it.skill != FbIntent.Skill.NONE and (m.owner == p.id or m.owner < 0): p.charge = 0.0; p.off = true          # SKILL while the bar fills: he only shows the shot, or lets the ball run
	elif not p.it.shoot: p.off = false
	if p.off: pass
	elif p.it.shoot and mine: p.charge = fill(p.charge, FbEase.on(m, p)) if has else 0.001          # the bar waits until the ball is on its way: who holds on until it is there would send it over the bar
	elif p.it.shoot and p.charge > 0.0 and m.owner >= 0 and m.players[m.owner].team != p.team: p.charge = 0.0          # it was taken off him
	elif not p.it.shoot:
		if p.charge > 0.0 and mine: p.kick = {"k": "shot", "power": p.charge if has else EARLY, "left": 46, "curl": p.it.curl, "chip": p.it.chip, "aim": wants(m, p, p.mark), "art": p.mark}
		p.charge = 0.0
	if p.charge > 0.0: FbArts.aims(m, p)
	if not FbDead.pen(m, p) and (FbEase.me(m, p) and p.it.aim == Vector2.ZERO and m.owner == p.id and (p.charge > 0.0 or p.kick.get("k", "") == "shot") or p.it.aim == Vector2.ZERO and (p.mark if p.charge > 0.0 else str(p.kick.get("art", ""))) in FbArts.SHOTS or p.it.aim == Vector2.ZERO and p.it.move.length() <= 0.1 and (p.charge > 0.0 or p.kick.get("k", "") == "shot")): _round(m, p)          # nor does he need a skill to turn to the goal when the thumb leaves it to him (CR-216)
	if p.it.pass_ball and not p.prev_pass:
		if mine: p.kick = {"k": "pass", "power": 0.0, "left": 40, "kind": p.it.pass_kind, "to": p.it.pass_to, "aim": p.it.way(), "art": FbArts.pick(m, p, FbArts.PASSES)}
		elif m.owner < 0 or m.players[m.owner].team == p.team:
			if p.calling <= 0: p.called = m.tick
			p.calling = 60
	if p.kick.is_empty(): return
	p.kick.left -= 1
	if p.kick.left <= 0 or not mine: p.kick = {}; return
	if FbEase.turns(m, p): return
	if has and (p.act == A.NONE or (p.act == A.TRAP and p.t > p.info.hit)): begin(m, p)

## A thumb has pressed a golden SHOOT: he comes round to the goal while he draws back his leg. The stick still leads him, but not further than this from the line to the goal.
const ROUND := 0.6
static func _round(m: FbSim, p: FbPlayer) -> void:
	var to := (FbPitch.goal(p.team) - p.pos).normalized(); var w := p.it.move; var l := w.length()
	if l > 0.1: p.it.move = FbControl.turned(to, w, ROUND if not FbEase.me(m, p) else 0.25) * maxf(l, 0.5)
	elif absf(p.fwd().angle_to(to)) > (ROUND if not FbEase.me(m, p) else 0.25): p.it.move = to * 0.5

## A free ball close by: whoever asks for it may strike it first time.
static func _near(m: FbSim, p: FbPlayer) -> bool: var b := m.ball_at(m.tick + 14); return m.owner < 0 and p.out <= 0 and m.tick >= p.lock and m.passing.is_empty() and p.pos.distance_to(Vector2(b.x, b.z)) < 3.4
## He still holds SHOOT and the ball is nearly there: now or never. He strikes it with the power he has, instead of taking it down.
static func last_call(m: FbSim, p: FbPlayer) -> bool:
	if not FbControl.open(m, p): return false
	var f := FbControl.find(m, p, p.it.move, FbPlayer.HIT_MIN[A.TRAP], 14, FbControl.CHEST, true, 0.85); if f.is_empty(): return false
	p.kick = {"k": "shot", "power": p.charge, "left": 46, "curl": p.it.curl, "chip": p.it.chip, "aim": wants(m, p, p.mark), "art": p.mark}; p.charge = 0.0; p.off = true; begin(m, p); return p.act != A.NONE
static func aim_of(m: FbSim, p: FbPlayer) -> Vector2:
	if p.kick.k == "pass":
		if not p.kick.has("mate"): p.kick["mate"] = choose(m, p, p.kick.aim, p.kick.to, p.kick.kind)
		if p.kick.mate >= 0:
			var q: FbPlayer = m.players[p.kick.mate]; var from := m.ball.flat(); var to: Vector2 = lead(m, p, q, p.kick.kind, 0.3).p
			p.kick["via"] = bank(m, p, from, to, p.kick.aim, p.kick.get("art", "") == "boards") if p.kick.kind != FbIntent.PassKind.LOFTED and p.kick.get("art", "") != "thread" else {}
			if not p.kick.via.is_empty(): to = p.kick.via.at
			return (to - from).normalized()
	return p.kick.aim.normalized() if p.kick.aim.length() > 0.3 else (p.fwd() if p.kick.k == "pass" else shot_dir(m, p, p.fwd()))

static func begin(m: FbSim, p: FbPlayer) -> void:
	var aim := aim_of(m, p); var pass_ := p.kick.k == "pass" as bool; var free := m.owner != p.id
	var best := INF; var pick := {}; var drops: bool = not pass_ and p.height < TALL and m.passing.get("cross", false)          # a small man under a cross lets it drop past his head to where his foot is (CR-204)
	var k0: int = FbPlayer.HIT_MIN[A.PASS] if pass_ else FbPlayer.HIT_MIN[A.VOLLEY]
	for k in range(k0, 34):
		if not pick.is_empty() and k > pick.k + (10 if drops else 4): break
		var b := m.ball_at(m.tick + k); var flat := Vector2(b.x, b.z)
		if flat.distance_to(p.pos) > 0.6 + p.vmax * (k + 1) * FbPitch.TICK: continue
		var back := absf(p.fwd().angle_to(aim)); var act := A.NONE; var ahead := 0.36; var side := 0.14; var jump := 0.0; var low := 0.0          # low: he would have to stoop, a volley a moment later is better
		if b.y < 0.55:
			act = A.PASS if pass_ else (A.CHIP if p.kick.chip else A.SHOT)
			if back > TURN: act = A.BACKHEEL; ahead = 0.25
		elif b.y < 1.22: act = A.PASS if pass_ and b.y < 0.8 else A.VOLLEY; ahead = 0.42
		elif b.y < p.height * 0.93 + 0.50 and (back < 1.9 or pass_): act = A.HEADER; ahead = 0.20; side = 0.0; jump = maxf(b.y - p.height * 0.93, 0.0); low = maxf(p.height * 0.88 - b.y, 0.0) * 1.6
		elif b.y > 1.2 and b.y < 2.2 and back > 1.9 and not pass_ and p.stamina > 0.12: act = A.BICYCLE; ahead = 0.10; side = 0.10
		if act == A.NONE or k < FbPlayer.HIT_MIN[act]: continue
		if act == A.HEADER and k < 5 + int(sqrt(2.0 * jump / G) * 60.0): continue
		for f: int in ([1, -1] if act != A.HEADER else [p.foot]):
			for u: Vector2 in [FbControl.turned(p.fwd(), aim, minf(0.9, 0.08 * k)), FbControl.turned(p.fwd(), aim, 0.35), p.fwd()]:
				if act in [A.BACKHEEL, A.BICYCLE]: u = FbControl.turned(p.fwd(), -aim, 0.5)
				var over := smoothstep(1.1, 2.1, absf(u.angle_to(aim))) if act == A.HEADER else 0.0          # sent on behind him it goes over the top of his head: he stands under it and does not jump as high (CR-202)
				var at := FbControl.place_for(b, u, f, lerpf(ahead, 0.03, over), side); var e := FbControl.effort(p, at, k + 1)
				if e > 0.95: continue
				var c: float = low + (0.6 if drops and act == A.HEADER else 0.0) + e * 0.5 + (k - k0) * 0.055 + absf(u.angle_to(aim if not act in [A.BACKHEEL, A.BICYCLE] else -aim)) * 0.35 + (0.0 if f == p.foot else (0.12 if pass_ else 0.45) * (1.0 - p.r.weak_foot * 0.7))
				if c < best: best = c; pick = {"k": k, "act": act, "foot": f, "p": at, "u": u, "at": b, "jump": maxf(jump - 0.10 * over, 0.0)}
	if pick.is_empty(): return
	var i := {"foot": pick.foot, "hit": pick.k, "at": pick.at, "power": p.kick.power, "kind": p.kick.get("kind", 0) if pass_ else 0, "aim": p.kick.aim, "dir": Vector3.ZERO, "pass": pass_, "mate": p.kick.get("mate", -1), "curl": p.kick.get("curl", 0.0), "chip": p.kick.get("chip", false), "via": p.kick.get("via", {}), "first": free, "path": m.path_no, "jump": pick.jump}
	var wish := FbArts.meant(m, p, pass_); if wish != "": i["wish"] = wish
	p.kick = {}; p.start(pick.act, pick.k + FOLLOW[pick.act], i); p.spot = {"p": pick.p, "u": pick.u, "tick": m.tick + pick.k}
	if pick.act == A.BICYCLE: p.stamina = maxf(p.stamina - 0.10, 0.0)

## Every tick of a kick.
static func swing(m: FbSim, p: FbPlayer) -> void:
	var i := p.info
	if p.spot.is_empty(): p.want = p.vel * 0.7; return          # the ball was taken off him while he swung
	if p.t <= i.hit:
		if i.path != m.path_no:                               # somebody or something has touched it since: is it still in reach?
			var b := m.ball_at(m.tick + i.hit - p.t); i.path = m.path_no; i.at = b; var rel := Vector2(b.x, b.z) - p.pos
			if rel.length() < 1.2: p.spot.p = FbControl.place_for(b, p.spot.u, i.foot, 0.36, 0.14)
		if i["pass"] and p.it.pass_ball: i.power = minf(i.power + 0.075, 1.0)
		elif not i["pass"] and p.t < i.hit - 4 and p.it.way().length() > 0.5 and not FbDead.pen(m, p): i.aim = wants(m, p, i.get("wish", ""))          # the last word on the direction, until the leg comes through
		var left: int = i.hit - p.t + 1; p.pull = p.pull_to(p.spot.p, left); p.pulled = true; p.look = FbPitch.yaw(p.spot.u)
		if i.jump > 0.03 and not p.air and left <= int(sqrt(2.0 * i.jump / G) * 60.0): p.vy = sqrt(2.0 * G * i.jump); p.air = true
		if p.act == A.BICYCLE and p.t == i.hit - 14: p.vy = 2.3; p.air = true
	else:
		var hard: bool = p.act in [A.SHOT, A.VOLLEY]; p.want = p.it.move * p.top() * (0.35 if hard else (0.75 if not FbArts.doing(p, "givego") else 1.0))
		if p.act == A.BICYCLE: p.want = Vector2.ZERO
		elif p.it.move.length() > 0.3: p.look = FbPitch.yaw(p.it.move)

static func hit(m: FbSim, p: FbPlayer) -> void:
	if p.info.get("miss", false): return          # it was taken off him while he swung: his foot does not go through with it
	var i := p.info; var b := m.ball.pos; var rel := m.ball.flat() - p.pos; var head := p.act == A.HEADER
	var near := rel.length() < FbPlayer.REACH + 0.04 and b.y < (p.height + p.y + 0.12 if head else (2.3 if p.act == A.BICYCLE else 1.25)) and (not head or b.y > p.height * 0.7)
	var held := m.owner >= 0 and m.players[m.owner].team != p.team
	if not near or held or p.out > 0: m.emit("MISS_KICK", p.id, {"foot": i.foot}); i["miss"] = true; p.act_len = i.hit + 20; p.slow = 14; return
	i.at = b; m.touched(p, i.foot, "")
	if i["pass"]: _pass(m, p)
	else: _shot(m, p)
	i.dir = m.ball.vel; m.fresh()

## What makes a kick stray, on top of his skill.
static func _strain(m: FbSim, p: FbPlayer, dir: Vector2) -> float:
	var i := p.info; var off := absf(p.fwd().angle_to(dir)) if not p.act in [A.BACKHEEL, A.BICYCLE] else absf((-p.fwd()).angle_to(dir)); var run := p.vel.length() / p.vmax
	return (1.0 + 0.9 * (1.0 - p.r.weak_foot) * float(i.foot != p.foot and p.act != A.HEADER)) * (1.0 + 0.7 * m.pressure(p) * FbArts.nerve(p)) * (1.0 + 0.45 * run * run) * (1.0 + 0.9 * maxf(off - 0.5, 0.0) * (0.5 if FbEase.me(m, p) and p.act == A.SHOT else 1.0)) * (1.0 + 0.035 * (m.ball.vel - FbPitch.up(p.vel)).length() * float(i.first)) * (1.0 + 0.4 * p.tired())

# ---- passes ----
## Who gets it: the way of the stick first, then how open the lane is and how free he stands.
static func choose(m: FbSim, p: FbPlayer, stick: Vector2, to: int, kind: int) -> int:
	if to == -2: return -1          # to nobody: only away
	if to >= 0 and to < m.players.size() and m.players[to].team == p.team and to != p.id: return to
	var best := -INF; var who := -1; var b := m.ball.flat()
	for q in m.players:
		if q.team != p.team or q.id == p.id or q.out > 0: continue
		var d := q.pos - b; var l := d.length(); if l < 1.0: continue
		var s := 0.0; var near := m.nearest(q, 1 - p.team)
		if stick.length() > 0.3:
			var a := absf(stick.angle_to(d)); s -= a * (2.6 if not FbEase.me(m, p) else 2.0)
			if a > 1.25 and not FbEase.me(m, p): continue          # a pass of a person always finds a friend, the one he points at best (CR-228)
		else: s -= absf(p.fwd().angle_to(d)) * 0.4 - 0.05 * d.x * FbPitch.ahead(p.team)
		s += 0.9 * lane(m, p.team, b, q.pos, kind == FbIntent.PassKind.LOFTED) + (0.25 * clampf(near.pos.distance_to(q.pos), 0.0, 3.0) if near != null else 0.75)
		s += (0.6 if q.calling > 0 else 0.0) - 0.03 * absf(l - 6.0)
		if s > best: best = s; who = q.id
	return who
## 0..1: how free the way of a pass is. Opponents run: what counts is how near one of them can be to the ball while it is on its way, not where he stands now.
static func lane(m: FbSim, team: int, a: Vector2, b: Vector2, over := false) -> float:
	var out := 1.0; var d := b - a; var l := d.length(); if l < 0.5: return 1.0
	var u := d / l; var v := clampf(6.0 + 0.45 * l, 7.0, 12.0) if not over else l / (0.34 + 0.31 * sqrt(l)); var end := l / v
	for o in m.players:
		if o.team == team or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		var r := o.pos - a; var run := o.vel * 0.85; var w := run - u * v; var t0 := clampf(-r.dot(w) / w.length_squared(), 0.0, end)
		for i in 3:
			var t := lerpf(t0, end, i * 0.5); var way := t * v
			if over and way > 1.8: continue          # over their heads; who is there when it comes down is another question (FbAttack.pass_odds)
			var s := maxf(t - 0.15, 0.0); out = minf(out, ((o.pos + run * minf(t, 0.55)).distance_to(a + u * way) - (0.55 if not FbUlt.on(o, "net") else 1.0) - minf(4.5 * s * s, 5.0 * s)) / 0.9 + 0.15)
	return clampf(out, 0.0, 1.0)
## Where to play it for a man who runs, and how long it is on its way.
static func lead(m: FbSim, p: FbPlayer, q: FbPlayer, kind: int, weight: float) -> Dictionary:
	var from := m.ball.flat(); var to := q.pos; var v := 9.0; var s := 0.5
	for i in 3:
		var l := (to - from).length(); v = clampf((5.2 + 0.52 * l) * lerpf(0.92, 1.28, weight), 5.5, 16.0); s = _time(l, v) if kind != FbIntent.PassKind.LOFTED else 0.34 + 0.31 * sqrt(l)
		var run := q.vel * minf(s, 0.9) * 0.9
		if kind == FbIntent.PassKind.THROUGH: run = q.vel * s * 0.7 + (Vector2(FbPitch.ahead(p.team), 0.0) * 0.9 + (FbPitch.goal(p.team) - q.pos).normalized() * 0.4) * (1.3 + 1.6 * weight)
		if kind == FbIntent.PassKind.LOFTED and crossing(p.team, from, q.pos): run = (FbPitch.goal(p.team) - Vector2(FbPitch.ahead(p.team) * SPOT, 0.0) - q.pos).limit_length(1.4)          # between him and the goal, so that he attacks it: never back the way he happens to be going
		to = FbPitch.clamp_in(q.pos + run, 0.7)
	return {"p": to, "v": v, "s": s}
static func _time(l: float, v: float) -> float: return l / maxf(v * 0.80 - 0.03 * l * 4.0 * 0.5, 2.0)

## A high ball has to come down on the man it is for, chest to knee, not two metres in front of him where the first opponent takes it: how fast (along, up), from the flight itself.
const DROP := 1.0
## From the side to a friend in front of the goal it comes where he likes it: at the forehead of a tall man, at the hip of a small one, who volleys it (CR-204).
const CROSS_TO := 6.5                        # m from the goal
const AWRY := 0.20                           # how much wilder each m/s across makes a kick or a header in the air
const SPOT := 4.2                            # and this far in front of it he would like to meet it
static func crossing(team: int, from: Vector2, to: Vector2) -> bool: return to.distance_to(FbPitch.goal(team)) < CROSS_TO and absf(from.y - to.y) > 2.5
const TALL := 1.86
static func likes(q: FbPlayer) -> float: return q.height * 0.93 if q.height >= TALL else 0.92
static func loft(ball: FbBall, dir: Vector2, l: float, over := 0.0, drop := DROP) -> Vector2:          # over: metres to a man right in front of him, 0 = nobody. Then steeper, as far as the net over the cage allows
	var up_ := deg_to_rad(lerpf(48.0, 31.0, clampf((l - 4.0) / 14.0, 0.0, 1.0))); if over > 0.0: up_ = maxf(up_, minf(atan(2.0 / over), atan(15.5 / maxf(l, 9.0))))
	l = maxf(l, 2.0); var u := sqrt(l * G / sin(2.0 * up_)); var g := FbBall.new()
	for i in 4:
		g.spin = ball.spin; var at := ball.pos; var v := FbPitch.up(dir * u * cos(up_), u * sin(up_))
		for k in 150:
			v += (g._air(v) - Vector3(0.0, G, 0.0)) * FbPitch.TICK; at += v * FbPitch.TICK
			if v.y < 0.0 and at.y < drop: break
		u = minf(u * clampf(sqrt(l / maxf(Vector2(at.x - ball.pos.x, at.z - ball.pos.z).length(), 0.5)), 0.75, 1.3), 19.0)
	return Vector2(u * cos(up_), u * sin(up_))
static func _pass(m: FbSim, p: FbPlayer) -> void:
	var i := p.info; var from := m.ball.flat(); var to := Vector2.ZERO; var v := 9.0; var kind: int = i.kind; var q: FbPlayer = null; var via := {}; var cross := false
	if i.mate >= 0: q = m.players[i.mate]; var a := lead(m, p, q, kind, i.power); to = a.p; v = a.v
	else: var d: Vector2 = i.aim.normalized() if i.aim.length() > 0.3 else p.fwd(); to = from + d * 9.0; v = lerpf(8.0, 13.0, i.power)
	if q != null and not i.via.is_empty(): via = bank(m, p, from, to, i.aim); if via.is_empty(): via = i.via
	var art := FbArts.passing(m, p, not via.is_empty()); var way: Vector2 = via.at if not via.is_empty() else to; if art == "boards": way = FbArts.off_boards(m, p, way, v)
	var dir := (way - from).normalized(); var skill: float = p.r.passing
	var wild := lerpf(5.2, 1.3, skill) * _strain(m, p, dir) * (1.35 if p.act == A.BACKHEEL else 1.0) * FbUlt.stray(p, A.PASS) * FbArts.stray(p) * FbEase.true_pass(m, p); v *= FbUlt.force(p, A.PASS) * FbArts.force(p); var yaw := deg_to_rad(m.rng.randfn() * wild); var w := 1.0 + m.rng.randfn() * lerpf(0.09, 0.025, skill)
	m.ball.spin = Vector3.ZERO
	if p.act == A.HEADER: m.ball.vel = FbPitch.up(dir.rotated(yaw) * minf(v * 0.8, 9.0) * w, 0.6)
	elif kind == FbIntent.PassKind.LOFTED:
		cross = q != null and crossing(p.team, from, to)
		m.ball.spin = Vector3(dir.y, 0, -dir.x) * -14.0; var over := 0.0
		for o in m.players:
			var e := o.pos - from; var on := e.dot(dir); if o.team != p.team and o.out <= 0 and on > 0.5 and on < 4.0 and absf(dir.cross(e)) < 0.6: over = on if over == 0.0 else minf(over, on)
		var up_ := loft(m.ball, dir, (to - from).length(), over, likes(q) if cross else DROP); m.ball.vel = FbPitch.up(dir.rotated(yaw) * up_.x * w, up_.y)
	else:
		if not via.is_empty(): v = clampf(v * 1.25 + 0.8, 7.0, 16.0)
		m.ball.vel = FbPitch.up(dir.rotated(yaw) * v * w, m.rng.randf_range(0.0, 0.5) if m.ball.pos.y < 0.2 else 0.0); m.ball.spin = FbBall.rolling(dir * v) * 0.35
	p.stats.passes += 1; m.owner = -1; m.loose(p, 0); m.passing = {"by": p.id, "to": i.mate, "tick": m.tick, "at": to, "bank": not via.is_empty(), "cross": cross}; p.lock = m.tick + 16
	if q != null: q.aware = m.tick
	if q != null: for o in m.players: if o.team == p.team and o != q and o != p and o.id != m.human_id: o.aware = m.tick + (110 if kind == FbIntent.PassKind.LOFTED else 60)          # a pass for a friend is his, the third man lets it go through (until somebody touches it)
	if FbUlt.on(p, "tide") or art in ["thread", "boards"]: FbUlt.late(m, p)
	if art == "givego": p.boost = FbArts.AWAY
	m.emit("PASS", p.id, {"to": i.mate, "kind": kind, "foot": i.foot, "bank": not via.is_empty()})

## Off the boards when the straight way is shut and that one is open, or when he points at the boards.
## sure: he means the boards, whatever the straight way looks like (FbArts).
static func bank(m: FbSim, p: FbPlayer, from: Vector2, to: Vector2, stick: Vector2, sure := false) -> Dictionary:
	var best := {}; var score := lane(m, p.team, from, to) + 0.45 if not sure else 0.2
	var w := FbPitch.HALF_W - FbPitch.R
	for s: float in [-1.0, 1.0]:
		# the boards give back about 0.6 of the speed across and keep about 0.8 along: the far side counts longer
		var a := w - s * from.y; var b := (w - s * to.y) * 1.38; if a < 0.6 or b < 0.6: continue
		var at := Vector2(lerpf(from.x, to.x, a / (a + b)), s * w); if absf(at.x) > FbPitch.HALF_L - 0.5: continue
		var open := minf(lane(m, p.team, from, at), lane(m, p.team, at, to)); var point := stick.length() > 0.3 and absf(stick.angle_to(at - from)) < 0.25 and absf(stick.angle_to(to - from)) > 0.45
		var v := open + (0.6 if point else 0.0)
		if v > score and at.distance_to(from) + at.distance_to(to) < 19.0: score = v; best = {"at": at, "open": open, "score": v}
	return best

# ---- shots ----
## The way he points. A stick that points near the goal is taken to the nearest place inside the posts, by 12 degrees at most: help for a thumb, not an aim of its own.
const HELP := 0.21
static func shot_dir(m: FbSim, p: FbPlayer, d: Vector2) -> Vector2:
	var from := m.ball.flat(); var g := FbPitch.goal_x(p.team); var x := absf(g - from.x); d = d.normalized(); if FbDead.pen(m, p): return d          # no help there: where he lets go is where it goes
	if d.x * FbPitch.ahead(p.team) < 0.15 or x < 0.3: return d
	var z := from.y + d.y / absf(d.x) * x; var in_ := clampf(z, -FbPitch.GOAL_W * 0.5 + 0.25, FbPitch.GOAL_W * 0.5 - 0.25)
	var to := (Vector2(g, in_) - from).normalized(); return FbControl.turned(d, to, HELP * clampf((0.55 - absf(d.angle_to(to))) / 0.2, 0.0, 1.0))

## Where a thumb wants the shot. A golden SHOOT is a promise (CR-142): with the stick anywhere towards the goal, or let go, it goes at the goal, at the side he points to. A stick that clearly points elsewhere is obeyed. The computer aims for itself.
const GOLDEN := 3.2
static func wants(m: FbSim, p: FbPlayer, art: String) -> Vector2:
	if FbDead.pen(m, p): return FbDead.pen_way(m, p)
	var w := p.it.way(); var from := m.ball.flat(); var goal := FbPitch.goal(p.team); if p.it.aim != Vector2.ZERO: return w
	if FbEase.me(m, p): return FbEase.aim(m, p)
	if art == "": return w if w.length() > 0.3 else (goal - from).normalized()          # SHOOT without the stick means the goal, not wherever he happens to look (CR-216)
	var d := w if w.length() > 0.3 else p.fwd(); var half := FbPitch.GOAL_W * 0.5 - 0.25
	if absf(d.angle_to(goal - from)) > GOLDEN: return w if w.length() > 0.3 else (goal - from).normalized()
	var z := signf(d.y) * half; if d.x * FbPitch.ahead(p.team) > 0.05: z = clampf(from.y + d.y / absf(d.x) * absf(goal.x - from.x), -half, half)
	return (Vector2(goal.x, z) - from).normalized()

static func _shot(m: FbSim, p: FbPlayer) -> void:
	var i := p.info; i.curl = FbUlt.curl(m, p, m.ball.flat(), shot_dir(m, p, i.aim if i.aim.length() > 0.3 else p.fwd()), i.curl); var from := m.ball.pos; var a := p.act; var tech: float = p.r.technique; var power := clampf(i.power, 0.0, 1.2)
	var d := shot_dir(m, p, i.aim if i.aim.length() > 0.3 else p.fwd()); var x := absf(FbPitch.goal_x(p.team) - from.x) / maxf(absf(d.x), 0.2); var at_goal := d.x * FbPitch.ahead(p.team) > 0.15
	var art := FbArts.shot(m, p, d) if at_goal else ""; if art == "swerve": d = FbArts.around(m, p, d); x = absf(FbPitch.goal_x(p.team) - from.x) / maxf(absf(d.x), 0.2)
	var far := clampf(x, 1.0, 22.0); var v := lerpf(12.0, lerpf(20.0, 29.0, p.r.shooting), minf(power, 1.0)); var high := lerpf(0.25, 1.25, clampf((power - 0.25) / 0.65, 0.0, 1.0)); var skill: float = p.r.finishing * 0.6 + p.r.shooting * 0.4
	var wild := lerpf(WILD[0], WILD[1], skill) * (1.0 + maxf(power - 0.75, 0.0) * 1.3); var spin := Vector3.ZERO; var sq := Vector3(d.y, 0, -d.x)          # sq: axis of top spin
	if power > 1.0: high += (power - 1.0) * 5.0          # held too long: he gets under it
	match a:
		A.CHIP: v = 0.0; high = 1.15; wild *= 0.9
		A.VOLLEY: v *= 1.05; wild *= lerpf(2.0, 1.35, tech); high = lerpf(0.5, 1.2, power)
		A.HEADER: v = lerpf(8.5, 13.5, minf(power, 1.0)) * lerpf(0.92, 1.08, p.r.strength); wild *= 2.0; high = 0.5
		A.BICYCLE: v *= 0.92; wild *= lerpf(2.6, 1.5, tech); high = lerpf(0.6, 1.3, power)
		A.BACKHEEL: v = lerpf(7.5, 11.0, minf(power, 1.0)); wild *= 2.2; high = 0.2
	if a in [A.VOLLEY, A.HEADER, A.BICYCLE]: wild *= 1.0 + AWRY * m.ball.flat_vel().length()          # a ball that comes fast from the side is hard to turn (CR-204)
	v *= 1.0 - 0.10 * p.tired(); if i.foot != p.foot and a != A.HEADER: v *= lerpf(0.86, 0.98, p.r.weak_foot)
	var lone := FbUlt.lone(m, p); wild *= _strain(m, p, d) * FbUlt.stray(p, a, lone) * FbArts.stray(p) * (1.0 - 0.35 * FbEase.on(m, p)); v *= FbUlt.force(p, a) * FbArts.force(p)
	if a in [A.SHOT, A.VOLLEY] and absf(i.curl) > 0.1: spin = Vector3(0, -i.curl * lerpf(30.0, 160.0, p.r.curve) * (1.5 if FbUlt.on(p, "bend") else FbArts.bend(p)), 0); v *= 0.92
	else: spin = sq * -lerpf(0.0, 12.0, minf(power, 1.0))
	var to := Vector3(from.x + d.x * far, high, from.z + d.y * far); var go := Vector3.ZERO
	if a == A.CHIP: go = _lift(from, to, far, lerpf(52.0, 38.0, clampf(far / 12.0, 0.0, 1.0)) - 8.0 * minf(power, 1.0)); spin = sq * -26.0
	else: go = aim_at(from, to, v, spin, p.r.curve if i.curl != 0.0 else 1.0)
	go = go.rotated(Vector3.UP, deg_to_rad(m.rng.randfn() * wild)); var side := Vector3(go.x, 0, go.z).normalized().cross(Vector3.UP); go = go.rotated(side, deg_to_rad(m.rng.randfn() * wild * 0.62))
	if from.y < 0.2: go.y = maxf(go.y, 0.0)
	m.ball.vel = go; m.ball.spin = spin; m.fresh()
	p.stats.shots += 1; m.owner = -1; m.loose(p, 0); p.lock = m.tick + 18
	var on := at_goal and m.would_score(p.team); if on: p.stats.on_target += 1; FbUlt.gain(p, 7.0)
	m.shot = {"by": p.id, "tick": m.tick, "on": on, "from": Vector2(from.x, from.z), "dir": go}
	if art != "": m.shot["art"] = art
	if lone or FbUlt.on(p, "still") and not FbDead.pen(m, p): FbUlt.spend(m, p)
	m.emit("SHOT", p.id, {"kind": a, "power": minf(power, 1.0), "foot": i.foot, "on": on, "v": go.length(), "curl": i.curl, "dir": go})

static func _lift(from: Vector3, to: Vector3, far: float, deg: float) -> Vector3:
	var a := deg_to_rad(deg); var h := to.y - from.y; var low := 2.0 * cos(a) * cos(a) * maxf(far * tan(a) - h, 0.3); var v := minf(sqrt(G * far * far / low) * (1.0 + 0.009 * far), 17.0)
	return FbPitch.up(Vector2(to.x - from.x, to.z - from.z).normalized() * v * cos(a), v * sin(a))
static var _g := FbBall.new()
## First speed so that the ball passes through a point, spin and air included. sure: how well he knows his own bend.
static func aim_at(from: Vector3, to: Vector3, v: float, spin: Vector3, sure := 1.0) -> Vector3:
	var d := to - from; var l := d.length(); var s := l / (v * 0.90); var go := (d / l + Vector3(0, 0.5 * G * s * s / l, 0)).normalized() * v; var flat := Vector3(d.x, 0, d.z).normalized(); var side := flat.cross(Vector3.UP); var far := Vector3(d.x, 0, d.z).length()
	for i in 2:
		_g.pos = from + Vector3(0, 0.02, 0); _g.vel = go; _g.spin = spin; _g.area = -1; var k := 0
		while (_g.pos - from).dot(flat) < far and k < 80:
			_g.step(); k += 1
			if _g.hits.any(func(h: Array) -> bool: return h[0] != "FLOOR"): break
		var miss := _g.pos - to; var on := maxf((_g.pos - from).dot(flat), 1.0)
		go = (go / v - side * (miss.dot(side) / on * lerpf(0.75, 1.0, sure)) - Vector3(0, miss.y / on, 0)).normalized() * v
	return go
