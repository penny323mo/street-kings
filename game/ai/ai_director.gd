class_name AIDirector
extends RefCounted
## Produces an Intent for every player that is not human. Level changes perception, reaction, choice and timing only (docs/08 §6).
## worth: points he expects from a possession with a full clock, so what a shot must promise to be taken early; move: how readily he gives the ball on instead of keeping it (CR-022)
## The player's own team-mates are two levels better than the opponents, and never below the fourth level: a match is lost by the player, not by his friends (CR-029 A5).
static func mate(level: int) -> int: return clampi(level + 2, 3, LEVELS.size() - 1)
const LEVELS := [
	{"react": [600, 860], "think": 24, "pos_err": 1.3, "land_err": 1.5, "temp": 1.15, "time_ms": 114.0, "craft": 0.05, "help": 0.05, "bite": 0.95, "lapse": 0.79, "dawdle": 0.76, "worth": 1.25, "move": 0.9, "stay": 0.05},
	{"react": [575, 825], "think": 19, "pos_err": 1.13, "land_err": 1.179, "temp": 0.695, "time_ms": 82.192, "craft": 0.153, "help": 0.222, "bite": 0.795, "lapse": 0.639, "dawdle": 0.495, "worth": 1.25, "move": 0.9, "stay": 0.155},
	{"react": [363, 529], "think": 13, "pos_err": 0.653, "land_err": 0.797, "temp": 0.381, "time_ms": 64.513, "craft": 0.257, "help": 0.477, "bite": 0.582, "lapse": 0.424, "dawdle": 0.2, "worth": 1.257, "move": 0.901, "stay": 0.337},
	{"react": [274, 390], "think": 8, "pos_err": 0.351, "land_err": 0.47, "temp": 0.167, "time_ms": 48.008, "craft": 0.342, "help": 0.75, "bite": 0.372, "lapse": 0.203, "dawdle": 0.029, "worth": 1.313, "move": 0.908, "stay": 0.664},
	{"react": [234, 305], "think": 6, "pos_err": 0.2, "land_err": 0.288, "temp": 0.091, "time_ms": 34.636, "craft": 0.538, "help": 0.897, "bite": 0.239, "lapse": 0.086, "dawdle": 0.01, "worth": 1.441, "move": 0.924, "stay": 0.904}]
const HIST := 56
const B = MatchSim.B
const Act = PlayerSim.Act

class Mind:
	var id := 0
	var level := 2
	var L: Dictionary
	var next := 0                       # next decision tick
	var plan := {"k": "idle"}           # current commitment
	var goal := Vector2.ZERO
	var sprint := false
	var react := 18                     # ticks
	var err := Vector2.ZERO; var err_to := Vector2.ZERO
	var err_t := 0
	var sees := {}                      # opponent id -> [act, tick first seen]
	var man := -1
	var stays := false                  # leaves the board to the others for this shot (plan_shot: which one)
	var told := -1                      # the call of the player (PlayerSim.called) he has already shaken his head at
	var saw := 0                        # when he will have noticed a team-mate on his way up to the ring; 0 = there is none
	var tip := false                    # this time he keeps the button down and touches the miss back in
	var plan_shot := -1
	var why: Array = []                 # options of the last decision with their values, for the development view
	var chem := 0                       # team-mates of the human react faster with chemistry, 0..3

var rng := RandomNumberGenerator.new()
var minds: Array[Mind] = []
var hist: Array = []                    # ring of [positions, velocities, ball position]
var shot_seen := -1
var land := Vector2(0, 2)               # shared public estimate of the rebound spot
var land_t := 0
var shots := {}                         # attacker id -> recent attempts from three, mid range and the rim; old ones fade, so a change of habit is noticed within five
const FADE := 0.8
var tactic := [[0, 0], [0, 0]]          # per team: offence 0 balanced 1 outside 2 inside; defence 0 normal 1 press 2 pack
var play := [{}, {}]                    # per team: current team action (screen etc.)

var cover := [{}, {}]                   # per team: how its two defenders play the current screen

# What the human's team-mates have learned about where his touches end (docs/01 §10). Nothing here changes a rating or a reaction time.
const TRUST := [0.0, 0.1, 0.3, 0.5]     # weight of the expectation by chemistry level
const PLACES := 8                       # 0-6: he passes to that anchor of AIOffense.SPOTS, 7: he shoots
var habits: Array = []                  # the last 60 as [situation, place]
var low := [[false, 0], [false, 0], [false, 0], [false, 0], [false, 0], [false, 0]]; var ran := [false, false, false, false, false, false]; var went := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]          # each man's sprint and push of the last tick
var holder := -1; var since := 0        # who has the ball, and the tick he got it
var deep := -1                          # the tick he came under the hoop with it, -1 when he is not there
var touch := -1                         # situation in which his present touch began, -1 = he does not have the ball

func setup(m: MatchSim, levels: Array, seed_: int) -> void:
	rng.seed = seed_
	minds.clear()
	for p in m.players:
		var q := Mind.new()
		q.id = p.id; q.level = levels[p.id]; q.L = LEVELS[q.level]
		q.next = p.id * 2
		_new_react(q)
		q.man = m.matchup(p).id
		minds.append(q)

func _new_react(q: Mind) -> void: q.react = maxi(12, int(rng.randf_range(q.L.react[0], q.L.react[1]) * 0.06 * (1.0 - 0.05 * q.chem)))          # nobody reacts faster than 200 ms

func learn(id: int, kind: int) -> void:          # kind 0 three, 1 mid range, 2 rim
	var h: Array = shots.get(id, [0.0, 0.0, 0.0]); h[kind] += 1.0; shots[id] = h.map(func(v: float) -> float: return v * FADE)

## How far the on-ball defender backs off (+) or steps up (-): the team instruction plus what this attacker has shown so far.
func shade(m: MatchSim, id: int, team: int, level: int) -> float:
	var g: float = [0.0, -0.22, 0.40][tactic[team][1]]
	var h: Array = shots.get(id, [0, 0, 0]); var n: float = h[0] + h[1] + h[2]
	if level >= 2 and n >= 1.9: g += clampf(0.55 * (float(h[2]) / n - 0.5) - 0.55 * (float(h[0]) / n - 0.4), -0.28, 0.28)
	return g
func _adapt(m: MatchSim) -> void:                  # computer teams change their defence to what hurts them
	for t in 2:
		if m.human_id >= 0 and m.players[m.human_id].team == t: continue
		var lv := 0; var three := 0.0; var rim := 0.0; var all := 0.0
		for q in minds: if m.players[q.id].team == t: lv = maxi(lv, q.level)
		for id: int in shots: if m.players[id].team != t: three += shots[id][0]; rim += shots[id][2]; all += shots[id][0] + shots[id][1] + shots[id][2]
		if lv >= 3 and all >= 3.3 and m.score[1 - t] >= m.score[t]: tactic[t][1] = 1 if three > all * 0.55 else (2 if rim > all * 0.7 else 0)

func seen_pos(id: int, delay: int) -> Vector2:
	var h: Array = hist[maxi(0, hist.size() - 1 - delay)]
	return h[0][id]
func seen_vel(id: int, delay: int) -> Vector2:
	var h: Array = hist[maxi(0, hist.size() - 1 - delay)]
	return h[1][id]
func seen_ball(delay: int) -> Vector3: return hist[maxi(0, hist.size() - 1 - delay)][2]

## He puts a hand up for the ball. The team-mates see it at once; the match and its replay hear of it from the intent, like everything else (CR-160).
static func raise_hand(p: PlayerSim, it: Intent, ticks: int) -> void: it.hand = maxi(it.hand, ticks); p.calling = maxi(p.calling, ticks)
## intents[i] is filled for every i not in skip.
func think(m: MatchSim, intents: Array, skip := []) -> void:
	var ps: Array[Vector2] = []; var vs: Array[Vector2] = []
	for p in m.players: ps.append(p.pos); vs.append(p.vel)
	hist.append([ps, vs, m.ball.pos])
	if hist.size() > HIST: hist.pop_front()
	if m.phase != MatchSim.Phase.LIVE:
		for q in minds: q.plan = {"k": "idle"}; q.sees.clear(); if not q.id in skip: intents[q.id].clear()
		play = [{}, {}]; cover = [{}, {}]; touch = -1; holder = -1
		return
	_watch_rebound(m); _watch_human(m)
	if m.owner >= 0 and m.owner != holder: holder = m.owner; since = m.tick; deep = -1
	if m.owner < 0 or not m.cleared or m.players[m.owner].pos.length() > 2.5: deep = -1
	elif deep < 0: deep = m.tick
	for q in minds:
		var p := m.players[q.id]
		_watch(m, q)
		if q.id in skip: continue
		var it: Intent = intents[q.id]
		it.clear()
		if m.tick >= q.err_t:
			q.err_t = m.tick + 24
			q.err_to = Vector2(rng.randfn(), rng.randfn()).limit_length(2.2) * q.L.pos_err
		q.err = q.err.lerp(q.err_to, 0.07)          # his picture of the spot drifts, it does not jump
		var loose: bool = m.owner < 0 and m.bstate in [B.REBOUND, B.LOOSE, B.BLOCKED] or m.bstate == B.SHOT
		if loose: AIDefense.scramble(self, m, q, p, it)
		elif p.team == m.offense: AIOffense.run(self, m, q, p, it)
		else: AIDefense.run(self, m, q, p, it)
		_smooth(m, p, it)

## Six situations: left, middle or right of the floor, free or guarded.
func situation(m: MatchSim, p: PlayerSim) -> int: return (0 if p.pos.x < -2.0 else (2 if p.pos.x > 2.0 else 1)) + (3 if open_dist(m, p) < 1.6 else 0)
func remember(sit: int, place: int) -> void: habits.append([sit, place]); if habits.size() > 60: habits.pop_front()
func expects(sit: int, place: int) -> float:                 # every choice starts with a count of two, so a few samples prove little
	var n := 0; var k := 0
	for h: Array in habits: if h[0] == sit: n += 1; k += int(h[1] == place)
	return (2.0 + k) / (2.0 * PLACES + n)
func _watch_human(m: MatchSim) -> void:
	if m.human_id < 0 or m.n < 2: return
	var p := m.players[m.human_id]
	if m.owner == p.id:
		if touch >= 0 or not m.cleared: return
		touch = situation(m, p); var sure := 0.0
		for i in PLACES - 1: sure = maxf(sure, expects(touch, i))
		if sure > 0.35: for q in minds: if q.chem > 0 and q.id != p.id and m.players[q.id].team == p.team: q.next = mini(q.next, m.tick + q.react)      # they know what comes next and need not wait to see it
	elif touch >= 0:
		if m.bstate == B.PASS and m.passing.get("by", -1) == p.id:
			var best := 0
			for i in PLACES - 1: if AIOffense.SPOTS[i].distance_to(m.passing.aim) < AIOffense.SPOTS[best].distance_to(m.passing.aim): best = i
			remember(touch, best)
		elif m.bstate == B.SHOT and m.shot.get("by", -1) == p.id: remember(touch, PLACES - 1)
		touch = -1

## Opponent actions enter awareness only after the reaction time.
func _watch(m: MatchSim, q: Mind) -> void:
	for o in m.players:
		if o.team == m.players[q.id].team: continue
		var s: Array = q.sees.get(o.id, [Act.NONE, m.tick])
		if s[0] != o.act: q.sees[o.id] = [o.act, m.tick]; if o.act != Act.NONE: _new_react(q)
func knows(m: MatchSim, q: Mind, id: int) -> int:
	var s: Array = q.sees.get(id, [Act.NONE, 0])
	return s[0] if m.tick - s[1] >= q.react else Act.NONE

## Before rim contact only the public prior is used; afterwards a delayed, noisy prediction.
func _watch_rebound(m: MatchSim) -> void:
	if m.bstate == B.SHOT and not m.shot.is_empty() and shot_seen != m.shot.tick:
		shot_seen = m.shot.tick; land_t = 0
		var k := 0 if m.shot.pts == 3 else (2 if m.shot.kind in [Act.LAYUP, Act.DUNK] else 1)
		learn(m.shot.by, k); _adapt(m)
		var from: Vector2 = m.players[m.shot.by].pos
		var d := from.length()
		var away := -from.normalized()
		var deep := lerpf(0.9, 1.9, clampf(d / 7.0, 0.0, 1.0))
		land = Vector2(away.x * deep, maxf(0.35, away.y * deep * 0.6 + 1.1))
	elif m.bstate in [B.REBOUND, B.LOOSE, B.BLOCKED] and m.tick >= land_t:
		land_t = m.tick + 10
		var v := m.ball.predict(2.35 if m.bstate == B.REBOUND else 0.9, 2.0)
		land = Court.clamp_in(Vector2(v.x, v.z), -0.2)

## He slows down evenly on the way to his spot (CR-039): the pace depends on how far it still is, not on how fast he runs now, so it cannot chatter,
## and there is no line at which he stops dead or starts again.
const ARRIVE := 9.0                         # m/s2 he plans to brake with
const SETTLE := 9.0                         # 1/s close to the spot
func steer(p: PlayerSim, it: Intent, to: Vector2, sprint := false, slack := 0.18) -> void:
	var d := to - p.pos
	var l := d.length()
	ran[p.id] = sprint and l > (0.8 if ran[p.id] else 1.4) and p.stamina > (8.0 if ran[p.id] else 14.0)
	it.sprint = ran[p.id]
	var x := l - slack * 0.3
	if x <= 0.0: it.move = Vector2.ZERO; return
	var top := p.vmax * (1.0 if it.sprint else 0.72)
	if p.stance: top = minf(top, p.vmax * p.shuffle)
	it.move = d / l * minf(1.0, minf(sqrt(2.0 * ARRIVE * x), SETTLE * x) / top)

## Nobody turns his push round from one tick to the next: a complete turn of mind takes a quarter of a second.
const MIND := 0.14
func _smooth(m: MatchSim, p: PlayerSim, it: Intent) -> void:
	if it.guard != low[p.id][0]: 
		low[p.id][1] += 1
		if low[p.id][1] >= 9: low[p.id] = [it.guard, 0]
	else: low[p.id][1] = 0
	it.guard = low[p.id][0]          # up or down takes a moment to decide
	if p.busy() or p.air or m.owner == p.id: went[p.id] = it.move; return          # with the ball the stick is a command: it tells a lay-up from a jump shot
	went[p.id] = (went[p.id] as Vector2).move_toward(it.move, MIND); it.move = went[p.id]

## Bend a path around bodies that stand in the way.
func avoid(m: MatchSim, p: PlayerSim, it: Intent, ignore := -1) -> void:
	if it.move.length() < 0.2: return
	var dir := it.move.normalized()
	for o in m.players:
		if o == p or o.id == ignore: continue
		var d := o.pos - p.pos
		var along := d.dot(dir)
		if along <= 0.0 or along > 1.5: continue
		var side := dir.x * d.y - dir.y * d.x
		if absf(side) > 0.72: continue
		var turn := Vector2(dir.y, -dir.x) * signf(side if side != 0.0 else 1.0)
		it.move = (it.move + turn * 0.75 * (1.0 - along / 1.5)).limit_length(1.0)

func open_dist(m: MatchSim, p: PlayerSim) -> float:
	var r := 9.0
	for o in m.opp_team(p.team): r = minf(r, o.pos.distance_to(p.pos))
	return r

## Chance that a pass arrives. Fitted to about 37 000 passes of simulated matches, forced ones and the computer's own, and checked on 9 000 others (docs/08 section 3.1).
## Per kind (chest, lob): what the man who guards the passer does [bias, gap, metres of flight to him, passing], what anybody else does [bias, gap,
## metres to him, metres behind him], and the pass itself [bias, metres, speed of the receiver].
const SAFE := [[-2.84, -3.65, 1.68, -1.38, -0.71, -3.88, 0.33, 0.11, 7.57, -0.43, -0.75], [-2.57, -2.65, 1.71, -1.08, -0.97, -2.61, -0.19, 0.14, 4.52, 0.21, -0.72]]
const WINDUP := 0.117
static func _sig(z: float) -> float: return 1.0 / (1.0 + exp(-z))
static func flight(l: float, kind: int) -> float: return 0.62 + 0.045 * l if kind == 1 else maxf(0.18, l / 11.5)
## Where the receiver will have the ball if it is thrown now (BallPlay.release_pass does the same).
static func catch_point(from: PlayerSim, to: PlayerSim, kind := 0) -> Vector2:
	var b := to.pos
	for _i in 3: b = Court.clamp_in(to.pos + to.vel * (WINDUP + minf(flight(from.pos.distance_to(b), kind), 0.7) * 0.85), 0.35)
	return b
func pass_safety(m: MatchSim, from: PlayerSim, to: PlayerSim, kind := 0) -> float:
	var a := from.pos + from.vel * 0.1; var b := catch_point(from, to, kind); var l := maxf(a.distance_to(b), 0.1); var tt := flight(l, kind); var w: Array = SAFE[kind]
	var ok := _sig(w[8] + w[9] * l + w[10] * to.vel.length())
	for o in m.opp_team(from.team):
		var u := clampf((o.pos - a).dot(b - a) / (l * l), 0.0, 1.0); var on := o.pos + o.vel * minf(WINDUP + u * tt, 0.35)
		u = clampf((on - a).dot(b - a) / (l * l), 0.0, 1.0); var gap := (a + (b - a) * u).distance_to(on)
		if from.pos.distance_to(o.pos) < BallPlay.CLOSE: ok *= 1.0 - _sig(w[0] + w[1] * gap + w[2] * u * l + w[3] * (from.data.passing - 70) / 20.0)
		else: ok *= 1.0 - _sig(w[4] + w[5] * gap + w[6] * u * l + w[7] * (1.0 - u) * l)
	return ok

## Share of a bell curve with spread s that lies within a on both sides: his releases are drawn from one (AIOffense._start_shot).
static func within(a: float, s: float) -> float: return sqrt(1.0 - exp(-2.0 / PI * a * a / (s * s)))

## How well a jump shot from there will be guarded when it leaves the hand: the defenders do not stand still in the meantime. Fitted to 19 000 shots of simulated
## matches (docs/08 section 3.1), once for the man with the ball, once for one who has yet to catch it; wait: seconds until he has it.
## [metres he comes nearer, the same per second of wait, per m/s of speed towards the shooter, nearest he gets, height of the curve, its width, angle]
const GUARDS := [[0.49, 0.0, 0.10, 0.52, 1.70, 2.04, -1.13], [-5.2, 8.37, 1.09, 0.46, 0.65, 11.52, -0.01]]
static func guarded_in(m: MatchSim, p: PlayerSim, at: Vector2, wait := 0.0) -> float:
	var w: Array = GUARDS[1 if wait > 0.0 else 0]; var hd := -at.normalized(); var c := 0.0
	for o in m.opp_team(p.team):
		var d := o.pos - at; var l := maxf(d.length(), 0.01); var x := maxf(l + w[2] * o.vel.dot(d / l) - w[0] - w[1] * wait, minf(l, w[3]))
		for s in m.mates(p):                                # a team-mate's body is in his way: he has to go round it
			var r := s.pos - at; var along := r.dot(d) / (l * l)
			if along > 0.1 and along < 1.0 and (r - d * along).length() < 0.55: x = maxf(x, minf(l, x + 0.9))
		var front := lerpf(0.30, 1.0, clampf((hd.dot(d / l) + w[6] + 0.35) / 1.1, 0.0, 1.0))
		c = maxf(c, pow(clampf(1.0 - (x - 0.62) / w[5], 0.0, 1.0), 1.15) * front * w[4] * lerpf(0.74, 1.18, (o.data.defense - 40) / 55.0))
	return clampf(c, 0.0, 1.0)

## The computer times a long shot a little worse than a short one, so the open twelve-footer has its use.
static func far_nerves(d: float) -> float: return lerpf(0.72, 1.14, clampf((d - 3.0) / 4.0, 0.0, 1.0))
const FINISH := 3.3                     # from here a shot is a lay-up or a dunk (Moves._choose_finish), never a jumper
## 1 when a defender stands between that spot and the basket, 0 when the way is free. What decides a lay-up is who is in front, not who is near.
## t: seconds until he can go up; a defender who is beside or in front of him now may be back between him and the basket by then.
func in_the_way(m: MatchSim, p: PlayerSim, at: Vector2, more := 0.0, t := 0.0) -> float:
	var u := -at.normalized(); var r := 0.0; var wide := 0.95 + more - 0.1 * clampf(p.vel.dot(u), 0.0, 4.0)      # a runner gets past a man he would not get past from a standstill
	var run := 4.0 * maxf(0.0, t - 0.35)
	for o in m.opp_team(p.team):
		var d := o.pos - at; var along := d.dot(u); var off := absf(d.x * u.y - d.y * u.x)
		if along <= 0.1 or along >= at.length() + 0.4:
			if run <= 0.0: continue
			off = (d - u * 0.6).length()
		r = maxf(r, clampf((wide - maxf(0.0, off - run)) / 0.5, 0.0, 1.0))
	return r

## catch: he has yet to receive the ball; he stands when he shoots, and the defence moves while it is in the air.
func shot_value(m: MatchSim, q: Mind, p: PlayerSim, at: Vector2, c: float, catch := false, t := 0.0) -> float:
	var d := at.length(); var fed := p.fed(m.tick + 30)
	if m.owner >= 0 and m.owner != p.id and m.players[m.owner].team == p.team: fed = clampf((m.players[m.owner].data.passing - 70) / 25.0, 0.0, 1.0)          # the shot he would get from this passer
	if d < FINISH:
		var mk := clampf(0.95 - 0.78 * in_the_way(m, p, at, 0.45 if catch else 0.0, t) - 0.12 * c - 0.0025 * (80 - p.data.layup) + 0.06 * fed * (1.0 - in_the_way(m, p, at, 0.0, t)), 0.1, 0.97)
		return (mk * Hype.likely(m, false, true, p) + (1.0 - mk) * 0.28 * 0.9) * (AIOffense.TWO if AIOffense.need_three(m, q) else 1.0)
	var three := Court.is_three(at)
	var r: float = p.data.three if three else p.data.mid
	var s: float = q.L.time_ms * far_nerves(d)
	var pp := within(Shooting.window(r, c, d), s)
	var pg := within(66.0, s)
	var mk := 0.0
	for k in 3:
		var w: float = [pp, pg - pp, 1.0 - pg][k]
		mk += w * (Shooting.make_bad(d, c) if k == 2 else 1.0) * Shooting.make_prob(0.0 if k == 2 else minf(Shooting.sigma(d, k, c) * Shooting.under(r, c) * BallPlay.steady(fed, c) * (1.0 + 0.07 * (0.0 if catch else 0.36 * p.vel.length())), 1.0), d)
	var v := mk * Hype.likely(m, three, false, p) + (1.0 - mk) * 0.22 * 0.9
	if catch and d < FINISH + 1.2 and in_the_way(m, p, at, 0.45, t) == 0.0: v = maxf(v, Hype.likely(m, false, true, p) * clampf(0.80 - 0.0025 * (80 - p.data.layup), 0.1, 0.97))      # one step and he is at the rim
	return v * AIOffense.TWO if not three and AIOffense.need_three(m, q) else v

func pick(options: Array, temp: float) -> Dictionary:        # softmax over the best three
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.u > b.u)
	var top := options.slice(0, 3)
	var tot := 0.0
	for o in top: o["w"] = exp((o.u - top[0].u) / maxf(temp, 0.02)); tot += o.w
	var x := rng.randf() * tot
	for o in top:
		x -= o.w
		if x <= 0.0: return o
	return top[0]
