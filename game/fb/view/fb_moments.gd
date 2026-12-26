class_name FbMoments
extends RefCounted
## The great moments of a match as pictures one remembers (CR-060). After a goal: the ball in the net from the match camera, the last touch again from behind the shooter and with the ball into the net, then the man who did it with the people behind him.
## The match goes on underneath as it does without them. Three seconds of real time at most, whatever slows the picture down, and a tap ends them.
enum S { NONE, NET, TOUCH, CHEER }
const NET := 0.34                            # s that the match camera has first
const AGAIN := 1.00                          # s for the last touch; a ball that rolled for long before it was in gets up to LONG, so that the touch is still in it
const LONG := 1.25
const BEFORE := 0.16; const AFTER := 0.30    # s of the match before the touch and after the line that it shows
const MOST := 2.92                           # s from the line to the next kick-off
const SHOW := 1.15                           # s that his cheer lasts at least (CR-086); with the longest replay that is still within MOST
const FREE := 0.35                           # s: a tap before that was meant for the ball
var on := true                               # false: only the match camera. In training there is none of it either, the next try comes after a second
var s: int = S.NONE
var t := 0.0                                 # s of real time since the ball was over the line
var tape := FbTape.new()
var touch_t := 0.0                           # time of the match of the last touch, and of the line
var line_t := 0.0
var man := -1                                # who is celebrated
var now := 0.0                               # time of the match that the replay shows
var till := 0.0
var speed := 1.0
var long := AGAIN                            # s that this replay lasts
var swing := 0.0; var swing_v := 0.0         # rad: how far the camera has gone round him since, because somebody walked into the picture
var eye := Vector3.ZERO; var aim := Vector3.ZERO; var fov := 40.0
var eye_to := Vector3.ZERO; var look_to := Vector3.ZERO
var cuts := 0                                # for tests
var fired := 0

static func time(sim: FbSim, a: float) -> float: return (sim.tick - 1 + a) * FbPitch.TICK
func event(e: Dictionary, sim: FbSim) -> void:
	var at := sim.tick * FbPitch.TICK - FbPitch.TICK; var id: int = e.get("id", -1)
	match e.type as String:
		"SHOT", "PASS", "TOUCH", "TRAP", "SKILL", "BLOCK": if s == S.NONE and id >= 0: touch_t = at
		"NET", "POST", "BAR": tape.hits.append([at, e.duplicate()])
		"GOAL": if on and not sim.free: s = S.NET; t = 0.0; long = AGAIN; line_t = at; cuts = 0; man = id if not e.get("own", false) else _friend(sim, int(e.team))
## An own goal has no hero: the nearest of those who are glad.
func _friend(sim: FbSim, team: int) -> int:
	var best := -1
	for p in sim.players: if p.team == team and (best < 0 or p.pos.distance_to(Vector2(sim.ball.pos.x, sim.ball.pos.z)) < sim.players[best].pos.distance_to(Vector2(sim.ball.pos.x, sim.ball.pos.z))): best = p.id
	return best
func can_skip() -> bool: return s != S.NONE and t > FREE
## True while the picture is not that of the match camera: names, arrows and buttons have nothing to say then.
func away() -> bool: return s == S.TOUCH or s == S.CHEER

## One picture, after everything of the match has been drawn. dt: real time. Back comes whether the moment is over by the clock.
func step(v: FbView, sim: FbSim, dt: float) -> bool:
	if s == S.NONE: return false
	t += dt
	if sim.phase != FbSim.Phase.GOAL: leave(v); return false
	if t >= MOST or s == S.CHEER and t > NET + long + SHOW and man >= 0 and _done(v): return true
	if s == S.NET and t >= NET: _again(v)
	if s == S.TOUCH: _touch(v, dt)
	if s == S.CHEER: _cheer(v, dt)
	return false
## He has shown what he had to show: a little longer, then the match goes on.
func _done(v: FbView) -> bool:
	var a := v.anims[man]; if a.cheered and not a.plan.on: return true
	return a.cheered and a.now > a.plan.end - 0.12
## The way out of every moment, tapped away, over by the clock or because the match has ended with it: only here does s go back to NONE, so that the camera always gets its place and its angle back.
func leave(v: FbView) -> void:
	var cut_ := away(); s = S.NONE; v.fx.visible = true
	if cut_: v.cam.fov = FbCamera.FOV; v.cam.cut(v.run.ball_at(1.0)); v._camera(v.run.sim, v.run.ball_at(1.0), 0.001)

# ---------------------------------------------------------------- the last touch
func _again(v: FbView) -> void:
	men.clear(); till = line_t + AFTER; var a := maxf(touch_t - BEFORE, tape.from()); long = clampf((till - a) / 1.45, AGAIN, LONG); speed = clampf((till - a) / long, 0.60, 1.45); now = maxf(a, till - long * speed)
	if tape.shots.size() < 8 or till - now < 0.2: _to_cheer(v); return
	s = S.TOUCH; cuts += 1; fired = 0; v.fx.visible = false
	while fired < tape.hits.size() and float(tape.hits[fired][0]) < now: fired += 1
	var bodies := tape.bodies(touch_t, man); var b := tape.ball(maxf(touch_t, now)); var end := tape.ball(line_t); var d := end - b; d.y = 0.0; d = d.normalized() if d.length() > 0.3 else Vector3(signf(end.x), 0, 0); var r := d.cross(Vector3.UP); var best := INF
	for place: Vector2 in [Vector2(3.3, 0.95), Vector2(3.3, -0.95), Vector2(3.3, 1.7), Vector2(3.3, -1.7), Vector2(2.4, 2.6), Vector2(2.4, -2.6), Vector2(0.9, 3.3), Vector2(0.9, -3.3), Vector2(-0.9, 3.2), Vector2(-0.9, -3.2)]:          # behind him, beside him, and in a crowd before the goal from where the defenders stand
		for up: float in [1.05, 1.75, 2.5, 3.6]:          # the last one looks down into a crowd
			var q := _inside(b - d * place.x + r * place.y); q.y = up; var c := absf(place.y) * 0.10 + (up - 1.05) * 0.25 + _blocked(v, q, b, touch_t, man) * 0.6 + _blocked(v, q, b, touch_t, -1) * 0.6 + _blocked(v, q, b, touch_t - 0.10, man) * 0.6          # the touch is what it is there for: his own back is in the way as well
			for n in 5: var tt := lerpf(now, line_t, n / 4.0); c += _blocked(v, q, tape.ball(tt), tt, man) * 0.5
			if c < best: c += _limbs(q, b, bodies) * 1.5
			if c < best: best = c; eye = q
	# and where it arrives: before the goal with nobody in the way when the ball lies in the net
	var goal := Vector3(signf(end.x) * FbPitch.HALF_L, 0.95, end.z * 0.5); var real := maxf((line_t + 0.10 - touch_t) / speed, 0.15); best = INF; look_to = goal; fov = 42.0
	var to_b := b - eye; var to_g := goal - eye; var turn := to_b.angle_to(to_g); aim = eye + to_b.normalized().slerp(to_g.normalized(), minf(0.24 / maxf(turn, 0.01), 0.5)) * to_b.length() + Vector3(0, 0.35, 0)          # already towards the goal, but the ball stays well inside the picture, also seen from the side
	for side: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
		for up: float in [1.2, 1.9]:
			var q := _inside(goal - Vector3(signf(end.x) * 4.3, 0, -side)); q.y = up; var c := absf(side) * 0.08 + (up - 1.2) * 0.3 + maxf(q.distance_to(eye) / real - 14.0, 0.0) * 0.25
			for n in 3: var tt := lerpf(line_t, till, n / 2.0); c += _blocked(v, q, goal, tt, -1) * 0.7 + maxf(2.4 - _near(q, tt), 0.0) * 0.30          # nor a back that fills half of the picture
			for n in range(1, 8): var x := n / 8.0; var tt := lerpf(touch_t, line_t + 0.10, x); var m := eye.lerp(q, smoothstep(0.0, 1.0, x)); c += maxf(1.5 - _near(m, tt), 0.0) * 0.6 + _blocked(v, m, tape.ball(tt), tt, man) * 0.12          # nor does it go through anybody on the way there
			if c < best: best = c; eye_to = q
var men := {}                                # where everybody was at the times it asks for again and again
func _men(tt: float) -> PackedVector3Array:
	if not men.has(tt): men[tt] = tape.places(tt)
	return men[tt]
func _near(p: Vector3, tt: float) -> float:
	var d := INF; for w in _men(tt): var o := w - p; d = minf(d, Vector2(o.x, o.z).length())
	return d
static func _inside(p: Vector3) -> Vector3: return Vector3(clampf(p.x, -FbPitch.HALF_L + 0.5, FbPitch.HALF_L - 0.5), p.y, clampf(p.z, -FbPitch.HALF_W + 0.4, FbPitch.HALF_W + 2.0))
## How much somebody stands between the camera and what it looks at, unless it looks over his head, at that time of the replay: 0 to about 1 for every one of them. INF for t: now, or in so many seconds when everybody walks on as he does.
func _blocked(v: FbView, from: Vector3, to: Vector3, tt: float, but: int, ahead := 0.0) -> float:
	var sum := 0.0; var l := to - from; l.y = 0.0; var far := l.length(); if far < 0.1: return 0.0
	var then := _men(tt) if tt != INF else PackedVector3Array()
	for i in v.chars.size():
		var p := (then[i] if tt != INF else v.chars[i].position) - from; if ahead > 0.0: var w := v.run.sim.players[i].vel as Vector2; p += Vector3(w.x, 0, w.y) * ahead
		p.y = 0.0; var along := p.dot(l) / far
		if p.length() < 1.3: sum += 1.5 * (1.0 - smoothstep(2.6, 3.4, from.y))
		if i != but and along > 0.0 and along < far - 0.3: sum += (1.0 - smoothstep(0.25, 0.65, absf(p.cross(l / far).y))) * (1.0 - smoothstep(1.95, 2.25, lerpf(from.y, to.y, along / far)))          # over his head
	return sum
## Not where he is but how he stands: a leg stretched out for the ball hides it as well as a back does. The number of men in the way.
static func _limbs(from: Vector3, to: Vector3, bodies: Array[PackedVector3Array]) -> float:
	var sum := 0.0; var l := to - from; var l2 := l.length_squared()
	for one in bodies:
		var worst := 0.0
		for i in one.size(): var p := one[i] - from; var far := (p - l * clampf(p.dot(l) / l2, 0.0, 0.96)).length(); worst = maxf(worst, 1.0 - smoothstep(0.17, 0.26, far) if i < 4 else 1.0 - smoothstep(0.10, 0.18, far))
		sum += worst
	return sum
func _touch(v: FbView, dt: float) -> void:
	now += dt * speed; if now >= till: _to_cheer(v); return
	tape.put(now, v.chars); var b := tape.ball(now); var q := tape._at(now); v.marks.begin(); v.shadows(tape.hips(now), b); v.marks.end(); v.ball.step(b, q[0][2], q[0][3], dt * speed); v.ball_at = b
	while fired < tape.hits.size() and float(tape.hits[fired][0]) <= now: v.get_tree().call_group("stage", "event", tape.hits[fired][1]); fired += 1
	if now >= line_t and not v.fx.visible: v.fx.visible = true; if v.fx.on: v.fx.goal(b, v.goal_team)
	var k := smoothstep(touch_t, line_t + 0.10, now); var e := eye.lerp(eye_to, k); var at := aim.lerp(look_to, k).lerp(b + Vector3(0, 0.25, 0), 0.30); _place(v, e, at, lerpf(fov, 40.0, k))

# ---------------------------------------------------------------- the man who did it
const CHEST := Vector3(0, 1.2, 0)
const UNDER_HIM := 0.28; const OVER_HIM := 0.38     # m of room under his feet and over his head: the score stands up there
var tall := 2.4                              # m: up to where he reaches now
func _to_cheer(v: FbView) -> void:
	s = S.CHEER; cuts += 1; v.fx.visible = true; swing = 0.0; swing_v = 0.0; if man < 0: return
	var c := v.chars[man].position; var f: float = v.anims[man].face_now; var best := INF
	for far: float in [4.3, 3.5, 2.7]:          # the last one with those who come to him behind the camera
		for up: float in [0.85, 1.45, 2.5, 3.3]:          # the last two look over those who stand round him on the goal line
			for m in 15:          # places round him, to the left and to the right by turns, as far as a view from the side: who cheers towards the corner has the boards before him
				var turn := ((m + 1) / 2) * (0.28 if m % 2 == 0 else -0.28); var q := c + Vector3(sin(f + turn), 0, cos(f + turn)) * far; if absf(q.x) > FbPitch.HALF_L - 0.4: continue
				q.y = up; var cost := absf(turn) * 0.30 + (up - 0.85) * 0.35 + (4.3 - far) * 0.22 - minf(_people(v, q, c), 9.0) * 0.09
				for n in 4: cost += _blocked(v, q, c + CHEST, INF, man, n * 0.4) * (0.6 if n == 0 else 0.3) + _bigger(v, q, c, n * 0.4) * 0.80 * (1.0 - 0.6 * smoothstep(1.5, 3.0, up))          # those who walk back to the middle cross the picture later
				if cost < best: best = cost; eye = q; fov = 41.0 if far > 4.0 else 49.0 if far > 3.0 else 56.0          # room for two raised hands
	eye_to = eye + (Vector3(c.x, eye.y, c.z) - eye).normalized() * (0.55 if fov < 50.0 else 0.15); aim = Vector3(c.x, 1.17, c.z); tall = 2.4
## Others who stand nearer to the camera than he does are bigger than he is in his own picture.
func _bigger(v: FbView, from: Vector3, to: Vector3, ahead: float) -> float:
	var sum := 0.0; var l := to - from; l.y = 0.0; var far := l.length()
	for i in v.chars.size():
		if i == man: continue
		var w: Vector2 = v.run.sim.players[i].vel; var p := v.chars[i].position + Vector3(w.x, 0, w.y) * ahead - from; p.y = 0.0; var along := p.dot(l) / far
		if along > 0.2 and absf(p.cross(l / far).y) < along * 0.75 + 0.3: sum += clampf(far / along - 1.0, 0.0, 1.5)
	return sum
## How many of the people round the pitch are behind him in the picture.
func _people(v: FbView, from: Vector3, to: Vector3) -> float:
	var n := 0.0; var l := Vector2(to.x - from.x, to.z - from.z).normalized(); var st: Node = v.get_tree().get_first_node_in_group("stage") if v.is_inside_tree() else null; if st == null or not "spots" in st: return 0.0
	for p: Vector3 in st.spots: var o := Vector2(p.x - from.x, p.z - from.z); if o.length() < 26.0 and o.normalized().dot(l) > 0.88: n += minf(8.0 / o.length(), 1.0)          # the near ones are people, the far ones dots
	return n
func _cheer(v: FbView, dt: float) -> void:
	if man < 0: return
	# as near as he fits in from his feet to his head or his raised hands: out at once when he throws them up, in again without haste
	var c := v.chars[man].position; var g: Array = v.anims[man].gp; var high := clampf(maxf(g[4].y + 0.24, maxf(g[8].y, g[12].y) + 0.15), 1.55, 3.6); tall = lerpf(tall, high, 1.0 - exp(-dt * (16.0 if high > tall else 4.0))); var room := maxf(tall, high)
	aim = aim.lerp(Vector3(c.x, (room + OVER_HIM - UNDER_HIM) * 0.5, c.z), 1.0 - exp(-dt * 12.0)); var k := clampf((t - NET - AGAIN) / 1.5, 0.0, 1.0)          # who leaps takes the picture up with him
	# somebody is about to walk in between: a few steps round the man, to the side that is free
	var e := eye.lerp(eye_to, k); var o := e - Vector3(c.x, 0, c.z); var here := _way(v, c, o, swing); var want := 0.0
	if here > 0.05:
		var l := maxf(_way(v, c, o, swing - 0.15), _way(v, c, o, swing - 0.30)); var r := maxf(_way(v, c, o, swing + 0.15), _way(v, c, o, swing + 0.30)); if minf(l, r) < here - 0.05:          # not past one man to get away from another
			want = -0.75 if l < r else 0.75
	swing_v = move_toward(swing_v, want, dt * 3.5); swing = clampf(swing + swing_v * dt, -0.9, 0.9); var from := Vector3(c.x, 0, c.z) + o.rotated(Vector3.UP, swing)
	_place(v, from, aim, minf(rad_to_deg(2.0 * atan((room + UNDER_HIM + OVER_HIM) * 0.5 / maxf(from.distance_to(aim), 1.0))), fov + 6.0))
## How much is in the way from there, now and in the next half second. INF: outside.
func _way(v: FbView, c: Vector3, o: Vector3, turn: float) -> float:
	var q := Vector3(c.x, 0, c.z) + o.rotated(Vector3.UP, turn); if absf(q.x) > FbPitch.HALF_L - 0.35: return INF
	c = Vector3(c.x, 0, c.z) + CHEST; return _blocked(v, q, c, INF, man) + _blocked(v, q, c, INF, man, 0.25) + _blocked(v, q, c, INF, man, 0.5)
func _place(v: FbView, e: Vector3, at: Vector3, f: float) -> void: v.cam.fov = f; v.cam.look_at_from_position(e, at)
