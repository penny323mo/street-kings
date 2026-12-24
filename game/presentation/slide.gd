class_name Slide
extends RefCounted
## Going sideways, slanting or backwards without turning (CR-040). The clips for this were recorded at one speed: played faster they made 7 to 8 steps a second, the feet slid along the floor, came together and crossed.
## Here each foot is down for its share of a stride and stays where it is. Going sideways the leading foot reaches out and the other one follows it, and it never comes past it: the more ground a stride covers across him, the wider he goes.
const SIDE := [[0.6, 2.8], [1.0, 3.3], [1.5, 3.9], [2.0, 4.5], [3.0, 5.6], [4.0, 6.5], [5.0, 7.2]]          # steps a second of a man of 1.80 m, sideways
const BACKW := [[0.6, 2.2], [1.5, 2.9], [2.0, 3.3], [3.0, 3.9], [4.0, 4.4], [5.0, 4.8]]          # backwards: shorter and quicker steps than a runner's
const DUTY := [[0.6, 0.64], [1.5, 0.52], [2.0, 0.46], [3.0, 0.39], [4.0, 0.35], [5.0, 0.32]]          # share of the stride one foot is on the floor
var on := false
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]          # ankles
var rot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var down := [false, false]
var phase := 0.0
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]        # where the swinging foot left the floor
var lift: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var left := [0.0, 0.0]                       # the share of the stride that had passed when it left
var gone := [false, false]                   # it left before its time, because he could not reach it any more
var ball := [Vector3.ZERO, Vector3.ZERO]
var yaw := [0.0, 0.0]
var seen := [Vector3.INF, Vector3.INF]       # the ankles from his middle in the last frame: a foot in the air travels no faster than a runner's

static func rate(sp: float, across: float, height: float) -> float: return lerpf(Gait.of(BACKW, sp), Gait.of(SIDE, sp), across * across) * sqrt(1.80 / height)
## Half the distance between the places of the feet, across him: wide enough that the foot that follows comes down behind the other one.
static func wide(sp: float, across: float, height: float, low: float) -> float: return clampf(sp * 2.0 / rate(sp, across, height) * across * 0.25 + 0.07, 0.115 + 0.035 * low, 0.36) * height / 1.85
static func reach(sp: float, across: float, height: float, low: float) -> float: return wide(sp, across, height, low) + across * sp * Gait.of(DUTY, sp) / rate(sp, across, height)          # furthest a foot stands beside his middle

## Starts from the feet as they stand: the one that is further behind its place comes along first.
func begin(l: Vector3, r: Vector3, dir: Vector3, rt: Vector3, sp: float, pos: Vector3, face: float, height: float, ah: float, low: float) -> void:
	on = true; at = [l, r]; var w := wide(sp, absf(dir.dot(rt)), height, low); var bl := (l - pos + rt * w).dot(dir); var br := (r - pos - rt * w).dot(dir); var back := 0 if bl < br else 1
	for k in 2:
		if at[k].y > pos.y + ah + 0.03 and at[1 - k].y <= pos.y + ah + 0.03: back = k          # a foot in the air goes on
	var d := Gait.of(DUTY, sp); phase = fposmod(d * 0.35 + 0.5 * (1 - back), 1.0)
	for k in 2: down[k] = k != back; gone[k] = false; yaw[k] = face; rot[k] = Quaternion(Vector3.UP, face); lift[k] = rot[k]; from[k] = at[k]; left[k] = minf(fposmod(phase - 0.5 * k, 1.0), 0.9); ball[k] = Vector3(at[k].x, pos.y, at[k].z) + Vector3(sin(face), 0, cos(face)) * Gait.BALL; seen[k] = at[k] - pos

## push: how far the feet have to work away from under him to speed him up or to brake. joint, leg: where the thighs hang, how long a straight leg is. low: 1 in a guard.
func follow(pos: Vector3, v: Vector3, face: float, rt: Vector3, height: float, ah: float, push: Vector3, joint: Array, leg: float, pelvis: Quaternion, low: float, dt: float) -> void:
	var sp := v.length(); var dir := v / maxf(sp, 0.01); var fw := Vector3(sin(face), 0, cos(face)); var across := absf(dir.dot(rt)); var ahead := dir.dot(fw); var steps := rate(sp, across, height); phase = fposmod(phase + steps * 0.5 * dt, 1.0)
	var d := Gait.of(DUTY, sp); var t := 2.0 / steps; var w := wide(sp, across, height, low)
	for k in 2:
		var sg := 1.0 if k == 1 else -1.0; var part := fposmod(phase - 0.5 * k, 1.0); var u := part / d; var turned := Quaternion(Vector3.UP, face - sg * 0.20 * low)
		var touch := turned * Quaternion(Vector3.RIGHT, -0.12 * maxf(ahead, 0.0) + 0.30 * maxf(-ahead, 0.0) + 0.07 * across)          # backwards he comes down on the ball of the foot
		var land := pos + dir * sp * d * t * 0.5 + rt * sg * w - push; land.y = pos.y
		var hj: Vector3 = joint[k]; var high := hj.y - pos.y - ah; var most := sqrt(maxf(leg * leg - high * high, 0.04)) * 0.97; var under := Vector3(hj.x, pos.y, hj.z); land = under + (land - under).limit_length(most)
		if u >= 1.0: gone[k] = false
		elif not gone[k]:
			if not down[k] and u < 0.5:
				down[k] = true; yaw[k] = face - sg * 0.20 * low; var b := at[k] + rot[k] * Vector3(0, -ah, Gait.BALL); b.y = pos.y; ball[k] = b
			if down[k]:
				var heel := lerpf(0.07 * across + 0.30 * maxf(-ahead, 0.0), 0.04, smoothstep(0.0, 0.3, u)) + (0.20 + 0.45 * maxf(ahead, 0.0)) * smoothstep(0.55, 1.0, u)
				var q := Quaternion(Vector3.UP, yaw[k]) * Quaternion(Vector3.RIGHT, heel); var a := Gait._stand(ball[k], q, pos.y, ah); var more := 0.0
				while more < 0.75 and Gait._over(a - joint[k], leg, pelvis): more += 0.15; a = Gait._stand(ball[k], q * Quaternion(Vector3.RIGHT, more), pos.y, ah)          # out of reach: up on the toes, and then he takes it off
				if more > 0.0: q = q * Quaternion(Vector3.RIGHT, more)
				if not Gait._over(a - joint[k], leg, pelvis): rot[k] = q; at[k] = a; seen[k] = at[k] - pos; continue
				gone[k] = true
		if down[k]: down[k] = false; from[k] = at[k]; lift[k] = rot[k]; left[k] = part
		var s := clampf((part - left[k]) / maxf(1.0 - left[k], 0.05), 0.0, 1.0) if part >= left[k] else 1.0          # through the air: from where it left the floor to where he will need it
		var there := land + v * (1.0 - part) * t; there = Gait._stand(there + turned * Vector3(0, 0, Gait.BALL), touch, pos.y, ah)
		var way := smoothstep(0.0, 0.94, s); at[k] = (from[k] as Vector3).lerp(there, way); var up := lerpf(0.060, 0.10, 1.0 - across) * clampf(sp / 2.5, 0.6, 1.3) * height / 1.85
		at[k].y = maxf(lerpf((from[k] as Vector3).y, there.y, way), pos.y + ah) + up * sin(PI * minf(s / 0.97, 1.0))
		var past := at[k] - at[1 - k]; var room := (0.18 + 0.05 * low) * height / 1.85 * smoothstep(0.45, 0.20, absf(past.dot(fw))) - past.dot(rt) * sg          # when he turns over the foot he stands on, the other one goes round it, not through it
		if room > 0.0 and s < 1.0: at[k] += rt * sg * room * smoothstep(0.0, 0.25, s)
		if seen[k] != Vector3.INF: at[k] = pos + (seen[k] as Vector3) + (at[k] - pos - (seen[k] as Vector3)).limit_length((Gait.SWING + 1.6 * sp) * dt); at[k].y = maxf(at[k].y, pos.y + ah)
		seen[k] = at[k] - pos
		rot[k] = lift[k].slerp(touch, smoothstep(0.0, 0.7, s))
