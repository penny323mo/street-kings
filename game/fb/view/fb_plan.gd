class_name FbPlan
extends RefCounted
## One football action as a plan for both feet and the body (FB-ANIM-01): which foot stands where and when, where the other one is drawn back to, when it meets the ball and how fast, and where it goes from there.
## Feet are drawn by smooth curves through these places, so nothing jumps; a foot that stands keeps its place in the world. Time is the clock of the match in seconds.
class Place:
	var t := 0.0
	var p := Vector3.ZERO                    # ankle, in the world or from the body (then in world directions)
	var world := false
	var v := Vector3.ZERO                    # speed there, of the same kind
	var q := Quaternion.IDENTITY
	var rest := false                        # it stands here until the next key
	var ball := false                        # it meets the ball here
	var leave := false                       # it has stood and is lifted here, from where it is then
	var land := false                        # it comes down here, wherever he is then, and stands from that moment on
static func key(t_: float, p_: Vector3, q_: Quaternion, world_ := false, v_ := Vector3.ZERO, rest_ := false) -> Place: var k := Place.new(); k.t = t_; k.p = p_; k.q = q_; k.world = world_; k.v = v_; k.rest = rest_; return k
var on := false
var feet: Array = [[], []]                   # keys of the left and the right foot
var i := [0, 0]                              # the key each foot has passed last
var from := [Vector3.ZERO, Vector3.ZERO]     # that key seen from the body, taken when he passed it
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var rot: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var body: Array = []                         # [s from the contact, 15 numbers of FbMoves]
var T := 0.0                                 # contact
var start := 0.0
var end := 0.0
var fade := [0.10, 0.20]                     # s in which the body takes the pose and gives it back
var side := 1.0                              # 1: written as it is, for the right foot; -1 mirrored
var kick := 1                                # the foot that plays the ball, 0 left, 1 right
var strike := false                            # strike: no limit on the speed of that leg
var floor_ := false                          # he may go down to the floor
var meets := ""                              # the part of the body that touches the ball when it is not a foot on the floor: head, chest, thigh; foot: over his head
var ax := Vector3.RIGHT                      # to the kicking side and forward, over the floor: the hips are given along these
var fw := Vector3.BACK

func clear() -> void: on = false; feet = [[], []]; body = []
func begin(now: float, t_: float, end_: float, k: int, side_: float) -> void:
	on = true; start = now; T = t_; end = end_; kick = k; side = side_; feet = [[], []]; i = [0, 0]; from = [Vector3.INF, Vector3.INF]; strike = false; fade = [0.10, 0.20]; body = []; floor_ = false; meets = ""
func add(k: int, key: Place) -> void: feet[k].append(key)

static func _root(pos: Vector3, vel: Vector3, dt: float) -> Vector3: return Vector3(pos.x + vel.x * dt, pos.y, pos.z + vel.z * dt)
func _seen(k: Place, now: float, pos: Vector3, vel: Vector3) -> Vector3: return k.p - _root(pos, vel, k.t - now) if k.world else k.p
## Both ankles at the time now.
func follow(now: float, pos: Vector3, vel: Vector3) -> void:
	var v := Vector3(vel.x, 0, vel.z)
	for k in 2:
		var l: Array = feet[k]
		if l.is_empty(): continue
		if now < start + 1e-5 or i[k] == 0 and from[k] == Vector3.INF: from[k] = _seen(l[0], now, pos, v)
		while i[k] < l.size() - 1 and now >= l[i[k] + 1].t: i[k] += 1; _pin(l[i[k]], pos, at[k]); from[k] = _seen(l[i[k]], now, pos, v)
		var a: Place = l[i[k]]
		if i[k] == l.size() - 1 or a.rest: at[k] = a.p if a.world else pos + a.p; rot[k] = a.q; continue
		var b: Place = l[i[k] + 1]; var d := maxf(b.t - a.t, 0.001); var u := clampf((now - a.t) / d, 0.0, 1.0); var u2 := u * u; var u3 := u2 * u
		var p1 := _seen(b, now, pos, v); var m0: Vector3 = (a.v - v if a.world else a.v) * d; var m1: Vector3 = (b.v - v if b.world or b.land else b.v) * d
		at[k] = pos + (from[k] as Vector3) * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * (u3 - 2.0 * u2 + u) + p1 * (3.0 * u2 - 2.0 * u3) + m1 * (u3 - u2); rot[k] = a.q.slerp(b.q, u)
## A foot that is still on its way comes down where his step can reach, wherever the ball has gone meanwhile: not further than `most` from the middle of his body at that moment.
## A standing foot stays on its own side of the ball (`side`: from the ball to the leg that kicks), even if that takes a longer step.
func in_step(now: float, pos: Vector3, vel: Vector3, leg: float, c := Vector3.INF, side := Vector3.ZERO) -> void:
	for k in 2:
		for q: Place in feet[k]:
			if not q.rest or not q.world or q.t <= now + 0.01 or q.ball: continue
			var r := _root(pos, vel, q.t - now); var d := Vector3(q.p.x - r.x, 0, q.p.z - r.z).limit_length(leg * 0.62)
			if k != kick and q.t <= T and c != Vector3.INF: var over := Vector3(r.x + d.x - c.x, 0, r.z + d.z - c.z).dot(side) + 0.15; if over > 0.0: d = (d - side * over).limit_length(leg * 0.86)
			q.p.x = r.x + d.x; q.p.z = r.z + d.z
## The ball will be somewhere else than he thought: the contact goes there, and the foot beside it as far as it is not down yet.
func move(by: Vector3, now: float, beside: bool) -> void:
	for k in 2: for q: Place in feet[k]: if q.t > now + 0.01 and q.world and (q.ball or beside and q.rest): q.p += by if q.ball else Vector3(by.x, 0, by.z)
func turn_after(a: float) -> void: for q: Place in feet[kick]: if q.t > T and not q.world: q.p = q.p.rotated(Vector3.UP, a); q.v = q.v.rotated(Vector3.UP, a); q.q = Quaternion(Vector3.UP, a) * q.q
func reach_to(by: Vector3, now: float) -> void: for q: Place in feet[kick]: if q.ball and q.t > now + 0.01: q.p += by          # only the foot that plays it
static func _pin(q: Place, pos: Vector3, here: Vector3) -> void:
	if q.land and not q.world: q.p += pos; q.world = true; q.rest = true; q.v = Vector3.ZERO
	if q.leave: q.p = here; q.world = true; q.v = Vector3(0, 0.9, 0)
func stands(k: int) -> bool: var l: Array = feet[k]; return not l.is_empty() and (l[i[k]] as Place).rest

## The body at the time now: 15 numbers, smooth through its keys.
func pose_at(now: float) -> Array: return sample(body, now - T)
static func sample(rows: Array, x: float) -> Array:
	var n := rows.size(); var out := []
	if n == 0: return out
	var j := 0
	while j < n - 2 and x > rows[j + 1][0]: j += 1
	var a: Array = rows[j]; var b: Array = rows[mini(j + 1, n - 1)]; var z: Array = rows[maxi(j - 1, 0)]; var c: Array = rows[mini(j + 2, n - 1)]; var d := maxf(b[0] - a[0], 0.001); var u := clampf((x - a[0]) / d, 0.0, 1.0); var u2 := u * u; var u3 := u2 * u
	for m in range(1, a.size()):
		var s0: float = (b[m] - z[m]) / maxf(b[0] - z[0], 0.001) * d if j > 0 else 0.0; var s1: float = (c[m] - a[m]) / maxf(c[0] - a[0], 0.001) * d if j + 2 < n else 0.0
		out.append(a[m] * (2.0 * u3 - 3.0 * u2 + 1.0) + s0 * (u3 - 2.0 * u2 + u) + b[m] * (3.0 * u2 - 2.0 * u3) + s1 * (u3 - u2))
	return out
func weight(now: float) -> float: return smoothstep(0.0, maxf(fade[0], 0.01), now - start) * (1.0 - smoothstep(end - fade[1], end, now)) if on else 0.0
