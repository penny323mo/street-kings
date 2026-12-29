class_name Animator
extends RefCounted
## Turns simulation state into a skeleton pose. Reads the sim, never writes to it.
const Act = PlayerSim.Act
const NB := 19
const PAR: Array[int] = [-1, 0, 1, 2, 3, 2, 5, 6, 7, 2, 9, 10, 11, 0, 13, 14, 0, 16, 17]
const L_ARM := 5
const R_ARM := 9
const L_LEG := 13
const R_LEG := 16
const SWAP := {Act.CROSS: "cross", Act.BEHIND: "behind", Act.SPIN: "whirl"}      # clips laid over the trunk and arms
var model: CharModel
var sty: Dictionary = Style.OF.lok
var pose: Array[Quaternion] = []
var last: Array[Quaternion] = []            # pose shown on the previous frame
var off: Array[Quaternion] = []             # inertial offset that decays after a cut
var last_hips := Vector3.ZERO
var off_hips := Vector3.ZERO
var decay := 0.0
var hips := Vector3.ZERO
var rest: Array[Vector3] = []
var g: Array[Quaternion] = []
var gp: Array[Vector3] = []
var phase := 0.0
var key := ""
var idle_t := 0.0
var ik_w := [0.0, 0.0]                      # left, right arm weight, smoothed
var ik_t := [Vector3.ZERO, Vector3.ZERO]
var ik_n := [Vector3.DOWN, Vector3.DOWN]
var ik_f := [Vector3.FORWARD, Vector3.FORWARD]
var look := Vector2.ZERO
var land_from := {}                         # clip that continues after landing
var curl := [0.0, 0.0]
var tail_v := Vector3.ZERO
var tail_p := Vector3.ZERO
var crouch := 0.0
var lean_s := Vector2.ZERO
var vel_s := Vector2.ZERO
var foot_pin := [Vector3.INF, Vector3.INF]
var foot_off := [Vector3.ZERO, Vector3.ZERO]
var foot_cool := [0.0, 0.0]
var stretch := Vector3.ZERO                 # extra body travel so the hand really gets to the ball or the rim
var elbow := [Vector3.ZERO, Vector3.ZERO]
var elbow_v := [Vector3.ZERO, Vector3.ZERO]  # shoulder to elbow, last shown
var elbow_u := [Vector3.ZERO, Vector3.ZERO]  # shoulder to hand when elbow was stored
var fdt := 0.016
var foot_last := [Vector3.INF, Vector3.INF]
var foot_lift := [0.0, 0.0]
var twist := 0.0                            # turn of the chest towards a ball that is coming, in rad
var claim := 0.0                            # 0..1: a loose ball is about to be in reach
var scoop := 0.0                            # 0 upright, 1 bent down to a ball on the floor
var own_t := 9.0                            # seconds since this player got the ball
var hold_t := 1.0                           # seconds since the dribble was picked up
var drib := 1                              # the hand that dribbled last
var hang_n := 0.0                           # ticks this dunk hangs on the rim
var dunk_t := 0.0                           # dunk clock that keeps running while the simulation holds the player on the rim
const HANG := Vector3(0.55, -0.85, -0.15)   # down and out, where a real elbow hangs
var round_ := false                          # a pass behind the back: the elbow has to be out and back in a quarter of a second
var pole := [HANG, HANG]                    # where each elbow points (outwards, up, forwards): over the head it goes out, behind the back it trails
var floor_s := 0.0                          # vertical shift that keeps the lower sole on the ground
const FINISH := [Act.SHOT, Act.LAYUP, Act.DUNK]          # their clips bend the knees themselves: nothing left over from the dribble is added (CR-029 D3)
var low_s := 0.0                            # extra bend of the knees when a low dribble is out of reach
var face_l := INF                           # body yaw of the previous frame
var al := 0.0                               # part of the current tick already shown
var ov: Array[Quaternion] = []              # trunk and arms of a hand change, laid over the running legs
var mv_c := ""
var mv_t := 0.0
var mv_w := 0.0

## He has scored: a gesture of his own while play is dead, over whatever his legs do (CR-087 FS-06). Only drawn; the match knows nothing of it.
const JOY := 1.7                             # s
var joy := 0.0
func rejoice() -> void: joy = JOY
## A friend comes by and holds out his hand (CR-201): {k: which hand, at: where the palms meet, to: the way to him, w: how far the arm is up, eyes: his face}. Fives sets it.
var five := {}
func palm(k: int) -> Vector3: return wrist_at(k) + (ik_f[k] as Vector3) * 0.085 * model.height / 1.85
func wrist_at(k: int) -> Vector3: return gp[(L_ARM if k == 0 else R_ARM) + 3]
func _init(m: CharModel) -> void:
	model = m; ClipLib.ready()
	for i in m.head.rest.size(): rest.append(Vector3(m.head.rest[i][0], m.head.rest[i][1], m.head.rest[i][2]))
	for i in NB: pose.append(Quaternion.IDENTITY); last.append(Quaternion.IDENTITY); off.append(Quaternion.IDENTITY); g.append(Quaternion.IDENTITY); ov.append(Quaternion.IDENTITY); gp.append(Vector3.ZERO)

# ---------------------------------------------------------------- clips
func _mix(list: Array) -> void:                          # [[name, u, w], ...]
	var tot := 0.0
	for e in list: tot += e[2]
	var h := Vector3.ZERO; var first := true
	for e in list:
		if e[2] < 0.01: continue
		h = ClipLib.add(pose, h, ClipLib.clips[e[0]], e[1], e[2] / tot, first); first = false
	for i in NB: pose[i] = pose[i].normalized()
	hips = h * model.hip

func _loco(p: PlayerSim, v2: Vector2, dt: float, has: bool) -> String:
	vel_s = vel_s.lerp(v2, 1.0 - exp(-dt * 14.0))
	var sp := vel_s.length()
	var f := vel_s.dot(p.fwd()); var r := vel_s.dot(p.right())
	idle_t += dt * sty.beat
	var low := 0.3 if p.hands_up else 1.0 if (p.stance or p.act == Act.STEAL) and not has or p.screening else (0.6 if (has or taking) and sp < 2.5 else 0.0)
	if p.stance: low *= 1.0 - 0.85 * smoothstep(1.0, 3.0, f)          # he runs after a man standing up: only sideways and backwards does he stay down (CR-046)
	var tall_: bool = p.act == Act.PASS and p.info.get("st", "") == "over"          # nobody throws over his head from a crouch (CR-047)
	if tall_: low = 0.0
	crouch = lerpf(crouch, low, 1.0 - exp(-dt * (16.0 if tall_ else 9.0)))
	var mv := smoothstep(0.15, 0.9, sp)
	var list := []; tall = 0.0
	if mv < 1.0:
		list.append(["low", idle_t / 1.7 + p.id * 0.17, (1.0 - mv) * crouch])
		list.append([sty.idle, idle_t / 2.6 + p.id * 0.31, (1.0 - mv) * (1.0 - crouch)])
	if mv > 0.0:
		var side := absf(r) / maxf(sp, 0.01); var back := clampf(-f / maxf(sp, 0.01), 0.0, 1.0); var fw := clampf(f / maxf(sp, 0.01), 0.0, 1.0)
		var sw := side * side; var rest_ := maxf(1.0 - sw, 0.0)
		var sn := "r" if r > 0.0 else "l"
		var fast := smoothstep(1.6, 2.8, sp); tall = mv * rest_
		var lat := sw * mv
		list.append(["slide_" + sn, phase, lat * maxf(fast, crouch)]); list.append(["walk_" + sn, phase, lat * (1.0 - maxf(fast, crouch))])
		if f >= 0.0:
			var jog := smoothstep(1.4, 2.8, sp); var run := smoothstep(3.6, 5.2, sp)
			list.append(["walk", phase, rest_ * mv * (1.0 - jog)]); list.append(["jog", phase, rest_ * mv * jog * (1.0 - run)]); list.append(["run", phase, rest_ * mv * run])
		else: list.append(["walk_b", phase, rest_ * mv])
		if back + fw < 0.0: pass
	# one shared gait phase whose rate follows the ground speed
	var stride := 0.0; var tw := 0.0
	for e in list:
		var c: ClipLib.Clip = ClipLib.clips[e[0]]
		if c.speed > 0.0: stride += e[2] * c.speed * c.dur * model.hip; tw += e[2]
	rested = 0.0 if foot.on else move_toward(rested, 1.0, dt * 1.4)          # straight out of a dribble move he stays low, a shot may follow
	var hard := smoothstep(0.10, 0.34, tip.dot(p.vel) / maxf(sp, 0.01)); gait.quick = move_toward(gait.quick, hard, dt * (8.0 if hard > gait.quick else QUICK_OFF))          # the steps grow longer over the next few, a foot already down is not left waiting
	if gait.on: phase = fposmod(phase + gait.pace(sp, model.height) * 0.5 * dt, 1.0)
	elif slide.on: phase = fposmod(phase + Slide.rate(sp, absf(r) / maxf(sp, 0.01), model.height) * 0.5 * dt, 1.0)
	elif tw > 0.0: phase = fposmod(phase + sp * dt / clampf(stride / tw, 0.4, 6.0), 1.0)
	_mix(list)
	return "loco"

## Crossover, behind the back and spin: the trunk and both arms play the hand change while the legs keep the stride or the recorded pivot.
func _hand_change(p: PlayerSim, dt: float, has: bool) -> void:
	if SWAP.has(p.act) and p.info.has("f0"):
		mv_c = SWAP[p.act] + ("_l" if p.info.side < 0.0 else "_r"); mv_t = p.t + al
	else: mv_t += dt * 60.0
	if mv_c == "": return
	var c: ClipLib.Clip = ClipLib.clips[mv_c]; var u := mv_t / (c.dur * 60.0)
	var stay: bool = has and u < c.marks.catch and (p.act == Act.NONE or SWAP.has(p.act) or p.info.get("wait", false))          # the arm finishes its way round while the next move waits
	mv_w = move_toward(mv_w, 1.0 if stay else 0.0, dt * (9.0 if stay else 5.0))
	if mv_w <= 0.0: return
	ClipLib.add(ov, Vector3.ZERO, c, u, 1.0, true); var w := smoothstep(0.0, 1.0, mv_w)
	for i in range(1, L_LEG): pose[i] = pose[i].slerp(ov[i].normalized(), w)

static func _warp(t: float, ev: Array) -> float:         # piecewise linear: [[tick, u], ...]
	if t <= ev[0][0]: return ev[0][1]
	for i in ev.size() - 1:
		if t <= ev[i + 1][0]: return lerpf(ev[i][1], ev[i + 1][1], (t - ev[i][0]) / maxf(ev[i + 1][0] - ev[i][0], 0.001))
	return ev[-1][1]

static func _air(h: float) -> float: return 2.0 * sqrt(2.0 * h / Court.G) * 60.0

func _action(p: PlayerSim, t: float) -> String:
	var q := p.info
	if q.get("wait", false) and foot.on: _mix([["low", idle_t / 1.7, 1.0]]); return "move"          # between two moves of a chain he stays low
	if q.get("wait", false): return ""
	match p.act:
		Act.SHOT:
			var m: Dictionary = ClipLib.clips.shot.marks; var rel: float = q.get("rel", Moves.ideal(p)); var land := 12.0 + _air(0.20 + 0.30 * p.jump_h)
			land_from = {"c": "shot", "ev": [[0, 0.05], [6, m.set], [12, m.takeoff], [maxf(rel, 16), m.release], [land, m.land], [land + 14, 0.95]], "t": t}
		Act.DUNK:
			var c: String = ("dunk2" if q.get("two", false) else "dunk1") + ("_l" if q.side < 0.0 else "_r"); var m: Dictionary = ClipLib.clips[c].marks
			if t < q.slam: hang_n = 0.0
			if q.has("hang"): hang_n = maxf(hang_n, q.hang)
			dunk_t = q.slam + 1.0 + hang_n - q.hang + al if q.has("hang") else t + hang_n          # the ball leaves one tick after the slam, then the hang begins
			var off_: float = q.slam + (hang_n if hang_n > 0.0 else 13.0); var land: float = maxf(q.takeoff + _air(q.h) + hang_n, off_ + 5.0)
			if p.air and q.get("lost", false):                # from the rim he falls from rest: the feet arrive when the body does
				var vy := 0.0 if q.has("hang") else p.vy; land = maxf(dunk_t + float(q.get("hang", 0)) + (vy + sqrt(vy * vy + 2.0 * Court.G * maxf(p.y, 0.0))) / Court.G * 60.0, off_ + 5.0)
			land_from = {"c": c, "ev": [[0, m.plant - (q.takeoff - 7) / 60.0 / ClipLib.clips[c].dur], [q.takeoff - 7, m.plant], [q.takeoff, m.takeoff], [q.slam - 12, m.cock], [q.slam, m.slam], [off_, m.drop], [land, m.land], [land + 18, 0.98]], "t": dunk_t}
		Act.LAYUP:
			var m: Dictionary = ClipLib.clips.layup.marks; var up: float = q.get("rel", 30); var land: float = q.takeoff + _air(q.h)
			var ev := [[0, m.plant - minf(0.07, (q.takeoff - 7) * 0.0105)], [q.takeoff - 7, m.plant], [q.takeoff, m.takeoff], [up, m.release], [maxf(land, up + 5), m.land], [maxf(land, up + 5) + 20, 0.95]]
			if q.has("ct"):                                    # the arm folds, passes under the block and goes up again
				var part := lerpf(m.takeoff, m.release, 0.30); ev = [[q.takeoff, m.takeoff], [q.ct, lerpf(m.takeoff, m.release, 0.8)], [lerpf(q.ct, up, 0.45), part], [up, m.release], [up + 6, lerpf(m.release, m.land, 0.6)], [maxf(land, up + 9), m.land], [maxf(land, up + 9) + 20, 0.95]]
			land_from = {"c": "layup", "ev": ev, "t": t}
		Act.BLOCK, Act.REBOUND:
			var m: Dictionary = ClipLib.clips.jump.marks; var up := float(PlayerSim.LOAD); var land := up + _air(p.hop_h())
			land_from = {"c": "jump", "ev": [[0, 0.08], [up * 0.40, m.set], [up, m.takeoff], [up + (land - up) * 0.5, m.top], [land, m.land], [land + 18, 0.98]], "t": t}
		Act.CATCH:
			if not p.air or q.get("st", "") != "jump": return ""
			var m: Dictionary = ClipLib.clips.jump.marks; var land := _air(0.14)
			land_from = {"c": "jump", "ev": [[0, lerpf(m.set, m.takeoff, 0.6)], [land * 0.5, lerpf(m.takeoff, m.top, 0.7)], [land, m.land], [land + 18, 0.98]], "t": t}
		Act.LAND:
			if land_from.is_empty(): return ""
			var ev: Array = land_from.ev
			_mix([[land_from.c, _warp(ev[-2][0] + t * 0.9, ev), 1.0]]); return land_from.c
		Act.SPIN: var c := "spin_l" if q.get("side", 1.0) < 0.0 else "spin_r"; _mix([[c, _warp(t, [[0, 0.03], [12, 0.40], [18, 0.60], [23, 0.71], [30, 0.90]]), 1.0]]); return c       # the recorded pivot step is quicker than its neighbours; even it out
		Act.PUMP: var m: Dictionary = ClipLib.clips.fake.marks; _mix([["fake", _warp(t, [[0, 0.05], [9, m.up], [20, m.down], [26, 0.95]]), 1.0]]); return "fake"
		Act.CROSS, Act.LEGS, Act.BEHIND, Act.INOUT, Act.HESI, Act.HOP, Act.STEPBACK, Act.SIDE, Act.BULL, Act.POST: _mix([["low", idle_t / 1.7, 1.0]]); return "move"       # legs and trunk: footwork.gd
		Act.STUMBLE: _mix([["stumble", clampf(t / 60.0 / 1.33 * 1.18, 0.0, 1.0), 1.0]]); return "stumble"
		Act.FALL: _mix([["stumble", clampf(t / 60.0 / 1.33 * 1.6, 0.0, 0.55), 1.0]]); return "fall"
		Act.CELEBRATE:
			_mix([["wave", 0.5 - 0.5 * cos(minf(t, 1e5) / 60.0 * 1.1), 0.75], ["idle", t / 160.0, 0.25]]); return "wave"
		_: return ""
	_mix([[land_from.c, _warp(land_from.t, land_from.ev), 1.0]])
	return land_from.c + ("+ct" if q.has("ct") else "") + ("+euro" if q.has("euro") else "")          # the clip clock jumps when either begins: a new name lets the pose blend over it

# ---------------------------------------------------------------- frame
## pos is the interpolated root, face the interpolated yaw; ball is the interpolated ball centre.
func update(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, alpha: float, dt: float) -> void:
	var has: bool = m.owner == p.id; keeps_foot = has and m.phase == MatchSim.Phase.LIVE and (m.bstate == MatchSim.B.HELD or m.bstate == MatchSim.B.DRIBBLE and m.db.get("first", false) and not m.db.air) and p.act in [Act.NONE, Act.CATCH, Act.PUMP, Act.PASS]
	sty = Style.of(p.data.get("look", p.data.id))
	var t := p.t + alpha; al = alpha
	var k := _action(p, t) if p.act != Act.NONE else ""
	if k == "": k = _loco(p, p.vel, dt, has)
	else: vel_s = p.vel
	foot.follow(p, alpha, dt); _hand_change(p, dt, has)
	if k != key:                                         # carry the visible pose over the cut
		if key != "":
			for i in NB: off[i] = (last[i] * pose[i].inverse()).normalized()
			off_hips = last_hips - hips; decay = 1.0
		key = k
	if decay > 0.001:
		decay = maxf(decay - dt / (0.11 if p.act in [Act.BLOCK, Act.REBOUND] else 0.22), 0.0); var w := smoothstep(0.0, 1.0, decay)
		for i in NB: pose[i] = Quaternion.IDENTITY.slerp(off[i], w) * pose[i]
		hips += off_hips * w
	for i in NB: last[i] = pose[i]
	last_hips = hips
	_weigh(m, p, face, dt - weighed, has); weighed = 0.0; _body(m, p, pos, face, ball, dt, has)
	face_now = face; _fk(pos, face)
	fdt = dt; stretch *= exp(-dt * (2.0 if has and p.air else 9.0))
	for i in NB: gp[i] += stretch
	_feet(p, pos, dt); _apart(p, dt); _legs(p, pos); _calm_hips(pos, dt)
	hip_seen = gp[0].y - pos.y; _arms(m, p, pos, face, ball, dt, has)
	hips_at = gp[0] - pos; hips_pos = pos
	for i in 2: holds[i] = has and ik_w[i] > 0.85 and (m.bstate != MatchSim.B.DRIBBLE or gp[8 if i == 0 else 12].distance_to(ball) < 0.34)
	for i in 2: joints.easy[i] = 0.0 if holds[i] else roll_w[i]
	joints.turn_most = 1.22 if p.act == Act.STEAL else Joints.TURN
	joints.top = 13.5 if p.act in [Act.PASS, Act.CATCH, Act.BLOCK, Act.LAND] or p.act == Act.SHOT and p.t < 6 else 7.8 if p.act == Act.LAYUP else 8.4; joints.front = move_toward(joints.front, 0.06 if p.act == Act.REBOUND else -0.03, dt * 1.5); joints.solve(self, dt, holds); _clear(p, pos)
	var deep := joints.ball_in(ball) if has else -0.04          # a man with the ball at his chest stands up behind it
	upright = clampf(upright + minf(deep * 170.0, 9.0) * dt, 0.0, 0.95) if deep > 0.0 else upright * exp(-dt * (6.0 if not has else 2.0 if deep <= -0.039 else 0.0))
	if not p.air and p.act != Act.FALL: var bow := asin(clampf((g[2] * Vector3.UP).dot(Vector3(sin(face), 0, cos(face))), -1.0, 1.0)); upright = clampf(upright + (clampf(bow - 0.06, -0.10, 0.10) * 0.7 if p.act == Act.PASS and p.info.get("st", "") == "over" else clampf(bow - (0.38 if p.act == Act.PASS else BOW + 0.4 * scoop), 0.0, 0.10) * 90.0 * dt), 0.0, 0.95)          # nobody passes with his nose on the floor, and nobody runs with his back level
	_write(dt)

## Weight (CR-035). Whoever changes his speed has to lean: the floor pushes at the feet, the mass sits at the hips, and he stays up only at atan(a / g). The whole body turns about the hips, so
## at a start the feet push from behind, in a stop they brake in front, in a turn they stand outside, and a shove throws him off line. A spring carries it: weight comes late and settles.
var eyes := 0.0                             # 1: a man in the air keeps his eyes on the ball
var spent := 0.0                            # 1: he comes down and the ball is gone: his arms come down as well (CR-045)
var round_to := 0.0                         # how far round him the arms of a man in the air have gone after the ball, rad
var touch := false
var since := 9.0                            # s on the floor since the last landing
var nope := 0.0                              # rad: the head turned by a "no"
const REACH := 0.075                        # s: how far ahead of him the feet come down
const LEAN := 0.78                          # share of atan(a / g) the legs take; the rest is bent hips and arms
const BOW := 1.00                           # rad: as far as the trunk comes forward on a man who stands on his feet
const SPRING := 15.0; const DAMP := 0.72
const QUICK_OFF := 1.6
var rested := 1.0                           # 0 while a dribble move runs, 1 from 0.7 s after it
var acc := Vector2.ZERO                     # m/s2 of the last tick
var acc_v := Vector2.ZERO
var acc_t := -1
var tip := Vector2.ZERO                     # tangent of the lean, over the floor
var tip_v := Vector2.ZERO
var lq := Quaternion.IDENTITY               # the lean as a rotation
var tip_l := Vector2.ZERO                   # the same seen by him: right, forward
var sink := 0.0                             # how far the knees give after a landing, m: the harder he comes down the further
var sink_v := 0.0
var flew := false
var taking := false                         # a pass is on its way to him or has just come
## His weight alone, in a picture in which the rest of him is not worked out: a knock lasts one tick, and spread over two pictures it would throw him twice as far.
var weighed := 0.0                          # s that are done already when he is worked out again
func weigh_only(m: MatchSim, p: PlayerSim, face: float, dt: float) -> void: _weigh(m, p, face, dt, m.owner == p.id); weighed += dt
func _weigh(m: MatchSim, p: PlayerSim, face: float, dt: float, has: bool) -> void:
	if m.tick != acc_t:
		var n := m.tick - acc_t; acc = (p.vel - acc_v) / (n * Court.TICK) if acc_t >= 0 and n > 0 and n < 9 else Vector2.ZERO; acc_v = p.vel; acc_t = m.tick
	var on := 0.0 if p.air or p.act in [Act.FALL, Act.CELEBRATE, Act.SPIN, Act.STUMBLE] else 0.0 if p.act == Act.DUNK else 0.15 if p.act in FINISH or p.act in [Act.BLOCK, Act.REBOUND] else 0.25 if foot.on or p.act == Act.PUMP else 0.1 if p.hands_up or p.calling > 0 else 0.3 if p.act == Act.STEAL else 0.35 if p.act == Act.LAND else 0.5 if p.stance else 0.7 if has or taking else 1.0          # a wide stance holds without leaning much
	on *= 1.0 - 0.6 * claim                              # reaching for a loose ball he stays over his feet
	var want := (acc / Court.G * LEAN * on).limit_length(1.6); var left := minf(dt, 0.1); var k := SPRING * (3.0 if p.act == Act.STUMBLE else 1.8 if on > 0.0 and on < 0.2 or p.act in [Act.SPIN, Act.DUNK] else 1.0)
	while left > 0.0:
		var h := minf(left, 0.0167); left -= h; tip_v += ((want - tip) * k * k - tip_v * 2.0 * (DAMP if k == SPRING else 0.9) * k) * h; tip += tip_v * h
	if tip.length() > 0.56: tip = tip.limit_length(0.56); tip_v *= 0.5
	if flew and not p.air: sink_v = maxf(sink_v, maxf(p.thud - 0.5, 0.0) * 1.45)
	flew = p.air; left = minf(dt, 0.1)
	while left > 0.0:
		var h := minf(left, 0.0167); left -= h; sink_v -= (sink * 62.0 + sink_v * 12.4) * h; sink = maxf(sink + sink_v * h, 0.0)
	if p.air: sink = 0.0; sink_v = 0.0
	elif not p.act in [Act.NONE, Act.LAND]: sink *= exp(-dt * 14.0); sink_v *= exp(-dt * 14.0)          # he is doing something else already
	var f := Vector2(sin(face), cos(face)); tip_l = Vector2(tip.dot(Vector2(-f.y, f.x)), tip.dot(f))

## Two bodies cannot be in one place (CR-035 W9). The feet are kept apart by the simulation, but two men who both lean forward meet with chests and heads: there each gives way at the waist, the lighter one more
## (a man who is falling cannot: the other one does it all, CR-043), and comes back when there is space again. Works on what was drawn last, so it takes a few frames, like a man who feels the other one.
var room := Vector2.ZERO                    # how far his trunk gives way, over the floor, rad
const HEAD := 0.105
static func thick(p: PlayerSim) -> float: return 0.135 + 0.0004 * p.mass
static func _going_up(p: PlayerSim) -> bool: return p.air and p.act in FINISH and not p.info.get("lost", false) and not p.info.get("done", false)          # with the ball over his head he goes straight up, it is the other man who gives way (CR-047)
static func make_room(an: Array, ps: Array, dt: float) -> void:
	var n := mini(an.size(), ps.size()); var push: Array[Vector2] = []; var space: Array[float] = []
	for i in n: push.append(Vector2.ZERO); space.append(0.3)
	for i in n:
		for j in range(i + 1, n):
			var p: PlayerSim = ps[i]; var q: PlayerSim = ps[j]; var x: Animator = an[i]; var y: Animator = an[j]; var u := q.pos - p.pos
			if u.length_squared() > 2.0 or x.gp.is_empty() or y.gp.is_empty() or p.act == Act.FALL and q.act == Act.FALL: continue
			u = u.normalized() if u.length() > 0.01 else Vector2.RIGHT; var near := clampf((p.vel - q.vel).dot(u) * 0.075, 0.0, 0.22)          # he sees him come and braces
			for turn in 2:
				var a: Animator = x if turn == 0 else y; var b: Animator = y if turn == 0 else x; var pa: PlayerSim = p if turn == 0 else q; var pb: PlayerSim = q if turn == 0 else p; var ia := i if turn == 0 else j; var ib := j if turn == 0 else i; var d := u if turn == 0 else -u
				for k in [2, 3, 4]:
					var c: Vector3 = a.gp[k] + (Vector3.UP * 0.08 if k == 4 else Vector3.ZERO); var h := c.y; var o := b.gp[0]; var r := thick(pb)          # the other man at the height of this point
					if h < o.y - 0.12 or h > b.gp[4].y + 0.20: continue
					for e in [2, 3, 4]:
						o = b.gp[e] + (Vector3.UP * 0.08 if e == 4 else Vector3.ZERO)
						if o.y >= h: var lo: Vector3 = b.gp[0 if e == 2 else e - 1]; o = lo.lerp(o, clampf((h - lo.y) / maxf(o.y - lo.y, 0.01), 0.0, 1.0)); break
					if h > b.gp[3].y + 0.06: r = HEAD
					r += (HEAD if k == 4 else thick(pa)) + 0.015
					var rel := Vector2(o.x - c.x, o.z - c.z); var lat := rel.dot(d.orthogonal())
					if absf(lat) >= r: continue
					var miss := sqrt(r * r - lat * lat) - rel.dot(d) + near
					if miss <= 0.0: space[ia] = minf(space[ia], -miss); space[ib] = minf(space[ib], -miss); continue
					var ga := pb.mass * (0.25 if _going_up(pa) else 1.0); var gb := pa.mass * (0.25 if _going_up(pb) else 1.0); var wa := 0.0 if pa.act == Act.FALL else (1.0 if pb.act == Act.FALL else ga / (ga + gb)); var ta := -d * miss * wa / maxf(h - a.gp[0].y, 0.22); var tb := d * miss * (1.0 - wa) / maxf(h - b.gp[0].y, 0.22)
					if ta.length() > push[ia].length(): push[ia] = ta
					if tb.length() > push[ib].length(): push[ib] = tb
	for i in n:
		var a: Animator = an[i]
		if push[i] != Vector2.ZERO: a.room = (a.room + push[i] * (1.0 - exp(-dt * lerpf(36.0, 150.0, smoothstep(0.05, 0.16, push[i].length()))))).limit_length(0.75)
		else: a.room = a.room.move_toward(Vector2.ZERO, dt * clampf((space[i] - 0.01) * 9.0, 0.0, 2.2))

var poke := 1.0                             # the hand that goes for the ball in a steal: the one on its side
var strike := 0.0                           # 0..1: how far that hand is out
func _body(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	if p.act == Act.STEAL:
		var lat := (ball - pos).dot(Vector3(-cos(face), 0, sin(face)))
		if p.t <= 3 and absf(lat) > 0.03: poke = signf(lat)
		strike = smoothstep(1.0, 6.5, p.t + al) * smoothstep(18.0, 11.0, p.t + al) * float(not has)
	# lean into acceleration and lateral weight, look at the ball
	var a := Vector2(-0.35 * tip_l.x, ((0.30 if claim < 0.1 and not (taking or has or p.stance or p.hands_up or p.calling > 0) else 0.0) if tip_l.y > 0.0 else -0.75) * tip_l.y + sink * 1.6)          # the chest: further down in a start, nearly upright over braking or cutting legs
	if p.info.has("euro") and not p.air: a.x += p.info.es * 0.30
	if p.info.get("fade", false) and p.air: a.y = -0.22
	if p.act == Act.STEAL: a.y = lerpf(-0.10 if has else 0.05, 0.34, strike); a.x += 0.24 * poke * strike          # the whole side goes with the hand (CR-047)
	if p.act == Act.LAND: a.y += 0.20          # he folds at the hips over his feet, he does not sit down behind them (CR-045)
	if p.act == Act.PASS: a.y = (0.12 if p.t >= 6 else a.y) if p.info.get("st", "") != "over" else (-0.06 if p.t < p.info.get("rel", 7) else 0.16)
	lean_s = lean_s.lerp(a, 1.0 - exp(-dt * (22.0 if p.act == Act.STEAL else 12.0)))
	var tilt := Quaternion(Vector3(0, 0, 1), lean_s.x) * Quaternion(Vector3(1, 0, 0), lean_s.y)
	if key == "loco":
		var sp := clampf(vel_s.length() / 3.0, 0.0, 1.0); var open := 0.4 if p.stance or p.screening else 1.0
		tilt = Quaternion(Vector3(0, 0, 1), sty.sway * sin(phase * TAU) * sp * open) * Quaternion(Vector3(1, 0, 0), sty.lean * open) * tilt
		for k in 2: var b: int = L_ARM + 1 if k == 0 else R_ARM + 1; pose[b] = Quaternion(Vector3(0, 0, 1), sty.arms * (1.0 if k == 0 else -1.0) * open) * pose[b]
	elif key == "shot" and p.air:
		var u := sin(clampf((p.t - 12.0) / 26.0, 0.0, 1.0) * PI)
		for k in 2: var b: int = L_LEG + 1 if k == 0 else R_LEG + 1; pose[b] = pose[b] * Quaternion(Vector3(1, 0, 0), sty.kick[k] * u)
	var bd := ball - pos; var near := smoothstep(1.7, 0.8, Vector2(bd.x, bd.z).length()) * float((m.owner < 0 and m.bstate != MatchSim.B.PASS and (m.phase == MatchSim.Phase.LIVE or m.picker == p.id and not m.tossed)) or has and m.bstate != MatchSim.B.DRIBBLE)
	scoop = lerpf(scoop, 0.0 if p.air or has and p.act in FINISH else near * clampf((1.05 - bd.y) / 0.9, 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	var soon := smoothstep(2.6, 1.3, Vector2(bd.x, bd.z).length()) * float(m.owner < 0 and (m.phase == MatchSim.Phase.LIVE and not m.bstate in [MatchSim.B.PASS, MatchSim.B.SCORING] and (m.bstate != MatchSim.B.SHOT or m.ball.vel.y < 0.0) or m.phase == MatchSim.Phase.CHECK and m.handler(m.offense).id == p.id or m.phase != MatchSim.Phase.LIVE and m.picker == p.id and not m.tossed))
	claim = soon * smoothstep(p.reach + 2.8, p.reach + 1.5, bd.y) * (0.0 if has or p.act in [Act.STUMBLE, Act.FALL, Act.CELEBRATE, Act.DUNK, Act.LAYUP] else 1.0)
	taking = m.passing.get("to", -1) == p.id and m.bstate == MatchSim.B.PASS and ball.distance_to(pos) < 5.0 or has and own_t < 0.22
	var to_ball := wrapf(atan2(bd.x, bd.z) - face, -PI, PI) if Vector2(bd.x, bd.z).length() > 0.12 else 0.0
	twist = lerpf(twist, poke * 0.55 * strike if p.act == Act.STEAL and not has else clampf(to_ball, -0.75, 0.75) * (1.0 if taking else claim), 1.0 - exp(-dt * (20.0 if p.act == Act.STEAL else 13.0)))          # the chest turns to the ball, so the arms do not have to go behind it
	var own := pose[1] * pose[2]; var turned := wrapf(2.0 * atan2(own.y, own.w), -PI, PI); var turn_ := clampf(turned + twist, minf(turned, -0.78), maxf(turned, 0.78)) - turned          # on top of a move that turns him already: 45 degrees together
	pose[1] = Quaternion(Vector3.UP, turn_) * Quaternion(Vector3(1, 0, 0), scoop * 0.75) * tilt * pose[1]
	if upright > 0.001: pose[1] = Quaternion(Vector3.RIGHT, -upright) * pose[1]
	if room.length_squared() > 1e-6: var rf := Vector2(sin(face), cos(face)); pose[1] = Quaternion(Vector3.BACK, room.dot(Vector2(-rf.y, rf.x)) * 0.7) * Quaternion(Vector3.RIGHT, room.dot(rf) * 0.7) * pose[1]
	var dn := floored(p, al); if dn > 0.0: pose[0] = pose[0].slerp(Quaternion.IDENTITY, dn * 0.8); pose[1] = pose[1].slerp(Quaternion(Vector3(1, 0, 0), -0.55), dn); pose[2] = pose[2].slerp(Quaternion(Vector3(1, 0, 0), 0.25), dn)
	knees_w = move_toward(knees_w, 1.0 if p.act == Act.FALL else 0.0, dt * (8.0 if p.act == Act.FALL else 5.0))
	if knees_w > 0.0:                                      # knees point up and forward all the way: the leg solver only sets how far
		var kn := smoothstep(0.0, 1.0, knees_w)
		for k in 2: var b: int = L_LEG if k == 0 else R_LEG; pose[b] = pose[b].slerp(Quaternion(Vector3(1, 0, 0), -lerpf(0.35, 1.45, dn)) * Quaternion(Vector3(0, 0, 1), 0.28 if k == 0 else -0.28), kn); pose[b + 1] = pose[b + 1].slerp(Quaternion(Vector3(1, 0, 0), lerpf(0.60, 1.55, dn)), kn)
	if foot.w > 0.0 and foot.act >= 0:
		var fk := smoothstep(0.0, 1.0, foot.w); var tr: Array = foot.trunk
		pose[1] = pose[1].slerp(pose[0].inverse() * Quaternion(Vector3.UP, -tr[0]) * Quaternion(Vector3(0, 0, 1), tr[2]) * Quaternion(Vector3(1, 0, 0), tr[1]), fk * 0.9); pose[2] = pose[2].slerp(Quaternion.IDENTITY, fk * 0.6); hips.x += -tr[4] * fk
	if key == "loco" and has: hips.y -= 0.035 * crouch
	_flight(p, dt)
	var target := ball
	if has: target = Vector3(0, 2.6, 0) if p.act in [Act.SHOT, Act.LAYUP, Act.DUNK, Act.PUMP] else Vector3(0, 1.6, 2.0)
	if p.act == Act.PASS and p.info.get("st", "") == "nolook": var away: float = p.info.get("s", 1.0); target = pos + Vector3(sin(face), 0, cos(face)) * 3.0 + Vector3(cos(face), 0, -sin(face)) * away * 2.4 + Vector3.UP * 1.7          # his eyes sell the other side
	if m.phase == MatchSim.Phase.OVER: target = pos + Vector3(0, 1.6, 6)
	if p.refuses > 0 and m.human_id >= 0: var me := m.players[m.human_id]; target = Vector3(me.pos.x, me.y + 1.6, me.pos.y)          # he looks at who has called
	if not five.is_empty(): target = five.eyes
	var d := target - pos - Vector3(0, model.height * 0.92, 0)
	var yaw := clampf(wrapf(atan2(d.x, d.z) - face, -PI, PI), -1.55 if p.air else -1.15, 1.55 if p.air else 1.15); var pitch := clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.7, 0.45)
	nope = 0.0 if p.refuses <= 0 else 0.42 * sin((40.0 - p.refuses + al) / 40.0 * TAU * 2.0) * smoothstep(0.0, 8.0, p.refuses)          # "no": his head goes from side to side twice (CR-146)
	look = look.lerp(Vector2(yaw, pitch), 1.0 - exp(-dt * (17.0 if p.air else 9.0))); eyes = move_toward(eyes, 1.0 if p.act in [Act.BLOCK, Act.REBOUND] and p.air else 0.0, dt * 6.0)          # his body cannot turn after the ball up there, his head can

## What the body does in the air on each finish (CR-026 R7): [chest forward, lean to the ball side, chest turn to the ball side, thigh up and knee bend on the ball side, the same on the other side], rad.
const FLIGHT := {"overhand": [-0.05, 0.05, -0.15, 1.05, 1.45, -0.10, 0.30], "finger": [-0.08, -0.12, -0.40, 1.40, 1.60, -0.30, 0.20], "scoop": [0.34, 0.34, 0.45, 0.30, 0.70, -0.55, 1.10], "power": [0.10, 0.0, 0.0, 0.95, 1.50, 0.95, 1.50],
	"spin": [0.16, 0.0, 0.0, 0.85, 1.75, 0.60, 1.60], "floater": [-0.10, 0.0, -0.10, 0.75, 1.05, 0.10, 0.70], "hook": [0.02, -0.14, 0.0, 1.05, 1.45, -0.10, 0.35], "tip": [-0.10, 0.0, 0.0, 0.25, 0.90, 0.05, 0.60],
	"lay_reverse": [-0.30, 0.20, 0.35, 0.10, 1.25, -0.35, 0.95],
	"one": [-0.10, 0.10, -0.25, 1.15, 1.60, -0.20, 0.45], "two": [-0.26, 0.0, 0.0, 0.15, 1.45, 0.15, 1.45], "tomahawk": [-0.42, 0.10, 0.35, 1.05, 1.70, -0.45, 0.80], "windmill": [-0.16, 0.22, 0.45, 1.10, 0.70, -0.75, 0.95],
	"spin360": [0.12, 0.0, 0.0, 1.10, 1.95, 1.10, 1.95], "reverse": [-0.40, 0.0, 0.0, 0.0, 1.55, 0.0, 1.55], "pump": [0.05, 0.0, 0.0, 1.25, 1.95, 1.25, 1.95]}
var fly := 0.0
var upright := 0.0                          # how far the trunk has straightened to leave room for the ball, rad
var fly_st := "one"
var fly_s := 1.0
func _flight(p: PlayerSim, dt: float) -> void:
	var on: bool = p.act in [Act.LAYUP, Act.DUNK] and p.air and p.info.has("st") and not p.info.has("ct"); var q := p.info
	var want := smoothstep(-2.0, 11.0, p.t + al - q.takeoff) * (1.0 if p.vy > 0.0 else smoothstep(0.03, 0.34, p.y)) if on else 0.0
	if on and p.act == Act.DUNK and p.t > q.slam: want *= 0.25          # on the rim the legs swing out
	fly = move_toward(fly, want, dt * 9.0)
	if fly <= 0.0: return
	if on: fly_st = "lay_reverse" if q.st == "reverse" and p.act == Act.LAYUP else q.st; fly_s = q.side          # when it ends early, by a clutch or a foul, it fades like it came
	var f: Array = FLIGHT[fly_st]; var s := fly_s; var w := fly * 0.88
	pose[1] = Quaternion(Vector3.UP, f[2] * s * fly) * Quaternion(Vector3(0, 0, 1), f[1] * s * fly) * Quaternion(Vector3(1, 0, 0), f[0] * fly) * pose[1]
	for k in 2:
		var near := (k == 1) == (s > 0.0); var b: int = L_LEG if k == 0 else R_LEG
		pose[b] = pose[b].slerp(Quaternion(Vector3(1, 0, 0), -(f[3] if near else f[5])) * Quaternion(Vector3(0, 0, 1), 0.17 * (-1.0 if k == 1 else 1.0)), w); pose[b + 1] = pose[b + 1].slerp(Quaternion(Vector3(1, 0, 0), f[4] if near else f[6]), w)

func _fk(pos: Vector3, face: float) -> void:
	var bk := pose[1] * pose[2] * Vector3.UP; var bw := atan2(bk.z, bk.y); if bw < -0.48: pose[1] = Quaternion(Vector3.RIGHT, -0.48 - bw) * pose[1]          # nobody leans back more than 27 degrees from his hips
	var bq := pose[1] * pose[2]; var bt := wrapf(2.0 * atan2(bq.y, bq.w), -PI, PI); if absf(bt) > 0.85: pose[1] = Quaternion(Vector3.UP, clampf(bt, -0.85, 0.85) - bt) * pose[1]          # nor turns his chest more than 49 degrees on them
	var bs := pose[1] * pose[2] * Vector3.UP; var bl := atan2(bs.x, bs.y); if absf(bl) > 0.58: pose[1] = Quaternion(Vector3.BACK, bl - clampf(bl, -0.58, 0.58)) * pose[1]          # nor leans more than 33 degrees to the side
	var root := Quaternion(Vector3.UP, face)
	var ti := tip + room * 0.5; var tl := ti.length(); lq = Quaternion(Vector3(ti.y, 0, -ti.x) / tl, atan(tl)) if tl > 0.002 else Quaternion.IDENTITY; g[0] = lq * root * pose[0]; gp[0] = pos + root * hips
	for i in range(1, NB):
		var a: int = PAR[i]; g[i] = g[a] * pose[i]; gp[i] = gp[a] + g[a] * rest[i]
	# head: mostly the look direction, a little of the motion
	var want := root * Quaternion(Vector3.UP, look.x + nope) * Quaternion(Vector3.RIGHT, look.y)
	g[4] = g[4].slerp(want, lerpf(0.75, 0.97, eyes)); g[3] = g[3].slerp(want, 0.30); gp[4] = gp[3] + g[3] * rest[4]
	var ht := g[2].inverse() * g[4]; var hw := wrapf(2.0 * atan2(ht.y, ht.w), -PI, PI); if absf(hw) > 1.36: g[4] = Quaternion(g[2] * Vector3.UP, clampf(hw, -1.36, 1.36) - hw) * g[4]          # nor turns 78 degrees
	var hu := g[4] * Vector3.UP; var cu := g[2] * Vector3.UP; var nb := cu.angle_to(hu); if nb > 0.90: g[4] = Quaternion(cu.cross(hu).normalized(), 0.90 - nb) * g[4]          # a neck bends 52 degrees

## Knocked off his feet by a dribble move: he sits down hard, hands behind him, stays there for a moment and gets up (CR-026 R4). 0 = standing, 1 = on the floor.
static func floored(p: PlayerSim, al_: float) -> float:
	if p.act != Act.FALL: return 0.0
	var t := p.t + al_; var up := clampf((t - 28.0) / 36.0, 0.0, 1.0); return smoothstep(2.0, 18.0, t) * (1.0 - lerpf(up, smoothstep(0.0, 1.0, up), 0.6))          # gets his feet under him, then rises: 0.6 s, nobody bounces up

## Keep the soles on the ground: shift the hips so the lower foot touches, then bend the leg that would sink.
var foot := Footwork.new()
var joints := Joints.new()
var holds := [false, false]
var face_now := 0.0
var was_move := false
var tall := 0.0                             # how much of the gait is an upright one
var ride := -1.0                             # height of the hips over the floor as it follows the pose; below zero: start from what is seen
var air_gap := 0.0
var fall_step := [false, false]
var knees_w := 0.0
var knee := [Vector3.ZERO, Vector3.ZERO]          # the way each knee pointed in the last frame, seen from the hips
var keeps_foot := false                     # the ball is in his hands and he is not dribbling: one foot has to stay (CR-221)
var steps := Stepper.new()
var slide := Slide.new()
var gait := Gait.new()
var under := Vector3.ZERO                    # how far the feet are brought under him before he lands
## The point on the floor under his mass (CR-037 B1), a little behind the middle of the soles.
func _mass() -> Vector2:
	var com := gp[0] * 0.20 + gp[1] * 0.14 + gp[2] * 0.23 + gp[4] * 0.09 + (gp[6] + gp[10]) * 0.03 + (gp[8] + gp[12]) * 0.02 + (gp[13] + gp[16]) * 0.06 + (gp[14] + gp[17]) * 0.04 + (gp[15] + gp[18]) * 0.02
	return Vector2(com.x, com.z) - Vector2(sin(face_now), cos(face_now)) * 0.05
## Whatever moves the hips (a new action, the lean, the floor, another body), they do not leave the place they have over his feet by more than 4.8 cm from one tick to the next, and the reach for the ball may add a little: a body has weight (REQ-ANIM-005, 5 cm). The soles stay where they are.
const HIPS := 0.048
var hips_at := Vector3.INF                   # where they were, seen from the body
var hips_pos := Vector3.ZERO
func _calm_hips(pos: Vector3, dt: float) -> void:
	var at := gp[0] - pos; var most := HIPS * maxf(dt * 60.0, 0.01); var d := at - hips_at
	if hips_at != Vector3.INF and pos.distance_to(hips_pos) < 0.6 and d.length() > most and d.length() < 0.5:
		var back := d.limit_length(most) - d; var sole := [gp[15], gp[18]]
		for i in NB: gp[i] += back
		for k in 2: _ik(L_LEG if k == 0 else R_LEG, sole[k], 1.0, Vector3.DOWN)
var hip_seen := 0.9                          # height of the hips over the floor in the last frame
var gather := 0.0                           # how high his hips were when he picked the ball up for a lay-up
func _stop(v: float) -> float: return v * v / (2.0 * maxf(acc.length(), 2.0))          # how far he still goes when he brakes like this
func _feet(p: PlayerSim, pos: Vector3, dt: float) -> void:
	var dn := floored(p, al)
	if p.act == Act.FALL and not p.air:
		var fw_ := Vector3(sin(face_now), 0, cos(face_now)); var rt_ := Vector3(-fw_.z, 0, fw_.x); var hip_y_ := pos.y + lerpf(model.hip * 0.90, model.height * 0.105, dn); var d_ := Vector3(0, hip_y_ - gp[0].y, 0) - fw_ * 0.18 * dn
		for i in NB: gp[i] += d_
		for k in 2:
			var sg := -1.0 if k == 0 else 1.0; var to := pos + rt_ * sg * lerpf(0.19, 0.35, dn) + fw_ * lerpf(0.02, 0.50 + 0.12 * sg, dn); var old: Vector3 = foot_last[k] if foot_last[k] != Vector3.INF else to
			to.y = pos.y + model.ankle; old.y = to.y; var gap_ := to.distance_to(old); fall_step[k] = gap_ > (0.03 if fall_step[k] else 0.12)          # a foot is either on the floor and still, or lifted and on its way
			if fall_step[k]: to = old + (to - old).limit_length(dt * 4.5); to.y += minf(0.06, gap_ * 0.5)
			else: to = old
			_ik(L_LEG if k == 0 else R_LEG, to, 1.0, Vector3.DOWN); foot_last[k] = to; foot_pin[k] = Vector3.INF; foot_off[k] = Vector3.ZERO
		ride = -1.0; was_move = true; return
	var lo := minf(gp[15].y, gp[18].y) - pos.y - model.ankle
	var s := 0.0
	if not p.air: s = -lo if key != "loco" or lo < 0.02 else -lo * 0.6; floor_s = s
	else: floor_s *= exp(-dt * 9.0); s = maxf(floor_s, -lo)      # what held the soles down is let go over the first part of the jump, not in one frame
	if s != 0.0:
		for i in NB: gp[i].y += s
	if p.air:                                              # what is left of the push-off goes on in the air: the hips never jump ahead of the body
		var up := gp[0].y - pos.y
		if ride >= 0.0 or was_move: air_gap = clampf(up - hip_seen, -0.30, 0.30)
		else: air_gap *= exp(-dt * 11.0)
		if absf(air_gap) > 0.002:
			var sole_ := [gp[15], gp[18]]
			for i in NB: gp[i].y -= air_gap
			for k in 2: if gp[15 if k == 0 else 18].y < model.ankle + minf(pos.y, 0.05): _ik(L_LEG if k == 0 else R_LEG, Vector3(sole_[k].x, model.ankle + minf(pos.y, 0.05), sole_[k].z), 1.0, Vector3.DOWN)
	if p.air:                                              # coming down he brings his feet under him, he does not land behind them; with speed he reaches ahead, or his body would run on over his feet and end on its knees (CR-044)
		var down := (1.0 - smoothstep(0.08, 0.42, pos.y)) if p.vy < 0.0 and p.act != Act.FALL else 0.0
		var c := _mass(); var ahead_ := (p.vel * REACH).limit_length(0.30); var gap := Vector3(c.x + ahead_.x - (gp[15].x + gp[18].x) * 0.5, 0, c.y + ahead_.y - (gp[15].z + gp[18].z) * 0.5).limit_length(0.6); under = under.lerp(gap * down, 1.0 - exp(-dt * (14.0 if down > 0.0 else 8.0)))
		if under.length_squared() > 1e-5: for k in 2: _ik(L_LEG if k == 0 else R_LEG, gp[15 if k == 0 else 18] + under, 1.0, Vector3.DOWN)
	if p.air and p.vy < 0.0:                               # the last centimetres of a landing: a sole that touches the floor stays there
		for k in 2:
			var f := 15 if k == 0 else 18; var w: Vector3 = foot_last[k]
			if gp[f].y - model.ankle < 0.016 and w != Vector3.INF and w.y - model.ankle < 0.10: _ik(L_LEG if k == 0 else R_LEG, Vector3(w.x, gp[f].y, w.z), 1.0, Vector3.DOWN)
	if p.air: steps.on = false; steps.w = 0.0; gait.on = false; slide.on = false; was_move = false; ride = -1.0; foot_pin = [Vector3.INF, Vector3.INF]; foot_off = [Vector3.ZERO, Vector3.ZERO]; foot_last = [gp[15], gp[18]]; touch = p.vy < 0.0; since = 0.0; return
	since += dt
	# forward and backward steps are recorded upright: in a guard they stay as low as the slide beside them
	var sq: float = (crouch * tall * model.hip * 0.18 if key == "loco" else 0.0) + (sty.low * (1.0 - clampf(vel_s.length() / 3.0, 0.0, 1.0)) if key == "loco" else 0.0) + scoop * model.hip * 0.34 + tip.length() * model.hip * 0.16 * (1.0 - 0.7 * crouch) * (0.0 if p.act in FINISH or foot.on else 1.0) + sink + (mv_w * model.hip * 0.07 if key == "loco" else 0.0) + low_s
	if p.act in [Act.BLOCK, Act.REBOUND] and p.t + al < PlayerSim.LOAD: var u := (p.t + al) / PlayerSim.LOAD; sq += model.hip * 0.13 * sin(PI * pow(u, 0.62))          # nobody leaves the floor without bending his knees
	var sole := [gp[15], gp[18]]
	if sq > 0.002: for i in NB: gp[i].y -= sq
	var fw := Vector3(sin(face_now), 0, cos(face_now)); var rt := Vector3(-fw.z, 0, fw.x)
	under = Vector3.ZERO; var sp := p.vel.length(); var c_ := _mass()
	var turned_ := smoothstep(0.75, 0.5, p.vel.dot(Vector2(fw.x, fw.z)) / maxf(sp, 0.01)); var slow: bool = not foot.on and not p.act in [Act.SPIN, Act.LAYUP, Act.DUNK, Act.STUMBLE, Act.BLOCK, Act.REBOUND] and (p.act == Act.PUMP or sp < (lerpf(1.75, 1.15, turned_) if steps.on else lerpf(1.30, 0.95, turned_)))          # sideways the slide has steps of its own from a walk on
	if slow:
		var toes: Array[float] = []; for k in 2: var d: Vector3 = g[15 if k == 0 else 18] * Vector3.BACK; toes.append(atan2(d.x, d.z))
		if not steps.on: steps.begin(foot_last[0] if foot_last[0] != Vector3.INF else sole[0], foot_last[1] if foot_last[1] != Vector3.INF else sole[1], toes[0], toes[1])
		# at a start the feet stay behind the mass, in a stop they go in front of it; a man who is about to stand steps to where he will stand
		var gains := acc.dot(p.vel) / maxf(sp, 0.3); var shift := tip * model.hip * lerpf(0.25, 1.0, smoothstep(3.0, 8.0, gains))
		if gains <= 0.0: shift = (tip * model.hip * 0.9).limit_length(_stop(sp) + 0.08)
		steps.wide = lerpf(0.13, 0.20, clampf(crouch, 0.0, 1.0)) * model.height / 1.85
		steps.split = Vector2.ZERO if shift.length() < 0.06 else -shift * (0.30 if gains > 0.0 and own_t > 0.0 else 0.46)          # he starts and stops with one foot further out than the other, not with both together as if he fell over or sat down
		steps.halt = _stop(sp) + 0.10 if p.act == Act.PUMP else INF; steps.hold = keeps_foot
		steps.follow(sole, toes, c_ - shift * (1.0 if gains > 0.0 else 0.75), Vector2(pos.x, pos.z), Vector2(fw.x, fw.z), Vector2(rt.x, rt.z), p.vel, pos.y + model.ankle, dt)
		for k in 2: sole[k] = steps.at[k]; foot_pin[k] = Vector3.INF; foot_off[k] = Vector3.ZERO; foot_lift[k] = 0.0; foot_cool[k] = 0.0
	elif steps.on: steps.on = false; was_move = not foot.on
	var ahead := p.vel.dot(Vector2(fw.x, fw.z)) / maxf(sp, 0.01); var go: bool = key == "loco" and not steps.on and not foot.on and sp > 1.2 and ahead > (0.55 if gait.on else 0.72)
	if go:
		var v3 := Vector3(p.vel.x, 0, p.vel.y); var cq: Array[Quaternion] = [g[15], g[18]]
		if not gait.on: phase = gait.begin(foot_last[0] if foot_last[0] != Vector3.INF else sole[0], foot_last[1] if foot_last[1] != Vector3.INF else sole[1], v3 / sp, sp, pos.y, face_now, model.ankle)
		var hy := model.hip * lerpf(0.945, 0.92, smoothstep(1.8, 2.8, sp)) + Gait.bob(phase, sp) * (0.45 if p.stance or crouch > 0.5 else 1.0) - sq * (1.0 - 0.5 * gait.quick * rested) - tip.length() * model.hip * lerpf(0.08, 0.32, smoothstep(0.0, 0.2, -tip.dot(p.vel / sp))) - (gp[0].y - pos.y); hy *= lerpf(1.0, tall, crouch); for i in NB: gp[i].y += hy          # in a guard he stays as low as the slide beside it
		var across := Vector3(-v3.z, 0, v3.x) / sp
		var push_ := tip.dot(p.vel / sp) * model.hip * 1.1; if push_ < 0.0: push_ = -minf(-push_, _stop(sp) + 0.14)
		gait.follow(sole, cq, phase, pos, v3, face_now, model.height, model.ankle, lerpf(0.12, 0.085, smoothstep(1.5, 4.0, sp)) * model.height / 1.85, v3 / sp * push_ + across * tip.dot(Vector2(across.x, across.z)) * model.hip * 0.84, [gp[13], gp[16]], (rest[14].length() + rest[15].length()) * 0.985 + 0.02, g[0], dt)
		for k in 2: sole[k] = gait.at[k]; foot_pin[k] = Vector3.INF; foot_off[k] = Vector3.ZERO; foot_lift[k] = 0.0; foot_cool[k] = 0.0
	elif gait.on: gait.on = false; was_move = not foot.on and not steps.on
	if key == "loco" and not go and not steps.on and not foot.on and sp > 0.9:          # sideways, slanting, backwards
		var v3 := Vector3(p.vel.x, 0, p.vel.y); var side := absf(v3.dot(rt)) / sp
		if not slide.on: slide.begin(foot_last[0] if foot_last[0] != Vector3.INF else sole[0], foot_last[1] if foot_last[1] != Vector3.INF else sole[1], v3 / sp, rt, sp, pos, face_now, model.height, model.ankle, crouch); was_move = false
		var leg := (rest[14].length() + rest[15].length()) * 0.985; var out := maxf(Slide.reach(sp, side, model.height, crouch) - gp[13].distance_to(gp[16]) * 0.5, 0.0); var hy := minf(gp[0].y - pos.y, model.ankle + sqrt(maxf(leg * leg - out * out, 0.09)) + gp[0].y - gp[13].y); hy += pos.y - gp[0].y; for i in NB: gp[i].y += hy          # as low as his steps are wide
		var away := tip.limit_length(0.5) * model.hip * 1.6; if acc.dot(p.vel) <= 0.0: away = away.limit_length(_stop(sp) + 0.10)          # who slows down does not put his feet further out than he still travels
		slide.follow(pos, v3, face_now, rt, model.height, model.ankle, Vector3(away.x, 0, away.y), [gp[13], gp[16]], leg + 0.02, g[0], crouch, dt)
		for k in 2: sole[k] = slide.at[k]; foot_pin[k] = Vector3.INF; foot_off[k] = Vector3.ZERO; foot_lift[k] = 0.0; foot_cool[k] = 0.0
	elif slide.on: slide.on = false; was_move = not foot.on and not steps.on and not gait.on
	for k in 2: steps.aloft[k] = steps.aloft[k] + dt if foot_last[k] != Vector3.INF and foot_last[k].y > pos.y + model.ankle + 0.025 else 0.0
	steps.w = move_toward(steps.w, 1.0 if steps.on else 0.0, dt * 10.0)
	if foot.on:                                            # a dribble move: the feet go where footwork.gd puts them
		var v := Vector3(p.vel.x, 0, p.vel.y)
		var to := []; for k in 2: to.append(foot.ankle(k, foot_last[k] if foot_last[k] != Vector3.INF else sole[k], pos, fw, rt, v, pos.y + model.ankle, dt, float(p.act_len if p.act != Act.NONE else 20)))
		# the hips ride at the height the move asks for, lower only when a wide foot would be out of reach
		var hip_y: float = pos.y + model.hip * (0.92 - 0.55 * foot.trunk[3]); var leg := (rest[14].length() + rest[15].length()) * 0.985
		for k in 2: var j: int = 13 if k == 0 else 16; var side_ := Vector2(to[k].x - gp[j].x, to[k].z - gp[j].z).length(); hip_y = minf(hip_y, to[k].y + sqrt(maxf(leg * leg - side_ * side_, 0.09)) + gp[0].y - gp[j].y)
		hip_y = maxf(hip_y, pos.y + model.hip * 0.70); foot.hip = lerpf(foot.hip if foot.hip > 0.0 else hip_seen, hip_y - pos.y, 1.0 - exp(-dt * 14.0)); hip_y = pos.y + foot.hip
		for k in 2:                                         # still too far away: that foot is dragged along on its toes
			var j: int = 13 if k == 0 else 16; var h: float = gp[j].y - gp[0].y + hip_y - to[k].y; var far := Vector2(to[k].x - gp[j].x, to[k].z - gp[j].z); var most := sqrt(maxf(leg * leg - h * h, 0.01))
			if far.length() > most: far = far.normalized() * most; to[k] = Vector3(gp[j].x + far.x, to[k].y + 0.05, gp[j].z + far.y); foot.at[k] = to[k]
		var down := gp[0].y - hip_y; for i in NB: gp[i].y -= down
		for k in 2:
			_ik(L_LEG if k == 0 else R_LEG, to[k], 1.0, Vector3.DOWN)
			foot_last[k] = to[k]; foot_pin[k] = Vector3.INF; foot_off[k] = Vector3.ZERO; foot_cool[k] = 0.0
		was_move = true; ride = -1.0; return
	if touch:                                              # he stands where he came down, and his body goes on over his feet
		touch = false
		for k in 2: var by: Vector3 = foot_last[k] - sole[k]; foot_off[k] = Vector3(by.x, 0, by.z).limit_length(0.42); foot_pin[k] = sole[k] + foot_off[k]
	if since < 0.30 and not (steps.on or gait.on or slide.on) and p.act != Act.FALL:          # toes first, then the whole foot takes him: with his heels up he would go down on his knees (CR-045)
		var flat := smoothstep(0.0, 0.07, since) * smoothstep(0.30, 0.18, since) * smoothstep(4.6, 2.6, sp)
		for k in 2: var b: int = 15 if k == 0 else 18; var d: Vector3 = g[b] * Vector3.BACK; sole[k].y = lerpf(sole[k].y, pos.y + model.ankle, flat); g[b] = g[b].slerp(Quaternion(Vector3.UP, atan2(d.x, d.z)), flat)
	if was_move:                                           # back to the clips: each foot stays where it is and steps from there
		was_move = false
		for k in 2: foot_pin[k] = foot_last[k] if foot_last[k].y < pos.y + model.ankle + 0.03 else Vector3.INF; foot_off[k] = foot_last[k] - sole[k]; foot_off[k].y = 0.0          # a foot in the air goes on, it is not put down where it happens to be
	if foot.w > 0.0 and foot.hip > 0.0:
		var ease_ := (gp[0].y - pos.y - foot.hip) * smoothstep(0.0, 1.0, foot.w); sq += ease_; for i in NB: gp[i].y -= ease_
	# the body has weight: its height follows the pose, it never jumps to it. A push-off or a landing may be quicker than walking about.
	var hd := gp[0].y - pos.y; if ride < 0.0: ride = hip_seen
	var spring: bool = p.act in [Act.SHOT, Act.LAYUP, Act.DUNK, Act.BLOCK, Act.REBOUND, Act.LAND, Act.PASS]
	var push := p.act in [Act.BLOCK, Act.REBOUND, Act.SHOT, Act.LAYUP, Act.DUNK]          # the legs straighten as fast as the body leaves the floor
	ride += clampf((hd - ride) * (1.0 - exp(-dt * (60.0 if push else 30.0 if spring or gait.on or slide.on else 15.0))), -dt * (3.2 if spring else 1.4), dt * (4.4 if push else 3.2 if spring else 0.45 if p.stance and p.act == Act.NONE else 1.4))          # in a guard he stays down once he is down
	var leg_ := (rest[14].length() + rest[15].length()) * 0.99; var was_ride := ride
	for k in 2:                                           # not higher than a planted leg is long
		var j: int = 13 if k == 0 else 16; var ft: Vector3 = sole[k]
		if ft.y - pos.y - model.ankle < 0.02: ride = minf(ride, ft.y - pos.y + sqrt(maxf(leg_ * leg_ - Vector2(ft.x - gp[j].x, ft.z - gp[j].z).length_squared(), 0.09)) + gp[0].y - gp[j].y)
	if gait.on or slide.on: ride = maxf(ride, maxf(minf(was_ride, hd - (0.18 if p.act == Act.STEAL else 0.06)), was_ride - dt * 2.4))          # a runner takes the foot off, he does not sit down
	elif steps.on: ride = maxf(ride, was_ride - dt * (3.2 if p.act == Act.STEAL else 1.8))
	if not p.act in [Act.LAYUP, Act.DUNK]: gather = 0.0
	elif gather <= 0.0: gather = hip_seen
	if gather > 0.0 and gather < model.hip * 0.92 and not p.air: ride = maxf(ride, gather - 0.10)          # out of a dribble move he is low already: he loads his legs, he does not sit down
	if since < 0.5 and p.act != Act.FALL and not foot.on: ride = maxf(ride, minf(was_ride, p.data.height * 0.425))          # the thighs catch him before his knees touch the floor
	var give := hd - ride; sq += give; floor_s -= sq
	if absf(give) > 0.0005: for i in NB: gp[i].y -= give
	if gait.on or slide.on:
		for k in 2: var a: int = L_LEG if k == 0 else R_LEG; _ik(a, sole[k], 1.0, Vector3.DOWN); foot_last[k] = gp[a + 2]; g[a + 2] = gait.rot[k] if gait.on else slide.rot[k]
		return
	if steps.on:
		for k in 2:
			var a: int = L_LEG if k == 0 else R_LEG; var to: Vector3 = sole[k]
			for n in 10:                                      # a foot left behind by a sudden stop: the heel comes up before the hip is at its end
				if p.act != Act.PUMP or Gait.thigh(to - gp[a], leg_, g[0]) <= Gait.BACK: break
				to += g[0] * Vector3(0, 0, 0.012) + Vector3(0, 0.010, 0)
			_ik(a, to, 1.0, Vector3.DOWN); foot_last[k] = to; g[a + 2] = g[a + 2].slerp(Quaternion(Vector3.UP, steps.yaw[k]) * Quaternion(Vector3.RIGHT, clampf((to.y - sole[k].y) / 0.15, 0.0, 0.7)), steps.w)          # a foot that stands is flat on the floor
		return
	for k in 2:                                           # hold a planted foot still; when it must move it takes a small step instead of snapping
		var f: int = 15 if k == 0 else 18; var y: float = sole[k].y - pos.y - model.ankle; var o: Vector3 = foot_off[k]; foot_cool[k] = maxf(foot_cool[k] - dt, 0.0)
		if y < 0.035 and foot_cool[k] <= 0.0 and not (p.act in [Act.LAYUP, Act.DUNK] and p.t < p.info.takeoff - 7):          # the last running steps are not held back
			if foot_pin[k] == Vector3.INF: foot_pin[k] = sole[k] + o
			foot_pin[k] = foot_pin[k].lerp(sole[k], 1.0 - exp(-dt * 1.5)); o = foot_pin[k] - sole[k]; o.y = 0.0
			if o.length() > (lerpf(0.44, 0.15, smoothstep(2.0, 4.5, p.vel.length())) if since < 0.16 else 0.17): foot_pin[k] = Vector3.INF; foot_cool[k] = 0.16
		else: foot_pin[k] = Vector3.INF; o *= exp(-dt * 13.0)
		foot_off[k] = o
		var at: Vector3 = sole[k] + o; var slip := Vector2(at.x - foot_last[k].x, at.z - foot_last[k].z).length() if foot_last[k] != Vector3.INF else 0.0
		var hop := minf(slip * 1.6, 0.07) if slip > 0.008 else 0.0; foot_lift[k] = lerpf(foot_lift[k], hop, 0.85 if hop > foot_lift[k] else 1.0 - exp(-dt * 24.0)); foot_last[k] = at       # a foot that travels is off the floor
		at.y += maxf(foot_lift[k] - y, 0.0)
		if p.act == Act.STUMBLE:                            # knocked back over a foot that is behind him: it comes along before the hip is at its end
			for n in 12:
				if Gait.thigh(at - gp[13 if k == 0 else 16], leg_, g[0]) <= Gait.BACK: break
				at += g[0] * Vector3(0, 0, 0.03) + Vector3(0, 0.006, 0); foot_pin[k] = Vector3.INF; foot_last[k] = at
		if o.length() > 0.003 or absf(sq) > 0.002 or foot_lift[k] > 0.003: _ik(L_LEG if k == 0 else R_LEG, at, 1.0, Vector3.DOWN)

## A foot that travels goes over the floor, also after the joints have had their say: at the start of a spin it used to skim along the ground, 28 cm in one picture (CR-042).
## Nor does it flash to its next place when one way of walking takes over from another: whoever moves it, it passes the body no faster than FLICK, and 1.6 times his own speed on top (CR-048).
const FLICK := 7.5                           # m/s
var drawn := [Vector3.INF, Vector3.INF]
var beside := [Vector3.INF, Vector3.INF]       # the same, seen from the body
func _clear(p: PlayerSim, pos: Vector3) -> void:
	for k in 2:
		var f := 15 if k == 0 else 18; var was: Vector3 = drawn[k]
		if not p.air and beside[k] != Vector3.INF and not p.act in [Act.FALL, Act.STUMBLE] and fdt > 0.0:
			var go: Vector3 = gp[f] - pos - beside[k]; var most := ((4.5 if p.act == Act.SPIN else FLICK if behind <= 0.0 or not still_feet else FLICK * 0.95) + 1.6 * p.vel.length()) * fdt          # who is drawn late is drawn between two places: the way has to be there in either half, also while he gets quicker
			if go.length() > most:
				var to: Vector3 = pos + beside[k] + go * (most / go.length()); to.y = maxf(to.y, pos.y + model.ankle); var shin := g[f - 1]
				if p.act == Act.SPIN: _knee_front(k, to)
				_ik(L_LEG if k == 0 else R_LEG, to, 1.0, Vector3.DOWN); if to.y > pos.y + model.ankle + 0.03: g[f] = g[f - 1] * shin.inverse() * g[f]          # the foot turns with the shin
		if not p.air and was != Vector3.INF and not (gait.on or slide.on or steps.on or foot.on) and p.act != Act.FALL:
			var soon := p.act in [Act.BLOCK, Act.REBOUND]; var need := 0.055 * smoothstep(0.006 if soon else 0.025, 0.03 if soon else 0.08, Vector2(gp[f].x - was.x, gp[f].z - was.z).length()); var y := gp[f].y - pos.y - model.ankle
			if y < need: _ik(L_LEG if k == 0 else R_LEG, gp[f] + Vector3.UP * (need - y), 1.0, Vector3.DOWN)
		drawn[k] = gp[f]; beside[k] = gp[f] - pos
	if not shoes_late: _shoes_calm(p, pos, fdt)

## From one way of stepping to another a foot may be asked to point quite differently at once: it turns there as fast as an ankle and a knee can turn it, 32 degrees in a picture (CR-070).
const SHOE := 32.0
var shoe: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]          # as last drawn
var shoe_at := [Vector3.INF, Vector3.INF]
var shoes_late := false                      # somebody else calls it, after his own last word about the feet
func _shoes_calm(p: PlayerSim, pos: Vector3, dt: float, most := SHOE) -> void:
	for k in 2:
		var f := 15 if k == 0 else 18; var q := g[f].normalized()
		if dt > 0.0 and shoe_at[k] != Vector3.INF and gp[f].distance_to(shoe_at[k]) < 0.6 and p.act != Act.FALL:
			var by := shoe[k].angle_to(q); var may := deg_to_rad(most) * dt * 60.0
			if by > may:
				q = shoe[k].slerp(q, may / by).normalized(); g[f] = q
				var low := minf((q * Vector3(0, -model.ankle, Gait.BALL)).y, (q * Vector3(0, -model.ankle, Gait.HEEL)).y)          # not through the floor on the way
				if not p.air and gp[f].y + low < pos.y - 0.004: _ik(L_LEG if k == 0 else R_LEG, Vector3(gp[f].x, pos.y - low, gp[f].z), 1.0, Vector3.DOWN); g[f] = q
		shoe[k] = q; shoe_at[k] = gp[f]

## The body turns quicker than the foot may follow: the knee stays before the hip, or it folds the wrong way.
func _knee_front(k: int, to: Vector3) -> void:
	var a: int = L_LEG if k == 0 else R_LEG; var u := (to - gp[a]).normalized(); var n := Joints._neutral(g[0], u); var e := gp[a + 1] - gp[a]; var f := e - u * e.dot(u)
	if f.length() < 0.02: return
	var by := n.signed_angle_to(f, u); gp[a + 1] = gp[a] + e.rotated(u, clampf(by, -0.70, 0.70) - by)

## The recorded pivot of a spin takes one foot through the other knee, at the crossing and again when he steps out: there both feet go a little wider.
var part := 0.0
const WIDER := 0.18
func _apart(p: PlayerSim, dt: float) -> void:
	var t := p.t + al; var want := maxf(smoothstep(-1.0, 3.0, t) * smoothstep(13.0, 10.0, t), smoothstep(25.0, 28.0, t)) if p.act == Act.SPIN else 0.0
	part = move_toward(part, want, dt * 20.0)
	if part <= 0.01: return
	for k in 2:
		var f := 15 if k == 0 else 18; var off_floor := smoothstep(0.010, 0.050, gp[f].y - p.y - model.ankle)          # the foot he stands on stays where it is
		if off_floor > 0.0: _ik(L_LEG if k == 0 else R_LEG, gp[f] + g[0] * Vector3.RIGHT * (WIDER if k == 0 else -WIDER) * part * off_floor * model.height / 1.85, 1.0, Vector3.DOWN)

## What legs cannot do, whatever a clip or a planner asks for (CR-045): kneel in a landing, pass through each other, or open further than a hip joint goes.
const OPEN := 0.80                          # sine of the furthest a thigh goes out to its side: 53 degrees
static func _near(p: Vector3, a: Vector3, b: Vector3) -> float: var d := b - a; return p.distance_to(a + d * clampf((p - a).dot(d) / maxf(d.length_squared(), 1e-6), 0.0, 1.0))
const CROSS := 0.56                         # and across: 34 degrees
var rise := 0.0
func _legs(p: PlayerSim, pos: Vector3) -> void:
	var hs := model.height / 1.85
	if since < 0.3 and not p.air and p.act == Act.LAND:
		for n in 2:
			var lack: float = p.data.height * 0.178 - (minf(gp[14].y, gp[17].y) - pos.y)
			if lack <= 0.0: break
			_lift(lack * 1.4, gp[15], gp[18])
	if p.act == Act.FALL or p.air or since < 0.45 and p.act != Act.STUMBLE: rise = 0.0; return
	if gait.on or slide.on or steps.on or p.act == Act.STUMBLE:                    # the leg that swings goes round the one he stands on
		var gap := 9.0; for i in 5: gap = minf(gap, minf(_near(gp[14].lerp(gp[15], i * 0.25), gp[17], gp[18]), _near(gp[17].lerp(gp[18], i * 0.25), gp[14], gp[15])))
		var k: int = 0 if gp[15].y > gp[18].y else 1; var f := 15 if k == 0 else 18; var up := smoothstep(0.004, 0.035, gp[f].y - pos.y - model.ankle); var lack := 0.082 * hs - gap
		if lack > 0.0 and up > 0.0: _ik(L_LEG if k == 0 else R_LEG, gp[f] + g[0] * Vector3.RIGHT * (1.0 if k == 0 else -1.0) * minf(lack * 1.5, 0.09) * up, 1.0, Vector3.DOWN)
	var need := 0.0; var l0 := gp[15]; var r0 := gp[18]          # both feet far to one side of a low body: he stands up until his thighs are in their range
	for n in 5:
		var over := 0.0
		for k in 2:
			var a: int = L_LEG if k == 0 else R_LEG; var th := (gp[a + 1] - gp[a]).normalized(); var x := th.dot(g[0] * Vector3.RIGHT) * (1.0 if k == 0 else -1.0); over = maxf(over, maxf(x - OPEN, -x - CROSS))
		if over <= 0.0 or need > 0.07 or p.stance: break
		var up_ := over * 0.45 + 0.004; need += up_; _lift(up_, l0, r0)
	rise = move_toward(rise, need, fdt * 0.7)
	if absf(rise - need) > 0.001: _lift(rise - need, l0, r0)
	if rise < 0.03: return
	for k in 2:                                            # and a foot that is still too far to the side comes along on its toes
		var a: int = L_LEG if k == 0 else R_LEG; var out := g[0] * Vector3.RIGHT * (1.0 if k == 0 else -1.0); out.y = 0.0; out = out.normalized()
		for n in 5:
			var x := (gp[a + 1] - gp[a]).normalized().dot(g[0] * Vector3.RIGHT) * (1.0 if k == 0 else -1.0); var ex := x - OPEN if x > OPEN else x + CROSS if x < -CROSS else 0.0
			if absf(ex) < 0.004: break
			_ik(a, gp[a + 2] - out * ex * 0.75 + Vector3.UP * (0.018 if n == 0 else 0.0), 1.0, Vector3.DOWN)
func _lift(up_: float, l_: Vector3, r_: Vector3) -> void:
	for i in NB: gp[i].y += up_
	_ik(L_LEG, l_, 1.0, Vector3.DOWN); _ik(R_LEG, r_, 1.0, Vector3.DOWN)

## Two-bone reach for bones a, a+1 with the end at a+2; keeps the bend plane of the motion.
func _ik(a: int, target: Vector3, w: float, axis: Vector3) -> void:
	var s := gp[a]; var e := gp[a + 1]; var h := gp[a + 2]
	target = h.lerp(target, w)
	var la := (e - s).length(); var lb := (h - e).length()
	var d := target - s; var l := clampf(d.length(), absf(la - lb) + 0.01, (la + lb) * 0.997); var u := d.normalized()
	var bend := (e - s) - u * (e - s).dot(u)
	if bend.length() < 0.004: bend = g[a] * Vector3(0, 0, -1) if axis != Vector3.DOWN else g[a] * Vector3(0, 0, 1)
	bend = (bend - u * bend.dot(u)).normalized()
	var clip := bend
	if axis == Vector3.DOWN:                              # in a fall the knees come round at the speed of a leg, they never flip over
		var k0: int = 0 if a == L_LEG else 1; var side_ := g[0].inverse() * bend
		if knees_w > 0.0 and knee[k0] != Vector3.ZERO:
			var o_: Vector3 = g[0] * (knee[k0] as Vector3); o_ -= u * o_.dot(u)
			if o_.length() > 0.1: o_ = o_.normalized(); bend = o_.rotated(u, clampf(o_.signed_angle_to(bend, u), -fdt * 9.0, fdt * 9.0)); side_ = g[0].inverse() * bend
		knee[k0] = side_
	if axis != Vector3.DOWN:                              # elbows swing round, they never flip
		var e0: int = 0 if a < R_ARM else 1; var root := g[0]; var was: Vector3 = root * (elbow[e0] as Vector3)
		var out: Vector3 = root * ((pole[e0] as Vector3) * Vector3(1.0 if e0 == 0 else -1.0, 1.0, 1.0)); out -= u * out.dot(u); bend = bend.lerp((bend * 0.35 + out).normalized(), smoothstep(0.0, 0.8, w)).normalized()
		if was.length() > 0.5:
			var near: Vector3 = root * (elbow_v[e0] as Vector3); near -= u * near.dot(u)          # the closest elbow to the last one; close to a straight arm that is undefined, then
			was = Quaternion(root * (elbow_u[e0] as Vector3), u) * was; was -= u * was.dot(u)          # it is carried along with the arm: no flip when the hand passes over the head
			was = was.lerp(near.normalized(), smoothstep(0.15, 0.45, near.length()))
			if was.length() > 0.05:
				was = was.normalized(); var turn := was.signed_angle_to(bend, u); bend = was.rotated(u, clampf(turn * (1.0 - exp(-fdt * (24.0 if round_ else 14.0))), -fdt * (12.0 if round_ else 8.0), fdt * (12.0 if round_ else 8.0)))
		if w < 0.3: var bl := clip.lerp(bend, w / 0.3); bend = bl.normalized() if bl.length() > 0.1 else bend          # letting go: the elbow is back with the clip before the hand is
		elbow[e0] = root.inverse() * bend; elbow_u[e0] = root.inverse() * u
	var ca := clampf((la * la + l * l - lb * lb) / (2.0 * la * l), -1.0, 1.0)
	var ne := s + u * la * ca + bend * la * sqrt(maxf(0.0, 1.0 - ca * ca)); var nh := s + u * l
	var hq := g[a + 2]
	g[a] = Quaternion((e - s).normalized(), (ne - s).normalized()) * g[a]
	g[a + 1] = Quaternion((h - e).normalized(), (nh - ne).normalized()) * g[a + 1]
	gp[a + 1] = ne; gp[a + 2] = nh; g[a + 2] = hq
	if axis != Vector3.DOWN: elbow_v[0 if a < R_ARM else 1] = g[0].inverse() * (ne - s).normalized()

## Where an arm raised in direction f ends, almost straight. Measured from the shoulder, which leans and dips with the trunk; from the middle of the body the hand of a runner would trail behind the head (KI-28).
func _above(a: int, f: Vector3, hs: float) -> Vector3: return gp[a] + f * ((rest[a + 1].length() + rest[a + 2].length()) * 0.96 + 0.085 * hs)

## A reaching hand stays beside or in front of the body: a point behind it is brought round to the side.
func _front(c: Vector3, pos: Vector3, face: float) -> Vector3:
	var d := c - pos; var a := wrapf(atan2(d.x, d.z) - face, -PI, PI); var b := clampf(a, -1.45, 1.45); if a == b: return c
	var l := Vector2(d.x, d.z).length(); return pos + Vector3(sin(face + b) * l, d.y, cos(face + b) * l)

var roll := [0.0, 0.0]                     # twist between forearm and hand, followed without jumps
var roll_w := [0.0, 0.0]
func _arms(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	var fw := Vector3(sin(face), 0, cos(face)); var rt := Vector3(-fw.z, 0, fw.x)       # right hand side
	var R := Court.R + 0.012
	var hs := model.height / 1.85
	var spun := Quaternion(Vector3.UP, wrapf(face - face_l, -PI, PI) if face_l < 1e6 else 0.0); face_l = face; low_s *= exp(-dt * (11.0 if p.act in FINISH or p.act == Act.PASS and p.info.get("st", "") == "over" else 3.0))
	if has and m.bstate == MatchSim.B.DRIBBLE: hold_t = 0.0; drib = m.db.hand
	else: hold_t += dt
	round_ = p.act == Act.PASS and p.info.get("st", "") == "behind"
	if p.act != Act.PASS or has: pass_d = Vector3.ZERO
	elif pass_d == Vector3.ZERO and m.bstate == MatchSim.B.PASS: pass_d = m.ball.vel.normalized()
	spent = move_toward(spent, 1.0 if p.air and p.vy < -0.5 and p.act in [Act.BLOCK, Act.REBOUND] and not has and ball.distance_to(pos + Vector3.UP * p.reach) > 1.2 else (spent if not p.air and p.act == Act.LAND else 0.0), dt * 5.5)
	round_to = move_toward(round_to, p.arm if p.air and p.act in [Act.BLOCK, Act.REBOUND] else 0.0, dt * 11.0)
	pole.fill(Vector3(0.90, -0.25, 0.20) if p.act == Act.DUNK and p.t > p.info.takeoff else HANG)
	if not p.air and (ball.y - pos.y > p.data.height * 0.70) and (p.act == Act.CATCH and has or m.passing.get("to", -1) == p.id and m.bstate == MatchSim.B.PASS): pole.fill(Vector3(0.75, -0.35, 0.60))          # a high ball is taken with the elbows in front of the face, not behind the ears
	for k in 2:                                           # 0 left, 1 right
		var sg := -1.0 if k == 0 else 1.0; var a := L_ARM + 1 if k == 0 else R_ARM + 1
		var ro := clampf(round_to, -0.50 if k == 0 else -0.95, 0.95 if k == 0 else 0.50); var fb := fw.rotated(Vector3.UP, ro); var rb := rt.rotated(Vector3.UP, ro)          # further to its own side than across him
		var free := false; var lowered := false; var w := 0.0; var n := Vector3.DOWN; var f := fw; var c := ball; var cr := 0.25; var fast := 18.0; if k == 0: own_t = own_t + dt if has else 0.0
		if has and m.bstate == MatchSim.B.DRIBBLE:
			var swap: bool = m.db.get("air", false) and m.db.to != m.db.hand; var on: bool = (m.db.to if m.db.get("air", false) else m.db.hand) == int(sg)
			var u := clampf((m.db.t + al) / 60.0 / maxf(m.db.get("Tair", 0.4), 0.1), 0.0, 1.0) if swap else 0.0
			if swap and m.db.get("behind", false): pole[k] = Vector3(0.20, -0.65, -0.75)
			if swap and on:                                # the free hand waits on its own side and meets the ball as it comes up
				var back: bool = m.db.get("behind", false); var meet := smoothstep(0.40, 0.85, u); var at: Vector3 = pos + rt * sg * (0.52 if back else 0.44) + fw * (0.14 if back else 0.34) + Vector3.UP * (m.db.h0 + 0.02)
				w = 1.0; fast = lerpf(9.0, 28.0, meet); cr = 0.3; c = at.lerp(Vector3(ball.x, maxf(ball.y, m.db.h0), ball.z), meet); n = Vector3.DOWN - rt * sg * 0.8 * (1.0 - meet); f = (fw * 0.9 - rt * sg * 0.35).normalized()
			elif swap:                                     # the pushing hand goes through after the ball
				w = 1.0 - smoothstep(0.22, 0.42, u); fast = 40.0; c = Vector3(ball.x, m.db.h0 - 0.35 * minf(u, 0.4), ball.z); n = Vector3.DOWN - rt * sg * (0.5 + u); f = (fw * (0.9 if not m.db.get("behind", false) else 0.2) + Vector3.DOWN * 0.4 - rt * sg * 0.5).normalized()
			elif on:
				w = 1.0; fast = 40.0; cr = 0.22; var flex := 0.0             # wrist: + pushed down through the ball, - laid back under the hand
				if m.db.get("air", false):                 # follows through after the push, then rises again and is moving with the ball when they meet
					var u2 := clampf((m.db.t + al) / 60.0 / maxf(m.db.get("Tair", 0.4), 0.1), 0.0, 1.0); var hr: float = m.db.get("hr", m.db.h0); var u3 := u2 * u2 * u2; var uu := u2 * u2
					var hand_y: float = (2 * u3 - 3 * uu + 1) * hr + (u3 - 2 * uu + u2) * -0.95 + (3 * uu - 2 * u3) * m.db.h0 + (u3 - uu) * BallPlay.V_CATCH * m.db.get("Tair", 0.4)
					c.y = maxf(ball.y, hand_y); flex = 0.85 * (1.0 - smoothstep(0.25, 0.70, u2)) - 0.30 * smoothstep(0.55, 1.0, u2)
				else:
					var u2 := clampf((m.db.t + al) / maxf(m.db.T, 1.0), 0.0, 1.0); flex = lerpf(-0.30, 0.85, smoothstep(0.45, 1.0, u2))
				var ahead := (fw * 0.93 - rt * sg * 0.30).normalized(); n = Vector3.DOWN * cos(flex) - ahead * sin(flex); f = ahead * cos(flex) + Vector3.DOWN * sin(flex)
			else: w = 0.0
		elif has:
			w = 1.0; fast = 40.0
			var one: bool = p.act in [Act.LAYUP, Act.DUNK] and Finish.one(p); var st: String = p.info.get("st", "")
			var ready: bool = p.act in [Act.LAYUP, Act.DUNK] and p.t > p.info.takeoff
			var sd: float = p.info.get("side", 1.0)
			n = -rt * sg; f = (fw * 0.55 + Vector3.UP * 0.75).normalized(); cr = 0.35
			if p.act == Act.SHOT:
				var u := clampf((p.t - 6) / 12.0, 0.0, 1.0)
				if k == 1: n = (-rt * (1.0 - u) + (fw * 0.72 + Vector3.UP * 0.7) * u).normalized(); f = (Vector3.UP * 0.9 - fw * 0.5 * u + fw * 0.4 * (1.0 - u)).normalized()
			elif ready and one:
				if sg == sd and p.act == Act.LAYUP and st == "hook": var hd := Vector3(-pos.x, 0, -pos.z).normalized(); n = (hd * 0.55 + Vector3.UP * 0.75).normalized(); f = (Vector3.UP * 0.8 + hd * 0.2 + rt * sg * 0.3).normalized()          # under the ball, over the head, the wrist sends it to the ring
				elif sg == sd and p.act == Act.LAYUP and st in ["overhand", "spin", "floater", "tip"]: n = (fw * 0.85 + Vector3.UP * 0.35).normalized(); f = (Vector3.UP * 0.85 - fw * 0.15).normalized()          # the hand behind the ball
				elif sg == sd: n = (fw * 0.5 + Vector3.UP).normalized() if p.act == Act.LAYUP else (fw * 0.75 + Vector3.DOWN * 0.45).normalized(); f = (Vector3.UP * 0.7 + fw * 0.6).normalized() if p.act == Act.LAYUP else (Vector3.UP * 0.6 + fw * 0.8).normalized()
				elif st == "hook": w = 0.75; var hd := Vector3(-pos.x, 0, -pos.z).normalized(); c = pos + hd * 0.34 + Vector3.UP * p.data.height * 0.70; n = hd; f = (Vector3.UP + rt * sg * 0.4).normalized()          # the other arm keeps the man off
				else: w = 1.0 if p.info.has("ct") and p.t < p.info.ct + 11 else 0.0          # a ball that changes hands in the air is in both for a moment
			elif p.act == Act.PASS: var h_ := _pass_hand(p, k, sg, fw, rt); w = h_[0]; n = h_[1]; f = h_[2]
			elif p.act == Act.CATCH and st == "one" and sg != p.info.get("s", 1.0): w = smoothstep(0.04, 0.20, own_t)          # taken in one hand, the other joins
			elif ready: n = (-rt * sg * 0.6 + fw * 0.5).normalized(); f = (Vector3.UP + fw * 0.5).normalized()
		elif not five.is_empty() and five.k == k and p.act in [Act.NONE, Act.LAND]: w = 1.0; c = five.at - five.to * 0.015; n = five.n; f = five.f; fast = 34.0; cr = 0.08
		elif p.act == Act.FALL: var dn := floored(p, al); w = dn; c = pos - fw * 0.52 + rt * 0.34 * sg + Vector3.UP * 0.06; n = Vector3.DOWN; f = (-fw * 0.4 + rt * sg).normalized(); fast = 14.0; pole[k] = Vector3(0.6, 0.2, -0.8)
		elif p.act == Act.SHOT and p.info.get("done", false) or p.act == Act.LAND and land_from.get("c", "") == "shot" and p.t < 2:
			var gone := smoothstep(0.0, 9.0, p.t + al - float(p.info.get("rel", 24)) if p.act == Act.SHOT else 9.0)
			if k == 1: w = 0.95; var d := (fw * 0.40 + Vector3.UP).normalized(); f = (fw * 0.80 + Vector3.DOWN * 0.60).normalized(); n = (Vector3.DOWN * 0.80 - fw * 0.60).normalized(); c = gp[a] + d * (rest[a + 1].length() + rest[a + 2].length()) * 0.985 + f * 0.085 * hs; cr = 0.75; fast = 24.0          # the arm stays up, the wrist has gone through the ball (CR-045)
			else: w = 0.9; c = pos + fw * lerpf(0.36, 0.40, gone) - rt * lerpf(0.14, 0.27, gone) + Vector3.UP * lerpf(p.reach - 0.05, p.data.height * 0.86, gone); n = (rt * 0.85 + fw * 0.25).normalized(); f = (Vector3.UP * 0.85 + fw * 0.45).normalized(); cr = 0.40          # the other only held it: it comes off and sinks
		elif p.act in [Act.LAYUP, Act.DUNK] and p.info.has("oop") and not p.info.get("lost", false):          # on his way up to a high pass: he runs with his arms, then both hands go to where the ball will be
			var go: int = p.info.takeoff; var up := smoothstep(float(go) - 6.0, float(go) + 6.0, p.t + al); w = up; c = (pos + fw * 0.30 + rt * 0.12 * sg + Vector3.UP * (p.reach - 0.10)).lerp(_front(ball, pos, face), smoothstep(1.3, 0.5, ball.distance_to(pos + fw * 0.30 + Vector3.UP * p.reach))); n = (-rt * sg + fw * 0.2).normalized(); f = Vector3.UP; fast = 20.0
		elif p.act == Act.LAYUP and p.info.get("lost", false) and p.air: w = 0.7 * smoothstep(20.0, 6.0, p.t - p.info.rel) if sg == p.info.side or p.info.get("st", "") == "power" else 0.0; c = pos + fw * 0.40 + rt * 0.14 * sg + Vector3.UP * p.reach; n = (Vector3.UP + fw * 0.4).normalized(); f = (fw + Vector3.UP * 0.4).normalized()
		elif p.act == Act.DUNK and p.info.has("hang"):
			w = 1.0 if p.info.get("two", false) or sg == p.info.side else 0.0; c = Vector3(0, Court.HOOP_Y, 0) - fw * 0.225 + rt * 0.09 * sg; n = (fw + Vector3.DOWN * 0.3).normalized(); f = (Vector3.UP * 0.8 + fw * 0.6).normalized(); cr = 1.1; fast = 60.0
		elif p.act == Act.PASS and p.t >= p.info.get("rel", 7) and (p.info.get("st", "chest") in ["chest", "over"] or p.info.st in ["one", "nolook"] and sg == p.info.get("s", 1.0)): var h_ := _throw(p, a, sg, rt, hs); w = h_[0]; c = h_[1]; n = h_[2]; f = h_[3]; fast = 38.0 if p.info.get("st", "chest") in ["chest", "over"] else 90.0
		elif p.act == Act.PASS and p.t >= p.info.get("rel", 7): var h_ := _pass_after(p, sg, pos, fw, rt); w = h_[0]; c = h_[1]; n = h_[2]; f = h_[3]; pole[k] = Vector3(0.90, 0.20, -0.40) if p.info.st == "behind" else pole[k]
		elif p.act == Act.BLOCK and p.info.get("st", "") == "swat" and k == 1:          # through the ball, across and down
			var v := clampf((p.t + al - p.info.hit) / 9.0, 0.0, 1.0); w = 1.0 - 0.4 * smoothstep(0.7, 1.0, v); c = pos + fw * lerpf(0.34, 0.50, v) - rt * lerpf(-0.08, 0.42, v) + Vector3.UP * (p.reach - 0.62 * v * v); n = (fw * 0.6 - rt * v + Vector3.DOWN * 0.5 * v).normalized(); f = (Vector3.UP * (1.0 - v) + fw * 0.7 * v - rt * 0.5 * v + Vector3.UP * 0.1).normalized()
		elif p.act == Act.BLOCK and p.info.get("st", "") == "pin" and p.t - p.info.hit < 14: w = 1.0 if k == 1 else 0.7; c = pos + fw * 0.46 + rt * 0.13 * sg + Vector3.UP * (p.reach - (0.02 if k == 1 else 0.20)); n = fw; f = (Vector3.UP + rt * 0.15 * sg).normalized()          # flat against the glass
		elif p.act == Act.BLOCK and p.t > 2:
			w = 1.0 if k == 1 else 0.35; c = pos + fb * 0.30 + rb * 0.08 * sg + Vector3.UP * (p.reach - (0.0 if k == 1 else 0.35)); n = (fb + Vector3.DOWN * 0.2).normalized(); f = (Vector3.UP + fb * 0.2).normalized(); lowered = true
			var to_b := ball - gp[a]; var arm_ := rest[a + 1].length() + rest[a + 2].length(); if k == 1 and p.air and to_b.y > 0.05 and to_b.dot(fw) > 0.0: c = c.lerp(ball - to_b.normalized() * R, smoothstep(arm_ * 1.7, arm_ * 1.15, to_b.length()))          # the hand goes for the ball, wherever it is let go (CR-237)
		elif p.act == Act.REBOUND and p.t > 2: w = 1.0; c = pos + fb * 0.26 + rb * 0.14 * sg + Vector3.UP * (p.reach - 0.02); n = (fb * 0.4 - rb * sg).normalized(); f = Vector3.UP; lowered = true
		elif p.act == Act.LAND and land_from.get("c", "") == "jump": w = 0.85; c = pos + fw * 0.44 + rt * 0.30 * sg + Vector3.UP * p.data.height * lerpf(lerpf(1.02, 0.76, spent), 0.62, smoothstep(0.0, 9.0, p.t + al)); n = (fw * 0.5 + Vector3.DOWN).normalized(); f = (fw + Vector3.UP * 0.3).normalized()          # the arms come down in front of him, not over the crown
		elif p.act == Act.STEAL and sg == poke and p.t < 17: var h_ := _poke(p, sg, pos, fw, rt, ball, R); w = 1.0; c = h_[0]; n = h_[1]; f = h_[2]; cr = 0.12; fast = 23.0
		elif p.act == Act.STEAL: w = 0.8; c = pos + fw * 0.34 + rt * 0.50 * sg + Vector3.UP * p.data.height * (0.60 if sg != poke else 0.48); n = (fw - rt * sg * 0.2).normalized(); f = (rt * sg * 0.7 + Vector3.UP * 0.7).normalized(); fast = 10.0          # the other one keeps guarding, and so does this one afterwards
		elif claim > 0.1 and ball.y - pos.y > 0.9:            # both hands go up to a rebound
			w = claim; c = _front(Vector3(ball.x, minf(ball.y, pos.y + p.reach + 0.05), ball.z), pos, face); n = (-rt * sg + fw * 0.25).normalized(); f = Vector3.UP; fast = 22.0
		elif p.hands_up:
			free = true; w = 1.0; f = (Vector3.UP + fw * 0.38 + rt * 0.12 * sg).normalized(); c = _above(a, f, hs); n = fw; fast = 14.0
			var hand: Vector3 = (gp[a + 2] if ik_w[k] < 0.05 else ik_t[k] + pos) - gp[a]
			if hand.y < 0.12 * hs and hand.dot(fw) < 0.22 * hs: c = gp[a] + (fw * 0.44 + rt * 0.10 * sg - Vector3.UP * 0.02) * hs; fast = 22.0          # on the run the arm has just swung back: it comes forward first and goes up from there, not up behind his shoulder
		elif p.screening: w = 0.9; c = pos + fw * maxf(0.27, maxf((gp[2] - pos).dot(fw), (gp[a] - pos).dot(fw)) + 0.22 * hs) + rt * 0.05 * sg + Vector3.UP * minf(p.data.height * 0.58, gp[a].y - pos.y - 0.12 * hs); n = -fw; f = -rt * sg
		elif p.stance: w = 0.65; c = pos + fw * 0.34 + rt * 0.52 * sg + Vector3.UP * p.data.height * (0.62 if k == 0 else 0.50); n = (fw - rt * sg * 0.2).normalized(); f = (rt * sg * 0.7 + Vector3.UP * 0.7).normalized(); fast = 10.0
		elif m.passing.get("to", -1) == p.id and m.bstate == MatchSim.B.PASS:
			var meet := smoothstep(3.6, 1.7, ball.distance_to(pos + Vector3.UP * p.data.height * 0.7))          # the hands go to meet the ball
			var lat := (ball - pos).dot(rt); var far_ := smoothstep(0.30, 0.46, absf(lat)) * meet if lat * sg < 0.0 else 0.0          # a wide one is reached for with the near hand only
			w = (0.9 + 0.1 * meet) * (1.0 - 0.75 * far_); c = (pos + fw * 0.42 + rt * 0.13 * sg + Vector3.UP * p.data.height * 0.72).lerp(_front(ball, pos, face), meet); n = (fw * (1.0 - meet) - rt * sg * (0.4 + meet)).normalized(); f = (Vector3.UP + fw * meet).normalized(); fast = 12.0 + 22.0 * meet
		elif scoop > 0.25 and not has: w = scoop; c = ball if ball.distance_to(gp[a]) < 1.3 else pos + fw * 0.6 + rt * 0.15 * sg + Vector3.UP * 0.35; n = (-rt * sg + Vector3.DOWN * 0.3).normalized(); f = (fw + Vector3.DOWN * 0.5).normalized(); fast = 14.0
		elif p.calling > 0 and m.offense == p.team and k == 1:
			free = true; w = 1.0; f = (Vector3.UP + fw * 0.34 + rt * 0.10 * sg).normalized(); c = _above(a, f, hs); n = fw; fast = 11.0
			var hand: Vector3 = (gp[a + 2] if ik_w[k] < 0.05 else ik_t[k] + pos) - gp[a]
			var way := maxf(smoothstep(0.08, 0.27, hand.dot(fw) / hs), smoothstep(-0.10, 0.08, hand.y / hs)); fast = lerpf(13.0, 12.0, way)
			c = (gp[a] + (fw * 0.44 + rt * 0.10 * sg - Vector3.UP * 0.02) * hs).lerp(c, way)          # forward first, as with both hands: straight up from behind, the elbow swept a third of a metre in one picture (CR-236). One path from one to the other: with a limit between them the hand of a big man hung at his shoulder
		elif joy > 0.0 and m.phase != MatchSim.Phase.LIVE and p.act in [Act.NONE, Act.LAND] and k == 1:          # one arm: the other goes on swinging with his legs
			var beat := sin((JOY - joy) * 13.0); w = smoothstep(0.0, 0.30, joy); fast = 14.0
			if int(sty.cele) == 1: c = gp[a] + fw * (0.40 + 0.03 * beat) * hs - rt * 0.06 * hs + Vector3.UP * (0.02 + 0.07 * beat) * hs; n = -rt; f = (Vector3.UP + fw * 0.15).normalized(); cr = 1.5          # a fist before the chest
			else: free = true; f = (Vector3.UP + fw * 0.16 + rt * (0.14 + 0.08 * beat * float(sty.cele == 2))).normalized(); c = _above(a, f, hs); n = fw; cr = 1.5 if sty.cele == 2 else 0.5          # an arm straight up: a hand, quietly, or a fist
		elif p.act == Act.CELEBRATE and sty.cele > 0:
			var beat := sin(p.t * 0.21 + k * PI * (1.0 if sty.cele == 1 else 0.0)); w = 1.0; c = pos + fw * 0.18 + rt * 0.26 * sg + Vector3.UP * (p.reach - 0.30 + 0.12 * beat); n = fw; f = Vector3.UP; cr = 1.4
		if has and m.bstate != MatchSim.B.DRIBBLE and (p.act != Act.SHOT or p.t < 7) and not (p.air and p.act in [Act.LAYUP, Act.DUNK]):          # a ball that is still down at the knee is picked up with the fingers along the arm, not with a folded wrist
			var ln := c - gp[a]; f = f.lerp(ln.normalized(), smoothstep(0.72, 0.98, ln.length() / (rest[a + 1].length() + rest[a + 2].length() + 0.05)))
		if not has and claim <= 0.1 and (free or p.stance or p.screening or p.hands_up or p.act in [Act.BLOCK, Act.REBOUND, Act.LAND, Act.STEAL] and (sg != poke or p.act != Act.STEAL)):          # arms that hold a place beside the body lean with it
			var about := gp[a] if free else gp[0]; var lk := lq.slerp(Quaternion.IDENTITY, 0.7) if free else lq; c = about + lk * (c - about); n = lk * n; f = lk * f
		if p.act == Act.STEAL and not has: c = _clear_of(c, gp[a], fw, 0.30 * hs)          # the lunge brings the shoulder over the ball, and the arm folded up against it (KI-91)
		if lowered and spent > 0.0: var e := smoothstep(0.0, 1.0, spent); w = lerpf(w, 0.8, e); c = c.lerp(pos + fw * 0.42 + rt * 0.36 * sg + Vector3.UP * p.data.height * 0.74, e); n = n.normalized().lerp((fw * 0.5 + Vector3.DOWN).normalized(), e); f = f.lerp((fw + Vector3.UP * 0.4 + rt * sg * 0.3).normalized(), e)
		n = n.normalized()
		if p.act in [Act.LAYUP, Act.DUNK] and has and ik_w[k] > 0.5:                 # the hand rolls round the ball to its new place, about 8 ticks for a quarter turn
			var from: Vector3 = ik_n[k]; var turn := from.angle_to(n); if turn > 0.001 and turn < PI - 0.01: n = from.slerp(n, minf(1.0, dt * 13.0 / turn)).normalized()
		f = (f - n * f.dot(n)).normalized()
		var tgt := c - n * R - f * 0.085 * hs if has else c - f * 0.085 * hs
		tgt -= pos; ik_t[k] = spun * (ik_t[k] as Vector3)      # the hands turn with the body; only what they do on top of that is limited
		var s := 1.0 - exp(-dt * fast)
		if ik_w[k] < 0.05: ik_t[k] = gp[a + 2] - pos if w > 0.0 else tgt
		# just landed: the arms are still coming down, so they go up for the next ball more slowly
		ik_w[k] = move_toward(lerpf(ik_w[k], w, 1.0 - exp(-dt * (((9.0 if p.info.has("ct") and p.t < p.info.ct + 10 and sg == p.info.side else 18.0) if w > 0.0 else 8.0) if has else ((4.5 if p.act == Act.LAND else 11.0) if w > 0.0 else 6.0)))), w, dt * 1.5)
		if w > 0.0:
			var go: Vector3 = (tgt - ik_t[k]) * (s if not has else lerpf(s, 1.0, smoothstep(0.0, 0.13, own_t) * smoothstep(0.5, 0.95, ik_w[k])))
			ik_t[k] += go.limit_length(dt * (5.0 if m.db.get("behind", false) else (7.2 if foot.on else 8.6))) if has and m.bstate == MatchSim.B.DRIBBLE else (go if has and own_t > 0.13 and (hold_t > 0.2 or drib == int(sg)) and not (p.info.has("ct") and p.t < p.info.ct + 8 and sg == p.info.side) else go.limit_length(dt * ((7.0 if has and hold_t <= 0.2 and p.act == Act.DUNK else 7.6 if p.act == Act.LAYUP else 8.5 if has and hold_t <= 0.2 else 13.0) if p.act != Act.CELEBRATE else 6.0)))          # hands do not move faster than a hard throw
		if w > 0.0: ik_n[k] = n; ik_f[k] = f
		curl[k] = lerpf(curl[k], cr if w > 0.0 else 0.5, 1.0 - exp(-dt * 14.0))
		if ik_w[k] > 0.01:
			# shoulders help the reach
			var goal: Vector3 = ik_t[k] + pos; var sh := gp[a]; var need := (goal - sh); var len_ := rest[a + 1].length() + rest[a + 2].length()
			if need.length() > len_ * 0.92 or need.y > 0.1:
				var lift := clampf(need.y * 0.35, 0.0, 0.42) + clampf((need.length() - len_ * 0.92) * 1.5, 0.0, 0.3)
				var ax := Vector3(0, 0, 1) * sg * -1.0
				var dq := g[2] * Quaternion(ax, lift * ik_w[k]) * g[2].inverse()
				g[a - 1] = dq * g[a - 1]; var np := gp[a - 1] + dq * (gp[a] - gp[a - 1]); var mv := np - gp[a]
				gp[a] = np; gp[a + 1] += mv; gp[a + 2] += mv
			if has and m.bstate == MatchSim.B.DRIBBLE and w >= 1.0 and not p.air and not foot.on: low_s = clampf(low_s + maxf(need.length() - len_ * 0.99, 0.0) * minf(dt * 20.0, 1.0), 0.0, model.hip * 0.16)
			if p.air and w >= 1.0 and (has or p.info.has("hang")):
				var gap := goal - gp[a]; var over := gap.length() - len_ * 0.99
				if over > 0.0 and stretch.length() < 0.6:
					var sh_ := gap.normalized() * minf(over, dt * (2.8 if p.act == Act.LAYUP else 1.2)); var gone_ := gp[0] - pos - hips_at
					if hips_at != Vector3.INF and gone_.length() < 0.5: sh_ = (gone_ + sh_).limit_length(maxf(0.048 * dt * 60.0, gone_.length())) - gone_
					stretch += sh_          # leans into it; never lifted to the ball in one frame (CR-025)
					for i in NB: gp[i] += sh_
			var wrist := g[a + 1].inverse() * g[a + 2]; _ik(a, goal, ik_w[k], Vector3.UP); roll_w[k] = move_toward(roll_w[k], 1.0 if free else 0.0, dt * 14.0)
			if free: g[a + 2] = g[a + 1] * wrist             # on its way up the hand follows the forearm
			var fd: Vector3 = ik_f[k]; var nd: Vector3 = ik_n[k]; var fore := (gp[a + 2] - gp[a + 1]).normalized(); var bent := fore.angle_to(fd); var most := 1.45 if p.act == Act.SHOT else (0.35 if free else 1.22)
			if bent > most and bent < PI - 0.02:              # a wrist bends 70 degrees, a shooter's a little more; the arm then moves so that the palm stays on the ball
				fd = fore.slerp(fd, most / bent).normalized(); nd = (nd - fd * nd.dot(fd)).normalized()
				if has: _ik(a, goal - (nd - (ik_n[k] as Vector3)) * R - (fd - (ik_f[k] as Vector3)) * 0.085 * hs, ik_w[k], Vector3.UP)
			var x := fd * -sg; var y := -nd
			var hq := Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion()
			g[a + 2] = g[a + 2].slerp(hq, ik_w[k])
			if p.act == Act.FALL:                             # a palm that looks for the floor turns no further than the forearm can take it; the rest comes when the arm is down
				var tq := g[a].inverse() * g[a + 2]; var tt := wrapf(2.0 * atan2(tq.x, tq.w), -PI, PI); g[a + 2] = g[a + 2] * Quaternion(Vector3.RIGHT, clampf(tt, -1.66, 1.66) - tt)
			if roll_w[k] > 0.0:                               # a raised palm is turned by the whole arm: most of the twist belongs to the forearm and the shoulder, not to the wrist
				var q := g[a + 1].inverse() * g[a + 2]; var tw: float = roll[k] + wrapf(2.0 * atan2(q.x, q.w) - (roll[k] as float), -PI, PI); roll[k] = tw; var fa := (gp[a + 2] - gp[a + 1]).normalized() * -sg; var ua := (gp[a + 1] - gp[a]).normalized() * -sg
				g[a + 1] = Quaternion(fa, tw * 0.75 * roll_w[k]) * g[a + 1]; g[a] = Quaternion(ua, tw * 0.35 * roll_w[k]) * g[a]
		else:                                                 # remember where the clip holds the elbow, so that taking over the arm starts from there
			var arm := (gp[a + 2] - gp[a]).normalized(); var el := gp[a + 1] - gp[a]; el -= arm * el.dot(arm); var ri := g[0].inverse()
			elbow[k] = ri * el.normalized() if el.length() > 0.004 else Vector3.ZERO; elbow_u[k] = ri * arm; elbow_v[k] = ri * (gp[a + 1] - gp[a]).normalized()

## The hand that goes for the ball (CR-047): drawn in low on its own side, up into the ball where it really is, then on through it. [place, palm, fingers]
func _poke(p: PlayerSim, sg: float, pos: Vector3, fw: Vector3, rt: Vector3, ball: Vector3, R: float) -> Array:
	var t := p.t + al; var out := smoothstep(1.5, 6.5, t); var on := smoothstep(9.5, 15.0, t); var d := ball - pos; var y := clampf(d.y, 0.42, 1.30); d.y = 0.0
	var a := clampf(atan2(d.dot(rt), d.dot(fw)), -1.0, 1.0); var way := fw * cos(a) + rt * sin(a); var n := (way * 0.45 + Vector3.UP * 0.55 - rt * sg * 0.55).normalized()
	var at := pos + way * clampf(d.length(), 0.30, 0.95) + Vector3.UP * y - n * R; var low: Vector3 = pos + fw * 0.26 + rt * sg * 0.44 + Vector3.UP * p.data.height * 0.40
	return [low.lerp(at, out) + (Vector3.UP * 0.20 - rt * sg * 0.34 - way * 0.06) * on, n, (way + Vector3.UP * 0.10).normalized()]

## A place for a hand that is no nearer to the shoulder than an arm folds: a nearer one moves ahead of it and down.
static func _clear_of(c: Vector3, sh: Vector3, fw: Vector3, near: float) -> Vector3:
	var d := (fw * 0.90 + Vector3.DOWN * 0.45).normalized(); var v := c - sh; var ahead := v.dot(d); var off := (v - d * ahead).length()
	return c if off >= near else c + d * maxf(sqrt(near * near - off * off) - ahead, 0.0)

## Hands on the ball before a pass leaves them: [weight, palm, fingers] (CR-028 F4).
func _pass_hand(p: PlayerSim, k: int, sg: float, fw: Vector3, rt: Vector3) -> Array:
	var u := clampf((p.t + al) / float(p.info.get("rel", 7)), 0.0, 1.0); var s: float = p.info.get("s", 1.0); var n := -rt * sg; var f := (fw * 0.55 + Vector3.UP * 0.75).normalized()
	match p.info.get("st", "chest"):
		"over": return [1.0, (fw * 0.35 - rt * sg).normalized(), (Vector3.UP - fw * 0.25).normalized()]
		"one":
			var to := (fw * 0.85 + rt * s * 0.55).normalized()
			if sg == s: return [1.0, n.slerp(to, 0.85 * smoothstep(0.25, 1.0, u)).normalized(), (Vector3.UP * 0.8 + rt * s * 0.35).normalized()]
			return [1.0 - smoothstep(0.55, 0.85, u), n, f]
		"nolook": return [1.0 if sg != s else 1.0 - smoothstep(0.75, 1.0, u), n, f]
		"behind":
			if sg == s: return [1.0 - smoothstep(0.40, 0.62, u), n, f]
			var a := Passing.round_back(p, u); var out := rt * sin(a) + fw * cos(a); var on := (rt * cos(a) - fw * sin(a)) * -s; var v := smoothstep(0.38, 0.80, u)          # the way it goes round him
			pole[k] = (pole[k] as Vector3).lerp(Vector3(0.90, 0.20, -0.40), v); return [1.0, n.slerp((on * 0.55 - out * 0.65).normalized(), v).normalized(), f.slerp((on * 0.8 + Vector3.DOWN * 0.45).normalized(), v).normalized()]
	return [1.0, n, f]

## And after it (CR-041): the arm that threw goes out after the ball, stays there for a moment and comes down. [weight, place, palm, fingers]
var pass_d := Vector3.ZERO                  # the way the ball left his hands
func _throw(p: PlayerSim, a: int, sg: float, rt: Vector3, hs: float) -> Array:
	var v := clampf((p.t + al - p.info.get("rel", 7)) / 11.0, 0.0, 1.0); var d := pass_d if pass_d != Vector3.ZERO else g[2] * Vector3.BACK; var low := smoothstep(0.62, 1.0, v); d = (d + Vector3.DOWN * 0.5 * low).normalized()
	var arm := rest[a + 1].length() + rest[a + 2].length(); return [0.97 * (1.0 - 0.45 * low), gp[a] + d * arm * 0.99 + d * 0.085 * hs - rt * sg * 0.03, (Vector3.DOWN * 0.75 + rt * sg * 0.30 + d * 0.30).normalized(), d]

## The other arm, and the one that went round his back.
func _pass_after(p: PlayerSim, sg: float, pos: Vector3, fw: Vector3, rt: Vector3) -> Array:
	var v := clampf((p.t + al - p.info.rel) / 11.0, 0.0, 1.0); var s: float = p.info.get("s", 1.0); var h: float = p.data.height; var side := rt * s
	if p.info.st == "nolook": return [0.9 * (1.0 - smoothstep(0.55, 1.0, v)), pos + side * 0.36 + fw * 0.30 + Vector3.UP * h * 0.66, (side * 0.4 + Vector3.DOWN).normalized(), side]
	if p.info.st != "behind" or sg == s: return [0.0, pos, fw, Vector3.UP]
	return [0.95 * (1.0 - smoothstep(0.15, 0.7, v)), pos - fw * 0.33 + rt * s * 0.12 + Vector3.UP * h * 0.50, (fw * 0.6 + rt * s * 0.4).normalized(), (rt * s * 0.9 + Vector3.DOWN * 0.3).normalized()]

func _write(dt: float) -> void:
	var sk := model.skel; var inv := model.global_transform.basis.get_rotation_quaternion().inverse()
	sk.set_bone_pose_position(0, model.global_transform.affine_inverse() * gp[0]); sk.set_bone_pose_rotation(0, inv * g[0])
	for i in range(1, NB): sk.set_bone_pose_rotation(i, g[PAR[i]].inverse() * g[i])
	# toes stay flat while the heel lifts
	for k in 2:
		var f: int = 15 if k == 0 else 18; var fd := g[f] * Vector3(0, 0, 1); var pit := asin(clampf(-fd.y, -1.0, 1.0))
		sk.set_bone_pose_rotation(19 + k, Quaternion(Vector3.RIGHT, -clampf(pit, 0.0, 0.8) if gp[f].y - model.global_position.y < 0.35 else 0.0))
	# swinging hair: a damped point that trails the head
	var root := gp[4] + g[4] * rest[21]; var aim := g[4] * (rest[22].normalized() if rest[22].length() > 0.01 else Vector3.DOWN)
	aim = (aim + Vector3.DOWN * 0.5).normalized()
	if tail_p == Vector3.ZERO or tail_p.distance_to(root) > 2.0: tail_p = root + aim * 0.3; tail_v = Vector3.ZERO
	var h := minf(dt, 0.033)
	tail_v += ((root + aim * 0.3 - tail_p) * 90.0 - tail_v * 9.0 + Vector3.DOWN * 2.0) * h; tail_p += tail_v * h
	tail_p = root + (tail_p - root).normalized() * 0.3
	var bend := Quaternion(aim, (tail_p - root).normalized())
	var ql := g[4].inverse() * Quaternion.IDENTITY.slerp(bend, 0.7) * g[4]
	sk.set_bone_pose_rotation(21, ql); sk.set_bone_pose_rotation(22, ql)

## Far from the ball he is worked out in every second picture only (CR-078 football, CR-082 basketball). He is drawn one picture late: half-way between his last two poses in the one picture, as worked out in the next. The four pictures before and after bring the delay in and out.
const BONES := 23
const SWING := 7.4                          # m/s past the body: a leg that does not strike
var behind := 0.0                            # how late he is drawn, in pictures
var skipped := false                         # this picture was not worked out
var since_skip := 9                          # pictures since the last one that was not
var owed := 0.0                              # s that passed in it
var passed := Vector3.ZERO                   # where he was then
var drawn_for: Array = []                    # the pose of this picture when it is that of the one before, in which he was left out: [turn, turns of the bones, hips]. The replay keeps it
var older: Array = []                        # [place, turn, hips in the model, turns of the bones]
var newer: Array = []
var apart := 0.0                             # s between those two
var late_by := Vector3.ZERO                  # from where he was worked out to where he is drawn
var worked_at := Vector3.ZERO                # where he was when he was worked out last
var aloft := false
var still_feet := true                       # in between both feet are put on the straight line between their two places; turning the joints half-way alone lets a standing foot slide and a swinging one hurry
## calm: he may be drawn late. turn_: and this is a picture in which he may be left out. work: works him out, with the time that has passed since the last time.
func late(pos: Vector3, air: bool, dt: float, calm: bool, turn_: bool, work: Callable) -> void:
	if newer.size() and calm or not calm and not still_feet: behind = move_toward(behind, 1.0 if calm else 0.0, 0.25)
	drawn_for = []; since_skip += 1; skipped = calm and turn_ and behind >= 1.0 and since_skip > 1 and owed == 0.0
	if skipped: since_skip = 0; owed = dt; passed = pos; _put(newer); return
	joy = maxf(0.0, joy - dt)
	var gap := dt + owed; var left_out := owed > 0.0; owed = 0.0; worked_at = pos; aloft = air; work.call(gap)
	if still_feet and not calm: behind = _catch_up(dt, gap)
	if behind <= 0.0 and not calm: older = []; newer = []; late_by = Vector3.ZERO; return
	apart = gap; older = newer; newer = _seen()
	if older.is_empty() or (older[0] as Vector3).distance_to(newer[0]) > 1.0: behind = 0.0; late_by = Vector3.ZERO; return
	var w := 1.0 - behind * dt / maxf(gap, 1e-5); if w < 1.0: _put(older, newer, w, passed if left_out and behind >= 1.0 else Vector3.INF)
## Brings him back to the present, in four pictures or as many as his legs need: then he has more than a picture's way to go in a picture, and no foot may pass the body quicker than a foot can (CR-048).
var feet_to := [Vector3.ZERO, Vector3.ZERO]
var foot_rel := [Vector3.INF, Vector3.INF]   # both ankles as they were drawn, seen from the body
var arm_rel := []                            # elbows and wrists likewise
const ARMS := [7, 8, 11, 12]; const ARM_STEP := 0.28          # m in a picture: an arm that has waited does not fly to its new place either (CR-230)
func _catch_up(dt: float, gap: float) -> float:
	var to := maxf(behind - 0.25, 0.0); if newer.is_empty() or foot_rel[0] == Vector3.INF: return to
	var may := (FLICK + 1.6 * (worked_at - (newer[0] as Vector3)).length() / maxf(gap, 1e-5)) * dt
	for n in 3:
		var w := 1.0 - to * dt / maxf(gap, 1e-5); var most := 0.0
		for k in 2: most = maxf(most, ((newer[4][k] as Vector3) - (newer[0] as Vector3)).lerp(gp[15 if k == 0 else 18] - worked_at, w).distance_to(foot_rel[k]))
		var arm := 0.0; if arm_rel.size() == 4: for k in 4: arm = maxf(arm, (newer[6][k] as Vector3).lerp(gp[ARMS[k]] - worked_at, w).distance_to(arm_rel[k]))
		if most <= may and arm <= ARM_STEP: return to
		to = lerpf(to, behind, 0.5)
	return behind
func _seen() -> Array:
	var q: Array[Quaternion] = []; var sk := model.skel; for b in BONES: q.append(sk.get_bone_pose_rotation(b))
	var low := [false, false]; for k in 2: var f := 15 if k == 0 else 18; low[k] = gp[f].y + (g[f] * Vector3(0, -model.ankle, Gait.BALL)).y - worked_at.y < 0.010 and not aloft
	return [model.position, model.rotation.y, sk.get_bone_pose_position(0), q, [gp[15], gp[18]], low, ARMS.map(func(b: int) -> Vector3: return gp[b] - worked_at)]
## Between a picture in which a foot stands and one in which it is on its way it has not gone half of that way: a foot leaves the floor slowly and is slow again when it comes down. Half-way it would be drawn sliding over the floor.
const EASE := 1.45                           # 1: half of the way at half-time, and he slides; 2: he is so late that the other half is quicker than a leg
func _foot_between(k: int, a: Array, b: Array, w: float) -> void:
	var x := w if a[5][k] == b[5][k] else pow(w, EASE) if a[5][k] else 1.0 - pow(1.0 - w, EASE); var from: Vector3 = a[4][k]; var to_: Vector3 = b[4][k]
	var body: Vector3 = b[0] - a[0]; var far := (to_ - from - body).length(); var most := SWING * 0.95 * apart + 1.6 * body.length()          # and in neither half quicker than a leg
	if far > 0.01: x = clampf(x, 1.0 - most * (1.0 - w) / far, maxf(most * w / far, 1.0 - most * (1.0 - w) / far))
	var h_ := w if not still_feet or a[5][k] == b[5][k] else 1.0 - pow(1.0 - w, EASE) if a[5][k] else pow(w, EASE)          # up before it goes, and down when it is there
	var to := Vector3(lerpf(from.x, to_.x, x), lerpf(from.y, to_.y, h_), lerpf(from.z, to_.z, x)); feet_to[k] = to
	var sk := model.skel; var t := 13 if k == 0 else 16; var q0 := Quaternion(Vector3.UP, model.rotation.y); var hips_q := q0 * sk.get_bone_pose_rotation(0); var hip_ := model.position + q0 * sk.get_bone_pose_position(0) + hips_q * rest[t]
	var tq := hips_q * sk.get_bone_pose_rotation(t); var knee_ := hip_ + tq * rest[t + 1]; var sq := tq * sk.get_bone_pose_rotation(t + 1); var foot_ := knee_ + sq * rest[t + 2]
	if still_feet and foot_.distance_squared_to(to) < 4e-6: return          # 2 mm: the joints half-way have put it there already
	var fq := sq * sk.get_bone_pose_rotation(t + 2)
	var la := rest[t + 1].length(); var lb := rest[t + 2].length(); var d := to - hip_; var l := clampf(d.length(), absf(la - lb) + 0.01, (la + lb) * 0.997); var u := d.normalized(); var bend := (knee_ - hip_) - u * (knee_ - hip_).dot(u); if bend.length() < 0.004: return
	var on := (la * la + l * l - lb * lb) / (2.0 * l); var e := hip_ + u * on + bend.normalized() * sqrt(maxf(la * la - on * on, 0.0)); var h := hip_ + u * l
	var tq2 := Quaternion((knee_ - hip_).normalized(), (e - hip_).normalized()) * tq; var sq2 := Quaternion((foot_ - knee_).normalized(), (h - e).normalized()) * sq
	sk.set_bone_pose_rotation(t, (hips_q.inverse() * tq2).normalized()); sk.set_bone_pose_rotation(t + 1, (tq2.inverse() * sq2).normalized()); sk.set_bone_pose_rotation(t + 2, (sq2.inverse() * fq).normalized())
func _put(a: Array, b: Array = [], w := 0.0, at := Vector3.INF) -> void:
	var sk := model.skel; var qa: Array[Quaternion] = a[3]
	if b.is_empty():
		model.position = a[0]; model.rotation.y = a[1]; sk.set_bone_pose_position(0, a[2]); for i in BONES: sk.set_bone_pose_rotation(i, qa[i])
	else:
		var qb: Array[Quaternion] = b[3]; model.position = at if at != Vector3.INF else (a[0] as Vector3).lerp(b[0], w); model.rotation.y = lerp_angle(a[1], b[1], w); sk.set_bone_pose_position(0, (a[2] as Vector3).lerp(b[2], w))
		for i in BONES: sk.set_bone_pose_rotation(i, qa[i].slerp(qb[i], w))
		for k in 2:
			if a[5][k] != b[5][k] or still_feet: _foot_between(k, a, b, w)
		if at != Vector3.INF and not still_feet:          # only football has a tape
			var q: Array[Quaternion] = []; for i in BONES: q.append(sk.get_bone_pose_rotation(i))
			drawn_for = [model.rotation.y, q, sk.get_bone_pose_position(0)]
	if still_feet: for k in 2: foot_rel[k] = (a[4][k] as Vector3) - (a[0] as Vector3) if b.is_empty() else feet_to[k] - model.position
	if still_feet: arm_rel = a[6] if b.is_empty() else range(4).map(func(k: int) -> Vector3: return (a[6][k] as Vector3).lerp(b[6][k], w))
	late_by = model.position - worked_at
## A joint where it is drawn.
func seen(b: int) -> Vector3: return gp[b] + late_by
