class_name FbAI
extends RefCounted
## Fills the FbIntent of every player who is not human. A level changes what he notices, how soon, how well he weighs it and how clean his timing is, never his legs or his ratings.
## Nobody in here reads the input of a player: only what can be seen on the pitch (places, speeds, the ball, a leg that swings back).
const A := FbPlayer.Act
const K := FbIntent.PassKind
## react: ticks until he has noticed who has the ball; think: ticks between two decisions of the man on the ball; err: metres he misjudges places; temp: how often a worse idea wins;
## bite: tackles at the wrong moment, a second; read: share of the good moments for a tackle he takes, a tick; space: metres he stands off more than he should; aim: metres his shots are aimed beside the best place;
## chase: a loose ball he can get to in so many ticks is worth a run, also when a friend is nearer; guard: how much the man behind the ball, and the last one, mind the opponent who waits near their goal; back: how hard he runs back when he is beaten; run: chance of a sprint into space; one: chance that he thinks of a first-time ball; trick: and of a skill move; lean: how much he prefers what is a skill of his own just now (CR-142)
const LEVELS := [
	{"react": 39, "think": 40, "err": 1.10, "temp": 0.130, "bite": 0.30, "read": 0.02, "space": 1.30, "chase": 8, "aim": 0.95, "guard": 0.0, "back": 0.70, "run": 0.25, "one": 0.03, "trick": 0.03, "lean": 0.0},
	{"react": 34, "think": 30, "err": 0.75, "temp": 0.085, "bite": 0.25, "read": 0.05, "space": 0.75, "chase": 18, "aim": 0.62, "guard": 0.25, "back": 0.76, "run": 0.45, "one": 0.12, "trick": 0.15, "lean": 0.20},
	{"react": 30, "think": 26, "err": 0.63, "temp": 0.072, "bite": 0.22, "read": 0.08, "space": 0.59, "chase": 23, "aim": 0.38, "guard": 0.37, "back": 0.90, "run": 0.55, "one": 0.32, "trick": 0.22, "lean": 0.40},
	{"react": 23, "think": 14, "err": 0.22, "temp": 0.028, "bite": 0.10, "read": 0.26, "space": 0.10, "chase": 42, "aim": 0.18, "guard": 0.85, "back": 0.95, "run": 0.90, "one": 0.75, "trick": 0.75, "lean": 0.75},
	{"react": 11, "think": 10, "err": 0.10, "temp": 0.012, "bite": 0.05, "read": 0.45, "space": 0.00, "chase": 50, "aim": 0.08, "guard": 1.0, "back": 1.00, "run": 1.00, "one": 0.95, "trick": 1.0, "lean": 1.0}]

class Mind:
	var id := 0
	var air_to := 0                          # he has made up his mind about a ball in the air until then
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
	var told := -1                           # the call he has said no to (FbPlayer.called), and since when he has the ball
	var got := -999
	var had := -999                          # the last tick in which he had it
	var stood := 0                           # ticks for which the man on the ball in front of him has not moved
	var first_to := 0                        # tick before which he does not think of a first-time ball again
	var trick_to := 0                        # tick before which he tries no skill move again: who does one after the other is easy to read
	var bold := false                        # does he take a man on, this time?
	var bold_to := 0
	var gave := -999                         # tick of his last pass: he runs on after it
	var why := []                            # the options of his last decision, for the development view

var human := -1                              # the player a person steers: his team-mates play around him, whatever he does
var rng := RandomNumberGenerator.new()
var minds: Array[Mind] = []
var roles := [{}, {}]                        # per team: id -> role: ball, press, lane, last, run, back
var side := -1                               # who has the ball: 0, 1 or -1 (nobody)
var side_at := 0
var only_passes := false                     # keep-ball in training: nobody shoots (CR-062)
var within := INF                            # m: nobody shoots from further away; the defending exercise (CR-216)
var free_at: Array[int] = []                 # id -> the last tick at which an opponent stood near him
var times := {}                              # id -> ticks he needs to get to the ball

func setup(m: FbSim, levels: Array, seed_: int) -> void:
	free_at.clear()
	rng.seed = seed_; minds.clear()
	for p in m.players:
		var q := Mind.new(); q.id = p.id; q.level = clampi(levels[p.id] if p.id < levels.size() else 2, 0, LEVELS.size() - 1); q.L = LEVELS[q.level]; q.next = p.id * 3; q.goal = p.pos; minds.append(q)

func think(m: FbSim, intents: Array, skip := []) -> void:
	if not m.dead.is_empty() and m.phase != FbSim.Phase.OVER: FbSet.think(self, m, intents, skip); return          # a free kick or a penalty (CR-223)
	if m.phase != FbSim.Phase.LIVE:
		for q in minds: if not q.id in skip: intents[q.id].clear(); q.plan = {"k": "none"}; if m.phase == FbSim.Phase.GOAL: _after_goal(m, q, m.players[q.id], intents[q.id])
		side = -1; return
	_read(m)
	var opening := m.opens(OPENING); if m.tick == m.began + 1: for q in minds: q.sees = m.starts          # whose kick-off it is needs no noticing
	var saves := []
	for q in minds:
		var p := m.players[q.id]
		if q.id in skip: continue
		var it: FbIntent = intents[q.id]; it.clear()
		if q.sees != side and m.tick - side_at >= q.L.react: q.sees = side; q.next = mini(q.next, m.tick); q.goal_to = 0
		if m.tick > q.err_to: q.err = Vector2(rng.randfn(), rng.randfn()) * q.L.err; q.err_to = m.tick + rng.randi_range(40, 90)
		if p.gone: continue
		if p.out > 0: _go(p, it, Vector2(clampf(p.pos.x, -9.0, 9.0), signf(p.pos.y + 0.01) * 6.9), 0.5, false); continue
		if p.act in [A.FALL, A.GETUP, A.STUMBLE, A.SLIDE]: continue
		if FbUlt.ready(p) and rng.randf() < 0.01 + 0.10 * q.L.trick and _moment(m, p): it.ult = true
		if m.owner == p.id: FbAttack.ball(self, m, q, p, it)
		elif m.owner < 0 and not m.shot.is_empty() and m.players[m.shot.by].team != p.team and m.last_touch == m.shot.by and m.tick - m.shot.tick >= 6 + int(q.L.react * 0.55) and FbDefence.save(self, m, p, it): saves.append(p.id)
		elif m.owner < 0 and _mine(m, p): FbAttack.meet(self, m, q, p, it)
		elif opening and _keeper(m, p): FbDefence.play(self, m, q, p, it, true)
		elif q.sees == p.team: FbAttack.support(self, m, q, p, it)
		else: FbDefence.play(self, m, q, p, it)
		if p.charge > 0.0 and not it.shoot and q.plan.k != "shoot" and it.skill == FbIntent.Skill.NONE: it.skill = FbIntent.Skill.FAKE_SHOT          # he has thought better of it: letting go of the button would be a shot
	if apart: _apart(m, intents, skip, saves)

## Two of the same side without the ball do not run to the same spot (CR-086): the one further from the ball gives way with a step to the side. Never the man with the ball, never one the ball is coming to, never the person's player: for him the other one makes room. And never one who is stopping a shot.
var apart := true                            # off until the camera kept the goal clear of the buttons with it as well: fb_seen.gd (CR-086, 7); false plays as before
const ROOM := 1.2                            # m between two bodies at which it begins
var shove: Array[Vector2] = []; const EASE_AWAY := 0.34          # of the way in a tick
func _apart(m: FbSim, intents: Array, skip: Array, saves: Array) -> void:
	var base: Array[Vector2] = []; for it: FbIntent in intents: base.append(it.move)
	var b := m.ball.flat()
	for i in m.players.size():
		for j in range(i + 1, m.players.size()):
			var p := m.players[i]; var o := m.players[j]; if p.team != o.team or m.owner in [i, j] or p.out > 0 or o.out > 0: continue
			var d := p.pos - o.pos; var gap := minf(d.length(), (d + (p.vel - o.vel) * 0.45).length()) - p.radius - o.radius; if gap >= ROOM: continue          # now, or in a moment
			var nearer := p.pos.distance_to(b) - o.pos.distance_to(b); if nearer < -0.4 or absf(nearer) <= 0.4 and p.id < o.id: var x := p; p = o; o = x; d = -d          # as good as level: always the same one, or they take turns and nobody gives way
			var first := false; if p.id in skip: p = o; d = -d; first = true          # the nearer one has to: not while he is at the ball
			if p.id in skip or p.id in saves or p.act != A.NONE or m.coming(p) or m.passing.get("to", -1) == p.id or first and p.pos.distance_to(b) < 1.5: continue
			var it: FbIntent = intents[p.id]; var away := d.normalized() if d.length() > 0.01 else Vector2.RIGHT; var side_ := away
			if it.move.length() > 0.2: var n := it.move.normalized().orthogonal(); side_ = n * (1.0 if n.dot(away) > 0.0 or absf(n.dot(away)) < 0.02 and p.id % 2 == 0 else -1.0)
			it.move = (it.move * lerpf(0.45, 1.0, smoothstep(0.0, 0.6, gap)) + (side_ * 0.6 + away * 0.6) * 1.3 * (1.0 - smoothstep(0.25, ROOM, gap))).limit_length(1.0)
			if not o.id in skip and not o.id in saves and o.act == A.NONE and o.pos.distance_to(b) > 2.0 and not m.coming(o) and m.passing.get("to", -1) != o.id:          # far from the ball the other one helps, and does not run into his back
				var io: FbIntent = intents[o.id]; io.move -= away * maxf(io.move.dot(away), 0.0) * (1.0 - smoothstep(0.1, 0.7, gap)); io.move = (io.move - away * 0.5 * (1.0 - smoothstep(0.25, ROOM, gap))).limit_length(1.0)
	if shove.size() != intents.size(): shove.resize(intents.size()); shove.fill(Vector2.ZERO)
	for i in intents.size():          # he leans away and back, not from one tick to the next: that made feet jump (CR-230)
		if i in skip or i in saves or i == m.owner or i == int(m.passing.get("to", -1)): shove[i] = Vector2.ZERO; continue
		var it: FbIntent = intents[i]; shove[i] = shove[i].lerp(it.move - base[i], EASE_AWAY)
		if shove[i].length() > 0.02: it.move = (base[i] + shove[i]).limit_length(1.0)
		else: it.move = base[i]

## 0..1: how much he leans towards a skill of his own, when its button would be gold for a person. It is a preference between things he could do anyway: he goes nowhere to make the situation. Without skills it is 0, and no chance is drawn.
func leans(p: FbPlayer, which: Array) -> float:
	for a: String in which: if p.lit.has(a): return minds[p.id].L.lean
	return 0.0

## Is this a moment in which his signature move is worth something?
func _moment(m: FbSim, p: FbPlayer) -> bool:
	var mine := m.owner == p.id; var b := m.ball.flat(); var goal := FbPitch.goal(p.team)
	match p.data.fb.ult as String:
		"phantom": return mine and room(m, p.team, p.pos) < 3.5 and b.distance_to(goal) < 18.0
		"bend": return mine and b.distance_to(goal) < 14.0 and not m.opens()          # nobody shoots straight from a kick-off (CR-205): what is for a shot waits as well
		"quake": return mine and b.distance_to(goal) < 19.0 and not m.opens()          # a cannon needs no way to the goal: from midfield on, through the man who stands there
		"iron": return side == 1 - p.team and p.pos.distance_to(b) < 4.5
		"sky": return side == p.team and not mine
		"shadow": return side == 1 - p.team and m.owner >= 0 and p.pos.distance_to(b) < 3.5
		"net": return side == 1 - p.team and m.owner >= 0 and p.pos.distance_to(b) < 9.0 and (p.pos.distance_to(b) > 2.5 or m.n < 2)          # beside him she would only follow him; alone against one she blocks
		"gate": return side == 1 - p.team and m.owner >= 0 and p.pos.distance_to(b) < 4.0 and p.pos.distance_to(FbPitch.own(p.team)) < b.distance_to(FbPitch.own(p.team))
		"still": return mine and b.distance_to(goal) < 13.0 and not m.opens()
		"comet": return side == p.team and b.distance_to(goal) > 7.0 and not m.opens()
		"glide": return side == p.team and not mine or side == 1 - p.team and p.pos.distance_to(b) > 4.0
		"tide": return mine and (not FbUlt.alone(m, p) or minds[p.id].plan.get("k", "") == "shoot")          # alone it is for one shot: when he has made up his mind to shoot, not while he still has a man to beat
	return false

## What can be seen by everybody: who has the ball, how long each man needs to it, and from that the jobs.
func _read(m: FbSim) -> void:
	var s := -1
	if m.owner >= 0: s = m.players[m.owner].team
	elif not m.passing.is_empty(): s = m.players[m.passing.by].team
	elif not m.shot.is_empty() and m.tick - m.shot.tick < 60 and m.phase == FbSim.Phase.LIVE: s = m.players[m.shot.by].team          # after a shot his friends look for the rebound, they do not turn round and run home
	if s != side: side = s; side_at = m.tick
	if m.tick % 6 != 0 and not times.is_empty(): return
	times.clear()
	if free_at.size() != m.players.size(): free_at.resize(m.players.size()); free_at.fill(0)
	for p in m.players: if room(m, p.team, p.pos) < 1.8: free_at[p.id] = m.tick
	way_.clear(); for p in m.players: times[p.id] = ticks_to_ball(m, p, way_)
	for t in 2: _jobs(m, t)

var busy := false                            # somebody has just thought about what to do: the picture that follows takes it easy (CR-078)
var way_ := PackedVector3Array()             # where the ball will be, every fifth tick: the same for all six
static func ticks_to_ball(m: FbSim, p: FbPlayer, way := PackedVector3Array()) -> int:
	if p.out > 0 or p.act in [A.FALL, A.GETUP, A.SLIDE]: return 200
	for i in 20:
		var k := i * 5; if way.size() <= i: way.append(m.ball_at(m.tick + k))
		var b := way[i]; if b.y > 1.3: continue
		var s := (k + 1) * FbPitch.TICK; var far := (Vector2(b.x, b.z) - p.pos - p.vel * minf(s, 0.5) * 0.7).length()
		if far < 0.55 + minf(0.42 * p.acc * s * s, p.vmax * 0.92 * s): return k
	return 120

const OPENING := 270                         # ticks after a kick-off in which each side keeps a man between the ball and its goal, whoever has the ball
## The man for that: the deepest of his side whom no person steers.
func _keeper(m: FbSim, p: FbPlayer) -> bool:
	var own := FbPitch.own(p.team); var best := INF; var who := -1
	for o in m.players: if o.team == p.team and o.out <= 0 and o.id != human and o.id != m.owner: var d := o.pos.distance_to(own); if d < best: best = d; who = o.id
	return who == p.id

func _jobs(m: FbSim, t: int) -> void:
	var men := m.players.filter(func(p: FbPlayer) -> bool: return p.team == t and p.out <= 0); var old: Dictionary = roles[t]; var out := {}
	if men.is_empty(): roles[t] = out; return
	var own := FbPitch.own(t); var first: FbPlayer = null; var best := INF
	for p: FbPlayer in men:
		var c := float(times[p.id]) - (9.0 if old.get(p.id, "") in ["press", "ball"] else 0.0) - 5.0 * float(p.data.fb.ai.press) * float(side != t)
		if side != t: c += 10.0 * clampf(p.pos.distance_to(own) - m.ball.flat().distance_to(own), 0.0, 3.0) / 3.0          # better the one who stands between the ball and the goal
		if p.id == human and m.owner != p.id: var d := m.ball.flat() - p.pos; c += 0.0 if d.length() < 1.0 or p.vel.dot(d.normalized()) > 2.0 else 45.0          # a person who does not go for it leaves it to the others
		if m.owner == p.id: c = -100.0
		if c < best: best = c; first = p
	out[first.id] = "ball" if side == t else "press"
	var rest := men.filter(func(p: FbPlayer) -> bool: return p != first)
	if side == t:                                             # one goes, one stays behind the ball
		rest.sort_custom(func(a: FbPlayer, b: FbPlayer) -> bool: return _ahead(a, old) > _ahead(b, old))
		var all_ := not m.opens() and m.ball.flat().x * FbPitch.ahead(t) < 4.0 and rest.any(func(p: FbPlayer) -> bool: return float(p.data.fb.ai.get("break", 0.0)) > 0.5)          # a team that breaks with everybody (CR-206), and leaves its own goal open when it loses the ball
		for i in rest.size(): out[rest[i].id] = "run" if all_ or i == 0 and rest.size() > 1 else "back"
		for h in rest:                                        # the one who is free to choose takes what the person leaves open
			if h.id == human and rest.size() > 1: var o: FbPlayer = rest[1] if rest[0] == h else rest[0]; var up: bool = h.pos.x * FbPitch.ahead(t) > m.ball.flat().x * FbPitch.ahead(t) + 1.0; out[h.id] = "run" if up else "back"; out[o.id] = "back" if up else "run"
	else:
		rest.sort_custom(func(a: FbPlayer, b: FbPlayer) -> bool: return a.pos.distance_to(own) - (1.2 if old.get(a.id, "") == "last" else 0.0) < b.pos.distance_to(own) - (1.2 if old.get(b.id, "") == "last" else 0.0))
		if rest.size() > 1 and rest[0].id == human: rest.reverse()          # nobody counts on a person to stay at the back
		for i in rest.size(): out[rest[i].id] = "last" if i == 0 else "lane"
	roles[t] = out
func _ahead(p: FbPlayer, old: Dictionary) -> float: return p.pos.x * FbPitch.ahead(p.team) + 3.0 * float(p.data.fb.ai.run) + (2.0 if old.get(p.id, "") == "run" else 0.0) - 1.5 * p.tired()

## Is this free ball his to get? One of each side goes, and the man a pass is meant for.
func _mine(m: FbSim, p: FbPlayer) -> bool:
	if not m.passing.is_empty() and m.players[m.passing.by].team == p.team and m.passing.to >= 0: return m.passing.to == p.id or (m.passing.to == human and m.tick - m.passing.tick > 20 and roles[p.team].get(p.id, "") == "ball" and times.get(p.id, 99) + 10 < times.get(human, 0))
	if roles[p.team].get(p.id, "") in ["ball", "press"]: return true
	if not m.passing.is_empty(): return false
	var mine: int = times.get(p.id, 99); if roles[p.team].get(p.id, "") == "last": return m.ball.flat().distance_to(FbPitch.own(p.team)) < 7.0 and mine < _first(m, 1 - p.team) + 6          # a rebound in front of his goal is his if he can be there with them
	return mine < minds[p.id].L.chase and mine < _first(m, p.team) + 20          # a rebound: whoever is close goes for it, not only the nearest
func _first(m: FbSim, team: int) -> int:
	var best := 200
	for o in m.players: if o.team == team: best = mini(best, times.get(o.id, 200))
	return best

# ---- judging places ----
## 0..1: what the ball is worth at a place for a team: near the goal and in front of it.
static func value(team: int, at: Vector2) -> float:
	var d := FbPitch.goal(team) - at; var l := d.length(); var front := absf(d.x) / maxf(l, 0.1)
	return 0.04 + 0.50 * exp(-maxf(l - 2.0, 0.0) / 4.6) * lerpf(0.35, 1.0, front)
## The same for a team that keeps it there: in front of its own goal the ball is a danger, and every metre up the pitch is worth a little.
static func worth(team: int, at: Vector2) -> float: return value(team, at) - 0.35 * (value(1 - team, at) - 0.04) + 0.0025 * at.x * FbPitch.ahead(team)
static func room(m: FbSim, team: int, at: Vector2) -> float:          # metres to the nearest opponent of that team
	var best := 9.0
	for o in m.players: if o.team != team and o.out <= 0 and o.act != A.FALL: best = minf(best, o.pos.distance_to(at))
	return best
## The opponent nearest to the goal of that team.
static func deepest(m: FbSim, team: int) -> FbPlayer:
	var own := FbPitch.own(team); var best := INF; var out: FbPlayer = null
	for o in m.players: if o.team != team and o.out <= 0: var d := o.pos.distance_to(own); if d < best: best = d; out = o
	return out
## How many of his friends stand nearer to their own goal than he does, and not far to the side.
static func behind(m: FbSim, p: FbPlayer) -> int:
	var own := FbPitch.own(p.team); var n := 0
	for o in m.players: if o.team == p.team and o.id != p.id and o.out <= 0 and o.pos.distance_to(own) < p.pos.distance_to(own) - 0.3: n += 1
	return n
## How many other men of his side stand between that opponent and the goal.
static func goalside(m: FbSim, p: FbPlayer, c: FbPlayer) -> int:
	var own := FbPitch.own(p.team); var n := 0
	for o in m.players: if o.team == p.team and o.id != p.id and o.out <= 0 and o.act != A.FALL and o.pos.distance_to(own) < c.pos.distance_to(own) - 0.3 and o.pos.distance_to(c.pos) < 5.0: n += 1
	return n
## Men close to the line step into it. Of the shots with nobody there 45 in 100 went in, with one man 16, with two or three none (430 shots at level 3): two men in the way are no gap to aim at.
const CROWD := [1.0, 0.80, 0.30, 0.15]
## Chance of a shot from here, and where to aim: the widest gap between posts and bodies, against how much his shots stray.
static func chance(m: FbSim, p: FbPlayer, at: Vector2, power := 0.6, eye := Vector2.ZERO, wait := 0.0, heel := false) -> Dictionary:          # wait: seconds until his foot is at the ball, the others use them; heel: he has his back to the goal and can only use the heel
	var g := FbPitch.goal_x(p.team); var x := absf(g - at.x)
	if x < 0.4: return {"p": 0.9 if absf(at.y) < FbPitch.GOAL_W * 0.5 - 0.3 and room(m, p.team, at) > 0.6 else 0.0, "aim": Vector2(g + signf(g) * 0.4, at.y * 0.7)}          # on the line already: a tap, if he stands between the posts
	var sk: float = p.r.finishing * 0.6 + p.r.shooting * 0.4; var l0 := at.distance_to(Vector2(g, 0)); var near := room(m, p.team, at)
	var sd := deg_to_rad(lerpf(FbKick.WILD[0], FbKick.WILD[1], sk) * (1.0 + 0.7 * clampf((2.1 - near) / 1.4, 0.0, 1.0)) * (1.25 + maxf(power - 0.75, 0.0) * 1.3) * (2.4 if heel else 1.0) * FbUlt.stray(p, A.SHOT, FbUlt.lone(m, p))); var v := 8.5 if heel else lerpf(12.0, lerpf(20.0, 29.0, p.r.shooting), power) * 0.93
	var best := {"p": 0.0, "aim": Vector2(g, 0)}; var s := signf(g); var past := FbUlt.past(p); var far := clampf(1.15 - l0 / 26.0, 0.2, 1.0); var es := PackedVector2Array()
	for o in m.players: if o.team != p.team and o.out <= 0 and not o.act in [A.FALL, A.GETUP]: es.append(o.pos + eye - at)
	for i in 7:
		var z := lerpf(-1.05, 1.05, i / 6.0); var to := Vector2(g, z); var d := to - at; var l := d.length(); var a := (Vector2(g, -FbPitch.GOAL_W * 0.5 + 0.12) - at).angle_to(d) * s; var b := d.angle_to(Vector2(g, FbPitch.GOAL_W * 0.5 - 0.12) - at) * s
		var hit := clampf(minf(absf(a), absf(b)) / sd * 0.62, 0.0, 1.0); hit = hit * (2.0 - hit); if hit * far <= best.p: continue          # not even with nobody in the way
		var q := 1.0; var men := 0
		for e in es:
			var on := e.dot(d) / l; if on < 0.35 or on > l + 0.2: continue
			var off := absf(e.cross(d) / l) - 0.30 - minf(1.1 * maxf(on / v - 0.10, 0.0) * 4.0, 0.5) - minf(wait * 1.3, 0.7) * clampf(on / 1.5, 0.0, 1.0); q *= lerpf(clampf(0.5 + off / maxf(sd * on, 0.05) * 0.42, 0.04, 1.0), 1.0, past); men += int(on < l - 0.3 and absf(e.cross(d) / l) < 0.9)
		q *= lerpf(CROWD[mini(men, 3)], 1.0, past); var c := hit * q * far
		if c > best.p: best = {"p": c, "aim": to}
	return best

# ---- after a goal ----
## The scorer runs towards the fence, stops and celebrates, his friends come to him, the others walk back to their places.
const PARTY_RUN := 28                        # ticks after the goal in which he runs; about a quarter of a second later he stands
const PARTY_TO := 142                        # and until then he stays
func _after_goal(m: FbSim, q: Mind, p: FbPlayer, it: FbIntent) -> void:
	if p.out > 0 or p.act in [A.FALL, A.GETUP]: return
	var t := 1 - m.starts; var by := m.last_touch if m.last_touch >= 0 and m.players[m.last_touch].team == t else -1
	for o in m.players: if o.act == A.CELEBRATE: by = o.id
	if p.team == t and by >= 0 and m.phase_t < PARTY_TO:
		var s := m.players[by]; var corner := Vector2(FbPitch.goal_x(t) * 0.72, signf(s.pos.y + 0.01) * 6.6)
		if p.id == by:
			if m.phase_t < PARTY_RUN: _go(p, it, corner, 0.6, true)          # a few steps, then he stops and lets them come: that is the moment the picture shows
		elif m.phase_t > 14 + 5 * p.id: _go(p, it, s.pos + (p.pos - s.pos).normalized() * 1.5, 0.5, p.pos.distance_to(s.pos) > 4.0)
	elif m.phase_t > 30 + 9 * p.id: _go(p, it, Vector2(-FbPitch.ahead(p.team) * (4.0 + 1.5 * (p.id % 3)), (p.id % 3 - 1) * 3.0), 0.5); it.move *= 0.55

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
