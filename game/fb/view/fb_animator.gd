class_name FbAnimator
extends Animator
## A footballer drawn from the state of the simulation (ADR-017). Walking, running, going sideways, leaning and stopping are those of the shared Animator, which is shown a puppet: a player without a ball, at the same place and speed.
## On top of it come the legs that meet the ball. A runner touches it inside his stride (FbGait); every other action is a plan for both feet and the body (FbPlan) made when the action begins.
var pup := PlayerSim.new()
static var ms: MatchSim                      # a match without a ball in anybody's hands
var plan := FbPlan.new()
var fg := FbGait.new()
var fj := FbJoints.new()
var now := 0.0                               # the moment shown, s on the clock of the match
var ball := Vector3.ZERO                     # shown
var ball_v := Vector3.ZERO                   # its speed in the simulation
var touches: Array[Dictionary] = []          # the touches known: k, t (s), at, dir
var act_l := -1                              # the action the plan was made for
var act_t0 := -1.0
var foot_v := [Vector3.ZERO, Vector3.ZERO]   # speed of the drawn ankles, over the floor
var foot_was := [Vector3.INF, Vector3.INF]
var foot_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var toe_w := [0.0, 0.0]                      # 1: the toes are held in line with the foot
var pw := 0.0                                # how far the body is that of the plan
var bv: Array = []                           # its numbers now
var c_at := Vector3.ZERO                     # middle of the ball at the contact, as far as it is known
var c_off := Vector3.ZERO                    # from there to the ankle
var c_d := Vector3.BACK                      # the way it is played
var spec := {}
var shift := Vector3.ZERO                    # hips over the standing foot

func _init(m: CharModel) -> void:
	super(m); shoes_late = true; still_feet = false; gait = fg; joints = fj; fg.model = m; steps = FbStepper.new(); slide = FbSlide.new()
	if ms == null: ms = MatchSim.new(); ms.owner = -1; ms.phase = MatchSim.Phase.LIVE; ms.bstate = MatchSim.B.PASS
func leg_len() -> float: return rest[14].length() + rest[15].length()
func fw3(f: float) -> Vector3: return Vector3(sin(f), 0, cos(f))

## The only call from the view. bp: the ball as it is drawn.
func show(sim: FbSim, p: FbPlayer, pos: Vector3, look_: float, bp: Vector3, alpha: float, dt: float) -> void:
	if pup.data.is_empty(): pup.setup(p.id, p.team, p.data)
	var put_ := place_l == Vector3.INF or place_l.distance_to(pos) > 1.0; if put_ and place_l != Vector3.INF: _fresh()
	root_was = place_l if place_l != Vector3.INF else pos; place_l = pos; var face := look_ + _hips(p, look_, dt); model.rotation.y = face
	pup.pos = p.pos; pup.y = p.y; pup.vy = p.vy; pup.air = p.air; pup.vel = p.vel; pup.face = face; pup.stance = p.stance; pup.act = PlayerSim.Act.NONE; pup.info = {}
	ms.tick = sim.tick; ms.offense = p.team; pup.calling = 0; pup.refuses = p.refuses; asker = sim.players[p.refuse_to].pos if p.refuses > 0 else Vector2.INF; _calls(sim, p, face, dt); var al_ := _shared(p, alpha); now = (sim.tick - 1 + alpha) * FbPitch.TICK; ball = bp; ball_v = sim.ball.vel
	for k in 2: var f := 15 if k == 0 else 18; if foot_was[k] != Vector3.INF and dt > 0.0: foot_v[k] = (gp[f] - (foot_was[k] as Vector3)) / dt
	for k in 2: foot_was[k] = gp[15 if k == 0 else 18] if gp[15] != Vector3.ZERO else Vector3.INF; foot_q[k] = g[15 if k == 0 else 18]
	_learn(sim, p, pos, face); _cheer(sim, p, pos, face, dt); _mood(sim, p, pos, face, dt)
	if put_: for i in 6: update(ms, pup, pos, face, _gaze(p, pos, face), al_, 1.0 / 60.0)          # just put there: his legs find their place before anybody sees him, or a knee points backwards in the first picture
	update(ms, pup, pos, face, _gaze(p, pos, face), al_, dt)

## calm: he may be drawn late. turn_: and this is a picture in which he may be left out (CR-078, Animator.late).
func picture(sim: FbSim, p: FbPlayer, pos: Vector3, look_: float, bp: Vector3, alpha: float, dt: float, calm: bool, turn_: bool) -> void:
	late(pos, p.air, dt, calm, turn_, func(d: float) -> void: show(sim, p, pos, look_, bp, alpha, d))

## Nobody runs sideways at speed. The simulation keeps his face on the ball; drawn, his hips turn into the run and he looks over his shoulder. In a kick they are where the simulation has him, unless the ball goes far to the side. Slow steps to the side and backwards stay what they are.
var hips_ := 0.0                             # turn of the drawn body against the simulated one, rad
func _hips(p: FbPlayer, look_: float, dt: float) -> float:
	var v := p.vel.length(); var to := 0.0; var most := 9.0
	if show_to != INF: to = wrapf(show_to - look_, -PI, PI); to = to if absf(to) < 2.5 or hips_ == 0.0 else absf(to) * signf(hips_); most = 5.5
	elif v > 1.6 and not heavy and p.act in [FbPlayer.Act.NONE, FbPlayer.Act.CELEBRATE, FbPlayer.Act.STUMBLE] and not p.air and not plan.on:
		var a := wrapf(atan2(p.vel.x, p.vel.y) - look_, -PI, PI); if absf(a) > 2.5 and hips_ != 0.0: a = absf(a) * signf(hips_)          # nearly straight back: he does not change the shoulder he looks over
		var free := lerpf(PI, 0.42, smoothstep(1.6, 2.5, v)); if absf(a) > 2.0 and v < 3.2 and absf(hips_) < 0.4: free = PI          # a few steps backwards
		to = a - clampf(a, -free, free)
	elif plan.on and p.act in AIMS and act_l == p.act and spec.has("v"):          # a ball that goes far to the side is not played with the leg alone: the hips turn into it, or his legs would cross
		var b := wrapf(atan2(c_d.x, c_d.z) - look_, -PI, PI); to = clampf(b - clampf(b, -0.60, 0.60), -0.75, 0.75)
	hips_ = move_toward(hips_, to, dt * clampf(absf(to - hips_) * 14.0, 0.6, most)); return hips_
## The simulation has put him somewhere else (a kick-off): he stands there, nothing is carried over from where he was.
var place_l := Vector3.INF
var root_was := Vector3.ZERO                 # his place one picture ago
func _fresh() -> void:
	place_l = Vector3.INF; hips_was = Vector3.INF; toes_was = [INF, INF]; toes_up = [0.0, 0.0]; toes_off = [0.0, 0.0]; arm_was = []; hips_ = 0.0; steps = FbStepper.new(); slide = FbSlide.new(); foot = Footwork.new(); fg = FbGait.new(); fg.model = model; gait = fg; fj = FbJoints.new(); joints = fj; plan.clear(); touches.clear(); act_l = -1; act_t0 = -1.0; spec = {}
	foot_last = [Vector3.INF, Vector3.INF]; foot_pin = [Vector3.INF, Vector3.INF]; foot_off = [Vector3.ZERO, Vector3.ZERO]; foot_was = [Vector3.INF, Vector3.INF]; foot_v = [Vector3.ZERO, Vector3.ZERO]; foot_cool = [0.0, 0.0]; toe_w = [0.0, 0.0]; knee = [Vector3.ZERO, Vector3.ZERO]
	mw = 0.0; mb = []; out_s = -1.0; bites = false; heavy = false; fooled_l = 0; cw = 0.0; cb = []; stood = 0.0; stood_l = [false, false]; feel = ""; kept_off = [false, false]          # neither what he felt nor his cheer: a goal that does not count puts everybody back at once, also who sat out
	key = ""; decay = 0.0; was_move = false; ride = -1.0; air_gap = 0.0; floor_s = 0.0; under = Vector3.ZERO; stretch = Vector3.ZERO; shift = Vector3.ZERO; met = Vector3.ZERO; pw = 0.0; pw0 = 0.0; bv = []; plan_of = -1.0; acc = Vector2.ZERO; acc_t = -1; tip = Vector2.ZERO; tip_v = Vector2.ZERO; vel_s = Vector2.ZERO; face_l = INF; sink = 0.0; sink_v = 0.0; gp[15] = Vector3.ZERO; gp[18] = Vector3.ZERO; hip_seen = model.hip * 0.97

## What the shared Animator can show without a ball is left to it: stumbling, falling and getting up, celebrating. Its fall is one act of 64 ticks, here it is two.
var down := FbPlayer.Act.NONE                 # how he came to lie on the floor
func _shared(p: FbPlayer, alpha: float) -> float:
	var x := -1.0; var A := FbPlayer.Act
	if p.act in [A.FALL, A.SLIDE, A.BICYCLE]: down = p.act
	match p.act:
		A.FALL: pup.act = PlayerSim.Act.FALL; x = minf((p.t + alpha) * 30.0 / maxf(p.act_len, 1.0), 30.0)
		A.GETUP: if down == A.FALL: pup.act = PlayerSim.Act.FALL; x = 30.0 + (p.t + alpha) * 34.0 / maxf(p.act_len, 1.0)
		A.STUMBLE: pup.act = PlayerSim.Act.STUMBLE; x = p.t + alpha
		A.CELEBRATE: if p.vel.length() < 1.2 and not FbCheer.STAND.has(_whose(p)): pup.act = PlayerSim.Act.CELEBRATE; x = p.t + alpha
	if x < 0.0: pup.t = 0; return alpha
	pup.t = int(x); return x - pup.t

## Where he looks: at the ball, but a man who runs with it looks up between two touches.
var asker := Vector2.INF                     # who has called and gets a no (CR-153)
func _gaze(p: FbPlayer, pos: Vector3, face: float) -> Vector3:
	if asker != Vector2.INF and p.act == FbPlayer.Act.NONE: return Vector3(asker.x, 1.6, asker.y)
	if p.act == FbPlayer.Act.CELEBRATE:          # to the people behind the boards; in a bow to the floor
		var bow: float = smoothstep(0.30, 0.50, now - plan.T) * smoothstep(1.10, 0.90, now - plan.T) if plan.on and spec.has("bow") else 0.0; return pos + fw3(face) * lerpf(6.0, 0.9, bow) + Vector3.UP * lerpf(1.9, 0.0, bow)
	if out_s > 0.95 and p.out > 26 and p.vel.length() > 0.6: return pos + fw3(face) * 2.4 + Vector3.UP * 0.2          # sent off for a while: he looks at the floor in front of him
	var d := Vector2(ball.x - pos.x, ball.z - pos.z).length()
	if touches.size() and d < 1.6: var near := smoothstep(0.30, 0.10, absf((touches[0].t as float) - now)); return ball.lerp(pos + fw3(face) * 5.0 + Vector3.UP * 0.9, 0.65 * (1.0 - near))
	return ball + Vector3.UP * 0.2

## What the simulation says about the next contacts.
func _learn(sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	var nt := p.next_touch
	if not nt.is_empty():
		var t: float = nt.tick * FbPitch.TICK; var k := 1 if nt.foot > 0 else 0; var dir: Vector2 = nt.get("dir", p.vel if p.vel.length() > 0.5 else p.fwd()); var e := {"k": k, "t": t, "at": nt.at, "dir": Vector3(dir.x, 0, dir.y).normalized()}
		if touches.is_empty() or t > (touches[-1].t as float) + 0.02: touches.append(e)
		else:
			var o: Dictionary = touches[-1]; if o.has("off") and (o.dir as Vector3).dot(e.dir) > 0.96: e.merge({"off": o.off, "q": o.q, "kind": o.kind})
			touches[-1] = e
	while touches.size() and (now > (touches[0].t as float) + 0.025 or nt.is_empty() and touches[0].t > now): touches.pop_front()
	if p.act != FbPlayer.Act.NONE and (p.act != act_l or (sim.tick - p.t) * FbPitch.TICK > act_t0 + 0.02): act_l = p.act; act_t0 = (sim.tick - p.t) * FbPitch.TICK; due = act_t0 + float(p.info.get("hit", 0)) * FbPitch.TICK - (EARLY.get(p.act, 9.0) as float); trick_n = -1
	elif p.act == FbPlayer.Act.NONE: act_l = -1; due = INF; trick_n = trick_n if plan.on else -1
	if p.act == FbPlayer.Act.SKILL: due = INF; _trick(sim, p, pos, face)
	if now >= due: due = INF; for_touch = false; _start(sim, p, pos, face)
	_there(p, pos)
	if plan.on and now > plan.T and p.info.get("dir") is Vector3 and act_l == p.act: var d2 := Vector3(p.info.dir.x, 0, p.info.dir.z); if d2.length() > 0.5: c_d = d2.normalized()          # where it really went
	if plan.on and p.act != FbPlayer.Act.NONE and p.info.get("at") is Vector3 and now < plan.T - 0.01 and act_l == p.act and p.info.has("hit"):          # somebody has touched the ball on its way
		var by: Vector3 = _at(p) - c_at; if by.length() > 0.004: by = by.limit_length(0.5); plan.move(by, now, spec.get("on", "") != "root" and not spec.has("end")); c_at += by
	if plan.on and plan.meets == "" and not plan.floor_ and now < plan.T - 0.02:
		var o2 := _reach(plan.T, plan.kick, c_at, pos, Vector3(p.vel.x, 0, p.vel.y)); if o2.distance_to(c_off) > 0.004: plan.reach_to(o2 - c_off, now); c_off = o2
	if plan.on and p.act in AIMS and act_l == p.act and spec.has("v"):
		if now < plan.T - 0.075:          # he changes his mind while he swings: a new plan from where his feet are
			if _way(sim, p, pos, face).angle_to(c_d) > 0.20: _start(sim, p, pos, face)
		elif now > plan.T and not aimed and p.info.get("dir") is Vector3 and Vector2(p.info.dir.x, p.info.dir.z).length() > 0.5: aimed = true; plan.turn_after(clampf(wrapf(atan2(p.info.dir.x, p.info.dir.z) - atan2(c_d.x, c_d.z), -PI, PI), -0.9, 0.9))          # the leg goes on after the ball
	if plan.on and now >= plan.end: plan.on = false
	if plan.on and now < plan.T - 0.012 and not plan.floor_ and _called_off(p): plan.on = false          # the ball has been taken: he pulls out of it and runs
	if plan.on and now > plan.T + 0.05 and p.act != FbPlayer.Act.FALL and _left_behind(pos): plan.on = false          # he slides on and the foot he stands on stays: time for a step
	if plan.on and plan.end > plan.T and now > plan.T + 0.09 and not plan.floor_ and p.act == FbPlayer.Act.NONE and touches.size() and (touches[0].t as float) - now < 0.32: plan.on = false          # the next touch is due: he runs on
	if not plan.on and p.act == FbPlayer.Act.NONE and touches.size() and (not gait.on or fg.hit.is_empty() and (touches[0].t as float) - now > 0.15 and p.vel.dot(p.fwd()) < 0.5 * p.vel.length()):          # also who is about to drop out of his run, as long as the run has not begun the touch. Too slow or too much across for a runner's touch: he stands on one foot and plays it with the other
		var e := touches[0]; var left: float = (e.t as float) - now; var sp := p.vel.length()
		if left > 0.03 and left < 0.22 and Vector2(e.at.x - pos.x - p.vel.x * left, e.at.z - pos.z - p.vel.y * left).length() < 0.85 and (sp < 1.35 or Vector2(p.vel.x, p.vel.y).dot(Vector2(sin(face), cos(face))) < 0.72 * sp): for_touch = true; face_then = _face_in(p, face, left); _stand_touch(e, p, pos)

## A touch out of the stand. Where the ball has to come back past him there is no time to get a foot behind it: the sole goes on it and draws it back.
const BACKWARDS := 1.9                       # rad from the way he faces
func _stand_touch(e: Dictionary, p: FbPlayer, pos: Vector3) -> void:
	var away := absf(wrapf(atan2(e.dir.x, e.dir.z) - face_then, -PI, PI)); var hard := clampf(p.vel.length() / 2.0, 0.0, 1.0)
	if away > BACKWARDS: _kick_at(FbTricks.SPEC.pull, e.t, e.k, e.at, e.dir, hard, pos, face_then)
	else: _kick_at(FbMoves.KICK.tap, e.t, e.k, e.at, e.dir, hard, pos, face_then, _part(e, face_then))
## The way he will face in s seconds: the turn of the simulation (FbPlayer.move), run ahead. Who still turns plays the ball from there, not from where he looks now.
func _face_in(p: FbPlayer, face: float, s: float) -> float:
	var f := face; var w := p.wv; var turn := lerpf(9.0, 14.0, p.r.agility)
	for i in roundi(s / FbPitch.TICK):
		var da := wrapf(p.look - f, -PI, PI); w = move_toward(w, signf(da) * minf(turn, absf(da) * 16.0), FbPlayer.SPIN_UP * FbPitch.TICK); f += w * FbPitch.TICK
	return wrapf(f, -PI, PI)

## The contact a plan was made for will not happen: his action is over before it, or the simulation has given up the place for it.
func _left_behind(pos: Vector3) -> bool:
	var out_ := Vector3(cos(face_now), 0, -sin(face_now))          # to his left
	for k in 2:
		if not plan.stands(k): continue
		var d: Vector3 = plan.at[k] - pos; if Vector2(d.x, d.z).length() > 0.80 * leg_len() or d.dot(out_) * (1.0 if k == 0 else -1.0) < -0.30: return true          # too far, or on the wrong side of him
	return false
var for_touch := false                       # the plan plays a touch of the dribble, not an action
func _called_off(p: FbPlayer) -> bool:
	if spec.has("rests"): return p.act != FbPlayer.Act.NONE or not touches.is_empty()
	if for_touch: return touches.is_empty() or absf((touches[0].t as float) - plan.T) > 0.05
	if p.act == act_l and plan.T - now < 0.10: return false          # too late: the leg swings through, whether the ball is there or not
	if p.act == FbPlayer.Act.SKILL and p.act == act_l: return trick_n < 0 or trick_n >= p.info.touches.size() or "spot" in p and (p.get("spot") as Dictionary).is_empty()
	return p.act != act_l or "spot" in p and p.act in EARLY and (p.get("spot") as Dictionary).is_empty()
## A kick is often settled half a second ahead. He runs on until his standing foot has to go down beside the ball: s before the contact at which the plan takes over.
const EARLY := {FbPlayer.Act.PASS: 0.27, FbPlayer.Act.SHOT: 0.31, FbPlayer.Act.CHIP: 0.28, FbPlayer.Act.VOLLEY: 0.33, FbPlayer.Act.BACKHEEL: 0.25, FbPlayer.Act.TRAP: 0.26, FbPlayer.Act.HEADER: 0.62, FbPlayer.Act.BICYCLE: 0.46}
const AIMS := [FbPlayer.Act.PASS, FbPlayer.Act.SHOT, FbPlayer.Act.CHIP, FbPlayer.Act.VOLLEY]
var aimed := false                           # the follow-through knows where the ball went
var due := INF
var stand_at := Vector3.INF                  # where he will be at the contact, as the simulation has planned it
func _there(p: FbPlayer, pos: Vector3) -> void:
	stand_at = Vector3.INF; var sp: Dictionary = p.get("spot") if "spot" in p else {}
	if p.act == FbPlayer.Act.SKILL and act_l == p.act:
		var l: Array = p.info.get("plan", []); if trick_n >= 0 and trick_n < l.size() and act_t0 + float(l[trick_n].t) * FbPitch.TICK > now: stand_at = Vector3(l[trick_n].p.x, pos.y, l[trick_n].p.y)
		return
	if sp.is_empty() or p.act == FbPlayer.Act.NONE or not p.info.has("hit"): return
	var left := act_t0 + float(p.info.hit) * FbPitch.TICK - now; if left > 0.0 and absf(float(sp.tick) * FbPitch.TICK - left - now) < 0.03: stand_at = Vector3(sp.p.x, pos.y, sp.p.y)
## The middle of his body at the time t.
func _root_at(t: float, pos: Vector3, v: Vector3) -> Vector3: return stand_at if stand_at != Vector3.INF else FbPlan._root(pos, v, t - now)
## No foot goes further from the hip than the leg is long, whatever is asked of it. Looked at again in every frame until the contact, since the body may come nearer than it seemed.
var c_full := Vector3.ZERO                   # the ankle for a clean contact
func _reach(t: float, k: int, at: Vector3, pos: Vector3, v: Vector3) -> Vector3:
	var f3 := fw3(face_then if face_then != INF else face_now); var hip_ := _root_at(t, pos, v) + Vector3(-f3.z, 0, f3.x) * (0.09 if k == 1 else -0.09); var far := Vector3(at.x + c_full.x - hip_.x, 0, at.z + c_full.z - hip_.z); var most := 0.98 * leg_len()
	return c_full - far.normalized() * (far.length() - most) if far.length() > most else c_full

# ---------------------------------------------------------------- skill moves
## A skill move is a row of touches that the simulation has worked out at its start: every one gets a plan of its own, and the pose of one goes over into the next.
var trick_n := -1                            # the touch that the plan is for
var face_then := INF                         # the way he faces at that touch, when he turns on the way to it
var via: Array = [[], []]                    # places round the ball that a foot goes through before it (feints)
func _at(p: FbPlayer) -> Vector3: return p.info.touches[trick_n][2] if p.act == FbPlayer.Act.SKILL and trick_n >= 0 and trick_n < p.info.touches.size() else p.info.at
func _trick(sim: FbSim, p: FbPlayer, pos: Vector3, _face: float) -> void:
	var q := p.info; var l: Array = q.get("touches", []); var M := FbTricks.of(int(q.get("skill", 0))); if l.is_empty() or M.is_empty(): return
	var n := 0; while n < l.size() and now > act_t0 + float(l[n][0]) * FbPitch.TICK + 0.030: n += 1
	if n < l.size(): touches.clear()          # the touches of his dribble come after it
	if n >= l.size() or n == trick_n: return
	var t := act_t0 + float(l[n][0]) * FbPitch.TICK; if n == 0 and t - now > (M.early as float): return
	trick_n = n; for_touch = false; _there(p, pos); var u: Vector2 = q.get("u", p.fwd()); var s: float = q.get("side", 1); var spots: Array = q.get("plan", []); var stands_: Vector2 = spots[n].u if n < spots.size() else p.fwd()
	face_then = atan2(stands_.x, stands_.y); var at: Vector3 = l[n][2]; var k := 1 if int(l[n][1]) > 0 else 0; var out: Vector2 = q.get("exit", u); var d := Vector3(out.x, 0, out.y); var ball_goes := 0.0
	if n + 1 < l.size(): d = (l[n + 1][2] as Vector3) - at; d.y = 0.0; ball_goes = d.length() / maxf(float(l[n + 1][0] - l[n][0]) * FbPitch.TICK, 0.05)
	via = [[], []]; var sp: Dictionary = FbTricks.SPEC[M.touch[mini(n, M.touch.size() - 1)]]; var along := Vector3.ZERO
	if n + 1 < spots.size() and not sp.has("roll"):          # what the foot does to the ball is what is left when the way that he runs himself is taken off
		var own: Vector2 = spots[n + 1].p - spots[n].p; var push_ := d - Vector3(own.x, 0, own.y); if push_.length() > 0.05: d = push_; along = Vector3(own.x, 0, own.y) / maxf(float(l[n + 1][0] - l[n][0]) * FbPitch.TICK, 0.05)
	d = d.normalized() if d.length() > 0.03 else Vector3(stands_.x, 0, stands_.y); along -= d * along.dot(d)
	if n == 0:
		var r3 := Vector3(-u.y, 0, u.x) * s; var u3 := Vector3(u.x, 0, u.y); var hs := model.height / 1.85; var v := Vector3(p.vel.x, 0, p.vel.y)
		for w: String in M.get("round", {}):
			var f := k if w == "k" else 1 - k; var in_ := -r3 if f == k else r3
			for c: Array in FbTricks.CIRCLE:
				var tc: float = t + (c[0] as float) + float(M.round[w]); if tc < now + 0.035: continue
				var b: Vector3 = sim.call("ball_at", sim.tick + roundi((tc - now) / FbPitch.TICK)) if sim.has_method("ball_at") else ball + ball_v * (tc - now)
				var a := Vector3(b.x, pos.y, b.z) + (in_ * (c[1] as float) + u3 * (c[2] as float) + Vector3.UP * (c[3] as float)) * hs; var hip_ := pos.lerp(stand_at, (tc - now) / maxf(t - now, 0.05)) if stand_at != Vector3.INF else FbPlan._root(pos, v, tc - now)
				var far := Vector3(a.x - hip_.x, 0, a.z - hip_.z); var most := sqrt(maxf(pow(leg_len() * 0.97, 2) - pow(model.hip * 0.90 - (a.y - pos.y), 2), 0.05)); if far.length() > most: far = far.normalized() * most; a.x = hip_.x + far.x; a.z = hip_.z + far.z
				(via[f] as Array).append(FbPlan.key(tc, a, FbMoves.turn(u3, 1.0 if f == 1 else -1.0, [c[4], c[5], 0.0]), true))
			_smooth(via[f])
	var part := ""; if sp.has("auto"): part = _part({"dir": d, "k": k}, face_then); part = "inside" if part == "tap" else part
	_kick_at(sp, t, k, at, d, clampf(p.vel.length() / 5.0, 0.0, 1.0), pos, face_then, part, ball_goes, along); via = [[], []]
## Speeds for places that have none, so that the foot goes through them in a round line.
static func _smooth(l: Array) -> void:
	for i in l.size():
		var a: FbPlan.Place = l[maxi(i - 1, 0)]; var b: FbPlan.Place = l[mini(i + 1, l.size() - 1)]; (l[i] as FbPlan.Place).v = (b.p - a.p) / maxf(b.t - a.t, 0.02) if b.t > a.t else Vector3.ZERO

func _start(sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	face_then = INF; _there(p, pos)
	var q := p.info; var A := FbPlayer.Act; var at: Vector3 = q.get("at", ball); var curl: float = q.get("curl", 0.0) * float(q.get("foot", 1))
	match p.act:
		A.PASS: _kick("pass", sim, p, pos, face)
		A.SHOT: _kick("shot" if absf(curl) < 0.1 else "curl" if curl < 0.0 else "outside", sim, p, pos, face)          # the ball bends away from the foot that comes round it with its inner side
		A.CHIP: _kick("chip", sim, p, pos, face)
		A.VOLLEY: _kick("volley", sim, p, pos, face)
		A.BACKHEEL: _kick("heel", sim, p, pos, face)
		A.TACKLE: _kick("tackle", sim, p, pos, face)
		A.TRAP:
			var kind := str(q.get("kind", "foot"))
			if kind in ["thigh", "chest"]: _free(kind, sim, p, pos, face)
			else: var v := Vector2(ball_v.x, ball_v.z) - p.vel; _kick("sole" if at.y < 0.16 and v.length() < 4.5 and v.dot(p.fwd()) < 0.0 and absf(v.angle_to(-p.fwd())) < 0.5 else "trap", sim, p, pos, face)
		A.HEADER: _free("header" if float(q.get("jump", maxf(at.y - model.height * 0.95, 0.0))) > 0.04 else "nod", sim, p, pos, face)
		A.BICYCLE: _free("bicycle", sim, p, pos, face)
		A.SLIDE: _free("slide", sim, p, pos, face)
		A.BLOCK: _free("block", sim, p, pos, face)
		A.GETUP:
			if down == A.SLIDE: _free("rise", sim, p, pos, face)
			elif down == A.BICYCLE: _free("wake", sim, p, pos, face)
			else: plan.on = false
		A.CELEBRATE: pass          # his leg swings out after the shot
		_: plan.on = false

## Which way the ball will go. The simulation knows it only at the contact; until then he aims at what his man aims at.
func _way(sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> Vector3:
	var q := p.info; var A := FbPlayer.Act; var at: Vector3 = q.get("at", ball); var d: Vector3 = q.dir if q.get("dir") is Vector3 else Vector3.ZERO; d.y = 0.0
	if p.act == A.TACKLE: d = at - pos
	elif p.act == A.TRAP: d = Vector3(pup.vel.x - ball_v.x, 0, pup.vel.y - ball_v.z); if d.length() < 1.5: d = fw3(face)
	if d.length() < 0.1:
		var to: int = q.get("mate", -1); var aim: Vector2 = q.get("aim", Vector2.ZERO)
		var via: Dictionary = q.get("via", {}) if q.get("via") is Dictionary else {}
		if via.get("at") is Vector2: d = Vector3(via.at.x - at.x, 0, via.at.y - at.z)          # over the boards
		elif to >= 0 and to < sim.players.size(): var m := sim.players[to].pos + sim.players[to].vel * 0.45; d = Vector3(m.x - at.x, 0, m.y - at.z)
		elif aim.length() > 0.3: d = Vector3(aim.x, 0, aim.y)
		elif p.act in [A.SHOT, A.CHIP, A.VOLLEY, A.HEADER, A.BICYCLE]: d = Vector3(FbPitch.goal_x(p.team) - at.x, 0, clampf(at.z, -0.8, 0.8) - at.z)
	d.y = 0.0; if d.length() < 0.1: return fw3(face)
	d = d.normalized(); if p.act == A.TRAP: var x := wrapf(atan2(d.x, d.z) - face, -PI, PI); if absf(x) > 1.1: d = fw3(face + clampf(x, -1.1, 1.1))          # he opens his foot, he does not turn it backwards
	return d

const STANCE := 0.80                         # rad: as far as he turns his standing foot and his hips from the way he faces to where the ball shall go; the rest is done by the foot
## A plan for a kick: q.foot meets the ball at q.at in tick q.hit.
func _kick(name: String, sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	var q := p.info; var hard := clampf(q.get("power", 0.7), 0.0, 1.0); _kick_at(FbMoves.with_power(FbMoves.KICK[name], hard), act_t0 + float(q.hit) * FbPitch.TICK, 1 if q.foot > 0 else 0, q.at, _way(sim, p, pos, face), hard, pos, face)
func _kick_at(s: Dictionary, t: float, k: int, at: Vector3, d: Vector3, power: float, pos: Vector3, face: float, part_ := "", ball_goes := 0.0, along := Vector3.ZERO) -> void:
	var sg := 1.0 if k == 1 else -1.0; var L := leg_len(); var hs := model.height / 1.85; var v := Vector3(pup.vel.x, 0, pup.vel.y); var rev := -1.0 if s.has("rev") else 1.0; var off_a := wrapf(atan2(d.x * rev, d.z * rev) - face, -PI, PI); var ds := fw3(face + clampf(off_a, -STANCE, STANCE)) * rev; var fd := ds * rev; var ks := Vector3(-fd.z, 0, fd.x) * sg; var root_: bool = s.get("on", "") == "root"; var f3 := fw3(face); var kf := Vector3(-f3.z, 0, f3.x) * sg; var o := 1 - k; var fl := pos.y; var ah := model.ankle
	var by: String = part_ if part_ != "" else s.foot; if by == "inside" and off_a * -sg > 0.75 and not s.has("soft"): by = "outside"          # to the side of the foot that plays it only its outer edge can send the ball
	var td := f3 if s.has("roll") else d          # a sole on the ball points where he looks, not where the ball goes
	spec = s; aimed = false; c_at = at; c_d = d; var cq := FbFoot.turn(by, k, td); c_full = FbFoot.ankle(model, by, k, cq, at, td, fl) - at; c_off = _reach(t, k, at, pos, v)
	var V: float = lerpf(s.v[0], s.v[1], power); var th := t - now; var off_ := now; var here: Array[Vector3] = [_drawn(0), _drawn(1)]
	plan.begin(now, t, t + (s.tl as float) + 0.03, k, sg); plan.body = s.body; plan.fade = [clampf(th * 0.55, 0.05, 0.12), 0.20]; plan.strike = V > 9.0; plan.ax = kf if root_ else ks; plan.fw = f3 if root_ else ds
	# the foot he stands on goes down beside the ball
	var rt_ := _root_at(t, pos, v); var lead := minf(s.lead, th * 0.45); var tp := t - lead; var put := rt_ - kf * (s.plant[0] as float) * hs + f3 * (s.plant[1] as float) * hs if root_ else at - ks * (s.plant[0] as float) * hs + ds * (s.plant[1] as float) * hs; put.y = fl + ah
	var up: bool = here[o].y > fl + ah + 0.03; var way := Vector2(put.x - here[o].x, put.z - here[o].z).length(); var fa := face + clampf(wrapf(atan2(fd.x, fd.z) - face, -PI, PI), -0.9, 0.9); var oq := Quaternion(Vector3.UP, fa + sg * 0.10)
	var stay: bool = way < (s.get("near", 0.09) as float) or s.has("near") and Vector2(rt_.x - here[o].x, rt_.z - here[o].z).length() < 0.36
	if (via[o] as Array).size(): plan.add(o, FbPlan.key(now, here[o] - pos, foot_q[o], false, (foot_v[o] as Vector3) - v if up else -v + Vector3(0, 0.8, 0))); (plan.feet[o] as Array).append_array(via[o]); plan.add(o, FbPlan.key(tp, put, oq, true, Vector3(0, -0.4, 0), true))
	elif stay and not up: plan.add(o, FbPlan.key(now, here[o], foot_q[o], true, Vector3.ZERO, true)); tp = now
	else:
		var most := (7.0 + 1.6 * v.length()) * (tp - now) * 0.72 + v.length() * (tp - now); var go := put - here[o]; go.y = 0.0
		if go.length() > most: put = here[o] + go.normalized() * most; put.y = fl + ah
		plan.add(o, FbPlan.key(now, here[o] - pos, foot_q[o], false, (foot_v[o] as Vector3) - v if up else -v + Vector3(0, 0.8, 0))); plan.add(o, FbPlan.key(tp, put, oq, true, Vector3(0, -0.4, 0), true))
	# the other one is drawn back, goes through the ball and on
	var c := at + c_off; var bk: Vector3 = ks * (s.back[0] as float) * L + Vector3.UP * (s.back[1] as float) * L + ds * (s.back[2] as float) * L; bk.y += 0.0
	var dist := (c - rt_ - bk).length(); var tb := clampf(2.0 * dist / V, 0.055, th * 0.55); var kup: bool = here[k].y > fl + ah + 0.03
	if s.has("back_t"): tb = minf(s.back_t, th * 0.55)
	if s.has("over") and trick_n > 0: tb = th * 0.5; bk = ball.lerp(at, 0.5) - rt_ - f3 * 0.07 * hs; bk.y = FbPitch.R * 2.0 + ah + 0.015          # over the ball to its other side
	off_ = now if kup or tp <= now else lerpf(now, tp, 0.55 if v.length() < 1.5 else 0.0)          # who stands does not take both feet off the floor
	if s.has("wait") and tp > now + 0.05:          # he stands on it while the other one feints
		var l: Array = via[k]; var ls: float = l[-1].t + 0.045 if l.size() else now + 0.07
		if l.is_empty() and not kup: plan.add(k, FbPlan.key(now, here[k], foot_q[k], true, Vector3.ZERO, true))
		else:
			plan.add(k, FbPlan.key(now, here[k] - pos, foot_q[k], false, (foot_v[k] as Vector3) - v if kup else -v + Vector3(0, 0.8, 0))); (plan.feet[k] as Array).append_array(l)
			var dn := FbPlan.key(minf(ls, tp - 0.03), kf * (0.20 if l.size() else 0.12) + f3 * clampf(v.length() * 0.07, 0.04, 0.26) + Vector3.UP * ah, Quaternion(Vector3.UP, fa - sg * 0.12), false, Vector3(0, -0.3, 0)); dn.land = true; plan.add(k, dn)
		var rests: bool = l.is_empty() and not kup; var on_: float = now if rests else minf(ls, tp - 0.03); var fore: float = (here[k] - pos).dot(v.normalized()) if rests else clampf(v.length() * 0.07, 0.04, 0.26)
		var up_ := FbPlan.key(minf(maxf(tp - 0.015, on_ + 0.02), on_ + maxf((0.48 * hs + fore) / maxf(v.length(), 0.5), 0.03)), Vector3.ZERO, foot_q[k] if l.is_empty() and not kup else Quaternion(Vector3.UP, fa - sg * 0.12)); up_.leave = true; plan.add(k, up_); off_ = t
	elif off_ > now + 0.02: plan.add(k, FbPlan.key(now, here[k], foot_q[k], true, Vector3.ZERO, true)); plan.add(k, FbPlan.key(off_, here[k], foot_q[k], true, Vector3(0, 0.5, 0)))
	else: plan.add(k, FbPlan.key(now, here[k] - pos, foot_q[k], false, (foot_v[k] as Vector3) - v if kup else -v))
	if t - tb > off_ + 0.03: plan.add(k, FbPlan.key(t - tb, bk, FbMoves.turn(fd, sg, s.back_q)))
	var hitk := FbPlan.key(t, c, cq, true, d * V * (-1.0 if s.has("soft") else 1.0) + along); hitk.ball = true; plan.add(k, hitk)
	if s.has("roll") and ball_goes > 0.1: var ro := 0.075; plan.add(k, FbPlan.key(t + ro, c + d * minf(ball_goes * 1.7 * ro, 0.24), cq, true, d * ball_goes * 1.2 + Vector3(0, 0.4, 0)))          # the ball rolls under it: the sole goes nearly twice as far
	var go_: Vector3 = ks * (s.go[0] as float) * L + Vector3.UP * (s.go[1] as float) * L + (ds + d).normalized() * (s.go[2] as float) * L; plan.add(k, FbPlan.key(t + (s.tf as float), go_, FbMoves.turn(fd, sg, s.go_q)))
	plan.add(k, FbPlan.key(t + (s.tl as float), ks * (s.land[0] as float) * L + Vector3.UP * ah + fd * (s.land[1] as float) * L, Quaternion(Vector3.UP, fa - sg * 0.12), false, Vector3.ZERO))
## A plan whose feet are not tied to a ball on the floor (FbMoves.FREE).
func _free(name: String, sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	var party: bool = not FbMoves.FREE.has(name); var s: Dictionary = FbMoves.FREE[name] if not party else FbCheer.STAND[name] if FbCheer.STAND.has(name) else FbMoods.PLAN[name]; var q := p.info; var k := 1 if float(q.get("foot", 1)) > 0.0 else 0; var sg := 1.0 if k == 1 else -1.0; var L := leg_len(); var ah := model.ankle; var t := now if party else act_t0 + float(q.get("hit", 0)) * FbPitch.TICK; var v := Vector3(pup.vel.x, 0, pup.vel.y); var fl := pos.y - p.y
	if s.has("turns"):          # he turns to the people: the foot on that side goes first, or his legs cross
		var by := wrapf(face - face_now, -PI, PI); if absf(by) > 0.5: var first := 0 if by > 0.0 else 1; k = first if s.leave[0] <= s.leave[1] else 1 - first; sg = 1.0 if k == 1 else -1.0
	var wrong := Vector3.ZERO
	if s.has("wrong"):          # the leg on the side he falls for, or he would step across himself; if he runs straight on, the one that is behind
		var to_ := Vector2(blow.x, blow.z).normalized() if name == "robbed" else p.fool
		wrong = Vector3(to_.x, 0, to_.y); var a_ := (_drawn(1) - _drawn(0)).dot(wrong); k = (1 if to_.dot(p.right()) > 0.0 else 0) if absf(to_.dot(p.right())) > 0.20 else 1 if a_ < 0.0 else 0; sg = 1.0 if k == 1 else -1.0
	if name in ["rise", "wake"]: k = plan.kick; sg = 1.0 if k == 1 else -1.0
	if name == "block": var r := Vector3(-cos(face), 0, sin(face)); k = (1 if float(q.side) > 0.0 else 0) if q.has("side") else 1 if (ball - pos).dot(r) > 0.0 else 0; sg = 1.0 if k == 1 else -1.0          # the leg that stops the ball in the simulation
	var d := _way(sim, p, pos, face); c_at = q.get("at", ball); c_d = d; c_off = Vector3.ZERO; spec = s; comes = Vector3.ZERO; var end: float = s.end; var up := 0.0
	if name == "header": up = sqrt(2.0 * maxf(float(q.get("jump", 0.1)), 0.04) / 9.81); end = up + 0.16
	plan.begin(now, t, t + end, k, sg); plan.body = s.body; plan.fade = s.fade; plan.floor_ = s.has("floor"); plan.meets = s.get("meets", ""); plan.fw = fw3(face); plan.ax = Vector3(-plan.fw.z, 0, plan.fw.x) * sg; plan.strike = name == "bicycle" or name == "slide"
	for f in 2:
		var rows: Array = s.foot if f == k else s.other; var here := _drawn(f); var lifted: bool = here.y > fl + ah + 0.03 or p.air
		plan.add(f, FbPlan.key(now, here - pos, foot_q[f], false, (foot_v[f] as Vector3) - v if lifted else -v)); var done := f != k or plan.meets != "foot"
		if s.has("leave") or name == "header" and not p.air: var leave: float = t + (s.leave[0 if f == k else 1] as float) if s.has("leave") else t - up; if leave > now + 0.05: plan.feet[f] = [FbPlan.key(now, here, foot_q[f], true, Vector3.ZERO, true), FbPlan.key(leave, here, foot_q[f], true, Vector3(v.x, 1.0, v.z))]
		for r: Array in rows:
			if not done and r[0] > 0.0: done = true; plan.add(f, _over(k, d, t))
			if t + (r[0] as float) < now + 0.03: continue
			var stand: bool = r[7] > 0; var w := plan.ax * (r[1] as float) * L * (1.0 if f == k else 1.0) + plan.fw * (r[3] as float) * L + Vector3.UP * (ah if stand else (r[2] as float) * L); if s.has("wrong"): w += (wrong - plan.ax) * (r[1] as float) * L + plan.ax * (0.13 if f == k else -0.13) * L
			var qf := FbMoves.turn(plan.fw, 1.0 if f == 1 else -1.0, [r[4], r[5], r[6]])
			if stand:
				var e := FbPlan.key(t + (r[0] as float), w, qf, false, Vector3(0, -0.3, 0)); e.land = true; var l: Array = plan.feet[f]; var z: FbPlan.Place = l[-1]
				if party and l.size() < 3 and not z.land: var go_: float = maxf(now, t + (s.leave[0 if f == k else 1] as float)); if e.t - go_ > 0.08: plan.add(f, FbPlan.key((go_ + e.t) * 0.5, (here - pos).lerp(w, 0.5) + Vector3.UP * maxf(ah + 0.085 - (here.y - pos.y + w.y) * 0.5, 0.0), foot_q[f].slerp(qf, 0.5)))          # a step is lifted over the floor
				if z.land and e.t - z.t > 0.05: var up_ := FbPlan.key(maxf(z.t + 0.02, e.t - 0.17), w, z.q); up_.leave = true; plan.add(f, up_)          # from one place to the next he takes a step
				plan.add(f, e)
			else: plan.add(f, FbPlan.key(t + (r[0] as float), w, qf))
		if name == "header":          # down again on both feet, one a little before the other
			var side := plan.ax * (0.11 if f == k else -0.11); var e := FbPlan.key(t + up + (0.0 if f == k else 0.03), side + plan.fw * (0.08 if f == k else -0.10) + Vector3.UP * ah, Quaternion(Vector3.UP, face), false, Vector3(0, -1.0, 0)); e.land = true; plan.add(f, e)
## CR-187: the ball lies still and nobody hurries him: he puts a foot on it for s seconds. Only for a picture of him alone; the simulation knows nothing of it.
func rests(p: FbPlayer, pos: Vector3, s: float) -> void:
	var f3 := fw3(face_now); var rt := Vector3(-f3.z, 0, f3.x); var k := 1 if (ball - pos).dot(rt) > -0.02 else 0; var sg := 1.0 if k == 1 else -1.0; var o := 1 - k; var ah := model.ankle; var fl := pos.y - p.y; var t := now + 0.34
	spec = {"end": s, "rests": true, "roll": true}; for_touch = false; c_at = ball; c_d = f3; c_off = Vector3.ZERO; plan.begin(now, t, t + s, k, sg); plan.body = FbMoods.REST; plan.fade = [0.30, 0.28]; plan.fw = f3; plan.ax = rt * sg
	var q := FbMoves.turn(f3, 1.0 if k == 1 else -1.0, [0.12, -0.30, 0.0]); var on_ := FbFoot.ankle(model, "sole", k, q, ball, Vector3.ZERO, fl); var pts: PackedVector3Array = FbFoot.shape(model)[k]
	for i in 40:          # as low as the ball lets it: the sole lies on it, not in it
		if pts.has(Vector3.ZERO) and pts.size() == 1 or Array(pts).all(func(v: Vector3) -> bool: return (on_ + q * v - ball).length() >= FbPitch.R): break
		on_.y += 0.004
	plan.add(k, FbPlan.key(now, _drawn(k), foot_q[k], true)); plan.add(k, FbPlan.key(t - 0.13, _drawn(k).lerp(on_, 0.55) + Vector3.UP * 0.10, foot_q[k].slerp(q, 0.6), true)); plan.add(k, FbPlan.key(t, on_, q, true))          # it lies there, it carries nobody
	var here := _drawn(o); plan.add(o, FbPlan.key(now, here, foot_q[o], true, Vector3.ZERO, true))
## The contact over his head: the instep looks where the ball goes, the toes point to the sky.
func _over(k: int, d: Vector3, t: float) -> FbPlan.Place:
	var z := (Vector3.UP - d * 0.15).normalized(); var y := (d - z * d.dot(z)).normalized(); var q := Basis(y.cross(z), y, z).get_rotation_quaternion(); var c := FbFoot.ankle(model, "volley", k, q, c_at, d, -9.0); c_off = c - c_at; var e := FbPlan.key(t, c, q, true, d * 11.0 + Vector3.UP * 1.0); e.ball = true; return e
func _drawn(k: int) -> Vector3: return foot_was[k] if foot_was[k] != Vector3.INF else gp[15 if k == 0 else 18]

# ---------------------------------------------------------------- body
## The starts of a football match are harder than those the lean was made for: more than this and he would run with his knees on the floor.
const LEAN_MOST := 0.34                      # tangent
func _weigh(m: MatchSim, p: PlayerSim, face: float, dt: float, has: bool) -> void:
	super(m, p, face, dt, has)
	if tip.length() > LEAN_MOST: tip = tip.limit_length(LEAN_MOST); tip_v *= 0.5; var f := Vector2(sin(face), cos(face)); tip_l = Vector2(tip.dot(Vector2(-f.y, f.x)), tip.dot(f))
func _fk(pos: Vector3, face: float) -> void:
	var t := tip; tip *= 1.0 - 0.7 * pw; super(pos, face); tip = t
func _body(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, gaze: Vector3, dt: float, has: bool) -> void:
	super(m, p, pos, face, gaze, dt, has); _shape(dt); _recoil(p, face, dt)
## He is hit (CR-086): the ball on his body, or a man who takes the ball off him. The chest goes with the blow at once and comes back; the feet stay where they are.
var blow := Vector3.ZERO                     # where it pushes him, on the floor, m/s of the world; its length is the angle, rad
var blow_t := 9.0
const WITH_BALL := [FbPlayer.Act.NONE, FbPlayer.Act.TRAP, FbPlayer.Act.SKILL, FbPlayer.Act.PASS, FbPlayer.Act.SHOT, FbPlayer.Act.CHIP, FbPlayer.Act.BACKHEEL]          # whatever he had in mind with it, it is over; who falls or slides shows it anyway
var shoved := false                          # the ball has been taken off him: he stumbles a step away
func hit(d: Vector3, angle: float) -> void: d.y = 0.0; if d.length() > 0.01: blow = d.normalized() * angle; blow_t = 0.0
func _recoil(p: PlayerSim, face: float, dt: float) -> void:
	blow_t += dt; if blow_t > 0.9 or p.act == Act.FALL: return
	var a := blow.length() * smoothstep(0.0, 0.09, blow_t) * exp(-6.5 * maxf(blow_t - 0.09, 0.0)); var ax := Vector3.UP.cross(blow.normalized()).rotated(Vector3.UP, -face); var b := pose[0].inverse() * Quaternion(ax, a * 0.5) * pose[0]; pose[1] = b * pose[1]; b = pose[0] * pose[1]; pose[2] = b.inverse() * Quaternion(ax, a * 0.5) * b * pose[2]
	if hail <= 0.0: for k in 2: _arm(k, 1.15, 0.30, 0.55, 0.0, clampf(a * 1.5, 0.0, 0.8))          # the arms fly out
func _shape(dt: float) -> void:          # what football does with the body
	_over_run(mb, mw); var h_ := both_hands; both_hands = false; _over_run(cb, cw); both_hands = h_; _wave(); _plan_pose(dt); if pw <= 0.0: return
	var s := plan.side; var pel := _tpr(-s * bv[0], bv[1], -s * bv[2]); var che := _tpr(-s * bv[6], bv[7], -s * bv[8])
	pose[0] = pose[0].slerp(pel, pw); var sp := pose[1] * pose[2]; var to := sp.slerp(pose[0].inverse() * che, pw); var half := Quaternion.IDENTITY.slerp(to, 0.5); pose[1] = pose[1].slerp(half, pw); pose[2] = pose[1].inverse() * to
	var aw := pw * (maxf(smoothstep(0.0, 0.16, now - plan.start), pw0) if plan.on else 1.0)
	for k in 2: var r_ := (k == 1) == (s > 0.0); var j := 9 if r_ else 12; _arm(k, bv[j], bv[j + 1], bv[j + 2], bv[15 if r_ else 16] if bv.size() > 16 else 0.0, aw, bv.slice(17))
## He calls for the ball (CR-086). In basketball the arm goes straight up; seen from the raised camera of the football pitch that is a hand on the head. Here it goes out to the side and up and waves, with the arm that is further from the camera, so that his own head is not behind it.
var hail := 0.0                              # how far it is up, 0..1
var hail_t := 0.0
var hail_k := 0
func _calls(sim: FbSim, p: FbPlayer, face: float, dt: float) -> void:
	var shot: bool = not sim.shot.is_empty() and sim.owner < 0 and sim.tick - int(sim.shot.tick) < 60 and sim.players[sim.shot.by].team == p.team          # it is too late for a pass
	var on: bool = p.calling > 6 and p.act == FbPlayer.Act.NONE and sim.phase == FbSim.Phase.LIVE and sim.owner != p.id and not shot
	if on and hail <= 0.0: hail_t = 0.0; hail_k = 0 if sin(face) >= 0.0 else 1          # his left arm (0) is on the far side when he runs to +x
	hail_t += dt; hail = move_toward(hail, 1.0 if on else 0.0, dt / (0.13 if on else 0.20))
func _wave() -> void:
	if hail > 0.0: var s := sin(hail_t * TAU * 2.4); _arm(hail_k, 2.36 + 0.40 * s, 0.12 + 0.34 * s, 0.26 - 0.24 * s, 0.0, smoothstep(0.0, 1.0, hail))
## hand: turn of the forearm (+ the palm goes to the head when it is up) and bend of the wrist towards the palm; the figures have no fingers to make a fist with.
func _arm(k: int, out: float, fwd: float, elbow: float, turn: float, w: float, hand := []) -> void:
	var a := L_ARM if k == 0 else R_ARM; var sg := 1.0 if k == 0 else -1.0
	pose[a] = pose[a].slerp(Quaternion.IDENTITY, w * 0.7); pose[a + 1] = pose[a + 1].slerp(Quaternion(Vector3.RIGHT, -fwd) * Quaternion(Vector3.BACK, sg * (out - PI * 0.5)) * Quaternion(Vector3.RIGHT, -turn), w); pose[a + 2] = pose[a + 2].slerp(Quaternion(Vector3.UP, -sg * elbow) * Quaternion(Vector3.RIGHT, -(hand[0] as float) if hand.size() > 1 else 0.0), w)
	if hand.size() > 1: pose[a + 3] = pose[a + 3].slerp(Quaternion(Vector3.BACK, -sg * (hand[1] as float)), w)
## After a goal. While he runs, chest and arms are those of FbCheer.RUN; when he stops, the whole body does its STAND once.
var cheer := 0                               # set by the view: 1 he has scored, 2 a friend has
var cheered := false                         # he has had his moment
var style := ""                              # whose cheer he does, set by the match; "": his own (CR-131)
func _whose(p: FbPlayer) -> String: return style if style != "" else FbCheer.own(p.data.id)
var show_to := INF                           # where he turns for it: to the people who watch, not to the ball in the net
var stood := 0.0                             # s he has been waiting for his feet
var cw := 0.0
var cb: Array = []
func _cheer(sim: FbSim, p: FbPlayer, pos: Vector3, face: float, dt: float) -> void:
	var A := FbPlayer.Act; var t := sim.phase_t; var id := _whose(p); var party := sim.phase == FbSim.Phase.GOAL and p.out <= 0; if not party: cheered = false
	var who := 0 if not party or p.act not in [A.NONE, A.CELEBRATE] else 1 if p.act == A.CELEBRATE else cheer
	if who != 1 or t <= 40 or t >= 140 or p.vel.length() > 1.5: show_to = INF
	elif show_to == INF: var l_ := wrapf(face, -PI, PI); show_to = clampf(l_, -0.55, 0.55)          # the camera stands on the side of +z
	if who == 1 and not cheered and not plan.on and t > 40 and t < 112 and p.vel.length() < 0.7 and FbCheer.STAND.has(id):
		stood += dt; var wide := 0.0; for f in 2: var a: Vector3 = _drawn(f) - pos; wide = maxf(wide, Vector2(a.x, a.z).length())
		if wide < 0.52 * leg_len() or stood > 0.30: cheered = true; stood = 0.0; _free(id, sim, p, pos, show_to if show_to != INF else face)          # not out of the long step he has braked with
	if cheered and plan.on and spec.has("leave") and p.vel.length() > 0.6 and p.want.length() > 0.9: plan.on = false; cheered = now - plan.T > 0.40          # he walks back to the middle: the legs at once, or the foot he stood on is dragged along; the little steps on arrival are not that
	var on := who > 0 and not cheered and t > 12 and t < 132 and (who == 1 or p.vel.length() > 1.5); cw = move_toward(cw, 1.0 if on else 0.0, dt / 0.28); if not on: return
	var rows: Array = FbCheer.RUN.get(id, FbCheer.FRIEND) if who == 1 else FbCheer.FRIEND; cb = FbPlan.sample(rows, fmod((t - 12) * FbPitch.TICK + p.id * 0.13, rows[-1][0]))
func _over_run(b: Array, w: float) -> void:          # chest and arms over the legs that walk or run: a row of FbCheer.RUN
	if w <= 0.0 or b.is_empty(): return
	var u := smoothstep(0.0, 1.0, w); var q := Quaternion.IDENTITY.slerp(_tpr(-b[0], b[1], -b[2]), 0.5 * u); pose[1] = pose[1] * q; pose[2] = pose[2] * q
	for k in 2: var j := 3 if k == 1 else 7; _arm(k, b[j], b[j + 1], b[j + 2], b[j + 3], u, b.slice(11) if k == 1 or both_hands else [])
## Fooled, or out for a while after a foul: FbMoods.
var fooled_l := 0
var bites := false                           # he has just been fooled, his feet have not shown it yet
var heavy := false                           # and until his legs obey him again
var out_s := -1.0                            # s since he had to go out, -1: he plays
var mw := 0.0
var mb: Array = []
var feel := ""                               # set by the view: a row of FbMoods.FEEL
var feel_t := 0.0
func feels(what: String) -> void: feel = what; feel_t = 0.0
var both_hands := false                      # the hand of the row is meant for both
func _mood(sim: FbSim, p: FbPlayer, pos: Vector3, face: float, dt: float) -> void:
	if p.fooled > fooled_l: bites = true; heavy = true
	fooled_l = p.fooled
	if p.fooled <= 5: bites = false
	if shoved and (blow_t > 0.20 or p.air or sim.owner == p.id): shoved = false
	if shoved and p.act in WITH_BALL and sim.phase == FbSim.Phase.LIVE and not Vector2(blow.x, blow.z).is_zero_approx(): shoved = false; bites = false; _free("robbed", sim, p, pos, face)
	if p.slow <= 0 and p.fooled <= 0 or p.act != FbPlayer.Act.NONE: heavy = false
	if bites and p.act == FbPlayer.Act.NONE and (not plan.on or now > plan.T + 0.06) and not p.air: bites = false; _free("bite" if absf(p.fool.dot(p.right())) > 0.62 else "lunge", sim, p, pos, face)
	out_s = -1.0 if p.out <= 0 else maxf(out_s, 0.0) + dt; var rows: Array = []; var at := 0.0; var most := 1.0
	if out_s >= 0.0 and p.act == FbPlayer.Act.NONE and p.out > 26:          # he may play again in a moment: he gets ready before that
		var v := p.vel.length(); most = 1.0 - smoothstep(3.6, 5.5, v)          # who is steered at a run looks like a runner
		if out_s < 0.95: rows = FbMoods.ME; at = out_s
		elif v > 0.6: rows = FbMoods.OFF; at = fmod(out_s, 1.0)
		else: rows = FbMoods.WAIT; at = fmod(out_s, 1.8)
	elif heavy: rows = FbMoods.HEAVY; most = 0.8
	if feel != "":          # only as long as nobody needs him
		feel_t += dt; var l: Array = FbMoods.FEEL[feel]
		if rows.size() or feel_t > float(l[-1][0]) or p.act != FbPlayer.Act.NONE and feel_t > 0.60 or sim.phase != FbSim.Phase.LIVE or sim.owner == p.id or sim.coming(p) or p.pos.distance_to(sim.ball.flat()) < 1.6 and feel_t > 0.35: feel = ""
		elif p.act == FbPlayer.Act.NONE: rows = l; at = feel_t; most = 1.0 - 0.7 * smoothstep(4.5, 6.5, p.vel.length())
		else: feel_t -= dt * 0.5          # he still finishes what he was doing
	both_hands = rows == FbMoods.ME or feel == "oh"; mw = move_toward(mw, most if rows.size() else 0.0, dt / 0.25)
	if rows.is_empty(): return
	var to := FbPlan.sample(rows, at); while to.size() < 13: to.append(0.0)
	if mb.is_empty() or mw <= 0.04: mb = to
	else: for i in to.size(): mb[i] = lerpf(mb[i], to[i], 1.0 - exp(-dt * 12.0))
## The body of the plan and how far it is shown. One plan goes over into the next, and one that is cut short is let go of slowly.
var pw0 := 0.0                               # what was shown when this plan began
var bv0: Array = []
var plan_of := -1.0
var side_l := 1.0
func _plan_pose(dt: float) -> void:
	if not plan.on: pw = maxf(pw - dt / 0.18, 0.0) if bv.size() else 0.0; plan_of = -1.0; return
	if plan_of != plan.start:
		plan_of = plan.start; pw0 = pw if bv.size() else 0.0; bv0 = bv.duplicate()
		if side_l != plan.side and bv0.size(): for i: int in [0, 2, 3, 6, 8]: bv0[i] = -bv0[i]
		if side_l != plan.side and bv0.size(): bv0 = bv0.slice(0, 9) + bv0.slice(12, 15) + bv0.slice(9, 12) + ([bv0[16], bv0[15]] if bv0.size() > 16 else [])          # the other foot: left and right change places
		side_l = plan.side
	var to := plan.pose_at(now); var u := smoothstep(0.0, maxf(plan.fade[0], 0.03), now - plan.start); if to.is_empty(): pw = 0.0; return
	while bv0.size() < to.size(): bv0.append(0.0)
	if pw0 > 0.0: for i in to.size(): to[i] = lerpf(bv0[i], to[i], u)
	bv = to; pw = lerpf(pw0, 1.0, u) * (1.0 if plan.fade[1] <= 0.0 else 1.0 - smoothstep(plan.end - plan.fade[1], plan.end, now))
static func _tpr(y: float, p: float, r: float) -> Quaternion: return Quaternion(Vector3.UP, y) * Quaternion(Vector3.BACK, r) * Quaternion(Vector3.RIGHT, p)

# ---------------------------------------------------------------- feet
func _feet(p: PlayerSim, pos: Vector3, dt: float) -> void:
	_steps(p, pos, dt); _calm(p, pos, dt)
	for k in 2:
		var d: bool = gait.on and gait.down[k] or slide.on and slide.down[k]; var up: float = fg.up_s[k] if gait.on else (slide as FbSlide).up_s[k] if slide.on else 9.0
		fj.stands[k] = stood_l[k] and (d or up < 0.05); stood_l[k] = d or stood_l[k] and up < 0.05          # one that has just come down is let in softly, one that has just left is speeded up by off_floor()
var stood_l := [false, false]
## The hips are heavy: whatever put them where they are, from one picture to the next they do not go further than a body can. The feet stay where they are.
var hips_was := Vector3.INF
func _calm(p: PlayerSim, pos: Vector3, dt: float) -> void:
	var h := gp[0] - pos; var down_: bool = plan.on and plan.floor_ or p.act == Act.FALL or down != FbPlayer.Act.NONE and act_l == FbPlayer.Act.GETUP; var most := dt * (5.0 if down_ else 3.8 if plan.on and plan.meets == "head" else 2.7)          # a header is thrown with the whole body
	if hips_was != Vector3.INF and dt > 0.0 and h.distance_to(hips_was) > most:
		var by := hips_was + (h - hips_was).limit_length(most) - h; var at_: Array[Vector3] = [gp[15], gp[18]]; var q: Array[Quaternion] = [g[15], g[18]]
		for i in NB: gp[i] += by
		for k in 2: var a: int = L_LEG if k == 0 else R_LEG; _ik(a, at_[k], 1.0, Vector3.DOWN); g[a + 2] = q[k]
		h += by; foot.hip = h.y
	hips_was = h
func _steps(p: PlayerSim, pos: Vector3, dt: float) -> void:
	fj.strike = [false, false]; fg.hit = {}; fg.next = {}; fg.bp = ball
	if plan.on: fg.after = {}; _planned(p, pos, dt); return
	shift = shift.move_toward(Vector3.ZERO, dt * clampf(shift.length() * 10.0, 0.2, 1.8)); met = met.move_toward(Vector3.ZERO, dt * 2.6); var both := shift + Vector3(met.x, 0, met.z); if both.length() > 0.002: for i in NB: gp[i] += both
	var sp := p.vel.length()
	if touches.size() and sp > 0.9 and p.vel.dot(p.fwd()) > 0.75 * sp:          # a walk with the ball is a slow run, foot for foot, not a row of single steps
		if sp < 1.34: p.vel *= 1.34 / sp; sp = 1.34
		if steps.on: steps.on = false; was_move = true
	if touches.size() and gait.on:
		var nx: Dictionary = touches[0]
		if now > (nx.t as float) + 0.004 and touches.size() > 1: nx = touches[1]
		fg.lock(phase, sp, model.height, nx.k, (nx.t as float) - now, dt); fg.next = {"k": nx.k, "left": (nx.t as float) - now, "d": Vector3(nx.dir.x, 0, nx.dir.z).normalized()}; _touch(nx, pos)
	else: fg.loose(dt)
	for k in 2:          # whoever moves the feet next starts from the way they point now
		var z: Vector3 = (foot_q[k] as Quaternion) * Vector3.BACK; var y := atan2(z.x, z.z) if foot_was[k] != Vector3.INF and Vector2(z.x, z.z).length() > 0.35 else INF
		(steps as FbStepper).drawn[k] = y; (slide as FbSlide).drawn[k] = y; fg.drawn[k] = y
		if foot_was[k] != Vector3.INF and foot_last[k] != Vector3.INF: foot_last[k] = foot_was[k]          # and from the place it was drawn at, not from where it was asked to be: the joints may have held it back
	# Who is pushed out of a run stumbles on at 4 m/s. The shared pose is one for a man who hardly moves: both feet went along with the body, a travelling foot is held 7 cm up, so he flew. Trunk and arms play the shove, the legs go on running, slower and slower, and end in steps.
	var ran := gait.on; var act_ := p.act; var key_ := key
	if act_ == Act.STUMBLE and not p.air:
		p.act = Act.NONE; key = "loco"
		if gait.on: phase = fposmod(phase + gait.pace(sp, model.height) * 0.5 * dt, 1.0)
		elif slide.on: phase = fposmod(phase + Slide.rate(sp, absf(p.vel.dot(p.right())) / maxf(sp, 0.01), model.height) * 0.5 * dt, 1.0)
	super._feet(p, pos, dt); p.act = act_; key = key_
	if steps.on and steps.w < 1.0 and dt > 0.0:          # the clip has no say in the way a foot points while the steps take over
		for k in 2:
			if foot_was[k] == Vector3.INF: continue
			var f := 15 if k == 0 else 18; var on_ := smoothstep(0.03, 0.0, gp[f].y - pos.y - model.ankle); g[f] = g[f].slerp((foot_q[k] as Quaternion).slerp(Quaternion(Vector3.UP, steps.yaw[k]), 1.0 - exp(-dt * 25.0)), maxf(on_, 0.6))
	if gait.on and not ran: key = "start"          # the clips go on from another place: the pose is carried over
	if not gait.on: fg.after = {}
	toe_w = [0.0, 0.0]; if not fg.hit.is_empty(): toe_w[fg.hit.k] = smoothstep(FbGait.LEAD, 0.05, fg.hit.left)
	elif not fg.after.is_empty(): toe_w[fg.after.k] = 1.0 - smoothstep(0.0, 0.7, fg.after.t / fg.after.len)
## A shoe whose toes or heel would be in the floor is turned until it lies on it. The stepper and the slide take the place of a foot at once but its turn only little by little, so a foot that stands can still point down as in the clip.
## An ankle does not bend further than about 40 degrees: what is left after that lifts the heel, as in a deep lunge.
func _level(k: int, floor_y: float) -> void:
	var a: int = L_LEG if k == 0 else R_LEG; var f := a + 2; if gp[f].y - floor_y > FbFoot.reach(model): return          # high in the air
	for n in 2:
		var low := _lowest(k, g[f]) + gp[f].y - floor_y; if low > -0.004: return
		var q0 := g[f]; var flat := Quaternion(Vector3.UP, 2.0 * atan2(q0.y, q0.w)); var lo := 0.0; var hi := 1.0          # the turn about the vertical alone: toes past straight down only seem to point behind him
		for i in 7:
			var m := (lo + hi) * 0.5; var q := q0.slerp(flat, m)
			if _bend(a, q) < 0.61 and _lowest(k, q) < floor_y - gp[f].y - 0.004: lo = m
			else: hi = m
		g[f] = q0.slerp(flat, lo); low = _lowest(k, g[f]) + gp[f].y - floor_y
		if low < -0.004: var q := g[f]; _ik(a, gp[f] - Vector3(0, low + 0.002, 0), 1.0, Vector3.DOWN); g[f] = q; foot_last[k] = gp[f]
func _bend(a: int, q: Quaternion) -> float: return asin(clampf(((g[a + 1].inverse() * q) * Vector3.BACK).y, -1.0, 1.0))          # toes towards the shin, rad
var lows := []                               # the table of FbFoot for his two shoes
func _lowest(k: int, q: Quaternion) -> float:          # FbFoot.lowest, without looking up whose shoe it is every time
	var up := q.inverse() * Vector3.UP
	if up.y >= -0.05 and lows.size():
		var s := FbFoot.GRID / (1.0 + up.y); var t: Variant = lows[k][int(up.x * s + FbFoot.WIDE * 0.5) * FbFoot.WIDE + int(up.z * s + FbFoot.WIDE * 0.5)]
		if t != null:
			var lo := 9.0
			for v: Vector3 in t as PackedVector3Array: var y := v.dot(up); if y < lo: lo = y
			return lo
	var r := FbFoot.lowest(model, k, q); lows = FbFoot.table.get(model.body, []); return r
## The part of the foot for a ball that goes this way.
func _part(e: Dictionary, face: float) -> String:
	var a := wrapf(atan2(e.dir.x, e.dir.z) - face, -PI, PI) * (-1.0 if e.k == 1 else 1.0); return "outside" if a > 0.55 else "inside" if a < -0.55 else "push" if pup.vel.length() > 2.2 else "tap"          # above zero: to the side of this foot
## Sets that part of the foot for the touch e. Back comes how far this is beyond him, 0: he can do it. Too quick for the leg, too far out or across, toes turned further than a hip and a knee go.
func _strain(e: Dictionary, kind: String, pos: Vector3, left: float) -> float:
	var sg := 1.0 if e.k == 1 else -1.0; var f3 := fw3(face_now); var rt := Vector3(-f3.z, 0, f3.x) * sg; var d: Vector3 = f3 if kind == "sole" else e.dir; var v := Vector3(pup.vel.x, 0, pup.vel.y); var hs := model.height / 1.85
	e["kind"] = kind; e["q"] = FbFoot.turn(kind, e.k, d); e["off"] = FbFoot.ankle(model, kind, e.k, e.q, e.at, d, pos.y) - (e.at as Vector3)
	var a: Vector3 = (e.at as Vector3) + (e.off as Vector3); var hip_ := pos + v * left + rt * 0.09 * hs; var side := (a - hip_).dot(rt) / hs; var need := 0.0
	if foot_was[e.k] != Vector3.INF: var go: Vector3 = (a - (foot_was[e.k] as Vector3)) / maxf(left, 0.016) - v; go.y = 0.0; need = go.length()
	var z: Vector3 = (e.q as Quaternion) * Vector3.BACK; var toes := -sg * wrapf(atan2(z.x, z.z) - face_now, -PI, PI)
	return maxf(need - FbGait.LEG - 1.6 * v.length(), 0.0) * 0.25 + maxf(side - 0.46, 0.0) * 10.0 + maxf(-0.30 - side, 0.0) * 10.0 + maxf(toes - 1.75, 0.0) * 2.5 + maxf(-1.10 - toes, 0.0) * 2.5
## A touch inside the stride: which part of the foot, where the ankle is then.
func _touch(e: Dictionary, pos: Vector3) -> void:
	var left: float = (e.t as float) - now; if left > FbGait.LEAD or left < -0.02: return
	if not e.has("off"):
		var best := _part(e, face_now); var x := _strain(e, best, pos, left)
		if x > 0.0:          # he changed his mind when the foot was on its way: the part of it that still gets there
			for kind: String in ["inside", "outside", "push", "tap", "sole"]:
				var y := _strain(e, kind, pos, left); if y < x - 0.05: x = y; best = kind
		_strain(e, best, pos, left)
	var far: Vector3 = (e.at as Vector3) + (e.off as Vector3) - pos - Vector3(pup.vel.x, 0, pup.vel.y) * left; far.y = 0.0; if far.length() > 0.95 * leg_len(): return          # nobody reaches that
	fg.hit = {"k": e.k, "out": Vector2(ball_v.x, ball_v.z).length() if left < 0.004 else 9.0, "d": e.dir, "left": left, "at": (e.at as Vector3) + (e.off as Vector3), "q": e.q, "v": (e.dir as Vector3) * (pup.vel.length() * 1.25 + 0.8) if e.kind != "sole" else Vector3(pup.vel.x, 0, pup.vel.y)}
	if e.kind == "sole": fg.hit.d = Vector3.ZERO          # it lies on the ball, not behind it

const LEG_KICK := 20.0; const LEG_SWING := 7.4          # m/s past the body: a leg that strikes, and any other
var pivot: Array[float] = [0.0, 0.0]         # how far each has gone round since it was put down
func _planned(p: PlayerSim, pos: Vector3, dt: float) -> void:
	var v := Vector3(p.vel.x, 0, p.vel.y); var k := plan.kick; var o := 1 - k; fj.strike[k] = plan.strike and now > plan.T - 0.16 and now < plan.T + 0.14
	if spec.has("v"): plan.in_step(now, pos, v, leg_len(), c_at if spec.has("plant") and spec.get("on", "") != "root" else Vector3.INF, Vector3(-c_d.z, 0, c_d.x).normalized() * (1.0 if plan.kick == 1 else -1.0) * (-1.0 if spec.has("rev") else 1.0))          # a ball played backwards has its sides the other way round
	plan.follow(now, pos, v); var w := smoothstep(0.0, 1.0, pw); var ah := model.ankle; var leg := leg_len() * 0.985
	var d := plan.fw; var ks := plan.ax; var x_ := now - plan.T
	# the hips go over the foot he stands on
	var want := Vector3.ZERO
	if bv.size(): want = ks * (bv[3] as float) + d * (bv[5] as float)
	if plan.stands(o) and not plan.floor_ and spec.has("v"): var gap := plan.at[o] - gp[13 if o == 0 else 16]; want += ks * clampf(gap.dot(ks) + 0.02, -0.16, 0.10) * 0.8 + d * clampf(gap.dot(d) - lerpf(0.10, -0.03, smoothstep(0.0, 0.14, x_)), 0.0, 0.36) * smoothstep(0.22, 0.04, -x_)
	shift += ((want * w - shift) * (1.0 - exp(-dt * 22.0))).limit_length(dt * 1.6); for i in NB: gp[i] += shift
	var hip_y: float = pos.y + model.hip * ((1.0 if plan.floor_ else 0.945) - (bv[4] as float if bv.size() else 0.05)); hip_y = lerpf(pos.y + hip_seen, hip_y, w)
	var dy := hip_y - gp[0].y; for i in NB: gp[i].y += dy
	_meet(k, x_, pos, dt); if plan.meets != "": hip_y = gp[0].y
	for f in 2:
		if not plan.stands(f) and not (f == k and absf(x_) < 0.03): continue
		var j: int = 13 if f == 0 else 16; var side_ := Vector2(plan.at[f].x - gp[j].x, plan.at[f].z - gp[j].z).length(); var most := sqrt(maxf(leg * leg - side_ * side_, 0.16)); var over := gp[0].y - gp[j].y
		if plan.at[f].y < gp[j].y: hip_y = minf(hip_y, plan.at[f].y + most + over)
		elif plan.meets == "foot": hip_y = maxf(hip_y, plan.at[f].y - most + over)
	hip_y = maxf(hip_y, pos.y + (0.115 if plan.floor_ else model.hip * 0.62)); var quick := 1.0 - exp(-dt * (60.0 if plan.floor_ or plan.meets != "" else 26.0)); foot.hip = lerpf(foot.hip if foot.hip > 0.0 and was_move else hip_seen, hip_y - pos.y, quick); foot.hip = clampf(foot.hip, hip_seen - dt * (5.0 if plan.floor_ else 2.4), hip_seen + dt * (5.0 if plan.floor_ else 2.4)); dy = pos.y + foot.hip - gp[0].y; for i in NB: gp[i].y += dy
	if plan.on and not plan.floor_ and x_ > float(spec.get("hold", 0.10)) and plan.stands(o) and pup.vel.length() > 1.0 and Vector2(plan.at[o].x - gp[0].x, plan.at[o].z - gp[0].z).length() > 0.62 * leg: plan.end = minf(plan.end, now)          # his body has gone on: from here he runs
	for f in 2:
		var a: int = L_LEG if f == 0 else R_LEG; var to := plan.at[f]; var q := plan.rot[f]
		if plan.stands(f) and p.act != Act.FALL and (not plan.floor_ or gp[0].y - pos.y > model.hip * 0.72):          # he turns on it: it goes round on its ball as far as hip and ankle ask for, and not all at once
			var yq := 2.0 * atan2(q.y, q.w); var lag := wrapf(yq - face_now, -PI, PI); var s_ := 1.0 if f == 0 else -1.0; var ok_ := (clampf(lag * s_, -0.45, 0.62) if trick_n >= 0 else clampf(lag * s_, -0.60, 0.95)) * s_
			pivot[f] = ok_ - lag if trick_n >= 0 else move_toward(pivot[f], ok_ - lag, dt * FbStepper.PIVOT)
			if absf(pivot[f]) > 0.001: var piv := to + q * Vector3(0, -ah, Gait.BALL); q = Quaternion(Vector3.UP, pivot[f]) * q; to = piv - q * Vector3(0, -ah, Gait.BALL)
		else: pivot[f] = 0.0
		if plan.stands(f):          # the heel comes up when his body has gone on
			var ball_ := to + q * Vector3(0, -ah, Gait.BALL); var more := 0.0
			while more < 0.9 and (to - gp[a]).length() > leg: more += 0.10; var q2 := q * Quaternion(Vector3.RIGHT, more); to = Gait._stand(ball_, q2, pos.y, ah); if (to - gp[a]).length() <= leg or more >= 0.9: q = q2
		else: var x := minf((q * Vector3(0, -ah, 0.20)).y, minf((q * Vector3(0, -ah, Gait.HEEL)).y, (q * Vector3(0, -ah, Gait.BALL)).y)); var fast := Vector2(to.x - foot_was[f].x, to.z - foot_was[f].z).length() if foot_was[f] != Vector3.INF else 0.0; to.y = maxf(to.y, pos.y - x + (0.004 if f == k and absf(now - plan.T) < 0.03 else lerpf(0.014, 0.034, smoothstep(0.03, 0.08, fast) * (smoothstep(0.03, 0.08, absf(now - plan.T)) if f == k else 1.0))))          # the faster, the higher over the floor
		if not plan.stands(f) and not (f == k and absf(now - plan.T) < 0.008): to = (FbFoot.behind(model, f, to, q, ball, c_d) if to.distance_to(ball) < 0.45 else to) if f == k and now > plan.T and now < plan.T + 0.25 and not plan.floor_ and not spec.has("roll") else FbFoot.out(model, f, to, q, ball, pos.y)
		if foot_was[f] != Vector3.INF:          # as fast as a leg can swing, whatever the plan says; also a foot that should stand already and is not there yet
			var go := to - (foot_was[f] as Vector3) - (pos - root_was); var most := dt * (LEG_KICK if f == k and plan.strike and absf(x_) < 0.17 else LEG_SWING + 1.6 * v.length()); if go.length() > most: to -= go.normalized() * (go.length() - most)
		if f == k and spec.has("rests"):          # out of a straight leg the solver does not know where the knee goes: over the toes (CR-187)
			var la := gp[a].distance_to(gp[a + 1]); var lb := gp[a + 1].distance_to(gp[a + 2]); var th := (gp[a + 1] - gp[a]).normalized().lerp((Vector3.DOWN * 0.6 + d * 0.8 + ks * 0.12).normalized(), smoothstep(-0.34, -0.10, x_)).normalized(); gp[a + 1] = gp[a] + th * la; gp[a + 2] = gp[a + 1] + Vector3.DOWN * lb
		_ik(a, to, 1.0, Vector3.DOWN); g[a + 2] = q; foot_last[f] = to; foot_pin[f] = Vector3.INF; foot_off[f] = Vector3.ZERO; foot_cool[f] = 0.0
	if plan.meets == "thigh": _knee_up(k, x_)
	since = 0.0 if p.air else since + dt; touch = false; gait.on = false; slide.on = false; steps.on = false; was_move = true; ride = -1.0; toe_w = [0.0, 0.0]; toe_w[k] = 1.0 if not plan.stands(k) else 0.0
	if fj.strike[k]: beside[k] = Vector3.INF
	if plan.floor_: fj.strike = [true, true]; beside = [Vector3.INF, Vector3.INF]

## Head, chest or, over his head, the foot goes to the ball: the whole body moves by what is lacking, and it moves like a body: what one action has asked for is let go of gradually in the next.
var met := Vector3.ZERO
var comes := Vector3.ZERO                    # how the ball came to his head
## Which side of his head the ball meets: the one that has to push it, seen from how it comes and where it goes. One that he only sends on goes over the top (CR-202).
func _brow() -> Vector3: return (c_d * 9.0 + Vector3.UP * (0.9 + 1.6 * maxf(c_d.dot(comes.normalized()), 0.0)) - comes).normalized()          # the more it goes on the way it came, the higher on his head
func _meet(k: int, x: float, pos: Vector3, dt: float) -> void:
	var hs := model.height / 1.85; var c := c_at if x <= 0.0 else ball; var by := Vector3.ZERO; var near := smoothstep(-0.20, -0.02, x) * (1.0 - smoothstep(0.02, 0.18, x))
	match plan.meets:
		"head":
			if x < -0.012 or comes == Vector3.ZERO: comes = ball_v
			var n := _brow(); by = c - n * (lerpf(0.112, 0.130, clampf(n.y, 0.0, 1.0)) * hs + FbPitch.R) - head_mid()
		"chest": var m := gp[2].lerp(gp[3], 0.45); var l := c - m; by = l.normalized() * (l.length() - 0.125 * hs - FbPitch.R)
		"thigh": var a: int = L_LEG if k == 0 else R_LEG; var l := c - gp[a]; var th := gp[a].distance_to(gp[a + 1]); var r := 0.078 * hs + FbPitch.R; by = l.normalized() * (l.length() - clampf(l.length(), Vector2(th * 0.55, r).length(), Vector2(th * 0.84, r).length()))
		"foot": near = smoothstep(-0.24, -0.01, x) * (1.0 - smoothstep(0.01, 0.24, x)); var h := gp[13 if k == 0 else 16]; by = c_at + c_off - (Vector3.UP * 0.92 + c_d * 0.36).normalized() * leg_len() * 0.93 - h
	var over_ := plan.meets == "foot"; var under := maxf(_brow().y, 0.0) if plan.meets == "head" else 0.0; by = by.limit_length(0.9 if over_ else (0.34 + 0.14 * under) * hs * hs) * near; if pos.y < 0.02 and not over_: by.y = minf(by.y, 0.05)
	met = met.move_toward(by, dt * (5.0 if over_ else (3.4 + 1.0 * under) * hs if plan.meets == "head" else 2.6)); if met.length_squared() > 1e-8: for i in NB: gp[i] += met
func head_mid() -> Vector3: return gp[4] + g[4] * Vector3(0, 0.095, 0.02) * model.height / 1.85
## The thigh takes the ball: it is laid under it, wherever along the thigh that is, and the shin hangs from the knee.
func _knee_up(k: int, x: float) -> void:
	var a: int = L_LEG if k == 0 else R_LEG; var near := smoothstep(-0.13, -0.01, x) * (1.0 - smoothstep(0.02, 0.12, x)); if near <= 0.0: return
	var c := c_at if x <= 0.0 else ball; var th := gp[a].distance_to(gp[a + 1]); var sh := gp[a + 1].distance_to(gp[a + 2]); var r := 0.078 * model.height / 1.85 + FbPitch.R
	var l := c - gp[a]; var e := l.normalized(); var along := sqrt(maxf(l.length_squared() - r * r, 0.0)); var under := Vector3.DOWN - e * Vector3.DOWN.dot(e); if under.length() < 0.15: return
	var t := atan2(r, maxf(along, th * 0.3)); var knee := gp[a] + (e * cos(t) + under.normalized() * sin(t)) * th; var foot_ := knee + (Vector3.DOWN - plan.fw * 0.30).normalized() * sh
	_ik(a, gp[a + 2].lerp(foot_, near), 1.0, Vector3.DOWN); foot_last[k] = gp[a + 2]

## An arm that the joints have turned to the other side of a limit goes there in a few pictures, not in one.
var arm_was: Array[Quaternion] = []
func _arms_calm(dt: float) -> void:
	var now_: Array[Quaternion] = []; var most := deg_to_rad(27.0) * dt * 60.0; var near := cos(minf(most, PI) * 0.5) + 1e-6          # nearly always it has turned less than that: seen from the product alone
	for a: int in [L_ARM, R_ARM]:
		for b in range(a, a + 4):
			var up := g[PAR[b]]; var q := (up.inverse() * g[b]).normalized(); var n := now_.size()
			if arm_was.size() > n and dt > 0.0 and absf(arm_was[n].dot(q)) < near: var by := arm_was[n].angle_to(q); if by > most: q = arm_was[n].slerp(q, most / by)
			now_.append(q); g[b] = (up * q).normalized(); gp[b] = gp[PAR[b]] + up * rest[b]
	arm_was = now_
## Stepper, slide and run each have their own idea of where the toes point. Between them a foot on the floor turns on its ball as fast as a man can, not in one picture; for more than a little turn he lifts it.
var toes_was := [INF, INF]
var toes_up := [0.0, 0.0]                    # m
var toes_off := [0.0, 0.0]                   # rad that it is still behind
var stride := 0.0                            # s that he has been in his running stride: that one needs no help
func _toes_calm(dt: float) -> void:
	stride = stride + dt if gait.on and not plan.on else 0.0
	for k in 2:          # who walks lifts a foot to turn it only while the other one stands: on one leg he turns on the ball of that foot
		var a: int = L_LEG if k == 0 else R_LEG; var f := a + 2; var want_up := 0.0
		if pup.act == Act.FALL or plan.on and (plan.floor_ or k == plan.kick and not plan.stands(k)): toes_was[k] = INF; toes_up[k] = 0.0; toes_off[k] = 0.0; continue          # it belongs to a kick
		var yaw := 2.0 * atan2(g[f].y, g[f].w)          # the turn about the vertical: it stays the same thing when the toes point down behind him
		if toes_was[k] != INF and dt > 0.0:
			var by := wrapf(yaw - (toes_was[k] as float), -PI, PI); var high: float = maxf(gp[f].y - place_l.y - model.ankle, toes_up[k]); var most := deg_to_rad(lerpf(4.5, 16.0, smoothstep(0.008, 0.030, high))) * dt * 60.0
			if absf(by) > 0.16 and stride < 0.25 and toes_up[1 - k] < 0.004 and gp[a + 2].y < place_l.y + model.ankle + 0.03 and (pup.vel.length() > 2.0 or gp[18 if k == 0 else 15].y < place_l.y + model.ankle + 0.025): want_up = 0.040 * smoothstep(0.12, 0.45, absf(by))
			var back := 0.0
			if gp[f].y < place_l.y + model.ankle + 0.05 and stride < 0.25: back = clampf(by, -most, most) - by
			else: back = (toes_off[k] as float) * exp(-dt * 25.0)          # in the air nothing holds it
			var to := (g[a + 1].inverse() * g[f]) * Vector3.BACK; var sd := 1.0 if k == 0 else -1.0; var r := atan2(to.x, to.z) * sd          # no further behind the shin than an ankle turns
			back = (clampf(r + back * sd, minf(r, -0.52), maxf(r, 0.70)) - r) * sd
			toes_off[k] = back; if absf(back) > 0.0005: g[f] = Quaternion(Vector3.UP, back) * g[f]; yaw += back
		toes_was[k] = yaw; toes_up[k] = move_toward(toes_up[k], want_up, dt * 0.75)
		if toes_up[k] > 0.0005: var q := g[f]; _ik(a, gp[f] + Vector3.UP * (toes_up[k] as float), 1.0, Vector3.DOWN); g[f] = q
## The runner and the plan keep the shoes out of the ball, but the foot has been turned since: looked at once more as it is drawn. Not for a foot that stands (it would slide) and not at the contact itself.
var kept_off := [false, false]               # the ball has moved this foot, and it is not back yet where the joints want it
func _shoes_out(dt: float) -> void:
	if dt <= 0.0 or pup.act == Act.FALL or plan.on and plan.floor_: kept_off = [false, false]; return
	for k in 2:
		var f := 15 if k == 0 else 18; var a: int = L_LEG if k == 0 else R_LEG; var stands_: bool = plan.stands(k) if plan.on else fg.down[k] or not gait.on
		if absf(now - plan.T) < 0.012 and plan.kick == k if plan.on else fg.hit.get("k", -1) == k and float(fg.hit.left) < 0.012: kept_off[k] = false; continue
		var to := gp[f]
		if not stands_ and to.distance_squared_to(ball) <= 0.20:
			if plan.on and k == plan.kick and now > plan.T and now < plan.T + 0.25 and not spec.has("roll"): to = FbFoot.behind(model, k, to, g[f], ball, c_d)
			elif not plan.on and fg.after.get("k", -1) == k: to = FbFoot.behind(model, k, to, g[f], ball, fg.after.d)
			to = FbFoot.out(model, k, to, g[f], ball, place_l.y)
		var from := (foot_was[k] as Vector3) + place_l - root_was if foot_was[k] != Vector3.INF else to
		if to.distance_squared_to(gp[f]) >= 1e-6: to = from + (to - from).limit_length(dt * (LEG_SWING + 1.5 * pup.vel.length()) if kept_off[k] else maxf(dt * LEG_SWING, gp[f].distance_to(from))); kept_off[k] = true
		elif not kept_off[k]: continue
		else:          # the ball has let go of it: it goes back as fast as a leg does, not in one picture
			var most := dt * (LEG_SWING + 1.5 * pup.vel.length()); var go := to - from
			if go.length() <= most: kept_off[k] = false; continue
			to = from + go.normalized() * most; to.y = maxf(to.y, place_l.y + model.ankle + 0.035)
		var q := g[f]; var down_ := to.y < gp[f].y - 0.002; _ik(a, to, 1.0, Vector3.DOWN); g[f] = q; if down_ and not pup.air: _level(k, place_l.y)
func _write(dt: float) -> void:
	_arms_calm(dt); _toes_calm(dt)
	if plan.on and dt > 0.0:          # the legs have been kept apart since the plan was made: still no foot faster than a leg can swing
		for k in 2:
			if plan.stands(k) or foot_was[k] == Vector3.INF: continue
			var a: int = L_LEG if k == 0 else R_LEG; var from := (foot_was[k] as Vector3) + place_l - root_was; var go := gp[a + 2] - from; var most := dt * (LEG_KICK + 0.8); if go.length() > most: var q := g[a + 2]; _ik(a, from + go.normalized() * most, 1.0, Vector3.DOWN); g[a + 2] = q
	if not pup.air: for k in 2: _level(k, place_l.y)          # the joints may have turned the ankle again
	if plan.on and dt > 0.0 and not pup.air and not plan.floor_:          # and pushed the toes down: a foot that travels does not scrape
		for k in 2:
			if plan.stands(k) or foot_was[k] == Vector3.INF or k == plan.kick and absf(now - plan.T) < 0.03: continue
			var a: int = L_LEG if k == 0 else R_LEG; var need := 0.024 * smoothstep(0.03, 0.06, Vector2(gp[a + 2].x - foot_was[k].x, gp[a + 2].z - foot_was[k].z).length()) * (smoothstep(0.03, 0.07, absf(now - plan.T)) if k == plan.kick else 1.0); var low := _lowest(k, g[a + 2]) + gp[a + 2].y - place_l.y
			if low < need: var q := g[a + 2]; _ik(a, gp[a + 2] + Vector3.UP * minf(need - low, dt * 1.6), 1.0, Vector3.DOWN); g[a + 2] = q
	_shoes_out(dt); _shoes_calm(pup, place_l, dt, 45.0 if plan.on else SHOE)          # a kick is the quickest thing a leg does
	super(dt)
	for k in 2: if toe_w[k] > 0.0: model.skel.set_bone_pose_rotation(19 + k, model.skel.get_bone_pose_rotation(19 + k).slerp(Quaternion.IDENTITY, toe_w[k]))
