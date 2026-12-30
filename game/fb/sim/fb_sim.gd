class_name FbSim
extends RefCounted
## One football match, 60 steps a second, the same result for the same seed and the same intents.
## Events (type, id, tick and what is named): KICKOFF, TOUCH foot, TRAP foot ok, PASS to kind foot bank, SHOT kind power foot on v curl, GOAL team by assist own, POST, BAR, NET v, WALL v, BOUNCE v,
## TACKLE ok on, SLIDE ok, STEAL from, INTERCEPT, BLOCK, CLEAR (off his own line), SKILL skill side, BEAT on, NUTMEG on, STUMBLE, FALL, FOUL on (in a match also kind free or pen, at, n: which of his team), ULT, GOLDEN, TIME_UP, GAME_OVER winner reason,
## SKILL on: the man it is meant for or -1; FOOLED by skill: he has gone the wrong way;
## MISS_KICK foot (he swings and the ball is not there), NO_GOAL (straight from the kick-off), FREED (a ball that was stuck is put back),
## SET k at: a dead ball may be taken now, id takes it; PEN_MISS team (FbDead, CR-223),
## BANK team add n of: a trick puts points by; LEAVES team left: he has scored and is out (FbStreet, CR-238); GOAL carries worth when it counts more than one,
## ART art on: a skill goes off (FbArts, CR-142); GOAL and BLOCK carry art when they come out of one
enum Phase { KICKOFF, LIVE, GOAL, OVER, DEAD }          # DEAD: the whistle has gone for a foul and they take their places
const A := FbPlayer.Act
const WAIT := 50                             # ticks everybody stands before a kick-off
const PARTY := 170                           # ticks after a goal
const GOLD := 60.0                           # seconds of golden goal
var tick := 0
var phase: int = Phase.KICKOFF
var phase_t := 0
var clock := 180.0                           # seconds left
var golden := false
var target := 5
var free := false                            # practice: no clock, no opponents needed
var draw_to := -1                            # a match taken over half way (CR-083): the team that has it when time is up and they are level; -1 golden goal as always
var score := [0, 0]
var players: Array[FbPlayer] = []
var n := 3                                   # per team
var ball := FbBall.new()
var owner := -1                              # who has it under control: he was the last to touch it and can reach it next. The ball is free all the same
var last_touch := -1
var events: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var human_id := -1
var ease := 0.0                              # how much of a hand he gets, 0..1 (FbEase, CR-228)
var house := ""                              # a street rule: bank, out, or none (FbStreet, CR-238)
var bank := [0, 0]                           # points put by with tricks
var leaving := -1                            # who goes when the goal has been celebrated
var winner := -1
var over_reason := ""                        # goals, golden, shots, possession, draw_lot
var mvp := -1
var starts := 0                              # the team that kicks off
var circle := -1                             # at a kick-off: only this team may come near the ball until it is played
var only := -1; var only_t := 0              # after a foul: only this team may touch the ball, for so many ticks at most
var dead := {}                               # the free kick, penalty or goal kick that is being taken (FbDead); empty while the ball is in play
var fouls := [0, 0]                          # of the two teams in this match
var began := 0                               # tick of the last kick-off
var hero := -1                               # who scored the goal that is being celebrated, -1 after an own goal
var played := -999                           # tick at which the ball left the spot: nobody shoots from far away right after that (CR-205)
## Is this still the opening of play? Counted from when the ball is played, not from the whistle: who waits with it gets no free shot.
func opens(ticks := 240) -> bool: return tick - began < ticks or played >= began and tick - played < ticks
var direct := -1                             # who took the kick-off, until somebody else has touched it: no goal straight from it
var passing := {}                            # the pass on its way: by, to, tick, at, bank
var made := {}                               # the last pass that arrived: by, to, tick (assists)
var shot := {}                               # the last shot: by, tick, on, from
var kept := [0, 0]                           # ticks of possession of the two teams
var bumped := -99
var quiet := 0; var quiet_at := Vector2.ZERO          # how long the ball has not come away from a place without an owner
var idle := 0                                # ticks since anybody touched it
var ending := false                          # time is up while a shot is in the air: it may still go in
var facing := {}                             # duels: [attacker, defender] -> tick at which the defender was in front

func setup(home: Array, away: Array, seed_: int, opts := {}) -> void:
	rng.seed = seed_; n = home.size(); players.clear()
	for i in home.size() + away.size():
		var p := FbPlayer.new(); p.setup(i, 0 if i < home.size() else 1, home[i] if i < home.size() else away[i - home.size()]); players.append(p)
	clock = opts.get("time", 180.0); target = opts.get("target", 5); free = opts.get("free", false); human_id = opts.get("human", -1); ease = opts.get("ease", 0.0); score = (opts.get("score", [0, 0]) as Array).duplicate(); draw_to = opts.get("draw", -1); golden = opts.get("golden", false); house = opts.get("house", "") if opts.get("house", "") in FbStreet.HOUSES else ""
	starts = opts.get("first", rng.randi() % 2 if away.size() > 0 else 0); _line_up()

func emit(type: String, id := -1, more := {}) -> void: var e := {"type": type, "id": id, "tick": tick}; e.merge(more); events.append(e); if house != "": FbStreet.heard(self, type, id, more)
func live() -> bool: return phase == Phase.LIVE

# ---- the way of the ball ahead ----
# Nobody touches it: then its way is known. It is worked out once, and only as far as somebody asks, and thrown away at every touch.
var _ghost := FbBall.new()
var _path := PackedVector3Array()
var _base := 0                               # the tick of _path[0]
var _done := 0                               # the last tick the ball has moved in
var path_no := 0                             # changes with every touch
func fresh() -> void: path_no += 1; _path.clear(); quiet = mini(quiet, 200)
func ball_at(t: int) -> Vector3:
	if t <= _done: return ball.pos
	if _path.is_empty(): _ghost.copy_from(ball); _base = _done; _path.append(ball.pos)
	while _path.size() <= t - _base: _ghost.ahead(); _path.append(_ghost.pos)
	return _path[t - _base]
func would_score(team: int) -> bool:
	var g := FbBall.new(); g.copy_from(ball)
	for i in 100:
		g.step()
		if g.scored >= 0: return g.scored == team
		if g.vel.length() < 1.0 or g.vel.x * FbPitch.ahead(team) < 0.0: return false
	return false

func nearest(p: FbPlayer, team: int) -> FbPlayer:
	var best := INF; var out: FbPlayer = null
	for q in players: if q.team == team and q.id != p.id and q.out <= 0 and q.act != A.FALL: var d := q.pos.distance_squared_to(p.pos); if d < best: best = d; out = q
	return out
## 0..1: how much the nearest opponent bothers him.
func pressure(p: FbPlayer) -> float:
	var o := nearest(p, 1 - p.team); if o == null: return 0.0
	return clampf((2.1 - o.pos.distance_to(p.pos)) / 1.4, 0.0, 1.0)
## The ball comes to him: a pass that is meant for him, or a free ball he is the first of his side to get to.
func coming(p: FbPlayer) -> bool:
	if owner == p.id: return true
	if owner >= 0 or p.out > 0: return false
	if not passing.is_empty() and players[passing.by].team == p.team: return passing.to == p.id or (passing.to < 0 and passing.by != p.id)
	var b := ball_at(tick + 14); var d := p.pos.distance_to(Vector2(b.x, b.z))
	if d > 5.0: return false
	for q in players: if q.team == p.team and q.id != p.id and q.pos.distance_to(Vector2(b.x, b.z)) < d - 0.2: return false
	return true

# ---- who has it ----
## Somebody's foot is on the ball. type "": the caller has an event of his own.
func touched(p: FbPlayer, foot: int, type := "TOUCH") -> void:
	if direct >= 0 and direct != p.id: direct = -1
	if last_touch >= 0 and last_touch != p.id and not shot.is_empty() and players[shot.by].team != p.team and tick - shot.tick > 3: shot["touched"] = true
	FbDead.played(self, p)
	last_touch = p.id; p.touched = tick; p.foot_last = foot; p.stats.touches += 1; idle = 0
	if only == p.team: only = -1
	if type == "TOUCH": emit("TOUCH", p.id, {"foot": foot})
## He has it under control now, or he has at least got to it (ok false).
func took(p: FbPlayer, ok: bool) -> void:
	var mine := not passing.is_empty() and players[passing.by].team == p.team
	if not passing.is_empty():
		if mine and ok and passing.by != p.id: players[passing.by].stats.completed += 1; FbUlt.gain(players[passing.by], 4.0); made = {"by": passing.by, "to": p.id, "tick": tick}
		elif not mine:
			players[passing.by].stats.lost += 1
			if ok: p.stats.interceptions += 1; FbUlt.gain(p, 9.0); emit("INTERCEPT", p.id)
		passing = {}
	elif owner >= 0 and players[owner].team != p.team and ok: var o := players[owner]; emit("STEAL", p.id, {"from": o.id}); FbDuel.lost(o)
	if ok:
		if owner >= 0 and owner != p.id: players[owner].next_touch = {}; players[owner].spot = {}
		if not made.is_empty() and players[made.by].team != p.team: made = {}
		owner = p.id; p.charge = minf(p.charge, 1.0)
## The ball is on a new way: how soon can they answer to it? by: whose touch it was.
func loose(by: FbPlayer, extra: int) -> void:
	for q in players:
		if q.id == by.id: continue
		q.aware = tick + (3 if q.team != by.team and FbUlt.on(q, "net") else extra + (roundi(lerpf(17.0, 9.0, q.r.interception)) if q.team != by.team else roundi(lerpf(9.0, 4.0, q.r.vision))))
func left_behind(p: FbPlayer, by: FbPlayer) -> void:
	if by == null or tick - p.beat < 60: return
	p.beat = tick; by.stats.dribbles += 1; FbUlt.gain(by, 9.0); emit("BEAT", by.id, {"on": p.id})

# ---- one step ----
func step(intents: Array) -> void:
	tick += 1; phase_t += 1
	for i in players.size():
		var p := players[i]; p.prev_shoot = p.it.shoot; p.prev_pass = p.it.pass_ball; p.prev_ult = p.it.ult
		if phase == Phase.OVER or i >= intents.size(): p.it.clear()
		else: p.it.copy_from(intents[i]); p.it.move = p.it.move.limit_length(1.0)
		if phase == Phase.KICKOFF: p.it.clear()
		FbEase.hands(self, p); p.guard = false; _remember(p)
	if phase == Phase.KICKOFF and phase_t >= WAIT: phase = Phase.LIVE; phase_t = 0; began = tick; emit("KICKOFF", _kicker().id, {"team": starts})
	if phase == Phase.GOAL and phase_t < 60 and hero >= 0 and players[hero].act == A.NONE: players[hero].start(A.CELEBRATE, 150 - phase_t)          # who headed it in, volleyed it or used his heel comes down first, and then it is his moment too (CR-204)
	if phase == Phase.GOAL and phase_t >= PARTY: _after_goal()
	if not dead.is_empty(): FbDead.step(self)
	for p in players: if not p.gone: _play(p)
	for p in players:
		if p.gone: continue
		if p.fooled > 0:
			p.fooled -= 1
			if p.act in [A.NONE, A.TACKLE, A.BLOCK]: p.want = p.fool * p.vmax * 0.55 if p.fooled >= p.planted else Vector2.ZERO; p.pulled = false          # the wrong way
		p.motor()
	FbDuel.bodies(self)
	if FbDead.waits(self): FbDead.rest(self); _done = tick
	else: var before := ball.pos; ball.step(FbPitch.TICK, _parts()); _done = tick; _hits(before)
	for p in _by_reach(): _contact(p)
	if ball.scored >= 0: _scored(ball.scored)
	if phase == Phase.LIVE: _watch()
	for p in players:
		if not p.data.has("arts"): continue
		if p.id == human_id:          # what is gold in every tick, so that button and press never differ; what is not, in every third, and at once when the ball changes hands or he begins or ends something
			var now_ := owner * 100 + p.act; FbArts.watch(self, p, 1, tick % 3 != 0 and now_ == p.looked); p.looked = now_
		elif (tick + p.id) % 8 == 0: FbArts.watch(self, p, 8)          # nobody reads his buttons: a look every now and then will do

## A press that comes a moment too early, while he is still busy, is not lost.
func _remember(p: FbPlayer) -> void:
	for k: String in p.ask.keys():
		p.ask[k] -= 1
		if p.ask[k] <= 0 or phase != Phase.LIVE: p.ask.erase(k)
	if not p.busy() or phase != Phase.LIVE: return
	if p.it.tackle: p.ask["tackle"] = 12
	if p.it.slide: p.ask["slide"] = 12
	if p.it.skill != FbIntent.Skill.NONE: p.ask["skill"] = 12; p.ask_skill = p.it.skill
func first_of(team: int) -> int: return 0 if team == 0 else n          # who will stand at the ball when they line up again
func _kicker() -> FbPlayer:
	var best: FbPlayer = players[0]; var d := INF
	for p in players: if p.team == starts and p.pos.length() < d: d = p.pos.length(); best = p
	return best

func _play(p: FbPlayer) -> void:
	p.stance = false
	if p.out > 0: p.out -= 1
	if p.calling > 0: p.calling -= 1
	if p.refuses > 0: p.refuses = p.refuses - 1 if p.act == A.NONE else 0
	if dead.is_empty(): p.ult = maxi(p.ult - 1, 0); p.rush = maxi(p.rush - 1, 0)          # a foul takes nothing of it away: it waits with the clock (CR-223)
	FbUlt.legs(p)
	if p.act != A.NONE:
		p.t += 1
		if p.t > p.act_len:
			if p.act == A.FALL: p.start(A.GETUP, 24)
			elif p.act == A.SLIDE: p.start(A.GETUP, 30 if not FbArts.doing(p, "sweep") else 14)
			elif p.act == A.BICYCLE: p.start(A.GETUP, 26)
			else: p.finish()
	if phase != Phase.LIVE: pass
	elif dead.is_empty(): FbKick.buttons(self, p); FbDuel.buttons(self, p); FbSkill.buttons(self, p); FbUlt.buttons(self, p)
	elif FbDead.may(self, p):
		if FbDead.pen(self, p): FbDead.only_shoots(p)
		FbKick.buttons(self, p); FbUlt.buttons(self, p)
	match p.act:
		A.NONE: _run(p)
		A.TRAP:
			if p.t > p.info.hit and owner == p.id: FbControl.dribble(self, p)
			elif p.t > p.info.hit: _walk(p)
			else: _meet(p)
		A.PASS, A.SHOT, A.CHIP, A.VOLLEY, A.HEADER, A.BICYCLE, A.BACKHEEL: FbKick.swing(self, p)
		A.SKILL: FbSkill.run(self, p)
		A.TACKLE: FbDuel.tackle(self, p)
		A.SLIDE: FbDuel.slide(self, p)
		A.BLOCK: p.want = p.it.move * p.top() * 0.3; p.look = FbPitch.yaw(ball.flat() - p.pos)
		A.STUMBLE: p.want = p.vel * 0.6; p.look = p.face
		A.CELEBRATE: _walk(p)
		_: p.want = Vector2.ZERO; p.look = p.face

func _run(p: FbPlayer) -> void:
	if not dead.is_empty():
		if p.id != dead.by: _walk(p)
		elif dead.kicked < 0: FbDead.stand(self, p)
		else: p.want = Vector2.ZERO; p.look = FbPitch.yaw(ball.flat() - p.pos)          # it is one kick: he watches it
		return
	if owner == p.id and phase == Phase.LIVE: FbControl.dribble(self, p); return
	if phase == Phase.LIVE and p.charge > 0.0 and FbKick.last_call(self, p): FbKick.swing(self, p); return
	if phase == Phase.LIVE and p.kick.is_empty() and FbControl.take(self, p): _meet(p); return
	_walk(p)
	if (p.charge > 0.0 or not p.kick.is_empty()) and coming(p): p.want *= 0.5; p.look = FbPitch.yaw(ball.flat() - p.pos)          # who waits to strike a ball watches it come
	if not passing.is_empty() and passing.get("cross", false) and passing.to == p.id and p.want.length() < p.vmax * 0.6: p.look = FbPitch.yaw(FbControl.turned(ball.flat() - p.pos, FbPitch.goal(p.team) - p.pos, 1.0))          # half open to the goal, or he could only play it over his own shoulder (CR-204)
	# a player who lets the stick go while a pass comes to him lets it come, one step towards it; he runs to meet it only if an opponent could be there first
	if p.it.move.length() < 0.2 and not passing.is_empty() and passing.to == p.id: var f := FbControl.find(self, p, Vector2.ZERO, 6, 80, FbControl.CHEST, true); if not f.is_empty() and f.k > 8: var d: Vector2 = f.p - p.pos; p.want = (d / clampf(f.k * FbPitch.TICK, 0.1, 0.30 if f.at.y > 0.5 else 9.0)).limit_length(p.vmax * 0.95 if f.at.y > 0.5 or _threat(p) else 1.4)          # where a high ball comes down he wants to stand first, before an opponent does
## Could an opponent get to the ball before it is with him?
func _threat(p: FbPlayer) -> bool:
	var b := ball.flat(); var v := maxf(ball.flat_vel().length(), 3.0)
	for o in players:
		if o.team == p.team or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		var to := Geometry2D.get_closest_point_to_segment(o.pos + o.vel * 0.3, b, p.pos); if o.pos.distance_to(to) - 0.7 < o.vmax * 0.75 * maxf(b.distance_to(to) / v - 0.15, 0.0) or o.pos.distance_to(p.pos) < 2.0: return true
	return false
func _walk(p: FbPlayer) -> void:
	var to := ball.flat() - p.pos; p.stance = p.it.shield and owner != p.id
	var d := p.it.move; p.want = d * p.top() * (p.aside(d.normalized()) if d.length() > 0.1 else 1.0)
	p.look = FbPitch.yaw(d) if d.length() * p.top() > p.vmax * 0.52 and not p.stance else (FbPitch.yaw(to) if to.length() > 0.3 else p.face)
	if p.act == A.CELEBRATE and not free and d.length() * p.top() <= p.vmax * 0.52: var out_ := Vector2(FbPitch.goal_x(p.team) * 0.72, signf(p.pos.y + 0.01) * 6.6) - p.pos; p.look = FbPitch.yaw(out_) if out_.length() > 1.0 else p.face          # to the people on his side, not to the ball in the net. After a match and for a photo (free) they look into the camera: there the ball is held before it
## Runs so that he is there when the ball is.
func _meet(p: FbPlayer) -> void:
	var i := p.info
	if p.spot.is_empty(): p.finish(); _walk(p); return
	if i.path != path_no or (owner >= 0 and owner != p.id and players[owner].team == p.team):
		var b := ball_at(tick + i.hit - p.t); i.path = path_no
		if b.distance_to(i.at) > 0.25 or owner >= 0 and players[owner].team == p.team: p.finish(); _walk(p); return
		i.at = b
	p.pull = p.pull_to(p.spot.p, i.hit - p.t + 1); p.pulled = true; p.look = FbPitch.yaw(p.spot.u)

func _parts() -> Array:
	var out := []; var far := 1.3 + ball.vel.length() * FbPitch.TICK
	for p in players:
		if p.id == owner or p.out > 0 or tick < p.lock and p.id == last_touch or p.pos.distance_to(ball.flat()) > far: continue
		if p.info.has("hit") and p.t <= p.info.hit and p.info.hit - p.t < 14 and p.act in [A.TRAP, A.PASS, A.SHOT, A.CHIP, A.VOLLEY, A.HEADER, A.BICYCLE, A.BACKHEEL] and not (FbUlt.on(p, "gate") and last_touch >= 0 and players[last_touch].team != p.team): continue          # his foot is about to be there. A gate is shut for a ball of the others whatever his foot does
		FbDuel.parts(p, out)
	return out

func _hits(before: Vector3) -> void:
	for h: Array in ball.hits:
		match h[0]:
			"BODY": _off_body(players[h[2]], h[1])
			"FLOOR": emit("BOUNCE", -1, {"v": h[1]})
			"BOARD", "WIRE", "ROOF": emit("WALL", -1, {"v": h[1], "wire": h[0] != "BOARD", "at": ball.pos})
			"POST", "BAR": emit(h[0], shot.get("by", -1), {"v": h[1]})
			"NET": if h[1] > 1.5: emit("NET", -1, {"v": h[1], "at": ball.pos})
	# between the legs?
	if last_touch < 0 or before.y > 0.4 or ball.vel.length() < 2.0: return
	for o in players:
		if o.team == players[last_touch].team or o.act == A.FALL or o.pos.distance_to(ball.flat()) > 1.2: continue
		var w := FbDuel.open_legs(o); if w < 0.2: continue
		var r := o.right() * w; var x: Variant = Geometry2D.segment_intersects_segment(Vector2(before.x, before.z), ball.flat(), o.pos - r, o.pos + r)
		if x != null and tick - o.beat > 30: o.beat = tick; o.slow = 14; var p := players[last_touch]; p.stats.nutmegs += 1; FbUlt.gain(p, 20.0); emit("NUTMEG", p.id, {"on": o.id})

func _off_body(p: FbPlayer, v: float) -> void:
	fresh(); var by := last_touch
	if v < 0.6: return          # it only brushes him
	if owner >= 0 and owner != p.id: var o := players[owner]; o.next_touch = {}; o.spot = {}; if ball.flat().distance_to(o.pos) > 0.9: owner = -1
	if not shot.is_empty() and shot.by == by and players[by].team != p.team and tick - shot.tick < 70 and not p.id in shot.get("met", []):          # once for each man: a ball that is jammed between two bodies hits them many times in one step
		shot["met"] = shot.get("met", []) + [p.id]
		p.stats.blocks += 1; FbUlt.gain(p, 9.0); emit("BLOCK", p.id, {"v": v} if not p.act in [A.BLOCK, A.SLIDE] or not p.info.has("art") else {"v": v, "art": p.info.art})
		if shot.on and absf(ball.pos.x - FbPitch.own(p.team).x) < 1.6: p.stats.clears += 1; emit("CLEAR", p.id)
	if not passing.is_empty(): passing = {}
	if direct >= 0 and direct != p.id: direct = -1
	if shot.get("by", -1) == by: FbUlt.through(self, p, v)
	last_touch = p.id; idle = 0; if circle >= 0: circle = -1; played = tick
	for q in players: q.aware = maxi(q.aware, tick + 7)

## At the same tick the ball is his whose foot is nearer; strength and balance decide the rest.
func _by_reach() -> Array:
	var now := players.filter(func(p: FbPlayer) -> bool: return p.act != A.NONE or p.next_touch.get("tick", -1) == tick)
	if now.size() > 1:
		var b := ball.flat(); var w := {}
		for p: FbPlayer in now: w[p.id] = p.pos.distance_to(b) - 0.25 * (p.r.strength + p.r.balance) + rng.randf() * 0.25 - (0.20 if not passing.is_empty() and passing.to == p.id else 0.0)          # the man it is meant for has seen it from the start and stands right for it
		now.sort_custom(func(x: FbPlayer, y: FbPlayer) -> bool: return w[x.id] < w[y.id])
	return now
func _contact(p: FbPlayer) -> void:
	if phase != Phase.LIVE: return
	match p.act:
		A.TRAP: if p.t == p.info.hit and (owner < 0 or players[owner].team != p.team) and not (last_touch != p.id and players[maxi(last_touch, 0)].touched == tick): FbControl.trap(self, p); return
		A.PASS, A.SHOT, A.CHIP, A.VOLLEY, A.HEADER, A.BICYCLE, A.BACKHEEL: if p.t == p.info.hit: FbKick.hit(self, p); return
		A.TACKLE: FbDuel.tackle_hit(self, p); return
		A.SLIDE: FbDuel.slide_hit(self, p); return
		A.SKILL: FbSkill.contact(self, p); return
	if owner == p.id and p.next_touch.get("tick", -1) == tick and p.next_touch.path == path_no: FbControl.touch(self, p)

# ---- the match ----
func _watch() -> void:
	if FbDead.watch(self): return
	if owner >= 0:
		var p := players[owner]; p.stats.possession += 1; kept[p.team] += 1
		if ball.flat().distance_to(p.pos) > 3.2: owner = -1; loose(p, 0)
	if not passing.is_empty() and tick - passing.tick > 150: passing = {}
	if not shot.is_empty() and tick - shot.tick > 150: shot = {}
	if only >= 0:
		only_t -= 1
		if only_t <= 0: only = -1
	_duels(); idle += 1
	# a ball that is stuck, or that nobody wants
	if owner >= 0 and pressure(players[owner]) < 0.5 or ball.flat().distance_to(quiet_at) > 1.1: quiet = 0; quiet_at = ball.flat()
	else: quiet += 1
	if quiet > 260 or idle > 420:
		quiet = 0; idle = 0; var to := (-ball.flat()).normalized().rotated(rng.randf_range(-0.7, 0.7)); ball.vel = FbPitch.up(to * 6.0, 3.0); ball.spin = Vector3.ZERO; fresh()
		if owner >= 0: players[owner].next_touch = {}; players[owner].spot = {}; owner = -1
		for q in players: q.lock = tick + 12
		emit("FREED", -1)
	if free: return
	if direct >= 0 and phase_t > 300: direct = -1          # he has gone round everybody on his own: that is no goal from the kick-off any more
	if circle >= 0 and ball.flat().length() > 1.0: circle = -1; played = tick          # it is played when it has left the spot, not at the first tap
	if circle >= 0 and phase_t > 360: circle = -1; played = tick          # who has the kick-off and does nothing with it loses the right to it
	if circle < 0 and not ending: clock = maxf(clock - FbPitch.TICK, 0.0)
	if clock <= 0.0:
		var flying: bool = not shot.is_empty() and tick - shot.tick < 90 and last_touch == shot.by and owner < 0
		if not ending: ending = true; emit("TIME_UP", -1)
		if not flying: _full_time()

func _duels() -> void:
	if owner < 0: return
	var p := players[owner]; var ax := FbPitch.goal(p.team)
	for o in players:
		if o.team == p.team: continue
		var key := p.id * 10 + o.id; var d := o.pos - p.pos
		if d.length() < 1.9 and o.pos.distance_to(ax) < p.pos.distance_to(ax) - 0.35 and p.vel.length() > 1.0: facing[key] = tick
		elif facing.has(key):
			if tick - facing[key] > 60: facing.erase(key)
			elif p.pos.distance_to(ax) < o.pos.distance_to(ax) - 0.5 and d.length() < 2.6: facing.erase(key); left_behind(o, p)

func _scored(team: int) -> void:
	if phase != Phase.LIVE: return
	if direct >= 0 and last_touch == direct: emit("NO_GOAL", direct); starts = 1 - players[direct].team; _restart(); return
	var by := last_touch; var own := false; var help := -1
	if by >= 0 and players[by].team != team:                  # off a defender: the goal is the shooter's if his shot was on its way
		if not shot.is_empty() and players[shot.by].team == team and tick - shot.tick < 120: by = shot.by
		else: own = true
	if by >= 0 and not own:
		players[by].stats.goals += 1; FbUlt.gain(players[by], 15.0)
		if not shot.is_empty() and shot.by == by and not shot.on: players[by].stats.on_target += 1; shot.on = true
		if not made.is_empty() and made.to == by and players[made.by].team == team and tick - made.tick < 420: help = made.by; players[help].stats.assists += 1
	elif own: players[by].stats.own += 1
	var more := {"team": team, "by": by, "assist": help, "own": own, "at": ball.pos}; if not own and shot.get("by", -1) == by and shot.has("art"): more["art"] = shot.art
	if dead.get("k", "") == "pen": more["pen"] = true
	var worth_ := FbStreet.goal(self, team); if worth_ > 1: more["worth"] = worth_
	leaving = FbStreet.goes(self, team, -1 if own else by)
	dead = {}; score[team] += worth_; emit("GOAL", by, more); starts = 1 - team; phase = Phase.GOAL; phase_t = 0; owner = -1; hero = -1 if own else by
	for p in players:
		p.charge = 0.0; p.kick = {}; p.next_touch = {}; p.spot = {}
		if p.act in [A.NONE, A.TRAP, A.SHOT, A.PASS, A.CHIP] and p.team == team and p.id == by: p.start(A.CELEBRATE, 150)
func _after_goal() -> void:
	if golden: _over("golden"); return
	if target > 0 and maxi(score[0], score[1]) >= target: _over("goals"); return
	if leaving >= 0: var t := players[leaving].team; players[leaving].gone = true; emit("LEAVES", leaving, {"team": t, "left": FbStreet.left(self, t)}); leaving = -1
	if clock <= 0.0 and not free: _full_time(); return
	_restart()
func _full_time() -> void:
	ending = false
	if score[0] != score[1]: _over("golden" if golden else "goals")
	elif draw_to >= 0: _over("time")
	elif not golden: golden = true; clock = GOLD; emit("GOLDEN", -1); starts = rng.randi() % 2; _restart()
	else: _over("")
func _restart() -> void: phase = Phase.KICKOFF; phase_t = 0; ending = false; _line_up()

## Everybody at his place, the ball on the spot.
func _line_up() -> void:
	owner = -1; last_touch = -1; circle = starts; only = -1; direct = -1; dead = {}; passing = {}; made = {}; shot = {}; facing.clear(); quiet = 0; idle = 0
	ball.place(Vector2.ZERO); fresh(); _done = tick
	for p in players:
		var i := p.id if p.team == 0 else p.id - n; var s := FbPitch.ahead(p.team); p.finish(); p.next_touch = {}; p.kick = {}; p.charge = 0.0; p.lock = 0; p.aware = 0; p.out = 0; p.slow = 0; p.fooled = 0; p.boost = 0; p.zip = 0; p.mark = ""; p.lit.clear(); p.ask.clear(); p.vel = Vector2.ZERO; p.y = 0.0; p.vy = 0.0; p.air = false; p.wv = 0.0; p.touched = -999; p.it.clear()
		var spots: Array = [Vector2(-0.62, 0.10), Vector2(-3.2, 3.6), Vector2(-6.6, -0.9)] if p.team == starts else [Vector2(-3.5, 0.35), Vector2(-5.4, -2.7), Vector2(-7.4, 0.0)]
		p.pos = Vector2(spots[i % 3].x * s, spots[i % 3].y * s); p.face = FbPitch.yaw(-p.pos); p.look = p.face
	if house == "out": FbStreet.absent(self)
	direct = _kicker().id

## Training (CR-062): everybody at a given place, the ball too, and it goes on at once, without a kick-off.
func arrange(spots: Array, at: Vector2, team: int) -> void:
	starts = team; _line_up(); ball.place(at); fresh(); circle = -1; direct = -1; phase = Phase.LIVE; phase_t = 0; began = tick - 300; played = began; quiet_at = at          # long after an opening: shots are allowed, nobody stays back for it
	for p in players: p.pos = spots[p.id]; p.face = FbPitch.yaw((at if p.pos.distance_to(at) > 0.1 else FbPitch.goal(p.team)) - p.pos); p.look = p.face

func _over(why: String) -> void:
	phase = Phase.OVER; phase_t = 0; over_reason = why
	var shots := [0, 0]; for p in players: shots[p.team] += p.stats.on_target; p.charge = 0.0; p.kick = {}
	if score[0] != score[1]: winner = 0 if score[0] > score[1] else 1
	elif draw_to >= 0: winner = draw_to
	elif shots[0] != shots[1]: winner = 0 if shots[0] > shots[1] else 1; over_reason = "shots"          # level after the golden goal: the side that made the keeperless goal work more often
	elif absi(kept[0] - kept[1]) > 60: winner = 0 if kept[0] > kept[1] else 1; over_reason = "possession"
	else: winner = rng.randi() % 2; over_reason = "draw_lot"
	var best := -INF
	for p in players:
		var v := worth(p) + (1.0 if p.team == winner else 0.0)
		if v > best: best = v; mvp = p.id
	emit("GAME_OVER", -1, {"winner": winner, "reason": over_reason, "mvp": mvp})
## What he did for his side, for the choice of the best player.
static func worth(p: FbPlayer) -> float:
	var s := p.stats; return 3.0 * s.goals + 2.0 * s.assists + 0.5 * s.on_target + 0.10 * s.completed + 0.35 * s.dribbles + 0.5 * s.nutmegs + 0.7 * s.tackles + 0.6 * s.interceptions + 0.6 * s.blocks + 0.8 * s.clears - 0.10 * s.lost - 0.5 * s.fouls - 1.5 * s.own
