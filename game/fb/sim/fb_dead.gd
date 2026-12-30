class_name FbDead
extends RefCounted
## Dead balls (CR-223): the free kick and the penalty after a foul, and the goal kick after a penalty that did not go in. In a cage the ball never leaves the pitch, so there is no kick-in and no corner.
## FbSim.dead holds what is going on, empty while the ball is in play: k (free, pen, goal), team and by (who takes it), off and on (who fouled whom), at (the spot), from (where the ball was), left (ticks he still has), kicked (tick, -1 before it), cut (tick of phase DEAD in which everybody is put in his place, -1: they walk), z0 (where the swing of a penalty begins), missed.
const A := FbPlayer.Act
const STOP := 42                             # ticks the whistle stops the game at least,
const MOST := 110                            # and at most: who is not there by then is put there
const CUT := 50                              # a penalty and a goal kick are far away: nobody waits until six men have walked there
const SETTLE := 22                           # ticks after such a cut, for the eye
const FOUR := 240                            # ticks to take it: the four seconds of futsal
const LAST := 60                             # and so many more for one who is already drawing back his leg
const LATE := 40                             # ticks after that in which he cannot take the ball himself: the others start 3 m away
const LIMIT := 4                             # from this foul of a team in one match on each is a penalty: futsal's sixth in a half of twenty minutes, for matches of two or three
const FROM_GOAL := 3.0                       # m: no free kick is nearer to a goal than this
const BEHIND := 0.52                         # m from the ball to where he waits
const WALL := FbPitch.CIRCLE + 0.25

# ---- what is asked by the others ----
## The ball lies on its spot and may not be played by anybody but the man who takes it.
static func waits(m: FbSim) -> bool: return not m.dead.is_empty() and m.dead.kicked < 0
## He takes a penalty: he aims at a goal that nobody guards, and what makes it hard is his own nerve (sway).
static func pen(m: FbSim, p: FbPlayer) -> bool: return m.dead.get("k", "") == "pen" and m.dead.by == p.id
## May he press anything? With the ball dead only the man who takes it, and his friends may call for it.
static func may(m: FbSim, p: FbPlayer) -> bool: return m.dead.is_empty() or m.dead.kicked < 0 and (p.id == m.dead.by or p.team == m.dead.team and m.dead.k != "pen")

# ---- the whistle ----
static func foul(m: FbSim, by: FbPlayer, on: FbPlayer) -> void:
	m.fouls[by.team] += 1; var k := "pen" if FbPitch.in_area(on.pos, on.team) or m.fouls[by.team] >= LIMIT else "free"
	m.emit("FOUL", by.id, {"on": on.id, "kind": k, "at": on.pos, "n": m.fouls[by.team]})
	begin(m, k, on.team, spot(on.pos + (FbPitch.goal(on.team) - on.pos).normalized() * 0.6) if k == "free" else Vector2.ZERO, by.id, on.id)
## Where it is taken from: inside the boards, with room for his run, and not right in front of a goal.
static func spot(p: Vector2) -> Vector2:
	p = FbPitch.clamp_in(p, 0.9)
	for t in 2: var g := FbPitch.goal(t); if p.distance_to(g) < FROM_GOAL: p = g + ((p - g).normalized() if p.distance_to(g) > 0.1 else Vector2(-FbPitch.ahead(t), 0.0)) * FROM_GOAL
	return p
static func begin(m: FbSim, k: String, team: int, at: Vector2, off := -1, on := -1) -> void:
	for p in m.players: p.charge = 0.0; p.kick = {}; p.next_touch = {}; p.spot = {}; p.ask.clear(); p.lit.clear(); p.mark = ""; p.calling = 0; p.fooled = 0
	m.owner = -1; m.passing = {}; m.shot = {}; m.made = {}; m.facing.clear(); m.circle = -1; m.direct = -1; m.quiet = 0; m.idle = 0; m.only = team; m.phase = FbSim.Phase.DEAD; m.phase_t = 0
	m.dead = {"k": k, "team": team, "by": -1, "off": off, "on": on, "at": at, "from": m.ball.pos, "left": FOUR, "kicked": -1, "cut": -1 if k == "free" else (CUT if k == "pen" else 0), "z0": m.rng.randf() * TAU if k == "pen" else 0.0, "missed": -1}
	m.dead.by = _taker(m); m.dead["wall"] = _in_wall(m); m.last_touch = m.dead.by; if k == "goal": _place(m)          # at once: the picture is at the other end anyway
## The man who was fouled, unless a friend is there well before he is on his feet again. A penalty is for the person, if there is one in that team.
static func _taker(m: FbSim) -> int:
	var d: Dictionary = m.dead; var best := INF; var who := -1
	if d.k == "pen" and m.human_id >= 0 and m.players[m.human_id].team == d.team: return m.human_id
	for p in m.players:
		if p.team != d.team or p.gone: continue
		var c := p.pos.distance_to(d.at if d.k != "pen" else p.pos) / (p.vmax * 0.75) * 60.0 - (45.0 if p.id == d.on else 0.0)
		if d.k == "goal" and p.id == m.human_id: c += 200.0          # out of his own goal: the person runs, a friend plays it to him
		if p.act in [A.FALL, A.GETUP, A.STUMBLE, A.SLIDE]: c += p.act_len - p.t + (24 if p.act == A.FALL else 0)
		if c < best: best = c; who = p.id
	return who

static func in_line(m: FbSim) -> Vector2: return m.dead.at + (FbPitch.goal(m.dead.team) - m.dead.at).normalized() * WALL
## One man of the others stands in the line to the goal, if he has a friend to stay behind him: one against one there is no wall. Chosen once, or two would change places all the time; never the person, who goes where he likes.
static func _in_wall(m: FbSim) -> int:
	var best := INF; var who := -1; if m.dead.k != "free" or m.players.filter(func(p: FbPlayer) -> bool: return p.team != m.dead.team and not p.gone).size() < 2: return -1
	for p in m.players:
		if p.team == m.dead.team or p.id == m.human_id or p.gone: continue
		var c := p.pos.distance_to(in_line(m)) + (4.0 if p.act in [A.FALL, A.GETUP, A.SLIDE, A.STUMBLE] else 0.0); if c < best: best = c; who = p.id
	return who

# ---- every tick ----
## The ball while it is dead: to its spot, and it lies there.
static func rest(m: FbSim) -> void:
	var d: Dictionary = m.dead; var to := FbPitch.up(d.at, FbPitch.R); var n := clampf((d.from as Vector3).distance_to(to) / 0.30, 10.0, 36.0) if m.phase == FbSim.Phase.DEAD and d.k == "free" else 1.0
	if d.cut >= 0 and m.phase == FbSim.Phase.DEAD and m.phase_t < d.cut: to = Vector3(d.from.x, maxf(FbPitch.R, d.from.y - 0.5 * FbPitch.G * pow(m.phase_t * FbPitch.TICK, 2.0)), d.from.z); n = 1.0          # it drops where it was, until the picture goes on
	var q := (d.from as Vector3).lerp(to, smoothstep(0.0, 1.0, minf(m.phase_t / n, 1.0)) if n > 1.0 else 1.0); if q == m.ball.pos and m.ball.vel == Vector3.ZERO: return
	m.ball.place(FbPitch.flat(q), q.y); m.fresh()
## Before the men move. The stop is over when he stands at the ball.
static func step(m: FbSim) -> void:
	var d: Dictionary = m.dead; var p := m.players[d.by]
	if m.phase != FbSim.Phase.DEAD: return
	if d.cut == m.phase_t: _place(m)
	if m.phase_t < d.cut + SETTLE if d.cut >= 0 else m.phase_t < STOP or m.phase_t < MOST and not _there(m, p): return
	if not _there(m, p): _put(p, d.at - _way(m, p) * BEHIND, _way(m, p))
	p.finish(); p.touched = m.tick; m.owner = p.id; m.last_touch = p.id; m.phase = FbSim.Phase.LIVE; m.phase_t = 0; m.direct = p.id if d.k == "goal" else -1; m.emit("SET", p.id, {"k": d.k, "at": d.at})
static func _there(m: FbSim, p: FbPlayer) -> bool: return p.act == A.NONE and p.pos.distance_to(m.dead.at) < BEHIND + 0.16 and p.vel.length() < 1.2
## After the men and the ball have moved. True: the match itself stands still, its clock too.
static func watch(m: FbSim) -> bool:
	var d: Dictionary = m.dead; if d.is_empty(): return false
	m.idle = 0; m.quiet = 0; var p := m.players[d.by]
	if d.kicked < 0:
		d.left -= int(m.phase_t > 0); var busy := p.charge > 0.0 or not p.kick.is_empty() or p.act in FbKick.FOLLOW
		if d.left > 0 or busy and d.left > -LAST: return true
		if d.k == "pen": _missed(m); return true
		m.dead = {}; m.only = -1; m.owner = -1; m.direct = -1; m.loose(p, 0); p.lock = m.tick + LATE; return false          # he has waited too long: it is anybody's, and he is not the first to have it again
	if d.missed >= 0:
		if m.tick - d.missed < 45: return true
		m.dead = {}; if m.clock <= 0.0: m._full_time()
		else: begin(m, "goal", 1 - d.team, FbPitch.own(1 - d.team) + Vector2(FbPitch.ahead(1 - d.team) * FROM_GOAL, 0.0))
		return true
	var gone: int = m.tick - d.kicked; var up := FbPitch.ahead(d.team)
	if gone > 6 and (m.ball.vel.x * up < 0.3 or gone > 170): _missed(m)          # it is one kick: what comes back from a post or the boards is not for anybody
	return true
static func _missed(m: FbSim) -> void: m.dead.missed = m.tick; m.dead.kicked = maxi(m.dead.kicked, 0); m.owner = -1; m.shot = {}; m.emit("PEN_MISS", m.dead.by, {"team": m.dead.team})
## The ball has left his foot.
static func played(m: FbSim, p: FbPlayer) -> void:
	if m.dead.is_empty() or p.id != m.dead.by: return
	if m.dead.k == "pen": m.dead.kicked = m.tick
	else: m.dead = {}

## Which buttons do something for him now, by the names of FbTouch.LABEL; empty: all of them, the ball is in play. What does nothing is not offered, as in CR-219.
static func offers(m: FbSim, p: FbPlayer) -> Array:
	if m.dead.is_empty() or m.phase == FbSim.Phase.GOAL or m.phase == FbSim.Phase.OVER: return []
	if m.dead.k == "pen": return ["shoot"] if p.id == m.dead.by and m.dead.kicked < 0 else ["none"]
	return (["shoot", "pass", "ult"] if FbUlt.side(p) != "def" else ["shoot", "pass"]) if p.id == m.dead.by else ["call", "sprint"]

# ---- the man at the ball ----
## Which way he means to kick.
static func _way(m: FbSim, p: FbPlayer) -> Vector2:
	var w := p.it.way(); return w.normalized() if w.length() > 0.3 and m.dead.k != "pen" else (FbPitch.goal(p.team) - m.dead.at).normalized()
## He walks to it, round it if he has to, and waits behind it, turned the way he will kick.
static func stand(m: FbSim, p: FbPlayer) -> void:
	var d: Dictionary = m.dead; var u := _way(m, p); var to: Vector2 = d.at - u * BEHIND; var rel: Vector2 = p.pos - d.at
	if d.cut >= 0 and m.phase == FbSim.Phase.DEAD and m.phase_t < d.cut: p.want = Vector2.ZERO; p.look = p.face; return
	if rel.length() < 1.2 and rel.dot(u) > -0.15: var s := u.orthogonal() * (1.0 if rel.dot(u.orthogonal()) >= 0.0 else -1.0); to = d.at + s * 0.75 - u * 0.4          # not over the ball
	p.want = ((to - p.pos) * 6.0).limit_length(p.vmax * (0.85 if rel.length() > 1.5 else 0.5)); p.look = FbPitch.yaw(u if rel.length() < 1.0 else -rel)
## Nerve: the place he aims at swings across the goal and beyond both posts, less for a man who finishes well. He lets go when it is right. z on the goal line, m.
const SWAY := [2.1, 1.35]; const BEAT := 72.0          # m to either side, worst and best; ticks from one side and back
static func sway(m: FbSim, p: FbPlayer, tick: int) -> float: return lerpf(SWAY[0], SWAY[1], p.r.finishing * 0.6 + p.r.shooting * 0.4) * sin(TAU * tick / BEAT + float(m.dead.z0))
const LEANS := 0.7                           # m: and as much the stick moves it
static func aims_at(m: FbSim, p: FbPlayer) -> float: return sway(m, p, m.tick) + LEANS * (p.it.move.y if m.phase == FbSim.Phase.LIVE else 0.0)
static func pen_way(m: FbSim, p: FbPlayer) -> Vector2: var z := aims_at(m, p); m.dead["aim"] = z; return (Vector2(FbPitch.goal_x(p.team), z) - m.ball.flat()).normalized()
## The same for the picture: it stands still from the moment he has let go.
static func shown(m: FbSim, p: FbPlayer) -> float: return float(m.dead.aim) if m.dead.has("aim") and (not p.kick.is_empty() or p.act in FbKick.FOLLOW) else aims_at(m, p)
## A penalty is a shot along the ground or a little over it, nothing else.
static func only_shoots(p: FbPlayer) -> void: p.it.pass_ball = false; p.it.skill = FbIntent.Skill.NONE; p.it.chip = false; p.it.curl = 0.0; p.it.ult = false; p.it.aim = Vector2.ZERO

# ---- the others ----
## Nobody of the other side comes near before it is kicked; at a penalty everybody stays behind the ball until it is over.
static func keep_off(m: FbSim, p: FbPlayer) -> void:
	var d: Dictionary = m.dead; if d.is_empty() or d.cut >= 0 and m.phase == FbSim.Phase.DEAD and m.phase_t < d.cut: return
	if d.k == "pen":
		var up := FbPitch.ahead(d.team); var most := 0.9 if p.id == d.by else -0.9
		if p.pos.x * up > most: p.pos.x = most * up; p.vel.x = minf(p.vel.x * up, 0.0) * up
	elif d.kicked < 0 and p.team != d.team and (m.phase == FbSim.Phase.LIVE or m.phase_t > 24 and p.id != d.wall and not p.act in [A.FALL, A.GETUP, A.SLIDE]):          # also while they take their places: nobody is still in there when it may be taken. The one in the wall walks past the ball as long as it is dead: it is often he who has fouled, and round the ring he would come too late
		var e: Vector2 = p.pos - d.at; var l := e.length(); if l < 0.01 or l >= FbPitch.CIRCLE: return
		var n := e / l; p.pos += n * minf(FbPitch.CIRCLE - l, 0.07); p.vel -= n * minf(p.vel.dot(n), 0.0)
static func _put(p: FbPlayer, at: Vector2, look: Vector2) -> void: p.finish(); p.pos = FbPitch.clamp_in(at); p.vel = Vector2.ZERO; p.y = 0.0; p.vy = 0.0; p.air = false; p.wv = 0.0; p.slow = 0; p.face = FbPitch.yaw(look); p.look = p.face
## At a cut: a penalty with everybody behind the ball and to the sides, a goal kick with the side that takes it spread out in front of its goal.
static func _place(m: FbSim) -> void:
	var d: Dictionary = m.dead; var up := FbPitch.ahead(d.team); var n := [0, 0]; m.ball.place(d.at); m.fresh()
	for p in m.players:
		if p.gone: continue
		if p.id == d.by: _put(p, d.at - Vector2(up, 0.0) * BEHIND, Vector2(up, 0.0)); continue
		var ours: bool = p.team == d.team; var i: int = n[int(ours)]; n[int(ours)] += 1; var q := Vector2.ZERO
		if d.k == "pen": q = Vector2(-1.3 - 0.35 * i, (4.3 + 1.1 * i) * (-1.0 if ours else 1.0))
		elif ours: q = Vector2(d.at.x * up + 5.0 + 2.5 * i, 3.6 if i == 0 else -3.2)
		else: q = [Vector2(1.6, -0.4), Vector2(-1.8, 3.0), Vector2(-1.6, -2.8)][i % 3]
		_put(p, Vector2(q.x * up, q.y * up if d.k != "pen" else q.y), Vector2(up, 0.0) if d.k == "pen" else d.at - Vector2(q.x * up, q.y * up))
