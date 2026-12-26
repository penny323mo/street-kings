class_name FbBall
extends RefCounted
## The football: its own position, speed and spin, always. Nobody carries it.
## A hollow ball of 430 g on hard ground: it slides, then rolls; it bounces less the harder it lands; air slows it and a spin bends it. Every contact is found on the way (swept), so it goes through nothing at any speed.
const R := FbPitch.R
const G := FbPitch.G
const AIR := 0.5 * 1.19 * PI * R * R / FbPitch.MASS          # half rho A / m: times Cd v2 it is the drag, times Cl v2 the push of the spin
const BEND := 1.35                           # the push of a spin is a third stronger than in nature: on a pitch of 26 m a true curve could hardly be seen
const MU := 0.55                             # rubber on painted concrete
const ROLL := 0.45                           # m/s2 lost while it rolls
const STICK := 2.5                           # 1 + m R2 / I of a thin shell: the share of a slip that friction has to take away is 1 / STICK
const E_FLOOR := 0.68
const E_BOARD := 0.62
const E_WIRE := 0.34
const E_POST := 0.70
const E_BODY := 0.30
const E_NET := 0.12
const REST := 0.45                           # m/s: slower than this it stays down
const EPS := 0.0001
const HL := FbPitch.HALF_L
const HW := FbPitch.HALF_W
const HIT := FbPitch.POST + R                # middle of the ball to the middle of a post it touches
const NET_K := 900.0                         # the net gives way: 1/s2 and 1/s, a push only, never a pull
const NET_C := 60.0
const NET_GIVE := 0.40

## A part of a man that the ball can hit: an upright cylinder. Two legs, a trunk; a man on the floor is a row of low ones.
class Body:
	var id := -1
	var c := Vector2.ZERO
	var v := Vector2.ZERO
	var r := 0.2
	var y0 := 0.0
	var y1 := 1.8
	var soft := E_BODY
	func _init(i := -1, c_ := Vector2.ZERO, v_ := Vector2.ZERO, r_ := 0.2, a := 0.0, b := 1.8, e := E_BODY) -> void: id = i; c = c_; v = v_; r = r_; y0 = a; y1 = b; soft = e

var pos := Vector3(0, FbPitch.R, 0)
var vel := Vector3.ZERO
var spin := Vector3.ZERO                     # rad/s, world axes
var hits: Array = []                         # what it met in the last step: [what, speed into it, id]
var scored := -1                             # the team that has just scored (in this step), else -1
var counted := false                         # a goal is counted once, until the ball is put back into play

var area := -1                               # 0 in the cage, 1 in a goal, 2 behind the boards (tests only), -1 not known yet

func copy_from(o: FbBall) -> void: pos = o.pos; vel = o.vel; spin = o.spin; counted = o.counted; area = o.area
func place(p: Vector2, y := R) -> void: pos = Vector3(p.x, y, p.y); vel = Vector3.ZERO; spin = Vector3.ZERO; counted = false; scored = -1; area = -1
func flat() -> Vector2: return Vector2(pos.x, pos.z)
func flat_vel() -> Vector2: return Vector2(vel.x, vel.z)
func grounded() -> bool: return pos.y < R + 0.004 and absf(vel.y) < 0.01
## The spin of a ball that rolls with this speed.
static func rolling(v: Vector2) -> Vector3: return Vector3(v.y / R, 0.0, -v.x / R)
func in_goal() -> bool: return area == 1
## There is one way into a goal: from the cage through the mouth. So where it is follows from where it was.
func _where() -> void:
	if absf(pos.x) <= HL: area = 0
	elif area == 0: area = 1
	elif area < 0: area = 1 if absf(pos.x) < HL + FbPitch.GOAL_D and absf(pos.z) < FbPitch.POST_Z and pos.y < FbPitch.BAR_Y else 2

func step(dt := FbPitch.TICK, bodies: Array = []) -> void:
	hits.clear(); scored = -1
	var s := vel.length(); var n := 1 if s < 3.0 and grounded() else (2 if s < 14.0 else 4)
	for i in n: _sub(dt / n, bodies)

## The step of a ball that nobody touches, for looking ahead: the same numbers as step(). Nearly always it rolls somewhere in the open, and then most of the questions have the same answer.
func ahead() -> void:
	if area != 0 or pos.y >= R + 0.004 or absf(vel.y) >= 0.01: step(); return
	hits.clear(); scored = -1
	var s := vel.length(); var n := 1 if s < 3.0 else (2 if s < 14.0 else 4); var dt := FbPitch.TICK / n
	for i in n:
		if pos.y >= R + 0.004 or absf(vel.y) >= 0.01 or absf(pos.x) > HL - 1.5 or absf(pos.z) > HW - 1.0: _sub(dt, []); continue
		var was := vel; spin *= 1.0 - 0.22 * dt; pos.y = R; vel.y = 0.0; var a := _air(vel); vel.x += a.x * dt; vel.z += a.z * dt
		if a.y > G: vel.y = (a.y - G) * dt
		else: _rub(dt, G - a.y)
		var go := (was + vel) * 0.5
		if vel.y == 0.0: go.y = 0.0; pos += go * dt
		else: _travel(go, dt, [])

## Resistance falls when the air round the ball turns turbulent (12 to 16 m/s).
static func drag_of(s: float) -> float: return lerpf(0.45, 0.22, smoothstep(10.0, 16.0, s))
func _air(v: Vector3) -> Vector3:
	var s := v.length()
	if s < 0.05: return Vector3.ZERO
	var a := v * (-AIR * drag_of(s) * s)
	var w := spin.length()
	if w > 0.5: var k := R * w / s; a += spin.cross(v) * (BEND * AIR * s / w * k / (2.0 * k + 1.0))
	return a

func _sub(dt: float, bodies: Array) -> void:
	_where(); var was := vel; spin *= 1.0 - 0.22 * dt          # the air stops a spin slowly, on the ground too
	if grounded():
		pos.y = R; vel.y = 0.0
		var a := _air(vel); vel.x += a.x * dt; vel.z += a.z * dt
		if a.y > G: vel.y = (a.y - G) * dt                    # a hard back spin can lift it
		else: _rub(dt, G - a.y)
	else:
		var a := _air(vel); a.y -= G; vel += a * dt
	if area == 1: _net(dt)
	var go := (was + vel) * 0.5                             # the path of a steady push is exact this way
	if vel.y == 0.0 and pos.y <= R + 0.004: go.y = 0.0
	_travel(go, dt, bodies)
	_where()
	if not counted and absf(pos.x) >= FbPitch.LINE + R and in_goal():
		counted = true; scored = 0 if pos.x > 0.0 else 1

## Friction with the ground: first it slides (and its spin turns), then it rolls.
func _rub(dt: float, press: float) -> void:
	var ux := vel.x + R * spin.z; var uz := vel.z - R * spin.x
	var u := sqrt(ux * ux + uz * uz); var most := MU * press * dt
	if u > STICK * most:
		var fx := -ux / u * most; var fz := -uz / u * most
		vel.x += fx; vel.z += fz; spin.x -= fz * (STICK - 1.0) / R; spin.z += fx * (STICK - 1.0) / R
	else:
		vel.x -= ux / STICK; vel.z -= uz / STICK
		var s := sqrt(vel.x * vel.x + vel.z * vel.z); var k := maxf(0.0, 1.0 - ROLL * dt / maxf(s, 0.0001)); vel.x *= k; vel.z *= k
		spin.x = vel.z / R; spin.z = -vel.x / R
	spin.y = move_toward(spin.y, 0.0, 14.0 * dt)

## Inside the goal the net gives way, takes the speed out of the ball and lets it fall.
func _net(dt: float) -> void:
	var s := signf(pos.x)
	var d := s * pos.x - (HL + FbPitch.GOAL_D - R)
	if d > 0.0: var v := s * vel.x; _catch(v); vel.x = s * _give(v, d, dt); vel.y *= 1.0 - minf(6.0 * dt, 0.5); vel.z *= 1.0 - minf(6.0 * dt, 0.5)
	d = absf(pos.z) - (FbPitch.POST_Z - R)
	if d > 0.0 and s * pos.x > HL + FbPitch.POST: var z := signf(pos.z); var v := z * vel.z; _catch(v); vel.z = z * _give(v, d, dt); vel.x *= 1.0 - minf(6.0 * dt, 0.5)
	d = pos.y - (FbPitch.BAR_Y - R)
	if d > 0.0 and s * pos.x > HL + FbPitch.POST: _catch(vel.y); vel.y = _give(vel.y, d, dt); vel.x *= 1.0 - minf(6.0 * dt, 0.5)
func _catch(v: float) -> void: if v > 1.0: hits.append(["NET", v, -1])
func _give(v: float, d: float, dt: float) -> float: return minf(v, maxf((v - NET_K * d * dt) / (1.0 + NET_C * dt), -0.5))

# ---- the way through the cage ----
var _n := Vector3.ZERO                       # normal, bounce, grip and name of the contact found last
var _e := 0.0
var _mu := 0.0
var _what := ""
var _id := -1
var _sv := Vector3.ZERO                      # speed of what it hits

func _travel(go: Vector3, dt: float, bodies: Array) -> void:
	if area == 0 and bodies.is_empty():          # nothing in reach of this step, as nearly always: the same place, without asking wall by wall
		var x := absf(pos.x); var to := pos.y + go.y * dt
		if x <= HL - 1.2 and x + absf(go.x) * dt < HL - R - 0.001 and absf(pos.z) + absf(go.z) * dt < HW - R - 0.001 and to < FbPitch.CAGE_H - R - 0.001 and (go.y >= 0.0 or to > R + 0.001): pos += go * dt; return
	var left := dt
	for guard in 8:
		var t := _first(go, left, bodies)
		if t > left: pos += go * left; return
		pos += go * t; left -= t
		if _what == "FLOOR":                                  # it lands with the speed it has at that moment, not at the end of the step
			vel.y += G * left; go += _bounce()
			if vel.y > 0.0: go.y = vel.y - 0.5 * G * left; vel.y -= G * left
			else: go.y = 0.0
		else: go += _bounce()
		if left <= 0.0: return

## Time to the first thing in the way, and what it is.
func _first(go: Vector3, left: float, bodies: Array) -> float:
	var best := left + 1.0; var t := 0.0; var ax := absf(pos.x)
	if go.y < 0.0:
		t = maxf((R - pos.y) / go.y, 0.0)
		if t < best: best = t; _mark(Vector3.UP, 0.0, MU, "FLOOR")
	if area == 0:
		if go.y > 0.0 and pos.y + go.y * left > FbPitch.CAGE_H - R:
			t = maxf((FbPitch.CAGE_H - R - pos.y) / go.y, 0.0)
			if t < best: best = t; _mark(Vector3.DOWN, E_NET, 0.3, "ROOF")
		if absf(go.z) > 0.0:
			var s := signf(go.z); t = maxf((HW - R - s * pos.z) / (s * go.z), 0.0)
			if t < best: best = t; _wall(Vector3(0, 0, -s), pos.y + go.y * t)
		if absf(go.x) > 0.0:
			var s := signf(go.x); t = maxf((HL - R - s * pos.x) / (s * go.x), 0.0)
			if t < best and (s * pos.x >= 0.0 or t <= left):
				var y := pos.y + go.y * t; var z := pos.z + go.z * t
				if absf(z) >= FbPitch.POST_Z or y >= FbPitch.BAR_Y: best = t; _wall(Vector3(-s, 0, 0), y)
	elif area == 2:                                    # behind the boards: only reached by a test, and solid from there as well
		t = _outside(go)
		if t < best: best = t
	else:                                                  # the net has a limit
		var s := signf(pos.x)
		if s * go.x > 0.0:
			t = maxf((HL + FbPitch.GOAL_D - R + NET_GIVE - s * pos.x) / (s * go.x), 0.0)
			if t < best: best = t; _mark(Vector3(-s, 0, 0), 0.0, 0.3, "")
		if absf(go.z) > 0.0 and s * pos.x > HL + FbPitch.POST:
			var z := signf(go.z); t = maxf((FbPitch.POST_Z - R + NET_GIVE - z * pos.z) / (z * go.z), 0.0)
			if t < best: best = t; _mark(Vector3(0, 0, -z), 0.0, 0.3, "")
		if go.y > 0.0 and s * pos.x > HL + FbPitch.POST:
			t = maxf((FbPitch.BAR_Y - R + NET_GIVE - pos.y) / go.y, 0.0)
			if t < best: best = t; _mark(Vector3.DOWN, 0.0, 0.3, "")
	if ax > HL - 1.2:
		var px := HL * signf(pos.x)
		if pos.y < FbPitch.BAR_Y + FbPitch.POST + R:
			for s: float in [-1.0, 1.0]:
				t = _circle(pos.x - px, pos.z - s * FbPitch.POST_Z, go.x, go.z, HIT)
				if t < best and pos.y + go.y * t < FbPitch.BAR_Y + FbPitch.POST: best = t; _mark(Vector3(pos.x + go.x * t - px, 0, pos.z + go.z * t - s * FbPitch.POST_Z).normalized(), E_POST, 0.35, "POST")
		if absf(pos.z) < FbPitch.POST_Z + 1.0:
			t = _circle(pos.x - px, pos.y - FbPitch.BAR_Y, go.x, go.y, HIT)
			if t < best and absf(pos.z + go.z * t) <= FbPitch.POST_Z + FbPitch.POST + R * 0.5: best = t; _mark(Vector3(pos.x + go.x * t - px, pos.y + go.y * t - FbPitch.BAR_Y, 0).normalized(), E_POST, 0.35, "BAR")
	for b: Body in bodies:
		if pos.y - R >= b.y1 - 0.01:                          # it comes down on his head or on a man who lies there
			if go.y >= 0.0: continue
			t = maxf((b.y1 + R - pos.y) / go.y, 0.0); var top := Vector2(pos.x + (go.x - b.v.x) * t - b.c.x, pos.z + (go.z - b.v.y) * t - b.c.y)
			if t < best and top.length() < b.r + R * 0.7: best = t; _mark(Vector3(top.x / (b.r + R), 0.9, top.y / (b.r + R)).normalized(), b.soft, 0.5, "BODY"); _id = b.id; _sv = Vector3(b.v.x, 0, b.v.y)
			if top.length() < b.r + R * 0.7: continue
		if pos.y - R > b.y1 or pos.y + R < b.y0: continue
		t = _circle(pos.x - b.c.x, pos.z - b.c.y, go.x - b.v.x, go.z - b.v.y, b.r + R)
		if t < best and pos.y + go.y * t < b.y1 + R * 0.7:
			best = t; var n := Vector3(pos.x + (go.x - b.v.x) * t - b.c.x, 0, pos.z + (go.z - b.v.y) * t - b.c.y).normalized()
			_mark(n if n != Vector3.ZERO else Vector3(-go.x, 0, -go.z).normalized(), b.soft, 0.5, "BODY"); _id = b.id; _sv = Vector3(b.v.x, 0, b.v.y)
	return best

func _mark(n: Vector3, e: float, mu: float, what: String) -> void: _n = n; _e = e; _mu = mu; _what = what; _id = -1; _sv = Vector3.ZERO
func _wall(n: Vector3, y: float) -> void: _mark(n, E_BOARD if y < FbPitch.BOARD_H else E_WIRE, 0.4 if y < FbPitch.BOARD_H else 0.6, "BOARD" if y < FbPitch.BOARD_H else "WIRE")
## Time until a point (x, y) from the middle of a circle, moving with (vx, vy), comes to its edge. Overlapping and still going in: now.
static func _circle(x: float, y: float, vx: float, vy: float, r: float) -> float:
	var b := x * vx + y * vy
	if b >= 0.0: return INF
	var c := x * x + y * y - r * r
	if c <= 0.0: return 0.0
	var a := vx * vx + vy * vy; var d := b * b - a * c
	return INF if d < 0.0 else maxf((-b - sqrt(d)) / a, 0.0)

func _outside(go: Vector3) -> float:
	var s := signf(pos.x); var x := s * pos.x; var vx := s * go.x; var best := INF
	if vx < 0.0: best = maxf((HL + R - x) / vx, 0.0); _mark(Vector3(s, 0, 0), E_WIRE, 0.4, "BACK")
	var lo := Vector3(HL, -9.0, -FbPitch.POST_Z - R); var hi := Vector3(HL + FbPitch.GOAL_D + R, FbPitch.BAR_Y + R, FbPitch.POST_Z + R)
	var p := Vector3(x, pos.y, pos.z); var v := Vector3(vx, go.y, go.z); var t0 := -INF; var t1 := INF; var n := Vector3.ZERO
	for k in 3:
		if absf(v[k]) < 1e-9:
			if p[k] < lo[k] or p[k] > hi[k]: return best
			continue
		var a := (lo[k] - p[k]) / v[k]; var b := (hi[k] - p[k]) / v[k]; var m := minf(a, b)
		if m > t0: t0 = m; n = Vector3.ZERO; n[k] = -signf(v[k])
		t1 = minf(t1, maxf(a, b))
	if t0 <= t1 and t1 > 0.0 and maxf(t0, 0.0) < best: best = maxf(t0, 0.0); _mark(Vector3(n.x * s, n.y, n.z), E_NET, 0.4, "NET_OUT")
	return best

## The push of the contact found last. Returns the change of speed.
func _bounce() -> Vector3:
	if _what == "BAR": var d := HIT - Vector2(pos.x - HL * signf(pos.x), pos.y - FbPitch.BAR_Y).length(); if d > EPS: pos += _n * d          # it slid in over the end of the bar
	var v := vel - _sv; var vn := v.dot(_n); pos += _n * EPS if _what != "FLOOR" else Vector3.ZERO
	if vn >= 0.0: return Vector3.ZERO
	var e := _e
	if _what == "FLOOR": e = 0.0 if -vn < REST else E_FLOOR * maxf(1.0 - 0.012 * maxf(-vn - 3.0, 0.0), 0.6)
	elif _what != "BODY" and _what != "": e *= maxf(1.0 - 0.008 * maxf(-vn - 5.0, 0.0), 0.7)
	if _what == "BODY" or _what != "" and -vn > 0.3: hits.append([_what, -vn, _id])
	var jn := -(1.0 + e) * vn; var u := v - _n * vn - spin.cross(_n) * R; var ul := u.length()
	var jt := Vector3.ZERO if ul < 0.0001 else -u * minf(1.0 / STICK, _mu * jn / ul)
	var dv := _n * jn + jt; vel += dv; spin -= _n.cross(jt) * ((STICK - 1.0) / R)
	if _what == "FLOOR" and e == 0.0: vel.y = 0.0; pos.y = R          # it stays down
	return dv
