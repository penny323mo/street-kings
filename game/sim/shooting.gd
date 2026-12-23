class_name Shooting
## Aim error is decided before release; after release only physics acts (docs/07 §5).
const DIST: Array[float] = [1.5, 4.6, 6.0, 6.9, 8.0]
const CONTEST: Array[float] = [0.0, 0.4, 0.8]
## Sigma (m) for the reference shooter r=70: [contest][perfect, good, other][distance]. Calibrated offline, seeds 301-304.
const SIGMA := [
	[[.0381, .0348, .0353, .0377, .0602], [.0922, .1082, .1208, .1389, .1665], [.09, .09, .09, .09, .09]],
	[[.0834, .0790, .0860, .0935, .1219], [.1337, .1457, .1613, .1802, .2246], [.10, .10, .10, .10, .10]],
	[[.1238, .1357, .1471, .1607, .2023], [.1892, .1912, .2144, .2433, .3299], [.11, .11, .11, .11, .11]]]
const PERFECT_MS := 25.0
const GOOD_MS := 66.0

## How exact PERFECT has to be (CR-026). Perfect always means it goes in, so what a rating is worth is the time he has to hit it: 31 ms either side for a rating of 96, 12 for 60, 3 for 28. A hand in the face takes up to two thirds of it, a shot from far out a fifth.
static func window(r: float, c := 0.0, d := 6.0) -> float: return maxf(2.5, 30.0 * (r / 95.0) * (r / 95.0)) * (1.0 - 0.65 * clampf(c / 0.8, 0.0, 1.0)) * (0.8 if d > 7.4 else 1.0)
static func timing_class(ms: float, win := PERFECT_MS) -> int:
	return 0 if absf(ms) <= win else (1 if absf(ms) <= GOOD_MS else 2)

## Bad timing is a miss you can read, not a lottery: too early is long (back rim), too late is short (front rim). OFF: how far off (m) in the middle of the window, [contest][distance].
const OFF := [[.25, .235, .25, .265, .29], [.26, .285, .32, .325, .33], [.30, .34, .34, .34, .34]]
static func bias(ms: float, d := 6.0, c := 0.0) -> float:
	if absf(ms) <= GOOD_MS: return 0.0
	return -signf(ms) * _cell(OFF, d, c) * lerpf(0.75, 1.25, clampf((absf(ms) - GOOD_MS) / 54.0, 0.0, 1.4))
static func _cell(t: Array, d: float, c: float) -> float:
	var i := 0
	while i < 3 and d > DIST[i + 1]: i += 1
	var fd := clampf((d - DIST[i]) / (DIST[i + 1] - DIST[i]), -0.35, 2.5); var j := 0 if c < 0.4 else 1; var fc := clampf((c - CONTEST[j]) / 0.4, 0.0, 1.5)
	return lerpf(lerpf(t[j][i], t[j][i + 1], fd), lerpf(t[j + 1][i], t[j + 1][i + 1], fd), fc)

static func sigma(d: float, tc: int, c: float) -> float: return maxf(0.02, _cell([SIGMA[0][tc], SIGMA[1][tc], SIGMA[2][tc]], d, c))

static func skill(r: float) -> float: return (1.45 - 0.0065 * r) / 0.995 if r >= 70.0 else exp(0.017 * (70.0 - r))

## A great shooter needs a little room: with a hand in his face most of what sets him apart is gone, so somebody has to make him that room (CR-021).
static func under(r: float, c: float) -> float: var k := skill(r); return k if k >= 1.0 else lerpf(k, 1.0, 0.8 * clampf(c / 0.7, 0.0, 1.0))

static func sigma_cap(d: float) -> float: return minf(1.0, maxf(0.12, (d - 0.3) / 2.5))

static func trunc_gauss(rng: RandomNumberGenerator) -> float: return clampf(rng.randfn(), -2.5, 2.5)

## Launch velocity that passes through target. extra: degrees above the minimum-speed angle.
static func launch(from: Vector3, target: Vector3, extra := 4.0) -> Vector3:
	var f := Vector2(target.x - from.x, target.z - from.z)
	var l := maxf(f.length(), 0.05)
	var dy := target.y - from.y
	var th := PI / 4 + 0.5 * atan2(dy, l) + deg_to_rad(extra)
	th = minf(th, maxf(deg_to_rad(84.0), PI / 4 + 0.5 * atan2(dy, l)))          # not so steep that it comes straight down, but from right under the target never flatter than the arc of least energy: below the straight line no speed is enough (KI-43)
	var c := cos(th)
	var v := l * sqrt(Court.G / (2.0 * c * c * maxf(l * tan(th) - dy, 1e-4)))
	f /= l
	return Vector3(f.x * v * c, v * sin(th), f.y * v * c)

## A lay-up is laid over the iron, not thrown at the sky: the top of its way is `over` above the ring, and higher only as far as it needs to clear the iron on the way up (CR-029 D1).
static func lay(from: Vector3, target: Vector3, over: float) -> Vector3:
	var a := maxf(over, from.y - target.y + 0.04); var clear := Court.R + Court.TUBE; var v := Vector3.ZERO
	while true:
		var vy := sqrt(2.0 * Court.G * (target.y + a - from.y)); var t := vy / Court.G + sqrt(2.0 * a / Court.G)
		v = Vector3((target.x - from.x) / t, vy, (target.z - from.z) / t); if a >= 1.1: break
		var steep := sqrt(2.0 * Court.G * a) > 0.95 * Vector2(v.x, v.z).length()          # flatter than this the ring is too narrow for the ball
		var s := vy / Court.G - sqrt(2.0 * maxf(target.y + a - Court.HOOP_Y - clear, 0.0) / Court.G); if steep and (from.y > Court.HOOP_Y + clear or a >= 0.80 or Vector2(from.x + v.x * s, from.z + v.z * s).length() > Court.RIM_C + 0.105): break
		a += 0.04
	return v

## The same off the glass: the lowest way over the side of the ring to the board and down through the hoop. ZERO when there is none from here.
static func bank(from: Vector3, target: Vector3) -> Vector3:
	var zb := Court.BOARD_Z + Court.R; if from.z < zb + 0.35: return Vector3.ZERO
	for k in 14:
		var t1 := 0.24 + 0.03 * k; var vz := (zb - from.z) / t1; var t := t1 + (target.z - zb) / (-vz * Court.E_BOARD); var v := Vector3((target.x - from.x) / t, (target.y - from.y) / t + 0.5 * Court.G * t, vz)
		var hit := from.y + v.y * t1 - 0.5 * Court.G * t1 * t1; if hit < Court.HOOP_Y + 0.20 or Court.G * t - v.y < maxf(1.2, 0.9 * Vector2(v.x, vz * Court.E_BOARD).length()): continue
		if hit > Court.BOARD_Y1 - 0.25 or absf(from.x + v.x * t1) > 0.62: return Vector3.ZERO
		var free := true
		for i in 24: var s := t1 * (i + 1) / 24.0; free = free and BallSolver.d_rim(Vector3(from.x + v.x * s, from.y + v.y * s - 0.5 * Court.G * s * s, from.z + vz * s)) > 0.006
		if free: return v
	return Vector3.ZERO

## Velocity that reaches target after exactly t seconds.
static func timed(from: Vector3, target: Vector3, t: float) -> Vector3:
	var v := (target - from) / t
	v.y += 0.5 * Court.G * t
	return v

static func apply_error(from: Vector3, target: Vector3, depth: float, side: float) -> Vector3:
	var f := Vector3(target.x - from.x, 0, target.z - from.z)
	f = f.normalized() if f.length() > 1e-3 else Vector3(0, 0, -1)
	return target + f * depth + Vector3(-f.z, 0, f.x) * side

const _MS: Array[float] = [.030, .045, .060, .075, .090, .105, .120, .140, .160, .200, .250, .320, .45, .7, 1.0]
const _MK: Array[float] = [.99, .94, .873, .80, .724, .644, .567, .48, .402, .293, .215, .158, .109, .066, .033]
## Make probability of a badly timed shot, from the table of docs/07.
static func make_bad(d: float, c: float) -> float: return _cell([[.45, .16, .12, .10, .07], [.42, .10, .08, .07, .07], [.40, .08, .08, .08, .08]], d, c)
## Offline make probability for a depth sigma; used by the AI to judge shots, never to decide a result.
static func make_prob(sg: float) -> float:
	if sg <= _MS[0]: return _MK[0]
	for i in _MS.size() - 1:
		if sg <= _MS[i + 1]: return lerpf(_MK[i], _MK[i + 1], (sg - _MS[i]) / (_MS[i + 1] - _MS[i]))
	return 0.03
