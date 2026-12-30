class_name FbDuel
extends RefCounted
## Man against man: tackles, slides, blocks, shoulders, stumbles, fouls. Nobody takes a ball through a body, and every try that fails costs time.
const A := FbPlayer.Act
const T_REACH := 0.98                        # m from the body to a ball a stretched leg gets to
const S_REACH := 1.15                        # and lying on the ground

static func buttons(m: FbSim, p: FbPlayer) -> void:
	if p.busy() or m.owner == p.id or m.tick < p.lock or p.out > 0 or p.fooled > 0: return
	var slide_ := p.it.slide or p.ask.has("slide"); var tackle_ := FbEase.tackles(m, p, p.it.tackle or p.ask.has("tackle")); p.ask.erase("slide"); p.ask.erase("tackle")
	var art := FbArts.pick(m, p, ["shutter", "sweep"] if slide_ else ["hook", "recover"]) if slide_ or tackle_ else ""          # asked before the act begins: after that he is busy
	if slide_:
		var c := m.players[m.owner] if m.owner >= 0 else (m.players[m.shot.by] if not m.shot.is_empty() and m.tick - m.shot.tick < 20 else null)
		if art == "shutter" or art != "sweep" and c != null and c.team != p.team and (c.charge > 0.0 or c.act in [A.SHOT, A.CHIP, A.VOLLEY]) and c.pos.distance_to(p.pos) < 5.0 and p.fwd().angle_to(c.pos - p.pos) < 1.4: p.start(A.BLOCK, 28, {"hit": 4, "side": 1.0 if (m.ball.flat() - p.pos).dot(p.right()) > 0.0 else -1.0}); FbArts.goes(m, p, art, c); p.stamina = maxf(p.stamina - 0.03, 0.0); return
		if p.stamina > 0.12 and m.tick - p.slid > 150:
			p.slid = m.tick
			var to := m.ball_at(m.tick + 10); var way := Vector2(to.x, to.z) - p.pos; var d := FbControl.turned(p.fwd(), way if way.length() < 4.0 and p.it.move.length() < 0.3 or (way.length() < 4.0 and absf(p.it.move.angle_to(way)) < 0.9) else (p.it.move if p.it.move.length() > 0.3 else p.fwd()), 1.0)
			p.start(A.SLIDE, 26, {"dir": d.normalized(), "v": clampf(p.vel.dot(d.normalized()) + 1.6, 3.6, p.vmax + 0.4), "ball": false, "foot": p.foot, "hit": 8, "at": to}); FbArts.goes(m, p, art); p.stamina = maxf(p.stamina - lerpf(0.20, 0.13, p.r.stamina), 0.0)
	elif tackle_:
		var b := m.ball_at(m.tick + 7); var rel := Vector2(b.x, b.z) - p.pos
		p.start(A.TACKLE, 25, {"foot": 1 if rel.dot(p.right()) > 0.0 else -1, "hit": 7, "at": b, "done": false, "power": 0.0}); FbArts.goes(m, p, art, m.players[m.owner] if m.owner >= 0 else null); p.stamina = maxf(p.stamina - 0.02, 0.0)

static func tackle(m: FbSim, p: FbPlayer) -> void:
	var b := m.ball_at(m.tick + maxi(p.info.hit - p.t, 1)); var way := Vector2(b.x, b.z) - p.pos
	if p.t < p.info.hit: p.info.at = b
	if FbArts.doing(p, "recover") and p.t <= p.info.hit + 1: FbArts.after(m, p, Vector2(b.x, b.z)); return
	if p.t <= p.info.hit + 1: p.look = FbPitch.yaw(way); p.want = way.normalized() * clampf((way.length() - 0.55) * 7.0, 0.0, p.vmax * 0.8)
	else: p.want = p.it.move * p.top() * 0.35
## After the ball has moved: is his foot at it?
static func tackle_hit(m: FbSim, p: FbPlayer) -> void:
	if p.info.done or p.t < p.info.hit or p.t > p.info.hit + 4:
		if p.t == p.info.hit + 5 and not p.info.done: _missed(m, p)
		return
	if p.fooled > 0: _missed(m, p); return          # his leg went where the ball is not
	var rel := m.ball.flat() - p.pos; var o: FbPlayer = m.players[m.owner] if m.owner >= 0 and m.players[m.owner].team != p.team else null
	if rel.length() > (T_REACH + 0.15 * FbEase.on(m, p)) * FbArts.leg(p) or m.ball.pos.y > 0.5 or absf(p.fwd().angle_to(rel)) > 1.0 or (m.owner >= 0 and o == null) or (m.only >= 0 and m.only != p.team): return
	if not FbControl._clear(m, p, m.ball.flat()):
		if o != null and p.t == p.info.hit + 2 and not FbArts.doing(p, "recover") and m.rng.randf() < 0.25 * (1.0 - o.r.balance): stumble(m, o); foul(m, p, o)          # through the man: he is brought down
		return
	p.info.done = true; p.info.at = m.ball.pos; var win := 1.0
	if o != null:
		var gap := m.ball.flat().distance_to(o.pos); var late: int = o.next_touch.get("tick", m.tick + 20) - m.tick
		win = 0.42 + 0.44 * (p.r.tackling - 0.60 * o.r.dribbling - 0.40 * o.r.balance) + 0.55 * clampf(gap - 0.48, -0.1, 0.5) + 0.012 * minf(late - 6.0, 14.0) + 0.08 * (p.r.strength - o.r.strength) + FbUlt.tackle(p, o) + FbArts.tackle(p)
		if o.it.shield: win -= 0.16 + 0.18 * o.r.strength
		if o.act == A.SKILL: win += o.info.get("open", -0.25) - (0.30 if FbArts.doing(o, "spin") else 0.0)
		win = clampf(win - 0.12 * p.tired() + 0.20 * FbEase.on(m, p) - 0.18 * FbEase.on(m, o), 0.08, 0.90)
	if m.rng.randf() > win: m.emit("TACKLE", p.id, {"ok": false, "on": o.id}); var e := FbEase.on(m, p); p.act_len = p.t + roundi(17 - 9 * e); p.slow = roundi(14 - 9 * e); m.left_behind(p, o); return
	m.emit("TACKLE", p.id, {"ok": true, "on": o.id if o != null else -1}); p.stats.tackles += int(o != null)
	if o != null: FbUlt.gain(p, 9.0)
	if o != null: _robbed(m, o, p)
	m.touched(p, p.info.foot, "")
	if m.rng.randf() < 0.30 + 0.45 * p.r.tackling and m.pressure(p) < 0.9: m.took(p, true); FbControl.send_on(m, p, p.info.foot, 0.12); p.act_len = p.t + 5
	else:                                                     # poked away
		m.owner = -1; m.loose(p, 9); var d := p.fwd().rotated(m.rng.randf_range(-0.7, 0.7)); m.ball.vel = FbPitch.up(d * m.rng.randf_range(3.0, 6.0) + p.vel * 0.4, m.rng.randf_range(0.0, 0.8)); m.ball.spin = Vector3.ZERO; m.fresh(); p.act_len = p.t + 8
static func _missed(m: FbSim, p: FbPlayer) -> void:
	var e := FbEase.on(m, p); p.info.done = true; p.act_len = p.t + roundi(15 - 8 * e); p.slow = roundi(10 - 6 * e); m.emit("TACKLE", p.id, {"ok": false, "on": m.owner})
static func _robbed(m: FbSim, o: FbPlayer, by: FbPlayer) -> void:
	m.emit("STEAL", by.id, {"from": o.id}); m.owner = -1; o.slow = 12; o.lock = m.tick + 16; lost(o)
## The ball has been taken from him: nothing he had in mind with it happens any more. A leg that is swinging already is pulled back (his spot is empty, that is how the picture knows).
static func lost(o: FbPlayer) -> void:
	o.stats.lost += 1; o.next_touch = {}; o.spot = {}; o.kick = {}; o.charge = 0.0
	if o.busy() and o.act != A.TRAP and not (o.info.has("hit") and o.t > o.info.hit and o.act != A.SKILL): o.act_len = mini(o.act_len, o.t + 12); o.info["miss"] = true

static func slide(_m: FbSim, p: FbPlayer) -> void:
	p.look = FbPitch.yaw(p.info.dir); p.info.v = maxf(p.info.v - (1.5 if p.t < 6 else (11.0 if not FbArts.doing(p, "sweep") else 7.0)) * FbPitch.TICK, 0.0); p.vel = p.info.dir * p.info.v          # he goes where he threw himself
static func slide_hit(m: FbSim, p: FbPlayer) -> void:
	if p.t < 4 or p.t > 24: return
	var tip: Vector2 = p.pos + p.info.dir * (0.45 + minf(p.t - 4, 4) * (S_REACH - 0.45) / 4.0)
	for o in m.players:                                       # legs in his way
		if o.team == p.team or o.out > 0 or o.y > 0.35 or o.act in [A.FALL, A.GETUP] or p.info.get("man", -1) == o.id: continue
		if Geometry2D.get_closest_point_to_segment(o.pos, p.pos, tip).distance_to(o.pos) < 0.30 and p.info.v > 1.2:
			p.info["man"] = o.id
			if p.info.ball:
				if m.rng.randf() < 0.55 * (1.2 - o.r.balance): stumble(m, o)
			elif Geometry2D.get_closest_point_to_segment(m.ball.flat(), p.pos, tip).distance_to(m.ball.flat()) > 0.34: fall(m, o); foul(m, p, o); return
	if p.info.ball or m.ball.pos.y > 0.45 or (m.only >= 0 and m.only != p.team): return
	var c := Geometry2D.get_closest_point_to_segment(m.ball.flat(), p.pos, tip)
	if c.distance_to(m.ball.flat()) > 0.30: return
	p.info.ball = true; p.info.at = m.ball.pos; p.info.hit = p.t; var o: FbPlayer = m.players[m.owner] if m.owner >= 0 else null
	if o != null and o.team == p.team: return
	if o != null: _robbed(m, o, p); p.stats.tackles += 1; FbUlt.gain(p, 9.0)
	m.emit("SLIDE", p.id, {"ok": true}); m.touched(p, p.info.foot, ""); m.owner = -1; m.loose(p, 8)
	m.ball.vel = FbPitch.up(p.info.dir.rotated(m.rng.randf_range(-0.5, 0.5)) * m.rng.randf_range(4.0, 7.5), m.rng.randf_range(0.0, 1.2)); m.ball.spin = Vector3.ZERO; m.fresh()

static func stumble(m: FbSim, o: FbPlayer) -> void:
	if o.act in [A.FALL, A.GETUP, A.STUMBLE] or o.air or FbUlt.firm(o): return
	_drop(m, o); o.start(A.STUMBLE, 26); m.emit("STUMBLE", o.id)
static func fall(m: FbSim, o: FbPlayer) -> void:
	if o.act in [A.FALL, A.GETUP]: return
	_drop(m, o); o.start(A.FALL, 34); m.emit("FALL", o.id)
static func _drop(m: FbSim, o: FbPlayer) -> void:
	o.charge = 0.0; o.kick = {}; o.spot = {}; o.next_touch = {}
	if m.owner == o.id: m.owner = -1; m.loose(o, 4)
## In a match: the whistle, and a free kick or a penalty (FbDead, CR-223). In an exercise play goes on: the man who did it sits out for three seconds, and only the other side may take the ball.
static func foul(m: FbSim, by: FbPlayer, on: FbPlayer) -> void:
	if not m.dead.is_empty(): return
	by.stats.fouls += 1; if not m.free: FbDead.foul(m, by, on); return
	by.out = 180; m.only = on.team; m.only_t = 240; m.emit("FOUL", by.id, {"on": on.id})
	if m.owner >= 0 and m.players[m.owner].team == by.team: m.owner = -1; m.loose(by, 0)

## Bodies take room. Who is heavier and stronger moves less; a hard shoulder can make the other one stumble.
static func bodies(m: FbSim) -> void:
	for i in m.players.size():
		var a := m.players[i]
		for j in range(i + 1, m.players.size()):
			var b := m.players[j]; var d := b.pos - a.pos; var l := d.length(); var need := a.radius + b.radius + FbUlt.broad(a, b)
			if l >= need or l < 0.0001 or a.out > 0 or b.out > 0 or absf(a.y - b.y) > 1.0 or a.act in [A.FALL, A.SLIDE] or b.act in [A.FALL, A.SLIDE]: continue
			var n := d / l; var wa: float = FbUlt.weight(a) * a.mass * (0.7 + 0.6 * a.r.strength) * (1.25 if a.it.shield else 1.0); var wb: float = FbUlt.weight(b) * b.mass * (0.7 + 0.6 * b.r.strength) * (1.25 if b.it.shield else 1.0); var share: float = wb / (wa + wb)
			a.pos -= n * (need - l) * share; b.pos += n * (need - l) * (1.0 - share); var into := (a.vel - b.vel).dot(n)
			if into <= 0.0: continue
			a.vel -= n * into * share * 1.05; b.vel += n * into * (1.0 - share) * 1.05
			if into > 1.2: FbUlt.stops(m, a, b); FbUlt.stops(m, b, a)
			if into > 3.8 and a.team != b.team and m.tick - m.bumped > 30:
				m.bumped = m.tick; var w := b if share < 0.5 else a; var s: float = into * (absf(share - 0.5) * 1.6 + 0.12) * (1.25 - w.r.balance)
				var ram := a if a.vel.dot(n) > -b.vel.dot(n) else b; ram.slow = maxi(ram.slow, 10)          # who runs into somebody is stopped as well
				if m.rng.randf() < s * 0.24: stumble(m, w)
				elif s > 0.4: w.slow = maxi(w.slow, 8)
	for p in m.players:
		if p.gone: continue
		if p.out <= 0 and m.only >= 0 and p.team != m.only or m.circle >= 0 and p.team != m.circle:          # room for the man who may take it
			var d := p.pos - m.ball.flat(); if d.length() < FbPitch.CIRCLE and d.length() > 0.01: var o := d.normalized(); p.vel += o * maxf(1.6 - p.vel.dot(o), 0.0) * 0.2          # he walks back
		FbDead.keep_off(m, p); var c := FbPitch.clamp_in(p.pos, p.radius)
		if c.x != p.pos.x: p.vel.x = 0.0
		if c.y != p.pos.y: p.vel.y = 0.0
		p.pos = c; p.vel = p.vel.limit_length(p.vmax * 1.03 * FbArts.stride(p))          # a push from behind makes nobody faster than his legs

## What the ball can hit of him. Open legs leave a gap a ball fits through, closed ones do not.
static func parts(p: FbPlayer, out: Array) -> void:
	var r := p.right(); var v := p.vel; var hip := p.height * 0.48
	if p.act in [A.FALL, A.GETUP] and (p.act == A.FALL or p.t < 12):
		for k: float in [-0.5, 0.0, 0.5]: out.append(FbBall.Body.new(p.id, p.pos + p.fwd() * k, v, 0.16, 0.0, 0.36, 0.2))
		return
	if p.act == A.SLIDE and p.t > 4:
		for k: float in [-0.35, 0.05, 0.45, 0.85]: out.append(FbBall.Body.new(p.id, p.pos + p.info.dir * k, v, 0.14, 0.0, 0.40 if k < 0.3 else 0.26, 0.25))
		return
	if p.act == A.BLOCK and p.t >= 3 and p.t < (20 if not FbArts.doing(p, "shutter") else FbArts.STAYS):            # one leg thrown out, on the side the ball is, low; he stands on the other
		var s: float = p.info.get("side", 1.0); out.append(FbBall.Body.new(p.id, p.pos - r * s * 0.13, v, 0.085, p.y, p.y + hip))
		for k: float in [0.05, 0.28, 0.50]: out.append(FbBall.Body.new(p.id, p.pos + r * s * k, v, 0.13, 0.0, 0.55 if k > 0.3 else 0.9, 0.3))
		if FbUlt.on(p, "net") and not FbArts.doing(p, "shutter"): out.append(FbBall.Body.new(p.id, p.pos + r * s * float(FbArts.WIDE[0]), v, 0.13, 0.0, 0.55, 0.3))
		if FbArts.doing(p, "shutter"): for k: float in FbArts.WIDE: out.append(FbBall.Body.new(p.id, p.pos + r * s * k, v, 0.13, 0.0, 0.55, 0.3))
	else:
		var w := open_legs(p); for k: float in [-w, w]: out.append(FbBall.Body.new(p.id, p.pos + r * k, v, 0.085, p.y, p.y + hip))
		if FbUlt.on(p, "gate"): for k: float in [-0.42, 0.42]: out.append(FbBall.Body.new(p.id, p.pos + r * k, v, 0.11, 0.0, 0.75, 0.3))          # the bars one sees beside him
	out.append(FbBall.Body.new(p.id, p.pos, v, 0.19, p.y + hip, p.y + p.height * 0.84)); out.append(FbBall.Body.new(p.id, p.pos, v, 0.11, p.y + p.height * 0.84, p.y + p.height, 0.35))
static func open_legs(p: FbPlayer) -> float: return 0.10 if FbUlt.shut(p) else 0.23 if p.stance and p.act == A.NONE else (0.25 if p.act == A.TACKLE and p.t > 4 else (0.08 if p.vel.length() > 3.2 else 0.13))
