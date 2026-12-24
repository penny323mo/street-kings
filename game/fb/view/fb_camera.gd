class_name FbCamera
extends Camera3D
## The camera of a football match (FB-CAM-01): from the +z side, a little raised, the goals left and right. Its direction hardly changes, so it can never flip; it moves along with a blend of ball, own man and the room ahead of the play,
## goes back when the play spreads and comes in when it is close, and all of that with a limit on speed. The ball stays clear of the places where thumbs are.
const FOV := 34.0
const PITCH := 0.560                         # rad under the horizon
const NEAR := 9.6; const FAR := 15.5         # least and greatest distance to the place it looks at, m
const TOP_V := 15.0; const TOP_A := 60.0     # of that place, m/s and m/s2
const ZOOM_V := 5.0                          # m/s
const SIDE := 0.055                          # rad: it looks a little towards the goal at the end it is at
const CLEAR := 0.80                          # share of half the picture inside which the ball stays
const THUMB_X := 0.60; const THUMB_Y := -0.12          # below this height and further out than this there are thumbs
var at := Vector3(0, 0.6, 0)                 # the place it looks at
var at_v := Vector3.ZERO
var dist := 12.0
var yaw := 0.0
var shake := 0.0
var shake_scale := 1.0
var push := 0.0                              # goals: how far it comes in, 0..1
var push_t := 9.0
var push_at := Vector3.ZERO
var follow := -1                             # a man it stays with while the ball is dead: the scorer
var thumbs := 1.0                            # 0: nobody plays with his fingers on the glass
var buttons := 1.0                           # the side of the buttons: 1 right, -1 left. They take more room than the stick
var look := {}                               # what it wants, for tests
func _init() -> void: fov = FOV; near = 0.2; far = 220.0
func cut(ball: Vector3) -> void: at = _keep(Vector3(ball.x, 0.6, ball.z), dist, 2.0); at_v = Vector3.ZERO; yaw = 0.0
func push_in(where: Vector3, k: float) -> void: push = k; push_t = 0.0; push_at = where
static func basis_of(y: float) -> Basis: return Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -PITCH)
## Not further out over the boards than it has to be.
static func _keep(p: Vector3, d: float, asp: float) -> Vector3:
	var half := d * tan(deg_to_rad(FOV * 0.5)) * asp; var x := maxf(FbPitch.HALF_L + 1.6 - half * 0.72, 0.0); return Vector3(clampf(p.x, -x, x), p.y, clampf(p.z, -3.6, 4.4))

## ball, ball_v: as drawn, m and m/s; me: the player's man or the ball; ways: 1 when his team attacks +x; seen: the others who matter.
func step(ball: Vector3, ball_v: Vector3, me: Vector3, me_v: Vector3, seen: Array[Vector3], asp: float, dt: float) -> void:
	if dt <= 0.0: return
	push_t += dt; shake *= exp(-dt * 6.0)
	var lead := Vector3(ball_v.x, 0, ball_v.z) * 0.32 + Vector3(me_v.x, 0, me_v.z) * 0.16; lead = lead.limit_length(3.2)
	var want := ball * 0.62 + me * 0.38 + lead; want.y = 0.6 + clampf(ball.y - 1.2, 0.0, 3.0) * 0.45
	# how far back: the ball and the own man must be in it, the others if that does not make everybody small
	var th := tan(deg_to_rad(FOV * 0.5)); var b := basis_of(yaw); var f := -b.z; var need := NEAR; var soft := NEAR
	for i in seen.size() + 2:
		var q: Vector3 = (ball if i == 0 else me + Vector3.UP if i == 1 else seen[i - 2] + Vector3.UP * 0.9) - want; var x := absf(q.dot(b.x)); var y := absf(q.dot(b.y)); var d := maxf(x / (th * asp * (0.70 if i < 2 else 0.88)), y / (th * (0.72 if i < 2 else 0.88))) - q.dot(f)
		if i < 2: need = maxf(need, d)
		else: soft = maxf(soft, d)
	var far_ := clampf(maxf(need, minf(soft, lerpf(NEAR, FAR, 0.62))), NEAR, FAR)
	if follow >= 0: want = me + Vector3(0, 0.9, 0); far_ = 7.6
	want = _keep(want, far_, asp)
	# the ball itself: never under a thumb, never at the edge
	if follow < 0:
		var q := ball + Vector3(ball_v.x, 0, ball_v.z) * 0.08 - want; var z := far_ + q.dot(f); var half := maxf(z, 2.0) * th * asp; var y := q.dot(b.y) / (maxf(z, 2.0) * th); var x := q.dot(b.x) / half
		var lim := CLEAR
		if thumbs > 0.0 and y < THUMB_Y: lim = lerpf(CLEAR, THUMB_X + (0.0 if signf(x) == signf(buttons) else 0.06), smoothstep(THUMB_Y, THUMB_Y - 0.25, y))
		if absf(x) > lim: want.x += (absf(x) - lim) * signf(x) * half
		if y < -0.62: want.z += (-0.62 - y) * z * th / sin(PITCH)
		if y > 0.74: want.y += (y - 0.74) * z * th
	var kick := push * smoothstep(0.0, 0.16, push_t) * (1.0 - smoothstep(0.75, 1.5, push_t)) * clampf(shake_scale, 0.0, 1.0)
	look = {"at": want, "dist": far_}
	# a spring without a swing, with limits
	var w := 6.2; var a := ((want - at) * w * w - at_v * 2.0 * w).limit_length(TOP_A); at_v = (at_v + a * dt).limit_length(TOP_V); at += at_v * dt
	dist = move_toward(dist, lerpf(dist, far_, 1.0 - exp(-dt * 2.6)), ZOOM_V * dt); yaw = lerpf(yaw, clampf(-at.x / FbPitch.HALF_L, -1.0, 1.0) * SIDE, 1.0 - exp(-dt * 2.0))
	var o := basis_of(yaw); var p := at.lerp(push_at, kick * 0.55); var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake_scale * 0.30
	transform = Transform3D(o, p + o.z * dist * (1.0 - 0.38 * kick) + j)
