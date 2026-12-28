class_name StreetView
extends MatchView
## The picture of the street: everything a match shows (body, ball, ring, sparks) with a camera of its own that stays behind one man. Yaw as everywhere: the way it looks is (sin, cos).
class Walker extends Animator:             # a man in the street does not follow a ball with his eyes that lies fifty steps away
	var eye := Vector3.INF
	var rides: Chute                       # he is on the slide: his body is worked out there
	func update(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, alpha: float, dt: float) -> void:
		if rides != null and rides.phase > Chute.P.GO: rides.pose(self, pos, face, alpha, dt); return
		super(m, p, pos, face, StreetView.gaze(pos, eye) if eye != Vector3.INF else ball, alpha, dt)
	# Nor does he stand there ready to catch a pass: his arms hang, his legs are nearly straight, he breathes. As soon as he plays he is the one of the matches again. Everything of this is laid over the clips here; the Animator of the matches knows nothing of it.
	const ARM := [Vector3(-0.06, 0.16, -1.40), Vector3(0.0, -0.30, 0.0), Vector3(0.0, -0.10, 0.0)]          # upper arm, forearm, hand of the left side: about x, y and z; the right side is its mirror, not to the last degree
	const LEG := [-0.05, 0.12, -0.07]      # thigh, shin, foot about x
	const TRUNK := [0.0, 0.05, -0.02]      # hips, belly, chest about x: over the middle of both feet, not over one of them as in the clip
	const BREATH := 3.8                    # s from one breath to the next
	# And each of them stands in his own way: leg, that carries him, 1 left, -1 right, 0 both by turns; ahead and out, where the other foot stands (m to the front, rad turned out); hands, what the left and the right one do: 0 hang, 1 on the hip.
	# How far his hips go over that leg and how often he changes legs comes from what the matches know of him (Style): who sways when he walks leans further, who breathes slowly takes his time.
	const HABIT := {"lok": {"leg": -1, "ahead": 0.13, "out": 0.42, "hands": [0, 0]}, "mika": {"leg": 1, "ahead": 0.07, "out": 0.34, "hands": [1, 0]}, "rocco": {"leg": 0, "ahead": 0.0, "out": 0.30, "hands": [1, 1]},
		"imani": {"leg": -1, "ahead": 0.03, "out": 0.50, "hands": [0, 1]}, "chiu": {"leg": 1, "ahead": -0.07, "out": 0.60, "hands": [0, 0]}, "bao": {"leg": 0, "ahead": 0.0, "out": 0.46, "hands": [0, 0]},
		"ning": {"leg": 1, "ahead": 0.11, "out": 0.16, "hands": [0, 0]}, "nuno": {"leg": -1, "ahead": 0.17, "out": 0.56, "hands": [0, 0], "stays": true}, "hoi": {"leg": 1, "ahead": 0.04, "out": 0.26, "hands": [0, 1]},
		"teo": {"leg": 0, "ahead": 0.0, "out": 0.38, "hands": [1, 0]}, "sena": {"leg": -1, "ahead": 0.10, "out": 0.48, "hands": [1, 0]}, "lou": {"leg": 1, "ahead": -0.11, "out": 0.30, "hands": [0, 0], "stays": true}}          # Lou rests one leg behind him like the bird he is named after
	const HIP := Vector3(0.205, 0.085, 0.0)          # m from the middle of the pelvis, for a man of 1.85 m: where the wrist lies
	const ELBOW := Vector3(0.95, 0.0, -0.45)          # the way that elbow points: out and a little behind him
	var rests := 0.0                       # s he has been standing
	var hip_w := 0.0                       # 0..1: his hand is on his hip
	var over_ := 0.0                       # -1..1: the leg his weight is on
	var free_ := [0.0, 0.0]                # 0..1 for each foot: it carries nothing and stands where he likes it
	var arm_was := [[], []]                # those elbows, as last shown: the clip of the hanging arm must not pull them back
	var plays := false
	var calm := 1.0                        # 0 as in a match, 1 at ease
	var calm_t := 0.0
	var p_look := ""
	var own := {}                          # his style as the matches know it, and
	var eased := {}                        # the same man at ease
	func _loco(p: PlayerSim, v2: Vector2, dt: float, has: bool) -> String:
		if not is_same(own, sty): own = sty; eased = sty.duplicate(); p_look = p.data.get("look", p.data.id)
		var was := calm; calm = move_toward(calm, float(not plays), dt * 4.0); calm_t += dt
		if was == 1.0 and plays or was == 0.0 and not plays: key = "cut" if key != "" else ""          # the pose of a moment ago is carried over
		eased.idle = own.idle if plays else "idle"; eased.lean = own.lean * (1.0 - 0.7 * calm); eased.low = own.low * (1.0 - calm); eased.arms = own.arms * (1.0 - 0.6 * calm); eased.beat = lerpf(own.beat, minf(own.beat, 0.75), calm); sty = eased
		var k := super(p, v2, dt, has); var w := calm * (1.0 - smoothstep(0.15, 0.9, vel_s.length())) * (1.0 - crouch)
		if w <= 0.0 or plays: rests = 0.0; over_ = 0.0; free_ = [move_toward(free_[0], 0.0, dt * 5.0), move_toward(free_[1], 0.0, dt * 5.0)]; return k
		var b := sin(calm_t * TAU / BREATH)
		for i in 2:
			var s := 1.0 if i == 0 else -1.0; var a := L_ARM if i == 0 else R_ARM
			pose[a] = pose[a].slerp(Quaternion(Vector3.BACK, 0.045 * b * s), w)
			for j in 3: var v: Vector3 = ARM[j] * (1.0 + 0.22 * s * float(j == 1)) + Vector3(0.05 * s * float(j == 0), 0, 0); pose[a + 1 + j] = pose[a + 1 + j].slerp(Quaternion(Vector3.RIGHT, v.x) * Quaternion(Vector3.BACK, v.z * s) * Quaternion(Vector3.UP, v.y * s), w * 0.85)
			var l := L_LEG if i == 0 else R_LEG; for j in 3: pose[l + j] = pose[l + j].slerp(Quaternion(Vector3.RIGHT, LEG[j]) * Quaternion(Vector3.BACK, 0.05 * s * float(j == 0)), w * 0.8)
		for i in 3: pose[i] = pose[i].slerp(Quaternion(Vector3.RIGHT, TRUNK[i]), w * 0.75)
		hips.x *= 1.0 - 0.75 * w; pose[2] = pose[2] * Quaternion(Vector3.RIGHT, -0.028 * b * w)
		_stand(dt, w); return k
	func _habit() -> Dictionary: return HABIT.get(p_look, HABIT.lok)
	func _stand(dt: float, w: float) -> void:
		var h := _habit(); var leg: float = h.leg; rests = rests + dt if w > 0.95 else 0.0; var turn: float = 8.0 / own.beat; var to := leg
		if leg == 0.0: to = 0.75 * sin(rests * TAU / (turn * 1.6)) * smoothstep(0.5, 2.0, rests)          # on both: he only rocks
		elif not 1 in h.hands and not h.has("stays") and fmod(rests, turn * 1.7) > turn: to = -leg          # with a hand on the hip he stays on that leg
		over_ = move_toward(over_, to if rests > 0.4 else 0.0, dt * (0.9 if w > 0.95 else 4.0)); var o := smoothstep(0.0, 1.0, absf(over_)) * signf(over_) * w
		var lean: float = 0.050 + 0.35 * own.sway; var roll_ := 0.075 * o; hips.x += lean * o * model.height / 1.85
		pose[0] = pose[0] * Quaternion(Vector3.BACK, roll_); pose[1] = Quaternion(Vector3.BACK, -roll_ * 1.1) * pose[1]; pose[2] = Quaternion(Vector3.BACK, -roll_ * 0.35) * pose[2]; pose[4] = pose[4] * Quaternion(Vector3.BACK, roll_ * 0.5)          # that hip is higher, the shoulder above it lower, the head back over the feet
		for i in 2: var l := L_LEG if i == 0 else R_LEG; pose[l] = Quaternion(Vector3.BACK, -roll_) * Quaternion(Vector3.BACK, (1.0 if i == 0 else -1.0) * (0.07 if leg == 0.0 else 0.0) * w) * pose[l]
		for i in 2: free_[i] = move_toward(free_[i], 0.0 if rests <= 0.4 else 1.0 if leg == 0.0 else float((1.0 if i == 0 else -1.0) * over_ < -0.4), dt * (1.2 if w > 0.95 else 5.0))
	## The foot that carries nothing stands a little to the front (or behind him) and turned out; it is put there with a small step.
	func _apart(p: PlayerSim, dt: float) -> void:
		super(p, dt); if p.air or plays: free_ = [0.0, 0.0]; return
		var h := _habit(); var fw := Vector3(sin(face_now), 0, cos(face_now)); var left := Vector3(fw.z, 0, -fw.x); var hs := model.height / 1.85
		for i in 2:
			var e: float = smoothstep(0.0, 1.0, free_[i]); if e <= 0.0: continue
			var a := L_LEG if i == 0 else R_LEG; var s := 1.0 if i == 0 else -1.0; var lift: float = 0.005 * sin(PI * e) if free_[i] < 1.0 else 0.0
			_ik(a, gp[a + 2] + (fw * float(h.ahead) + left * s * 0.03) * e * hs + Vector3.UP * lift, 1.0, Vector3.DOWN); g[a + 2] = Quaternion(Vector3.UP, s * float(h.out) * e) * g[a + 2]
	## A hand on the hip: the wrist lies over the bone, the fingers to the front, the elbow out and a little behind him.
	func _arms(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
		super(m, p, pos, face, ball, dt, has); var h := _habit()
		hip_w = move_toward(hip_w, float(1 in h.hands and rests > 1.0 and not plays), dt * (1.5 if rests > 1.0 else 3.5)); if hip_w <= 0.0: arm_was = [[], []]; return
		var hs := model.height / 1.85; var e := smoothstep(0.0, 1.0, hip_w)
		for k in 2:
			if h.hands[k] == 0: continue
			var side := 1.0 if k == 0 else -1.0; var a := (L_ARM if k == 0 else R_ARM) + 1; var was: Array = arm_was[k]
			if not was.is_empty(): elbow[k] = was[0]; elbow_u[k] = was[1]; elbow_v[k] = was[2]
			pole[k] = ELBOW; _ik(a, gp[0] + g[0] * (HIP * Vector3(side * wide(), 1.0, 1.0) * hs), e, Vector3.UP); arm_was[k] = [elbow[k], elbow_u[k], elbow_v[k]]
			var f := (g[0] * Vector3(-side * 0.35, -0.45, 0.80)).normalized(); var n := g[0] * Vector3(-side, -0.15, 0.0); n = (n - f * n.dot(f)).normalized(); var x := f * side; var y := -n
			g[a + 2] = g[a + 2].slerp(Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion(), e); curl[k] = lerpf(curl[k], 0.75, e)
	func wide() -> float: return WIDE.get(p_look, 1.0)
	const WIDE := {"rocco": 1.18, "teo": 1.28}          # they are that much broader there
const WALK := {"far": 4.5, "up": 0.20, "fov": 50.0, "head": 1.42, "side": 0.34}
const RUN := 6.0                          # degrees the picture opens when he runs; it takes its time, both ways
const BALL := {"far": 7.4, "up": 0.36, "fov": 46.0, "head": 1.30, "side": 0.0}
const SKIN := 0.28                        # the camera keeps this far from a wall
const CLIP := 0.55                         # of the room round the camera is not drawn: even in the corner of the picture that ends before the nearest wall begins
const LOW := -0.12                         # pitch: from nearly the floor
const HIGH := 0.72                         # to over the roof of a car
var street: Street
var yaw := PI
var pitch := 0.20
var wide := 0.0                           # 0 he walks, 1 he has been running for a while
var play := 0.0                            # 0 strolling, 1 with the ball: further back and towards the hoop
var play_to := 0.0
var far := 4.5                             # how far behind him the camera is now, along the ground
const NEAR := 2.6                         # with a wall at its back it does not go into his neck: it goes up a little and comes round along the wall until it has this much room
const EDGE := 0.12                         # m to spare beside the edge of a wall
var round := 0.0                           # the way it comes round now, -1 or 1, 0 = it has room
var aside := 0.0                           # radians it stands beside its place because a trunk is in the way
const SOON := [0.07, 0.14, 0.21, 0.29, 0.37, 0.45]          # s: so long before a corner comes between them it begins to come closer, or it would jump. Rounding a corner he has it behind him for a tenth of a second only: with wider steps nobody saw it
var ran := Vector2.ZERO; var bend := Vector2.ZERO          # m/s and m/s per second: how he went in the last picture, and how that changes
var lean := 9.0                            # 0..1: how far over his shoulder it looks; beside a wall it looks from right behind him
const SWING := 1.6                         # rad/s: so fast it swings out for a trunk; it sees it coming, it need not jerk
const ROUND := 4.0                         # m/s round a trunk, on top of his own pace
const AHEAD := [0.0, 0.25, 0.5]            # s: a trunk is seen coming that long before
var before := 99.0                         # m behind him: a trunk further off stays behind the camera
var still := 9.0                           # seconds since the hand turned it
var pivot := Vector3.INF
var faced := INF                           # yaw a frame ago
var sweep := 0.0                           # radians a second yaw turns; what aside does is not guessed but reckoned
var talk := 0.0                            # 1 while a question stands at the bottom of the screen: the people move up, out from behind it
var talk_yaw := INF                        # and the camera comes round to where they and he are both seen; INF = nobody talks
var told_of := Vector3.INF                    # what he looks at while it is told: if it stands high, like the lighthouse on its hill, the camera looks up until it is in the picture
var show_ := INF                           # who has just got off the bus stands with his back to the place: once the bus is out of the way the camera comes round to where one sees what there is here
var show_in := 0.0                         # s until then
var show_v := 0.0                          # rad/s
var beside := INF                          # the way it looks at the slide while he is on it, from the side; INF = he is not. It goes up with him then, and what stands there is no wall (Explore takes the street away from it)
var high := 0.0                            # 0..1: how much of that
var sits := false                          # he sits in the chute: it looks at him lower down, or his feet would be out of the picture
var off_ := 3.5                           # m: so far away it is there
var sunk := 0.0                            # 0..1: how much of that
func setup(r: MatchRunner) -> void:
	super(r); cam.far = 210.0; anims[0] = Walker.new(chars[0]); close.render_target_update_mode = SubViewport.UPDATE_DISABLED
## What the Animator is told to be the ball when he looks at somebody: the same way, also downwards to a child, but out of reach, or he would stretch his hands out for it.
static func gaze(from: Vector3, to: Vector3) -> Vector3:
	var v := Vector3(to.x - from.x, 0, to.z - from.z); var l := v.length(); if l < 0.01: return Vector3(from.x, to.y, from.z + 2.6)
	var k := maxf(l, 2.6) / l; return from + v * k + Vector3(0, maxf(1.6 + (to.y - from.y - 1.6) * k, 0.1), 0)
func show_close(_k: String, _who := -1) -> void: pass  # nobody draws the close-up here
## A new body on a new spot: the old one would drag its feet there.
func fresh() -> void: anims[0] = Walker.new(chars[0])
func walker() -> Walker: return anims[0] as Walker
func turn(v: Vector2) -> void: yaw = wrapf(yaw - v.x, -PI, PI); pitch = clampf(pitch + v.y, LOW, HIGH); still = 0.0
## Sets it down behind him without a flight through the scene.
func jump() -> void: pivot = Vector3.INF; play = play_to; far = 99.0; round = 0.0; aside = 9.0; before = 99.0; lean = 9.0
## It starts and stops softly. Whoever takes the view or walks off before that has it at once.
func _show(p: PlayerSim, dt: float) -> void:
	show_in -= dt; var d := wrapf(show_ - yaw, -PI, PI); if still < 0.3 or p.vel.length() > 0.5 or play_to > 0.5: show_ = INF; show_v = 0.0; return
	if show_in < 0.0: show_v = move_toward(show_v, clampf(d * 2.0, -0.95, 0.95), dt * 1.6); yaw = wrapf(yaw + show_v * dt, -PI, PI); if absf(d) < 0.01: show_ = INF; show_v = 0.0
func _aside(dt: float) -> void:
	if still > 0.8: yaw = lerp_angle(yaw, beside, 1.0 - exp(-dt * 3.4)); pitch = lerpf(pitch, 0.13, 1.0 - exp(-dt * 3.4))
## Which way round has the shorter turn to a place with room.
func _way(o: Vector3) -> float:
	for a: float in [0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1, 2.4]:
		var room := [0.0, 0.0]
		for i in 2: var y := yaw + a * (i * 2 - 1); room[i] = street.sight(o, o - Vector3(sin(y), 0, cos(y)) * NEAR, SKIN - 0.02)
		if maxf(room[0], room[1]) > 0.97: return 1.0 if room[1] > room[0] or room[1] == room[0] and round >= 0.0 else -1.0
	return 1.0
## How much of the way back is free: behind the point it turns about, and as his own head sees it, or beside the corner of a house a wall would stand between them.
func _room(at: Vector3, o: Vector3, f: Vector3, full: float, wide_ := 0.0) -> float: var b := o - f * full; return minf(street.sight(o, b, SKIN - 0.02 + wide_), street.sight(Vector3(at.x, o.y, at.z), b, 0.06 + wide_))
## Where he will be in a moment: along a wall, not in it.
func _slide(from: Vector2, to: Vector2, n: int) -> Vector2:
	for i in n: from = street.push(from + (to - from) / (n - i), SKIN + 0.01)
	return from
## How far over his shoulder it can look and still see as much behind him: the share, how much of the way back is free then, and the share where a wall begins.
func _shoulder(me: Vector2, c: Vector2, f: Vector3, wide_: float, full: float, y: float) -> Vector3:
	var at := Vector3(me.x, 0, me.y); var from := Vector3(c.x, y, c.y); var side := Vector3(-f.z, 0, f.x) * wide_; var most := street.sight(from, from + side, SKIN) if wide_ > 0.01 else 1.0; var L: Array[float] = []
	for i in 4:
		var r := _room(at, from + side * most * (1.0 - i / 3.0), f, full); L.append(r); if r > 0.95: return Vector3(most * (1.0 - i / 3.0), r, most)
	var best: float = L.max(); for i in 4: if L[i] >= best - 0.1: return Vector3(most * (1.0 - i / 3.0), L[i], most)
	return Vector3(0.0, L[3], most)
## The last word: the camera is never inside a trunk or a pier. Where the line behind him ends in one it goes round the bark, on the side it has come from and no further than most in one picture. Gives how far behind him it stands then.
func _off(at: Vector3, o: Vector3, f: Vector3, most: float) -> float:
	var a := Vector2(o.x, o.z); var c := a - Vector2(f.x, f.z) * far
	for q: Array in street.thick:
		var m := Vector2(q[0], q[1]); var r: float = q[2] + 0.06; var d := c - m
		if d.length_squared() >= r * r or a.distance_squared_to(m) <= r * r: continue
		var was := Vector2(cam.position.x, cam.position.z) - m; d = d.normalized() if d.length() > 0.001 else Vector2(f.z, -f.x); if was.length() < r + 0.2 and was.length() > 0.05: d = was.normalized().rotated(clampf(was.angle_to(d), -most / r, most / r))
		c = m + d * r; var w := a - c; var l := w.length(); var g := w / l; aside = clampf(wrapf(yaw - atan2(w.x, w.y), -PI, PI), -1.4, 1.4)
		var free := l * _room(at, o, Vector3(g.x, 0, g.y), l); if free > l - 0.001: return l
		var to := (a - m).dot(g); return minf(free, to - sqrt(maxf(r * r - (a - m - g * to).length_squared(), 0.0)))          # a wall is behind the trunk: it stays in front of both
	return far
## So much higher it has to look for this to stand under the upper edge of the picture, a sixth of the way down.
func _lift(pos: Vector3, aim: Vector3, to: Vector3) -> float:
	var flat := Vector2(aim.x - pos.x, aim.z - pos.z).length(); var up := atan2(to.y - pos.y, Vector2(to.x - pos.x, to.z - pos.z).length()) - atan(tan(deg_to_rad(cam.fov) * 0.5) * 0.67); return maxf(pos.y + flat * tan(up) - aim.y, 0.0)
func _camera(bp: Vector3, dt: float) -> void:
	shake *= exp(-dt * 6.0); still += dt; play = move_toward(play, play_to, dt * 1.6); var k := smoothstep(0.0, 1.0, play); var p := run.sim.players[0]; var at := chars[0].position; high = move_toward(high, float(beside != INF), dt * 1.6); sunk = move_toward(sunk, float(sits and beside != INF), dt * 2.2); at.y *= lerpf(0.35, 0.92, smoothstep(0.0, 1.0, high))
	var to := smoothstep(2.6, p.top_speed(false) * 1.05, p.vel.length()) * float(play_to < 0.5) if talk_yaw == INF else 0.0; wide = lerpf(wide, to, 1.0 - exp(-dt * (1.5 if to > wide else 1.1)))
	talk = move_toward(talk, float(talk_yaw != INF), dt * 2.5); var tk := smoothstep(0.0, 1.0, talk); if talk == 0.0: told_of = Vector3.INF
	if talk_yaw != INF: show_ = INF; yaw = lerp_angle(yaw, talk_yaw, 1.0 - exp(-dt * 4.0)); pitch = lerpf(pitch, 0.16, 1.0 - exp(-dt * 4.0))
	elif beside != INF: _aside(dt)
	elif show_ != INF: _show(p, dt)
	elif play_to > 0.5:                      # with the ball up is towards the hoop, as in every match
		if still > 0.7: yaw = lerp_angle(yaw, PI, 1.0 - exp(-dt * 2.6)); pitch = lerpf(pitch, BALL.up, 1.0 - exp(-dt * 2.6))
	elif still > 1.1 and p.vel.length() > 0.8:          # strolling it swings round behind him, never when he walks towards it
		var off := wrapf(Court.yaw(p.vel) - yaw, -PI, PI); yaw += sin(off) * minf(p.vel.length(), 4.5) * 0.30 * dt * smoothstep(0.0, 0.8, still - 1.1); pitch = lerpf(pitch, WALK.up, 1.0 - exp(-dt * 0.8))
	var want := at + Vector3(0, lerpf(WALK.head - 0.80 * smoothstep(0.0, 1.0, sunk), BALL.head, k), 0)
	if k > 0.0: want += Vector3(clampf(bp.x - at.x, -2.5, 2.5) * 0.25, 0, clampf(-at.z, -3.0, 0.0) * 0.45) * k
	if pivot == Vector3.INF or pivot.distance_to(want) > 6.0: pivot = want; far = 99.0; aside = 9.0; before = 99.0; lean = 9.0
	pivot = pivot.lerp(want, 1.0 - exp(-dt * lerpf(11.0, 26.0, sunk))); var full := lerpf(lerpf(WALK.far, off_, smoothstep(0.0, 1.0, high)), BALL.far, k) * cos(pitch); var way := Vector2(0, full)
	if street != null and k < 0.5:
		for t: float in AHEAD: var w := street.dodge(Vector2(pivot.x, pivot.z) + p.vel * t, -Vector2(sin(yaw), cos(yaw)), full, aside if aside < 8.0 else 0.0); way = Vector2(w.x if absf(w.x) > absf(way.x) else way.x, minf(way.y, w.y) if t < 0.3 else way.y)
	aside = way.x if aside > 8.0 else aside + clampf((way.x - aside) * (1.0 - exp(-dt * 5.0)), -SWING * dt, SWING * dt); before = way.y if before > 90.0 else lerpf(before, way.y, 1.0 - exp(-dt * 7.0)); var f := Vector3(sin(yaw - aside), 0, cos(yaw - aside)); var rt := Vector3(-f.z, 0, f.x); var ps := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(1280, 720)
	var wide_ := lerpf(WALK.side, BALL.side, k); var o := pivot + rt * wide_; var pull := 0.0; full = minf(full, before)
	if street != null:
		var me := Vector2(at.x, at.z); var c := street.push(Vector2(pivot.x, pivot.z), SKIN + 0.01); if street.sight(Vector3(me.x, o.y, me.y), Vector3(c.x, o.y, c.y), 0.06) < 1.0: c = me          # what it turns about is never on the other side of a wall
		bend = bend.lerp(((p.vel - ran) / maxf(dt, 0.001)).limit_length(14.0), 1.0 - exp(-dt * 20.0)) if far < 90.0 else Vector2.ZERO; ran = p.vel          # he is in a bend when he goes round a corner: straight on he would never get there
		var now := _shoulder(me, c, f, wide_, full, o.y); var to_: float = now.x
		if k < 0.5: for t: float in SOON: var y := yaw + clampf(sweep * t, -0.9, 0.9) - aside - clampf((way.x - aside) * (1.0 - exp(-t * 5.0)), -SWING * t, SWING * t); var a := _slide(me, me + p.vel * t + bend * minf(t, 0.25) ** 2 * 0.5, ceili(t * 12.0)); var q := _shoulder(a, a, Vector3(sin(y), 0, cos(y)), wide_, full, o.y); to_ = minf(to_, q.x); pull = maxf(pull, (minf(far, now.y * full) - q.y * full) / (t * 0.7))          # where he will be in a moment, and how fast it has to come closer to be near enough by then
		lean = to_ if lean > 8.0 else move_toward(lean, to_, dt * (9.0 if to_ < lean else 3.0)); o = Vector3(c.x, o.y, c.y) + rt * wide_ * minf(lean, now.z)
	var room := full * (_room(at, o, f, full) if street != null else 1.0)
	var tight := room < NEAR
	if street != null and round != 0.0 and not tight and full * _room(at, o, f, full, EDGE) < NEAR: var z := yaw - aside + round * 0.10; tight = full * _room(at, o, Vector3(sin(z), 0, cos(z)), full, EDGE) >= NEAR          # it has room, but only just past the edge of the wall: a millimetre back and nothing is left of it. It turns on until there is some to spare
	if street != null and tight and play_to < 0.5 and talk_yaw == INF and still > 0.25:
		if round == 0.0: round = _way(o)
		var y := yaw - aside + round * 0.10; var r := full * _room(at, o, Vector3(sin(y), 0, cos(y)), full); if far > r: pull = maxf(pull, (far - r) / 0.12)          # past the end of a wall it comes closer first and turns then
		if far < r + 0.15: yaw = wrapf(yaw + round * dt * lerpf(0.5, 2.6, clampf((NEAR - room) / 1.2, 0.0, 1.0)), -PI, PI)
	else: round = 0.0
	# a corner that will come between them in a moment: it comes closer before that, or it would jump
	sweep = lerpf(sweep, clampf(wrapf(yaw - faced, -PI, PI) / maxf(dt, 0.001), -5.0, 5.0), 1.0 - exp(-dt * 14.0)) if faced != INF and far < 90.0 else 0.0; faced = yaw; var soon := minf(room, maxf(full * _room(at, o, f, full, EDGE), NEAR)) if street != null else room
	if far > 90.0 or street == null: far = minf(far, room)
	elif far > room: far = room if room < full - 0.001 else minf(far, far * _room(at, o, f, far))          # a wall counts at once; for a trunk behind him it only comes closer
	far = maxf(minf(lerpf(far, soon, 1.0 - exp(-dt * (15.0 if soon < far else 3.0))), far - pull * dt if pull > 0.0 else INF), far - 26.0 * dt)          # in at once, or it would look through the wall; out slowly
	if street != null and k < 0.5: far = _off(at, o, f, (p.vel.length() + ROUND) * dt); f = Vector3(sin(yaw - aside), 0, cos(yaw - aside))
	var over := 1.0 - minf(far / NEAR, 1.0) ** 2; var pos := o - f * far + Vector3(0, far * tan(pitch) + 1.9 * over, 0); pos.y = maxf(pos.y, 0.35);
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake_scale * 0.35
	cam.fov = (lerpf(WALK.fov, BALL.fov, k) + RUN * wide * (1.0 - k)) * clampf(1.9 / (ps.x / maxf(ps.y, 1.0)), 1.0, 1.25); var aim := o + f * lerpf(1.2, 0.7, over) + Vector3(0, 0.05 - 0.95 * tk, 0); if told_of != Vector3.INF: aim.y += _lift(pos, aim, told_of) * tk
	cam.transform = Transform3D(Basis.IDENTITY, pos + j).looking_at(aim + j)
	cam.near = clampf(minf(street.room(cam.position, 1.6) * CLIP, far * 0.35), 0.05, 0.85) if street != null else 0.1          # a rail of the fence he walks along does not lie across him
