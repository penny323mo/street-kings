class_name Joints
extends RefCounted
## The last step before a pose is shown: what the solvers and the clips ask for becomes something a human body can do (CR-027).
## Knees and elbows are hinges: thigh and upper arm turn with the bend, so the joint of the model folds where a joint folds. The forearm turns at most 88 degrees each way,
## a wrist bends 75 degrees up or down and 35 sideways, an ankle 38 upwards: a shin that leans further lifts the heel. Ranges: docs/06.
const KNEE_IN := -0.60; const KNEE_OUT := 0.90        # turn of the thigh, rad
const TOE_IN := -0.52; const TOE_OUT := 0.65
const DORSI := 0.66
const TURN := 1.53
const FLEX := 1.30; const SIDE := 0.60
const RATE := 9.0                                     # rad/s
const CLEAR := 0.115                                  # half the depth of a trunk, m
var trunk := [Vector3.ZERO, Vector3.ZERO, Quaternion.IDENTITY, 0.1, 0.05, Quaternion.IDENTITY, 0.0]          # hips, neck, chest, half depth, half width more, belly, height of the chest
var seen := [Vector3.ZERO, Vector3.ZERO]; var went := [Vector3.ZERO, Vector3.ZERO]          # hips and neck of the last picture, seen from the man, and how far they came in it
var knee_a := [0.0, 0.0]
var knee_on := false
var knee_l := [Vector3.INF, Vector3.INF]              # knee from the hip, last shown, turned with the body
var shin_l := [Vector3.INF, Vector3.INF]              # the way the shin pointed, the same
const SHIN := 22.0                                    # rad/s: a knee in a sprint opens at 20 to 25
var arm_z := [Vector3.ZERO, Vector3.ZERO]             # the way the forearm folds, seen from the chest
var arm_u := [Vector3.ZERO, Vector3.ZERO]
var swivel := [0.0, 0.0]
var twist := [0.0, 0.0]
var turn_most := TURN                                # a reach for the ball turns the forearm less, the wrist does the rest
var top := 9.0                                       # the fastest a hand travels past the body, m/s; a throw is quicker
var hand_l := [Vector3.INF, Vector3.INF]              # hand from the hips, last shown, turned with the body
var elbow_l := [Vector3.INF, Vector3.INF]             # and the elbow

static func _frame(x: Vector3, y: Vector3) -> Quaternion: return Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion()

func leg(an: Animator, k: int, dt: float) -> void:
	var l := 13 if k == 0 else 16; var s := 1.0 if k == 0 else -1.0; var g := an.g; var gp := an.gp; var la := an.rest[l + 1].length(); var lb := an.rest[l + 2].length()
	var h := gp[l]; var a := gp[l + 2]; var fq := g[l + 2]; var bend := Vector3.ZERO; var axis := Vector3.RIGHT
	var u := (a - h).normalized(); var n := _neutral(g[0], u); var e := gp[l + 1] - h; e -= u * e.dot(u)
	var toe := fq * Vector3(0, 0, 1); toe -= u * toe.dot(u)
	var f := clampf(n.signed_angle_to(toe, u) * -s, KNEE_IN, KNEE_OUT) if toe.length() > 0.25 else knee_a[k] as float          # signed: outwards is positive
	var c := f
	if e.length() > 0.02: var c0 := n.signed_angle_to(e, u) * -s; if absf(c0) < 1.9: c = lerpf(f, c0, lerpf(0.5, 1.0, an.knees_w) * smoothstep(0.02, 0.10, e.length()))
	var fold := smoothstep(0.80, 0.55, (a - h).length() / (la + lb)); c = clampf(c, KNEE_IN * (1.0 - 0.35 * fold), KNEE_OUT * (1.0 - 0.60 * maxf(fold * (1.0 - an.knees_w), 0.5 * an.knees_w)))          # a knee that is bent deep does not open as far
	if knee_on: c = (knee_a[k] as float) + clampf((c - (knee_a[k] as float)) * (1.0 - exp(-dt * 22.0)), -RATE * dt, RATE * dt)
	knee_a[k] = c
	var yaw := Quaternion(Vector3.UP, an.face_now)
	for i in 6:
		u = a - h; var d := clampf(u.length(), sqrt(la * la + lb * lb - 1.66 * la * lb), (la + lb) * 0.9985); u = u.normalized(); a = h + u * d
		bend = _neutral(g[0], u).rotated(u, c * -s); axis = (-u).cross(bend).normalized()
		var ca := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0); var kn := h + u * la * ca + bend * la * sqrt(maxf(0.0, 1.0 - ca * ca))
		if i == 0 and knee_l[k] != Vector3.INF and a.y - an.model.global_position.y > an.model.ankle + 0.03:          # a thigh swings at most 20 rad/s: the foot in the air follows it
			var t0: Vector3 = (yaw * (knee_l[k] as Vector3)).normalized(); var t1 := (kn - h).normalized(); var by := t0.angle_to(t1)
			if by > 20.0 * dt and by < 3.0:
				var high := a.y; kn = h + t0.slerp(t1, 20.0 * dt / by) * la; a = kn + (a - kn).normalized() * lb
				if a.y < high and Vector2(a.x - kn.x, a.z - kn.z).length() > 0.02:          # the shin folds instead: a foot that is off the floor does not scrape over it
					var ny := clampf((high - kn.y) / lb, -1.0, 1.0); var hz := Vector2(a.x - kn.x, a.z - kn.z).normalized() * sqrt(1.0 - ny * ny); a = kn + Vector3(hz.x, ny, hz.y) * lb
				u = (a - h).normalized(); var e2 := kn - h; e2 -= u * e2.dot(u)
				if e2.length() > 0.02: bend = e2.normalized(); axis = (-u).cross(bend).normalized()
		if i == 0 and shin_l[k] != Vector3.INF:          # nor does the shin turn over in one frame when the foot passes under the hip (CR-047)
			var s0: Vector3 = yaw * (shin_l[k] as Vector3); var s1 := (a - kn).normalized(); var go := s0.angle_to(s1); var lo := an.model.ankle
			if go > SHIN * dt and go < 3.1 and (a.y > lo + 0.03 or kn.y + s0.y * lb > lo + 0.05):
				var s2 := s0.slerp(s1, SHIN * dt / go).normalized(); var th := (kn - h).normalized(); var fold_ := s2 - th * s2.dot(th)
				if fold_.dot(_neutral(g[0], th)) > 0.0: s2 = (s2 - _neutral(g[0], th) * fold_.dot(_neutral(g[0], th))).normalized()          # a knee does not bend forwards
				a = kn + s2 * lb
				if a.y < lo + 0.03 and kn.y - lo - 0.03 < lb:          # still on its way: over the floor, not along it
					var ny := clampf((lo + 0.03 - kn.y) / lb, -1.0, 1.0); var hz := Vector2(a.x - kn.x, a.z - kn.z); hz = (hz.normalized() if hz.length() > 0.02 else Vector2(sin(an.face_now), cos(an.face_now)) * -1.0) * sqrt(1.0 - ny * ny); a = kn + Vector3(hz.x, ny, hz.y) * lb
				u = (a - h).normalized(); var e3 := kn - h; e3 -= u * e3.dot(u)
				if e3.length() > 0.02: bend = e3.normalized(); axis = (-u).cross(bend).normalized()
		gp[l + 1] = kn; gp[l + 2] = a; g[l] = _frame(axis, (h - kn).normalized()); g[l + 1] = _frame(axis, (kn - a).normalized())
		if i == 5: break
		var t := g[l + 1].inverse() * (fq * Vector3(0, 0, 1)); var up := asin(clampf(t.y, -1.0, 1.0)) - DORSI
		if up <= 0.002: break
		if a.y > an.model.ankle + 0.05:          # a foot in the air turns at the ankle, the leg stays as it is (CR-047)
			var fr := Quaternion(axis, (atan2(t.y, t.z) if t.y > 0.0 else asin(clampf(t.y, -1.0, 1.0))) - DORSI) * fq          # past a right angle the sine comes down again
			if a.y + (fr * an.rest[19 + k]).y > 0.02: fq = fr; break
		var ball := a + fq * an.rest[19 + k]; fq = Quaternion(axis, up) * fq; a = ball - fq * an.rest[19 + k]          # the heel comes up, the ball of the foot stays
	var t2 := g[l + 1].inverse() * (fq * Vector3(0, 0, 1)); if t2.y < -0.852: fq = Quaternion(axis, atan2(t2.y, t2.z) + asin(minf(0.852 / maxf(Vector2(t2.y, t2.z).length(), 0.1), 1.0))) * fq          # toes point down 58 degrees at most
	var o := g[l + 1].inverse() * fq * Vector3(0, 0, 1); var ya := atan2(o.x * s, o.z)
	if o.y < 0.93 and (ya > TOE_OUT or ya < TOE_IN): fq = Quaternion(g[l + 1] * Vector3.UP, (clampf(ya, TOE_IN, TOE_OUT) - ya) * s) * fq
	g[l + 2] = fq; knee_l[k] = yaw.inverse() * (gp[l + 1] - h); shin_l[k] = yaw.inverse() * (gp[l + 2] - gp[l + 1]).normalized()

## Where a knee points when the thigh goes along u and nothing is turned.
static func _neutral(pel: Quaternion, u: Vector3) -> Vector3:
	var v := pel.inverse() * u; var r := Vector3(0, 0, 1)
	if v.y < 0.999: r = Quaternion(Vector3.DOWN, v) * r
	r = pel * r; return (r - u * r.dot(u)).normalized()

## How far the shoulder is turned out of its range, rad: + too far outwards, - too far inwards. Arm in the frame of the chest, x outwards.
static func shoulder(ua: Vector3, be: Vector3) -> float:
	if ua.x < -0.66: return -0.66 - ua.x + 0.02          # nor across the chest
	if ua.y > 0.15 and ua.z < -0.35: return -0.35 - ua.z + 0.02          # a raised elbow does not go behind the ears
	if ua.y > 0.90: return 0.0
	var r := -(Quaternion(Vector3.DOWN, ua) * Vector3(0, 0, 1)).signed_angle_to(be, ua)
	return (r - 1.55 if r > 1.55 else r + 1.50 if r < -1.50 else 0.0)

var front := -0.03                       # how far before the shoulder a raised hand stays, m; more when it is thrown up for a rebound: the way up goes past the face, not past the ears
var easy := [0.0, 0.0]                      # an empty hand on its way up: the wrist goes with the forearm
func arm(an: Animator, k: int, dt: float, hold: bool) -> void:
	var a := 6 if k == 0 else 10; var s := 1.0 if k == 0 else -1.0; var g := an.g; var gp := an.gp; var la := an.rest[a + 1].length(); var lb := an.rest[a + 2].length()
	var sh := gp[a]; var hq := g[a + 2]; var che := g[2]; var inv := che.inverse(); var mir := Vector3(s, 1, 1); var hs := an.model.height / 1.85
	var yaw := Quaternion(Vector3.UP, an.face_now); var was: Vector3 = hand_l[k]
	var asked := gp[a + 2]
	if not hold:
		var r := inv * (gp[a + 2] - sh); var hi := smoothstep(-0.22, 0.06, r.y); r.z = maxf(r.z, lerpf(-1.0, front, hi)); r.x = maxf(r.x * s, lerpf(-1.0, -0.13, hi)) * s; gp[a + 2] = sh + che * r          # a raised hand is over the head or in front of it
		gp[a + 2] = _clear(gp[a + 2])          # and not in the chest
	# last of all the speed: whatever moved the hand, it does not get there in one frame
	var there := func(q: Vector3) -> Vector3: return q if was == Vector3.INF else gp[0] + yaw * (was + (yaw.inverse() * (q - gp[0]) - was).limit_length((13.5 if hold else top) * dt))
	gp[a + 2] = there.call(gp[a + 2])
	if not hold: hq = Quaternion((asked - sh).normalized(), (gp[a + 2] - sh).normalized()) * hq          # the hand goes along with the arm
	var turn0: float = swivel[k]
	for pass_ in 3:
		var w := gp[a + 2]; var u := w - sh; var d := clampf(u.length(), sqrt(la * la + lb * lb - 1.70 * la * lb), (la + lb) * 0.998); u = u.normalized(); w = sh + u * d
		var e := gp[a + 1] - sh; e -= u * e.dot(u)
		if e.length() < 0.003: e = che * Vector3(0, -0.4, -1); e -= u * e.dot(u)
		e = e.normalized(); var ca := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0); var sa := sqrt(maxf(0.0, 1.0 - ca * ca))
		# in every pass: a hand that gives way to the ball takes the elbow with it
		var want := 0.0
		if sa > 0.12 and _bad(inv, mir, u, e, ca, sa, la, sh, w) != 0.0:          # swing the elbow round the line from shoulder to hand, the shorter way, until the shoulder can do it
			var way: float = signf(turn0) if absf(turn0) > 0.05 else 1.0; var best := 9.0
			for i in range(1, 9):
				for q: float in [way, -way]:
					var b := absf(_bad(inv, mir, u, e.rotated(u, q * i * 0.2), ca, sa, la, sh, w))
					if b < best - 0.01: best = b; want = q * i * 0.2
				if best <= 0.0: break
		swivel[k] = move_toward(turn0, want, dt * 28.0)
		var e0 := e
		if absf(swivel[k]) > 0.001: e = e.rotated(u, swivel[k])
		if elbow_l[k] != Vector3.INF and la * sa > 0.03:          # it goes round from where it was seen last, no faster than a hand: with the hand near the shoulder the way to fold turns over at once (CR-047)
			var o := gp[0] + yaw * (elbow_l[k] as Vector3) - sh; o -= u * o.dot(u)
			if o.length() > 0.03: o = o.normalized(); var most := maxf(top, 9.0) * dt / (la * sa); e = o.rotated(u, clampf(o.signed_angle_to(e, u), -most, most))
		var el := sh + u * la * ca + e * la * sa; var ua := (el - sh).normalized(); var fa := (w - el).normalized()
		# the fold of the elbow; for a straight arm there is none, then it is carried along and gives way to the hand
		var z := fa - ua * fa.dot(ua); var bent := smoothstep(0.12, 0.45, z.length())
		if pass_ == 0:
			var old: Vector3 = arm_z[k]
			if old != Vector3.ZERO:
				old = Quaternion(che * (arm_u[k] as Vector3), ua) * (che * old); old = (old - ua * old.dot(ua)).normalized()
				var t: Vector3 = z.normalized() if bent > 0.0 else old; var turn := old.signed_angle_to(t, ua) * bent + clampf(twist[k] as float, -1.5, 1.5) * s * (1.0 - bent) * 0.12
				z = old.rotated(ua, turn if bent > 0.98 else clampf(turn, -RATE * dt * 2.0, RATE * dt * 2.0))
		elif bent < 0.98: z = che * (arm_z[k] as Vector3); z = z - ua * z.dot(ua)          # an elbow that is clearly bent folds where the arm folds now
		z = z.normalized(); arm_z[k] = inv * z; arm_u[k] = inv * ua
		var x := ua * s; var y := z.cross(x).normalized(); var up := _frame(x, y)
		var fo := (Quaternion(ua, fa) if ua.dot(fa) > -0.999 else Quaternion.IDENTITY) * up
		# hand against the forearm: turn, then bend
		var q := fo.inverse() * hq; var raw := 2.0 * atan2(q.x, q.w); var tw: float = twist[k]
		if pass_ == 0: tw += wrapf(raw - tw, -PI, PI); tw = clampf(tw, -turn_most, turn_most) if absf(tw) < 4.2 else clampf(wrapf(raw, -PI, PI), -turn_most, turn_most); tw = move_toward(twist[k], tw, dt * 30.0); twist[k] = tw
		var fi := Quaternion(Vector3.RIGHT, -tw) * q * Vector3(s, 0, 0); var fx: float = lerpf(FLEX, 0.45, easy[k]); var fl := clampf(asin(clampf(fi.y, -1.0, 1.0)), -fx, fx); var sx: float = lerpf(SIDE, 0.40, easy[k]); var si := clampf(atan2(fi.z, absf(fi.x)), -sx, sx)
		var to := Vector3(cos(fl) * cos(si) * s, sin(fl), cos(fl) * sin(si)); var hand := fo * Quaternion(Vector3.RIGHT, tw) * Quaternion(Vector3(s, 0, 0), to)
		gp[a + 1] = el; gp[a + 2] = w; g[a] = up; g[a + 1] = fo * Quaternion(Vector3.RIGHT, tw * 0.5); g[a + 2] = hand
		if not hold or pass_ == 2 or hand.angle_to(hq) < 0.02: break
		# the palm stays on the ball although the hand could not turn as far as it was asked to
		var ball := w + hq * Vector3(0.085 * hs * s, -(Court.R + 0.012), 0); gp[a + 2] = there.call(ball - hand * Vector3(0.085 * hs * s, -(Court.R + 0.012), 0))          # nor faster than a hand moves: it went round a ball he had just caught in one picture (CR-077)
		hq = hand; gp[a + 1] = sh + u * la * ca + e0 * la * sa          # the next pass turns it again

func _seen(an: Animator, k: int) -> void:
	var q := Quaternion(Vector3.UP, -an.face_now); hand_l[k] = q * (an.gp[8 if k == 0 else 12] - an.gp[0]); elbow_l[k] = q * (an.gp[7 if k == 0 else 11] - an.gp[0])

func _bad(inv: Quaternion, mir: Vector3, u: Vector3, e: Vector3, ca: float, sa: float, la: float, sh: Vector3, w: Vector3) -> float:
	var ua := u * ca + e * sa; var fa := (w - sh - ua * la).normalized(); var be := fa - ua * fa.dot(ua)
	var m := (inv * ua) * mir
	var into := maxf(_depth(sh + ua * la), _depth(sh + ua * la * 0.5 + (w - sh) * 0.5)) * 12.0
	if be.length() < 0.3: return (shoulder(m, Vector3.ZERO) if m.y > 0.15 and m.z < -0.35 or m.x < -0.66 else 0.0) + into
	var b := (inv * be.normalized()) * mir
	# mirrored: the angle changes its sign with the side, shoulder() counts from the left arm
	return absf(shoulder(m, b)) + into

## The nearest place outside the trunk.
func _clear(q: Vector3) -> Vector3:
	if _depth(q) <= 0.0: return q
	var a: Vector3 = trunk[0]; var d: Vector3 = trunk[1] - a; var c := a + d * clampf((q - a).dot(d) / d.length_squared(), 0.0, 1.0); var o: Quaternion = trunk[5 if q.y < trunk[6] else 2]; var v := o.inverse() * (q - c); var flat := clampf(v.x, -(trunk[4] as float), trunk[4] as float)
	var out := Vector3(v.x - flat, v.y, v.z); out = out.normalized() if out.length() > 0.02 else Vector3(0, 0, 1)
	return c + o * (Vector3(flat, 0, 0) + out * (trunk[3] as float))

## How deep a ball is in the chest, m; below zero: how much room there is, up to 4 cm.
func ball_in(q: Vector3) -> float:
	var r: float = trunk[3]; trunk[3] = r + Court.R + 0.025; var d := _depth(q) - 0.04; trunk[3] = r; return d

## Where the centre of a held ball can be: in front of the chest.
## The ball is placed before the body of this picture is known, so the chest is taken where it goes, not where it was: a man who folds over his feet after a landing met the ball with it (KI-91).
func beside(q: Vector3) -> Vector3:
	var own := trunk; trunk = own.duplicate(); trunk[0] += went[0]; trunk[1] += went[1]; trunk[3] += Court.R * 0.85; var o := _clear(q); trunk = own; return o

func _depth(q: Vector3) -> float:          # how deep a point is inside the trunk, m
	var a: Vector3 = trunk[0]; var d: Vector3 = trunk[1] - a; var c := a + d * clampf((q - a).dot(d) / d.length_squared(), 0.0, 1.0); var by := q - c; var r: float = trunk[3]; var wide: float = trunk[4]
	if by.length() > r + wide + 0.001: return 0.0          # further from the spine than the trunk is thick and half as wide: nearly always, and then it does not matter how he is turned
	var v: Vector3 = (trunk[5 if q.y < trunk[6] else 2] as Quaternion).inverse() * by
	v.x = maxf(absf(v.x) - wide, 0.0); return maxf(r - v.length() - 0.008, 0.0)

## Two legs that pass each other pass beside each other: the foot that is off the floor swings round the other one.
func _apart(an: Animator) -> void:
	var gp := an.gp; var side := an.g[0] * Vector3.RIGHT; side.y = 0.0; side = side.normalized(); var d := gp[15] - gp[18]; var lat := d.dot(side); var ahead := (d - side * lat); var need := (0.135 * an.model.height / 1.85 - lat) * smoothstep(0.26, 0.12, Vector2(ahead.x, ahead.z).length()) * smoothstep(0.45, 0.25, absf(d.y))
	if need <= 0.0: return
	var l := smoothstep(0.015, 0.06, gp[15].y - an.model.global_position.y - an.model.ankle); var r := smoothstep(0.015, 0.06, gp[18].y - an.model.global_position.y - an.model.ankle); var sum := maxf(l + r, 1.0)
	gp[15] += side * need * l / sum; gp[18] -= side * need * r / sum

func solve(an: Animator, dt: float, hold: Array) -> void:
	for i in 2: var c: Vector3 = an.gp[i * 3] - an.model.position; went[i] = (c - seen[i]).limit_length(0.05) if knee_on else Vector3.ZERO; seen[i] = c
	var hs := an.model.height / 1.85; trunk = [an.gp[0], an.gp[3], an.g[2], CLEAR * hs, 0.05 * hs, an.g[1], an.gp[2].y]; _apart(an)
	for k in 2: leg(an, k, dt)
	_shins(an, hs)
	for k in 2: arm(an, k, dt, hold[k]); _seen(an, k)
	knee_on = true

## The limits on speed can bring two shins together again that were kept apart before: the leg that is off the floor swings out from the hip by what is lacking (CR-047).
func _shins(an: Animator, hs: float) -> void:
	var gp := an.gp; var g := an.g; var gap := 9.0; var at := Vector3.ZERO
	for i in 5:
		var t := i * 0.25; var q := gp[14].lerp(gp[15], t); var d := Animator._near(q, gp[17], gp[18]); if d < gap: gap = d; at = q
		q = gp[17].lerp(gp[18], t); d = Animator._near(q, gp[14], gp[15]); if d < gap: gap = d; at = q
	var k: int = 0 if gp[15].y > gp[18].y else 1; var l := 13 if k == 0 else 16; var lack := 0.082 * hs - gap; var up := smoothstep(0.01, 0.05, gp[l + 2].y - an.model.ankle)
	if lack <= 0.0 or up <= 0.0: return
	var q := Quaternion(g[0] * Vector3(0, 0, 1), minf(lack * 1.15 / maxf(at.distance_to(gp[l]), 0.25), 0.16) * up * (1.0 if k == 0 else -1.0))
	for i in [1, 2]: gp[l + i] = gp[l] + q * (gp[l + i] - gp[l])
	for i in 3: g[l + i] = q * g[l + i]
