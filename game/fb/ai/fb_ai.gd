class_name FbAI
extends RefCounted
## Fills the FbIntent of every player who is not human. A level changes what he notices, how soon, how well he weighs it and how clean his timing is, never his legs or his ratings.
## Nobody in here reads the input of a player: only what can be seen on the pitch (places, speeds, the ball, a leg that swings back).
const A := FbPlayer.Act
const K := FbIntent.PassKind
## react: ticks until he has noticed who has the ball; think: ticks between two decisions of the man on the ball; err: metres he misjudges places; temp: how often a worse idea wins;
## bite: tackles at the wrong moment, a second; read: share of the good moments he sees; late: chance that he is slow to track back
const LEVELS := [
	{"react": 34, "think": 34, "err": 0.90, "temp": 0.110, "bite": 0.60, "read": 0.18, "run": 0.35, "one": 0.05},
	{"react": 26, "think": 26, "err": 0.60, "temp": 0.075, "bite": 0.40, "read": 0.35, "run": 0.55, "one": 0.15},
	{"react": 20, "think": 19, "err": 0.38, "temp": 0.048, "bite": 0.25, "read": 0.55, "run": 0.75, "one": 0.35},
	{"react": 15, "think": 14, "err": 0.20, "temp": 0.028, "bite": 0.14, "read": 0.75, "run": 0.90, "one": 0.60},
	{"react": 12, "think": 10, "err": 0.10, "temp": 0.014, "bite": 0.07, "read": 0.92, "run": 1.00, "one": 0.85}]

class Mind:
	var id := 0
	var level := 2
	var L: Dictionary
	var next := 0                            # tick of the next decision
	var plan := {"k": "none"}
	var goal := Vector2.ZERO
	var goal_to := 0
	var fast := false
	var sees := -1                           # the side he believes has the ball
	var sees_at := 0
	var err := Vector2.ZERO
	var err_to := 0
	var tackled := -999
	var gave := -999                         # tick of his last pass: he runs on after it
	var why := []                            # the options of his last decision, for the development view

var rng := RandomNumberGenerator.new()
var minds: Array[Mind] = []
var roles := [{}, {}]                        # per team: id -> role: ball, press, lane, last, run, back
var side := -1                               # who has the ball: 0, 1 or -1 (nobody)
var side_at := 0
var times := {}                              # id -> ticks he needs to get to the ball

func setup(m: FbSim, levels: Array, seed_: int) -> void:
	rng.seed = seed_; minds.clear()
	for p in m.players:
		var q := Mind.new(); q.id = p.id; q.level = clampi(levels[p.id] if p.id < levels.size() else 2, 0, LEVELS.size() - 1); q.L = LEVELS[q.level]; q.next = p.id * 3; q.goal = p.pos; minds.append(q)

func think(m: FbSim, intents: Array, skip := []) -> void:
	if m.phase != FbSim.Phase.LIVE:
		for q in minds: if not q.id in skip: intents[q.id].clear(); q.plan = {"k": "none"}
		side = -1; return
	_read(m)
	for q in minds:
		var p := m.players[q.id]
		if q.id in skip: continue
		var it: FbIntent = intents[q.id]; it.clear()
		if q.sees != side and m.tick - side_at >= q.L.react: q.sees = side; q.next = mini(q.next, m.tick); q.goal_to = 0
		if m.tick > q.err_to: q.err = Vector2(rng.randfn(), rng.randfn()) * q.L.err; q.err_to = m.tick + rng.randi_range(40, 90)
		if p.out > 0: _go(p, it, Vector2(clampf(p.pos.x, -9.0, 9.0), signf(p.pos.y + 0.01) * 6.9), 0.5, false); continue
		if p.act in [A.FALL, A.GETUP, A.STUMBLE, A.SLIDE]: continue
		if m.owner == p.id: FbAttack.ball(self, m, q, p, it)
		elif m.owner < 0 and _mine(m, p): FbAttack.meet(self, m, q, p, it)
		elif q.sees == p.team: FbAttack.support(self, m, q, p, it)
		else: FbDefence.play(self, m, q, p, it)

## What can be seen by everybody: who has the ball, how long each man needs to it, and from that the jobs.
func _read(m: FbSim) -> void:
	var s := -1
	if m.owner >= 0: s = m.players[m.owner].team
	elif not m.passing.is_empty(): s = m.players[m.passing.by].team
	if s != side: side = s; side_at = m.tick
	if m.tick % 6 != 0 and not times.is_empty(): return
	times.clear()
	for p in m.players: times[p.id] = ticks_to_ball(m, p)
	for t in 2: _jobs(m, t)

static func ticks_to_ball(m: FbSim, p: FbPlayer) -> int:
	if p.out > 0 or p.act in [A.FALL, A.GETUP, A.SLIDE]: return 200
	for k in range(0, 100, 5):
		var b := m.ball_at(m.tick + k); if b.y > 1.3: continue
		var s := (k + 1) * FbPitch.TICK; var far := (Vector2(b.x, b.z) - p.pos - p.vel * minf(s, 0.5) * 0.7).length()
		if far < 0.55 + minf(0.42 * p.acc * s * s, p.vmax * 0.92 * s): return k
	return 120

func _jobs(m: FbSim, t: int) -> void:
	var men := m.players.filter(func(p: FbPlayer) -> bool: return p.team == t and p.out <= 0); var old: Dictionary = roles[t]; var out := {}
	if men.is_empty(): roles[t] = out; return
	var own := FbPitch.own(t); var first: FbPlayer = null; var best := INF
	for p: FbPlayer in men:
		var c := float(times[p.id]) - (9.0 if old.get(p.id, "") in ["press", "ball"] else 0.0) - 5.0 * float(p.data.fb.ai.press) * float(side != t)
		if side != t: c += 10.0 * clampf(p.pos.distance_to(own) - m.ball.flat().distance_to(own), 0.0, 3.0) / 3.0          # better the one who stands between the ball and the goal
		if m.owner == p.id: c = -100.0
		if c < best: best = c; first = p
	out[first.id] = "ball" if side == t else "press"
	var rest := men.filter(func(p: FbPlayer) -> bool: return p != first)
	if side == t:                                             # one goes, one stays behind the ball
		rest.sort_custom(func(a: FbPlayer, b: FbPlayer) -> bool: return _ahead(a, old) > _ahead(b, old))
		for i in rest.size(): out[rest[i].id] = "run" if i == 0 and rest.size() > 1 else "back"
	else:
		rest.sort_custom(func(a: FbPlayer, b: FbPlayer) -> bool: return a.pos.distance_to(own) - (1.2 if old.get(a.id, "") == "last" else 0.0) < b.pos.distance_to(own) - (1.2 if old.get(b.id, "") == "last" else 0.0))
		for i in rest.size(): out[rest[i].id] = "last" if i == 0 else "lane"
	roles[t] = out
func _ahead(p: FbPlayer, old: Dictionary) -> float: return p.pos.x * FbPitch.ahead(p.team) + 3.0 * float(p.data.fb.ai.run) + (2.0 if old.get(p.id, "") == "run" else 0.0) - 1.5 * p.tired()

## Is this free ball his to get? One of each side goes, and the man a pass is meant for.
func _mine(m: FbSim, p: FbPlayer) -> bool:
	if not m.passing.is_empty() and m.players[m.passing.by].team == p.team and m.passing.to >= 0: return m.passing.to == p.id
	return roles[p.team].get(p.id, "") in ["ball", "press"]

# ---- judging places ----
## 0..1: what the ball is worth at a place for a team: near the goal and in front of it.
static func value(team: int, at: Vector2) -> float:
	var d := FbPitch.goal(team) - at; var l := d.length(); var front := absf(d.x) / maxf(l, 0.1)
	return 0.04 + 0.50 * exp(-maxf(l - 2.0, 0.0) / 4.6) * lerpf(0.35, 1.0, front)
static func room(m: FbSim, team: int, at: Vector2) -> float:          # metres to the nearest opponent of that team
	var best := 9.0
	for o in m.players: if o.team != team and o.out <= 0 and o.act != A.FALL: best = minf(best, o.pos.distance_to(at))
	return best
## Chance of a shot from here, and where to aim: the widest gap between posts and bodies, against how much his shots stray.
static func chance(m: FbSim, p: FbPlayer, at: Vector2, power := 0.6, eye := Vector2.ZERO) -> Dictionary:
	var g := FbPitch.goal_x(p.team); var x := absf(g - at.x); if x < 0.4: return {"p": 0.0, "aim": Vector2(g, 0)}
	var sk: float = p.r.finishing * 0.6 + p.r.shooting * 0.4; var l0 := at.distance_to(Vector2(g, 0)); var near := room(m, p.team, at)
	var sd := deg_to_rad(lerpf(4.8, 1.5, sk) * (1.0 + 0.7 * clampf((2.1 - near) / 1.4, 0.0, 1.0)) * (1.25 + maxf(power - 0.75, 0.0) * 1.3)); var v := lerpf(12.0, lerpf(20.0, 29.0, p.r.shooting), power) * 0.93
	var best := {"p": 0.0, "aim": Vector2(g, 0)}; var s := signf(g)
	for i in 7:
		var z := lerpf(-1.05, 1.05, i / 6.0); var to := Vector2(g, z); var d := to - at; var l := d.length(); var a := (Vector2(g, -FbPitch.GOAL_W * 0.5 + 0.12) - at).angle_to(d) * s; var b := d.angle_to(Vector2(g, FbPitch.GOAL_W * 0.5 - 0.12) - at) * s
		var gap := minf(absf(a), absf(b)); var q := 1.0
		for o in m.players:
			if o.team == p.team or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
			var e := o.pos + eye - at; var on := e.dot(d) / l; if on < 0.35 or on > l + 0.2: continue
			var off := absf(e.cross(d) / l) - 0.30 - minf(1.1 * maxf(on / v - 0.10, 0.0) * 4.0, 0.5); q *= clampf(0.5 + off / maxf(sd * on, 0.05) * 0.42, 0.04, 1.0)
		var hit := clampf(gap / sd * 0.62, 0.0, 1.0); hit = hit * (2.0 - hit); var c := hit * q * clampf(1.15 - l0 / 26.0, 0.2, 1.0)
		if c > best.p: best = {"p": c, "aim": to}
	return best

# ---- legs ----
## Runs to a place and is slow when he gets there.
func _go(p: FbPlayer, it: FbIntent, to: Vector2, near := 0.3, fast := false) -> void:
	var d := to - p.pos; var l := d.length()
	if l < near: it.move = Vector2.ZERO; return
	it.move = d / l * clampf((l - near * 0.5) / 0.9, 0.25, 1.0); it.sprint = fast and l > 1.2 and p.stamina > 0.10
## No nearer than the rules allow while the other side has a kick-off or a free ball.
static func keep_off(m: FbSim, p: FbPlayer, to: Vector2) -> Vector2:
	if m.circle == 1 - p.team or m.only == 1 - p.team: var d := to - m.ball.flat(); if d.length() < FbPitch.CIRCLE + 0.2: return m.ball.flat() + (d if d.length() > 0.1 else FbPitch.own(p.team) - m.ball.flat()).normalized() * (FbPitch.CIRCLE + 0.3)
	return to
