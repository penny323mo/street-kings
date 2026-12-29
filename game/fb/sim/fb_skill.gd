class_name FbSkill
extends RefCounted
## Skill moves. Every one is a row of real touches, worked out when it starts and shown to the picture in info.touches; the ball stays free between them and a body in the way ends the move.
## A move does two things to the man in front: the ball is no longer where his foot goes, and he may put his weight on the wrong leg (odds). Nobody loses control of his player: a man who is sent the wrong way takes two or three steps to come back.
const A := FbPlayer.Act
const K := FbIntent.Skill
## first: ticks before the first touch at least; foot: which foot has the first touch (1: the one on the side he goes to, -1: the other one);
## more: the touches between: ticks after the one before; metres the ball goes along his run and to the side; keep: share of his pace that is added; turn: how far he has turned by then; foot; ahead: ball in front of him there
## exit: angle to the side of the last touch, pace: speed he wants after it (share of his top speed); tell: ticks before (-) or after the first touch at which the marker has to believe it; open: what it does to a tackle meanwhile; base: odds of an ordinary man against an ordinary one
const MOVES := {
	K.STEP_OVER: {"first": 18, "foot": 1, "more": [], "exit": 0.70, "pace": 0.95, "tell": -8, "open": 0.08, "base": 0.40, "cost": 0.05},
	K.SCISSORS: {"first": 30, "foot": 1, "more": [], "exit": 0.75, "pace": 0.95, "tell": -8, "open": 0.14, "base": 0.50, "cost": 0.08},
	K.BODY_FEINT: {"first": 13, "foot": 1, "more": [], "exit": 0.75, "pace": 0.95, "tell": -6, "open": 0.0, "base": 0.36, "cost": 0.03},
	K.CROQUETA: {"first": 8, "foot": -1, "more": [{"dt": 12, "along": 0.06, "keep": 0.80, "side": 0.48, "turn": 0.10, "foot": 1, "ahead": 0.42}], "exit": 0.25, "pace": 1.0, "tell": 1, "open": -0.38, "base": 0.34, "cost": 0.05},
	K.BALL_ROLL: {"first": 8, "foot": -1, "more": [{"dt": 16, "along": 0.0, "keep": 0.70, "side": 0.52, "turn": 0.10, "foot": 1, "ahead": 0.42}], "exit": 0.35, "pace": 0.85, "tell": 2, "open": -0.22, "base": 0.30, "cost": 0.03},
	K.ELASTICO: {"first": 9, "foot": -1, "more": [{"dt": 10, "along": 0.05, "keep": 0.85, "side": -0.20, "turn": -0.12, "foot": -1, "ahead": 0.44}], "exit": 0.75, "pace": 0.95, "tell": 4, "open": -0.12, "base": 0.42, "cost": 0.07},
	K.REV_ELASTICO: {"first": 9, "foot": 1, "more": [{"dt": 10, "along": 0.05, "keep": 0.85, "side": -0.20, "turn": -0.12, "foot": 1, "ahead": 0.44}], "exit": 0.75, "pace": 0.95, "tell": 4, "open": -0.12, "base": 0.42, "cost": 0.07},
	K.DRAG_BACK: {"first": 8, "foot": 1, "more": [{"dt": 17, "along": -0.55, "keep": 0.35, "side": 0.12, "turn": 2.1, "foot": -1, "ahead": 0.42}], "exit": 2.3, "pace": 0.85, "tell": 1, "open": -0.32, "base": 0.36, "cost": 0.05},
	K.ROULETTE: {"first": 8, "foot": 1, "more": [{"dt": 14, "along": -0.62, "keep": 0.80, "side": 0.18, "turn": PI, "foot": -1, "ahead": 0.34}, {"dt": 16, "along": 0.72, "keep": 0.75, "side": 0.30, "turn": TAU, "foot": 1, "ahead": 0.42}], "exit": 0.35, "pace": 0.90, "tell": 3, "open": -0.42, "base": 0.36, "cost": 0.10},
	K.CUT: {"first": 8, "foot": -1, "more": [], "exit": 1.45, "pace": 0.90, "tell": 0, "open": 0.0, "base": 0.26, "cost": 0.03},
	K.FAKE_SHOT: {"first": 17, "foot": -1, "more": [], "exit": 1.05, "pace": 0.90, "tell": -5, "open": 0.05, "base": 0.36, "cost": 0.03},
	K.FAKE_PASS: {"first": 13, "foot": -1, "more": [], "exit": 0.80, "pace": 0.90, "tell": -4, "open": 0.0, "base": 0.32, "cost": 0.03},
	K.STOP_GO: {"first": 8, "foot": 1, "more": [{"dt": 18, "along": 0.12, "keep": 0.25, "side": 0.0, "turn": 0.0, "foot": -1, "ahead": 0.45}], "exit": 0.55, "pace": 1.0, "tell": 2, "open": -0.05, "base": 0.34, "cost": 0.05}}
const REST := 48                             # ticks between two moves
const NEAR := 2.7                            # m: a man further off does not fall for anything

static func buttons(m: FbSim, p: FbPlayer) -> void:
	var fresh := p.it.skill != K.NONE; var k: int = p.it.skill if fresh else (p.ask_skill if p.ask.has("skill") else K.NONE)
	if k == K.NONE: return
	if fresh and p.off: k = K.FAKE_SHOT
	var a := FbArts.press(m, p, fresh, k); var link := a == "chain"          # the second move of a chain does not wait
	if a != "" and (not FbArts.possible(m, p, a) or not link and m.tick - p.skilled < REST and p.kick.is_empty() and p.charge <= 0.0):          # it was pressed when the button lit, and that was a moment before it can be done
		if fresh: p.ask["skill"] = FbArts.KEEP; p.ask_skill = k
		return
	if not link and (m.owner != p.id or p.busy() and not (p.act == A.TRAP and p.t > p.info.hit)):
		if fresh and (m.owner == p.id or m.coming(p)): p.ask["skill"] = 26 if a == "" else FbArts.KEEP; p.ask_skill = k          # asked for while the ball is still on its way to him
		return
	if not link and m.tick - p.skilled < (REST if not FbUlt.on(p, "phantom") else REST / 3) or p.stamina < 0.08 or not p.kick.is_empty() or p.charge > 0.0: p.ask.erase("skill"); return
	if a == "" and k == K.AUTO and FbEase.early(m, p):          # he is still running at the man: the move comes when it can fool him
		if fresh: p.ask["skill"] = FbEase.EARLY; p.ask_skill = k; return
		if p.ask.get("skill", 0) > 1: return
	var c := pick(m, p, k); if a != "": c = FbArts.move(m, p, a, c)
	if start(m, p, c[0], c[1]):
		p.ask.erase("skill"); if a != "": FbArts.moved(m, p, a)
	elif fresh: p.ask["skill"] = 26 if a == "" else FbArts.KEEP; p.ask_skill = k          # no foot gets to it yet: at the next touch

## The run he is on.
static func way(p: FbPlayer) -> Vector2: return p.vel.normalized() if p.vel.length() > 1.2 else p.fwd()
## The man he has to get past: the nearest one who is not behind him.
static func marker(m: FbSim, p: FbPlayer, u: Vector2, most := NEAR) -> FbPlayer:
	var best := most; var out: FbPlayer = null
	for o in m.players:
		if o.team == p.team or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		var d := o.pos - p.pos; var l := d.length(); if l < best and (absf(u.angle_to(d)) < 1.25 or l < 0.8): best = l; out = o
	return out
## [move, side]: what suits the moment. Stick back: drag it back. Stick to the side: across, tight or wide. Straight on: by how near the man is and how fast it goes; the side is where there is room.
static func pick(m: FbSim, p: FbPlayer, k: int) -> Array:
	var u := FbEase.at_him(m, p, way(p)); var a := u.angle_to(p.it.move) if p.it.move.length() > 0.3 else 0.0; var o := marker(m, p, u) if FbEase.man(m, p) == null else FbEase.man(m, p); var s := 1; var d := 9.0; var near := 0.0
	if o != null: d = o.pos.distance_to(p.pos); near = (p.vel - o.vel).dot((o.pos - p.pos) / maxf(d, 0.1))
	if absf(a) > 0.35: s = 1 if a > 0.0 else -1
	else:
		var r := Vector2(-u.y, u.x); var room := 0.0          # away from the man, from the others and from the boards
		for q in m.players: if q.team != p.team and q.out <= 0: var e := q.pos - p.pos; if e.length() < 4.0: room -= signf(e.dot(r)) * minf(absf(e.dot(r)), 1.0) / maxf(e.length(), 0.7)
		for w: float in [-1.0, 1.0]: var at := p.pos + r * w * 2.0 + u; if absf(at.y) > FbPitch.HALF_W - 0.4 or absf(at.x) > FbPitch.HALF_L - 0.4: room -= w * 2.0
		s = 1 if room > 0.0 or room == 0.0 and p.foot > 0 else -1
	if k != K.AUTO: return [k, s]
	var back := FbEase.behind(m, p, u); if back != 0.0: return [K.CUT if absf(back) < 2.0 or p.vel.length() > 2.0 else K.DRAG_BACK, 1 if back > 0.0 else -1]
	var v := p.vel.length()
	if FbEase.me(m, p) and absf(a) <= (0.7 if o == null else 1.3): return [FbEase.trick(p, o, d), s]
	if absf(a) > 2.0 or o != null and p.it.move.length() < 0.3 and d < 1.5: return [K.DRAG_BACK, s]
	if absf(a) > 0.7: return [K.CROQUETA if d < 1.7 else K.CUT, s]
	if d < 1.30: return [K.ROULETTE if near > 1.5 or v > 2.5 else K.CROQUETA, s]
	if o != null and o.act == A.TACKLE: return [K.CROQUETA, s]
	return [K.BODY_FEINT if v > 4.2 else K.STEP_OVER, s]

static func start(m: FbSim, p: FbPlayer, k: int, s: int) -> bool:
	if not MOVES.has(k): return false
	var M: Dictionary = MOVES[k]; var u := FbEase.at_him(m, p, way(p)); var r := Vector2(-u.y, u.x); var slowly := lerpf(1.10, 0.95, p.r.technique)
	var f := _first(m, p, int(M.foot) * s, u, int(M.first), int(M.first) + 14)
	if f.is_empty(): return false
	var plan := [f]; var at := Vector2(f.at.x, f.at.z); var t: int = f.t; var here: Vector2 = f.p; var vel: Vector2 = (f.p - p.pos) * 2.0 / ((f.t + 1) * FbPitch.TICK) - p.vel          # where he will be at a touch, and how fast
	for x: Dictionary in M.more:
		var dt := roundi(x.dt * slowly); t += dt; var sec := dt * FbPitch.TICK; var on: Vector2 = u * (float(x.along) + clampf(vel.dot(u), 0.0, 4.6) * float(x.keep) * sec) + r * (s * float(x.side))
		at = FbPitch.clamp_in(at + on, FbPitch.R + 0.02); var w := u.rotated(s * float(x.turn)); var g := int(x.foot) * s
		var there := FbControl.place_for(Vector3(at.x, 0, at.y), w, g, x.ahead); var a_ := (there - here - vel * sec) * 2.0 / (sec * sec); var most := p.legs(vel, a_, a_.dot(vel) < 0.0) * 0.88
		if a_.length() > most: var can := here + vel * sec + a_.limit_length(most) * sec * sec * 0.5; at = FbPitch.clamp_in(at + can - there, FbPitch.R + 0.02); there = can          # further than his legs take him: he plays it to where they do
		plan.append({"t": t, "foot": g, "at": Vector3(at.x, FbPitch.R, at.y), "u": w, "ahead": x.ahead, "p": there}); vel = (there - here) * 2.0 / sec - vel; here = there
	var o := marker(m, p, u); var by := s; var a := u.angle_to(p.it.move) * s if p.it.move.length() > 0.3 else float(M.exit)
	var out := u.rotated(s * clampf(a, float(M.exit) - 0.45, float(M.exit) + 0.55))
	var q := FbEase.man(m, p); if q != null: o = q; var w: Array = FbEase.out(p, q, u, s); out = w[0]; by = w[1]          # a person's move goes round the man (CR-229)
	p.start(A.SKILL, t + 5, {"skill": k, "side": s, "hit": f.t, "foot": f.foot, "at": f.at, "touches": plan.map(func(c: Dictionary) -> Array: return [c.t, c.foot, c.at]), "plan": plan, "n": 0, "tell": maxi(f.t + int(M.tell), 3), "open": M.open, "on": o.id if o != null else -1, "u": u, "exit": out, "pace": M.pace, "path": m.path_no, "by": by, "him": q.id if q != null else -1, "spin": TAU * s if k == K.ROULETTE else 0.0, "kind": k, "power": 0.0})
	FbEase.freeze(m, p, o, k); p.spot = {"p": f.p, "u": f.u, "tick": m.tick + f.t}; p.skilled = m.tick; p.trick = k; p.stamina = maxf(p.stamina - float(M.cost), 0.0)
	m.emit("SKILL", p.id, {"skill": k, "side": s, "on": p.info.on}); return true

## The first touch: the soonest tick from k0 on at which that foot gets to the ball.
static func _first(m: FbSim, p: FbPlayer, foot: int, u: Vector2, k0: int, k1: int) -> Dictionary:
	for g: int in [foot, -foot]:                              # better with the wrong foot than not at all, but only after the right one has been tried
		for k in range(k0, k1 + 1):
			var b := m.ball_at(m.tick + k); if b.y > FbControl.LOW: continue
			for w: Vector2 in [u, FbControl.turned(p.fwd(), u, 0.5), p.fwd()]:
				var at := FbControl.place_for(b, w, g); if FbControl.effort(p, at, k + 1) < 0.92: return {"t": k, "foot": g, "at": b, "u": w, "p": at, "ahead": FbControl.AHEAD}
	return {}

static func run(m: FbSim, p: FbPlayer) -> void:
	var i := p.info
	if m.owner != p.id: p.want = p.vel * 0.6; p.act_len = mini(p.act_len, p.t + 8); return          # it was taken off him
	if p.t == i.tell: _trick(m, p)
	if i.n >= i.plan.size(): FbControl.dribble(m, p); return
	var c: Dictionary = i.plan[i.n]; var left: int = c.t - p.t + 1
	if i.path != m.path_no:                                   # somebody has touched it
		i.path = m.path_no; var b := m.ball_at(m.tick + left - 1)
		if b.distance_to(c.at) > 0.25: p.finish(); FbControl.dribble(m, p); return
		c.at = b; c.p = FbControl.place_for(b, c.u, c.foot, c.ahead)
	p.guard = i.skill in [K.ROULETTE, K.DRAG_BACK]; p.pull = p.pull_to(c.p, left); p.pulled = true; p.look = FbPitch.yaw(c.u)
	if i.n == 0 and i.skill in [K.STEP_OVER, K.SCISSORS, K.BODY_FEINT, K.FAKE_SHOT, K.FAKE_PASS] and left > 7: var u: Vector2 = i.u; p.pull -= Vector2(-u.y, u.x) * (i.side * 3.2)          # his weight goes the wrong way first
	if i.spin != 0.0 and i.n > 0: i.spin -= wrapf(p.face - i.get("was", p.face), -PI, PI); p.look = p.face + signf(i.side) * minf(absf(i.spin), 1.5) if absf(i.spin) > 0.3 and i.spin * i.side > 0.0 else FbPitch.yaw(i.u)
	i["was"] = p.face

static func contact(m: FbSim, p: FbPlayer) -> void:
	var i := p.info
	if m.owner != p.id: return
	if i.n >= i.plan.size():
		if p.next_touch.get("tick", -1) == m.tick and p.next_touch.path == m.path_no: FbControl.touch(m, p)
		return
	var c: Dictionary = i.plan[i.n]
	if p.t < c.t: return
	if m.ball.flat().distance_to(p.pos) > FbPlayer.REACH + 0.05 or m.ball.pos.y > FbControl.LOW + 0.08: p.finish(); p.next_touch = {}; m.owner = -1; m.loose(p, 6); return          # he does not get to it: it is anybody's
	m.touched(p, c.foot); i.touches[i.n][2] = m.ball.pos; i.at = m.ball.pos; i.foot = c.foot; i.hit = p.t; i.n += 1
	if i.n < i.plan.size():
		var d: Dictionary = i.plan[i.n]; FbControl.send(m.ball, Vector2(d.at.x, d.at.z), d.t - c.t)
		var stray := lerpf(0.10, 0.015, p.r.technique) * (1.0 + 0.5 * m.pressure(p)); m.ball.vel = m.ball.vel.rotated(Vector3.UP, m.rng.randfn() * stray) * (1.0 + m.rng.randfn() * stray * 0.7); m.fresh(); i.path = m.path_no
		d.at = m.ball_at(m.tick + d.t - c.t); d.p = FbControl.place_for(d.at, d.u, d.foot, d.ahead); i.touches[i.n][2] = d.at; p.spot = {"p": d.p, "u": d.u, "tick": m.tick + d.t - c.t}
		return
	p.boost = 24; p.spot = {}; if FbArts.doing(p, "burst"): p.boost = 48; p.zip = FbArts.ZIP
	FbEase.moved(m, p)
	if FbArts.doing(p, "nutmeg") and FbArts.through(m, p): return
	var err := absf(m.rng.randfn()) * lerpf(0.26, 0.04, p.r.technique) * (0.7 + 0.6 * m.pressure(p))
	FbControl.send_on(m, p, c.foot, err, (i.exit as Vector2) * p.vmax * float(i.pace) * (0.86 if p.tired() > 0.0 else (0.95 if p.zip <= 0 else 1.02)))

## 0..1: how likely that man is to fall for it.
## at, pace: if he were so near and so fast.
static func odds(p: FbPlayer, o: FbPlayer, k: int, at := -1.0, pace := -1.0) -> float:
	if FbUlt.on(o, "shadow"): return 0.0          # no move shakes her
	var M: Dictionary = MOVES[k]; var d := o.pos - p.pos; var l := maxf(d.length(), 0.1); var v := p.vel.length() if pace < 0.0 else pace; var come := maxf(-o.vel.dot(d / l), 0.0); var fit := 0.0; if at >= 0.0: l = at
	match k:
		K.STEP_OVER, K.SCISSORS, K.STOP_GO: fit = 0.10 * clampf(come / 3.0, 0.0, 1.0) - 0.20 * clampf((v - 4.5) / 2.0, 0.0, 1.0) - 0.15 * float(l < 0.9)
		K.BODY_FEINT, K.CUT: fit = 0.16 * clampf((v - 1.5) / 3.5, 0.0, 1.0) - 0.12 * float(v < 1.5)
		K.CROQUETA, K.BALL_ROLL, K.ELASTICO, K.REV_ELASTICO: fit = 0.20 * float(l < 1.3) - 0.22 * clampf(l - 1.6, 0.0, 1.0)
		K.DRAG_BACK: fit = 0.30 * clampf(come / 3.5, 0.0, 1.0) - 0.16 * float(come < 0.8)
		K.ROULETTE: fit = 0.20 * float(l < 1.35) - 0.30 * clampf(l - 1.5, 0.0, 1.0)
		K.FAKE_SHOT: fit = 0.24 * clampf((11.0 - p.pos.distance_to(FbPitch.goal(p.team))) / 6.0, -0.5, 1.0)
	var q: float = M.base + fit + 0.42 * (0.6 * p.r.technique + 0.4 * p.r.dribbling - 0.5 * o.r.interception - 0.3 * o.r.agility - 0.2 * o.r.balance)
	q += (0.22 if o.act == A.TACKLE else 0.0) - (0.15 if o.stance else 0.0) - (0.12 * minf(p.shown.get(o.id * 100 + k, 0), 4.0) if not FbArts.doing(p, "chain") else -0.20) + (0.35 if FbUlt.on(p, "phantom") else 0.0) - 0.10 * p.tired()
	return clampf(q, 0.05, 0.92 if FbUlt.on(p, "phantom") else 0.85)
static func _trick(m: FbSim, p: FbPlayer) -> void:
	var i := p.info; var u: Vector2 = i.u; var r := Vector2(-u.y, u.x) * float(i.side); var k: int = i.skill
	for o in m.players:
		if o.team == p.team or o.out > 0 or o.fooled > 0 or not o.act in [A.NONE, A.TACKLE, A.BLOCK]: continue
		var d := o.pos - p.pos; var l := d.length()
		if (l > NEAR or absf(u.angle_to(d)) > 1.35 and l > 1.0 or absf(o.fwd().angle_to(-d)) > 1.3) and not (FbEase.me(m, p) and i.on == o.id and l < 3.8): continue          # who does not look at him sees nothing
		if FbArts.holds(m, p, o): continue
		var hit := m.rng.randf() < maxf(odds(p, o, k), FbEase.least(m, p, o, k)); var key := o.id * 100 + k; p.shown[key] = p.shown.get(key, 0) + 1
		if not hit: continue
		o.fooled = roundi(lerpf(15.0, 25.0, p.r.technique) * lerpf(1.15, 0.85, o.r.agility) * (1.5 if FbUlt.on(p, "phantom") else 1.0)); o.fool = -r
		if k in [K.DRAG_BACK, K.STOP_GO, K.CUT, K.FAKE_SHOT]: o.fool = (-d / maxf(l, 0.1) - r * (0.6 if k != K.STOP_GO else 0.3)).normalized()          # he runs on
		FbEase.beaten(m, p, o); o.slow = o.fooled + 10
		if o.act == A.TACKLE and o.t < o.info.hit: o.info["at"] = o.info.at - FbPitch.up(r * 0.3)
		FbUlt.gain(p, 6.0); m.emit("FOOLED", o.id, {"by": p.id, "skill": k})
