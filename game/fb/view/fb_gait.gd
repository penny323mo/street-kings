class_name FbGait
extends Gait
## The runner of the shared Gait, with a ball at his feet: the strides are stretched or shortened a little so that the foot that has to touch the ball is swinging forward at that moment. It goes through the ball and comes down behind it.
const AT := 0.66                             # share of the swing that has passed when the foot meets the ball
const LEG := 7.4                             # m/s a foot in the air passes the body, and 1.6 times his speed on top
const LEAD := 0.17                           # s before the touch from which the foot heads for the ball
var tune := 1.0                              # stride rate against the natural one
var model: CharModel                         # with it, his shoes keep out of the ball
var bp := Vector3(0, -9, 0)                  # the ball
var hit := {}                                # the touch that comes: k, left (s to it), at (ankle, world), q, v (of the foot, world), d (the way the ball goes), out (its speed then)
var next := {}                               # the same touch as soon as it is known: k, left, d
var after := {}                              # the foot that has just played it, on its way down: k, from, q, s (how far it goes on), d, t, len
var drawn: Array[float] = [INF, INF]         # the way each foot pointed in the last picture
func begin(l: Vector3, r: Vector3, dir: Vector3, sp: float, floor_y: float, face: float, ah: float) -> float:
	var x := super(l, r, dir, sp, floor_y, face, ah); aloft = 0.0; prop = -1
	for k in 2: up_s[k] = 1.0 if at[k].y > floor_y + ah + 0.03 else 0.0
	for k in 2:
		if drawn[k] != INF: yaw[k] = drawn[k]; rot[k] = Quaternion(Vector3.UP, drawn[k]); lift[k] = rot[k]; ball[k] = Vector3(at[k].x, floor_y, at[k].z) + Vector3(sin(drawn[k]), 0, cos(drawn[k])) * BALL
	return x
var aloft := 0.0                             # s neither foot has been on the floor
var up_s := [0.0, 0.0]                       # s each foot has been off it
## A foot that stood has to be speeded up first: in its first pictures off the floor it does not get as far as in the middle of the swing. up: s since it left.
static func off_floor(was: Vector3, to: Vector3, up: float, sp: float, dt: float) -> Vector3:
	var go := Vector2(to.x - was.x, to.z - was.z); var most := (8.0 + 2.6 * sp) * dt * (0.10 + up / 0.055); if up > 0.05 or go.length() <= most: return to
	go *= most / go.length(); return Vector3(was.x + go.x, to.y, was.z + go.y)
## Who brakes takes the foot off early that he cannot use any more, and then nothing holds him until it is the other one's turn: he floated for a third of a second. The leg that comes hurries.
static func flight(v: float, height: float) -> float: return maxf(0.5 - of(DUTY, v), 0.0) * 2.0 / rate(v, height)          # s a runner is in the air between two steps
func pace(v: float, height: float) -> float: return super(v, height) * (tune if (prop < 0 or turn) and aloft < (0.045 if gone[0] or gone[1] else flight(v, height)) else maxf(tune, 1.0) * 2.2)          # also while he stands on a foot whose turn it is not yet
## Who brakes with the ball at his feet has taken one foot off early and needs the other one for the touch: nobody held him for 13 pictures, at 1 to 2 m/s. The foot that does not play comes down under him, out of its turn, and he stands on it until the other one is down.
const HELD := 0.085                          # s longer in the air than a runner is anyway: only who really hangs
const SLOW := 3.4                            # m/s: above that he flies from one step to the next
var prop := -1                               # that foot, until the other one is down
var turn := false                            # it is its turn now
func _hold(was: Array, stood: Array, pos: Vector3, v: Vector3, face: float, height: float, ah: float, joint: Array, leg: float, pelvis: Quaternion, dt: float) -> void:
	var sp := v.length()
	if prop < 0:
		if down[0] or down[1] or sp > SLOW or aloft + dt < flight(sp, height) + HELD: return
		var plays: int = hit.k if not hit.is_empty() else after.get("k", -1); if hit.is_empty() and plays >= 0 and after.t > after.len * 0.7: plays = 1 - plays          # the one that has just played it is nearly down again
		prop = 1 - plays if plays >= 0 else 0 if at[0].y < at[1].y else 1; stood[prop] = false
	elif not hit.is_empty() and hit.k == prop and not down[1 - prop]: prop = 1 - prop; stood[prop] = false          # that one plays the next ball: over to the other
	var k := prop
	turn = down[k]; if down[1 - k]: prop = -1; return          # the other one has him
	if turn: return          # its turn has come; it may be taken off early once more, because he still brakes: then he goes on standing on it
	if stood[k]:
		var q := Quaternion(Vector3.UP, yaw[k]); var up := _heel(ball[k], q, pos.y, ah, joint[k], leg, pelvis)
		if up < 0.0: prop = -1; return          # he has left it behind
		rot[k] = q * Quaternion(Vector3.RIGHT, up); at[k] = _stand(ball[k], rot[k], pos.y, ah); down[k] = true; seen[k] = at[k] - pos; return
	var flat := Quaternion(Vector3.UP, face); var b := Vector3(joint[k].x, pos.y, joint[k].z) + v * 0.05 + flat * Vector3(0, 0, BALL - 0.03); var heel := maxf(_heel(b, flat, pos.y, ah, joint[k], leg, pelvis), 0.0); var to_q := flat * Quaternion(Vector3.RIGHT, heel); var to := _stand(b, to_q, pos.y, ah)          # his hips are up between two steps: he comes down on the ball of the foot
	var from_: Vector3 = was[k] + v * dt; var far := Vector2(to.x - from_.x, to.z - from_.z).length(); to.y += 0.05 * smoothstep(0.02, 0.05, far)          # first over the place, then down
	at[k] = from_ + (to - from_).limit_length(minf((LEG + 1.6 * sp) * dt, maxf(far * 0.65, 0.03))); rot[k] = rot[k].slerp(to_q, 0.6); var low := INF; for q: Vector3 in FbFoot.shape(model)[k]: low = minf(low, (rot[k] * q).y)
	at[k].y = maxf(at[k].y, pos.y - low + 0.03 * smoothstep(0.02, 0.05, far)); seen[k] = at[k] - pos          # toes that still point down are not to scrape on the way
	if far < 0.03 and at[k].y < to.y + 0.012: down[k] = true; rot[k] = to_q; yaw[k] = face; ball[k] = Vector3(at[k].x, pos.y, at[k].z) + (b - Vector3(to.x, pos.y, to.z)); at[k] = _stand(ball[k], to_q, pos.y, ah); seen[k] = at[k] - pos
## How far the heel has to be up, rad, for the leg to reach a foot whose ball is there. -1: it does not reach.
func _heel(b: Vector3, q: Quaternion, floor_y: float, ah: float, hip: Vector3, leg: float, pelvis: Quaternion) -> float:
	var up := 0.0
	while _over(_stand(b, q * Quaternion(Vector3.RIGHT, up), floor_y, ah) - hip, leg, pelvis): up += 0.15; if up > 0.95: return -1.0
	return up

## left: s until foot k touches. Works out how much quicker or slower he has to step.
func lock(phase: float, v: float, height: float, k: int, left: float, dt: float) -> void:
	var to := 1.0
	if left > 0.02:
		var d := of(DUTY, v); var x := _part(phase, v, k); var r := super.pace(v, height) * 0.5
		var e := wrapf(d + AT * (1.0 - d) - x - r * left, -0.5, 0.5); to = clampf(1.0 + e / maxf(r * left, 0.05), 0.62, 1.45)
	tune = move_toward(tune, to, dt * 9.0)
func loose(dt: float) -> void: tune = move_toward(tune, 1.0, dt * 4.0)
static func _part(phase: float, v: float, k: int) -> float: return fposmod(phase - of(MID, v) - 0.5 * k + of(DUTY, v) * 0.5, 1.0)          # share of the stride since this foot came down

func follow(sole: Array, clip: Array[Quaternion], phase: float, pos: Vector3, v: Vector3, face: float, height: float, ah: float, wide: float, push: Vector3, joint: Array, leg: float, pelvis: Quaternion, dt: float) -> void:
	if not hit.is_empty() and hit.left > 0.0 and hit.left < LEAD * 0.8 and down[hit.k]: gone[hit.k] = true          # it leaves the floor in time
	var was := [at[0], at[1]]; var stood := [down[0], down[1]]
	for k in 2: if down[k]: yaw[k] = FbStepper.pivot(yaw[k], face, k, dt)
	super(sole, clip, phase, pos, v, face, height, ah, wide, push, joint, leg, pelvis, dt)
	for k in 2:
		if down[k] and not stood[k]:          # it stands where it came down: the ball may have kept it from the place it was meant for
			var b: Vector3 = was[k] + rot[k] * Vector3(0, 0, BALL); b.y = pos.y; ball[k] = b + (Vector3(ball[k].x, pos.y, ball[k].z) - b).limit_length(0.012); at[k] = _stand(ball[k], rot[k], pos.y, ah); seen[k] = at[k] - pos
			if after.get("k", -1) == k: after = {}
	_hold(was, stood, pos, v, face, height, ah, joint, leg, pelvis, dt)
	aloft = 0.0 if down[0] or down[1] else aloft + dt
	for k in 2:
		up_s[k] = 0.0 if down[k] else up_s[k] + dt
		if not down[k] and k != prop and not (hit.get("k", -1) == k and float(hit.left) < LEAD): at[k] = off_floor(was[k], at[k], up_s[k], v.length(), dt); at[k].y = maxf(at[k].y, pos.y + ah + 0.030 * smoothstep(0.03, 0.07, Vector2(at[k].x - was[k].x, at[k].z - was[k].z).length()) * (0.5 if stood[k] else 1.0)); seen[k] = at[k] - pos          # nor does it scrape while it travels
	if not hit.is_empty() and not down[hit.k]:
		var k: int = hit.k; var w := smoothstep(LEAD, 0.035, hit.left)
		if w > 0.0:
			var to_: Vector3 = at[k].lerp((hit.at as Vector3) - (hit.v as Vector3) * float(hit.left), w); var go: Vector3 = to_ - v * dt - was[k]
			_put(k, was[k] + v * dt + go.limit_length((LEG + 1.6 * v.length()) * dt), rot[k].slerp(hit.q, w), pos, ah)          # no quicker than a leg, also when the touch has just been moved
		if hit.left < 0.004:          # there: on it goes, slower and slower, until it stands
			var sp := v.length(); var r := pace(sp, height) * 0.5; var len_ := clampf((1.0 - _part(phase, sp, k)) / r, 0.07, 0.24)
			after = {"k": k, "from": hit.at, "q": hit.q, "v": v / maxf(sp, 0.01) * clampf(minf(hit.get("out", 9.0), sp * 1.5 + 0.5), sp * 0.8, 9.0), "d": hit.d, "t": 0.0, "len": len_}
	elif not after.is_empty() and not down[after.k]:
		var k: int = after.k; after.t += dt; var u := clampf(after.t / after.len, 0.0, 1.0); var flat := Quaternion(Vector3.UP, face)
		var e := maxf(minf(u, 0.92) - 0.35, 0.0); var to: Vector3 = (after.from as Vector3) + (after.v as Vector3) * float(after.len) * (minf(u, 0.35) + e - e * e / 1.14); to.y = lerpf(after.from.y, pos.y + ah, smoothstep(0.0, 0.92, u)); _put(k, to, (after.q as Quaternion).slerp(flat, smoothstep(0.1, 0.95, u)), pos, ah)
		if model: at[k] = FbFoot.behind(model, k, at[k], rot[k], bp, after.d); seen[k] = at[k] - pos
	if model and not next.is_empty() and next.left > 0.012 and next.left < 0.36 and not down[next.k]:          # the one that is going to play it stays behind it from the start of that swing
		var h: int = next.k; if (at[h] - bp).dot(next.d) < 0.12: at[h] = FbFoot.behind(model, h, at[h], rot[h], bp, next.d)
		at[h] = FbFoot.out(model, h, at[h], rot[h], bp, pos.y); seen[h] = at[h] - pos
	if model: for k in 2: if not down[k] and k != after.get("k", -1): at[k] = FbFoot.out(model, k, at[k], rot[k], bp, pos.y); seen[k] = at[k] - pos          # and nobody swings a foot through a ball
func _put(k: int, a: Vector3, q: Quaternion, pos: Vector3, ah: float) -> void:
	var toe := q * Vector3(0, -ah, BALL + 0.06); var heel := q * Vector3(0, -ah, HEEL); a.y = maxf(a.y, pos.y - minf(toe.y, heel.y) + 0.012); at[k] = a; rot[k] = q; seen[k] = a - pos
