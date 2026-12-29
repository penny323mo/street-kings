class_name BallSolver
extends RefCounted
## Free ball: exact parabola plus swept contact with torus, board, bracket and floor (docs/07 §3).
var pos := Vector3(0, 1, 5)
var vel := Vector3.ZERO
var rot := Vector3.ZERO           # how the ball turns, rad/s
var gate := ScoreGate.new()
var hit_rim := false              # flags set by step(), cleared by the caller
var hit_board := false
var hit_floor := false
var hit_speed := 0.0
var invalid := false
var netted := false                # a basket: the cords hold the ball until it has dropped out of them

static func d_rim(p: Vector3) -> float:
	var r := sqrt(p.x * p.x + p.z * p.z) - Court.RIM_C
	return sqrt(r * r + (p.y - Court.HOOP_Y) * (p.y - Court.HOOP_Y)) - Court.TUBE - Court.R

static func n_rim(p: Vector3) -> Vector3:
	var r := sqrt(p.x * p.x + p.z * p.z)
	var u := Vector3(p.x / r, 0, p.z / r) if r > 1e-9 else Vector3.RIGHT
	return (u * (r - Court.RIM_C) + Vector3(0, p.y - Court.HOOP_Y, 0)).normalized()

static func _box(p: Vector3, c: Vector3, h: Vector3) -> Vector3:   # vector from the closest box point to p
	var q := p - c
	return q - q.clamp(-h, h)

const BC := Vector3(0, (Court.BOARD_Y0 + Court.BOARD_Y1) / 2, Court.BOARD_Z - Court.BOARD_T / 2)
const BH := Vector3(Court.BOARD_HW, (Court.BOARD_Y1 - Court.BOARD_Y0) / 2, Court.BOARD_T / 2)
const KC := Vector3(0, 3.035, -0.31)       # bracket between rim and board
const KH := Vector3(0.05, 0.02, 0.065)

static func dist(p: Vector3) -> float:
	return minf(d_rim(p), minf(_box(p, BC, BH).length(), _box(p, KC, KH).length()) - Court.R)

static func _contact(p: Vector3) -> Array:         # [normal, restitution, is_rim] of the closest hoop part
	var a := d_rim(p)
	var vb := _box(p, BC, BH); var b := vb.length() - Court.R
	var vk := _box(p, KC, KH); var k := vk.length() - Court.R
	if a <= b and a <= k: return [n_rim(p), Court.E_RIM, true]
	if b <= k: return [vb.normalized() if b > -Court.R + 1e-6 else Vector3(0, 0, 1), Court.E_BOARD, false]
	return [vk.normalized() if k > -Court.R + 1e-6 else Vector3.UP, Court.E_RIM, true]

## What a touch does besides sending the ball back (CR-035): the skin rubs. The spot that touches moves with the ball and with its spin; friction stops it, up to MU times the blow, and turns
## speed into spin and spin into speed. Back spin drops a ball off the glass, holds it on the iron, top spin makes it run on. A hollow ball: I = 2/3 m R2.
const MU_FLOOR := 0.6; const MU_BOARD := 0.4; const MU_RIM := 0.45
const GRIP := 0.44                          # share of the slip that is gone after a touch that holds: (1 + 0.1) / (1 + 3/2)
func _rub(n: Vector3, blow: float, mu: float) -> void:
	var slip := vel - n * vel.dot(n) + rot.cross(-Court.R * n); var l := slip.length()
	vel += n * blow
	if l > 1e-4: var dv := -slip * minf(GRIP, mu * blow / l); vel += dv; rot -= n.cross(dv) * 1.5 / Court.R

## The flight is reckoned from the last touch, not from the last step, and the moment of the next touch is solved to the end, both with 64-bit numbers (KI-16): so it is the same
## touch at the same place whatever the length of the step, and a ball that dances on the ring falls to the same side at 60 and at 480 steps a second.
var p0 := Vector3.INF; var v0 := Vector3.ZERO; var since := 0.0          # where it left from, how fast, and how long ago
var p_end := Vector3.INF; var v_end := Vector3.ZERO                       # as the last step left it: somebody else has moved it if it is not there
func _anchor() -> void: p0 = pos; v0 = vel; since = 0.0
## One part of the hoop at a time (0 ring, 1 board, 2 bracket), so that a ball that lies against two of them feels both. The distance is reckoned at t on the way from a, in 64 bits.
static func _gap(k: int, a: Vector3, v: Vector3, t: float) -> float:
	var x := float(a.x) + float(v.x) * t; var y := float(a.y) + float(v.y) * t - 0.5 * Court.G * t * t; var z := float(a.z) + float(v.z) * t
	if k == 0: var r := sqrt(x * x + z * z) - Court.RIM_C; return sqrt(r * r + (y - Court.HOOP_Y) * (y - Court.HOOP_Y)) - Court.TUBE - Court.R
	var c := BC if k == 1 else KC; var h := BH if k == 1 else KH
	var bx := maxf(absf(x - float(c.x)) - float(h.x), 0.0); var by := maxf(absf(y - float(c.y)) - float(h.y), 0.0); var bz := maxf(absf(z - float(c.z)) - float(h.z), 0.0)
	return sqrt(bx * bx + by * by + bz * bz) - Court.R
static func _out(k: int, p: Vector3) -> Vector3:                         # away from that part
	if k == 0: return n_rim(p)
	var b := _box(p, BC if k == 1 else KC, BH if k == 1 else KH); return b.normalized() if b.length() > 1e-6 else (Vector3(0, 0, 1) if k == 1 else Vector3.UP)
## Positions are kept in 32 bits, which is 0.0000002 m up there: a ball that rolls round inside the ring could begin a hair inside it, and then there is no moment at which it touches. So it always begins a little further out than that.
const HAIR := 1e-6
func _free() -> void:
	for k in 3: var d := _gap(k, pos, Vector3.ZERO, 0.0); if d < HAIR * 0.5: pos += _out(k, pos) * (HAIR - d)
static func _at(a: Vector3, v: Vector3, t: float) -> Vector3: return Vector3(float(a.x) + float(v.x) * t, float(a.y) + float(v.y) * t - 0.5 * Court.G * t * t, float(a.z) + float(v.z) * t)

const NET_END := 2.62; const CORDS := 11.0
func step(dt: float) -> void:
	if netted:
		if pos.y < NET_END or pos.y > Court.HOOP_Y + 0.1 or Vector2(pos.x, pos.z).length() > 0.3: netted = false
		else: var f := exp(-CORDS * dt); vel = Vector3(vel.x * f, -0.4 + (vel.y + 0.4) * f, vel.z * f)          # a slam is braked, a soft one slips through
	if pos != p_end or vel != v_end: _anchor(); sliding = 0; quick = 0
	var left := dt
	while left > 1e-7:
		if sliding > 0:
			var h := minf(SLIP - since, left); gate.seg(pos, v0, 0.0, h); since += h; left -= h; pos = Vector3(float(p0.x) + float(v0.x) * since, float(p0.y) + float(v0.y) * since, float(p0.z) + float(v0.z) * since); vel = v0
			if since > SLIP - 1e-10:
				_free()
				sliding -= 1; if sliding > 0: _slip()
				else: _anchor()
			continue
		var sp := vel.length() + Court.G * left
		if not pos.is_finite() or sp > 40.0: invalid = true; return
		var near := pos.distance_squared_to(Vector3(0, 3.3, -0.2)) < (1.35 + sp * left) * (1.35 + sp * left)
		var t := left
		var part := 0; var kind := 0                        # 1 hoop, 2 floor
		var up := float(v0.y); var tf := (up + sqrt(maxf(up * up + 2.0 * Court.G * (float(p0.y) - Court.R), 0.0))) / Court.G - since
		if tf < t: t = maxf(tf, 0.0); kind = 2
		if near:
			var s := 0.0; var done := false
			for _k in 48:
				var d := 1e9; var w := v0; w.y -= Court.G * (since + s)
				for k in 3:
					var g_ := _gap(k, p0, v0, since + s)
					if g_ < 2e-5:
						var close: float = -w.dot(_out(k, _at(p0, v0, since + s)))
						if close > 0.0:
							var u := s
							for _n in 24:          # Newton: the way in is convex, so it comes to the touch from one side, or finds that there is none
								g_ = _gap(k, p0, v0, since + u); if absf(g_) < 1e-14: break
								w = v0; w.y -= Court.G * (since + u); close = -w.dot(_out(k, _at(p0, v0, since + u))); if close < 1e-6: break
								u += g_ / close
							if absf(g_) < 1e-9 and absf(u - s) < 0.01:          # otherwise it passes by a hair and does not touch
								if (u - s) * sp < 3e-5:
									if u < t: t = maxf(u, 0.0); kind = 1; part = k
									done = true; break          # if it touches only after this step, the next one finds the same moment
								d = minf(d, (u - s) * sp); w = v0; w.y -= Court.G * (since + s); continue          # free until then, but it may meet another part first
							w = v0; w.y -= Court.G * (since + s)
						g_ = 4e-5
					d = minf(d, g_)
				if done: break
				s += maxf(d, 2e-5) / maxf(sp, 1e-6)
				if s >= t: done = true; break
			if not done: t = s; kind = 0        # grazing: go on from here, never skip the rest of the step
		gate.seg(pos, vel, Court.G, t)
		since += t; pos = _at(p0, v0, since); vel = v0; vel.y = float(v0.y) - Court.G * since; left -= t
		if kind == 1:
			var n := _out(part, pos)
			var vn := vel.dot(n)
			if vn < 0.0:
				_rub(n, -vn * (1.0 + ((Court.E_BOARD if part == 1 else Court.E_RIM) if vn < -0.25 else 0.0)), MU_BOARD if part == 1 else MU_RIM)
				hit_speed = maxf(hit_speed, -vn)
				if part != 1: hit_rim = true
				else: hit_board = true
			quick = quick + 1 if since < 2e-4 else 0
			if quick >= 24: quick = 0; sliding = SLIDES; _anchor(); _slip(); continue          # it lies on the ring: it slides on it for a while
		elif kind == 2:
			pos.y = Court.R
			hit_floor = true; hit_speed = maxf(hit_speed, -vel.y)
			if vel.y > -0.5:
				vel.y = 0.0
				var f := Vector2(vel.x, vel.z); f = f.move_toward(Vector2.ZERO, 0.7 * left)   # rolling
				vel.x = f.x; vel.z = f.y
				rot = Vector3(vel.z, 0, -vel.x) / Court.R
				pos += Vector3(vel.x, 0, vel.z) * left; left = 0.0
			else:
				_rub(Vector3.UP, -vel.y * (1.0 + Court.E_FLOOR), MU_FLOOR)
		if kind == 1: _free()
		if kind > 0: _anchor()
	p_end = pos; v_end = vel

## A ball that lies on the ring slides on it, a piece of SLIP seconds at a time and SLIDES of them, whatever the length of a step.
const SLIP := 1.0 / 1920.0; const SLIDES := 8
var sliding := 0
var quick := 0                             # touches in a row with next to no time between them
func _slip() -> void:
	vel.y -= Court.G * SLIP
	for _twice in 2:
		for k in 3:
			if _gap(k, pos, Vector3.ZERO, 0.0) < 5e-5: var n := _out(k, pos); var vn := vel.dot(n); if vn < 0.0: vel -= n * vn
	_anchor()

## Where and when the ball next comes down through height y (coarse, for AI and camera). Returns Vector4(x, y, z, t).
func predict(y: float, tmax := 3.0) -> Vector4:
	var b := BallSolver.new()
	b.pos = pos; b.vel = vel; b.rot = rot
	var t := 0.0
	while t < tmax:
		b.step(1.0 / 60.0); t += 1.0 / 60.0
		if b.vel.y <= 0.0 and b.pos.y <= y or b.hit_floor: break
	return Vector4(b.pos.x, b.pos.y, b.pos.z, t)
