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
	super(m); gait = fg; joints = fj; fg.model = m
	if ms == null: ms = MatchSim.new(); ms.owner = -1; ms.phase = MatchSim.Phase.LIVE; ms.bstate = MatchSim.B.PASS
func leg_len() -> float: return rest[14].length() + rest[15].length()
func fw3(f: float) -> Vector3: return Vector3(sin(f), 0, cos(f))

## The only call from the view. bp: the ball as it is drawn.
func show(sim: FbSim, p: FbPlayer, pos: Vector3, face: float, bp: Vector3, alpha: float, dt: float) -> void:
	if pup.data.is_empty(): pup.setup(p.id, p.team, p.data)
	pup.pos = p.pos; pup.y = p.y; pup.vy = p.vy; pup.air = p.air; pup.vel = p.vel; pup.face = p.face; pup.stance = p.stance; pup.act = PlayerSim.Act.NONE; pup.info = {}
	ms.tick = sim.tick; now = (sim.tick - 1 + alpha) * FbPitch.TICK; ball = bp; ball_v = sim.ball.vel
	for k in 2: var f := 15 if k == 0 else 18; if foot_was[k] != Vector3.INF and dt > 0.0: foot_v[k] = (gp[f] - (foot_was[k] as Vector3)) / dt
	for k in 2: foot_was[k] = gp[15 if k == 0 else 18] if gp[15] != Vector3.ZERO else Vector3.INF; foot_q[k] = g[15 if k == 0 else 18]
	_learn(sim, p, pos, face)
	update(ms, pup, pos, face, _gaze(p, pos, face), alpha, dt)

## Where he looks: at the ball, but a man who runs with it looks up between two touches.
func _gaze(p: FbPlayer, pos: Vector3, face: float) -> Vector3:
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
	if p.act != FbPlayer.Act.NONE and (p.act != act_l or (sim.tick - p.t) * FbPitch.TICK > act_t0 + 0.02): act_l = p.act; act_t0 = (sim.tick - p.t) * FbPitch.TICK; _start(sim, p, pos, face)
	elif p.act == FbPlayer.Act.NONE: act_l = -1
	if plan.on and now >= plan.end: plan.on = false
	if not plan.on and p.act == FbPlayer.Act.NONE and touches.size() and not gait.on:          # too slow or too much across for a runner's touch: he stands on one foot and plays it with the other
		var e := touches[0]; var left: float = (e.t as float) - now; var sp := p.vel.length()
		if left > 0.03 and left < 0.22 and (sp < 0.9 or p.vel.dot(p.fwd()) < 0.62 * sp): _kick_at(FbMoves.KICK.tap, e.t, e.k, e.at, e.dir, clampf(p.vel.length() / 2.0, 0.0, 1.0), pos, face, _part(e, face))

func _start(sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	var q := p.info
	match p.act:
		FbPlayer.Act.PASS: _kick("pass", sim, p, pos, face)
		FbPlayer.Act.SHOT: _kick("shot", sim, p, pos, face)

## A plan for a kick: q.foot meets the ball at q.at in tick q.hit.
func _kick(name: String, sim: FbSim, p: FbPlayer, pos: Vector3, face: float) -> void:
	var q := p.info; var dir: Vector3 = q.get("dir", fw3(face)); dir.y = 0.0; dir = dir.normalized() if dir.length() > 0.1 else fw3(face)
	_kick_at(FbMoves.KICK[name], act_t0 + float(q.hit) * FbPitch.TICK, 1 if q.foot > 0 else 0, q.at, dir, q.get("power", 0.7), pos, face)
func _kick_at(s: Dictionary, t: float, k: int, at: Vector3, d: Vector3, power: float, pos: Vector3, face: float, part_ := "") -> void:
	var sg := 1.0 if k == 1 else -1.0; var L := leg_len(); var hs := model.height / 1.85; var v := Vector3(pup.vel.x, 0, pup.vel.y); var ks := Vector3(-d.z, 0, d.x) * sg; var o := 1 - k; var fl := pos.y; var ah := model.ankle
	var by: String = part_ if part_ != "" else s.foot; spec = s; c_at = at; c_d = d; var cq := FbFoot.turn(by, k, d); c_off = FbFoot.ankle(model, by, k, cq, at, d, fl) - at
	var V: float = lerpf(s.v[0], s.v[1], power); var th := t - now; var off_ := now; var here: Array[Vector3] = [_drawn(0), _drawn(1)]
	plan.begin(now, t, t + (s.tl as float) + 0.03, k, sg); plan.body = s.body; plan.fade = [clampf(th * 0.55, 0.05, 0.12), 0.20]; plan.strike = V > 9.0
	# the foot he stands on goes down beside the ball
	var rt_ := FbPlan._root(pos, v, t - now); var lead := minf(s.lead, th * 0.45); var tp := t - lead; var put := at - ks * (s.plant[0] as float) * hs + d * (s.plant[1] as float) * hs; put.y = fl + ah
	var up: bool = here[o].y > fl + ah + 0.03; var way := Vector2(put.x - here[o].x, put.z - here[o].z).length(); var oq := Quaternion(Vector3.UP, atan2(d.x, d.z) + sg * 0.10)
	var stay: bool = way < (s.get("near", 0.09) as float) or s.has("near") and Vector2(rt_.x - here[o].x, rt_.z - here[o].z).length() < 0.36
	if stay and not up: plan.add(o, FbPlan.key(now, here[o], foot_q[o], true, Vector3.ZERO, true)); tp = now
	else:
		var most := (7.0 + 1.6 * v.length()) * (tp - now) * 0.72 + v.length() * (tp - now); var go := put - here[o]; go.y = 0.0
		if go.length() > most: put = here[o] + go.normalized() * most; put.y = fl + ah
		plan.add(o, FbPlan.key(now, here[o] - pos, foot_q[o], false, (foot_v[o] as Vector3) - v if up else -v + Vector3(0, 0.8, 0))); plan.add(o, FbPlan.key(tp, put, oq, true, Vector3(0, -0.4, 0), true))
	# the other one is drawn back, goes through the ball and on
	var c := at + c_off; var bk: Vector3 = ks * (s.back[0] as float) * L + Vector3.UP * (s.back[1] as float) * L + d * (s.back[2] as float) * L; bk.y += 0.0
	var dist := (c - rt_ - bk).length(); var tb := clampf(2.0 * dist / V, 0.055, th * 0.55); var kup: bool = here[k].y > fl + ah + 0.03
	off_ = now if kup or tp <= now else lerpf(now, tp, 0.55 if v.length() < 1.5 else 0.0)          # who stands does not take both feet off the floor
	if off_ > now + 0.02: plan.add(k, FbPlan.key(now, here[k], foot_q[k], true, Vector3.ZERO, true)); plan.add(k, FbPlan.key(off_, here[k], foot_q[k], true, Vector3(0, 0.5, 0)))
	else: plan.add(k, FbPlan.key(now, here[k] - pos, foot_q[k], false, (foot_v[k] as Vector3) - v if kup else -v))
	if t - tb > off_ + 0.03: plan.add(k, FbPlan.key(t - tb, bk, FbMoves.turn(d, sg, s.back_q)))
	var hitk := FbPlan.key(t, c, cq, true, d * V); hitk.ball = true; plan.add(k, hitk)
	var go_: Vector3 = ks * (s.go[0] as float) * L + Vector3.UP * (s.go[1] as float) * L + d * (s.go[2] as float) * L; plan.add(k, FbPlan.key(t + (s.tf as float), go_, FbMoves.turn(d, sg, s.go_q)))
	plan.add(k, FbPlan.key(t + (s.tl as float), ks * (s.land[0] as float) * L + Vector3.UP * ah + d * (s.land[1] as float) * L, Quaternion(Vector3.UP, atan2(d.x, d.z) - sg * 0.12), false, Vector3.ZERO))
func _drawn(k: int) -> Vector3: return foot_was[k] if foot_was[k] != Vector3.INF else gp[15 if k == 0 else 18]

# ---------------------------------------------------------------- body
func _fk(pos: Vector3, face: float) -> void:
	var t := tip; tip *= 1.0 - 0.7 * pw; super(pos, face); tip = t
func _body(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, gaze: Vector3, dt: float, has: bool) -> void:
	super(m, p, pos, face, gaze, dt, has)
	pw = plan.weight(now); if pw <= 0.0: return
	bv = plan.pose_at(now); if bv.is_empty(): pw = 0.0; return
	var s := plan.side; var pel := _tpr(-s * bv[0], bv[1], -s * bv[2]); var che := _tpr(-s * bv[6], bv[7], -s * bv[8])
	pose[0] = pose[0].slerp(pel, pw); var sp := pose[1] * pose[2]; var to := sp.slerp(pose[0].inverse() * che, pw); var half := Quaternion.IDENTITY.slerp(to, 0.5); pose[1] = pose[1].slerp(half, pw); pose[2] = pose[1].inverse() * to
	var aw := pw * smoothstep(0.0, 0.16, now - plan.start)
	for k in 2:
		var j := 9 if (k == 1) == (s > 0.0) else 12; var a := L_ARM if k == 0 else R_ARM; var sg := 1.0 if k == 0 else -1.0
		pose[a] = pose[a].slerp(Quaternion.IDENTITY, aw * 0.7); pose[a + 1] = pose[a + 1].slerp(Quaternion(Vector3.RIGHT, -(bv[j + 1] as float)) * Quaternion(Vector3.BACK, sg * ((bv[j] as float) - PI * 0.5)), aw); pose[a + 2] = pose[a + 2].slerp(Quaternion(Vector3.UP, -sg * (bv[j + 2] as float)), aw)
static func _tpr(y: float, p: float, r: float) -> Quaternion: return Quaternion(Vector3.UP, y) * Quaternion(Vector3.BACK, r) * Quaternion(Vector3.RIGHT, p)

# ---------------------------------------------------------------- feet
func _feet(p: PlayerSim, pos: Vector3, dt: float) -> void:
	fj.strike = [false, false]; fg.hit = {}; fg.bp = ball
	if plan.on: fg.after = {}; _planned(p, pos, dt); return
	shift = shift.lerp(Vector3.ZERO, 1.0 - exp(-dt * 10.0)); if shift.length() > 0.002: for i in NB: gp[i] += shift
	var sp := p.vel.length()
	if touches.size() and sp > 0.9 and p.vel.dot(p.fwd()) > 0.75 * sp:          # a walk with the ball is a slow run, foot for foot, not a row of single steps
		if sp < 1.34: p.vel *= 1.34 / sp; sp = 1.34
		if steps.on: steps.on = false; was_move = true
	if touches.size() and gait.on:
		var nx: Dictionary = touches[0]
		if now > (nx.t as float) + 0.004 and touches.size() > 1: nx = touches[1]
		fg.lock(phase, sp, model.height, nx.k, (nx.t as float) - now, dt); _touch(nx, pos)
	else: fg.loose(dt)
	var ran := gait.on; super(p, pos, dt)
	if gait.on and not ran: key = "start"          # the clips go on from another place: the pose is carried over
	if not gait.on: fg.after = {}
	toe_w = [0.0, 0.0]; if not fg.hit.is_empty(): toe_w[fg.hit.k] = smoothstep(FbGait.LEAD, 0.05, fg.hit.left)
	elif not fg.after.is_empty(): toe_w[fg.after.k] = 1.0 - smoothstep(0.0, 0.7, fg.after.t / fg.after.len)
## The part of the foot for a ball that goes this way.
func _part(e: Dictionary, face: float) -> String:
	var a := wrapf(atan2(e.dir.x, e.dir.z) - face, -PI, PI) * (-1.0 if e.k == 1 else 1.0); return "outside" if a > 0.55 else "inside" if a < -0.55 else "push" if pup.vel.length() > 2.2 else "tap"          # above zero: to the side of this foot
## A touch inside the stride: which part of the foot, where the ankle is then.
func _touch(e: Dictionary, pos: Vector3) -> void:
	var left: float = (e.t as float) - now; if left > FbGait.LEAD or left < -0.02: return
	if not e.has("off"):
		e["kind"] = _part(e, face_now); e["q"] = FbFoot.turn(e.kind, e.k, e.dir); e["off"] = FbFoot.ankle(model, e.kind, e.k, e.q, e.at, e.dir, pos.y) - (e.at as Vector3)
	fg.hit = {"k": e.k, "out": Vector2(ball_v.x, ball_v.z).length() if left < 0.004 else 9.0, "d": e.dir, "left": left, "at": (e.at as Vector3) + (e.off as Vector3), "q": e.q, "v": (e.dir as Vector3) * (pup.vel.length() * 1.25 + 0.8)}

func _planned(p: PlayerSim, pos: Vector3, dt: float) -> void:
	var v := Vector3(p.vel.x, 0, p.vel.y); var k := plan.kick; var o := 1 - k; fj.strike[k] = plan.strike and now > plan.T - 0.16 and now < plan.T + 0.14
	plan.follow(now, pos, v); var w := smoothstep(0.0, 1.0, pw); var ah := model.ankle; var leg := leg_len() * 0.985
	var d := c_d; var ks := Vector3(-d.z, 0, d.x) * plan.side
	# the hips go over the foot he stands on
	var want := Vector3.ZERO
	if bv.size(): want = ks * (bv[3] as float) + d * (bv[5] as float)
	if plan.stands(o): var gap := plan.at[o] - gp[13 if o == 0 else 16]; want += ks * clampf(gap.dot(ks) + 0.02, -0.16, 0.10) * 0.8 + d * clampf(gap.dot(d) - lerpf(0.10, -0.03, smoothstep(0.0, 0.14, now - plan.T)), 0.0, 0.36) * smoothstep(0.22, 0.04, plan.T - now)
	shift += ((want * w - shift) * (1.0 - exp(-dt * 22.0))).limit_length(dt * 2.0); for i in NB: gp[i] += shift
	var hip_y: float = pos.y + model.hip * (0.945 - (bv[4] as float if bv.size() else 0.05)); hip_y = lerpf(pos.y + hip_seen, hip_y, w) if not p.air else hip_y
	for f in 2:
		if not plan.stands(f) and not (f == k and absf(now - plan.T) < 0.03): continue
		var j: int = 13 if f == 0 else 16; var side_ := Vector2(plan.at[f].x - gp[j].x, plan.at[f].z - gp[j].z).length(); hip_y = minf(hip_y, plan.at[f].y + sqrt(maxf(leg * leg - side_ * side_, 0.16)) + gp[0].y - gp[j].y)
	hip_y = maxf(hip_y, pos.y + model.hip * 0.62); foot.hip = lerpf(foot.hip if foot.hip > 0.0 and was_move else hip_seen, hip_y - pos.y, 1.0 - exp(-dt * 26.0)); var dy := pos.y + foot.hip - gp[0].y; for i in NB: gp[i].y += dy
	for f in 2:
		var a: int = L_LEG if f == 0 else R_LEG; var to := plan.at[f]; var q := plan.rot[f]
		if plan.stands(f):          # the heel comes up when his body has gone on
			var ball_ := to + q * Vector3(0, -ah, Gait.BALL); var more := 0.0
			while more < 0.9 and (to - gp[a]).length() > leg: more += 0.10; var q2 := q * Quaternion(Vector3.RIGHT, more); to = Gait._stand(ball_, q2, pos.y, ah); if (to - gp[a]).length() <= leg or more >= 0.9: q = q2
		else: var x := minf((q * Vector3(0, -ah, 0.20)).y, minf((q * Vector3(0, -ah, Gait.HEEL)).y, (q * Vector3(0, -ah, Gait.BALL)).y)); to.y = maxf(to.y, pos.y - x + 0.004)
		if not plan.stands(f) and not (f == k and absf(now - plan.T) < 0.008): to = FbFoot.behind(model, f, to, q, ball, c_d) if f == k and now > plan.T and now < plan.T + 0.25 else FbFoot.out(model, f, to, q, ball, pos.y)
		_ik(a, to, 1.0, Vector3.DOWN); g[a + 2] = q; foot_last[f] = to; foot_pin[f] = Vector3.INF; foot_off[f] = Vector3.ZERO; foot_cool[f] = 0.0
	gait.on = false; slide.on = false; steps.on = false; was_move = true; ride = -1.0; toe_w = [0.0, 0.0]; toe_w[k] = 1.0 if not plan.stands(k) else 0.0
	if fj.strike[k]: beside[k] = Vector3.INF

func _write(dt: float) -> void:
	super(dt)
	for k in 2: if toe_w[k] > 0.0: model.skel.set_bone_pose_rotation(19 + k, model.skel.get_bone_pose_rotation(19 + k).slerp(Quaternion.IDENTITY, toe_w[k]))
