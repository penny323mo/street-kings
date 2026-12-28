class_name Stepper
extends RefCounted
## Standing and slow walking (CR-037). A running clip played slowly leaves a foot hanging in the air, and a man who stands still kept half a stride. Here each foot has its own place on the floor:
## it stays there until his mass has moved away from between the feet, then it takes one short step to where it is needed, and only one foot steps at a time.
const NEAR := 0.115                          # m a foot may be off its place before it steps
const STRIDE := 0.22                         # s ahead of and behind his mass a foot stands while he walks: longer steps, not more of them, when he goes faster
const TURN := 0.60                           # rad the same for the way it points
var on := false
var w := 0.0                                 # how far it has taken over from the clips
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var yaw: Array[float] = [0.0, 0.0]
var swing: Array[Dictionary] = [{}, {}]
var shape: Array[Vector2] = [Vector2(-0.17, 0), Vector2(0.17, 0)]          # where the pose has its feet, seen from the middle between them: right, forward
var wide := 0.13                            # half the least distance between the feet, m: more in a low guard
var split := Vector2.ZERO                    # he brakes: the foot that is in front goes further out, the other one stays back
var calm := 0.0                              # he has come to rest: small shifts of weight no longer move a foot
var aloft: Array[float] = [0.0, 0.0]          # s each foot has been off the floor, whatever moved it
var mid := Vector2.INF                       # the point under his mass, seen from the body
var halt := INF                              # m he still travels before he stands: a step does not go further ahead than that (CR-048)

## He holds the ball and may not walk with it (CR-221): from his first step on the other foot stays where it is, and only turns on its ball. LIFT: so far out of place that a leg could not follow, it goes all the same.
var hold := false:
	set(x): if x != hold: hold = x; planted = -1
var planted := -1
const LIFT := 2.6
func _pinned(k: int, e: float) -> bool:
	if not hold: return false
	if planted < 0 and not swing[1 - k].is_empty(): planted = k
	return planted == k and e < LIFT

func begin(l: Vector3, r: Vector3, yl: float, yr: float) -> void: on = true; at = [l, r]; yaw = [yl, yr]; swing = [{}, {}]; mid = Vector2.INF

## sole, toes: feet and foot directions of the clip. c: the point on the floor his weight falls on. Leaves the ankles in `at`.
func follow(sole: Array, toes: Array[float], c: Vector2, pos: Vector2, fw: Vector2, rt: Vector2, v: Vector2, floor_y: float, dt: float) -> void:
	var m := Vector2(sole[0].x + sole[1].x, sole[0].z + sole[1].z) * 0.5; var fresh := mid == Vector2.INF; var rel := c - pos; mid = rel if fresh else mid.lerp(rel, 1.0 - exp(-dt * 12.0))
	for k in 2:
		var d := Vector2(sole[k].x, sole[k].z) - m; var sg := 1.0 if k == 1 else -1.0; var s := Vector2(clampf(d.dot(rt) * sg, wide, 0.36) * sg, clampf(d.dot(fw), -0.26, 0.26)); shape[k] = s if fresh else shape[k].lerp(s, 1.0 - exp(-dt * 7.0))
	var sp := v.length(); calm = minf(calm + dt * 2.5, 1.0) if sp < 0.12 and swing[0].is_empty() and swing[1].is_empty() else 0.0 if sp > 0.3 else calm; var home: Array[Vector2] = []
	for k in 2: home.append(pos + mid + rt * shape[k].x + fw * shape[k].y)
	if split != Vector2.ZERO: var first := 0 if (Vector2(at[0].x, at[0].z) - Vector2(at[1].x, at[1].z)).dot(split) > 0.0 else 1; home[first] += split; home[1 - first] -= split
	if fresh: for k in 2: if at[k].y > floor_y + 0.02: swing[k] = {"t": 0.0, "d": maxf(clampf(0.28 - aloft[k], 0.07, 0.18), home[k].distance_to(Vector2(at[k].x, at[k].z)) / 6.0), "from": at[k], "y0": yaw[k], "down": true}          # a foot that is in the air goes on to its place: the rest of that step, not a new one
	var pick := -1; var most := 0.0
	for k in 2:
		var other: Dictionary = swing[1 - k]
		if not swing[k].is_empty() or not other.is_empty() and other.t < other.d * (0.88 if sp < 0.3 and calm > 0.0 else 0.72): continue
		var e := home[k].distance_to(Vector2(at[k].x, at[k].z)) / (NEAR + sp * STRIDE + calm * 0.07); e = maxf(e, absf(wrapf(toes[k] - yaw[k], -PI, PI)) / (TURN + calm * 0.35)); e = maxf(e, (at[k].y - floor_y) / 0.02)
		if e > 1.0 and e > most and not _pinned(k, e): most = e; pick = k
	if hold and planted >= 0 and swing[planted].is_empty(): yaw[planted] = lerp_angle(yaw[planted], toes[planted], 1.0 - exp(-dt * 9.0))
	if pick >= 0 and hold and planted < 0: planted = 1 - pick
	if pick >= 0: swing[pick] = {"t": 0.0, "d": lerpf(0.22, 0.14, clampf(maxf(sp / 1.5, (most - 1.1) / 0.9), 0.0, 1.0)), "from": at[pick], "y0": yaw[pick]}
	for k in 2:
		var s := swing[k]
		if s.is_empty(): at[k].y = floor_y; continue
		var o: Vector3 = at[1 - k]; var far := smoothstep(0.18, 0.36, (pos + mid).distance_to(Vector2(o.x, o.z))) if sp < 1.0 else 0.0          # the other foot does not carry him: this one comes down sooner
		s.t += dt * (1.0 + far); var q := clampf(s.t / s.d, 0.0, 1.0)
		if not s.has("to") or q < 0.62: var h: Vector2 = home[k] + (v * (float(s.d) - float(s.t) + STRIDE)).limit_length(halt); var sg := 1.0 if k == 1 else -1.0; var o2 := Vector2(o.x, o.z) if swing[1 - k].is_empty() else home[1 - k]; h += rt * sg * maxf(wide * 1.25 - (h - o2).dot(rt) * sg, 0.0); s["to"] = Vector3(h.x, floor_y, h.y); s["y1"] = toes[k]          # the last part of a step no longer changes its mind
		var was := at[k]; var from: Vector3 = s.from; var to: Vector3 = s.to; var e: float = smoothstep(0.0, 0.92, q); at[k] = from.lerp(to, e); at[k].y = lerpf(from.y, floor_y, e) + (0.0 if s.has("down") else clampf(from.distance_to(to) * 0.22, 0.025, 0.085) * sin(PI * minf(q / 0.96, 1.0)))
		at[k].y = maxf(at[k].y, floor_y + clampf(Vector2(to.x - at[k].x, to.z - at[k].z).length() * 1.2, 0.0, 0.018))          # over the floor until he is there, then down: it does not scrape in
		var go := at[k] - was - Vector3(v.x, 0, v.y) * dt; var most_ := (Gait.SWING + 1.6 * sp) * dt; var late := go.length() > most_          # no leg swings faster than in a run (CR-048)
		if late: at[k] = was + Vector3(v.x, 0, v.y) * dt + go * (most_ / go.length()); at[k].y = maxf(at[k].y, floor_y)
		yaw[k] = lerp_angle(s.y0, s.y1, e)
		if q >= 1.0 and not late: swing[k] = {}
