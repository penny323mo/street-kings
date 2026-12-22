class_name Shooting
## Aim error is decided before release; after release only physics acts (docs/07 §5).
const DIST: Array[float] = [1.5, 4.6, 6.0, 6.9, 8.0]
const CONTEST: Array[float] = [0.0, 0.4, 0.8]
## Sigma (m) for the reference shooter r=70: [contest][perfect, good, other][distance]. Calibrated offline, seeds 301-304.
const SIGMA := [
	[[.0623, .0694, .0788, .0890, .1121], [.0922, .1082, .1208, .1389, .1665], [.1467, .1732, .1928, .2178, .2947]],
	[[.0922, .1001, .1099, .1229, .1516], [.1337, .1457, .1613, .1802, .2246], [.2125, .2384, .2697, .3149, .4487]],
	[[.1238, .1357, .1471, .1607, .2023], [.1892, .1912, .2144, .2433, .3299], [.3165, .3876, .4265, .4961, .7293]]]
const PERFECT_MS := 25.0
const GOOD_MS := 66.0

static func timing_class(ms: float) -> int:
	return 0 if absf(ms) <= PERFECT_MS else (1 if absf(ms) <= GOOD_MS else 2)

static func bias(ms: float) -> float:      # early long, late short
	if absf(ms) <= GOOD_MS: return 0.0
	return -signf(ms) * minf(0.35, 0.0012 * (absf(ms) - GOOD_MS))

static func sigma(d: float, tc: int, c: float) -> float:
	var i := 0
	while i < 3 and d > DIST[i + 1]: i += 1
	var fd := (d - DIST[i]) / (DIST[i + 1] - DIST[i])
	fd = clampf(fd, -0.35, 2.5)
	var j := 0 if c < 0.4 else 1
	var fc := clampf((c - CONTEST[j]) / 0.4, 0.0, 1.5)
	var a: Array = SIGMA[j][tc]; var b: Array = SIGMA[j + 1][tc]
	return maxf(0.02, lerpf(lerpf(a[i], a[i + 1], fd), lerpf(b[i], b[i + 1], fd), fc))

static func skill(r: float) -> float: return (1.45 - 0.0065 * r) / 0.995

static func sigma_cap(d: float) -> float: return minf(1.0, maxf(0.12, (d - 0.3) / 2.5))

static func trunc_gauss(rng: RandomNumberGenerator) -> float: return clampf(rng.randfn(), -2.5, 2.5)

## Launch velocity that passes through target. extra: degrees above the minimum-speed angle.
static func launch(from: Vector3, target: Vector3, extra := 4.0) -> Vector3:
	var f := Vector2(target.x - from.x, target.z - from.z)
	var l := maxf(f.length(), 0.05)
	var dy := target.y - from.y
	var th := PI / 4 + 0.5 * atan2(dy, l) + deg_to_rad(extra)
	th = minf(th, deg_to_rad(84.0))
	var c := cos(th)
	var v := l * sqrt(Court.G / (2.0 * c * c * maxf(l * tan(th) - dy, 1e-4)))
	f /= l
	return Vector3(f.x * v * c, v * sin(th), f.y * v * c)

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
## Offline make probability for a depth sigma; used by the AI to judge shots, never to decide a result.
static func make_prob(sg: float) -> float:
	if sg <= _MS[0]: return _MK[0]
	for i in _MS.size() - 1:
		if sg <= _MS[i + 1]: return lerpf(_MK[i], _MK[i + 1], (sg - _MS[i]) / (_MS[i + 1] - _MS[i]))
	return 0.03
