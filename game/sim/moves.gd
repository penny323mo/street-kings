class_name Moves
## Player actions: requests, buffering, and the per-tick update of every action (docs/01 §4, docs/09 §2.1).
const Act = PlayerSim.Act
const B = MatchSim.B
const JUMP_T := 12
const BUFFER := 8
const SKILL_ACT := {Intent.Skill.CROSS: Act.CROSS, Intent.Skill.HESI: Act.HESI, Intent.Skill.BEHIND: Act.BEHIND, Intent.Skill.SPIN: Act.SPIN, Intent.Skill.STEPBACK: Act.STEPBACK}

static func ideal(p: PlayerSim) -> int: return 24 if p.data.three >= 80 or p.data.mid >= 80 else 26

# ---------------------------------------------------------------- input to requests
static func control(m: MatchSim, p: PlayerSim) -> void:
	var it := p.intent
	var has: bool = m.owner == p.id
	var shoot_down := it.shoot and not p.prev_shoot
	var pass_down := it.pass_ball and not p.prev_pass
	var skill: int = it.skill if it.skill != p.prev_skill else 0
	var attacking: bool = p.team == m.offense and m.bstate in [B.HELD, B.DRIBBLE, B.PASS]
	p.stance = it.guard and not has and not attacking and p.act == Act.NONE
	p.hands_up = p.stance and _near_shooter(m, p)
	p.screening = it.guard and attacking and not has and p.act == Act.NONE and p.vel.length() < 0.5
	p.screen_set = p.screen_set + 1 if p.screening else 0
	var r := {}
	if has:
		if shoot_down: r = {"k": "shoot"}
		elif pass_down: r = {"k": "pass", "kind": it.pass_kind, "to": it.pass_to, "dir": it.move}
		elif skill: r = {"k": "skill", "act": SKILL_ACT[skill]}
		if shoot_down and pass_down or skill and (shoot_down or pass_down): reject(m, p, "SAME_TICK")      # one button at a time: SHOOT, PASS, SKILL
	elif attacking:
		if pass_down: p.calling = 70; m.emit("CALL", p.id)
	else:
		if shoot_down: r = {"k": "jump"}
		elif pass_down: r = {"k": "steal"}
	if not r.is_empty():
		r["left"] = BUFFER
		if has and p.info.get("wait", false): m.emit("REPLACED", p.id, {"what": p.info.k}); p.finish(); _begin(m, p, r)      # one queued action, the last press wins
		elif not _open(p, r):
			if not p.buffer.is_empty(): m.emit("REPLACED", p.id, {"what": p.buffer.k})
			p.buffer = r; m.emit("BUFFERED", p.id, {"what": r.k})
		else: _begin(m, p, r)
	elif not p.buffer.is_empty():
		p.buffer.left -= 1
		if _open(p, p.buffer): var b := p.buffer; p.buffer = {}; _begin(m, p, b)
		elif p.buffer.left <= 0: m.emit("EXPIRED", p.id, {"what": p.buffer.k}); p.buffer = {}

## Can this start now? The recovery of a dribble move flows straight into a shot or a pass.
static func _open(p: PlayerSim, r: Dictionary) -> bool: return not p.air and (not p.busy() or r.k in ["shoot", "pass"] and move_done(p))
static func move_done(p: PlayerSim) -> bool: return p.act in [Act.CROSS, Act.HESI, Act.BEHIND, Act.SPIN, Act.STEPBACK] and not p.info.get("wait", false) and p.t >= PlayerSim.TIMING[p.act][0] + PlayerSim.TIMING[p.act][1]

static func _near_shooter(m: MatchSim, p: PlayerSim) -> bool:
	if m.owner < 0: return false
	var o := m.players[m.owner]
	return o.team != p.team and o.pos.distance_to(p.pos) < 2.4 and (o.act in [Act.SHOT, Act.LAYUP, Act.PUMP] or m.bstate == B.HELD)

static func reject(m: MatchSim, p: PlayerSim, why: String) -> void: m.emit("REJECTED", p.id, {"why": why})

## The ball is gone: what was queued or buffered for it never happens, and the player is told so.
static func lost_ball(m: MatchSim, p: PlayerSim) -> void:
	if p.info.get("wait", false):
		if p.info.at == m.tick: reject(m, p, "NO_BALL")
		else: m.emit("CLEARED_LOST_BALL", p.id, {"what": p.info.k})
		p.finish()
	if not p.buffer.is_empty(): m.emit("CLEARED_LOST_BALL", p.id, {"what": p.buffer.k}); p.buffer = {}

static func _begin(m: MatchSim, p: PlayerSim, r: Dictionary) -> void:
	var has: bool = m.owner == p.id
	match r.k:
		"shoot":
			if not has: reject(m, p, "NO_BALL"); return
			if not m.cleared: reject(m, p, "CLEAR"); return
			var keep: int = p.info.get("assist", -1) if m.passing.get("to_", -1) == p.id and m.tick - m.passing.get("at", -999) < 150 else -1
			if keep < 0 and m.passing.get("to_", -1) == p.id and m.tick - m.passing.get("at", -999) < 150: keep = m.passing.last
			p.start(Act.SHOT, {"wait": true, "k": r.k, "at": m.tick, "new": true, "assist": keep, "feet": p.pos})
		"pass":
			if not has: reject(m, p, "NO_BALL"); return
			var to: int = r.to if r.to >= 0 else pick_receiver(m, p, r.dir)
			if to < 0: reject(m, p, "NO_TARGET"); return
			p.start(Act.PASS, {"wait": true, "k": r.k, "at": m.tick, "new": true, "to": to, "kind": r.kind})
		"skill":
			if not has or m.bstate == B.HELD and m.dribble_used: reject(m, p, "NO_DRIBBLE"); return
			if m.bstate == B.HELD: BallPlay.start_dribble(m, p)
			if p.stamina < 6.0: reject(m, p, "TIRED"); return
			p.start(r.act, {"wait": true, "k": r.k, "at": m.tick, "new": true, "stick": p.intent.move})
		"jump":
			if has: reject(m, p, "HAS_BALL"); return
			var loose: bool = m.owner < 0 and m.bstate in [B.REBOUND, B.LOOSE] or m.bstate == B.SHOT and m.free_age > 20
			p.start(Act.REBOUND if loose else Act.BLOCK); m.emit("STARTED", p.id, {"what": r.k})
		"steal":
			if has: reject(m, p, "HAS_BALL"); return
			p.start(Act.STEAL); m.emit("STARTED", p.id, {"what": r.k})

## Best team-mate in the stick direction; without a direction the most open one.
static func pick_receiver(m: MatchSim, p: PlayerSim, dir: Vector2) -> int:
	var best := -1; var bs := -1e9
	for q in m.mates(p):
		var d := q.pos - p.pos
		var open := 3.0
		for o in m.opp_team(p.team): open = minf(open, o.pos.distance_to(q.pos))
		var s := open * 0.5 + (0.8 if q.calling > 0 else 0.0)
		if dir.length() > 0.3: s += 4.0 * dir.normalized().dot(d.normalized())
		if s > bs: bs = s; best = q.id
	return best

# ---------------------------------------------------------------- per tick
static func update(m: MatchSim, p: PlayerSim) -> void:
	var has: bool = m.owner == p.id
	if p.act == Act.NONE: _locomotion(m, p, has); return
	if p.info.get("wait", false):                    # the body gathers while the dribble comes back
		if not has: lost_ball(m, p); _locomotion(m, p, false); return
		if p.act == Act.SHOT and not p.intent.shoot and p.prev_shoot and p.pos.length() > 3.4:
			m.emit("CANCELLED", p.id, {"what": p.info.k}); p.finish(); return
		_locomotion(m, p, true)
		if BallPlay.in_reach(m, p) if p.act in [Act.SHOT, Act.PASS] else BallPlay.in_hand(m): p.info.wait = false; _ready(m, p)
		return
	p.t += 1
	match p.act:
		Act.SHOT: _shot(m, p)
		Act.LAYUP: _layup(m, p)
		Act.DUNK: _dunk(m, p)
		Act.PASS:
			p.motor(p.vel * 0.94, Court.yaw(m.players[p.info.to].pos - p.pos), 12.0)
			if p.t == 7:
				if has: BallPlay.release_pass(m, p)
		Act.PUMP: p.motor(Vector2.ZERO, Court.yaw(-p.pos))
		Act.CROSS, Act.BEHIND, Act.HESI, Act.SPIN, Act.STEPBACK: _dribble_move(m, p)
		Act.STEAL: _steal(m, p)
		Act.BLOCK, Act.REBOUND:
			var look := Court.yaw(Court.flat(m.ball.pos) - p.pos)
			p.motor(p.intent.move * 2.5 if not p.air else p.vel, look)
			if p.t == (5 if p.act == Act.BLOCK else 4): p.jump(p.jump_h)
			if p.t > 8 and not p.air: p.start(Act.LAND)
			return
		Act.STUMBLE, Act.FALL: p.motor(p.vel * 0.90, p.face)
		Act.CATCH: _locomotion(m, p, has)
		_: p.motor(p.vel * 0.85, p.face)
	if p.t >= p.act_len and not p.air: p.finish()

static func _locomotion(m: MatchSim, p: PlayerSim, has: bool) -> void:
	var it := p.intent
	var want := it.move.limit_length(1.0) * p.top_speed(has)
	var look := p.face
	if has:
		if m.bstate == B.HELD:
			if want.length() > 0.8 and not m.dribble_used and m.hold_blend == 0 and p.act == Act.NONE: BallPlay.start_dribble(m, p)
			elif m.dribble_used: want = Vector2.ZERO
			else: want *= 0.3
		var sp := p.vel.length()
		var hoop := Court.yaw(-p.pos)
		look = Court.yaw(want) if want.length() > 1.6 else hoop
		if sp < 2.6 and want.length() > 1.6 and want.dot(-p.pos) < 0.0: look = hoop       # back up facing the hoop
		if p.info.get("wait", false): want *= 0.55
	else:
		if m.passing.get("to", -1) == p.id and m.bstate == B.PASS:           # go to the catch point
			var d: Vector2 = m.passing.aim - p.pos
			want = d.normalized() * minf(p.vmax, d.length() * 7.0) if d.length() > 0.12 else Vector2.ZERO
			look = Court.yaw(Court.flat(m.ball.pos) - p.pos)
		elif want.length() > 2.8 and not p.stance: look = Court.yaw(want)
		else:
			var focus := Court.flat(m.ball.pos)
			if p.team != m.offense and m.owner >= 0 and p.stance: focus = m.players[m.owner].pos
			look = Court.yaw(focus - p.pos)
	p.motor(want, look, 11.0 if has else 14.0)

static func _gather(m: MatchSim, p: PlayerSim) -> int: return clampi(roundi((p.data.height * 0.60 - m.ball.pos.y + p.y) * 14.0), 6, 11)      # ticks to lift the ball to the chest
static func _ready(m: MatchSim, p: PlayerSim) -> void:
	p.t = 0; p.info.erase("new"); m.emit("STARTED", p.id, {"what": p.info.k})
	if p.act != Act.SHOT: p.pay(p.act)
	if p.act == Act.SHOT:
		p.info["feet"] = p.pos
		_choose_finish(m, p)
		if p.act == Act.SHOT: m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = _gather(m, p)
	elif p.act == Act.PASS: m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = 6
	elif p.act in [Act.CROSS, Act.BEHIND, Act.HESI, Act.SPIN, Act.STEPBACK]: _launch_move(m, p)

# ---------------------------------------------------------------- finishing
static func can_dunk(p: PlayerSim) -> bool:
	return p.data.dunk >= 60 and p.reach + p.jump_h * 1.12 >= 3.27 and p.stamina > 12.0

static func _choose_finish(m: MatchSim, p: PlayerSim) -> void:
	var to := -p.pos; var d := to.length()
	var drive := p.vel.dot(to.normalized())
	var pushing := p.intent.move.dot(to.normalized()) > 0.35
	if p.pos.y < -0.25 and d < 2.5: pushing = true
	if d > 4.3 or d > 1.5 and drive < 1.6 and not pushing: return
	if d > 3.4 and drive < 2.2: return
	var lane := 9.0
	for o in m.opp_team(p.team):
		var u := clampf((o.pos - p.pos).dot(to) / to.length_squared(), 0.0, 1.0)
		if u > 0.15: lane = minf(lane, (p.pos + to * u).distance_to(o.pos))
	var side: float = float(m.db.get("hand", 1)) if m.db.has("hand") else 1.0
	if can_dunk(p) and d < 3.7 and (drive > 2.0 or d < 1.7) and p.pos.y > -0.1 and lane > 0.72 - 0.0060 * (p.data.dunk - 40.0) and (p.intent.sprint or d < 1.7 or lane > 1.4): _start_dunk(m, p, side)
	else: _start_layup(m, p, side)
	m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = 8          # in the hands before the jump lifts them

static func _start_layup(m: MatchSim, p: PlayerSim, side: float) -> void:
	var a := p.pos.normalized() if p.pos.length() > 0.3 else Vector2(0, 1)
	if a.y < 0.05: a = Vector2(signf(a.x) if a.x != 0.0 else 1.0, 0.12).normalized()       # come around the board
	var spot := a * 0.78
	var dist := p.pos.distance_to(spot)
	var h := p.jump_h * 0.86
	var up := int(sqrt(2.0 * h / Court.G) * 60.0 * 0.90)
	var go := clampi(ceili(dist / (p.vmax * 0.90) * 60.0) - up, 9, 34)
	var v := (spot - p.pos) / ((go + up) / 60.0)
	var inf := {"takeoff": go, "rel": go + up, "side": side, "v": v, "h": h, "spot": spot, "assist": p.info.get("assist", -1), "feet": p.pos, "tap": not p.intent.shoot}
	p.start(Act.LAYUP, inf); p.act_len = go + 60
	m.emit("DRIVE", p.id, {"kind": "LAYUP"})

static func _start_dunk(m: MatchSim, p: PlayerSim, side: float) -> void:
	var a := p.pos.normalized() if p.pos.length() > 0.3 else Vector2(0, 1)
	if a.y < 0.25: a = Vector2(signf(a.x) * 0.97, 0.25)
	var spot := a * 0.42
	var h := maxf(p.jump_h * 1.12, 3.24 - p.reach)
	var up := int(sqrt(2.0 * h / Court.G) * 60.0)
	var dist := p.pos.distance_to(spot)
	var go := clampi(ceili(dist / (p.vmax * 0.92) * 60.0) - up, 8, 26)
	p.start(Act.DUNK, {"takeoff": go, "slam": go + up + 1, "side": side, "v": (spot - p.pos) / ((go + up + 1) / 60.0), "h": h, "spot": spot, "assist": p.info.get("assist", -1), "feet": p.pos, "two": p.data.strength > 78})
	p.act_len = go + 90
	m.emit("DRIVE", p.id, {"kind": "DUNK"})

static func _shot(m: MatchSim, p: PlayerSim) -> void:
	var id := ideal(p)
	var to := Court.yaw(-p.pos)
	if not p.info.has("rel") and not p.intent.shoot:
		if p.t < 9:                                   # quick tap: pump fake
			var keep := p.info; p.start(Act.PUMP); p.info["assist"] = keep.get("assist", -1); m.emit("PUMP", p.id); return
		p.info["rel"] = maxi(p.t, 15); p.info["ms"] = (p.t - id) * 1000.0 / 60.0 + p.intent.sub_ms
	if p.t == JUMP_T:
		var away := p.intent.move.dot(-p.pos.normalized())
		if away < -0.45:
			p.info["fade"] = true; p.balance = maxf(0.0, p.balance - 0.25)
			p.vel = p.pos.normalized() * 1.7
		else: p.vel *= 0.55
		p.pay(Act.SHOT); p.jump(0.20 + 0.30 * p.jump_h)
	p.motor(Vector2.ZERO, to, 14.0)
	if m.owner == p.id and not p.info.get("lost", false):
		if p.t > 8 and BallPlay.strip_check(m, p): return
		_shooting_foul(m, p)
		if not p.info.has("rel") and p.t >= id + 11: p.info["rel"] = p.t; p.info["ms"] = 11000.0 / 60.0
		if p.info.has("rel") and p.t >= p.info.rel: BallPlay.release_shot(m, p, p.info.ms); p.info["done"] = true
	if p.t > JUMP_T + 4 and not p.air: p.start(Act.LAND)

## Body control: a bumped finisher bends the path back to the planned spot, within what a body can do.
static func _air_steer(p: PlayerSim, spot: Vector2, at: int) -> void:
	var want := ((spot - p.pos) / (maxf(at - p.t, 2) / 60.0)).limit_length(p.vmax * 0.9)
	p.vel += (want - p.vel).limit_length(11.0 / 60.0)
	p.motor(p.vel, Court.yaw(-p.pos), 9.0)

static func _layup(m: MatchSim, p: PlayerSim) -> void:
	var q := p.info
	if p.t < q.takeoff: p.motor(q.v, Court.yaw(q.v), 10.0, 14.0)
	elif p.t == q.takeoff:
		p.vel = (q.spot - p.pos) / ((q.rel - q.takeoff) / 60.0)
		p.vel = p.vel.limit_length(p.vmax); p.jump(q.h); m.emit("TAKEOFF", p.id)
	elif p.t < q.rel: _air_steer(p, q.spot, q.rel)
	else: p.motor(p.vel, Court.yaw(-p.pos), 9.0)
	if not p.intent.shoot and p.prev_shoot: q["up"] = p.t * 1000.0 / 60.0 + p.intent.sub_ms
	if m.owner == p.id and not q.get("lost", false):
		if p.t > q.takeoff and BallPlay.strip_check(m, p): return
		_shooting_foul(m, p)
		if p.t >= q.rel:
			var ms := 50.0
			if q.has("up") and not q.tap and q.up > q.takeoff * 16.7: ms = clampf(q.up - q.rel * 1000.0 / 60.0, -120.0, 120.0); ms = ms if absf(ms) <= Shooting.PERFECT_MS * 2.0 else 50.0
			if absf(ms) <= Shooting.PERFECT_MS * 2.0 and ms != 50.0: ms = 0.0
			BallPlay.release_shot(m, p, ms); q["lost"] = true
	if p.t > q.takeoff + 4 and not p.air: p.start(Act.LAND)

static func _dunk(m: MatchSim, p: PlayerSim) -> void:
	var q := p.info
	if p.t < q.takeoff: p.motor(q.v, Court.yaw(q.v), 10.0, 14.0)
	elif p.t > q.takeoff and p.t < q.slam: _air_steer(p, q.spot, q.slam)
	elif p.t == q.takeoff:
		p.vel = ((q.spot - p.pos) / ((q.slam - q.takeoff) / 60.0)).limit_length(p.vmax); p.jump(q.h); m.emit("TAKEOFF", p.id)
	elif q.has("hang"):
		q.hang -= 1; p.vel = Vector2.ZERO; p.vy = 0.0
		p.t = q.slam + 1
		if q.hang <= 0: q.erase("hang"); q["dropped"] = true
		return
	else: p.motor(p.vel, Court.yaw(-p.pos), 9.0)
	if m.owner == p.id and not q.get("lost", false):
		if p.t > q.takeoff and p.t <= q.slam and BallPlay.strip_check(m, p): return      # after the slam the ball is already on its way
		_shooting_foul(m, p)
		if p.t > q.slam:                              # the hand has brought the ball all the way: it leaves from where it is
			var off := Court.flat(m.ball.pos).length()
			if off <= 0.08 and m.ball.pos.y >= Court.HOOP_Y + 0.02:
				BallPlay.release_dunk(m, p); q["lost"] = true
				if not q.has("dropped"): q["hang"] = 16 if p.data.dunk > 78 else 10
			else: BallPlay.release_shot(m, p, 50.0); q["lost"] = true         # did not get there: a short put-up
	if p.t > q.takeoff + 4 and not p.air: p.start(Act.LAND)

static func _shooting_foul(m: MatchSim, p: PlayerSim) -> void:
	if not p.air or p.info.has("foul") or p.info.has("clean"): return
	for o in m.opp_team(p.team):              # both where the last contact left them: this tick one has moved and the other not yet
		if o.act == Act.BLOCK and o.air and o.was.distance_to(p.was) < (o.radius + p.radius) * 1.02 and (o.ran - p.ran).length() > 1.6:
			if m.rng.randf() < 0.28: p.info["foul"] = o.id; p.balance = maxf(0.0, p.balance - 0.3)
			else: p.info["clean"] = true
			return

# ---------------------------------------------------------------- dribble moves
static func _launch_move(m: MatchSim, p: PlayerSim) -> void:
	var d := m.db
	var hand: int = d.hand
	p.info["f0"] = p.face; p.info["side"] = -hand
	var su: int = PlayerSim.TIMING[p.act][0]
	d.hc = d.hc if d.t == 0 else m.ball.pos.y - p.y
	d.t = 0; d.T = su; d.vc = 0.0
	if p.act in [Act.CROSS, Act.BEHIND]: d.to = -hand; d["behind"] = p.act == Act.BEHIND
	if p.act == Act.SPIN: d.T = su + 14; d["swap"] = true; d.to = -hand
	d.h0 = BallPlay.dribble_height(m, p); BallPlay._plan_release(m)
	m.emit("MOVE", p.id, {"act": p.act})

static func _dribble_move(m: MatchSim, p: PlayerSim) -> void:
	var tm: Array = PlayerSim.TIMING[p.act]
	var f0: float = p.info.f0; var fw := Court.dir(f0); var rt := Vector2(-fw.y, fw.x)
	var side: float = p.info.side
	var active: bool = p.t > tm[0] and p.t <= tm[0] + tm[1]
	var want := p.intent.move * p.top_speed(true); var look := f0; var push := p.acc
	var lift := clampf(p.intent.move.dot(fw), 0.0, 1.0)
	if p.t == tm[0] + 1: _punish(m, p, fw, rt * side)
	if active:
		push = 16.0
		match p.act:
			Act.CROSS: want = fw * (1.6 + 2.4 * lift) + rt * side * 4.6
			Act.BEHIND: want = fw * (2.4 + 2.2 * lift) + rt * side * 3.6
			Act.HESI: want = p.vel * 0.80; push = 11.0
			Act.SPIN:
				want = fw * 3.6 + rt * side * 3.2
				look = f0 - side * TAU * float(p.t - tm[0]) / tm[1]
			Act.STEPBACK: want = p.pos.normalized() * 4.8; look = Court.yaw(-p.pos)
	elif p.t <= tm[0]: want = p.vel * 0.93
	else: look = Court.yaw(want) if want.length() > 1.6 and p.act != Act.STEPBACK else Court.yaw(-p.pos)
	if p.act == Act.HESI and p.t == tm[0] + tm[1]: p.boost = 26
	if p.act == Act.STEPBACK and p.t == tm[0] + 1: p.balance = maxf(0.0, p.balance - 0.2)
	var keep := p.acc; p.acc = push
	p.motor(want, look, 40.0 if p.act == Act.SPIN else 10.0, maxf(push, 11.2))
	p.acc = keep
	if p.act == Act.SPIN and active: p.face = wrapf(look, -PI, PI)

## A dribble move only hurts a defender whose weight is on the wrong side (docs/01 §4).
static func _punish(m: MatchSim, p: PlayerSim, fw: Vector2, side: Vector2) -> void:
	var hist: Array = p.last_moves.get(p.act, [-9999, 0])
	var count: int = hist[1] + 1 if m.tick - hist[0] < 480 else 0
	p.last_moves[p.act] = [m.tick, count]
	var fresh: float = [1.0, 0.7, 0.4][mini(count, 2)]
	for o in m.opp_team(p.team):
		var d := o.pos - p.pos
		if d.length() > 2.6 or d.normalized().dot(fw) < -0.1: continue
		var weight := o.right() * o.lean + o.vel * 0.13
		var edge := clampf((p.data.handle - o.data.defense + 45) / 90.0, 0.0, 1.0)
		var wrong := -weight.dot(side)
		if p.act == Act.HESI: wrong = absf(o.vel.dot(fw)) * 0.28 + 0.1
		elif p.act == Act.STEPBACK: wrong = clampf(-weight.dot(p.pos.normalized()) + 0.25, 0.0, 1.0)
		var pen := 0.0
		if wrong > 0.35: pen = lerpf(8.0, 14.0, edge)
		elif wrong > -0.15: pen = lerpf(2.0, 6.0, edge)
		o.slow = maxi(o.slow, int(pen * fresh))
		if wrong > 0.35 and o.balance < 0.55 and o.stumbled != m.possession and not o.busy():
			o.stumbled = m.possession; o.start(Act.STUMBLE); m.emit("ANKLES", p.id, {"on": o.id})

static func _steal(m: MatchSim, p: PlayerSim) -> void:
	var tm: Array = PlayerSim.TIMING[Act.STEAL]
	p.motor(p.intent.move * p.vmax * 0.5, Court.yaw(Court.flat(m.ball.pos) - p.pos))
	if p.t <= tm[0] or p.t > tm[0] + tm[1] or p.info.has("tried") or m.owner < 0: return
	var o := m.players[m.owner]
	if o.team == p.team or o.y > 0.25: return
	var near := p.hand(false).distance_to(m.ball.pos)
	var skill: float = (p.data.steal - 60) / 40.0
	if near > 0.62 + 0.12 * skill: return
	p.info["tried"] = true
	var chance := 0.10
	if m.bstate == B.DRIBBLE: chance = 0.46 if m.db.air else 0.20
	chance += 0.22 * (p.data.steal - o.data.handle) / 40.0
	var to_me := (p.pos - o.pos).normalized()
	var behind := to_me.dot(o.fwd()) < -0.2
	var ball_side := (Court.flat(m.ball.pos) - o.pos).dot(to_me)
	if ball_side < 0.05: chance *= 0.35                    # the body shields the ball
	if m.rng.randf() < clampf(chance, 0.03, 0.75):
		m.stats[p.id].stl += 1; m.stats[o.id].tov += 1
		m.emit("STEAL", p.id, {"on": o.id})
		if m.rng.randf() < 0.45: m.fumble_lock[o.id] = m.tick + 24; lost_ball(m, o); o.finish(); BallPlay.gain(m, p, "STEAL")
		else:
			var v := p.fwd() * -1.2 + Vector2(m.rng.randf_range(-2.4, 2.4), m.rng.randf_range(-2.4, 2.4))
			BallPlay.knock_loose(m, p, Vector3(v.x, 0.8, v.y))
	elif m.rng.randf() < (0.34 if behind else 0.13): m.foul(p, o)
