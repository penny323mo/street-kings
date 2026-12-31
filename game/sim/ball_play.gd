class_name BallPlay
## Everything that may change the ball state or its owner: dribble cycle, hold, pass, shot, claims (docs/07 §4, §6, §7).
const Act = PlayerSim.Act
const B = MatchSim.B
const OVER := {"tip": 0.16, "put": 0.16, "power": 0.26, "overhand": 0.30, "spin": 0.30, "finger": 0.32, "scoop": 0.34, "reverse": 0.36, "hook": 0.90, "floater": 0.80}          # how far above the ring a finish goes, m: a real one just clears the iron; only the two that are meant to go over a tall man are lobbed
const GLASS := ["overhand", "power", "spin"]          # laid against the board when he comes from the side

# ---------------------------------------------------------------- held and dribbled ball
static func hold_point(p: PlayerSim) -> Vector3:
	var f := p.fwd(); var r := p.right()
	var h: float = p.data.height
	var o := Vector3(0.10, h * 0.60, 0.36)                 # right, up, forward
	if p.chin > 0.0: var c := smoothstep(0.0, 1.0, p.chin); o = o.lerp(Vector3(0.0, h * 0.73, 0.31), c)
	match p.act:
		Act.SHOT:
			var last := Moves.ideal(p); var u := smoothstep(1.0, last - 9.0, p.t); var push := smoothstep(last - 8.0, last + 0.0, p.t)          # to the forehead with a bent elbow, then the arm sends it off
			o = Vector3(0.10, lerpf(lerpf(h * 0.60, h * 1.03, u), p.reach - 0.20, push), lerpf(0.36, 0.23, u) + 0.05 * sin(PI * minf(u, 1.0)))
		Act.PUMP:
			var w := clampf(p.t / float(p.act_len), 0.0, 1.0); var u := smoothstep(0.0, 0.45, w) * smoothstep(1.0, 0.50, w)
			o = Vector3(0.10, lerpf(h * 0.60, h * 0.86, u), lerpf(0.36, 0.25, u) + 0.04 * sin(u * PI))         # the way of a real shot as far as the forehead: elbows bent, close to the face (CR-048)
		Act.LAYUP:
			var u := clampf((p.t - p.info.takeoff + 6) / float(p.info.rel - p.info.takeoff + 6), 0.0, 1.0)
			var s: float = p.info.side
			o = Finish.lay_hold(p, u); var sh := Vector3(0.0 if p.info.get("st", "") == "power" else 0.17 * s, h * 0.80, 0.02); o = sh + (o - sh).limit_length(p.reach - 0.42 - h * 0.80)          # as far as the arm is long
			if p.info.has("ct"):                      # brought down past the defender's hand and up again on the other side
				var len_ := float(maxi(p.info.rel - p.info.ct, 1)); u = clampf((p.t - p.info.ct) / len_, 0.0, 1.0); var low := lerpf(minf(p.info.ch, p.reach - 0.45), h * 0.66, clampf((len_ - 5.0) / 14.0, 0.12, 0.34))          # little time: a small dip
				o = Vector3(lerpf(p.info.cx, 0.20 * s, smoothstep(0.0, 0.85, u)), lerpf(p.info.ch, low, smoothstep(0.0, 0.45, u)) if u < 0.45 else lerpf(low, p.reach - 0.37, smoothstep(0.45, 1.0, u)), lerpf(p.info.cz, 0.27, smoothstep(0.0, 0.5, u)) + 0.06 * sin(u * PI))
		Act.DUNK:
			var u := clampf((p.t - p.info.takeoff + 7) / float(p.info.slam - p.info.takeoff + 5), 0.0, 1.0)
			o = Finish.dunk_hold(p, u)
		Act.PASS:
			o = Passing.hold(p, clampf(p.t / float(p.info.get("rel", 7)), 0.0, 1.0))
	var at := Vector3(p.pos.x, p.y + o.y, p.pos.y) + Vector3(r.x, 0, r.y) * o.x + Vector3(f.x, 0, f.y) * o.z
	if p.act == Act.DUNK and p.t > p.info.slam - 9:       # the slam: down through the ring in the last 0.15 s
		var c := Vector2(at.x, at.z).limit_length(0.045)
		at = at.lerp(Vector3(c.x, Court.HOOP_Y + 0.13, c.y), smoothstep(-9.0, 0.0, p.t - p.info.slam) * smoothstep(0.66, 0.24, Vector2(at.x, at.z).length()))
	if p.act == Act.LAYUP:                                # the hand cannot carry the ball into the board or the ring
		var d := BallSolver.dist(at)
		if d < 0.0: at -= (BallSolver._contact(at)[0] as Vector3) * d
	return at

## A caught ball travels with the body and comes round the shoulder to the chest: never through the head, never left behind by a runner. t = share of the rest of the way.
static func _bring_in(m: MatchSim, p: PlayerSim, to: Vector3, t: float) -> Vector3:
	var o := Vector3(p.pos.x, p.y, p.pos.y); var c := m.ball.pos + Vector3(p.pos.x - p.was.x, p.vy * Court.TICK if p.air else 0.0, p.pos.y - p.was.y) - o; var g := to - o
	var a1 := wrapf(atan2(g.x, g.z) - p.face, -PI, PI); var a0 := lerpf(a1, wrapf(atan2(c.x, c.z) - p.face, -PI, PI), smoothstep(0.03, 0.16, Vector2(c.x, c.z).length())); var a := lerpf(a0, a1, minf(1.0, t * 1.8)); var side := smoothstep(0.5, 1.2, absf(a) - absf(a1))          # right over his head there is no way round (CR-047)
	var r := maxf(lerpf(Vector2(c.x, c.z).length(), Vector2(g.x, g.z).length(), t), 0.34 * side if c.y < p.data.height + Court.R else 0.0)
	return o + Vector3(sin(p.face + a) * r, lerpf(c.y, g.y, t * (1.0 - 0.7 * side)), cos(p.face + a) * r)

static func give(m: MatchSim, p: PlayerSim) -> void:
	var gained: bool = m.owner != p.id
	m.owner = p.id; p.feed_to = -1; m.last_touch = p.id; m.from_shot = false; m.passing = {}; m.shot = {}
	m.bstate = B.HELD; m.dribble_used = false; m.db = {}
	if gained: m.possession += 1
	m.hold_blend = clampi(roundi(m.ball.pos.distance_to(hold_point(p)) * 9.0), 6, 15)      # a ball won far from the chest takes longer to bring in
	m.stats[p.id].touch += 1

## Ball won in open play. Handles change of possession, clearing and the shot clock.
static func gain(m: MatchSim, p: PlayerSim, how: String) -> void:
	var change: bool = p.team != m.offense
	var after_rim: bool = m.bstate == B.REBOUND or m.shot.get("rim", false)
	give(m, p)
	if change or after_rim: m.shot_clock = m.shot_len if change else minf(m.shot_len, 14.0)
	if change:
		m.offense = p.team
		m.cleared = Court.beyond_arc(p.pos) > 0.2
		if m.cleared and Court.beyond_arc(p.pos) > 0.2 and Court.beyond_arc(Court.flat(m.ball.pos)) <= 0.0: m.cleared = false      # both feet and the ball
		if not m.take_out: m.cleared = true
	m.emit("GAIN", p.id, {"how": how, "change": change})
	if m.last_play and change: m._end_period(); return
	if m.clock_pending: return
	if p.air and p.act in [Act.LAYUP, Act.DUNK] and p.info.has("oop"): p.act = Act.REBOUND; p.t = PlayerSim.LOAD + maxi(p.t - int(p.info.takeoff), 1); p.info = {}          # the high pass went off his hands and he got it after all: he comes down with it
	if p.act == Act.NONE and not p.air: p.start(Act.CATCH)

static func dribble_height(m: MatchSim, p: PlayerSim) -> float:
	var h: float = p.data.height * (0.47 + 0.010 * minf(p.vel.length(), 6.0))          # higher and further ahead on the run
	if p.act in PlayerSim.DRIBBLES: h = {Act.CROSS: 0.52, Act.LEGS: 0.46, Act.INOUT: 0.54, Act.HOP: 0.58, Act.HESI: 0.60, Act.STEPBACK: 0.56, Act.BEHIND: 0.62, Act.SPIN: 0.70, Act.SIDE: 0.56, Act.BULL: 0.52, Act.POST: 0.62}[p.act] - (0.06 if p.info.get("place", false) else 0.0)          # low and quick
	else:
		for o in m.opp_team(p.team): if o.pos.distance_to(p.pos) < 1.7: h *= 0.84; break
	return h

## A man with the ball sees the line: walking, dribble moves and steps back stop in front of it. Only a sprint or a bump carries him over (CR-026 R11).
static func mind_the_line(p: PlayerSim) -> void:
	if (p.air or p.intent.sprint) and not p.act in PlayerSim.DRIBBLES: return
	if absf(p.pos.x) > Court.HALF_W - 1.6: p.vel.x = minf(p.vel.x * signf(p.pos.x), maxf(Court.HALF_W - 0.30 - absf(p.pos.x), 0.0) * 7.0) * signf(p.pos.x)
	if p.pos.y > Court.Z_TOP - 1.6: p.vel.y = minf(p.vel.y, maxf(Court.Z_TOP - 0.30 - p.pos.y, 0.0) * 7.0)
	elif p.pos.y < Court.Z_BASE + 1.2: p.vel.y = maxf(p.vel.y, -maxf(p.pos.y - Court.Z_BASE - 0.30, 0.0) * 7.0)
	if absf(p.pos.x) > Court.HALF_W - 0.30 and absf(p.pos.x) > absf(p.was.x): p.pos.x = p.was.x
	if p.pos.y > Court.Z_TOP - 0.30 and p.pos.y > p.was.y or p.pos.y < Court.Z_BASE + 0.30 and p.pos.y < p.was.y: p.pos.y = p.was.y

static func hand_local(p: PlayerSim, hand: int) -> Vector2:          # right, forward
	var sp := p.vel.length()
	return Vector2((0.46 if p.act in [Act.CROSS, Act.SIDE] and not p.info.get("wait", false) else 0.35) * hand, 0.27 + 0.038 * minf(sp, 6.0))

static func start_dribble(m: MatchSim, p: PlayerSim) -> void:
	m.bstate = B.DRIBBLE; m.dribble_used = true
	var hand := hand_for(m, p, int(m.db.get("hand", 1)))          # the first bounce already goes to the right side of him
	# from over his head (a rebound) it takes longer to bring it down than from the chest: no hand moves it at 25 m/s
	m.db = {"first": true, "hand": hand, "to": hand, "air": false, "t": 0, "T": maxi(6, ceili((m.ball.pos.y - 1.2) * 9.0)), "hc": m.ball.pos.y, "vc": 0.0, "h0": dribble_height(m, p)}
	var at := Court.flat(m.ball.pos) - p.pos; m.db["start"] = Vector2(at.dot(p.right()), at.dot(p.fwd()))      # the ball leaves from where it was held
	_plan_release(m)

## A dribble is a push, not a drop (KI-29): the hand takes the rising ball at h0, rides up a little with it, pushes it down PUSH metres and lets go at hr.
const FEED := 0.34                 # how much steadier the shot is after the best pass there is
## A good pass helps the man it finds open. With a hand in his face there is little left of it, or closing out would be useless.
static func steady(fed: float, c: float) -> float: return 1.0 - FEED * fed * (1.0 - 0.85 * clampf(c / 0.7, 0.0, 1.0))
const FEED_T := 100                # ticks in which it has to leave the hand
const PUSH := 0.25
const V_CATCH := 1.3
static func _plan_release(m: MatchSim) -> void:                      # down speed so the catch happens still rising at vc
	var d := m.db; var p := m.players[m.owner]
	var vc := V_CATCH
	var vup := sqrt(vc * vc + 2.0 * Court.G * maxf(d.h0 - Court.R, 0.05))
	var vimp := vup / Court.E_FLOOR
	d["hr"] = maxf(d.h0 - (PUSH * p.data.height / 1.85 * (1.0 - 0.14 * minf(p.vel.length(), 6.0)) if p.act not in PlayerSim.DRIBBLES else 0.10), 0.36)
	d["down"] = sqrt(maxf(vimp * vimp - 2.0 * Court.G * (d.hr - Court.R), 0.01))
	d["td"] = (vimp - d.down) / Court.G
	d["vup"] = vup
	d["Tair"] = d.td + (vup - vc) / Court.G

## Which hand goes on with the ball (CR-049): the one away from the man who guards him, and with nobody near the one away from the hoop, so that he goes left with the left and right with the right.
## Seen from the way he is about to run, not from where he still looks. A poor handler trusts his weak hand less and changes later.
const SWITCH := 0.34                 # sine of the angle at which the danger is clearly on one side
static func hand_for(m: MatchSim, p: PlayerSim, hand: int) -> int:
	if p.act != Act.NONE or p.info.get("wait", false): return hand
	var fw := p.fwd(); var go := p.intent.move; var turn := 0.0
	if go.length() > 0.4: turn = fw.angle_to(go); fw = go.normalized()          # positive: to his right
	elif p.vel.length() < 0.8 and not p.stance: return hand
	var rt := Vector2(-fw.y, fw.x); var e := -p.pos.normalized() * 0.5
	for o in m.players:
		if o.team != p.team: var to := o.pos - p.pos; e += to.normalized() * 2.0 * clampf(1.0 - to.length() / 3.2, 0.0, 1.0)
	var side := e.normalized().dot(rt); var need := SWITCH + 0.22 * clampf((60.0 - p.data.handle) / 30.0, 0.0, 1.0); var want := hand
	if absf(side) > need: want = -1 if side > 0.0 else 1
	elif absf(turn) > 0.9: want = 1 if turn > 0.0 else -1
	return want if want == hand or m.tick - int(m.db.get("since", -999)) >= 40 or absf(turn) > 0.9 else hand          # not from hand to hand with every bounce

static func in_hand(m: MatchSim) -> bool:
	return m.bstate == B.HELD or m.bstate == B.DRIBBLE and not m.db.air

## For a shot, a pass or a dribble move the hands go to the ball instead of waiting for it to come all the way up: right after the push, or once it has bounced to knee height.
static func in_reach(m: MatchSim, p: PlayerSim) -> bool:
	if m.bstate == B.DRIBBLE and m.db.get("first", false) and p.act in [Act.SPIN, Act.BULL] and not m.db.get("hit", false): return false          # from standing with the ball: both feet would have gone before it left his hand (CR-221)
	if in_hand(m): return true
	var d := m.db
	if m.bstate != B.DRIBBLE or d.get("behind", false) and d.t * Court.TICK < d.Tair * 0.82: return false          # behind the back: once it has come round
	return d.t <= 4 and d.to == d.hand or d.get("hit", false) and m.ball.pos.y - p.y > 0.42

static func dribble(m: MatchSim, p: PlayerSim) -> void:
	var d := m.db
	d.t += 1
	var loc: Vector2; var yb: float
	if not d.air:
		var u: float = clampf(d.t / float(d.T), 0.0, 1.0); var tt: float = d.T * Court.TICK
		# Hermite: catch height and speed into release height and speed
		var h00 := 2 * u * u * u - 3 * u * u + 1; var h10 := u * u * u - 2 * u * u + u
		var h01 := -2 * u * u * u + 3 * u * u; var h11 := u * u * u - u * u
		yb = h00 * d.hc + h10 * tt * d.vc + h01 * d.hr - h11 * tt * d.down
		loc = hand_local(p, d.hand)
		if d.has("start"): loc = (d.start as Vector2).lerp(loc, smoothstep(0.0, 1.0, u))
		if d.t >= d.T:
			d.erase("start")
			d.air = true; d.t = 0; d["from"] = loc; m.emit("DRIBBLE_PUSH", p.id)
			if d.to == d.hand and not d.get("inout", false):
				d.to = hand_for(m, p, d.hand)
				if d.to != d.hand: d["since"] = m.tick; m.emit("HAND", p.id, {"to": d.to})
	else:
		var tt: float = d.t * Court.TICK
		if tt < d.td: yb = d.hr - d.down * tt - 0.5 * Court.G * tt * tt
		else:
			var q: float = tt - d.td
			yb = Court.R + d.vup * q - 0.5 * Court.G * q * q
			if not d.get("hit", false): d["hit"] = true; m.emit("BOUNCE", p.id, {"v": d.vup})
		var u := clampf(tt / d.Tair, 0.0, 1.0)
		if d.to == d.hand and tt < d.td * 0.8 and not d.get("inout", false):          # he turns, or a man comes to that side, while the ball is on its way down: the other hand is there when it comes up
			var h := hand_for(m, p, d.hand)
			if h != d.hand: var now := (d.from as Vector2).lerp(hand_local(p, d.to), u); d.to = h; d["from"] = (now - hand_local(p, h) * u) / (1.0 - u); d["since"] = m.tick; m.emit("HAND", p.id, {"to": h})
		var to := hand_local(p, d.to)
		loc = (d.from as Vector2).lerp(to, u)
		if d.get("inout", false): loc.x -= 0.32 * d.hand * sin(u * PI)          # in towards the other hand and out again
		if d.hand != d.to:
			var arc := sin(u * PI)
			loc.y += arc * (-0.72 if d.get("behind", false) else (-0.34 if d.get("legs", false) else 0.16))
			if d.get("swap", false): loc *= 1.0 - 0.5 * arc          # a spin keeps the ball close to the body
		if tt >= d.Tair:
			d.erase("first"); d.air = false; d.t = 0; d.hand = d.to; d["hit"] = false; d["behind"] = false; d["legs"] = false; d["inout"] = false; d.hc = yb; d.vc = V_CATCH
			d.T = 12 if p.vel.length() > 3.0 else 13
			d.h0 = dribble_height(m, p)
			if hand_for(m, p, d.hand) != d.hand: d.T = 7; d.h0 *= 0.84          # he only touches it: across at once, and low
			_plan_release(m)
			m.emit("DRIBBLE_CATCH", p.id)
	var w := p.pos + p.right() * loc.x + p.fwd() * loc.y
	var np := Vector3(w.x, yb, w.y)
	m.ball.vel = (np - m.ball.pos) / Court.TICK if m.ball.pos.distance_to(np) < 0.5 else Vector3.ZERO
	m.ball.pos = np
	m.ball.rot = Vector3(cos(p.face), 0, -sin(p.face)) * 6.0

# ---------------------------------------------------------------- release
static func set_free(m: MatchSim, st: int, v: Vector3) -> void:
	m.from_shot = st == B.SHOT
	m.bstate = st; m.owner = -1; m.ball.vel = v; m.ball.rot = Shooting.back(v, -3.0); m.db = {}; m.free_age = 0
	m.ball.hit_rim = false; m.ball.hit_board = false; m.ball.hit_floor = false; m.ball.hit_speed = 0.0
	m.ball.netted = false; m.ball.gate.reset(m.ball.pos)

static func knock_loose(m: MatchSim, by: PlayerSim, v: Vector3, lock := 24) -> void:
	if m.owner >= 0:
		var o := m.players[m.owner]
		m.fumble_lock[o.id] = m.tick + lock
		Moves.lost_ball(m, o)
		if o.act in [Act.SHOT, Act.LAYUP, Act.DUNK, Act.PASS, Act.PUMP] or o.act in PlayerSim.DRIBBLES:
			if o.air: o.info["lost"] = true
			else: o.finish()
	m.last_touch = by.id
	m.shot = {}; m.passing = {}
	set_free(m, B.LOOSE, v)

const PRESS := 0.18
static func contest(m: MatchSim, p: PlayerSim) -> float:
	var hd := (Court.HOOP - p.pos).normalized()
	var best := 0.0; var second := 0.0
	var rel_h := p.y + p.reach
	for o in m.opp_team(p.team):
		var d := o.pos - p.pos; var l := d.length()
		if l > 2.4 or o.act == Act.STUMBLE or o.act == Act.FALL: continue
		var front := lerpf(0.30, 1.0, clampf((hd.dot(d / maxf(l, 0.01)) + 0.35) / 1.1, 0.0, 1.0))
		var up: bool = o.hands_up or o.act == Act.BLOCK and o.air
		var gap: float = (o.y + o.reach) * (1.0 if up else 0.80) - rel_h
		var c := pow(clampf(1.0 - (l - 0.62) / 1.6, 0.0, 1.0), 1.15) * front * clampf(0.88 + gap * 0.38, 0.2, 1.2) * lerpf(0.82, 1.24, (o.data.defense - 40) / 55.0)
		c *= 1.0 + PRESS * Guard.front(p, o, p.info.get("st", ""))          # right in his way (CR-222)
		c *= HoopEase.contest(m, p, o)
		if p.act in [Act.LAYUP, Act.DUNK]: c *= lerpf(1.12, 0.72, clampf((p.mass - o.mass + 20.0) / 60.0, 0.0, 1.0))          # at the rim a big body holds a small defender off
		if c > best: second = best; best = c
		else: second = maxf(second, c)
	return clampf(best + 0.3 * second, 0.0, 1.1)

static func beneath(at: Vector3, r: float) -> bool: return at.y < Court.HOOP_Y - 0.02 and Vector2(at.x, at.z).length() < r

static func release_shot(m: MatchSim, p: PlayerSim, ms: float) -> void:
	var from := m.ball.pos
	var d := p.pos.length()
	var kind: int = Act.LAYUP if p.act == Act.DUNK else p.act      # a dunk that ran out of room becomes a put-up
	var c := contest(m, p)
	if kind == Act.SHOT and Ult.on(p, "rain") and absf(ms) <= Shooting.PERFECT_MS * 2.0: ms = 0.0
	elif kind == Act.SHOT and p.mark > 0 and absf(ms) <= Shooting.PERFECT_MS * 1.7: ms = 0.0
	c *= (0.35 if Ult.on(p, "rain") and kind == Act.SHOT else 1.0) * (0.5 if p.mark > 0 else 1.0) * (0.4 if Ult.on(p, "bull") else 1.0) * (0.5 if Ult.on(p, "phantom") else 1.0) * (0.55 if kind == Act.SHOT and Ult.on(p, "still") or kind == Act.LAYUP and (Ult.on(p, "comet") or Ult.on(p, "glide")) else 1.0) * (0.45 if p.info.has("ct") else 1.0) * Arts.aim(p, 0)
	var three := Court.is_three(p.info.get("feet", p.pos)); var rate: float = p.data.three if three else p.data.mid
	var feel: Array = Finish.FEEL.get(p.info.get("st", "overhand"), [1.0, 1.0]) if kind == Act.LAYUP and p.act == Act.LAYUP else [1.0, 1.0]; if kind == Act.LAYUP: c *= feel[1]
	var tc := Shooting.timing_class(ms, Shooting.window(rate, c, d) * Arts.aim(p, 1)) if kind == Act.SHOT else Shooting.timing_class(ms)
	var target := Vector3(0, Court.HOOP_Y, 0)
	var v: Vector3; var sg: float
	if kind == Act.LAYUP:
		sg = 0.054 * feel[0] * Shooting.skill((p.data.layup + p.data.rebound) * 0.5 if p.info.has("put") else p.data.layup) * [0.85, 1.0, 1.35][tc] * (1.0 + lerpf(6.0, 4.0, clampf((p.data.control - 60) / 25.0, 0.0, 1.0)) * c) * (1.0 + 0.35 * p.tired()) * (1.0 + 0.12 * maxf(0.0, d - 1.2)) * (1.12 if p.info.has("ct") else 1.0) * steady(p.fed(m.tick), c) * Arts.aim(p, 2)
		target = Shooting.apply_error(from, target, sg * Shooting.trunc_gauss(m.rng), sg * 0.8 * Shooting.trunc_gauss(m.rng))
		var st: String = "put" if p.act == Act.DUNK or p.info.has("put") else p.info.get("st", "overhand"); v = Vector3.ZERO
		if st in GLASS and Court.flat(from).length() < 1.5 and absf(from.x) > 0.40 * Court.flat(from).length() and from.z > 0.10: v = Shooting.bank(from, target)
		if v == Vector3.ZERO: v = Shooting.lay(from, target, OVER.get(st, 0.30))
		if beneath(from, Court.RIM_C):                    # no way in from below: the top of its flight is the underside of the iron
			var out := (Court.flat(from) if Court.flat(from).length() > 0.02 else p.pos).normalized() * (Court.RIM_C + 0.10); var vy := sqrt(2.0 * Court.G * maxf(Court.HOOP_Y - Court.R - Court.TUBE - from.y, 0.03))
			v = Court.up((out - Court.flat(from)) * Court.G / vy, vy)
	else:
		var r := rate
		sg = Shooting.sigma(minf(d, 6.9) if Ult.on(p, "rain") else d, tc, c) * Shooting.under(r, c) * steady(p.fed(m.tick), c) * Arts.aim(p, 2)
		if tc == 0: sg *= (1.0 + 0.25 * (1.0 - p.balance)) * (1.0 + 0.35 * p.tired())          # good timing carries the body along
		else: sg *= (1.0 + 0.5 * (1.0 - p.balance)) * minf(1.5, 1.0 + 0.07 * p.vel.length()) * (1.0 + 0.35 * p.tired())
		sg = minf(sg, Shooting.sigma_cap(d))
		target = Shooting.apply_error(from, target, Shooting.bias(ms, d, c) + sg * Shooting.trunc_gauss(m.rng), Shooting.side(sg, tc, c) * Shooting.trunc_gauss(m.rng))
		if m.brick != Vector2.INF: var u := -Court.flat(from).normalized(); var w := u * -m.brick.y + u.orthogonal() * m.brick.x; target = Vector3(w.x, Court.HOOP_Y, w.y)
		v = Shooting.bank(from, target, 0.44, 24, Shooting.BACK_SHOT) if Arts.doing(p, "glass") else Vector3.ZERO
		if v == Vector3.ZERO: v = Shooting.launch(from, target, 4.0)
	set_free(m, B.SHOT, v)
	m.ball.rot = Shooting.back(v, Shooting.BACK_SHOT if kind == Act.SHOT else Shooting.BACK_LAY)
	m.last_touch = p.id
	m.shot = {"by": p.id, "pts": 3 if three else 2, "rim": false, "kind": kind, "rate": rate if kind == Act.SHOT else 99.0, "c": c, "ms": ms, "tc": tc, "d": d, "tick": m.tick, "assist": p.info.get("assist", -1), "poss": m.possession, "sure": Ult.unstoppable(p), "ult": Ult.kind(p) if p.ult > 0 else "", "oop": p.info.has("oop"), "put": p.info.has("put"), "clutch": p.info.has("ct"), "st": p.info.get("st", ""), "ctk": p.info.get("ctk", -1)}; if p.info.has("art"): m.shot["art"] = p.info.art
	if kind == Act.SHOT: p.mark = 0; if Ult.on(p, "rain") or Ult.on(p, "still") or m.n < 2 and Ult.on(p, "gift"): Ult.end(m, p)
	m.fumble_lock[p.id] = m.tick + 24
	if p.info.has("foul"): m.shot["foul"] = p.info.foul
	m.stats[p.id].fga += 1
	if three: m.stats[p.id].tpa += 1
	if tc == 0: m.stats[p.id].perfect += 1
	m.emit("SHOT", p.id, m.shot.duplicate())

static func release_dunk(m: MatchSim, p: PlayerSim) -> void:
	set_free(m, B.SHOT, Vector3(0, -6.0, 0))
	m.ball.gate.arm_dunk(m.ball.pos)
	m.last_touch = p.id
	m.shot = {"by": p.id, "pts": 2, "rim": false, "kind": Act.DUNK, "c": contest(m, p), "ms": 0.0, "tc": 1, "d": 0.4, "tick": m.tick, "assist": p.info.get("assist", -1), "poss": m.possession, "oop": p.info.has("oop"), "put": p.info.has("put"), "st": p.info.get("st", ""), "ult": Ult.kind(p) if p.ult > 0 else ""}; if p.info.has("art"): m.shot["art"] = p.info.art
	if Ult.on(p, "sky"): Ult.end(m, p)
	m.stats[p.id].fga += 1
	m.emit("DUNK", p.id, m.shot.duplicate())

static func release_pass(m: MatchSim, p: PlayerSim) -> void:
	var to := m.players[p.info.to]
	var kind: int = p.info.get("kind", 0); var st: String = p.info.get("st", "chest")
	if kind == 3 and Passing.can_oop(m, p, to) and Passing.throw_oop(m, p, to):          # 3: high to the ring for him to finish; when that is no longer on, an ordinary lob
		if Ult.on(p, "gift"): Ult.end(m, p)
		m.last_touch = p.id; m.fumble_lock[p.id] = m.tick + 15; m.emit("PASS", p.id, {"to": to.id, "kind": 3, "st": "oop"}); return
	if kind == 3: kind = 1
	var art := Arts.passing(m, p, to); var from := m.ball.pos
	var tt := 0.3
	var aim := to.pos
	for _i in 3:
		var l := Vector2(from.x, from.z).distance_to(aim)
		tt = 0.62 + 0.045 * l if kind == 1 else maxf(0.18, l / (9.4 if kind == 2 else 13.2 if art == "needle" else 11.5))
		aim = to.pos + to.vel * minf(tt, 0.7) * 0.85
	aim = Court.clamp_in(aim, 0.35)
	var spread: float = 0.05 * Shooting.skill(p.data.passing) * (1.0 + contest(m, p)) * Passing.FEEL[st][0] * (0.5 if art == "needle" else 1.0)
	aim += Vector2(m.rng.randfn(), m.rng.randfn()) * spread
	var v: Vector3
	if kind == 2:                       # floor point at 60 % of the way
		var t1 := tt * 0.6
		var fp := Vector2(from.x, from.z).lerp(aim, 0.62)
		v = Shooting.timed(from, Vector3(fp.x, Court.R, fp.y), t1)
	else: v = Shooting.timed(from, Vector3(aim.x, minf(to.reach - 0.15, 2.3) if kind == 1 else to.data.height * 0.68, aim.y), tt)
	set_free(m, B.PASS, v)
	m.ball.rot = Shooting.back(v, -0.68 * Vector2(v.x, v.z).length() / Court.R if kind == 2 else 12.0)          # a bounce pass is rolled off the fingers, so that the floor does not hold it up
	m.passing = {"by": p.id, "to": to.id, "aim": aim, "T": int(tt * 60.0), "kind": kind, "tick": m.tick, "sure": Ult.on(p, "gift"), "st": st}; if art != "": m.passing["art"] = art; Arts.use(m, p, art, to.id)
	if Ult.on(p, "gift"): Ult.end(m, p)
	m.last_touch = p.id
	m.fumble_lock[p.id] = m.tick + 15
	m.emit("PASS", p.id, {"to": to.id, "kind": kind, "st": st})

# ---------------------------------------------------------------- per tick
## The free court: a ball that went in is loose once it is out of the net, a lost ball stays where it rolls, and there is no time limit on picking it up.
static func _free(m: MatchSim) -> void:
	m.free_age = mini(m.free_age, 400); m.cleared = true
	if m.owner == m.human_id: m.fetch = false
	if m.bstate == B.SCORING and m.ball.pos.y < 2.2: m.bstate = B.LOOSE; m.shot = {}
static func update(m: MatchSim) -> void:
	if m.free: _free(m)
	if m.owner >= 0:
		var p := m.players[m.owner]
		if m.bstate == B.DRIBBLE: dribble(m, p)
		else:
			var h := hold_point(p)
			if m.hold_blend > 0:
				m.hold_blend -= 1
				h = _bring_in(m, p, h, 1.0 / (m.hold_blend + 1.0))
			m.ball.vel = (h - m.ball.pos) / Court.TICK; m.ball.pos = h
		if not m.cleared and Court.beyond_arc(p.pos) > 0.2 and Court.beyond_arc(Court.flat(m.ball.pos)) > 0.0:
			m.cleared = true; m.emit("CLEARED", p.id)
		if not p.air and not Court.in_bounds(p.pos, 0.02) and not m.practice: _out(m, p.id)
		return
	m.free_age += 1
	var start := m.ball.pos
	for _i in 4:
		var at := m.ball.pos; var v := m.ball.vel
		m.ball.step(Court.TICK / 4)
		if m.bstate == B.BLOCKED: m.bstate = B.LOOSE
		if m.ball.gate.scored: _basket(m); return
		if m.free and m.bstate in [B.LOOSE, B.SCORING]: bodies(m)
		if m.ball.hit_board and m.bstate == B.SHOT: m.shot["board"] = true
		if m.ball.hit_rim and m.bstate == B.SHOT:
			if _blocks(m, at, v): return              # the hand was there first
			m.bstate = B.REBOUND; m.shot["rim"] = true; m.shot_pending = false
	_sounds(m)
	if m.phase != MatchSim.Phase.LIVE: return          # a whistle: nobody wins the ball after it
	if m.ball.invalid:
		m.ball.invalid = false; m.ball.pos = Vector3(0, 1.0, 5.0); m.emit("ERR_BALL_INVALID"); m.dead("ERR"); return
	if m.bstate == B.SHOT and _blocks(m, m.ball.pos, m.ball.vel): return
	if m.bstate == B.PASS:
		_pass_flight(m, start)
		if m.phase != MatchSim.Phase.LIVE: return
	if m.owner < 0 and m.bstate != B.SCORING: _claims(m)
	if m.owner < 0: _bounds(m)
	fence(m)
	if m.free_age > 300 and m.phase == MatchSim.Phase.LIVE and (m.shot_pending or m.clock_pending):
		m.emit("ERR_PENDING_SHOT"); m.violation("SHOT_CLOCK"); return
	if m.free_age > 420 and m.phase == MatchSim.Phase.LIVE:
		m.emit("ERR_BALL_WATCHDOG"); m.next_offense = m.offense; m.dead("WATCHDOG")

static func _sounds(m: MatchSim) -> void:
	if m.ball.hit_board: m.emit("BOARD", -1, {"v": m.ball.hit_speed})
	if m.ball.hit_rim: m.emit("RIM", -1, {"v": m.ball.hit_speed})
	if m.ball.hit_floor:
		m.emit("BOUNCE", -1, {"v": m.ball.hit_speed})
		if m.bstate == B.SHOT or m.bstate == B.REBOUND:
			if resolve_foul(m): return
			if m.shot_pending: m.violation("SHOT_CLOCK")
			else: m.bstate = B.LOOSE
			if m.bstate == B.LOOSE and not m.shot.get("rim", false): m.shot = {}
	m.ball.hit_rim = false; m.ball.hit_board = false; m.ball.hit_floor = false; m.ball.hit_speed = 0.0

static func cords(b: BallSolver) -> void: b.vel.x *= 0.5; b.vel.z *= 0.5; b.vel.y *= 0.55; b.netted = true          # the net takes hold of it

static func _basket(m: MatchSim) -> void:
	m.ball.gate.scored = false; cords(m.ball)
	var s := m.shot
	if m.contest: m.contest.basket(m, s); m.shot = {}; m.bstate = B.LOOSE; return
	if not m.cleared: m.violation("CLEAR"); return          # knocked or thrown in before the ball was taken out: no points
	if s.is_empty():                    # loose ball in: two points for the attack, whoever touched it last
		if m.last_touch >= 0: m.scored(2, m.last_touch if m.players[m.last_touch].team == m.offense else m.handler(m.offense).id, {"loose": true, "swish": false})
		return
	_count(m, s)

static func _count(m: MatchSim, s: Dictionary) -> void:
	var by: int = s.by
	m.stats[by].fgm += 1
	if s.pts == 3: m.stats[by].tpm += 1
	if s.kind == Act.DUNK: m.stats[by].dunk += 1
	if s.assist >= 0: m.stats[s.assist].ast += 1
	if s.has("foul"): m.fouls[m.players[s.foul].team] += 1; m.emit("AND_ONE", by, {"by": s.foul})
	var worth := Hype.points(m, s); Hype.basket(m, s)
	var e := {"three": s.pts == 3, "style": m.house == "flash" and Hype.stylish(m, s), "swish": not s.rim, "kind": s.kind, "and1": int(s.has("foul")), "assist": s.assist, "d": s.d, "tc": s.tc, "c": s.c, "clutch": s.get("clutch", false), "st": s.get("st", ""), "oop": s.get("oop", false), "put": s.get("put", false), "tend": s.has("tend")}; if s.has("art"): e["art"] = s.art
	m.scored(worth + (1 if s.has("foul") else 0), by, e)

## A shooting foul waits for the result: a miss gives the ball back, a make adds one point.
static func resolve_foul(m: MatchSim) -> bool:
	if m.shot.is_empty() or not m.shot.has("foul"): return false
	var by: int = m.shot.foul; var on: int = m.shot.by
	m.shot.erase("foul"); m.foul(m.players[by], m.players[on], true)
	return true

## A shot on its way down into the ring, or any part of it above the ring: nobody may touch it (docs/07 §4).
static func protected(p: Vector3, v: Vector3) -> bool:
	if p.y - Court.R > Court.HOOP_Y and v.y < 0.0:
		var t := (v.y + sqrt(v.y * v.y + 2.0 * Court.G * (p.y - Court.HOOP_Y))) / Court.G
		if Vector2(p.x + v.x * t, p.z + v.z * t).length() < Court.RIM_INNER: return true
	return p.y > Court.HOOP_Y and Vector2(p.x, p.z).length() < Court.RIM_INNER + Court.R

const REACH := 0.28          # a hand that comes from the front meets more of the ball
static func _blocks(m: MatchSim, at: Vector3, v: Vector3) -> bool:
	if m.shot.kind == Act.DUNK: return false
	var bad := protected(at, v)
	if m.shot.get("sure", false) and not bad: return false
	if not bad and (m.free_age > 16 or m.shot.has("board")): return false
	var best: PlayerSim = null; var near := 1.0             # share of the reach of the hand; the closest hand gets it
	for o in m.opp_team(m.players[m.shot.by].team):
		if not (o.act == Act.BLOCK and o.air or o.hands_up): continue
		var rr: float = (0.135 + 0.07 * (o.data.block - 40) / 50.0 if o.act == Act.BLOCK else 0.12) * m.players[m.shot.by].slip * _beaten(m, o, m.shot.get("ctk", -1)) * Arts.arm(o) * HoopEase.arm(m, o) * _net(o) * (1.0 + REACH * Guard.front(m.players[m.shot.by], o, m.shot.get("st", "")))
		var d := o.off_arm(at) / rr
		if d < near: near = d; best = o
	if best == null: return false
	if bad:
		m.emit("GOALTEND", best.id, {"on": m.shot.by}); m.shot["tend"] = true; _count(m, m.shot)
	else: _do_block(m, best, m.shot.by)
	return true

static func _do_block(m: MatchSim, o: PlayerSim, on: int, held := false) -> void:
	m.stats[o.id].blk += 1; Ult.gain(m, o, 25.0)
	m.last_touch = o.id; var at := m.ball.pos; var st := "swat"
	if held: pass          # knocked out of the hands of a man who is dunking: over the ring there is nothing to pin it to, off the glass it would drop in, and nobody catches it
	elif absf(at.z - Court.BOARD_Z) < 1.10 and at.z > Court.BOARD_Z and absf(at.x) < Court.BOARD_HW and at.y > 2.80 and (at.y > 3.24 or Court.flat(at).length() > 0.36): st = "pin"          # against the glass
	elif o.y > 0.22 and o.data.block >= 78 and o.data.strength >= 60 and m.rng.randf() < 0.40: st = "grab"          # out of the air with both hands: only by a man who is well off the floor
	var away := (Court.flat(m.ball.pos) - Court.HOOP).normalized()
	var side := Vector2(-away.y, away.x) * m.rng.randf_range(-0.9, 0.9)
	var v := (away + side).normalized() * m.rng.randf_range(2.6, 5.0)
	var tb := maxf(at.z - Court.R - Court.BOARD_Z, 0.02) / 4.6          # until it is on the glass
	m.shot = {}
	set_free(m, B.BLOCKED, Vector3(side.x * 0.3, clampf((maxf(at.y, 3.06) - at.y) / tb + 0.5 * Court.G * tb, 0.0, 3.0), -4.6) if st == "pin" else Vector3(v.x, m.rng.randf_range(0.2, 2.2), v.y))
	if o.act == Act.BLOCK: o.info["st"] = st; o.info["hit"] = o.t
	if st != "grab": m.fumble_lock[o.id] = m.tick + 16          # the hand that has just hit it cannot also catch it
	var e := {"on": on, "st": st}; if o.info.has("art"): e["art"] = o.info.art
	m.emit("BLOCK", o.id, e); Hype.add(m, o, st); Hype.stop(m, o)
	if m.shot_pending: m.violation("SHOT_CLOCK"); return
	if st == "grab" and not m.clock_pending: gain(m, o, "BLOCK")

## A defender may meet the ball while it is still in the shooter's hands.
## A blocker who was already in the air when the ball changed hands reaches for where it was. ctk: tick of the switch, -1 none.
static func _net(o: PlayerSim) -> float: return 1.35 if Ult.on(o, "net") else 1.0
static func _beaten(m: MatchSim, o: PlayerSim, ctk: int) -> float: return 0.42 if ctk >= 0 and o.act == Act.BLOCK and m.tick - o.t < ctk else 1.0
static func strip_check(m: MatchSim, p: PlayerSim) -> bool:
	for o in m.opp_team(p.team):
		if o.act != Act.BLOCK or not o.air or Ult.unstoppable(p) or p.info.has("ct") and p.t < p.info.ct + 9: continue
		var rr: float = (0.115 + 0.07 * (o.data.block - 40) / 50.0) * p.slip * _beaten(m, o, p.info.get("ctk", -1)) * Arts.arm(o) * HoopEase.arm(m, o) * _net(o) * (1.0 + REACH * Guard.front(p, o, p.info.get("st", ""))) * (0.75 if Arts.doing(p, "power") else 1.0)
		if o.off_arm(m.ball.pos) < rr:
			if p.act == Act.DUNK and m.rng.randf() < (0.40 if Arts.doing(p, "poster") else 0.30) + 0.006 * (p.data.strength + p.data.dunk - o.data.block - o.data.strength * 0.5): continue
			m.fumble_lock[p.id] = m.tick + 30; p.info["lost"] = true
			m.stats[p.id].fga += 1
			_do_block(m, o, p.id, true)
			return true
	return false

## Share of the tick at which a ball going from a to b comes within r of c and under height h.
static func _entry(a: Vector3, b: Vector3, c: Vector2, r: float, h: float) -> float:
	var p := Court.flat(a) - c; var d := Court.flat(b - a); var u := 0.0
	if p.length() > r:
		var k := p.dot(d); var dd := maxf(d.length_squared(), 1e-9)
		u = clampf((-k - sqrt(maxf(k * k - dd * (p.length_squared() - r * r), 0.0))) / dd, 0.0, 1.0)
	return maxf(u, (a.y - h) / maxf(a.y - b.y, 1e-6) if a.y > h else 0.0)

## Ticks in which the ball is still being taken round the man who guards the passer: a good passer gets it past him, a poor one throws it into his hands (CR-021).
const CLOSE := 1.4
static func slip_pass(p: PlayerSim) -> int: return roundi(lerpf(3.0, 9.0, clampf((p.data.passing - 45) / 45.0, 0.0, 1.0)))

static func _pass_flight(m: MatchSim, start: Vector3) -> void:
	var q := m.passing; var bp := m.ball.pos; var f := Court.flat(bp)
	var to := m.players[q.to]
	var got := 9.0                    # when the receiver has it; a defender who is there first, or at the same moment, gets his hand in
	if q.kind == 1 and m.free_age == q.T - Passing.HOP and q.T > 16 and to.act == Act.NONE and not to.air and to.vel.distance_to((q.aim - to.pos) * 60.0 / Passing.HOP) < 1.2: to.start(Act.CATCH, {"st": "jump", "len": 26}); to.jump(0.14)          # goes up to meet a high one, unless he still has to slow down or get there
	if q.kind == 3:
		if m.free_age == q.T and Passing.caught(m, to): got = 0.0
	elif f.distance_to(to.pos) < 0.62 and bp.y < to.reach + to.y + 0.1 and m.free_age > 3: got = _entry(start, bp, to.pos, 0.62, to.reach + to.y + 0.1)
	var team := m.players[q.by].team; var slip: int = slip_pass(m.players[q.by]) + Passing.FEEL[q.get("st", "chest")][1] + (3 if q.kind == 3 else 0); var best: PlayerSim = null; var br := 0.0; var bu := got; var read := false
	for o in m.opp_team(team):
		if q.get("sure", false): break
		var net := Ult.on(o, "net")          # a pass that comes near her is hers
		if m.free_age <= slip and not net and o.act != Act.STEAL and o.pos.distance_to(m.players[q.by].pos) < CLOSE: continue
		if m.fumble_lock.get(o.id, 0) > m.tick or o.air and o.act != Act.BLOCK or o.act in [Act.STUMBLE, Act.FALL]: continue
		var alert: bool = o.intent.alert or o.act == Act.STEAL or m.free_age > (24 if q.get("st", "") == "nolook" else 17)
		var rr: float = (0.50 + 0.22 * (o.data.steal - 40) / 50.0) if alert else 0.36
		if q.get("art", "") == "needle": rr *= 0.55
		if net: rr = maxf(rr, 0.60) + 0.45
		var far := rr; if o.stance and Arts.ready(m, o, "lane"): rr += 0.24
		if f.distance_to(o.pos) > rr or bp.y > o.reach + o.y: continue
		var u := _entry(start, bp, o.pos, rr, o.reach + o.y)
		if u < bu or best == null and u <= bu + 6e-5:          # the same microsecond is the same moment
			best = o; br = rr if not net else 9.0; bu = u; read = rr > far and f.distance_to(o.pos) > far
	if best == null and got <= 1.0:
		var assist: int = q.by
		give(m, to)
		if q.kind == 3: m.hold_blend = 6; m.dribble_used = true; m.passing = {"last": assist, "to_": to.id, "at": m.tick}; m.emit("CATCH", to.id, {"from": assist, "feed": 1.0, "st": "oop"}); return
		var tk := Passing.take(to, bp)
		if to.act == Act.NONE: to.start(Act.CATCH)          # a player still landing keeps the data of that action
		if to.act == Act.CATCH: to.info["st"] = tk; to.info["s"] = 1.0 if (f - to.pos).dot(to.right()) >= 0.0 else -1.0
		to.info["assist"] = assist; to.feed = clampf((m.players[assist].data.passing - 70) / 25.0, 0.0, 1.0); to.feed_to = m.tick + FEED_T; if q.get("art", "") == "kick": to.feed = 1.5; to.feed_to += 40          # steadier than the best ordinary pass makes him
		if q.get("sure", false): to.mark = 180; m.emit("MARKED", to.id, {"by": assist})
		m.passing = {"last": assist, "to_": to.id, "at": m.tick}
		m.emit("CATCH", to.id, {"from": assist, "feed": to.feed, "st": tk})
		if q.get("st", "") in ["behind", "nolook"]: Hype.trick(m, m.players[assist], "pass")
		return
	if best != null:
		if read: Arts.use(m, best, "lane", q.by)
		if f.distance_to(best.pos) < br * 0.62 or best.act == Act.STEAL or read or Ult.on(best, "net"):
			m.stats[best.id].stl += 1; m.stats[q.by].tov += 1; Ult.gain(m, best, 22.0); Hype.lost(m, m.players[q.by].team); Hype.add(m, best, "steal"); Hype.stop(m, best)
			gain(m, best, "INTERCEPT"); return
		m.last_touch = best.id
		var v := m.ball.vel * 0.25 + Vector3(m.rng.randf_range(-2, 2), 1.5, m.rng.randf_range(-2, 2))
		m.passing = {}; set_free(m, B.LOOSE, v); m.emit("DEFLECT", best.id); return
	if m.ball.hit_floor and q.kind != 2 or m.free_age > q.T + (3 if q.kind == 3 else 25):
		if q.kind == 3: to.info["lost"] = true          # it went past his hands
		m.bstate = B.LOOSE; m.passing = {}

static func can_reach(m: MatchSim, p: PlayerSim) -> bool:
	if m.fumble_lock.get(p.id, 0) > m.tick or p.act in [Act.STUMBLE, Act.FALL, Act.CELEBRATE] or m.free and p.id != m.human_id and not m.fetch: return false
	var bp := m.ball.pos
	var far := Court.flat(bp).distance_to(p.pos + p.fwd() * 0.15)
	if bp.y <= p.y + p.shoulder(): return far < (0.62 if bp.y > 1.0 else 0.72)
	# above the shoulder an arm is as long as it is: the higher the ball, the nearer it must be. More than that drew men who were lifted to the ball (CR-025)
	var up := bp.y - p.y - p.shoulder(); var arm := p.grab - p.shoulder() + 0.02
	return up < arm and far < minf(sqrt(arm * arm - up * up) + 0.10, 0.62)

static func _claims(m: MatchSim) -> void:
	if m.contest: return          # balls come from the racks
	if m.bstate == B.PASS: return
	if m.bstate == B.SHOT and (m.ball.vel.y > 0.0 or m.ball.pos.y > 2.9): return       # untouchable on its way (no goaltending)
	if m.bstate == B.REBOUND and Court.flat(m.ball.pos).length() < 0.42 and m.ball.pos.y > 2.95: return
	if m.free_age < 6: return
	var best: PlayerSim = null; var bs := 1e9
	for p in m.players:
		if not can_reach(m, p): continue
		var s: float = Court.flat(m.ball.pos).distance_to(p.pos) - 0.12 * (p.y + p.reach - 2.5) - 0.0035 * (p.data.rebound if m.ball.pos.y > 1.6 else p.data.steal) + m.rng.randf() * 0.12 - (0.24 if Arts.doing(p, "box") else 0.0) - (0.45 if Ult.on(p, "gate") else 0.0) - HoopEase.hands(m, p)
		if s < bs: bs = s; best = p
	if best == null: return
	if resolve_foul(m): return
	if m.shot_pending: m.violation("SHOT_CLOCK"); return
	if m.clock_pending: m._end_period(); return
	var reb: bool = m.bstate == B.REBOUND or m.shot.get("rim", false) or m.bstate == B.SHOT
	var again: bool = reb and best.team == m.offense and m.cleared and best.act == Act.REBOUND and best.air and (best.intent.shoot or best.info.has("again")) and m.ball.pos.y > 2.30 and best.pos.length() < 1.6          # his own side's miss, high over the ring, and he keeps the button down
	if reb: m.stats[best.id].reb += 1; Ult.gain(m, best, 10.0)
	gain(m, best, "REBOUND" if reb else "LOOSE")
	if again and m.owner == best.id and m.phase == MatchSim.Phase.LIVE: Moves.put_back(m, best)

static func _bounds(m: MatchSim) -> void:
	if m.practice or m.phase != MatchSim.Phase.LIVE or m.bstate == B.SCORING: return
	if m.ball.pos.y < 0.4 and not Court.in_bounds(Court.flat(m.ball.pos), -0.1): _out(m, m.last_touch)

static func _out(m: MatchSim, last: int) -> void:
	var team: int = m.players[last].team if last >= 0 else m.offense
	if m.players.size() == m.n: team = 1 - m.offense
	m.emit("OUT", last)
	if resolve_foul(m): return
	if m.shot_pending: m.violation("SHOT_CLOCK"); return
	if last >= 0 and team == m.offense and not m.from_shot: m.stats[last].tov += 1          # a miss nobody touched is a miss
	m.next_offense = 1 - team
	m.bstate = B.OUT; m.dead("OUT"); m.bstate = B.OUT

## A ball nobody plays for comes off the men it falls on (CR-046): after a basket or a whistle, and on a free court. In live play whoever it reaches takes it, so nothing changes there.
## Soft: a man sends back a third of the blow, and a ball that lies against him is eased off, never thrown. His shape is the one that is drawn, measured: a trunk that leans with what he does. His legs are where the animation puts them: BallPath shows the ball going round those.
const TRUNK_R := 0.125; const E_BODY := 0.32; const EASE := 0.008
static func shape(p: PlayerSim) -> Array:          # hips, top of the head
	var h: float = p.data.height; var at := Court.up(p.pos, p.y); var f := Court.up(p.fwd()); var go := smoothstep(0.6, 3.5, p.vel.length())
	if p.act == Act.FALL: return [at + Vector3.UP * 0.16, at + Vector3.UP * 0.22 - f * 0.4 * h]
	var hip := 0.46 if p.act == Act.LAND else 0.54 if p.air else 0.42 if p.stance else lerpf(0.50, 0.45, go); var top := 0.80 if p.act == Act.LAND else 0.90 if p.air else 0.75 if p.stance else lerpf(0.85, 0.77, go); var out := 0.03 if p.act == Act.DUNK else 0.14 if p.air else 0.19 if p.act == Act.LAND else lerpf(0.18, 0.34, go)
	if not p.air: var k := smoothstep(42.0, 14.0, p.ground); hip = lerpf(hip, 0.39, k); top = lerpf(top, 0.70, k); out = lerpf(out, 0.30, k)          # his legs still take up the landing
	return [at + Vector3.UP * hip * h, at + Vector3.UP * (top * h - 0.05) + f * out * h / 1.85]
static func bodies(m: MatchSim) -> void:
	var b := m.ball
	for p in m.players:
		if Court.flat(b.pos).distance_squared_to(p.pos) > 0.8 or b.pos.y > p.y + p.data.height + 0.2: continue
		var hs: float = p.data.height / 1.85; var sh := shape(p); var own := Vector3(p.vel.x, p.vy if p.air else 0.0, p.vel.y)
		var on := Geometry3D.get_closest_point_to_segment(b.pos, sh[0], sh[1]); var gap := b.pos - on; var l := gap.length(); var over := TRUNK_R * hs + Court.R - l
		if over <= 0.0: continue
		var n := gap / l if l > 1e-3 else Court.up(p.fwd()); var vn := (b.vel - own).dot(n)
		if vn < 0.0:
			b.vel -= own; b._rub(n, -vn * (1.0 + (E_BODY if vn < -0.4 else 0.0)), 0.35); b.vel += own
			if vn < -0.8: m.emit("BODY", p.id, {"v": -vn})
		b.pos += n * minf(over, EASE); b.pos.y = maxf(b.pos.y, Court.R)

static func fence(m: MatchSim) -> void:                       # chain link fence around the court
	var b := m.ball
	if absf(b.pos.x) > 8.9 and b.pos.x * b.vel.x > 0: b.vel.x *= -0.45; b.pos.x = signf(b.pos.x) * 8.9; m.emit("FENCE")
	if b.pos.z < -2.9 and b.vel.z < 0: b.vel.z *= -0.45; b.pos.z = -2.9; m.emit("FENCE")
	if b.pos.z > 11.2 and b.vel.z > 0: b.vel.z *= -0.45; b.pos.z = 11.2; m.emit("FENCE")
