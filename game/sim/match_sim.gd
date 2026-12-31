class_name MatchSim
extends RefCounted
## Whole match on a fixed 60 Hz tick. Owns score, clocks, phase and possession; ball play lives in BallPlay, moves in Moves.
enum Phase { CHECK, LIVE, DEAD, OVER }
enum B { DEAD, HELD, DRIBBLE, PASS, SHOT, BLOCKED, REBOUND, LOOSE, SCORING, OUT }
const DEAD_TICKS := 52                  # after a basket or a whistle: time to see the net and hear the call, no more (CR-022)
const TOSS := 28                        # the check ball in the air
const CHECK_MAX := 170
const PUSH := 0.8                       # m/s, the most a body in the way is shoved along (docs/07 §8)

var rng := RandomNumberGenerator.new()
var tick := 0
var n := 3                              # players per side
var players: Array[PlayerSim] = []
var phase: int = Phase.CHECK
var phase_t := 0
var score := [0, 0]
var fouls := [0, 0]
var clock := 180.0
var shot_clock := 12.0
var target := 21                        # points to win, 0 = none
var pointed := [false, false]             # match point has been called for this side
var overtime := false
var offense := 0
var next_offense := 0
var cleared := true
var over_reason := ""
var winner := -1
var free := false                        # a free court: nothing ever stops play (CR-025)
var fetch := false                       # free court: the player has asked for the ball
var contest: Shootout                   # a shooting contest is going on (CR-066), else null
var practice := false                   # endless, no clocks, ball always returns to player 0
var use_shot_clock := true
var shot_len := 12.0                     # length of the shot clock. Without one it runs all the same, unseen and down to HURRY only, so that nobody dribbles for ever (CR-065)
var keep := false                        # who scores attacks again
var margin := 0                          # points one has to be ahead to win by the target
var take_out := true                     # a ball that was won has to go behind the arc first
var foul_limit := 5                      # from this team foul on the others get a point as well, 0 = never
var over_kind := "golden"                    # overtime: "golden" the next basket wins, "four" the first four points
var over_from := [0, 0]                 # the score when overtime began
var deuced := false
const HURRY := 3.0
const UNSEEN := 12.0                     # the last play after the horn is whistled by it, so it is as long as the usual one
var ease := 0.0                         # how much of a hand he gets in defence, 0..1 (HoopEase, CR-234)
var brick := Vector2.INF                # an exercise wants a miss: so far beside the middle of the ring, in the frame of the shooter (BbDrill, CR-239)
var human_id := -1                      # receives the check ball
# ball
var ball := BallSolver.new()
var bstate: int = B.DEAD
var owner := -1
var possession := 0
var last_touch := -1
var from_shot := false                  # the free ball comes from a shot and nobody has touched it since
var db := {}                            # dribble cycle
var dribble_used := false
var hold_blend := 0                     # ticks left to settle a caught ball into the hands
var shot := {}                          # current shot, survives until resolved
var passing := {}                       # current pass
var free_age := 0
var clock_pending := false
var shot_pending := false
var last_play := false                  # fouled on the last shot: one more possession, the game clock stays at 0
var last_ticks := 0
const LAST_MAX := 3600                  # live ticks of all such possessions together, so that a match always ends
var fumble_lock := {}                   # id -> tick until which the player cannot take the ball
var events: Array[Dictionary] = []
var stats: Array[Dictionary] = []
var hype := [0.0, 0.0]                  # momentum of the two teams, 0..100 (Hype)
var fire := [0, 0]                      # ticks a team still is on fire
var recent := [[], []]                  # the last plays of each team
var broke := {}                         # attacker id -> tick at which he broke the ankles of a man
var faked := {}                         # attacker id -> tick of his last fake that nobody has fallen for yet
var bank := [0, 0]                      # what the tricks of each side have put by (Hype, CR-240)
var tricks := []                        # the tricks of this attack
var tricks_of := -1
var lit := [[], []]                     # who of each side has scored in this round (Hype, CR-241)
var house := ""                         # rule of the day, Hype.HOUSE

func setup(home: Array, away: Array, seed_: int, opts := {}) -> void:
	rng.seed = seed_
	n = home.size()
	players.clear(); stats.clear()
	for i in home.size() + away.size():
		var p := PlayerSim.new()
		p.setup(i, 0 if i < home.size() else 1, home[i] if i < home.size() else away[i - home.size()])
		players.append(p)
		stats.append({"pts": 0, "fgm": 0, "fga": 0, "tpm": 0, "tpa": 0, "reb": 0, "ast": 0, "stl": 0, "blk": 0, "tov": 0, "dunk": 0, "perfect": 0, "touch": 0})
	clock = opts.get("time", 180.0); target = opts.get("target", 21); house = opts.get("house", ""); if n < 2 and house == "share": house = ""          # nobody to share with (CR-241)
	practice = opts.get("practice", false); free = practice and opts.get("free", false); human_id = opts.get("human", -1); ease = opts.get("ease", 0.0)
	use_shot_clock = opts.get("shot_clock", true) and not practice; shot_len = opts.get("shot_seconds", 12.0) if use_shot_clock or practice else UNSEEN; shot_clock = shot_len
	keep = opts.get("keep", false); margin = opts.get("margin", 0); over_kind = opts.get("overtime", "golden"); take_out = opts.get("clear", true); foul_limit = opts.get("fouls", 5)
	offense = opts.get("first", rng.randi() % 2 if away.size() > 0 else 0)
	next_offense = offense
	score = (opts.get("score", [0, 0]) as Array).duplicate()          # a match that is taken over near its end (CR-084)
	if opts.get("golden", false): overtime = true; clock = 0.0; over_from = score.duplicate()
	for p in players:
		p.pos = check_spot(p) + Vector2(0, 0.6); p.face = Court.yaw(-p.pos)
	contest = Shootout.new() if opts.get("contest", false) else null
	if contest: contest.begin(self); return
	_begin_check()
	if away.size() > 0: ball.pos = BallPlay.hold_point(matchup(handler(offense)))          # the man who guards the start checks the ball (CR-046)

## An exercise begins (CR-239): everybody at his spot, standing, the ball in the hands of one of them.
func arrange(spots: Array, who: int) -> void:
	for p in players:
		Moves.lost_ball(self, p); p.finish(); p.pos = spots[p.id]; p.was = p.pos; p.vel = Vector2.ZERO; p.y = 0.0; p.vy = 0.0; p.air = false; p.slow = 0; p.stamina = 100.0; p.stance = false; p.hands_up = false; p.screening = false
		p.face = Court.yaw((spots[who] as Vector2) - p.pos) if p.id != who else Court.yaw(-p.pos)
	fumble_lock.clear(); broke.clear(); faked.clear(); shot = {}; passing = {}; clock_pending = false; shot_pending = false; picker = -1; tossed = false; friends = []; offense = players[who].team; next_offense = offense; owner = -1; brick = Vector2.INF
	ball.vel = Vector3.ZERO; ball.pos = BallPlay.hold_point(players[who]); BallPlay.give(self, players[who]); cleared = true; shot_clock = shot_len; phase = Phase.LIVE; phase_t = 0

func rules() -> Dictionary: return {"shot_clock": use_shot_clock or practice, "shot_seconds": shot_len, "keep": keep, "margin": margin, "overtime": over_kind, "house": house}

func team_of(id: int) -> Array:
	return players.filter(func(p: PlayerSim) -> bool: return p.team == players[id].team)

func opp_team(t: int) -> Array[PlayerSim]:
	var r: Array[PlayerSim] = []
	for p in players: if p.team != t: r.append(p)
	return r

func mates(p: PlayerSim) -> Array[PlayerSim]:
	var r: Array[PlayerSim] = []
	for q in players: if q.team == p.team and q != p: r.append(q)
	return r

func emit(type: String, who := -1, d := {}) -> void:
	d["type"] = type; d["who"] = who; d["tick"] = tick
	events.append(d)

## Player that starts with the ball for a team.
func handler(team: int) -> PlayerSim:
	if human_id >= 0 and players[human_id].team == team: return players[human_id]
	var best: PlayerSim = null
	for p in players:
		if p.team == team and (best == null or p.data.handle > best.data.handle): best = p
	return best

var wings_swapped := false               # the two wings take the side they are nearer to, so nobody has to cross the floor (CR-022)
func _pick_wings() -> void:
	var cost := [0.0, 0.0]
	for k in 2: wings_swapped = k == 1; for p in players: cost[k] = maxf(cost[k], p.pos.distance_to(check_spot(p)))
	wings_swapped = cost[1] < cost[0]
func check_spot(p: PlayerSim) -> Vector2:
	var h := handler(next_offense)
	var off: Array[Vector2] = [Vector2(0, 7.7), Vector2(-5.3, 4.7), Vector2(4.4, 4.9)]
	var order: Array[PlayerSim] = [h]
	for q in players: if q.team == next_offense and q != h: order.append(q)
	if wings_swapped and order.size() == 3: order = [h, order[2], order[1]]
	if p.team == next_offense: return off[order.find(p)]
	var d := matchup(p, order)
	var o := off[order.find(d)]
	return o + (Court.HOOP - o).normalized() * 1.45

## Defender to attacker pairing by size, stable for the whole match.
func matchup(p: PlayerSim, _order := []) -> PlayerSim:
	var a: Array = team_of(p.id); var b: Array = []
	for q in players: if q.team != p.team: b.append(q)
	if b.is_empty(): return p
	a.sort_custom(func(x: PlayerSim, y: PlayerSim) -> bool: return x.data.height * 1000 + x.id < y.data.height * 1000 + y.id)
	b.sort_custom(func(x: PlayerSim, y: PlayerSim) -> bool: return x.data.height * 1000 + x.id < y.data.height * 1000 + y.id)
	return b[a.find(p) % b.size()]

# ---------------------------------------------------------------- tick
func step(intents: Array) -> void:
	tick += 1
	for i in players.size():
		var p := players[i]; p.intent.copy_from(intents[i]); p.was = p.pos; p.calling = maxi(p.calling, p.intent.hand)
		if p.intent.no: p.refuses = 40
	if contest: contest.allow(self, players[0].intent)
	match phase:
		Phase.LIVE: _live()
		Phase.CHECK: _check()
		Phase.DEAD, Phase.OVER: _dead()
	phase_t += 1
	for p in players:
		p.prev_shoot = p.intent.shoot; p.prev_pass = p.intent.pass_ball; p.prev_skill = p.intent.skill; p.prev_ult = p.intent.ult
		if p.calling > 0: p.calling -= 1
		if p.refuses > 0: p.refuses -= 1

func _live() -> void:
	Ult.tick(self); Hype.tick(self)
	var turn := players.duplicate(); if tick % 2: turn.reverse()          # nobody always goes first
	for p in turn: Moves.control(self, p)
	if owner >= 0: turn.erase(players[owner]); turn.push_front(players[owner])      # a release beats a steal in the same tick, whoever stands where (docs/07 §4)
	for p in turn:
		Moves.update(self, p)
		if phase != Phase.LIVE: break        # a whistle ends the play at once
	for p in players: if p.info.has("new"): p.info.erase("new"); emit("QUEUED", p.id, {"what": p.info.k})
	if owner >= 0 and not practice: BallPlay.mind_the_line(players[owner])
	_separate()
	if phase != Phase.LIVE: _loose_physics(); return
	BallPlay.update(self)
	for p in players: if (tick + p.id) % 2 == 0 and p.data.has("arts"): Arts.watch(self, p)
	if contest: contest.tick(self); return
	if phase == Phase.LIVE: Hype.decided(self)
	if phase == Phase.LIVE: _clocks()

func _clocks() -> void:
	if practice: return
	if last_play:
		last_ticks += 1
		if last_ticks > LAST_MAX: emit("LAST_PLAY_LIMIT"); _end_period(); return
	elif not clock_pending:
		clock = maxf(0.0, clock - Court.TICK)
		if clock == 0.0 and not overtime:
			emit("HORN")
			clock_pending = true
	if clock_pending and not (bstate == B.SHOT or bstate == B.REBOUND and not shot.is_empty()):
		_end_period(); return
	if (use_shot_clock or last_play) and not shot_pending and shot_clock > 0.0 and not (bstate == B.REBOUND) and bstate != B.LOOSE:
		shot_clock = maxf(0.0, shot_clock - Court.TICK)
		if shot_clock == 0.0:
			if bstate == B.SHOT: shot_pending = true
			else: violation("SHOT_CLOCK")
	elif not use_shot_clock and bstate != B.REBOUND and bstate != B.LOOSE: shot_clock = maxf(minf(HURRY, shot_clock), shot_clock - Court.TICK)
	if shot_pending and bstate != B.SHOT: violation("SHOT_CLOCK")

func _end_period() -> void:
	last_play = false
	if score[0] == score[1]:
		overtime = true; clock_pending = false; clock = 0.0; over_from = score.duplicate()
		emit("OVERTIME"); next_offense = rng.randi() % 2; dead("OVERTIME")
	else: finish("TIME")

func finish(why: String) -> void:
	over_reason = why; winner = 0 if score[0] > score[1] else 1
	phase = Phase.OVER; phase_t = 0; tossed = false; picker = -1          # or the last basket hangs in the ring: a ball on its way to a man is not left to itself (KI-99)
	if not _drop() and bstate != B.SCORING: bstate = B.DEAD
	emit("GAME_OVER", -1, {"winner": winner})
	for p in players:
		p.stance = false; p.hands_up = false; p.screening = false          # the losers do not stand there with their arms in the air
		if p.team == winner and not p.air: p.start(PlayerSim.Act.CELEBRATE, {"len": 100000, "v": p.id % 3})

func violation(why: String) -> void:
	if clock_pending: _end_period(); return            # the game clock comes first: no ruling after the last play
	emit("VIOLATION", owner, {"why": why})
	next_offense = 1 - offense
	if owner >= 0: stats[owner].tov += 1; Hype.lost(self, offense)
	dead(why)

func dead(_why: String) -> void:
	if clock_pending: _end_period(); return            # the last play is over
	if last_play and next_offense != offense: _end_period(); return
	phase = Phase.DEAD; phase_t = 0; shot_pending = false; picker = -1; tossed = false
	if _drop(): pass
	elif bstate != B.SCORING: bstate = B.DEAD
	owner = -1; passing = {}; friends = []; together = 0; close_by = 0; _pick_wings()
	for p in players: p.stance = false; p.hands_up = false; p.screening = false          # nobody guards anybody now: they stand up and walk (CR-046)

## The holder lets the ball fall when play stops.
func _drop() -> bool:
	if owner < 0: return false
	var v := players[owner].vel * 0.5
	bstate = B.DEAD; ball.vel = Vector3(v.x, -0.5, v.y); owner = -1
	return true

## Has this side won? The reason, or "" (CR-065). Every basket, every bonus point and every point for a stop asks here.
func decided_by(t: int) -> String:
	if overtime: return "GOLDEN" if (score[t] - over_from[t] >= 4 if over_kind == "four" else score[t] > score[1 - t]) else ""
	return "TARGET" if target > 0 and score[t] >= target and score[t] - score[1 - t] >= margin else ""
func scored(pts: int, who: int, extra := {}) -> void:
	var team: int = players[who].team if who >= 0 else offense
	var three := pts == 3; var by := Hype.cash(self, team); pts += by; if by > 0: extra["bank"] = by
	if who >= 0 and Hype.dark(self, players[who]): var all := Hype.light(self, players[who]); pts += all; extra["lit"] = n if all > 0 else lit[team].size(); extra["share"] = all
	score[team] += pts
	if who >= 0:
		stats[who].pts += pts
	extra["pts"] = pts; extra["team"] = team
	if who >= 0: Ult.gain(self, players[who], 35.0 if extra.get("kind", 0) == PlayerSim.Act.DUNK else (38.0 if extra.get("three", three) else 28.0))
	if extra.get("assist", -1) >= 0: Ult.gain(self, players[extra.assist], 30.0)
	emit("BASKET", who, extra)
	bstate = B.SCORING; owner = -1; passing = {}
	next_offense = team if practice or keep else 1 - team
	if free: return                          # the ball drops through the net and is anybody's
	if practice: dead("BASKET"); return
	var why := decided_by(team); if why != "": finish(why); return
	if clock_pending or last_play: _end_period(); return
	call_point(); dead("BASKET"); if who >= 0 and meets: friends = [who]; together = 0; close_by = 0; meet_to = 0

## One more basket of two and this side has won (CR-029 B1). Said once a match for each side.
func match_point(t: int) -> bool: return target > 0 and not practice and not overtime and phase != Phase.OVER and score[t] > 0 and score[t] >= target - 2 and score[t] + 2 - score[1 - t] >= margin
func call_point() -> void:
	if not deuced and target > 0 and not overtime and maxi(score[0], score[1]) >= target: deuced = true; emit("DEUCE")          # there, and not far enough ahead
	for t in 2: if match_point(t) and not pointed[t]: pointed[t] = true; emit("MATCH_POINT", -1, {"team": t, "both": match_point(1 - t)})

func foul(by: PlayerSim, on: PlayerSim, _shooting := false) -> void:
	fouls[by.team] += 1
	emit("FOUL", by.id, {"on": on.id, "count": fouls[by.team]})
	next_offense = on.team
	if clock_pending: clock_pending = false; last_play = true; emit("LAST_PLAY", on.id)          # the horn has gone, the foul still gives the ball
	if foul_limit > 0 and fouls[by.team] >= foul_limit:             # street bonus: one point and the ball
		score[on.team] += 1; stats[on.id].pts += 1
		emit("BONUS", on.id)
		if decided_by(on.team) != "": finish("TARGET"); return
		call_point()
	dead("FOUL")

## The attack ran a man over (CR-224): it counts as a team foul and the ball goes over. No bonus for it, as in the book.
func charge(by: PlayerSim, on: PlayerSim) -> void:
	fouls[by.team] += 1; stats[by.id].tov += 1; Hype.lost(self, by.team); shot = {}
	emit("CHARGE", by.id, {"on": on.id, "count": fouls[by.team]}); next_offense = on.team; dead("CHARGE")

## Play has stopped: the nearest man goes for the ball, takes it out of the air or off the floor and throws it out to whoever starts the next attack. It never flies there by itself (CR-038).
var picker := -1
var tossed := false
const THROW := 34                        # ticks after the whistle before he throws: the net and the cheer first
const PATIENCE := 14                     # ticks of the check for which he waits until nobody stands in the line
const FETCH_MAX := 45                    # ticks of the check after which he throws, whatever the other one is doing
const OWN_FETCH := 5.5                   # m from where he starts
const FETCH_LAST := 110                  # and after which it comes by itself: nobody could get at it
func _fetch() -> void:
	if owner < 0 and (picker < 0 and phase_t >= 2 or phase_t % 8 == 7):          # looked at again until somebody has it: the best man may have been in the air
		var best := 99.0; var h := handler(next_offense if phase == Phase.DEAD else offense); var who := -1; var at := Court.flat(ball.pos + ball.vel * 0.25)
		for p in players:
			if p == h and at.distance_to(check_spot(h)) > OWN_FETCH or p.air or p.busy(): continue          # what rolls away behind the man who starts he fetches himself (CR-203)
			var d := p.pos.distance_to(at) + at.distance_to(check_spot(p)) * 0.8 + (2.0 if matchup(p) == h else 0.0) + (0.0 if p == h else 1.5) - (1.5 if p.id == picker else 0.0) + (0.8 if friends.size() == 2 and p.id in friends else 0.0)          # near the ball, and with little to walk afterwards (before CR-203 that counted too little: one ran after it for ten metres and everybody waited); not the man who has to guard the start; and a throw takes time as well
			if d < best: best = d; who = p.id
		if who >= 0: picker = who if _in_time(players[who], at) else -1          # it flew into the far corner and nobody would be back in time: somebody at the fence throws it in
	if picker < 0: return
	if owner < 0 and not _at_it(players[picker]):          # it comes by somebody else: he takes it, he does not watch it roll away (CR-203)
		var h := handler(next_offense if phase == Phase.DEAD else offense)
		for p in players: if p != h and matchup(p) != h and not (friends.size() == 2 and p.id in friends) and _at_it(p): picker = p.id; break
	var q := players[picker]
	if owner == picker:
		var to := BallPlay.hold_point(q)
		if hold_blend > 0: hold_blend -= 1; to = BallPlay._bring_in(self, q, to, 1.0 / (hold_blend + 1.0))
		ball.pos = to; ball.vel = Vector3.ZERO
	elif _at_it(q):
		owner = picker; last_touch = picker; bstate = B.DEAD; hold_blend = 6; ball.netted = false

## There, throw it, and back near his own place before the check has lasted too long?
func _in_time(p: PlayerSim, at: Vector2) -> bool:
	var t := phase_t + (0 if phase == Phase.DEAD else DEAD_TICKS); var run := p.pos.distance_to(at) + maxf(at.distance_to(check_spot(p)) - 2.3, 0.0) * float(p != handler(next_offense if phase == Phase.DEAD else offense))
	return players.size() < 3 or t + 45.0 + run / (p.vmax * 0.85) * 60.0 < DEAD_TICKS + CHECK_MAX - 10.0
func _at_it(q: PlayerSim) -> bool: return not q.busy() and not q.air and q.pos.distance_to(Court.flat(ball.pos)) < 0.75 + ball.vel.length() * 0.03 and ball.pos.y > 0.15 and ball.pos.y < q.data.height + 0.25
## May he throw it out now? He looks at the man, the man looks his way, and nobody stands in the line (CR-046).
func _facing(q: PlayerSim, h: PlayerSim) -> bool:
	var a := Court.yaw(h.pos - q.pos); return absf(wrapf(a - q.face, -PI, PI)) < 0.7 and (absf(wrapf(a + PI - h.face, -PI, PI)) < 1.2 or _nearly_there(q, h))
## He is still running to his place with his back to the ball, but will be there when it comes: it is thrown now and he turns for it (CR-203). Waiting for him to stand there first cost half a second after every basket.
func _nearly_there(q: PlayerSim, h: PlayerSim) -> bool:
	var far := h.pos.distance_to(check_spot(h)); return h.vel.length() > 2.0 and h.pos.distance_to(q.pos) > 3.0 and far - 0.5 < h.vel.length() * TOSS * Court.TICK
func _lane(from: Vector2, h: PlayerSim) -> bool:
	for p in players:
		if p != h and p.id != picker and p.pos.distance_to(from) > 0.42 and Geometry2D.get_closest_point_to_segment(p.pos, from, h.pos).distance_to(p.pos) < 0.50: return false
	return true
## The man a free ball is meant for, or -1.
func receiver() -> int:
	if phase != Phase.LIVE: return handler(next_offense if phase == Phase.DEAD else offense).id if tossed else picker
	return int(passing.get("to", -1)) if bstate == B.PASS else -1
## A pass is in the air to this man, and he will have it in his hands on the floor.
func coming(i: int) -> bool: return phase == Phase.LIVE and bstate == B.PASS and passing.get("to", -1) == i and passing.get("kind", 0) != 3
## The man who starts turns to the ball when he is nearly there, or when it is in the air; he does not run on with his back to it.
func _await(p: PlayerSim, h: PlayerSim, want: Vector2, look: float, turn: float) -> void:
	if p != h or owner == h.id or not tossed and (owner < 0 or p.pos.distance_to(check_spot(p)) > 1.5): p.motor(want, look, turn); return
	var at := Court.flat(ball.pos) - p.pos; p.motor(want * lerpf(0.8, 1.0, clampf(want.normalized().dot(at.normalized()) + 0.5, 0.0, 1.0)), Court.yaw(at), 11.0)

## The ball from the floor to the hands of the man who starts: fetched, thrown, held. Runs through the end of one play and the check of the next.
func _bring() -> void:
	var h := handler(next_offense if phase == Phase.DEAD else offense); var hold := BallPlay.hold_point(h)
	if not tossed:
		if tick > 5: _fetch()
		if owner == h.id and picker == h.id:          # he has it already: nobody has to throw it
			if hold_blend == 0: tossed = true; possession += 1; bstate = B.HELD; last_touch = h.id
			return
		if owner >= 0 and hold_blend == 0 and not h.busy() and not h.air and phase_t + (0 if phase == Phase.DEAD else DEAD_TICKS) >= THROW and _facing(players[owner], h) and (_lane(players[owner].pos, h) or phase == Phase.CHECK and phase_t > PATIENCE) or phase == Phase.CHECK and (picker < 0 and (tick < 5 or players.size() == 1 or phase_t > 30) or owner >= 0 and hold_blend == 0 and phase_t > FETCH_MAX or phase_t > FETCH_LAST):
			var T := clampi(roundi(ball.pos.distance_to(hold) * 4.4), 14, TOSS)
			tossed = true; owner = -1; info_toss = {"from": ball.pos, "t": 0, "T": T, "arc": Court.G * T * T / 28800.0}
		return
	if owner != h.id:
		info_toss.t += 1
		var u: float = float(info_toss.t) / info_toss.T; var a: Vector3 = info_toss.from
		ball.pos = a.lerp(hold, u) + Vector3.UP * 4.0 * float(info_toss.arc) * u * (1.0 - u)
		if u >= 1.0: owner = h.id; possession += 1; bstate = B.HELD; last_touch = h.id
	else: ball.pos = hold
	ball.vel = Vector3.ZERO

## Where the man who fetches it wants to go: beside the ball, not on top of it. When he has it he turns to the man he throws it to.
func _fetch_walk(p: PlayerSim) -> void:
	if owner == p.id: p.motor(_walk_to(p, check_spot(p), p.vmax * 0.6), Court.yaw(handler(next_offense if phase == Phase.DEAD else offense).pos - p.pos), 10.0); return
	var at := Court.flat(ball.pos + ball.vel * 0.2); var gap := at - p.pos; var l := gap.length()
	p.motor(gap / l * minf(p.vmax, maxf(l - 0.40, 0.0) * 6.0) if l > 0.45 else Vector2.ZERO, Court.yaw(gap) if l > 0.05 else p.face, 9.0)

## After their basket the one who has scored and the nearest friend come together, slap hands and run to their places (CR-201). Only while nothing is played, the ball is on its way to the man who starts; who fetches it or waits for it has no time for this.
const MEET := [8, 76]                    # ticks after the basket: from here on, and no longer than this
const MEET_LATE := 48                    # who comes down from the ring has this many from there on
const MEET_SLACK := 24.0                 # ticks by which the reckoning is too careful: measured, play goes on as soon with a meeting as without
const MEET_FAR := 6.0                    # m: a friend further off cheers from where he is
const MEET_AT := 1.05                    # m between them when the hands meet
const MEET_ARMS := 18                    # ticks after the basket: before this no arm goes up
const MEET_HANDS := 23                   # ticks from where the arms start to come up until the palms have met: the arms come up while they still run (Fives.UP and STAY)
const MEET_STAY := 10                    # of which about so many are spent standing
static var meets := false          # not switched on yet: often enough and without a wait, both together, is still to be reached (CR-201)
const MEET_YIELD := 30                   # ticks after the basket: from here on they make way for the man who has to fetch the ball and cannot get by, or nobody could throw it out (CR-203)
const MEET_TURN := 0.38                   # rad: each with the right shoulder first; straight on, the arm would have to go across his own chest
var friends: Array = []                  # [who has scored, his friend]
var together := 0
var close_by := 0          # ticks of these in which they are near enough
var meet_to := 0
var meet_at := Vector2.ZERO
func _free_now(p: PlayerSim) -> bool: return (p.id != picker or tossed) and p != handler(next_offense) and not p.busy() and not p.air
## Ticks until play could go on, as far as one can tell: the ball has to be fetched, thrown and caught.
func _left(t: int) -> float:
	var s := 0.0; if tossed: s = info_toss.T - info_toss.t if owner < 0 else 0
	else: s = maxf(THROW - t, 0.0) + 28.0 + (0.0 if owner >= 0 or picker < 0 else players[picker].pos.distance_to(Court.flat(ball.pos)) * 12.0 + 6.0)
	return maxf(s, DEAD_TICKS + 33.0 - t)
## And until this one is where play waits for him.
func _need(p: PlayerSim, from := Vector2.INF) -> float:
	var far := (p.pos if from == Vector2.INF else from).distance_to(check_spot(p)) - (1.7 if matchup(p) == handler(next_offense) else 2.3); return 0.0 if far <= 0.0 else 9.0 + far / (p.vmax * 0.85) * 60.0
## Where two of them meet with the least loss of time: on the way back to their places. [ticks until both could be there, place]
func _on_the_way(p: PlayerSim, q: PlayerSim) -> Array:
	var a := (p.pos + q.pos) * 0.5; var b := (check_spot(p) + check_spot(q)) * 0.5; var best := [INF, a]
	for i in 5:
		var to := a.lerp(b, i * 0.25); var go := 0.0; var back := 0.0
		for o: PlayerSim in [p, q]: go = maxf(go, 6.0 + maxf(o.pos.distance_to(to) - MEET_AT * 0.5, 0.0) / (o.vmax * 0.85) * 60.0); back = maxf(back, _need(o, to))
		if go + back < best[0]: best = [go + back, to]
	return best
func _in_his_way() -> bool:
	if picker < 0 or tossed or owner >= 0 or players[picker].vel.length() > 1.6: return false
	for i: int in friends: if Geometry2D.get_closest_point_to_segment(players[i].pos, players[picker].pos, Court.flat(ball.pos)).distance_to(players[i].pos) < 0.8: return true
	return false
func _meet() -> void:
	var t := phase_t + (0 if phase == Phase.DEAD else DEAD_TICKS); if friends.is_empty() or t < MEET[0]: return
	var p := players[friends[0]]; if meet_to == 0 and not p.busy() and not p.air: meet_to = maxi(MEET[1], t + MEET_LATE)
	if meet_to > 0 and t > meet_to or p.id == picker or t > MEET_YIELD and _in_his_way(): friends = []; return
	if friends.size() == 1:
		if not _free_now(p): return
		var best := _left(t) - MEET_STAY + MEET_SLACK; var who := -1          # play does not wait for them: only when both can be back in time
		for q in mates(p):
			if not _free_now(q) or q.pos.distance_to(p.pos) > MEET_FAR: continue
			var w := _on_the_way(p, q); if w[0] < best: best = w[0]; who = q.id; meet_at = w[1]
		if who < 0: return
		friends.append(who)
	var o := players[friends[1]]; if not _free_now(p) or not _free_now(o): friends = []; return
	if together == 0 and maxf(_need(p), _need(o)) > _left(t) + MEET_SLACK: friends = []; return          # once the hands are on their way up they do meet
	if t >= MEET_ARMS and (together > 0 or (o.pos - p.pos + (o.vel - p.vel) * Fives.UP).length() < Fives.FAR): together += 1; close_by += int(o.pos.distance_to(p.pos) < MEET_AT + 0.20); if together > MEET_HANDS and close_by >= 8 or together > MEET_HANDS + 18: friends = []
func _to_friend(p: PlayerSim) -> void:
	var d := players[friends[1] if p.id == friends[0] else friends[0]].pos - p.pos; var l := maxf(d.length(), 0.01)
	if l > 1.8 and p.pos.distance_to(meet_at) > MEET_AT * 0.5: var go := _walk_to(p, meet_at - d / l * MEET_AT * 0.5, p.vmax); if go.length() > 0.5: p.motor(go, Court.yaw(go), 9.0); return
	p.motor(d / l * (minf(sqrt((l - MEET_AT) * 5.0), p.vmax * 0.8) if l > MEET_AT else maxf((l - MEET_AT + 0.08) * 5.0, -1.6) if l < MEET_AT - 0.08 else 0.0), Court.yaw(d) + MEET_TURN, 7.0)
func _dead() -> void:
	if phase == Phase.DEAD: _bring(); _meet()
	for p in players:
		if p.act == PlayerSim.Act.CELEBRATE: p.motor(Vector2.ZERO, p.face); p.t += 1; continue
		if p.busy() or p.air: Moves.update(self, p); continue
		if p.id == picker and phase == Phase.DEAD and not tossed: _fetch_walk(p); continue
		if friends.size() == 2 and p.id in friends: _to_friend(p); continue
		var want := Vector2.ZERO
		if phase == Phase.DEAD and (phase_t > 6 or phase_t > 1 and p == handler(next_offense)): want = _walk_to(p, check_spot(p), p.vmax)
		_await(p, handler(next_offense), want, Court.yaw(want) if want.length() > 0.5 else p.face, 8.0)
	_separate()
	if owner < 0 and not tossed: _loose_physics()
	if phase == Phase.DEAD and phase_t >= DEAD_TICKS: _begin_check()

func _loose_physics() -> void:
	for _i in 4:
		var y := ball.pos.y; ball.step(Court.TICK / 4)
		if bstate == B.SCORING and not ball.netted and y >= Court.HOOP_Y and ball.pos.y < Court.HOOP_Y and Vector2(ball.pos.x, ball.pos.z).length() < Court.RIM_C: BallPlay.cords(ball); emit("NET")          # counted while it was still in the air, and here it does go in (CR-203)
		BallPlay.bodies(self)
	ball.gate.scored = false; ball.hit_rim = false; ball.hit_board = false
	if ball.hit_floor:
		if ball.hit_speed > 0.8: emit("BOUNCE", -1, {"v": ball.hit_speed})
		ball.hit_floor = false
	ball.hit_speed = 0.0
	if ball.invalid: ball.invalid = false; ball.pos = Vector3(0, 1, 3); ball.vel = Vector3.ZERO; emit("ERR_BALL_INVALID")
	BallPlay.fence(self)

func _walk_to(p: PlayerSim, to: Vector2, speed: float) -> Vector2:
	var d := to - p.pos; var l := d.length()
	if l < 0.12: return Vector2.ZERO
	var u := d / l
	for o in players:                      # round whoever stands in the way, not into him
		var r := o.pos - p.pos; var along := r.dot(u); var side := u.x * r.y - u.y * r.x
		if o != p and along > 0.0 and along < minf(1.6, l) and absf(side) < 0.8: u = (u + Vector2(u.y, -u.x) * (1.0 if side >= 0.0 else -1.0) * 0.9 * (1.0 - along / 2.2)).normalized(); break
	return u * minf(speed, l * (4.4 if p == handler(next_offense if phase == Phase.DEAD else offense) else 3.5))          # the man everybody waits for brakes late

func _begin_check() -> void:
	phase = Phase.CHECK; phase_t = 0
	offense = next_offense
	for p in players:
		Moves.lost_ball(self, p); p.slow = 0; p.stamina = minf(100.0, p.stamina + 15.0)
	var h := handler(offense)
	shot = {}; passing = {}; clock_pending = false; shot_pending = false
	if owner != handler(offense).id: bstate = B.DEAD
	if owner < 0 and picker < 0: tossed = false
	emit("CHECK", h.id)

func _check() -> void:
	var h := handler(offense)
	var ready := phase_t > 32
	_bring(); _meet()
	for p in players:
		if p.id == picker and not tossed and not p.busy() and not p.air: _fetch_walk(p); ready = false; continue
		var to := check_spot(p)
		if p.busy() or p.air: Moves.update(self, p); ready = false; continue
		var want := _walk_to(p, to, p.vmax)
		var look := Court.yaw(want) if want.length() > 1.5 else Court.yaw((Court.HOOP if p.team == offense else h.pos) - p.pos)
		if friends.size() == 2 and p.id in friends: _to_friend(p)
		else: _await(p, h, want, look, 10.0)
		p.stance = friends.is_empty() and tossed and p.team != offense and p.vel.length() < 1.2          # the ball is on its way to the man who starts: the defence gets down
		if p.pos.distance_to(to) > ((1.2 if Court.beyond_arc(p.pos) > 0.2 else 0.3) if p == h else (1.8 if matchup(p) == h else 2.4)): ready = false      # the handler is behind the line; the others come from the basket side and may still be on their last steps
	_separate()
	if owner < 0 and not tossed: _loose_physics()
	var most := CHECK_MAX + (30 if players.size() == 2 else 0)          # one against one the defender fetches the ball himself, throws it and still has to run back: he gets half a second more
	if (ready or phase_t > most) and owner == h.id:
		if phase_t > most: emit("CHECK_TIMEOUT")
		BallPlay.give(self, h)
		phase = Phase.LIVE; phase_t = 0; friends = []; cleared = true; shot_clock = shot_len
		emit("LIVE", h.id)
var info_toss := {}

## Extra speed (m/s) at which a heavy man with the ball walks a light defender back (CR-026): a centre against a guard about 1.8, equals nothing.
static func _power(p: PlayerSim, o: PlayerSim) -> float:
	return 1.8 * clampf((p.mass - o.mass - 6.0) / 38.0, 0.0, 1.0) * clampf((p.data.strength - o.data.strength + 30.0) / 70.0, 0.0, 1.0)
## Circles push apart by mass and strength; hard contact with a set body slows the driver.
func _separate() -> void:
	var shoved := {}
	var own := {}                          # speed of everyone who touches somebody, before the contact
	for p in players: if not p.air: p.ran = p.vel      # in the air: the speed he jumped with, whatever the contact took
	for it in 2:
		for i in players.size():
			for j in range(i + 1, players.size()):
				var a := players[i]; var b := players[j]
				if absf(a.y - b.y) > 1.2: continue
				var d := b.pos - a.pos
				var need := a.radius + b.radius + 0.05
				if a.y > 0.25 or b.y > 0.25: need -= 0.05       # in the air only the bodies themselves meet, not the arms held out for room
				var l := d.length()
				if l >= need: continue
				if a.act == PlayerSim.Act.DUNK and a.y > 0.25 and (Ult.on(a, "sky") or Arts.doing(a, "poster")) or b.act == PlayerSim.Act.DUNK and b.y > 0.25 and (Ult.on(b, "sky") or Arts.doing(b, "poster")): continue          # over everybody
				var nrm := d / l if l > 1e-4 else Vector2.RIGHT
				var wa: float = a.mass * (0.6 + a.data.strength / 125.0) * (1.6 if a.screening or a.stance else 1.0) * (2.5 if Ult.on(a, "gate") else 1.0)
				var wb: float = b.mass * (0.6 + b.data.strength / 125.0) * (1.6 if b.screening or b.stance else 1.0) * (2.5 if Ult.on(b, "gate") else 1.0)
				# each gives way by weight, but nobody is shoved along faster than PUSH: what is left over stops the one who runs in
				if not own.has(i): own[i] = a.vel.length()
				if not own.has(j): own[j] = b.vel.length()
				var over := need - l; var pa := PUSH; var pb := PUSH          # how fast a, b may be shoved
				if owner == a.id and a.team != b.team: pb += _power(a, b); wa *= 1.0 + _power(a, b) * 0.5
				elif owner == b.id and a.team != b.team: pa += _power(b, a); wb *= 1.0 + _power(b, a) * 0.5
				var ra := maxf(0.0, pa * Court.TICK + (a.pos - a.was).dot(nrm)); var rb := maxf(0.0, pb * Court.TICK - (b.pos - b.was).dot(nrm))
				var ba := Ult.on(a, "bull") and a.team != b.team; var bb := Ult.on(b, "bull") and a.team != b.team
				if ba != bb and not Ult.on(b if ba else a, "gate"):                        # the charging bull keeps his line, whoever is in it goes flying
					var o := b if ba else a; var c := a if ba else b; var out := nrm if ba else -nrm
					var side := c.vel.normalized().orthogonal(); side *= 1.0 if out.dot(side) >= 0.0 else -1.0          # thrown out of his way to the side, and faster than he comes: pushed ahead of him he would be run through (KI-41)
					var fly := (out * 0.6 + side * 0.8).normalized() if c.vel.length() > 1.0 else out; var fast := maxf(2.4, c.vel.dot(fly) + 0.8)
					o.pos += fly * minf(over / maxf(fly.dot(out), 0.4), 0.16); o.vel = fly * fast; own[o.id] = maxf(9.6, fast); own[c.id] = 9.0
					if not o.act in [PlayerSim.Act.STUMBLE, PlayerSim.Act.FALL] and not o.air: Ult.stagger(o); o.vel = fly * fast; emit("BUMP", a.id, {"with": b.id, "v": 5.0})
					continue
				var sa := over * wb / (wa + wb); var sb := over - sa
				if sa > ra: sa = ra; sb = minf(over - sa, rb)
				elif sb > rb: sb = rb; sa = minf(over - sb, ra)
				a.pos -= nrm * sa; b.pos += nrm * sb
				var va := a.vel.dot(nrm); var vb := b.vel.dot(nrm); var rel := va - vb
				if rel > 0.0:
					var both := clampf((wa * va + wb * vb) / (wa + wb), minf(va, -pa), maxf(vb, pb))
					a.vel += nrm * (both - va); b.vel += nrm * (both - vb)
					if it == 0: shoved[a.id] = maxf(shoved.get(a.id, PUSH), pa); shoved[b.id] = maxf(shoved.get(b.id, PUSH), pb)
					if it == 0 and rel > 2.0:
						emit("BUMP", a.id, {"with": b.id, "v": rel})
						if a.team != b.team: if owner == a.id: Guard.stop(self, a, b, rel)
						if a.team != b.team: if owner == b.id: Guard.stop(self, b, a, rel)
						a.balance = maxf(0.0, a.balance - rel * 0.05); b.balance = maxf(0.0, b.balance - rel * 0.05)
						if a.screening and b.team != a.team: b.slow = maxi(b.slow, 10)
						elif b.screening and a.team != b.team: a.slow = maxi(a.slow, 10)
	for i: int in own:                     # shoved by two at once he still goes no faster than PUSH, or than he ran himself
		var p := players[i]; var cap := maxf(own[i], shoved.get(i, PUSH))
		p.vel = p.vel.limit_length(cap); p.pos = p.was + (p.pos - p.was).limit_length(cap * Court.TICK)
	for p in players: p.pos = p.pos.clamp(Vector2(-8.6, -2.4), Vector2(8.6, 11.0))
	# the hoop post stands behind the board
	for p in players:
		var post := Vector2(0, -2.2); var dp := p.pos - post
		if dp.length() < p.radius + 0.25: p.pos = post + dp.normalized() * (p.radius + 0.25)

func state_hash() -> int:
	var a := [tick, phase, score, bstate, owner, snappedf(ball.pos.x, 1e-4), snappedf(ball.pos.y, 1e-4), snappedf(clock, 1e-3)]
	for p in players: a.append_array([snappedf(p.pos.x, 1e-4), snappedf(p.pos.y, 1e-4), p.act, p.t, snappedf(p.energy, 1e-2), p.ult, p.chain])
	return hash(a)
