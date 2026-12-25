class_name FbTape
extends RefCounted
## The last seconds of the match as they were drawn: joints, places, ball. A replay puts these pictures back, so the foot is at the ball exactly as it was. Nothing of the simulation is touched or run again.
const KEEP := 1.9                            # s
var shots: Array = []                        # [time, ball, spin, ball speed, [[place, yaw, joints as turned, joints as placed, toes and hair] of every man]]
var hits: Array = []                         # [time, event]: what happened to the ball meanwhile
func clear() -> void: shots.clear(); hits.clear()
## t: time of the match in s. A picture that stands still is taken once.
func take(t: float, ball: Vector3, sim: FbSim, chars: Array[CharModel], anims: Array[FbAnimator]) -> void:
	if shots.size() and t <= float(shots[-1][0]) + 1e-4: return
	var men := []
	for i in chars.size():
		if anims[i].gp.is_empty(): return
		var sk := chars[i].skel; men.append([chars[i].position, chars[i].rotation.y, anims[i].g.duplicate(), anims[i].gp.duplicate(), [sk.get_bone_pose_rotation(19), sk.get_bone_pose_rotation(20), sk.get_bone_pose_rotation(21), sk.get_bone_pose_rotation(22)]])
	shots.append([t, ball, sim.ball.spin, sim.ball.vel, men])
	while shots.size() and float(shots[0][0]) < t - KEEP: shots.pop_front()
	while hits.size() and float(hits[0][0]) < t - KEEP: hits.pop_front()
func from() -> float: return shots[0][0] if shots.size() else INF
## The two pictures round a time and how far it is from the first to the second.
func _at(t: float) -> Array:
	var i := 0; var j := maxi(shots.size() - 2, 0)
	while i < j:
		var m := (i + j) / 2
		if float(shots[m + 1][0]) < t: i = m + 1
		else: j = m
	var a: Array = shots[i]; var b: Array = shots[mini(i + 1, shots.size() - 1)]; return [a, b, clampf((t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 1e-5), 0.0, 1.0)]
func ball(t: float) -> Vector3: var q := _at(t); return (q[0][1] as Vector3).lerp(q[1][1], q[2])
func places(t: float) -> PackedVector3Array:
	var q := _at(t); var out := PackedVector3Array(); for i in (q[0][4] as Array).size(): out.append((q[0][4][i][0] as Vector3).lerp(q[1][4][i][0], q[2]))
	return out
## The bodies of all but one man at that time: head, neck, chest and hips, then both legs from the hip to the foot.
func bodies(t: float, but: int) -> Array[PackedVector3Array]:
	var q := _at(t); var men: Array = q[1 if q[2] > 0.5 else 0][4]; var out: Array[PackedVector3Array] = []
	for i in men.size():
		if i == but: continue
		var j: Array[Vector3] = men[i][3]; out.append(PackedVector3Array([j[4], j[3], j[1], j[0], j[14], j[17], j[15], j[18], (j[13] + j[14]) * 0.5, (j[16] + j[17]) * 0.5, (j[14] + j[15]) * 0.5, (j[17] + j[18]) * 0.5]))
	return out
func hips(t: float) -> Array[Vector3]:
	var q := _at(t); var out: Array[Vector3] = []; for i in (q[0][4] as Array).size(): out.append((q[0][4][i][3][0] as Vector3).lerp(q[1][4][i][3][0], q[2]))
	return out
## Puts everybody where he was. The next picture of the match writes every joint again.
func put(t: float, chars: Array[CharModel]) -> void:
	var q := _at(t); var w: float = q[2]
	for i in chars.size():
		var a: Array = q[0][4][i]; var b: Array = q[1][4][i]; var c := chars[i]; var sk := c.skel; if (a[0] as Vector3).distance_to(b[0]) > 1.0: b = a
		c.position = (a[0] as Vector3).lerp(b[0], w); c.rotation.y = lerp_angle(a[1], b[1], w); var n: int = a[2].size(); var g: Array[Quaternion] = []
		for k in n: g.append((a[2][k] as Quaternion).slerp(b[2][k], w))
		sk.set_bone_pose_position(0, c.global_transform.affine_inverse() * (a[3][0] as Vector3).lerp(b[3][0], w)); sk.set_bone_pose_rotation(0, c.global_transform.basis.get_rotation_quaternion().inverse() * g[0])
		for k in range(1, n): sk.set_bone_pose_rotation(k, g[Animator.PAR[k]].inverse() * g[k])
		for k in 4: sk.set_bone_pose_rotation(19 + k, (a[4][k] as Quaternion).slerp(b[4][k], w))
