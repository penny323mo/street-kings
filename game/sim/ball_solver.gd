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

const NET_END := 2.62; const CORDS := 11.0
func step(dt: float) -> void:
	if netted:
		if pos.y < NET_END or pos.y > Court.HOOP_Y + 0.1 or Vector2(pos.x, pos.z).length() > 0.3: netted = false
		else: var f := exp(-CORDS * dt); vel = Vector3(vel.x * f, -0.4 + (vel.y + 0.4) * f, vel.z * f)          # a slam is braked, a soft one slips through
	var left := dt
	var it := 0
	while left > 1e-7:
		it += 1
		var sp := vel.length() + Court.G * left
		if not pos.is_finite() or sp > 40.0: invalid = true; return
		var near := pos.distance_squared_to(Vector3(0, 3.3, -0.2)) < (1.35 + sp * left) * (1.35 + sp * left)
		var t := left
		var kind := 0                        # 1 hoop, 2 floor
		var fall := pos.y - Court.R
		var disc := vel.y * vel.y + 2.0 * Court.G * maxf(fall, 0.0)
		var tf := (vel.y + sqrt(disc)) / Court.G
		if tf < t: t = maxf(tf, 0.0); kind = 2
		if near:
			var s := 0.0; var done := false
			for _k in 48:
				var q := pos + vel * s; q.y -= 0.5 * Court.G * s * s
				var d := dist(q)
				if d < 2e-5:
					var w := vel; w.y -= Court.G * s
					var close: float = -w.dot(_contact(q)[0])
					if close > 0.0:
						t = minf(s + maxf(d, 0.0) / maxf(close, 0.05), t); kind = 1; done = true
						break
					d = 4e-5
				s += maxf(d, 2e-5) / maxf(sp, 1e-6)
				if s >= t: done = true; break
			if not done: t = s; kind = 0        # grazing: go on from here, never skip the rest of the step
		gate.seg(pos, vel, Court.G, t)
		pos += vel * t; pos.y -= 0.5 * Court.G * t * t; vel.y -= Court.G * t; left -= t
		if kind == 1:
			var c := _contact(pos); var n: Vector3 = c[0]
			var vn := vel.dot(n)
			if vn < 0.0:
				_rub(n, -vn * (1.0 + (c[1] if vn < -0.25 else 0.0)), MU_RIM if c[2] else MU_BOARD)
				hit_speed = maxf(hit_speed, -vn)
				if c[2]: hit_rim = true
				else: hit_board = true
			if it > 24:                      # sustained contact: slide on the surface for the rest of the step
				_slide(left); left = 0.0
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
		var dd := dist(pos) if near else 1.0
		if dd < 0.0: pos -= (_contact(pos)[0] as Vector3) * dd

func _slide(left: float) -> void:
	while left > 1e-7:
		var h := minf(left, 0.002 / maxf(vel.length(), 1e-3))
		vel.y -= Court.G * h
		if dist(pos) < 5e-5:
			var n: Vector3 = _contact(pos)[0]
			var vn := vel.dot(n)
			if vn < 0.0: vel -= n * vn
		var o := pos
		pos += vel * h
		var d := dist(pos)
		if d < 0.0: pos -= (_contact(pos)[0] as Vector3) * d
		gate.seg(o, (pos - o) / h, 0.0, h)
		left -= h

## Where and when the ball next comes down through height y (coarse, for AI and camera). Returns Vector4(x, y, z, t).
func predict(y: float, tmax := 3.0) -> Vector4:
	var b := BallSolver.new()
	b.pos = pos; b.vel = vel; b.rot = rot
	var t := 0.0
	while t < tmax:
		b.step(1.0 / 60.0); t += 1.0 / 60.0
		if b.vel.y <= 0.0 and b.pos.y <= y or b.hit_floor: break
	return Vector4(b.pos.x, b.pos.y, b.pos.z, t)
