class_name StreetView
extends MatchView
## The picture of the street: everything a match shows (body, ball, ring, sparks) with a camera of its own that stays behind one man. Yaw as everywhere: the way it looks is (sin, cos).
class Walker extends Animator:             # a man in the street does not follow a ball with his eyes that lies fifty steps away
	var eye := Vector3.INF
	func update(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, alpha: float, dt: float) -> void: super(m, p, pos, face, StreetView.gaze(pos, eye) if eye != Vector3.INF else ball, alpha, dt)
	# Nor does he stand there ready to catch a pass: his arms hang, his legs are nearly straight, he breathes. As soon as he plays he is the one of the matches again. Everything of this is laid over the clips here; the Animator of the matches knows nothing of it.
	const ARM := [Vector3(-0.06, 0.16, -1.40), Vector3(0.0, -0.30, 0.0), Vector3(0.0, -0.10, 0.0)]          # upper arm, forearm, hand of the left side: about x, y and z; the right side is its mirror, not to the last degree
	const LEG := [-0.05, 0.12, -0.07]      # thigh, shin, foot about x
	const TRUNK := [0.0, 0.05, -0.02]      # hips, belly, chest about x: over the middle of both feet, not over one of them as in the clip
	const BREATH := 3.8                    # s from one breath to the next
	var plays := false
	var calm := 1.0                        # 0 as in a match, 1 at ease
	var calm_t := 0.0
	var own := {}                          # his style as the matches know it, and
	var eased := {}                        # the same man at ease
	func _loco(p: PlayerSim, v2: Vector2, dt: float, has: bool) -> String:
		if not is_same(own, sty): own = sty; eased = sty.duplicate()
		var was := calm; calm = move_toward(calm, float(not plays), dt * 4.0); calm_t += dt
		if was == 1.0 and plays or was == 0.0 and not plays: key = "cut" if key != "" else ""          # the pose of a moment ago is carried over
		eased.idle = own.idle if plays else "idle"; eased.lean = own.lean * (1.0 - 0.7 * calm); eased.low = own.low * (1.0 - calm); eased.arms = own.arms * (1.0 - 0.6 * calm); eased.beat = lerpf(own.beat, minf(own.beat, 0.75), calm); sty = eased
		var k := super(p, v2, dt, has); var w := calm * (1.0 - smoothstep(0.15, 0.9, vel_s.length())) * (1.0 - crouch)
		if w <= 0.0 or plays: return k
		var b := sin(calm_t * TAU / BREATH)
		for i in 2:
			var s := 1.0 if i == 0 else -1.0; var a := L_ARM if i == 0 else R_ARM
			pose[a] = pose[a].slerp(Quaternion(Vector3.BACK, 0.045 * b * s), w)
			for j in 3: var v: Vector3 = ARM[j] * (1.0 + 0.22 * s * float(j == 1)) + Vector3(0.05 * s * float(j == 0), 0, 0); pose[a + 1 + j] = pose[a + 1 + j].slerp(Quaternion(Vector3.RIGHT, v.x) * Quaternion(Vector3.BACK, v.z * s) * Quaternion(Vector3.UP, v.y * s), w * 0.85)
			var l := L_LEG if i == 0 else R_LEG; for j in 3: pose[l + j] = pose[l + j].slerp(Quaternion(Vector3.RIGHT, LEG[j]) * Quaternion(Vector3.BACK, 0.05 * s * float(j == 0)), w * 0.8)
		for i in 3: pose[i] = pose[i].slerp(Quaternion(Vector3.RIGHT, TRUNK[i]), w * 0.75)
		hips.x *= 1.0 - 0.75 * w; pose[2] = pose[2] * Quaternion(Vector3.RIGHT, -0.028 * b * w)
		return k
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
var round := 0.0                           # the way it comes round now, -1 or 1, 0 = it has room
var aside := 0.0                           # radians it stands beside its place because a trunk is in the way
var before := 99.0                         # m behind him: a trunk further off stays behind the camera
var still := 9.0                           # seconds since the hand turned it
var pivot := Vector3.INF
var faced := INF                           # the way it looked a frame ago
var sweep := 0.0                           # radians a second it comes round
var talk := 0.0                            # 1 while a question stands at the bottom of the screen: the people move up, out from behind it
var talk_yaw := INF                        # and the camera comes round to where they and he are both seen; INF = nobody talks
func setup(r: MatchRunner) -> void:
	super(r); cam.far = 210.0; anims[0] = Walker.new(chars[0]); close.render_target_update_mode = SubViewport.UPDATE_DISABLED
## What the Animator is told to be the ball when he looks at somebody: the same way, also downwards to a child, but out of reach, or he would stretch his hands out for it.
static func gaze(from: Vector3, to: Vector3) -> Vector3:
	var v := Vector3(to.x - from.x, 0, to.z - from.z); var l := v.length(); if l < 0.01: return Vector3(from.x, to.y, from.z + 2.6)
	var k := maxf(l, 2.6) / l; return from + v * k + Vector3(0, maxf(1.6 + (to.y - from.y - 1.6) * k, 0.1), 0)
func show_close(_k: String) -> void: pass  # nobody draws the close-up here
## A new body on a new spot: the old one would drag its feet there.
func fresh() -> void: anims[0] = Walker.new(chars[0])
func walker() -> Walker: return anims[0] as Walker
func turn(v: Vector2) -> void: yaw = wrapf(yaw - v.x, -PI, PI); pitch = clampf(pitch + v.y, LOW, HIGH); still = 0.0
## Sets it down behind him without a flight through the scene.
func jump() -> void: pivot = Vector3.INF; play = play_to; far = 99.0; round = 0.0; aside = 9.0; before = 99.0
## Which way round has the shorter turn to a place with room.
func _way(o: Vector3) -> float:
	for a: float in [0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1, 2.4]:
		var room := [0.0, 0.0]
		for i in 2: var y := yaw + a * (i * 2 - 1); room[i] = street.sight(o, o - Vector3(sin(y), 0, cos(y)) * NEAR, SKIN - 0.02)
		if maxf(room[0], room[1]) > 0.97: return 1.0 if room[1] > room[0] or room[1] == room[0] and round >= 0.0 else -1.0
	return 1.0
## How much of the way back is free: behind the point it turns about, and as his own head sees it, or beside the corner of a house a wall would stand between them.
func _room(at: Vector3, o: Vector3, f: Vector3, full: float, wide_ := 0.0) -> float: var b := o - f * full; return minf(street.sight(o, b, SKIN - 0.02 + wide_), street.sight(Vector3(at.x, o.y, at.z), b, 0.06 + wide_))
func _camera(bp: Vector3, dt: float) -> void:
	shake *= exp(-dt * 6.0); still += dt; play = move_toward(play, play_to, dt * 1.6); var k := smoothstep(0.0, 1.0, play); var p := run.sim.players[0]; var at := chars[0].position; at.y *= 0.35
	var to := smoothstep(2.6, p.top_speed(false) * 1.05, p.vel.length()) * float(play_to < 0.5) if talk_yaw == INF else 0.0; wide = lerpf(wide, to, 1.0 - exp(-dt * (1.5 if to > wide else 1.1)))
	talk = move_toward(talk, float(talk_yaw != INF), dt * 2.5); var tk := smoothstep(0.0, 1.0, talk)
	if talk_yaw != INF: yaw = lerp_angle(yaw, talk_yaw, 1.0 - exp(-dt * 4.0)); pitch = lerpf(pitch, 0.16, 1.0 - exp(-dt * 4.0))
	elif play_to > 0.5:                      # with the ball up is towards the hoop, as in every match
		if still > 0.7: yaw = lerp_angle(yaw, PI, 1.0 - exp(-dt * 2.6)); pitch = lerpf(pitch, BALL.up, 1.0 - exp(-dt * 2.6))
	elif still > 1.1 and p.vel.length() > 0.8:          # strolling it swings round behind him, never when he walks towards it
		var off := wrapf(Court.yaw(p.vel) - yaw, -PI, PI); yaw += sin(off) * minf(p.vel.length(), 4.5) * 0.30 * dt * smoothstep(0.0, 0.8, still - 1.1); pitch = lerpf(pitch, WALK.up, 1.0 - exp(-dt * 0.8))
	var want := at + Vector3(0, lerpf(WALK.head, BALL.head, k), 0)
	if k > 0.0: want += Vector3(clampf(bp.x - at.x, -2.5, 2.5) * 0.25, 0, clampf(-at.z, -3.0, 0.0) * 0.45) * k
	if pivot == Vector3.INF or pivot.distance_to(want) > 6.0: pivot = want; far = 99.0; aside = 9.0; before = 99.0
	pivot = pivot.lerp(want, 1.0 - exp(-dt * 11.0)); var full := lerpf(WALK.far, BALL.far, k) * cos(pitch); var way := street.dodge(Vector2(pivot.x, pivot.z), -Vector2(sin(yaw), cos(yaw)), full, aside if aside < 8.0 else 0.0) if street != null and k < 0.5 else Vector2(0, full)
	aside = way.x if aside > 8.0 else lerpf(aside, way.x, 1.0 - exp(-dt * 5.0)); before = way.y if before > 90.0 else lerpf(before, way.y, 1.0 - exp(-dt * 7.0)); var f := Vector3(sin(yaw - aside), 0, cos(yaw - aside)); var rt := Vector3(-f.z, 0, f.x); var ps := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(1280, 720)
	var o := pivot + rt * lerpf(WALK.side, BALL.side, k)
	if street != null: var q := street.push(Vector2(o.x, o.z), SKIN + 0.01); o = Vector3(q.x, o.y, q.y)
	full = minf(full, before); var room := full * (_room(at, o, f, full) if street != null else 1.0)
	if room < NEAR and play_to < 0.5 and talk_yaw == INF and still > 0.25:
		if round == 0.0: round = _way(o)
		yaw = wrapf(yaw + round * dt * lerpf(0.5, 2.6, clampf((NEAR - room) / 1.2, 0.0, 1.0)), -PI, PI)
	else: round = 0.0
	# a corner that will come between them in a moment: it comes closer before that, or it would jump
	sweep = lerpf(sweep, clampf(wrapf(yaw - aside - faced, -PI, PI) / maxf(dt, 0.001), -5.0, 5.0), 1.0 - exp(-dt * 14.0)) if faced != INF and far < 90.0 else 0.0; faced = yaw - aside; var soon := minf(room, maxf(full * _room(at, o, f, full, 0.12), NEAR)) if street != null else room
	if street != null and k < 0.5: for t: float in [0.16, 0.34]: var y := faced + sweep * t; var g := Vector3(sin(y), 0, cos(y)); var v := Vector3(p.vel.x * t, 0, p.vel.y * t); var h := pivot + v + Vector3(-g.z, 0, g.x) * WALK.side; var q := street.push(Vector2(h.x, h.z), SKIN + 0.01); soon = minf(soon, full * _room(at + v, Vector3(q.x, o.y, q.y), g, full))
	far = minf(far, room); far = maxf(lerpf(far, soon, 1.0 - exp(-dt * 15.0)), far - 26.0 * dt) if soon < far else lerpf(far, soon, 1.0 - exp(-dt * 3.0))          # in at once, or it would look through the wall; out slowly
	var over := 1.0 - minf(far / NEAR, 1.0) ** 2; var pos := o - f * far + Vector3(0, far * tan(pitch) + 1.9 * over, 0); pos.y = maxf(pos.y, 0.35);
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake_scale * 0.35
	cam.fov = (lerpf(WALK.fov, BALL.fov, k) + RUN * wide * (1.0 - k)) * clampf(1.9 / (ps.x / maxf(ps.y, 1.0)), 1.0, 1.25); cam.transform = Transform3D(Basis.IDENTITY, pos + j).looking_at(o + f * lerpf(1.2, 0.7, over) + Vector3(0, 0.05 - 0.95 * tk, 0) + j)
	cam.near = clampf(minf(street.room(cam.position, 1.6) * CLIP, far * 0.35), 0.05, 0.85) if street != null else 0.1          # a rail of the fence he walks along does not lie across him
