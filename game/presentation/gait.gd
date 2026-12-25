class_name Gait
extends RefCounted
## Running forward (CR-037 B2). The clips were recorded at 1.2, 4 and 6 m/s; played slower they made men float: 1.9 steps a second at 3 m/s, both feet off the floor two thirds of the time.
## Here the number of steps and the share of a stride a foot is down follow what runners do at that speed. A foot that is down stays on its ball, the heel comes up first; the leg that swings follows the clip.
const RATE := [[1.2, 1.9], [1.8, 2.3], [2.4, 2.5], [3.0, 2.68], [4.0, 2.90], [5.0, 3.15], [6.0, 3.50], [7.5, 4.10]]          # steps a second of a man of 1.80 m
const DUTY := [[1.2, 0.62], [1.8, 0.53], [2.4, 0.47], [3.0, 0.43], [4.0, 0.355], [5.0, 0.305], [6.0, 0.27], [7.5, 0.24]]          # share of the stride one foot is on the floor
const MID := [[1.2, 0.25], [2.0, 0.22], [4.0, 0.18], [6.0, 0.15]]          # where in the clips the left foot passes under the hips on its way back; the right one half a stride later
const BALL := 0.125                          # m from the ankle forward to the ball of the foot
const HEEL := -0.055
const TUCK := 0.50                           # how near the ankle comes to the hip in the swing, share of the leg: a knee bent 120 degrees
const SWING := 6.0                           # m/s: how fast a foot can pass the body of a man who stands; 1.6 times his own speed on top when he runs (CR-047)
const BACK := 0.50                           # rad a thigh goes behind the pelvis
const KICK := 0.84                           # the hips ride lower than in the clips, so the swinging foot does too
var on := false
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # ankles
var rot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var down := [false, false]
var ball := [Vector3.ZERO, Vector3.ZERO]     # where the ball of a standing foot is, in the world
var yaw := [0.0, 0.0]
var off := [Vector3.ZERO, Vector3.ZERO]      # from the clip to the real ankle when the foot left the floor
var lift: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var seen := [Vector3.INF, Vector3.INF]       # the ankle from the body, one frame ago
var gone := [false, false]                   # this foot left the floor before its time, because he could not reach it any more
var from := [0.0, 0.0]                       # the share of the stride that had passed when the foot left the floor
var clip_on := [Vector3.INF, Vector3.INF]    # where the clip has the ankle, seen from the body and turned with it (CR-047), at the moment the foot comes down; learnt from the stride before

static func of(t: Array, v: float) -> float:
	if v <= t[0][0]: return t[0][1]
	for i in range(1, t.size()): if v <= t[i][0]: return lerpf(t[i - 1][1], t[i][1], (v - t[i - 1][0]) / (t[i][0] - t[i - 1][0]))
	return t[-1][1]
static func rate(v: float, height: float) -> float: return of(RATE, v) * sqrt(1.80 / height)
## Who speeds up takes short quick steps from the first one on: a sprinter leaves the blocks at close to four a second (CR-048).
const START := 3.9
const DRIVE := 1.0                            # and in a start the knee drives forward: the foot in the air is not left behind with the one that pushes, share of the push
var quick := 0.0                             # 0 at an even pace, 1 in a hard start
func pace(v: float, height: float) -> float: return lerpf(rate(v, height), maxf(rate(v, height), START * sqrt(1.80 / height)), quick)

## Starts from the feet as they stand and gives the phase of the clips that fits: he pushes off with the foot in front while the one behind comes through.
func begin(l: Vector3, r: Vector3, dir: Vector3, sp: float, floor_y: float, face: float, ah: float) -> float:
	on = true; at = [l, r]; clip_on = [Vector3.INF, Vector3.INF]; seen = [Vector3.INF, Vector3.INF]; var back := 0 if (l - r).dot(dir) < 0.0 else 1
	for k in 2:
		down[k] = at[k].y < floor_y + ah + 0.03; yaw[k] = face; off[k] = Vector3.INF; gone[k] = false; rot[k] = Quaternion(Vector3.UP, face); lift[k] = rot[k]; ball[k] = Vector3(at[k].x, floor_y, at[k].z) + Vector3(sin(face), 0, cos(face)) * BALL
	return fposmod(of(MID, sp) + (0.5 if back == 0 else 0.0) - of(DUTY, sp) * 0.10, 1.0)

static func _stand(b: Vector3, q: Quaternion, floor_y: float, ah: float) -> Vector3:          # the ankle over a foot whose ball is at b
	var o := q * Vector3(0, -ah, BALL); var h := q * Vector3(0, -ah, HEEL); return Vector3(b.x - o.x, floor_y - minf(o.y, h.y), b.z - o.z)

## push: how far behind him the feet have to work to speed him up (in front, to brake).
## joint, leg: where the thighs hang, how long a straight leg is.
## sole, clip: ankles and foot rotations of the clip. pos: the body on the floor. v: its velocity.
func follow(sole: Array, clip: Array[Quaternion], phase: float, pos: Vector3, v: Vector3, face: float, height: float, ah: float, wide: float, push: Vector3, joint: Array, leg: float, pelvis: Quaternion, dt: float) -> void:
	var sp := v.length(); var dir := v / maxf(sp, 0.01); var rt := Vector3(-cos(face), 0, sin(face)); var d := of(DUTY, sp); var t := 2.0 / pace(sp, height); var mid := of(MID, sp); var fl := Quaternion(Vector3.UP, face); var brake := -push.dot(dir)
	for k in 2:
		var u := fposmod(phase - mid - 0.5 * k + d * 0.5, 1.0) / d; var sg := 1.0 if k == 1 else -1.0          # 0..1 while the foot is down
		var toe_up := lerpf(-0.22, -0.04, smoothstep(1.5, 4.0, sp)); var touch := fl * Quaternion(Vector3.RIGHT, toe_up)          # a walker comes down on his heel, a runner nearly flat
		var land := pos + dir * (sp * d * t * 0.5 + 0.06) + rt * sg * wide - push; land.y = pos.y
		if brake > 0.08 and down[1 - k] and (at[1 - k] - pos).dot(dir) > 0.22: land -= dir * maxf((land - pos).dot(dir) + 0.06, 0.0)          # he stops with one foot in front and the other one under him, not with both in front as if he sat down
		var hj: Vector3 = joint[k]; var high := hj.y - pos.y - ah; var most := sqrt(maxf(leg * leg - high * high, 0.04)) * 0.96; var toe := Vector3(sin(face), 0, cos(face)) * BALL; var under := Vector3(hj.x, pos.y, hj.z) + toe
		land = under + (land - under).limit_length(most)          # no further than the leg is long
		if u >= 1.0: gone[k] = false
		elif not gone[k]:
			if not down[k]:
				if u > 0.5 and clip_on[k] == Vector3.INF: u = 1.0          # he starts in the middle of a step: this foot waits for the next one
				else: down[k] = true; var b := at[k] + touch * Vector3(0, 0, BALL); b.y = pos.y; b += (land - b).limit_length(0.05); ball[k] = under + (b - under).limit_length(most); yaw[k] = face; clip_on[k] = fl.inverse() * (sole[k] - pos); clip_on[k].y = ah + (clip_on[k].y - ah) * KICK
			if down[k]:
				var q := Quaternion(Vector3.UP, yaw[k]) * Quaternion(Vector3.RIGHT, toe_up * (1.0 - smoothstep(0.0, 0.25, u)) + 0.85 * smoothstep(0.42, 1.05, u))
				var a := _stand(ball[k], q, pos.y, ah); var more := 0.0
				while more < 0.9 and _over(a - joint[k], leg, pelvis): more += 0.15; a = _stand(ball[k], q * Quaternion(Vector3.RIGHT, more), pos.y, ah)          # further away than his leg is long: up on the toes, and if that is not enough he takes the foot off
				if more > 0.0: q = q * Quaternion(Vector3.RIGHT, minf(more, 0.9 - minf(q.get_angle(), 0.5)))
				var late := brake > 0.1 and (a - pos).dot(dir) < 0.08 - brake * 0.5          # who brakes does not let his feet run out behind him
				if not late and not _over(a - joint[k], leg, pelvis): rot[k] = q; at[k] = _stand(ball[k], q, pos.y, ah); seen[k] = at[k] - pos; continue
				gone[k] = true
		if down[k] or off[k] == Vector3.INF: down[k] = false; var r0: Vector3 = sole[k]; r0.y = pos.y + ah + (r0.y - pos.y - ah) * KICK; off[k] = at[k] - r0; lift[k] = rot[k]; from[k] = minf(u * d, d + 0.85 * (1.0 - d))
		var w := clampf((u * d - from[k]) / (1.0 - from[k]), 0.0, 1.0); var to := _stand(land, touch, pos.y, ah)
		var raw: Vector3 = sole[k]; raw.y = pos.y + ah + (raw.y - pos.y - ah) * KICK; var aside := Vector3(-push.x, 0, -push.z); at[k] = raw + aside + ((off[k] as Vector3) - aside) * (1.0 - smoothstep(0.0, 0.65, w)); var th := smoothstep(0.0, 0.92, w); at[k] = Vector3(lerpf(at[k].x, to.x, th), lerpf(at[k].y, to.y, smoothstep(0.0, 1.0, w)), lerpf(at[k].z, to.z, th));          # the leg swings like the clip and then goes to where it will stand, wherever the clip would have put it; all the way as far to the side as the push asks for (CR-047)
		at[k] += dir * maxf(push.dot(dir), 0.0) * DRIVE * pow(sin(PI * w), 2.0); at[k].y = maxf(at[k].y, pos.y + ah + 0.05 * pow(sin(PI * w), 0.6)); at[k] += rt * sg * 0.045 * height / 1.85 * sin(PI * w)
		var up := (joint[k] as Vector3) - at[k]; var near := leg * TUCK; var out := Vector2(up.x, up.z).length_squared()
		if up.length_squared() < near * near and up.y > 0.0: at[k].y = maxf(pos.y + ah, joint[k].y - sqrt(maxf(near * near - out, 0.0)))          # it passes under the hip with the knee bent, not with the heel in the back of the thigh
		var past: Vector3 = at[k] - at[1 - k]; var room := 0.17 * height / 1.85 * smoothstep(0.40, 0.12, absf(past.dot(dir))) - past.dot(rt) * sg          # it swings round the other leg, not through it, also when he turns over the foot he stands on
		if room > 0.0 and w < 1.0: at[k] += rt * sg * room * sin(PI * clampf(w, 0.0, 1.0))
		for n in 16:          # when he brakes his trunk goes back and the foot behind has to follow the hip
			if thigh(at[k] - joint[k], leg, pelvis) <= BACK: break
			at[k] += pelvis * Vector3(0, 0, 0.03) + Vector3(0, 0.006, 0)
		if seen[k] != Vector3.INF: at[k] = pos + (seen[k] as Vector3) + (at[k] - pos - (seen[k] as Vector3)).limit_length((SWING + 1.6 * sp) * dt); at[k].y = maxf(at[k].y, pos.y + ah)
		seen[k] = at[k] - pos
		rot[k] = lift[k].slerp(clip[k], smoothstep(0.0, 0.30, w)).slerp(touch, smoothstep(0.65, 1.0, w))
		var hip: Vector3 = joint[k] - at[k]; var su := hip.normalized().rotated(rt, -acos(clampf(hip.length() / leg, 0.0, 1.0))); var sf := su.cross(rt).normalized(); var toe_ := rot[k] * Vector3.BACK; var point := atan2(toe_.dot(su), toe_.dot(sf))          # su: up the shin, the knee in front; an ankle stretches 58 degrees and no more (CR-048). sf: square to the shin, found from his side: from the way he faces it turned right over when the shin lay level behind him (CR-070)
		if point > 1.7: point -= TAU          # toes back and up is a foot stretched past straight, not one bent up
		var may := clampf(point, -0.98, 1.05); if may != point: rot[k] = Quaternion(sf.cross(su).normalized(), may - point) * rot[k]
		var o := rot[k] * Vector3(0, -ah, BALL); var h := rot[k] * Vector3(0, -ah, HEEL); at[k].y = maxf(at[k].y, pos.y - minf(o.y, h.y) + 0.004 + 0.065 * pow(maxf(sin(PI * w), 0.0), 0.5))          # the sole stays clear of the floor until it is put down

static func thigh(d: Vector3, leg: float, pelvis: Quaternion) -> float:          # how far behind the pelvis the thigh is when the ankle is at d, seen from the hip joint
	var e := pelvis.inverse() * d; return atan2(-e.z, -e.y) - acos(clampf(d.length() / leg, 0.0, 1.0))
static func _over(d: Vector3, leg: float, pelvis: Quaternion) -> bool: return d.length() > leg or thigh(d, leg, pelvis) > BACK

## Height of the hips against their mean: lowest over the standing foot, highest between two steps.
static func bob(phase: float, sp: float) -> float: return -lerpf(0.014, 0.030, smoothstep(1.5, 3.5, sp)) * cos(TAU * 2.0 * (phase - of(MID, sp)))
