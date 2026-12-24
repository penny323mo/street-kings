class_name FbMoments
extends RefCounted
## The great moments of a match as pictures one remembers (CR-059). After a goal: the ball in the net from the match camera, the last touch again from behind the shooter and with the ball into the net, then the man who did it with the people behind him.
## The match goes on underneath as it does without them. Three seconds of real time at most, whatever slows the picture down, and a tap ends them.
enum S { NONE, NET, TOUCH, CHEER }
const NET := 0.34                            # s that the match camera has first
const AGAIN := 1.00                          # s for the last touch, at most
const BEFORE := 0.16; const AFTER := 0.30    # s of the match before the touch and after the line that it shows
const MOST := 2.92                           # s from the line to the next kick-off
const FREE := 0.35                           # s: a tap before that was meant for the ball
var on := true
var s: int = S.NONE
var t := 0.0                                 # s of real time since the ball was over the line
var tape := FbTape.new()
var touch_t := 0.0                           # time of the match of the last touch, and of the line
var line_t := 0.0
var man := -1                                # who is celebrated
var now := 0.0                               # time of the match that the replay shows
var till := 0.0
var speed := 1.0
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
		"GOAL": if on: s = S.NET; t = 0.0; line_t = at; cuts = 0; man = id if not e.get("own", false) else _friend(sim, int(e.team))
		"KICKOFF", "GAME_OVER": s = S.NONE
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
	if t >= MOST or s == S.CHEER and t > NET + AGAIN + 0.6 and man >= 0 and _done(v): return true
	if s == S.NET and t >= NET: _again(v)
	if s == S.TOUCH: _touch(v, dt)
	if s == S.CHEER: _cheer(v, dt)
	return false
## He has shown what he had to show: a little longer, then the match goes on.
func _done(v: FbView) -> bool:
	var a := v.anims[man]; if a.cheered and not a.plan.on: return true
	return a.cheered and a.now > a.plan.end - 0.12
func leave(v: FbView) -> void:
	var cut_ := away(); s = S.NONE; v.fx.visible = true
	if cut_: v.cam.fov = FbCamera.FOV; v.cam.cut(v.run.ball_at(1.0)); v._camera(v.run.sim, v.run.ball_at(1.0), 0.001)

# ---------------------------------------------------------------- the last touch
func _again(v: FbView) -> void:
	till = line_t + AFTER; var a := maxf(touch_t - BEFORE, tape.from()); speed = clampf((till - a) / AGAIN, 0.60, 1.45); now = maxf(a, till - AGAIN * speed)
	if tape.shots.size() < 8 or till - now < 0.2: _to_cheer(v); return
	s = S.TOUCH; cuts += 1; fired = 0; v.fx.visible = false
	while fired < tape.hits.size() and float(tape.hits[fired][0]) < now: fired += 1
	var b := tape.ball(maxf(touch_t, now)); var end := tape.ball(line_t); var d := end - b; d.y = 0.0; d = d.normalized() if d.length() > 0.3 else Vector3(signf(end.x), 0, 0); var r := d.cross(Vector3.UP); var best := INF
	for side: float in [0.95, -0.95, 1.7, -1.7]:
		for up: float in [1.05, 1.75]:
			var q := _inside(b - d * 3.3 + r * side); q.y = up; var c := absf(side) * 0.10 + (up - 1.05) * 0.25
			for n in 5: var tt := lerpf(now, line_t, n / 4.0); c += _blocked(v, q, tape.ball(tt), tt, man) * 0.5
			if c < best: best = c; eye = q
	# and where it arrives: before the goal with nobody in the way when the ball lies in the net
	var goal := Vector3(signf(end.x) * FbPitch.HALF_L, 0.95, end.z * 0.5); var real := maxf((line_t + 0.10 - touch_t) / speed, 0.15); best = INF; look_to = goal; aim = b.lerp(goal, 0.30) + Vector3(0, 0.35, 0); fov = 42.0
	for side: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]:
		for up: float in [1.2, 1.9]:
			var q := _inside(goal - Vector3(signf(end.x) * 4.3, 0, -side)); q.y = up; var c := absf(side) * 0.08 + (up - 1.2) * 0.3 + maxf(q.distance_to(eye) / real - 14.0, 0.0) * 0.25
			for n in 3: c += _blocked(v, q, goal, lerpf(line_t, till, n / 2.0), -1) * 0.7
			for n in 3: var m := eye.lerp(q, 0.25 + n * 0.25); if _near(m, lerpf(touch_t, line_t, 0.35 + n * 0.25)) < 0.9: c += 1.0          # nor does it go through anybody
			if c < best: best = c; eye_to = q
func _near(p: Vector3, tt: float) -> float:
	var d := INF; for i in (tape.shots[0][4] as Array).size(): var o := tape.place(tt, i) - p; d = minf(d, Vector2(o.x, o.z).length())
	return d
static func _inside(p: Vector3) -> Vector3: return Vector3(clampf(p.x, -FbPitch.HALF_L + 0.5, FbPitch.HALF_L - 0.5), p.y, clampf(p.z, -FbPitch.HALF_W + 0.4, FbPitch.HALF_W + 2.0))
## How much somebody stands between the camera and what it looks at, at that time of the replay: 0 to about 1 for every one of them. INF for t: now.
func _blocked(v: FbView, from: Vector3, to: Vector3, tt: float, but: int) -> float:
	var sum := 0.0; var l := to - from; l.y = 0.0; var far := l.length(); if far < 0.1: return 0.0
	for i in v.chars.size():
		var p := (tape.place(tt, i) if tt != INF else v.chars[i].position) - from; p.y = 0.0; var along := p.dot(l) / far
		if p.length() < 1.3: sum += 1.5
		if i != but and along > 0.0 and along < far - 0.3: sum += 1.0 - smoothstep(0.25, 0.65, absf(p.cross(l / far).y))
	return sum
func _touch(v: FbView, dt: float) -> void:
	now += dt * speed; if now >= till: _to_cheer(v); return
	tape.put(now, v.chars); var b := tape.ball(now); var q := tape._at(now); v.marks.begin(); v.shadows(tape.hips(now), b); v.marks.end(); v.ball.step(b, q[0][2], q[0][3], dt * speed); v.ball_at = b
	while fired < tape.hits.size() and float(tape.hits[fired][0]) <= now: v.get_tree().call_group("stage", "event", tape.hits[fired][1]); fired += 1
	if now >= line_t and not v.fx.visible: v.fx.visible = true; if v.fx.on: v.fx.goal(b, v.goal_team)
	var k := smoothstep(touch_t, line_t + 0.10, now); var e := eye.lerp(eye_to, k); var at := aim.lerp(look_to, k).lerp(b + Vector3(0, 0.25, 0), 0.30); _place(v, e, at, lerpf(fov, 40.0, k))

# ---------------------------------------------------------------- the man who did it
func _to_cheer(v: FbView) -> void:
	s = S.CHEER; cuts += 1; v.fx.visible = true; if man < 0: return
	var c := v.chars[man].position; var f: float = v.anims[man].face_now; var best := INF
	for turn: float in [0.0, 0.40, -0.40, 0.80, -0.80, 1.15, -1.15]:
		for up: float in [0.85, 1.45]:
			var w := Vector3(sin(f + turn), 0, cos(f + turn)); var q := c + w * 4.3; if absf(q.x) > FbPitch.HALF_L - 0.4: continue
			q.y = up; var cost := absf(turn) * 0.30 + (up - 0.85) * 0.35 + _blocked(v, q, c, INF, man) * 1.2 - minf(_people(v, q, c), 9.0) * 0.09
			if cost < best: best = cost; eye = q
	eye_to = eye + (Vector3(c.x, eye.y, c.z) - eye).normalized() * 0.55; aim = Vector3(c.x, 1.02, c.z); fov = 37.0
## How many of the people round the pitch are behind him in the picture.
func _people(v: FbView, from: Vector3, to: Vector3) -> float:
	var n := 0.0; var l := Vector2(to.x - from.x, to.z - from.z).normalized(); var st: Node = v.get_tree().get_first_node_in_group("stage") if v.is_inside_tree() else null; if st == null or not "spots" in st: return 0.0
	for p: Vector3 in st.spots: var o := Vector2(p.x - from.x, p.z - from.z); if o.length() < 26.0 and o.normalized().dot(l) > 0.88: n += minf(8.0 / o.length(), 1.0)          # the near ones are people, the far ones dots
	return n
func _cheer(v: FbView, dt: float) -> void:
	if man < 0: return
	var c := v.chars[man].position; aim = aim.lerp(Vector3(c.x, maxf(v.anims[man].gp[4].y - 0.55, 1.02), c.z), 1.0 - exp(-dt * 9.0)); var k := clampf((t - NET - AGAIN) / 1.5, 0.0, 1.0)          # who leaps takes the picture up with him
	_place(v, eye.lerp(eye_to, k), aim, fov)
func _place(v: FbView, e: Vector3, at: Vector3, f: float) -> void: v.cam.fov = f; v.cam.look_at_from_position(e, at)
