class_name Chute
extends RefCounted
## The slide of a playground (CR-090, LIVE-05): he goes to the ladder, climbs up, sits down, slides and stands again, about seven seconds, and nothing else can be done meanwhile but look round. No points, no star: it is there because it is fun.
## Everything is measured as the tower sees it: +x the way one slides, +z the side with the ladder. The numbers come from grounds.json, slide; tools/pipeline/world_slide.py builds the thing from the same ones.
const RUNG := 0.30                         # m from one rung to the next, as in world_slide.py
const PACE := 1.9                          # m/s on the way to the ladder
const CLIMB := 4.6                         # rungs a second, one hand and one foot each
const OVER := 1.0                          # s from the ladder on to the floor and round to the chute
const DOWN := 0.62                         # s to sit down
const UP := 0.62                           # s back on to his feet
const START := 0.9                         # m/s: he pushes off
const RUB := 0.38                          # trousers on plastic; at the end the heels brake as well
const SEAT := 1.46                         # m: where he sits before he lets go
const LAND := 6.45                         # m: where he stands again
const SIT := 0.185                         # m from the plastic to the middle of his hips
enum P {NO, GO, CLIMB, OVER, SIT, GLIDE, RISE}
var at := Transform3D.IDENTITY
var yaw := 0.0
var deck := 0.0
var way: Array = []                        # [Vector2(x, height)] the middle of the chute
var along: Array[float] = []               # m of chute from its beginning to each of them
var ladder: Array = []
var top := 0.0                             # rungs he climbs
var phase := P.NO
var t := 0.0                               # s in this phase
var u := 0.0                               # rungs climbed
var s := 0.0                               # m down the chute
var v := 0.0                               # m/s there
var was := [P.NO, 0.0, 0.0, 0.0]           # the same a tick ago: the picture lies between the two
var rode := 0                              # how often he has been down
static func of(plan: Dictionary) -> Chute:
	if not plan.has("slide"): return null
	var c := Chute.new(); var q: Dictionary = plan.slide; c.yaw = q.at[2]; c.at = Transform3D(Basis(Vector3.UP, c.yaw), Vector3(q.at[0], 0, q.at[1])); c.deck = q.deck; c.ladder = q.ladder; c.way = q.path.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])); c.top = floorf((c.deck - 0.1) / RUNG) - 1.0
	var l := 0.0; for i in c.way.size(): l += 0.0 if i == 0 else (c.way[i] as Vector2).distance_to(c.way[i - 1]); c.along.append(l)
	return c
func busy() -> bool: return phase != P.NO
func flat(x: float, z: float) -> Vector2: var q := at * Vector3(x, 0, z); return Vector2(q.x, q.z)
## Where he stands before he takes hold of the ladder.
func foot() -> Vector2: return flat(0.0, _out(0.0) + 0.42)
func _out(y: float) -> float: return lerpf(ladder[0][0], ladder[1][0], y / deck)          # how far the ladder stands out from the middle of the tower at that height
func face_in() -> float: return yaw + PI
func face_down() -> float: return yaw + PI / 2
## Which way the camera looks: at the ladder from behind him, a little from the right; where he sits down from in front of him, past the post and the panels; then he comes by, and at the end it is a little behind him, for he walks on from there.
func side() -> float:
	var a := 0.30
	if phase == P.OVER: a = lerpf(0.30, 0.80, smoothstep(0.0, 0.7, t / OVER))
	elif phase == P.SIT: a = 0.80
	elif phase in [P.GLIDE, P.RISE]: a = lerpf(0.80, -0.56, smoothstep(0.08, 0.95, s / along[-1]))
	return yaw + PI + a
## How far away it is: he lies nearly flat at the end, there it comes closer.
func off() -> float: return lerpf(3.4, 2.5, smoothstep(0.45, 0.92, s / along[-1])) if phase == P.GLIDE else 3.5
## The chute l metres from its beginning: place and slope (rad, down is more than 0). It goes on level behind its end.
func chute(l: float) -> Vector3:
	var i := 1; while i < along.size() - 1 and along[i] < l: i += 1
	var a: Vector2 = way[i - 1]; var b: Vector2 = way[i]; var k := (l - along[i - 1]) / (along[i] - along[i - 1]); var p := a.lerp(b, k); var h := func(j: int) -> float: var c: Vector2 = way[clampi(j - 1, 0, way.size() - 1)]; var d: Vector2 = way[clampi(j + 1, 0, way.size() - 1)]; return atan2(c.y - d.y, d.x - c.x)
	return Vector3(p.x, p.y, lerpf(h.call(i - 1), h.call(i), clampf(k, 0.0, 1.0)))
func _l_at(x: float) -> float:
	for i in range(1, way.size()):
		if way[i].x >= x: return lerpf(along[i - 1], along[i], (x - way[i - 1].x) / (way[i].x - way[i - 1].x))
	return along[-1]
func begin() -> void: phase = P.GO; t = 0.0; u = 0.0; s = _l_at(SEAT); v = 0.0; was = [phase, t, u, s]
func _next(to: P) -> void: phase = to; t = 0.0
## One tick of the simulation. He walks to the ladder on his own feet; from there on this says where he is. -> true: he stands again
func tick(p: PlayerSim) -> bool:
	was = [phase, t, u, s]; t += Court.TICK
	if phase == P.GO:
		var to := foot() - p.pos; p.motor(to.normalized() * minf(PACE, to.length() * 5.0 + 0.25), Court.yaw(to) if to.length() > 0.5 else face_in(), 10.0)
		if to.length() < 0.10 and absf(wrapf(p.face - face_in(), -PI, PI)) < 0.35 or t > 2.6: _next(P.CLIMB); p.vel = Vector2.ZERO
		return false
	if phase == P.CLIMB:
		u = minf(u + Court.TICK * CLIMB * clampf(minf(u + 0.35, (top - u) * 1.5 + 0.35), 0.0, 1.0), top)
		if u >= top: _next(P.OVER)
	elif phase == P.OVER and t >= OVER: _next(P.SIT)
	elif phase == P.SIT and t >= DOWN: _next(P.GLIDE); v = START
	elif phase == P.GLIDE:
		var c := chute(s); var end := _l_at(5.55); v = maxf(v + 9.81 * (sin(c.z) - RUB * cos(c.z)) * Court.TICK, 1.0); var left := end - s; if left < 1.0 and v > 1.7: v = maxf(v - (v * v - 2.6) / (2.0 * maxf(left, 0.12)) * Court.TICK, 1.6)
		s += v * Court.TICK; if s >= end: _next(P.RISE)
	elif phase == P.RISE and t >= UP: _next(P.NO)
	var r := root(phase if phase != P.NO else P.RISE, t if phase != P.NO else UP, u, s); var q := at * Vector3(r[0], r[1], r[2]); var now := Vector2(q.x, q.z); p.vel = (now - p.pos) / Court.TICK if phase == P.GLIDE else Vector2.ZERO; p.pos = now; p.y = q.y; p.face = wrapf(r[3], -PI, PI)
	if phase == P.NO: p.y = 0.0; p.vel = Court.dir(face_down()) * 1.2; rode += 1; return true
	return false
static func _ease(x: float) -> float: return smoothstep(0.0, 1.0, x)
## Where the floor under him is, and which way he looks: x, height, z, yaw.
func root(ph: P, t_: float, u_: float, s_: float) -> Array:
	match ph:
		P.CLIMB: var y := RUNG * maxf(u_ - 0.5, 0.0); return [0.04 * sin(PI * u_) * minf(u_, 1.0), y, lerpf(_out(0.0) + 0.42, _out(y + 0.9) + 0.33, _ease(u_ / 2.0)), face_in()]
		P.OVER: var a: Array = root(P.CLIMB, 0.0, top, 0.0); var k := _ease(t_ / OVER); return [lerpf(a[0], 0.52, _ease((t_ - 0.18) / (OVER - 0.18))), lerpf(a[1], deck, _ease(t_ / (OVER * 0.6))), lerpf(a[2], 0.0, k), face_in() - PI / 2 * _ease((t_ - 0.22) / (OVER - 0.26))]
		P.SIT: var c := chute(_l_at(SEAT)); return [lerpf(0.52, c.x, _ease(t_ / DOWN)), lerpf(deck, c.y, _ease(t_ / DOWN)), 0.0, face_down()]
		P.RISE: var c := chute(_l_at(5.55)); return [lerpf(c.x, LAND, 1.0 - pow(1.0 - clampf(t_ / UP, 0.0, 1.0), 1.6)), lerpf(c.y, 0.0, _ease((t_ / UP - 0.28) / 0.6)), 0.0, face_down()]          # over the lip first, then down
	var d := chute(s_); return [d.x, d.y, 0.0, face_down()]

# ---------------------------------------------------------------- his body
## Where his heels lie when he sits at l: a leg further down, and as much higher as the plastic bulges up between the two.
func _heel(l: float, H: float) -> Vector3:
	var o := chute(l + 0.82 * H); var a := chute(l); var m := chute(l + 0.41 * H); o.y += 0.02 + maxf(m.y - lerpf(a.y, o.y, (m.x - a.x) / maxf(o.x - a.x, 0.1)), 0.0) * 1.6; return o
var shown: Dictionary = {}                 # the last picture: what it blends from when one part follows the other
var from: Dictionary = {}
var part := P.NO
const BLEND := 0.20                        # s
## The place of a foot (0 left, 1 right) on the rungs after u of them; each limb moves on every second one. Height only.
static func _rung(u_: float, k: int) -> Vector2:
	var j := floorf(u_) + 1.0; if int(j) % 2 != (1 if k == 0 else 0): j -= 1.0
	var a := clampf((u_ - (j - 1.0)) / 0.86, 0.0, 1.0); return Vector2(lerpf(maxf(j - 2.0, 0.0), maxf(j, 0.0), _ease(a)), sin(PI * a) if j > 0.0 else 0.0)
## What he does with himself: hip (over the floor, m), pel, bend, nod (rad: pelvis, back, head), feet and hands in the world, toe (rad, the tip up), and how far the hands are held (0: they hang).
func _figure(ph: P, t_: float, u_: float, s_: float, w: StreetView.Walker, pos: Vector3) -> Dictionary:
	var H: float = w.model.hip; var hs: float = w.model.height / 1.85; var f := {"hip": Vector3(0, 0.95 * H, 0), "pel": 0.0, "bend": 0.05, "nod": 0.0, "feet": [Vector3.ZERO, Vector3.ZERO], "toe": [0.0, 0.0], "hands": [Vector3.ZERO, Vector3.ZERO], "hold": [0.0, 0.0]}; var sole := 0.095 * hs
	match ph:
		P.CLIMB:
			f.hip.y = 0.95 * H - 0.06 * minf(u_, 1.0) - RUNG * 0.30 * minf(u_, 1.0); f.pel = 0.10; f.bend = 0.10; f.nod = -0.28 * (1.0 - _ease((u_ - top + 2.0) / 2.0))
			for k in 2:
				var x := -0.12 if k == 1 else 0.12; var r := _rung(u_, k); var y := r.x * RUNG; f.feet[k] = at * Vector3(-x, y + sole + 0.05 * r.y, _out(y) + (0.10 if r.x > 0.5 else 0.40 - 0.6 * r.x) * 1.0 + 0.10 * r.y); f.toe[k] = 0.10
				var h := _rung(u_ + 0.10, 1 - k); var hy := minf(h.x * RUNG + 1.42 * hs, deck + 0.80); f.hands[k] = at * Vector3(-0.40 if k == 0 else 0.40, hy, _out(hy) + 0.05 + 0.06 * h.y); f.hold[k] = _ease(t_ / 0.3)
		P.OVER:
			var a: Vector2 = Vector2(0.52, 0.0); var k0 := clampf(t_ / OVER, 0.0, 1.0); f.hip.y = lerpf(0.85, 0.93, k0) * H; f.pel = 0.12 * sin(PI * k0); f.bend = 0.12 * sin(PI * k0) + 0.04
			var last := [Vector3(-0.12, _rung(top, 0).x * RUNG, 0), Vector3(0.12, _rung(top, 1).x * RUNG, 0)]; for q: int in 2: last[q].z = _out(last[q].y) + 0.10
			var first := 0 if last[0].y < last[1].y else 1          # the lower foot goes first, over the edge
			for k in 2:
				var side := -0.11 if k == 0 else 0.11; var mid := Vector3(0.06 if k == 0 else 0.16, deck, 0.62) if k == first else Vector3(a.x, deck, side); var s0 := 0.02 if k == first else 0.28; var e := clampf((t_ - s0) / 0.40, 0.0, 1.0); var q: Vector3 = (last[k] as Vector3).lerp(mid, _ease(e)); q.y = maxf(q.y, lerpf(last[k].y, deck, _ease(e * 1.6))) + 0.10 * sin(PI * e)
				if k == first: var e2 := clampf((t_ - 0.62) / 0.34, 0.0, 1.0); q = q.lerp(Vector3(a.x, deck, side), _ease(e2)) + Vector3(0, 0.07 * sin(PI * e2), 0)
				f.feet[k] = at * (q + Vector3(0, sole, 0)); f.toe[k] = 0.0
				var rail := Vector3(-0.40 if k == 0 else 0.40, deck + 0.80, _out(deck) - 0.05); f.hands[k] = at * rail; f.hold[k] = 1.0 - _ease((t_ - (0.20 if k == 1 else 0.10)) / 0.26)
				if t_ > OVER * 0.62: f.hands[k] = at * Vector3(1.10, deck + 0.98, -0.24 if k == 0 else 0.24); f.hold[k] = _ease((t_ - OVER * 0.62) / 0.28)
		P.SIT:
			var e := _ease(t_ / DOWN); var c := chute(_l_at(SEAT)); f.hip = Vector3(0, lerpf(0.93 * H, SIT * hs, e * e), -0.10 * sin(PI * e)); f.pel = lerpf(0.0, -0.20, e) + 0.35 * sin(PI * e); f.bend = 0.05 + 0.18 * sin(PI * e)
			for k in 2:
				var side := -0.11 if k == 0 else 0.11; var s0 := 0.04 if k == 0 else 0.24; var e1 := _ease((t_ - s0) / 0.34); var o := _heel(_l_at(SEAT), H); var g := Vector3(0.52, deck, side).lerp(Vector3(o.x, o.y, side), e1); f.feet[k] = at * (g + Vector3(0, sole + 0.26 * sin(PI * e1), 0)); f.toe[k] = lerpf(0.0, 0.95 - o.z, e1)
				f.hands[k] = at * Vector3(1.10, deck + 0.98, -0.24 if k == 0 else 0.24); f.hold[k] = 1.0 - _ease((t_ - 0.24) / 0.2)
		P.GLIDE:
			var c := chute(s_); var air := _ease((c.x - 1.65) / 0.9) * (1.0 - _ease((c.x - 3.75) / 1.7)); f.hip = Vector3(0, SIT * hs, 0); f.pel = c.z - 0.34; f.bend = -0.04 + 0.16 * (1.0 - air); f.nod = -c.z * 0.55
			for k in 2:
				var side := -0.11 if k == 0 else 0.11; var o := _heel(s_, H); f.feet[k] = at * (Vector3(o.x, o.y, side) + Vector3(sin(o.z), cos(o.z), 0) * sole); f.toe[k] = 0.95 - o.z
				var r := chute(s_ + 0.04); var rim := at * Vector3(r.x + sin(r.z) * 0.27, r.y + cos(r.z) * 0.27, -0.36 if k == 0 else 0.36); var shoulder: Vector3 = pos + Vector3(0, 0.56 * hs, 0) + at.basis * Vector3(-0.10, 0, -0.19 if k == 0 else 0.19) * hs; var sway := 0.05 * sin(s_ * 5.0 + k)
				var high: Vector3 = shoulder + at.basis * Vector3(0.12 + sway, 0.52, -0.20 if k == 0 else 0.20) * hs; f.hands[k] = rim.lerp(high, air) + at.basis * Vector3(0.10, 0, -0.30 if k == 0 else 0.30) * sin(PI * air) * hs; f.hold[k] = 1.0
		_:
			var e := clampf(t_ / UP, 0.0, 1.0); var g := _ease(e); f.hip = Vector3(0, lerpf(SIT * hs, 0.95 * H, g), 0.0); f.pel = lerpf(-0.30, 0.0, g) + 0.75 * sin(PI * minf(e * 1.15, 1.0)); f.bend = 0.05 + 0.22 * sin(PI * e); var c := chute(_l_at(5.55))
			for k in 2:
				var side := -0.12 if k == 0 else 0.12; var on := Vector3(c.x + 0.62 if k == 0 else c.x + 0.80, 0.045, side); var o := Vector3(c.x + 0.80 * H, 0.36, side); var e1 := _ease(e / 0.38); var q := o.lerp(on, e1); var e2 := _ease((e - (0.55 if k == 0 else 0.72)) / 0.28); q = q.lerp(Vector3(LAND + (0.04 if k == 0 else -0.04), 0.0, side), e2) + Vector3(0, 0.05 * sin(PI * e2), 0)
				f.feet[k] = at * (q + Vector3(0, sole, 0)); f.toe[k] = lerpf(0.85, 0.0, e1); f.hands[k] = at * Vector3(c.x + 0.10, 0.62, -0.42 if k == 0 else 0.42); f.hold[k] = 1.0 - _ease((e - 0.18) / 0.4)
	return f
## Draws him. a: how much of the tick has passed.
func pose(w: StreetView.Walker, pos: Vector3, face: float, a: float, dt: float) -> void:
	var ph: P = phase; var t_ := t; var u_ := u; var s_ := s
	if was[0] == phase: t_ = lerpf(was[1], t, a); u_ = lerpf(was[2], u, a); s_ = lerpf(was[3], s, a)
	if ph != part: from = shown; part = ph
	var f := _figure(ph, t_, u_, s_, w, pos); var k0 := _ease(t_ / BLEND)
	if not from.is_empty() and k0 < 1.0:
		for n: String in ["hip", "pel", "bend", "nod"]: f[n] = lerp(from[n], f[n], k0)
		for n: String in ["feet", "toe", "hands", "hold"]: for k in 2: f[n][k] = lerp(from[n][k], f[n][k], k0)
	shown = f; var R := Vector3.RIGHT; var B := Vector3.BACK
	for i in w.pose.size(): w.pose[i] = Quaternion.IDENTITY
	w.pose[0] = Quaternion(R, f.pel); w.pose[1] = Quaternion(R, f.bend * 0.6); w.pose[2] = Quaternion(R, f.bend * 0.6); w.hips = f.hip; w.tip = Vector2.ZERO; w.room = Vector2.ZERO; w.look = Vector2(0.0, f.nod); w.eyes = 0.0; w.stretch = Vector3.ZERO; w.fdt = dt; w.sty = w.own if not w.own.is_empty() else w.sty
	for i in 2:
		var q := 1.0 if i == 0 else -1.0; var arm := Animator.L_ARM if i == 0 else Animator.R_ARM; for j in 3: var e: Vector3 = StreetView.Walker.ARM[j]; w.pose[arm + 1 + j] = Quaternion(R, e.x) * Quaternion(B, e.z * q) * Quaternion(Vector3.UP, e.y * q)
		var leg := Animator.L_LEG if i == 0 else Animator.R_LEG; w.pose[leg] = Quaternion(R, -0.5 - f.pel); w.pose[leg + 1] = Quaternion(R, 0.9)
	w._fk(pos, face); var turn := Quaternion(Vector3.UP, face)
	for i in 2:
		var leg := Animator.L_LEG if i == 0 else Animator.R_LEG; var l := turn.inverse() * ((f.feet[i] as Vector3) - w.gp[leg]); w.g[leg] = turn * Quaternion(R, atan2(-l.z, -l.y) - 0.5); w.gp[leg + 1] = w.gp[leg] + w.g[leg] * w.rest[leg + 1]; w.g[leg + 1] = w.g[leg] * Quaternion(R, 1.0); w.gp[leg + 2] = w.gp[leg + 1] + w.g[leg + 1] * w.rest[leg + 2]          # the knee always points to the front and up, or it would snap over when the leg is nearly straight
		w._ik(leg, f.feet[i], 1.0, Vector3.DOWN); w.g[leg + 2] = turn * Quaternion(R, -f.toe[i])
		var arm := (Animator.L_ARM if i == 0 else Animator.R_ARM) + 1; if f.hold[i] > 0.01: w.pole[i] = Vector3(0.75, -0.45, -0.45); w._ik(arm, f.hands[i], f.hold[i], Vector3.UP); w.g[arm + 2] = w.g[arm + 1] * w.pose[arm + 2]
	w._write(dt)
## Back to the body that walks by itself: it takes over the pose he is seen in.
static func hand_over(a: StreetView.Walker, b: StreetView.Walker, face: float) -> void:
	var root_ := Quaternion(Vector3.UP, face); b.last[0] = (root_.inverse() * a.g[0]).normalized(); for i in range(1, Animator.NB): b.last[i] = (a.g[Animator.PAR[i]].inverse() * a.g[i]).normalized()
	b.last_hips = a.hips; b.key = "slide"; b.calm = 1.0; b.face_now = face; b.tail_p = a.tail_p; b.tail_v = a.tail_v
