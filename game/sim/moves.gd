class_name Moves
## Player actions: requests, buffering, and the per-tick update of every action (docs/01 §4, docs/09 §2.1).
const Act = PlayerSim.Act
const B = MatchSim.B
const JUMP_T := 12
const BUFFER := 8
const SKILL_ACT := {Intent.Skill.CROSS: Act.CROSS, Intent.Skill.HESI: Act.HESI, Intent.Skill.BEHIND: Act.BEHIND, Intent.Skill.SPIN: Act.SPIN, Intent.Skill.STEPBACK: Act.STEPBACK, Intent.Skill.INOUT: Act.INOUT, Intent.Skill.HOP: Act.HOP}
const CHAIN_GAP := 70             # ticks between two moves that still belong together

static func ideal(p: PlayerSim) -> int: return 24 if p.data.three >= 80 or p.data.mid >= 80 else 26

# ---------------------------------------------------------------- input to requests
static func control(m: MatchSim, p: PlayerSim) -> void:
	var it := p.intent
	var has: bool = m.owner == p.id
	var shoot_down := it.shoot and not p.prev_shoot
	var pass_down := it.pass_ball and not p.prev_pass
	var skill: int = it.skill if it.skill != p.prev_skill else 0
	if it.sprint: p.ran_at = m.tick
	if it.ult and not p.prev_ult: Ult.fire(m, p)
	if has and p.act in [Act.LAYUP, Act.DUNK]:            # the finish has begun: SKILL before the jump steps aside, SHOOT in the air brings the ball down and round
		if not p.air and skill: _euro(m, p)
		elif p.air and (shoot_down or skill): _clutch(m, p)
		if shoot_down or skill: return
	var attacking: bool = p.team == m.offense and m.bstate in [B.HELD, B.DRIBBLE, B.PASS]
	p.stance = it.guard and not has and not attacking and p.act == Act.NONE
	p.hands_up = p.stance and _near_shooter(m, p) or not has and not attacking and (Guard.reaches(m, p) or HoopEase.hand(m, p)); Guard.stand(p); p.rub = HoopEase.rub(m, p)
	p.screening = it.guard and attacking and not has and p.act == Act.NONE and p.vel.length() < 0.5
	p.screen_set = p.screen_set + 1 if p.screening else 0
	var r := {}
	if has:
		if shoot_down: r = {"k": "skill", "act": Act.STEPBACK, "then": true} if step_shot(m, p) else {"k": "shoot"}
		elif pass_down: r = {"k": "pass", "kind": it.pass_kind, "to": it.pass_to, "dir": it.move}
		elif skill: r = {"k": "skill", "act": SKILL_ACT.get(skill, -1)}
		if shoot_down and pass_down or skill and (shoot_down or pass_down): reject(m, p, "SAME_TICK")      # one button at a time: SHOOT, PASS, SKILL
	elif attacking:
		if pass_down:
			if p.calling <= 0: p.called = m.tick
			p.calling = 70; m.emit("CALL", p.id)
	else:
		if shoot_down: r = {"k": "jump"}
		elif pass_down and m.free: m.fetch = true; m.emit("FETCH", p.id)
		elif pass_down: r = {"k": "steal"}
	if not r.is_empty():
		r["left"] = BUFFER; if p.data.has("arts"): r["wish"] = Arts.wish(m, p, r.k)
		if _bouncing(m, p) and r.k != "skill": p.buffer = r; m.emit("BUFFERED", p.id, {"what": r.k})          # the move is coming, as soon as the ball has been down once: what is pressed now is for after it (CR-221)
		elif has and p.info.get("wait", false): m.emit("REPLACED", p.id, {"what": p.info.k}); p.finish(); _begin(m, p, r)      # one queued action, the last press wins
		elif not _open(p, r):
			if not p.buffer.is_empty(): m.emit("REPLACED", p.id, {"what": p.buffer.k})
			p.buffer = r; m.emit("BUFFERED", p.id, {"what": r.k})
		else: _begin(m, p, r)
	elif not p.buffer.is_empty():
		if _bouncing(m, p) or p.act in [Act.SPIN, Act.BULL] and not move_done(p) and p.info.get("bounced", false): p.buffer.left = BUFFER
		p.buffer.left -= 1
		if _open(p, p.buffer): var b := p.buffer; p.buffer = {}; _begin(m, p, b)
		elif p.buffer.left <= 0: m.emit("EXPIRED", p.id, {"what": p.buffer.k}); p.buffer = {}

## A spin or a shoulder out of standing waits for the first bounce.
static func _bouncing(m: MatchSim, p: PlayerSim) -> bool:
	var b: bool = m.owner == p.id and p.act in [Act.SPIN, Act.BULL] and p.info.get("wait", false) and m.bstate == B.DRIBBLE and m.db.get("first", false)
	if b: p.info["bounced"] = true
	return b
## SHOOT with the stick pulled away from the basket while he dribbles: a long step back, then the jumper (CR-026). Close to the hoop that is a fadeaway instead.
static func step_shot(m: MatchSim, p: PlayerSim) -> bool:
	return m.owner == p.id and m.cleared and m.bstate == B.DRIBBLE and not p.air and p.pos.length() > 4.0 and p.stamina > 16.0 and p.intent.move.length() > 0.4 and p.intent.move.normalized().dot(p.pos.normalized()) > 0.6 and (p.act == Act.NONE or move_done(p))
## Can this start now? The second half of a dribble move flows straight into a shot or a pass, its recovery into the next move.
static func _open(p: PlayerSim, r: Dictionary) -> bool: return not p.air and (not p.busy() or r.k in ["shoot", "pass"] and move_done(p) or r.k == "skill" and move_done(p, 1.0))
static func move_done(p: PlayerSim, share := 0.6) -> bool: return p.act in PlayerSim.DRIBBLES and not p.info.get("wait", false) and p.t >= PlayerSim.TIMING[p.act][0] + int(PlayerSim.TIMING[p.act][1] * share)

static func _near_shooter(m: MatchSim, p: PlayerSim) -> bool:
	if m.owner < 0: return false
	var o := m.players[m.owner]
	return o.team != p.team and o.pos.distance_to(p.pos) < 2.4 and (o.act in [Act.SHOT, Act.LAYUP, Act.PUMP] or m.bstate == B.HELD)

## He left the floor for a ball that never went up: the man who faked has earned something (CR-074). Once for each fake, whoever jumps first.
const FOOL_PAY := 10.0; const FOOL_LONG := 36; const FOOL_NEAR := 2.6
static func _fooled(m: MatchSim, d: PlayerSim) -> void:
	if m.owner < 0: return
	var h := m.players[m.owner]
	if h.team == d.team or not h.act in [Act.NONE, Act.PUMP] or m.tick - int(m.faked.get(h.id, -9999)) > FOOL_LONG or h.pos.distance_to(d.pos) > FOOL_NEAR: return
	m.faked.erase(h.id); m.emit("FOOLED", h.id, {"on": d.id}); Ult.gain(m, h, FOOL_PAY); Hype.add(m, h, "fooled")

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
			p.start(Act.SHOT, {"wait": true, "k": r.k, "at": m.tick, "new": true, "assist": keep, "feet": p.pos, "fin": "shot" if r.get("step", false) else finish_kind(m, p, 0.12), "step": r.get("step", false)}); if r.has("art"): p.info["art"] = r.art
			p.info["wish"] = r.get("wish", "")
		"pass":
			if not has: reject(m, p, "NO_BALL"); return
			var aim := pass_aim(m, p, r.dir, r.to, r.kind); var to: int = aim[0]
			if to < 0: reject(m, p, "NO_TARGET"); return
			r.kind = aim[1]
			p.start(Act.PASS, {"wait": true, "k": r.k, "at": m.tick, "new": true, "to": to, "kind": r.kind, "wish": r.get("wish", "")})
		"skill":
			if not has or m.bstate == B.HELD and m.dribble_used: reject(m, p, "NO_DRIBBLE"); return
			if m.bstate == B.HELD: BallPlay.start_dribble(m, p)
			if p.stamina < 6.0: reject(m, p, "TIRED"); return
			var a: int = r.act; var spot := a < 0; var n: int = 0 if r.get("then", false) else p.chain if m.tick - p.chain_at <= CHAIN_GAP and p.chain < 4 else 0; var sig := n >= 2
			if sig: a = p.signature()[n - 2]; spot = false       # third and fourth move of a chain: the character's own (CR-021)
			elif spot: a = Act.LEGS if n == 1 and p.chain_last != Act.LEGS else Act.CROSS
			var art := Arts.asked(m, p, ["space"] if r.get("then", false) else ["bully", "first"], r.get("wish", "")); var alone: bool = art == "first" and p.intent.move.length() <= 0.35; if art == "bully": a = Act.POST; spot = false; sig = false
			if alone: spot = false          # the thumb has left the stick: the step goes for the ring, not on the spot (CR-150)
			p.start(a, {"wait": true, "k": r.k, "at": m.tick, "new": true, "stick": p.intent.move, "place": spot, "sig": sig, "then": r.get("then", false)}); if art != "": p.info["art"] = art; p.info["alone"] = alone
		"jump":
			if has: reject(m, p, "HAS_BALL"); return
			var loose: bool = m.owner < 0 and m.bstate in [B.REBOUND, B.LOOSE] or m.bstate == B.SHOT and m.free_age > 20
			var art := Arts.asked(m, p, ["box"] if loose else ["chase", "roof"], r.get("wish", "")); p.start(Act.REBOUND if loose else Act.BLOCK); m.emit("STARTED", p.id, {"what": r.k})
			if art != "": p.info["art"] = art; Arts.use(m, p, art, m.owner); if art == "box": Arts.hold_off(m, p)
			if not loose: _fooled(m, p)
		"steal":
			if has: reject(m, p, "HAS_BALL"); return
			var grab: bool = m.owner >= 0 and Arts.asked(m, p, ["pick"], r.get("wish", "")) != ""; p.start(Act.STEAL); m.emit("STARTED", p.id, {"what": r.k})
			if grab: p.info["art"] = "pick"; Arts.use(m, p, "pick", m.owner)          # the button said so: it counts from here, whether the hand gets there or not (CR-150)

## A team-mate who is on his way up to the ring with nobody there in time, or -1: PASS means a high one for him to finish.
static func oop_man(m: MatchSim, p: PlayerSim) -> int:
	var best := -1; var bs := 0.55
	for q in m.mates(p): var c := Passing.chance(m, p, q); if c > bs: bs = c; best = q.id
	return best

## His own side's miss, met in the air: he does not come down with it (CR-028 F2). A great dunker close enough slams it.
static func put_back(m: MatchSim, p: PlayerSim) -> void:
	var left := (p.vy + sqrt(p.vy * p.vy + 2.0 * Court.G * maxf(p.y - 0.05, 0.0))) / Court.G * 60.0; var r := clampi(int(left * 0.55), 6, 10); var d := p.pos.length()
	if left < 8.0: return
	var a := p.pos / d if d > 0.1 else Vector2(0, 1); var tau := r / 60.0; var top: float = p.reach + p.y + p.vy * tau - 0.5 * Court.G * tau * tau; var slam: bool = p.data.dunk >= 75 and a.y > -0.2 and top > 3.24 and (p.pos + p.vel * tau).distance_to(a * 0.42) < 0.22          # in the air nobody changes his way: either he is flying there or he only gets a hand to it
	var side := 1.0 if p.pos.x <= 0.0 else -1.0; var go := maxi(p.t - PlayerSim.LOAD, 1); var spot := a * (0.42 if slam else clampf(d, 0.62, 1.6))
	var inf := {"takeoff": 0, "side": side, "v": p.vel, "h": p.hop_h(), "spot": spot, "assist": -1, "feet": p.pos, "tap": true, "st": "two" if slam else "tip", "put": true}
	if slam: inf["slam"] = go + r; inf["two"] = true
	else: inf["rel"] = go + r
	p.act = Act.DUNK if slam else Act.LAYUP; p.t = go; p.act_len = go + 60; p.info = inf; m.hold_blend = r - 2; m.dribble_used = true; m.emit("PUTBACK", p.id, {"slam": slam})

## [who gets the ball if he passes now, kind of pass]: the mark over the team-mate asks the same (CR-053).
static func pass_aim(m: MatchSim, p: PlayerSim, dir: Vector2, to := -1, kind := 0) -> Array:
	if to < 0: to = pick_receiver(m, p, dir)
	if to >= 0 and p.id == m.human_id and kind < 2: var up := oop_man(m, p); if up >= 0 and (up == to or dir.length() < 0.3): return [up, 3]          # the button says so
	return [to, kind]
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
	if p.trip >= 0 and not p.air:
		if m.owner == p.id or m.tick - p.trip_at > 90: p.trip = -1
		else: _floor(m, m.players[p.trip], p)
	var has: bool = m.owner == p.id
	if p.act == Act.NONE: _locomotion(m, p, has); return
	if p.info.get("wait", false):                    # the body gathers while the dribble comes back
		if not has: lost_ball(m, p); _locomotion(m, p, false); return
		if p.act == Act.SHOT and not p.intent.shoot and p.prev_shoot and p.pos.length() > 3.4 and p.info.get("fin", "shot") == "shot":
			m.emit("CANCELLED", p.id, {"what": p.info.k}); p.finish(); return
		_locomotion(m, p, true)
		if p.act == Act.SHOT and p.info.get("fin", "shot") != "shot" and p.pos.length() > 4.3 and m.tick - p.info.at < 50 and _driving(m, p, true): return          # keeps dribbling in until he is near enough to jump
		if BallPlay.in_reach(m, p): p.info.wait = false; _ready(m, p)
		return
	p.t += 1
	match p.act:
		Act.SHOT: _shot(m, p)
		Act.LAYUP: _layup(m, p)
		Act.DUNK: _dunk(m, p)
		Act.PASS:
			p.motor(p.vel * 0.94, Passing.look(m, p), 12.0)
			if p.t == p.info.get("rel", 7):
				if has: BallPlay.release_pass(m, p)
		Act.PUMP: p.motor(Vector2.ZERO, Court.yaw(-p.pos))
		Act.CROSS, Act.BEHIND, Act.HESI, Act.SPIN, Act.STEPBACK, Act.LEGS, Act.INOUT, Act.HOP, Act.SIDE, Act.BULL, Act.POST: _dribble_move(m, p)
		Act.STEAL: _steal(m, p)
		Act.BLOCK, Act.REBOUND:
			var look := Court.yaw(Court.flat(m.ball.pos) - p.pos); p.swing(look)
			if p.air: p.vel = HoopEase.drift(m, p); p.motor(p.vel, look)
			else:
				var go := _lunge(m, p); var keep := p.acc
				if go.length() > 2.3: p.acc = 24.0
				p.motor(go, look); p.acc = keep
			if p.t == PlayerSim.LOAD: p.jump(p.hop_h() * (1.08 if Arts.doing(p, "chase") else 1.0))
			if p.air and p.intent.shoot and not p.prev_shoot: p.info["again"] = p.t          # pressed once more on the way up: a tip-in
			if p.t > PlayerSim.LOAD + 4 and not p.air: p.start(Act.LAND)
			return
		Act.STUMBLE: p.motor(p.vel * 0.90, p.face)
		Act.FALL: p.motor(p.vel * 0.90, p.face if p.t < 44 else Court.yaw(Court.flat(m.ball.pos) - p.pos), 5.0)          # turns to the play while he gets up
		Act.CATCH: _locomotion(m, p, has)
		Act.LAND: p.motor(p.vel * 0.85, p.face, 14.0, 4.5)          # he runs his landing out
		_: p.motor(p.vel * 0.85, p.face)
	if p.t >= p.act_len and not p.air: p.finish()

## A jump goes at the ball, not straight up (CR-026): towards the shooter, or under the place where a rebound comes down. The stick pulled the other way keeps him where he is.
const LUNGE := 3.4
const LUNGE_T := 0.45                 # s of flight in which he covers the way: he lands in front of the shooter, not on him
static func _lunge(m: MatchSim, p: PlayerSim) -> Vector2:
	var free := p.intent.move * 2.2; var at := Vector2.INF; var most := LUNGE
	if m.owner >= 0:
		var o := m.players[m.owner]
		if o.team != p.team:
			var to := o.pos + o.vel * 0.25 - p.pos; var l := to.length()
			if Arts.doing(p, "chase"):                      # from behind, one last burst, to where the ball will be let go
				var goal: Vector2 = o.info.get("spot", o.pos.normalized() * 0.8); var there := goal + (p.pos - goal).normalized() * 0.40 - p.pos
				var left := maxf(0.20, (int(o.info.get("slam", o.info.get("rel", o.t + 27))) - o.t) / 60.0)
				return there.normalized() * minf(there.length() / left, clampf(p.ran.length() + 1.3, 5.0, 7.4))
			var far_ := HoopEase.reach(m, p); most = far_.y
			if l < far_.x: at = p.pos + to / maxf(l, 0.01) * maxf(l - (o.radius + p.radius + 0.10), 0.0)
	elif p.act == Act.REBOUND and m.bstate != B.PASS:
		var b := m.ball; var top := p.grab + p.hop_h() * 0.8; var fall := 0.0
		if b.pos.y > top: fall = (b.vel.y + sqrt(maxf(b.vel.y * b.vel.y + 2.0 * Court.G * (b.pos.y - top), 0.0))) / Court.G
		var spot := Court.flat(b.pos + b.vel * fall); most = 2.6 + HoopEase.far_leap(m, p)
		if spot.distance_to(p.pos) < 2.4: at = spot
	if at == Vector2.INF: return free
	var way := at - p.pos
	if p.intent.move.length() > 0.3 and p.intent.move.dot(way.normalized()) < -0.35: return free
	var fly := way / LUNGE_T; var dir := way.normalized(); var run := p.vel.dot(dir)
	if p.intent.sprint and run > 1.2 and m.owner >= 0 and m.players[m.owner].act == Act.SHOT: return dir * maxf(maxf((way.length() + 0.35) / LUNGE_T, run * 0.9), 2.8)          # a close-out at full speed does not stop in the air: he flies into the shooter, and that may be a foul
	return fly.limit_length(most)

static func _locomotion(m: MatchSim, p: PlayerSim, has: bool) -> void:
	var it := p.intent
	var want := it.move.limit_length(1.0) * p.top_speed(has)
	var look := p.face
	if has:
		if m.bstate == B.HELD:
			if want.length() > 0.8 and not m.dribble_used and (m.hold_blend == 0 and p.act == Act.NONE or m.hold_blend <= 9 and p.act == Act.CATCH and not p.air and p.vel.length() > 2.0 and want.normalized().dot(p.vel.normalized()) > 0.3): 
				if p.act == Act.CATCH: p.finish()          # who catches on the run puts it down at once, before his second step (CR-221)
				BallPlay.start_dribble(m, p)
			elif m.dribble_used: want = Vector2.ZERO
			else: want *= 0.3
		var sp := p.vel.length()
		var hoop := Court.yaw(-p.pos)
		look = Court.yaw(want) if want.length() > 1.6 else hoop
		if sp < 2.6 and want.length() > 1.6 and want.dot(-p.pos) < 0.0: look = hoop       # back up facing the hoop
		if p.info.get("wait", false) and p.info.get("fin", "shot") == "shot": want *= 0.55          # on the way to the rim he keeps his speed
	else:
		if m.passing.get("to", -1) == p.id and m.bstate == B.PASS:           # go to the catch point
			var d: Vector2 = m.passing.aim - p.pos
			want = d.normalized() * minf(p.vmax, minf(d.length() * 7.0, sqrt(16.0 * d.length()))) if d.length() > 0.12 else Vector2.ZERO      # no faster than he can stop there: runners went a metre past a lob
			look = Court.yaw(Court.flat(m.ball.pos) - p.pos)
		elif want.length() > 2.8 and not p.stance: look = Court.yaw(want)
		else:
			var focus := Court.flat(m.ball.pos)
			if p.team != m.offense and m.owner >= 0 and p.stance: focus = m.players[m.owner].pos
			look = Court.yaw(focus - p.pos)
	p.motor(want, look, 11.0)

static func _gather(m: MatchSim, p: PlayerSim) -> int: return clampi(roundi((p.data.height * 0.60 - m.ball.pos.y + p.y) * 14.0), 6, 11)      # ticks to lift the ball to the chest
static func _ready(m: MatchSim, p: PlayerSim) -> void:
	p.t = 0; p.info.erase("new"); m.emit("STARTED", p.id, {"what": p.info.k})
	if p.act != Act.SHOT: p.pay(p.act)
	if p.act == Act.SHOT:
		p.info["feet"] = p.pos
		_choose_finish(m, p)
		if p.act == Act.SHOT: p.info["fresh"] = m.bstate == B.HELD and not m.dribble_used; m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = _gather(m, p)
	elif p.act == Act.PASS: Passing.ready(m, p); m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = int(p.info.rel) - 1 if p.info.st == "over" else 6
	elif p.act in PlayerSim.DRIBBLES: _launch_move(m, p)

# ---------------------------------------------------------------- finishing
## Natural dunkers need little; anyone else gets up there only at full speed with a free road (CR-020 §3).
static func can_dunk(p: PlayerSim) -> bool:
	return p.data.dunk >= 60 and p.reach + p.jump_h * 1.12 >= 3.27 and p.stamina > 12.0
## The free road a dunk needs: a great dunker goes up beside a defender, but nobody through a man who stands there; a small man only alone on the break (CR-026).
static func dunk_lane(p: PlayerSim) -> float: return lerpf(1.05, 0.70, clampf((p.data.dunk - 60.0) / 35.0, 0.0, 1.0)) if can_dunk(p) else 2.0
static func sprinting(m: MatchSim, p: PlayerSim) -> bool: return p.intent.sprint or m.tick - p.ran_at < 24

## What SHOOT would do right now: "shot", "layup" or "dunk". The button on the screen shows the same answer.
## ahead: seconds of running the ball still needs to come back to the hand.
static func finish_kind(m: MatchSim, p: PlayerSim, ahead := 0.0) -> String: var k := _kind(m, p, ahead); return "layup" if k == "shot" and Arts.goes(m, p) else k
static func _kind(m: MatchSim, p: PlayerSim, ahead: float) -> String:
	var at := p.pos + p.vel * ahead; if at.dot(p.pos) <= 0.0 or at.length() < 0.8: at = p.pos
	var to := -at; var d := to.length(); var u := to.normalized()
	var drive := p.vel.dot(u); var push := p.intent.move.dot(u); var pushing := push > 0.35
	if at.y < -0.25 and d < 2.5: pushing = true
	var sky := Ult.on(p, "sky") or Ult.on(p, "quake") and d < 3.2
	if sky and d < 6.4 and at.y > -0.1 and (pushing or drive > 1.0 or d < 2.0): return "dunk"
	var run := sprinting(m, p)
	if d > 4.4 and _driving(m, p): return "dunk" if _lane(m, p, at) > dunk_lane(p) else "layup"
	if d > (4.8 if run else 4.3) or d > 1.5 and drive < 1.6 and not pushing: return "shot"
	if d > 3.4 and drive < 2.2: return "shot"
	if not run or at.y < -0.1 or p.stamina <= 12.0 or d > 4.4: return "layup"
	var lane := _lane(m, p, at)
	if lane <= dunk_lane(p) and Arts.ready(m, p, "poster") and (Arts.over(m, p, at) or (m.tick <= p.lit.get("poster", -1) or p.info.get("wish", "") == "poster") and Arts.possible(m, p, "poster")): return "dunk"
	if can_dunk(p): return "dunk" if (drive > 1.8 or d < 1.7) and lane > dunk_lane(p) else "layup"
	return "dunk" if drive > p.vmax * 0.62 and p.stamina > 45.0 and d > 1.3 and lane > dunk_lane(p) else "layup"

## Sprinting (or just let go of it: one thumb does both buttons) and pushing at the rim inside the arc: SHOOT means "take it in", also from too far to jump.
## To pull up, leave the stick or stop sprinting for 0.4 s. on = already on the way in.
static func _driving(m: MatchSim, p: PlayerSim, on := false) -> bool:
	return (on or sprinting(m, p)) and p.pos.length() < 6.3 and p.pos.y > 0.3 and p.intent.move.length() > 0.5 and p.intent.move.normalized().dot(-p.pos.normalized()) > 0.75 and p.stamina > 12.0 and (not m.use_shot_clock or m.shot_clock > 0.9)

## Distance of the nearest opponent to the straight way to the rim.
static func _lane(m: MatchSim, p: PlayerSim, at: Vector2) -> float:
	var lane := 9.0
	for o in m.opp_team(p.team):
		var k := clampf((o.pos - at).dot(-at) / maxf(at.length_squared(), 0.01), 0.0, 1.0)
		var wide := HoopEase.body(m, p, o)
		if k > 0.15 or wide > 0.5: lane = minf(lane, (at - at * k).distance_to(o.pos) - wide)
	return lane

static func _choose_finish(m: MatchSim, p: PlayerSim) -> void:
	var k := finish_kind(m, p); var asked: String = p.info.get("fin", "shot"); var d := p.pos.length()
	if asked == "dunk" and k == "layup" and d > 0.9 and d < 4.4 and p.pos.y > -0.1 and p.stamina > 12.0 and (sprinting(m, p) or p.vel.length() > 3.0) and _lane(m, p, p.pos) > dunk_lane(p) * 0.85: k = "dunk"          # what the button said when it was pressed
	elif asked != "shot" and k == "shot" and d < 4.8: k = "layup"
	if k == "shot": return
	var side: float = float(m.db.get("hand", 1)) if m.db.has("hand") else 1.0
	if k == "dunk": _start_dunk(m, p, side)
	else: _start_layup(m, p, side)
	m.bstate = B.HELD; m.dribble_used = true; m.hold_blend = 8          # in the hands before the jump lifts them

## Euro step: one long step to the side of the stick before the jump. Once.
static func _euro(m: MatchSim, p: PlayerSim) -> void:
	var q := p.info
	if q.has("euro") or p.t > q.takeoff - 3 or p.pos.length() < 1.3: return
	var u: Vector2 = (q.spot - p.pos).normalized(); var r := Vector2(-u.y, u.x); var s := signf(p.intent.move.dot(r))
	if s == 0.0 or absf(p.intent.move.dot(r)) < 0.2: s = -signf(q.side)
	q["euro"] = p.t; q["es"] = s; q.takeoff += 8; p.act_len += 8; p.pay(Act.INOUT)
	if q.has("rel"): q.rel += 8
	else: q.slam += 8
	m.emit("EURO", p.id, {}); _punish(m, p, u, r * s)
## m/s2 a planted foot gives in the two steps of a gather, and how much the push of the jump itself can still bend the way (m/s). More than that looked like a teleport (CR-029 D3).
const GATHER := 20.0
const BEND := 1.4
## Ticks on the floor before the jump: as few as the distance asks for, more when the speed he brings along points somewhere else.
static func run_up(p: PlayerSim, spot: Vector2, up: int, least: int, few: int) -> int:
	for go in range(clampi(least, few, 34), 35):
		var at := p.pos; var v := p.vel
		for k in go:
			var want := ((spot - at) / ((go + up - k) / 60.0)).limit_length(p.vmax * 0.95)
			v += (want - v).limit_length(GATHER / 60.0); at += v / 60.0
		if ((spot - at) / (up / 60.0) - v).length() < BEND * 0.9: return go
	return 34
static func _spring(p: PlayerSim, want: Vector2) -> void:
	p.vel = want if Ult.on(p, "sky") else p.vel + (want - p.vel).limit_length(BEND)
## The run-up: straight to the take-off, or round the defender after a euro step.
static func _approach(p: PlayerSim) -> void:
	var q := p.info
	if not q.has("euro"):
		q.v = ((q.spot - p.pos) / (maxf(q.get("rel", q.get("slam", 0)) - p.t + 1, 2) / 60.0)).limit_length(p.vmax * 0.95)          # corrected at every step: out of a dribble move he starts with a speed of his own
		var push := p.acc; p.acc = GATHER; p.motor(q.v, Court.yaw(q.v), 10.0, GATHER); p.acc = push; return
	var u: Vector2 = (q.spot - p.pos).normalized(); var v: float = maxf(q.v.length(), 4.2); var k: int = p.t - q.euro
	var want: Vector2 = (u * 0.55 + Vector2(-u.y, u.x) * q.es * 0.85) * v if k <= 9 else u * v
	var a := p.acc; p.acc = 24.0; p.motor(want, Court.yaw(u), 10.0, 24.0); p.acc = a

## In the air: down with the ball, past the hand that comes to block it, and up again on the other side. Once a jump; a dunk turns into a lay-up.
static func _clutch(m: MatchSim, p: PlayerSim) -> void:
	var q := p.info
	if q.has("ct") or q.get("lost", false) or q.has("hang") or p.act == Act.DUNK and p.t > q.slam - 5 or p.t < q.takeoff + 3: return
	if p.act == Act.LAYUP and p.t > q.rel - 2: return
	var fall := (p.vy + sqrt(p.vy * p.vy + 2.0 * Court.G * maxf(p.y - 0.12, 0.0))) / Court.G * 60.0          # ticks until he is nearly down
	if fall < 8.0: return                                  # too late, he is coming down
	var rel := p.t + clampi(int(fall), 8, 17)
	var u := (-p.pos).normalized(); var side := p.intent.move.dot(Vector2(-u.y, u.x)); var s := signf(side) if absf(side) > 0.25 else -signf(q.side)
	var spot := p.pos + p.vel * ((rel - p.t) / 60.0) * 0.85 + Vector2(-u.y, u.x) * s * 0.30
	if spot.length() < 0.62: spot = (spot if spot.length() > 0.05 else Vector2(s, 0.3)).normalized() * 0.62
	spot.y = maxf(spot.y, -0.62)
	p.act = Act.LAYUP; p.act_len = rel + 60; var at := Court.flat(m.ball.pos) - p.pos
	p.info = {"takeoff": q.takeoff, "rel": rel, "side": -signf(q.side), "v": q.v, "h": q.h, "spot": spot, "assist": q.get("assist", -1), "feet": q.feet, "tap": true, "ct": p.t, "ctk": m.tick, "ch": m.ball.pos.y - p.y, "cx": at.dot(p.right()), "cz": at.dot(p.fwd())}
	m.hold_blend = 0; p.stamina = maxf(0.0, p.stamina - 4.0); m.emit("CLUTCH", p.id, {})

static func _start_layup(m: MatchSim, p: PlayerSim, side: float) -> void:
	var a := p.pos.normalized() if p.pos.length() > 0.3 else Vector2(0, 1)
	if a.y < 0.05: a = Vector2(signf(a.x) if a.x != 0.0 else 1.0, 0.12).normalized()       # come around the board
	var art := Arts.asked(m, p, ["teardrop", "power"], p.info.get("wish", "")); var st: String = {"teardrop": "floater", "power": "power"}[art] if art != "" else Finish.layup(m, p); var spot := a * 0.78
	if st == "reverse":                               # under the ring and up on the other side: the rim keeps the defender's hand away
		spot = Vector2(-signf(p.pos.x) * 0.72, 0.42); side = signf(Vector2(-(spot - p.pos).y, (spot - p.pos).x).dot(-spot)); side = 1.0 if side == 0.0 else side
	elif st == "hook": spot = a * clampf(p.pos.length() - 0.30, 1.05, 2.7)          # a short step across, the body between the ball and the man
	elif st == "floater": spot = a * clampf(p.pos.length() - 0.9, 1.5, 2.3)
	var dist := p.pos.distance_to(spot)
	var h := p.jump_h * 0.86
	var up := int(sqrt(2.0 * h / Court.G) * 60.0 * 0.90)
	var go := run_up(p, spot, up, ceili(dist / (p.vmax * 0.90) * 60.0) - up, 12 if m.tick - p.chain_at < 45 else 9)          # out of a dribble move he needs both steps of the gather
	var v := (spot - p.pos) / ((go + up) / 60.0)
	var inf := {"takeoff": go, "rel": go + up, "side": side, "v": v, "h": h, "spot": spot, "assist": p.info.get("assist", -1), "feet": p.pos, "tap": not p.intent.shoot, "st": st}
	p.start(Act.LAYUP, inf); p.act_len = go + 60; if art != "": p.info["art"] = art; Arts.use(m, p, art)
	m.emit("DRIVE", p.id, {"kind": "LAYUP", "st": st})

static func _start_dunk(m: MatchSim, p: PlayerSim, side: float) -> void:
	var a := p.pos.normalized() if p.pos.length() > 0.3 else Vector2(0, 1)
	if a.y < 0.25: a = Vector2(signf(a.x) * 0.97, 0.25)
	var poster := Arts.asked(m, p, ["poster"], p.info.get("wish", "")) != ""; var st := Finish.dunk(m, p); var spot := a * (0.50 if st == "reverse" else 0.42)
	var h := maxf(p.jump_h * 1.12, 3.24 - p.reach)
	if Ult.on(p, "sky"): h = maxf(h, 1.02)
	var up := int(sqrt(2.0 * h / Court.G) * 60.0)
	var dist := p.pos.distance_to(spot)
	var go := run_up(p, spot, up + 1, ceili(dist / (p.vmax * 0.92) * 60.0) - up, 12 if m.tick - p.chain_at < 45 else 8)
	p.start(Act.DUNK, {"takeoff": go, "slam": go + up + 1, "side": side, "st": st, "v": (spot - p.pos) / ((go + up + 1) / 60.0), "h": h, "spot": spot, "assist": p.info.get("assist", -1), "feet": p.pos, "two": not st in ["one", "tomahawk", "windmill"]})
	p.act_len = go + 90; if poster: p.info["art"] = "poster"; Arts.use(m, p, "poster")
	m.emit("DRIVE", p.id, {"kind": "DUNK", "st": st})

static func _shot(m: MatchSim, p: PlayerSim) -> void:
	var id := ideal(p)
	var to := Court.yaw(-p.pos)
	if not p.info.has("rel") and not p.intent.shoot:
		if p.t < JUMP_T:                              # let go before his feet leave the floor: a pump fake (CR-068)
			var keep := p.info; p.start(Act.PUMP); p.info["assist"] = keep.get("assist", -1); m.dribble_used = not keep.get("fresh", false); m.faked[p.id] = m.tick; m.emit("PUMP", p.id); return      # caught, not dribbled yet: he may still drive (docs/01 section 3)
		p.info["rel"] = maxi(p.t, 15); p.info["ms"] = (p.t - id) * 1000.0 / 60.0 + p.intent.sub_ms
	if p.t == JUMP_T:
		var away := p.intent.move.dot(-p.pos.normalized())
		if away < -0.45 and not p.info.get("step", false):
			p.info["fade"] = true; p.balance = maxf(0.0, p.balance - 0.25)
			p.vel = p.pos.normalized() * 1.7
		else: p.vel *= 0.55
		Arts.shot(m, p); p.pay(Act.SHOT); p.jump(0.20 + 0.30 * p.jump_h)
	p.motor(Vector2.ZERO, to, 14.0)
	if m.owner == p.id and not p.info.get("lost", false):
		if p.t > 8 and BallPlay.strip_check(m, p): return
		_shooting_foul(m, p)
		if not p.info.has("rel") and p.t >= id + 11: p.info["rel"] = p.t; p.info["ms"] = 11000.0 / 60.0
		if p.info.has("rel") and p.t >= p.info.rel: BallPlay.release_shot(m, p, p.info.ms); p.info["done"] = true
	if p.t > JUMP_T + 4 and not p.air: p.start(Act.LAND)

## Body control: a bumped finisher bends the path back to the planned spot, within what a body can do.
static func _air_steer(p: PlayerSim, spot: Vector2, at: int) -> void:
	var want := ((spot - p.pos) / (maxf(at - p.t, 2) / 60.0)).limit_length(p.vmax * (1.5 if Ult.on(p, "sky") else 0.9))
	p.vel += (want - p.vel).limit_length(11.0 / 60.0)
	var look := Finish.turn(p, p.info.takeoff, at); p.motor(p.vel, look, 22.0 if p.info.get("st", "") in ["spin", "spin360", "reverse"] else 9.0)

## The high pass he runs for has been cut out or knocked away (CR-110). Still on the floor he plays on; in the air there is nothing left to reach for.
static func _called_off(m: MatchSim, p: PlayerSim) -> bool:
	if not p.info.has("oop") or p.info.get("lost", false) or m.owner == p.id or m.bstate == B.PASS and m.passing.get("to", -1) == p.id: return false
	if p.air: p.info["lost"] = true; return false
	p.finish(); return true
static func _layup(m: MatchSim, p: PlayerSim) -> void:
	if _called_off(m, p): return
	var q := p.info
	if p.t < q.takeoff: _approach(p)
	elif p.t == q.takeoff:
		_spring(p, ((q.spot - p.pos) / ((q.rel - q.takeoff) / 60.0)).limit_length(p.vmax)); p.jump(q.h); m.emit("TAKEOFF", p.id); if Arts.doing(p, "power"): Arts.shove(m, p, 1.0)
	elif p.t < q.rel: _air_steer(p, q.spot, q.rel)
	else: p.motor(p.vel, p.face if p.info.get("st", "") == "reverse" else Court.yaw(-p.pos), 9.0)
	if not p.intent.shoot and p.prev_shoot: q["up"] = p.t * 1000.0 / 60.0 + p.intent.sub_ms
	if m.owner == p.id and not q.get("lost", false):
		if p.t > q.takeoff and BallPlay.strip_check(m, p): return
		_shooting_foul(m, p)
		if p.t >= q.rel and not (p.t < q.rel + 9 and p.air and p.y > 0.15 and p.vel.length() > 2.0 and BallPlay.beneath(m.ball.pos, 0.40)):          # flying past under the ring he keeps it until he is out on the other side (KI-43)
			var ms := 50.0
			if q.has("up") and not q.tap and q.up > q.takeoff * 16.7: ms = clampf(q.up - q.rel * 1000.0 / 60.0, -120.0, 120.0); ms = ms if absf(ms) <= Shooting.PERFECT_MS * 2.0 else 50.0
			if absf(ms) <= Shooting.PERFECT_MS * 2.0 and ms != 50.0: ms = 0.0
			BallPlay.release_shot(m, p, ms); q["lost"] = true
	if p.t > q.takeoff + 4 and not p.air: p.start(Act.LAND)

static func _dunk(m: MatchSim, p: PlayerSim) -> void:
	if _called_off(m, p): return
	var q := p.info
	if p.t < q.takeoff: _approach(p)
	elif p.t > q.takeoff and p.t < q.slam: _air_steer(p, q.spot, q.slam)
	elif p.t == q.takeoff:
		_spring(p, ((q.spot - p.pos) / ((q.slam - q.takeoff) / 60.0)).limit_length(p.vmax * (1.5 if Ult.on(p, "sky") else 1.0))); p.jump(q.h); m.emit("TAKEOFF", p.id); if Arts.doing(p, "poster"): Arts.shove(m, p, 0.7)
	elif q.has("hang"):
		q.hang -= 1; p.vel = Vector2.ZERO; p.vy = 0.0
		p.t = q.slam + 1
		if q.hang <= 0: q.erase("hang"); q["dropped"] = true
		return
	else: p.motor(p.vel, p.face if p.info.get("st", "") == "reverse" else Court.yaw(-p.pos), 9.0)
	if p.t > q.takeoff + 4 and p.pos.length() < 0.7: var u := p.pos.normalized(); p.vel += u * maxf(-p.vel.dot(u) - maxf(p.pos.length() - q.spot.length(), 0.0) * 60.0, 0.0)          # his arms reach the ring, his head stays out of the net (CR-046)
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
## The hand meets the ball on its way up, or takes back one it has just let go, instead of waiting at the waist.
static func _take_low(m: MatchSim, p: PlayerSim) -> void:
	var d := m.db; var at := Court.flat(m.ball.pos) - p.pos
	d["rise"] = clampf(m.ball.vel.y, 0.0, 2.0); d.hand = d.to; d.air = false; d["hit"] = false; d["behind"] = false; d["legs"] = false; d["swap"] = false
	d.hc = m.ball.pos.y - p.y; d.t = 0; d["start"] = Vector2(at.dot(p.right()), at.dot(p.fwd()))

static func _launch_move(m: MatchSim, p: PlayerSim) -> void:
	var d := m.db; d.erase("first")
	if d.get("air", false): _take_low(m, p)
	var hand: int = d.hand
	var a: int = p.act; var fresh: bool = m.tick - p.chain_at > CHAIN_GAP
	if fresh or p.chain >= 4: p.chain = 1
	elif a != p.chain_last or p.info.get("sig", false): p.chain = mini(p.chain + 1, 4); Ult.gain(m, p, 3.0); if p.chain >= 3: Hype.add(m, p, "chain")
	p.chain_last = a; p.chain_at = m.tick; p.info["chain"] = p.chain; if p.info.has("art"): Arts.use(m, p, p.info.art)
	p.info["f0"] = p.face; p.info["side"] = hand if a == Act.INOUT else -hand
	if a == Act.POST: p.info["f0"] = Court.yaw(-p.pos)
	if a == Act.SIDE:                                  # to the side the stick asks for, else away from the ball hand
		var q := p.right().dot(p.intent.move); p.info["side"] = (1 if q > 0.0 else -1) if absf(q) > 0.3 else -hand
	if a in [Act.HOP, Act.BULL]: var st: Vector2 = p.intent.move; p.info["f0"] = Court.yaw(st if st.length() > 0.4 else -p.pos)
	var su: int = PlayerSim.TIMING[p.act][0]
	d.hc = d.hc if d.t == 0 else m.ball.pos.y - p.y
	if d.has("start"): var at := Court.flat(m.ball.pos) - p.pos; d["start"] = Vector2(at.dot(p.right()), at.dot(p.fwd()))          # still on its way from where it was caught: it goes on from where it is now, not from there once more
	d.t = 0; d.T = su + (2 if a == Act.BEHIND and d.has("rise") else 0); d.vc = d.get("rise", 0.0); d.erase("rise"); d["inout"] = p.act == Act.INOUT
	if p.act in [Act.CROSS, Act.BEHIND, Act.LEGS]: d.to = -hand; d["behind"] = p.act == Act.BEHIND; d["legs"] = p.act == Act.LEGS
	d["swap"] = p.act == Act.SPIN
	if p.act == Act.SIDE: d.to = int(p.info.side)
	if p.act == Act.SPIN: d.T = su + 14; d.to = -hand
	if d.has("start"):          # caught high and wide a moment ago: a few ticks more for the way down, or the ball jumps
		var way := (d.start as Vector2).distance_to(BallPlay.hand_local(p, d.hand)); var drop := maxf(d.hc - 0.45, 0.0)
		d.T = clampi(ceili(1.5 * sqrt(way * way + drop * drop) / 0.33), d.T, d.T + 3)
	d.h0 = BallPlay.dribble_height(m, p); BallPlay._plan_release(m)
	m.emit("MOVE", p.id, {"act": p.act, "chain": p.chain, "place": p.info.get("place", false), "sig": p.info.get("sig", false)})
	if p.chain >= 2: Hype.trick(m, p, "combo")

static func _dribble_move(m: MatchSim, p: PlayerSim) -> void:
	var tm: Array = PlayerSim.TIMING[p.act]
	var f0: float = p.info.f0; var fw := Court.dir(f0); var rt := Vector2(-fw.y, fw.x)
	var side: float = p.info.side
	var active: bool = p.t > tm[0] and p.t <= tm[0] + tm[1]
	var stick := p.intent.move if not p.info.get("alone", false) or p.intent.move.length() > 0.35 else -p.pos.normalized(); var want := stick * p.top_speed(true); var look := f0; var push := p.acc
	var lift := clampf(stick.dot(fw), 0.0, 1.0)
	if p.t == tm[0] + 1: _punish(m, p, fw, rt * side)
	if active and p.info.get("place", false): push = 13.0; want = rt * side * 1.2 + p.intent.move * 1.4; look = Court.yaw(-p.pos)
	elif active:
		push = 18.0
		if p.act in [Act.CROSS, Act.INOUT, Act.BEHIND]: push = 30.0
		match p.act:
			Act.INOUT: want = fw * (2.2 + 2.6 * lift) + rt * side * (-1.6 if p.t <= tm[0] + 2 else 6.4)          # sells the crossover, then goes on with the same hand
			Act.HOP: push = 46.0 if p.info.get("sig", false) else 26.0; want = fw * p.vmax * 1.04
			Act.SIDE: push = 34.0; want = rt * side * 7.0 + fw * (0.6 + 1.6 * lift); look = Court.yaw(-p.pos)
			Act.BULL: push = 24.0; want = fw * p.vmax * 0.90; if p.t == tm[0] + 4: _bump(m, p, fw, 1.0)
			Act.POST:                                  # turns his back, two hard steps toward the basket, the ball far from the defender
				push = 20.0; want = fw * 2.9; look = f0 + side * 2.5
				if p.t in [tm[0] + 4, tm[0] + 11]: _bump(m, p, fw, 1.15 if Arts.doing(p, "bully") else 0.8)
			Act.CROSS: want = fw * (1.8 + 2.6 * lift) + rt * side * 6.4
			Act.BEHIND: want = fw * (2.4 + 2.2 * lift) + rt * side * 3.6
			Act.HESI: want = p.vel * 0.80; push = 11.0
			Act.SPIN:
				want = fw * 3.6 + rt * side * 3.2
				look = f0 - side * TAU * float(p.t - tm[0]) / tm[1]
			Act.STEPBACK: var leap: bool = p.info.get("then", false); var hard: bool = p.info.get("sig", false); push = 46.0 if leap else 32.0 if hard else 18.0; want = p.pos.normalized() * (7.9 if leap else 6.3 if hard else 5.4); look = Court.yaw(-p.pos)
	elif p.t <= tm[0]: want = p.vel * (0.80 if p.act == Act.HOP else 0.93)
	else: look = Court.yaw(want) if want.length() > 1.6 and p.act != Act.STEPBACK else Court.yaw(-p.pos)
	if p.act in [Act.HESI, Act.HOP] and p.t == tm[0] + tm[1]: p.boost = 36 if p.info.get("sig", false) and p.act == Act.HOP else 26
	if p.t == tm[0] + tm[1] and Arts.doing(p, "first"): p.boost = 44
	if p.act == Act.STEPBACK and p.t == tm[0] + 1 and not p.info.get("sig", false) and not p.info.has("art"): p.balance = maxf(0.0, p.balance - 0.2)
	if p.info.get("then", false) and p.t > tm[0] + tm[1]: _begin(m, p, {"k": "shoot", "step": true, "art": "space"} if p.info.has("art") else {"k": "shoot", "step": true}); return
	var keep := p.acc; p.acc = push
	p.motor(want, look, 40.0 if p.act == Act.SPIN else (15.0 if p.act == Act.POST else 10.0), maxf(push, 11.2))
	p.acc = keep
	if p.act == Act.SPIN and active: p.face = wrapf(look, -PI, PI)

const READABLE := [Act.CROSS, Act.BEHIND, Act.SPIN, Act.LEGS, Act.INOUT, Act.HESI, Act.HOP, Act.SIDE]          # not the shoulder, the back and the step back: standing does not answer those
## A dribble move only hurts a defender whose weight is on the wrong side (docs/01 §4).
static func _punish(m: MatchSim, p: PlayerSim, fw: Vector2, side: Vector2) -> void:
	var hist: Array = p.last_moves.get(p.act, [-9999, 0])
	var count: int = hist[1] + 1 if m.tick - hist[0] < 480 else 0
	p.last_moves[p.act] = [m.tick, count]
	var place: bool = p.info.get("place", false); var link: float = 1.0 + 0.22 * maxi(p.chain - 1, 0)          # on the spot the rhythm counts, not one move
	var fresh: float = [1.0, 0.7, 0.4][mini(count, 2)] if not place else 1.0
	for o in m.opp_team(p.team):
		var d := o.pos - p.pos
		if Ult.on(p, "phantom"):                       # nobody in front of him stays on his feet, whatever he is doing
			if d.length() < 3.0 and d.normalized().dot(fw) > -0.4: _floor(m, p, o)
			continue
		if d.length() > 2.6 or d.normalized().dot(fw) < -0.1: continue
		if Ult.on(o, "shadow"): o.ready = PlayerSim.READY_T; o.slow = 0; o.balance = 1.0; continue          # wherever he goes, she goes
		var weight := o.right() * o.lean + o.vel * 0.13
		var edge := clampf((p.data.handle - o.data.defense + 36) / 72.0, 0.0, 1.0)
		var wrong := -weight.dot(side)
		if place:                                       # he has to sit and guess: a little later on his feet, a little less settled
			o.balance = maxf(0.0, o.balance - (0.10 + 0.10 * edge) * link); o.slow = maxi(o.slow, int(lerpf(1.0, 4.0, edge) * link))
			continue
		if p.act in [Act.HESI, Act.HOP]: wrong = absf(o.vel.dot(fw)) * 0.28 + 0.1
		elif p.act in [Act.BULL, Act.POST]: wrong = 0.0
		elif p.act == Act.STEPBACK: wrong = clampf(-weight.dot(p.pos.normalized()) + 0.25, 0.0, 1.0)
		# he stood his ground: feet set, weight in the middle, close enough. His first slide is as quick as the move itself (CR-022)
		if p.act in READABLE and absf(wrong) < 0.15 and o.intent.move.dot(side) > -0.4 and o.stance and o.vel.length() < 3.0 and o.balance > 0.6 and d.length() < 1.6: o.ready = PlayerSim.READY_T; o.slow = 0; continue
		if o.stance and p.act in READABLE and Arts.can(m, o, "wall"): Arts.use(m, o, "wall", p.id); o.ready = PlayerSim.READY_T; o.slow = 0; o.balance = 1.0; continue          # he does not fall for it, wherever his weight is
		var pen := 0.0
		if wrong > 0.35: pen = lerpf(8.0, 14.0, edge)
		elif wrong > -0.15: pen = lerpf(2.0, 6.0, edge)
		if p.info.get("art", "") in ["first", "space"]: pen = maxf(pen, 13.0)
		o.slow = maxi(o.slow, int(pen * fresh * link))
		if o.stumbled != m.possession and (wrong > 0.35 and o.balance < 0.55 or p.chain >= 3 and edge + 0.12 * (p.chain - 3) + 0.4 * wrong + 0.30 * heavy(p, o) > 0.62): _break(m, p, o)

## Shoulder or back into the man in front: what he gives way depends on who is stronger.
static func _bump(m: MatchSim, p: PlayerSim, fw: Vector2, much: float) -> void:
	for o in m.opp_team(p.team):
		var d := o.pos - p.pos
		if d.length() > 1.25 or d.normalized().dot(fw) < 0.35 or o.air or o.busy(): continue
		if p.act == Act.BULL and Guard.charged(m, p, o): Guard.charge(m, p, o); return
		var k := clampf((p.data.strength - o.data.strength + 45) / 80.0, 0.0, 1.0) * much
		o.vel = fw * 3.4 * k + o.vel * 0.3; o.balance = maxf(0.0, o.balance - 0.40 * k); o.slow = maxi(o.slow, int(14.0 * k)); p.vel *= 0.72 + 0.28 * k; m.emit("SHOVE", p.id, {"on": o.id, "k": k})

static func _break(m: MatchSim, p: PlayerSim, o: PlayerSim) -> void:
	if o.busy() or o.air or m.tick - o.broke < 90: return
	var big := heavy(p, o); var x := m.rng.randf(); var down := x < FALL_BIG * big + FALL_EVEN
	if not down and x > lerpf(0.35, 0.85, big): o.broke = m.tick; o.slow = maxi(o.slow, 10); return          # he saves it with one long step
	if down: _floor(m, p, o); return
	o.broke = m.tick; o.stumbled = m.possession; o.start(Act.STUMBLE); _broken(m, p, o, false)
## Off his feet, sitting on the floor. A man in the air goes down when he lands.
static func _floor(m: MatchSim, p: PlayerSim, o: PlayerSim) -> void:
	if o.act == Act.FALL: return
	if o.air: o.trip = p.id; o.trip_at = m.tick; return
	o.broke = m.tick; o.stumbled = m.possession; o.trip = -1; o.start(Act.FALL); o.vel = p.fwd() * 0.9; _broken(m, p, o, true)
static func _broken(m: MatchSim, p: PlayerSim, o: PlayerSim, down: bool) -> void:
	m.emit("ANKLES", p.id, {"on": o.id, "down": down}); Ult.gain(m, p, 26.0 if down else 18.0); Hype.add(m, p, "ankles"); m.broke[p.id] = m.tick
## 0..1: how much heavier the defender is than the man who dances in front of him. A centre has a hard time with a guard, a guard with a guard has not.
static func heavy(p: PlayerSim, o: PlayerSim) -> float: return clampf((o.mass - p.mass - 8.0) / 34.0, 0.0, 1.0)
const FALL_BIG := 0.075; const FALL_EVEN := 0.01          # a man on the floor is a highlight, not a tactic

static func _steal(m: MatchSim, p: PlayerSim) -> void:
	var tm: Array = PlayerSim.TIMING[Act.STEAL]
	var art := Arts.doing(p, "pick"); var way := Court.flat(m.ball.pos) - p.pos; p.motor(way.limit_length(1.0) * p.vmax * 0.6 if art and way.length() > 0.45 else p.intent.move * p.vmax * 0.5, Court.yaw(way))
	if p.t <= tm[0] or p.t > tm[0] + tm[1] or p.info.has("tried") or m.owner < 0: return
	var o := m.players[m.owner]
	if o.team == p.team or o.y > 0.25: return
	var near := p.hand(false).distance_to(m.ball.pos)
	var skill: float = (p.data.steal - 60) / 40.0
	if near > 0.62 + 0.12 * skill + (0.20 if art else 0.0): return
	p.info["tried"] = true
	var chance := 0.10
	if m.bstate == B.DRIBBLE: chance = 0.49 if m.db.air else 0.20
	chance += 0.22 * (p.data.steal - o.data.handle) / 40.0
	var to_me := (p.pos - o.pos).normalized()
	var behind := to_me.dot(o.fwd()) < -0.2
	var ball_side := (Court.flat(m.ball.pos) - o.pos).dot(to_me)
	if ball_side < 0.05: chance *= 0.35                    # the body shields the ball
	if art: chance += 0.18
	chance += HoopEase.steal(m, p)
	if Ult.on(p, "shadow"): chance += 0.20
	if m.rng.randf() < clampf(chance, 0.03, 0.75):
		m.stats[p.id].stl += 1; m.stats[o.id].tov += 1; Ult.gain(m, p, 22.0); Hype.lost(m, o.team); Hype.add(m, p, "steal"); Hype.stop(m, p)
		m.emit("STEAL", p.id, {"on": o.id})
		if m.rng.randf() < 0.45: m.fumble_lock[o.id] = m.tick + 24; lost_ball(m, o); o.finish(); BallPlay.gain(m, p, "STEAL")
		else:
			var v := p.fwd() * -1.2 + Vector2(m.rng.randf_range(-2.4, 2.4), m.rng.randf_range(-2.4, 2.4))
			BallPlay.knock_loose(m, p, Vector3(v.x, 0.8, v.y))
	elif m.rng.randf() < (0.34 if behind else 0.05 if art else 0.13) * HoopEase.rough(m, p): m.foul(p, o)
