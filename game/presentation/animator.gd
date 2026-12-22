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
var model: CharModel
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

func _init(m: CharModel) -> void:
	model = m; ClipLib.ready()
	for i in m.head.rest.size(): rest.append(Vector3(m.head.rest[i][0], m.head.rest[i][1], m.head.rest[i][2]))
	for i in NB: pose.append(Quaternion.IDENTITY); last.append(Quaternion.IDENTITY); off.append(Quaternion.IDENTITY); g.append(Quaternion.IDENTITY); gp.append(Vector3.ZERO)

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
	idle_t += dt
	var low := 1.0 if p.stance or p.screening else (0.55 if has and sp < 2.5 else 0.0)
	crouch = lerpf(crouch, low, 1.0 - exp(-dt * 9.0))
	var mv := smoothstep(0.15, 0.9, sp)
	var list := []
	if mv < 1.0:
		list.append(["low", idle_t / 1.7 + p.id * 0.17, (1.0 - mv) * crouch])
		list.append(["ready" if p.id % 2 else "idle", idle_t / 2.6 + p.id * 0.31, (1.0 - mv) * (1.0 - crouch)])
	if mv > 0.0:
		var side := absf(r) / maxf(sp, 0.01); var back := clampf(-f / maxf(sp, 0.01), 0.0, 1.0); var fw := clampf(f / maxf(sp, 0.01), 0.0, 1.0)
		var sw := side * side; var rest_ := maxf(1.0 - sw, 0.0)
		var sn := "r" if r > 0.0 else "l"
		var fast := smoothstep(1.6, 2.8, sp)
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
	if tw > 0.0: phase = fposmod(phase + sp * dt / clampf(stride / tw, 0.4, 6.0), 1.0)
	_mix(list)
	return "loco"

static func _warp(t: float, ev: Array) -> float:         # piecewise linear: [[tick, u], ...]
	if t <= ev[0][0]: return ev[0][1]
	for i in ev.size() - 1:
		if t <= ev[i + 1][0]: return lerpf(ev[i][1], ev[i + 1][1], (t - ev[i][0]) / maxf(ev[i + 1][0] - ev[i][0], 0.001))
	return ev[-1][1]

static func _air(h: float) -> float: return 2.0 * sqrt(2.0 * h / Court.G) * 60.0

func _action(p: PlayerSim, t: float) -> String:
	var q := p.info
	if q.get("wait", false): return ""
	match p.act:
		Act.SHOT:
			var m: Dictionary = ClipLib.clips.shot.marks; var rel: float = q.get("rel", Moves.ideal(p)); var land := 12.0 + _air(0.20 + 0.30 * p.jump_h)
			land_from = {"c": "shot", "ev": [[0, 0.05], [6, m.set], [12, m.takeoff], [maxf(rel, 16), m.release], [land, m.land], [land + 14, 0.95]], "t": t}
		Act.LAYUP, Act.DUNK:
			var m: Dictionary = ClipLib.clips.layup.marks; var up: float = q.get("rel", q.get("slam", 30)); var land: float = q.takeoff + _air(q.h)
			var ev := [[0, 0.02], [q.takeoff - 5, m.plant], [q.takeoff, m.takeoff], [up, m.release], [maxf(land, up + 5), m.land], [maxf(land, up + 5) + 14, 0.95]]
			land_from = {"c": "layup", "ev": ev, "t": t}
		Act.BLOCK, Act.REBOUND:
			var m: Dictionary = ClipLib.clips.jump.marks; var land := 5.0 + _air(p.jump_h)
			land_from = {"c": "jump", "ev": [[0, 0.10], [3, m.set], [5, m.takeoff], [5 + (land - 5) * 0.5, m.top], [land, m.land], [land + 14, 0.98]], "t": t}
		Act.LAND:
			if land_from.is_empty(): return ""
			var ev: Array = land_from.ev
			_mix([[land_from.c, _warp(ev[-2][0] + t * 1.6, ev), 1.0]]); return land_from.c
		Act.SPIN: var c := "spin_l" if q.get("side", 1.0) < 0.0 else "spin_r"; _mix([[c, clampf(t / float(p.act_len), 0.0, 1.0), 1.0]]); return c
		Act.PUMP: var m: Dictionary = ClipLib.clips.fake.marks; _mix([["fake", _warp(t, [[0, 0.05], [9, m.up], [18, m.down], [22, 0.95]]), 1.0]]); return "fake"
		Act.HESI: _mix([["jab", clampf(t / float(p.act_len), 0.0, 1.0) * 0.75, 1.0]]); return "jab"
		Act.STUMBLE: _mix([["stumble", clampf(t / float(p.act_len), 0.0, 1.0), 1.0]]); return "stumble"
		Act.CELEBRATE:
			_mix([["wave", 0.5 - 0.5 * cos(minf(t, 1e5) / 60.0 * 1.1), 0.75], ["idle", t / 160.0, 0.25]]); return "wave"
		_: return ""
	_mix([[land_from.c, _warp(t, land_from.ev), 1.0]])
	return land_from.c

# ---------------------------------------------------------------- frame
## pos is the interpolated root, face the interpolated yaw; ball is the interpolated ball centre.
func update(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, alpha: float, dt: float) -> void:
	var has: bool = m.owner == p.id
	var t := p.t + alpha
	var k := _action(p, t) if p.act != Act.NONE else ""
	if k == "": k = _loco(p, p.vel, dt, has)
	else: vel_s = p.vel
	if k != key:                                         # carry the visible pose over the cut
		if key != "":
			for i in NB: off[i] = (last[i] * pose[i].inverse()).normalized()
			off_hips = last_hips - hips; decay = 1.0
		key = k
	if decay > 0.001:
		decay *= exp(-dt * 15.0)
		for i in NB: pose[i] = Quaternion.IDENTITY.slerp(off[i], decay) * pose[i]
		hips += off_hips * decay
	for i in NB: last[i] = pose[i]
	last_hips = hips
	_body(m, p, pos, face, ball, dt, has)
	_fk(pos, face)
	_feet(p, pos, dt)
	_arms(m, p, pos, face, ball, dt, has)
	_write(dt)

func _body(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	# lean into acceleration and lateral weight, look at the ball
	var a := Vector2(p.lean * 0.16, 0.0)
	if p.act in [Act.CROSS, Act.BEHIND]: a.x += signf(p.info.get("side", 0.0)) * 0.20 * sin(clampf(p.t / float(p.act_len), 0.0, 1.0) * PI)
	if p.info.get("fade", false) and p.air: a.y = -0.22
	if p.act == Act.STEAL: a.y = 0.22
	if p.act == Act.STEPBACK: a.y = -0.12
	if p.act == Act.PASS: a.y = 0.12
	lean_s = lean_s.lerp(a, 1.0 - exp(-dt * 12.0))
	var tilt := Quaternion(Vector3(0, 0, 1), lean_s.x) * Quaternion(Vector3(1, 0, 0), lean_s.y)
	pose[1] = tilt * pose[1]
	if key == "loco" and has: hips.y -= 0.035 * crouch
	var target := ball
	if has: target = Vector3(0, 2.6, 0) if p.act in [Act.SHOT, Act.LAYUP, Act.DUNK, Act.PUMP] else Vector3(0, 1.6, 2.0)
	if m.phase == MatchSim.Phase.OVER: target = pos + Vector3(0, 1.6, 6)
	var d := target - pos - Vector3(0, model.height * 0.92, 0)
	var yaw := clampf(wrapf(atan2(d.x, d.z) - face, -PI, PI), -1.15, 1.15); var pitch := clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.7, 0.45)
	look = look.lerp(Vector2(yaw, pitch), 1.0 - exp(-dt * 9.0))

func _fk(pos: Vector3, face: float) -> void:
	var root := Quaternion(Vector3.UP, face)
	g[0] = root * pose[0]; gp[0] = pos + root * hips
	for i in range(1, NB):
		var a: int = PAR[i]; g[i] = g[a] * pose[i]; gp[i] = gp[a] + g[a] * rest[i]
	# head: mostly the look direction, a little of the motion
	var want := root * Quaternion(Vector3.UP, look.x) * Quaternion(Vector3.RIGHT, look.y)
	g[4] = g[4].slerp(want, 0.75); g[3] = g[3].slerp(want, 0.30); gp[4] = gp[3] + g[3] * rest[4]

## Keep the soles on the ground: shift the hips so the lower foot touches, then bend the leg that would sink.
func _feet(p: PlayerSim, pos: Vector3, dt: float) -> void:
	var lo := minf(gp[15].y, gp[18].y) - pos.y - model.ankle
	if not p.air or lo < 0.0:
		var s := -lo if key != "loco" or lo < 0.02 else -lo * 0.6
		for i in NB: gp[i].y += s
	if p.air: foot_pin = [Vector3.INF, Vector3.INF]; return
	for k in 2:                                           # hold a planted foot still
		var f: int = 15 if k == 0 else 18; var y := gp[f].y - model.ankle
		if y < 0.035:
			if foot_pin[k] == Vector3.INF: foot_pin[k] = gp[f]
			var e: Vector3 = foot_pin[k] - gp[f]; e.y = 0.0
			if e.length() > 0.16: foot_pin[k] = gp[f]
			else:
				foot_pin[k] = foot_pin[k].lerp(gp[f], 1.0 - exp(-dt * 3.0))
				_ik(L_LEG if k == 0 else R_LEG, Vector3(foot_pin[k].x, gp[f].y, foot_pin[k].z), 1.0, Vector3.DOWN)
		else: foot_pin[k] = Vector3.INF

## Two-bone reach for bones a, a+1 with the end at a+2; keeps the bend plane of the motion.
func _ik(a: int, target: Vector3, w: float, axis: Vector3) -> void:
	var s := gp[a]; var e := gp[a + 1]; var h := gp[a + 2]
	target = h.lerp(target, w)
	var la := (e - s).length(); var lb := (h - e).length()
	var d := target - s; var l := clampf(d.length(), absf(la - lb) + 0.01, (la + lb) * 0.997); var u := d.normalized()
	var bend := (e - s) - u * (e - s).dot(u)
	if bend.length() < 0.004: bend = g[a] * Vector3(0, 0, -1) if axis != Vector3.DOWN else g[a] * Vector3(0, 0, 1)
	bend = (bend - u * bend.dot(u)).normalized()
	var ca := clampf((la * la + l * l - lb * lb) / (2.0 * la * l), -1.0, 1.0)
	var ne := s + u * la * ca + bend * la * sqrt(maxf(0.0, 1.0 - ca * ca)); var nh := s + u * l
	var hq := g[a + 2]
	g[a] = Quaternion((e - s).normalized(), (ne - s).normalized()) * g[a]
	g[a + 1] = Quaternion((h - e).normalized(), (nh - ne).normalized()) * g[a + 1]
	gp[a + 1] = ne; gp[a + 2] = nh; g[a + 2] = hq

func _arms(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	var fw := Vector3(sin(face), 0, cos(face)); var rt := Vector3(-fw.z, 0, fw.x)       # right hand side
	var R := Court.R + 0.012
	var hs := model.height / 1.85
	for k in 2:                                           # 0 left, 1 right
		var sg := -1.0 if k == 0 else 1.0; var a := L_ARM + 1 if k == 0 else R_ARM + 1
		var w := 0.0; var n := Vector3.DOWN; var f := fw; var c := ball; var cr := 0.25; var fast := 18.0
		if has and m.bstate == MatchSim.B.DRIBBLE:
			var on: bool = (m.db.to if m.db.get("air", false) else m.db.hand) == int(sg)
			if on:
				w = 1.0; n = Vector3.DOWN; f = (fw * 0.9 - rt * sg * 0.35).normalized(); cr = 0.3; fast = 40.0
				if m.db.get("air", false): c.y = maxf(ball.y, m.db.h0 + (0.03 if ball.y < m.db.h0 else 0.0))
			else: w = 0.0
		elif has:
			w = 1.0; fast = 40.0
			var one: bool = p.act in [Act.LAYUP] or p.act == Act.DUNK and not p.info.get("two", false)
			var ready: bool = p.act in [Act.LAYUP, Act.DUNK] and p.t > p.info.takeoff
			var sd: float = p.info.get("side", 1.0)
			n = -rt * sg; f = (fw * 0.55 + Vector3.UP * 0.75).normalized(); cr = 0.35
			if p.act == Act.SHOT:
				var u := clampf((p.t - 6) / 12.0, 0.0, 1.0)
				if k == 1: n = (-rt * (1.0 - u) + (fw * 0.72 + Vector3.UP * 0.7) * u).normalized(); f = (Vector3.UP * 0.9 - fw * 0.5 * u + fw * 0.4 * (1.0 - u)).normalized()
			elif ready and one:
				if sg == sd: n = (fw * 0.5 + Vector3.UP).normalized() if p.act == Act.LAYUP else (fw * 0.75 + Vector3.DOWN * 0.45).normalized(); f = (Vector3.UP * 0.7 + fw * 0.6).normalized() if p.act == Act.LAYUP else (Vector3.UP * 0.6 + fw * 0.8).normalized()
				else: w = 0.0
			elif ready: n = (-rt * sg * 0.6 + fw * 0.5).normalized(); f = (Vector3.UP + fw * 0.5).normalized()
		elif p.act == Act.SHOT and p.info.get("done", false) or p.act == Act.LAND and land_from.get("c", "") == "shot" and p.t < 2:
			w = 0.9 if k == 1 else 0.35; c = pos + fw * 0.42 + rt * (0.12 * sg) + Vector3.UP * (p.reach - 0.05); n = (fw * 0.8 + Vector3.DOWN * 0.5).normalized(); f = (fw * 0.8 + Vector3.DOWN * 0.1).normalized(); cr = 0.45
		elif p.act == Act.LAYUP and p.info.get("lost", false) and p.air: w = 0.7 if sg == p.info.side else 0.0; c = pos + fw * 0.40 + rt * 0.14 * sg + Vector3.UP * p.reach; n = (Vector3.UP + fw * 0.4).normalized(); f = (fw + Vector3.UP * 0.4).normalized()
		elif p.act == Act.DUNK and p.info.has("hang"):
			w = 1.0 if p.info.get("two", false) or sg == p.info.side else 0.0; c = Vector3(0, Court.HOOP_Y, 0) - fw * 0.225 + rt * 0.09 * sg; n = (fw + Vector3.DOWN * 0.3).normalized(); f = (Vector3.UP * 0.8 + fw * 0.6).normalized(); cr = 1.1; fast = 60.0
		elif p.act == Act.PASS and p.t >= 7: w = 0.85; c = pos + fw * 0.62 + rt * 0.16 * sg + Vector3.UP * p.data.height * 0.76; n = (fw * 0.6 - rt * sg * 0.3 + Vector3.DOWN * 0.5).normalized(); f = (fw + Vector3.DOWN * 0.1).normalized()
		elif p.act == Act.BLOCK and p.t > 2: w = 1.0 if k == 1 else 0.35; c = pos + fw * 0.30 + rt * 0.08 * sg + Vector3.UP * (p.reach - (0.0 if k == 1 else 0.35)); n = (fw + Vector3.DOWN * 0.2).normalized(); f = (Vector3.UP + fw * 0.2).normalized()
		elif p.act == Act.REBOUND and p.t > 2: w = 1.0; c = pos + fw * 0.26 + rt * 0.14 * sg + Vector3.UP * (p.reach - 0.02); n = (fw * 0.4 - rt * sg).normalized(); f = Vector3.UP
		elif p.act == Act.STEAL: w = 1.0 if k == 1 else 0.0; c = pos + fw * 0.62 + rt * 0.05 + Vector3.UP * clampf(ball.y, 0.55, 1.2); n = (Vector3.DOWN * 0.6 - rt).normalized(); f = fw
		elif p.hands_up: w = 0.9; c = pos + fw * 0.30 + rt * 0.24 * sg + Vector3.UP * (p.reach - 0.12); n = fw; f = Vector3.UP; fast = 14.0
		elif p.screening: w = 0.9; c = pos + fw * 0.17 + rt * 0.07 * sg + Vector3.UP * p.data.height * 0.56; n = -fw; f = -rt * sg
		elif p.stance: w = 0.65; c = pos + fw * 0.34 + rt * 0.52 * sg + Vector3.UP * p.data.height * (0.62 if k == 0 else 0.50); n = (fw - rt * sg * 0.2).normalized(); f = (rt * sg * 0.7 + Vector3.UP * 0.7).normalized(); fast = 10.0
		elif m.passing.get("to", -1) == p.id and m.bstate == MatchSim.B.PASS: w = 0.9; c = pos + fw * 0.42 + rt * 0.13 * sg + Vector3.UP * p.data.height * 0.72; n = (fw - rt * sg * 0.4).normalized(); f = Vector3.UP; fast = 12.0
		elif p.calling > 0 and m.offense == p.team and k == 1: w = 0.9; c = pos + rt * 0.22 + fw * 0.1 + Vector3.UP * (p.reach - 0.22); n = fw; f = Vector3.UP; fast = 9.0
		elif p.act == Act.CELEBRATE and int(p.info.get("v", 0)) > 0:
			var beat := sin(p.t * 0.21 + k * PI * (1.0 if p.info.v == 1 else 0.0)); w = 1.0; c = pos + fw * 0.18 + rt * 0.26 * sg + Vector3.UP * (p.reach - 0.30 + 0.12 * beat); n = fw; f = Vector3.UP; cr = 1.4
		n = n.normalized(); f = (f - n * f.dot(n)).normalized()
		var tgt := c - n * R - f * 0.085 * hs if has else c - f * 0.085 * hs
		tgt -= pos
		var s := 1.0 - exp(-dt * fast)
		if ik_w[k] < 0.05: ik_t[k] = gp[a + 2] - pos if w > 0.0 else tgt
		ik_w[k] = move_toward(lerpf(ik_w[k], w, 1.0 - exp(-dt * 16.0)), w, dt * 1.5)
		if w > 0.0: ik_t[k] = ik_t[k].lerp(tgt, s if ik_w[k] < 0.93 or not has else 1.0); ik_n[k] = n; ik_f[k] = f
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
			_ik(a, goal, ik_w[k], Vector3.UP)
			var x := ik_f[k] as Vector3 * -sg; var y: Vector3 = -(ik_n[k] as Vector3)
			var hq := Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion()
			g[a + 2] = g[a + 2].slerp(hq, ik_w[k])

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
