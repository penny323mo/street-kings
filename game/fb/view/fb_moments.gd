class_name FbMoments
extends RefCounted
## The great moments of a match as pictures one remembers (CR-060). After a goal: the ball in the net from the match camera, the last touch again from behind the shooter and with the ball into the net, then the man who did it with the people behind him.
## The match goes on underneath as it does without them. Three seconds of real time at most, whatever slows the picture down, and a tap ends them.
enum S { NONE, NET, TOUCH, CHEER, REEL }
const NET := 0.34                            # s that the match camera has first
const AGAIN := 1.00                          # s for the last touch; a ball that rolled for long before it was in gets up to LONG, so that the touch is still in it
const LONG := 1.25
const BEFORE := 0.16; const AFTER := 0.30    # s of the match before the touch and after the line that it shows
## What is done in the air or behind the back begins long before the ball is touched: s before the touch that the replay begins, a little slower, so that one sees him do it (CR-162). By the names of KINDS.
const TRICK := {"bicycle": 0.52, "header": 0.36, "volley": 0.32, "heel": 0.26}
const CALM := 0.80                           # how fast that part is shown
const RECENT := 1.20                         # s: from there to the goal line at most, or there is no time for both
const TRICKY := 1.40                         # s that such a replay may last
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
var calm := 1.0                              # the speed up to the touch
var trick := false                           # it begins with him, not with the ball: the camera looks at the whole man
const MIDDLE := 1.25                         # m: his middle while he is in the air
var long := AGAIN                            # s that this replay lasts
var swing := 0.0; var swing_v := 0.0         # rad: how far the camera has gone round him since, because somebody walked into the picture
var eye := Vector3.ZERO; var aim := Vector3.ZERO; var fov := 40.0
var eye_to := Vector3.ZERO; var look_to := Vector3.ZERO
var cuts := 0                                # for tests
# ---- every goal as it was drawn, to look at again when the match is over (CR-129)
const GOALS := 12                            # so many are kept
const LEAD := 1.3                            # s of the match before the touch, if the tape goes back that far
const REST := 0.45                           # s of the match after the line
const BARS := 1.17                           # the page has a bar above and one below: as much wider, so that nobody loses his head to them
const CLOSE := 1.0                           # m
const NEAR := 2.0                            # m: the same for the replay after a goal, which has no time for a back that goes by (CR-162)
const STAY := 0.55                           # s that the last picture stands
var reel: Array[Dictionary] = []             # {tape, touch, line, man, team, score, k: what it was, v: how good}
var kept: Dictionary = {}                    # the one that is still being drawn
var last_shot := {}                          # {id, kind, far, at}; nothing once somebody has the ball under control again
var mine: FbTape = null                      # the tape of the match while one of the kept ones is shown
var ended: Callable                          # called when it has been shown
var heard: Callable                          # hears what happens to the ball in it
var fired := 0

static func time(sim: FbSim, a: float) -> float: return (sim.tick - 1 + a) * FbPitch.TICK
func event(e: Dictionary, sim: FbSim) -> void:
	var at := sim.tick * FbPitch.TICK - FbPitch.TICK; var id: int = e.get("id", -1)
	if e.type == "SHOT" and id >= 0: last_shot = {"id": id, "kind": int(e.kind), "at": at, "far": sim.players[id].pos.distance_to(Vector2(FbPitch.HALF_L * signf((e.dir as Vector3).x), 0.0))}
	elif e.type == "PASS" or e.type == "TRAP": last_shot = {}
	match e.type as String:
		"SHOT", "PASS", "TOUCH", "TRAP", "SKILL", "BLOCK": if s == S.NONE and id >= 0: touch_t = at
		"NET", "POST", "BAR": tape.hits.append([at, e.duplicate()])
		"GOAL": if on and not sim.free: s = S.NET; t = 0.0; long = AGAIN; line_t = at; cuts = 0; man = id if not e.get("own", false) else _friend(sim, int(e.team)); kept = _what(e, sim)
## An own goal has no hero: the nearest of those who are glad.
func _friend(sim: FbSim, team: int) -> int:
	var best := -1
	for p in sim.players: if p.team == team and (best < 0 or p.pos.distance_to(Vector2(sim.ball.pos.x, sim.ball.pos.z)) < sim.players[best].pos.distance_to(Vector2(sim.ball.pos.x, sim.ball.pos.z))): best = p.id
	return best
func can_skip() -> bool: return s != S.NONE and s != S.REEL and t > FREE
## True while the picture is not that of the match camera: names, arrows and buttons have nothing to say then.
func away() -> bool: return s == S.TOUCH or s == S.CHEER or s == S.REEL

## One picture, after everything of the match has been drawn. dt: real time. Back comes whether the moment is over by the clock.
func step(v: FbView, sim: FbSim, dt: float) -> bool:
	if s == S.NONE: return false
	t += dt
	if s == S.REEL: _show(v, dt); return false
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
	_keep_on(); kept = {}
	if mine != null:
		tape = mine; mine = null; ended = Callable(); men.clear()
	_all_seen(v)
	var cut_ := away(); s = S.NONE; v.fx.visible = true
	if cut_: v.cam.fov = FbCamera.FOV; v.cam.cut(v.run.ball_at(1.0)); v._camera(v.run.sim, v.run.ball_at(1.0), 0.001)

func _all_seen(v: FbView) -> void: for c in v.chars: c.visible = true

# ---------------------------------------------------------------- the last touch
func _again(v: FbView) -> void:
	_keep(); men.clear(); till = line_t + AFTER; var lead: float = TRICK.get(kept.get("k", ""), 0.0) if kept.get("trick", false) else 0.0; var a := maxf(touch_t - maxf(lead, BEFORE), tape.from())
	trick = lead > 0.0 and a < touch_t
	if trick: calm = CALM; var up_ := (touch_t - a) / calm; long = clampf(up_ + (till - touch_t) / 1.45, AGAIN, TRICKY); speed = clampf((till - touch_t) / maxf(long - up_, 0.1), 0.60, 1.80); now = a          # first he, then the ball
	else: long = clampf((till - a) / 1.45, AGAIN, LONG); speed = clampf((till - a) / long, 0.60, 1.45); calm = speed; now = maxf(a, till - long * speed)
	if tape.shots.size() < 8 or till - now < 0.2: _to_cheer(v); return
	s = S.TOUCH; cuts += 1; _stand(v); if trick: aim.y = minf(aim.y, MIDDLE); fov = 45.0
## Where the camera stands for the touch, and where it arrives with the ball.
func _stand(v: FbView) -> void:
	fired = 0; v.fx.visible = false
	while fired < tape.hits.size() and float(tape.hits[fired][0]) < now: fired += 1
	var bodies := tape.bodies(touch_t, man); var b := tape.ball(maxf(touch_t, now)); var end := tape.ball(line_t); var d := end - b; d.y = 0.0; d = d.normalized() if d.length() > 0.3 else Vector3(signf(end.x), 0, 0); var r := d.cross(Vector3.UP); var best := INF
	for place: Vector2 in [Vector2(3.3, 0.95), Vector2(3.3, -0.95), Vector2(3.3, 1.7), Vector2(3.3, -1.7), Vector2(2.4, 2.6), Vector2(2.4, -2.6), Vector2(0.9, 3.3), Vector2(0.9, -3.3), Vector2(-0.9, 3.2), Vector2(-0.9, -3.2), Vector2(-2.4, 2.2), Vector2(-2.4, -2.2)]:          # behind him, beside him, and in a crowd before the goal from where the defenders stand
		for up: float in [1.05, 1.75, 2.5, 3.6]:          # the last one looks down into a crowd
			var q := _inside(b - d * place.x + r * place.y); q.y = up; var c := absf(place.y) * 0.10 + (up - 1.05) * 0.25 + _blocked(v, q, b, touch_t, man) * 0.6 + _blocked(v, q, b, touch_t, -1) * 0.6 + _blocked(v, q, b, touch_t - 0.10, man) * 0.6          # the touch is what it is there for: his own back is in the way as well
			for n in 5: var tt := lerpf(now, line_t, n / 4.0); c += _blocked(v, q, tape.ball(tt), tt, man) * 0.5
			if c < best: c += _limbs(q, b, bodies) * 3.0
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
	pace = calm if now < touch_t else speed; now += dt * pace; if now >= till: _to_cheer(v); return
	_put(v, dt)
func _put(v: FbView, dt: float) -> void:
	tape.put(now, v.chars); var b := tape.ball(now); var q := tape._at(now); v.marks.begin(); v.shadows(tape.hips(now), b); v.marks.end(); v.ball.step(b, q[0][2], q[0][3], dt * pace); v.ball_at = b
	while fired < tape.hits.size() and float(tape.hits[fired][0]) <= now: v.get_tree().call_group("stage", "event", tape.hits[fired][1], -1); fired += 1
	if now >= line_t and not v.fx.visible: v.fx.visible = true; if v.fx.on: v.fx.goal(b, v.goal_team, true)
	var k := smoothstep(touch_t, line_t + 0.10, now); var e := eye.lerp(eye_to, k); var at := aim.lerp(look_to, k).lerp(b + Vector3(0, 0.25, 0), (0.30 if not trick else lerpf(0.10, 0.30, smoothstep(touch_t, touch_t + 0.15, now))) if s != S.REEL else maxf(0.30, 0.85 * (1.0 - smoothstep(touch_t - 0.55, touch_t - 0.05, now)))); _place(v, e, at, lerpf(fov, 40.0, k) * (BARS if s == S.REEL else 1.0))
	for c in v.chars: c.visible = Vector2(c.position.x - e.x, c.position.z - e.z).length() > (CLOSE if s == S.REEL else NEAR)          # the camera goes past him, not through his leg

# ---------------------------------------------------------------- once more, when the match is over (CR-129)
const KINDS := {FbPlayer.Act.BICYCLE: ["bicycle", 6.0], FbPlayer.Act.VOLLEY: ["volley", 4.5], FbPlayer.Act.HEADER: ["header", 4.5], FbPlayer.Act.BACKHEEL: ["heel", 4.5], FbPlayer.Act.CHIP: ["chip", 4.0]}
const FAR := 9.0                             # m from the goal: a long shot
func _what(e: Dictionary, sim: FbSim) -> Dictionary:
	var k := "goal"; var w := 1.5; var how: int = last_shot.get("kind", -1) if last_shot.get("id", -1) == man else -1
	if e.get("own", false): k = "own"; w = 0.5
	elif KINDS.has(how): k = KINDS[how][0]; w = KINDS[how][1]
	elif how >= 0 and float(last_shot.far) > FAR: k = "far"; w = 3.5
	elif int(e.get("assist", -1)) >= 0: k = "assist"; w = 2.0
	var seen := TRICK.has(k) and line_t - float(last_shot.at) < RECENT          # off a leg or the boards on its way: he is what one wants to see, not that
	if seen: touch_t = float(last_shot.at)
	if man == 0: w += 1.5
	last_shot = {}; return {"k": k, "v": w, "man": man, "who": int(e.get("id", man)), "team": int(e.team), "score": sim.score.duplicate(), "touch": touch_t, "line": line_t, "trick": seen}
## The pictures up to now are put aside; those that follow come after them, until the match goes on.
func _keep() -> void:
	if kept.is_empty() or kept.has("tape") or tape.shots.size() < 8: return
	var c := FbTape.new(); c.shots = tape.shots.duplicate(); c.hits = tape.hits.duplicate(); c.rests = tape.rests; c.holes = true; kept["tape"] = c; reel.append(kept)
	if reel.size() > GOALS: reel.remove_at(0)
func _keep_on() -> void:
	if not kept.has("tape") or mine != null: return
	var c: FbTape = kept.tape; var end := float(kept.line) + REST + 0.03
	for x: Array in tape.shots: if float(x[0]) > float(c.shots[-1][0]) and float(x[0]) <= end: c.shots.append(x)
	for x: Array in tape.hits: if float(x[0]) > (float(c.hits[-1][0]) if c.hits.size() else -1.0) and float(x[0]) <= end: c.hits.append(x)
	c.holes = true
## The best of them in the order in which they fell. The one that decided the match is always among them.
func best(sim: FbSim, n := 3) -> Array[Dictionary]:
	var l := reel.duplicate(); var out: Array[Dictionary] = []
	if l.size() and sim.phase == FbSim.Phase.OVER: var z: Dictionary = l[-1]; var up := int(z.score[z.team]); var them := int(z.score[1 - int(z.team)]); z["win"] = int(z.team) == sim.winner and up > them and (up - 1 <= them or sim.target > 0 and up >= sim.target)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.v) + 9.0 * float(a.get("win", false)) > float(b.v) + 9.0 * float(b.get("win", false)))
	for g: Dictionary in l.slice(0, n): out.append(g)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.line) < float(b.line)); return out
func play(v: FbView, g: Dictionary, then: Callable) -> void:
	if mine == null: mine = tape
	tape = g.tape; touch_t = g.touch; line_t = g.line; man = g.man; ended = then; men.clear(); t = 0.0; s = S.REEL; v.goal_team = g.team
	till = minf(line_t + REST, float(tape.shots[-1][0])); now = maxf(touch_t - LEAD, tape.from()); speed = 0.6; _stand(v)
	while fired < tape.hits.size() and float(tape.hits[fired][0]) < now: fired += 1
func _show(v: FbView, dt: float) -> void:
	var was := now; pace = 1.0 if now < touch_t - 0.20 else 0.45 if now < touch_t + 0.22 else 0.85 if now < line_t - 0.10 else 0.50
	now = minf(now + dt * pace, till); speed = pace; var f := fired; _put(v, dt)
	if heard.is_valid():
		while f < fired: heard.call(tape.hits[f][1]); f += 1
		if was < line_t and now >= line_t: heard.call({"type": "GOAL"})
		if was < touch_t and now >= touch_t: heard.call({"type": "SHOT", "power": 0.6})
	if now >= till and t > 0.0:
		stay += dt
		if stay > STAY: stay = 0.0; var then := ended; ended = Callable(); if then.is_valid(): then.call_deferred()
var stay := 0.0
var pace := 1.0                              # how fast it runs just now

# ---------------------------------------------------------------- the man who did it
const CHEST := Vector3(0, 1.2, 0)
const UNDER_HIM := 0.28; const OVER_HIM := 0.38     # m of room under his feet and over his head: the score stands up there
var tall := 2.4                              # m: up to where he reaches now
func _to_cheer(v: FbView) -> void:
	_keep_on(); _all_seen(v); s = S.CHEER; cuts += 1; v.fx.visible = true; v.fx.day(); swing = 0.0; swing_v = 0.0; if man < 0: return
	var c := v.chars[man].position; var f: float = v.anims[man].face_now; var best := INF
	for far: float in [4.3, 3.5, 2.7, 6.4]:          # the third with those who come to him behind the camera; the last through a long lens, for a crowd on the goal line: from further off nobody is bigger than he is
		for up: float in [0.85, 1.45, 2.5, 3.3]:          # the last two look over those who stand round him on the goal line
			for m in 17:          # places round him, to the left and to the right by turns, as far as a view from the side and, when all the others are on the other one, a little further: who cheers towards the corner has the boards before him
				var turn := ((m + 1) / 2) * (0.28 if m % 2 == 0 else -0.28); var q := c + Vector3(sin(f + turn), 0, cos(f + turn)) * far; if absf(q.x) > FbPitch.HALF_L - 0.4 or far > 5.0 and absf(q.z) > FbPitch.HALF_W - 0.4: continue
				q.y = up; var cost := absf(turn) * 0.30 + maxf(absf(turn) - 2.0, 0.0) * 1.5 + (up - 0.85) * 0.35 + (maxf(4.3 - far, 0.0) * 0.22 if far < 5.0 else 0.20) - minf(_people(v, q, c), 9.0) * 0.09
				for n in 4: cost += _blocked(v, q, c + CHEST, INF, man, n * 0.4) * (0.6 if n == 0 else 0.3) + _bigger(v, q, c, n * 0.4) * 0.80 * (1.0 - 0.6 * smoothstep(1.5, 3.0, up))          # those who walk back to the middle cross the picture later
				if cost < best: best = cost; eye = q; fov = 29.0 if far > 5.0 else 41.0 if far > 4.0 else 49.0 if far > 3.0 else 56.0          # room for two raised hands
	eye_to = eye + (Vector3(c.x, eye.y, c.z) - eye).normalized() * (0.55 if fov < 50.0 else 0.15); aim = Vector3(c.x, 1.17, c.z); tall = 2.4
## Others who stand nearer to the camera than he does are bigger than he is in his own picture.
func _bigger(v: FbView, from: Vector3, to: Vector3, ahead: float) -> float:
	var sum := 0.0; var l := to - from; l.y = 0.0; var far := l.length()
	for i in v.chars.size():
		if i == man: continue
		var w: Vector2 = v.run.sim.players[i].vel; var p := v.chars[i].position + Vector3(w.x, 0, w.y) * ahead - from; p.y = 0.0; var along := p.dot(l) / far
		if along > 0.2 and absf(p.cross(l / far).y) < along * 0.75 + 0.3 and along < far * 0.9: sum += 0.2 + clampf(far / along - 1.0, 0.0, 1.5)          # however little nearer: it is his picture (more of them stand round him since there are crosses, CR-204)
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
	c = Vector3(c.x, 0, c.z) + CHEST; return _blocked(v, q, c, INF, man) + _blocked(v, q, c, INF, man, 0.25) + _blocked(v, q, c, INF, man, 0.5) + (_bigger(v, q, c, 0.0) + _bigger(v, q, c, 0.5)) * 0.4
func _place(v: FbView, e: Vector3, at: Vector3, f: float) -> void: v.cam.fov = f; v.cam.look_at_from_position(e, at)
