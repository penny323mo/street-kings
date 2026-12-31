class_name AIOffense
## Ball handler choices share one currency, expected points; off-ball players keep spacing, cut and screen (docs/08 §3-4).
const B = MatchSim.B
const Act = PlayerSim.Act
const SPOTS: Array[Vector2] = [Vector2(0, 7.5), Vector2(-5.1, 5.1), Vector2(5.1, 5.1), Vector2(-6.95, 0.6), Vector2(6.95, 0.6), Vector2(-2.6, 0.9), Vector2(2.6, 0.9), Vector2(-2.3, 4.6), Vector2(2.3, 4.6)]

static func run(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	if m.owner == p.id: _handler(ai, m, q, p, it)
	else: _off_ball(ai, m, q, p, it)

## The last seconds (CR-084). Until then the computer looked at the shot clock only: behind with five seconds to go it built an attack as at any other time.
const NOTICE := [4.0, 6.0, 8.0, 10.0, 12.0]          # s before the end from which on a player of this level thinks of it
const ONE_SHOT := 8.0                                # s: no more than one shot will come out of this
static var no_clock := []                            # tests only: the teams that play as before
## The match is over before the shot clock is, and he has noticed.
static func ends(m: MatchSim, q: AIDirector.Mind) -> bool:
	return not m.players[q.id].team in no_clock and not m.practice and not m.overtime and not m.last_play and not m.clock_pending and m.clock < NOTICE[q.level] and (not m.use_shot_clock or m.clock < m.shot_clock)
static func lead(m: MatchSim, q: AIDirector.Mind) -> int: var t: int = m.players[q.id].team; return m.score[t] - m.score[1 - t]
## Seconds his team has to get a shot off. Who is behind by more than one basket has to hurry.
static func left(m: MatchSim, q: AIDirector.Mind) -> float: return m.shot_clock if not ends(m, q) else m.clock if lead(m, q) >= -3 else m.clock * 0.5
## One shot left and three behind: only a three helps. And the same seen from the other side.
static func need_three(m: MatchSim, q: AIDirector.Mind) -> bool: return m.clock <= ONE_SHOT and ends(m, q) and lead(m, q) == -3
static func guard_line(m: MatchSim, q: AIDirector.Mind) -> bool: return m.clock <= ONE_SHOT and ends(m, q) and lead(m, q) == 3
const LAST_GASP := 1.2                               # s: now or never, from wherever he stands; half a second of it goes into the shot itself
static func now_or_never(m: MatchSim, q: AIDirector.Mind) -> bool: return m.clock < LAST_GASP and ends(m, q) and lead(m, q) <= 0
const TWO := 0.3                                     # what a basket of two is still worth then: a miss of theirs may follow

static func clock_value(m: MatchSim, q: AIDirector.Mind) -> float:               # what continuing the possession is worth
	if m.practice: return 0.95
	return lerpf(0.42 if not ends(m, q) else 0.05, q.L.worth, pow(clampf((left(m, q) - 1.0) / 9.0, 0.0, 1.0), 0.6))          # after the horn there is nothing more to come

static func _on_ball(m: MatchSim, p: PlayerSim) -> PlayerSim:
	var best: PlayerSim = null
	for o in m.opp_team(p.team): if best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos): best = o
	return best

static func _handler(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	if _finish_plan(ai, m, q, p, it): return
	var d := p.pos.length()
	if _called(ai, m, q, p, it) and _finish_plan(ai, m, q, p, it): return
	if not m.cleared:
		var out := p.pos.normalized() if d > 0.5 else Vector2(0, 1)
		out = (out + Vector2(0, 0.55)).normalized()
		var on := _on_ball(m, p)
		if on != null and on.pos.distance_to(p.pos) < 2.5: out = (out + (p.pos - on.pos).normalized() * 0.5).normalized()
		q.goal = Court.clamp_in(p.pos + out * 2.5, 0.6)
		ai.steer(p, it, q.goal, true); ai.avoid(m, p, it)
		if ai.open_dist(m, p) < 1.3 and m.tick >= q.next:
			q.next = m.tick + 14
			for t in m.mates(p):
				if Court.beyond_arc(t.pos) > 0.0 and ai.pass_safety(m, p, t) > 0.85: q.plan = {"k": "pass", "to": t.id, "kind": 0, "t0": m.tick}; return
		return
	if not p.busy() and now_or_never(m, q): _shoot_plan(ai, m, q); return
	if ends(m, q) and lead(m, q) > 0: _keep(ai, m, q, p, it); return
	if q.plan.k == "drive" and need_three(m, q): q.plan = {"k": "hold"}
	if p.energy >= Ult.FULL and _ult(ai, m, p): it.ult = true; q.next = m.tick + 1; return
	if m.n > 1 and m.tick % 5 == p.id % 5 and not p.busy() and q.plan.k in ["hold", "drive"]:          # head up: somebody is cutting to the ring with nobody on him (CR-028 F1)
		var up := Moves.oop_man(m, p)
		if up < 0: q.saw = 0
		elif q.saw == 0: q.saw = m.tick + q.react
		elif m.tick >= q.saw:
			q.saw = m.tick + 90
			if ai.rng.randf() < 0.10 + 0.50 * float(q.L.craft): q.plan = {"k": "pass", "to": up, "kind": 3, "t0": m.tick}; it.pass_ball = not p.prev_pass; it.pass_to = up; it.pass_kind = 3; return
	if m.tick >= q.next and not p.busy():
		q.next = m.tick + int(q.L.think)
		_decide(ai, m, q, p)
		if _finish_plan(ai, m, q, p, it): return
	match q.plan.k:
		"drive":
			if m.tick - p.halted == q.react:          # he ran into a man who was set: not the same way again (CR-227)
				if ai.rng.randf() < 0.35 + float(q.L.craft): _dribble_move(ai, m, q, p)
				else: q.plan = {"k": "hold"}; q.next = m.tick
				return
			var to := -p.pos
			var side: float = q.plan.side
			var aim: Vector2 = Vector2(-to.y, to.x).normalized() * side * clampf(d - 1.5, 0.0, 2.2) * 0.34
			ai.steer(p, it, aim, true, 0.05)
			if d > 1.6: ai.avoid(m, p, it)
			it.move = it.move.normalized()
			if d < 3.3 and p.vel.dot(to.normalized()) > 1.8 or d < 1.5 or d < 6.0 and Ult.on(p, "sky"): _start_shot(ai, m, q, p, it)
			elif m.tick - q.plan.t0 > 80: q.plan = {"k": "hold"}
		_:
			ai.steer(p, it, q.goal, false, 0.3); ai.avoid(m, p, it)

const HEARS := 12                                    # ticks: a shout from somebody he plays with, at any level; nobody reacts faster than 200 ms
## The player, when he calls for the ball and the man who has it has had the time to hear it (CR-146).
static func _crier(m: MatchSim, q: AIDirector.Mind, p: PlayerSim) -> PlayerSim:
	if m.human_id < 0 or m.human_id == p.id: return null
	var me := m.players[m.human_id]
	return me if me.team == p.team and me.calling > 0 and m.tick - me.called >= HEARS else null

const GETS_THERE := 0.65                             # a ball that arrives that often is thrown when the player asks for it; after a "no" the way has to be clearly better, or he would say no and throw it in one breath
## He throws it if it can get there, flat or high. If not he shakes his head, once for each call, and goes where there is a way (docs/01 §5). True: he passes now.
static func _called(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> bool:
	var me := _crier(m, q, p)
	if me == null or p.busy() or left(m, q) < 1.2: return false
	var d := p.pos.length(); var flat := ai.pass_safety(m, p, me); var lob := ai.pass_safety(m, p, me, 1) - 0.05; var kind := int(lob > flat + 0.08)
	if d < 4.5 and m.cleared:                        # nearly there himself, with nobody left to stop him or a clearly better shot than mine
		if q.plan.k == "drive": var l := _lane(ai, m, p, q.plan.side); if l.beat > 0.85 and l.help < 0.25: return false
		var at := AIDirector.catch_point(p, me, kind); var wait := AIDirector.WINDUP + AIDirector.flight(p.pos.distance_to(at), kind)
		if d < 3.2 and ai.shot_value(m, q, p, p.pos, AIDirector.guarded_in(m, p, p.pos)) > ai.shot_value(m, ai.minds[me.id], me, at, AIDirector.guarded_in(m, me, at, wait), true, wait) + 0.10: return false
	if maxf(flat, lob) > GETS_THERE + (0.12 if q.told == me.called else 0.0): q.plan = {"k": "pass", "to": me.id, "kind": kind, "t0": m.tick}; return true
	if q.told != me.called: q.told = me.called; it.no = true; m.emit("NO_LANE", p.id)
	if q.plan.k == "hold":                           # a step to the side the man in the way is not on
		var u := (me.pos - p.pos).normalized(); var side := Vector2(-u.y, u.x); var near := 9.0; var on := 0.0
		for o in m.opp_team(p.team):
			var r := o.pos - p.pos; var off := absf(r.dot(side))
			if r.dot(u) > 0.2 and r.dot(u) < p.pos.distance_to(me.pos) and off < near: near = off; on = r.dot(side)
		q.goal = Court.clamp_in(p.pos + side * (-1.6 if on > 0.0 else 1.6), 0.6)
	return false

## Ahead, and the match is over before the shot clock is: nobody can make him shoot. He stays outside, goes where there is room, and gives the ball on when somebody comes too near (CR-084).
static func _keep(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	var room := ai.open_dist(m, p)
	if p.pos.length() < 2.2 and room > 1.8 and not p.busy(): _shoot_plan(ai, m, q); return          # nobody there at all: two more points
	if m.tick >= q.next or q.plan.k != "keep":
		q.next = m.tick + int(q.L.think); q.plan = {"k": "keep"}; var best := -1e9
		if room < (1.7 if m.bstate == B.DRIBBLE else 2.4) and not p.busy():
			var to := -1; var good := 0.85
			for t in m.mates(p): var safe := ai.pass_safety(m, p, t); if safe > good and ai.open_dist(m, t) > room + 0.6: good = safe; to = t.id
			if to >= 0: q.plan = {"k": "pass", "to": to, "kind": 0, "t0": m.tick}; return
		for k in 12:
			var at := Court.clamp_in(p.pos + Vector2.from_angle(TAU * k / 12.0) * 2.4, 0.9); var near := 9.0
			for o in m.opp_team(p.team): near = minf(near, (o.pos + o.vel * 0.3).distance_to(at))
			var u := minf(near, 4.0) - 0.8 * maxf(0.0, 6.4 - at.length()) + 0.25 * at.distance_to(p.pos)
			if u > best: best = u; q.goal = at
	ai.steer(p, it, q.goal, room < 2.2, 0.2); ai.avoid(m, p, it)

static func _start_shot(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, _p: PlayerSim, it: Intent) -> void:
	var e := clampf(ai.rng.randfn(), -2.6, 2.6) * float(q.L.time_ms) * AIDirector.far_nerves(_p.pos.length())
	q.plan = {"k": "shoot", "ms": e, "t0": m.tick}
	it.shoot = true

## Plans that must be carried out without second thoughts. True while one is running.
static func _finish_plan(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> bool:
	match q.plan.k:
		"shoot":
			if m.tick - q.plan.t0 > (30 if q.plan.get("back", false) else 6) and not p.act in [Act.SHOT, Act.LAYUP, Act.DUNK]: q.plan = {"k": "hold"}; return false
			it.shoot = true
			if q.plan.get("back", false) and p.act != Act.SHOT: it.move = p.pos.normalized(); return true
			if p.pos.length() < 4.4 or Ult.on(p, "sky"): it.move = -p.pos.normalized(); it.sprint = true
			if p.act in [Act.LAYUP, Act.DUNK]: _in_finish(ai, m, q, p, it)
			if p.act == Act.SHOT and not p.info.get("wait", false):
				it.move = Vector2.ZERO
				var rel := Moves.ideal(p) + roundi(q.plan.ms * 0.06)
				rel = maxi(rel, 15)
				if p.t + 1 >= rel: it.shoot = false; it.sub_ms = q.plan.ms - (rel - Moves.ideal(p)) / 0.06
			elif p.act == Act.LAYUP and p.t + 1 >= p.info.rel and absf(q.plan.ms) < 25.0: it.shoot = false
			return true
		"pass":
			if m.tick - q.plan.t0 > 40: q.plan = {"k": "hold"}; return false
			if p.act != Act.PASS:
				it.pass_ball = not p.prev_pass; it.pass_to = q.plan.to; it.pass_kind = q.plan.kind
			return true
		"move":
			it.skill = q.plan.skill if p.act == Act.NONE and m.tick == q.plan.t0 else 0
			it.move = q.plan.dir; it.sprint = true
			if m.tick - q.plan.t0 > 4 and (not p.busy() or q.plan.left > 0 and Moves.move_done(p, 1.0)):
				if q.plan.left > 0 and _crier(m, q, p) == null and p.stamina > 30.0 and left(m, q) > 4.0 and (ai.deep < 0 or m.tick - ai.deep < 42): var n: int = q.plan.left - 1; _dribble_move(ai, m, q, p); q.plan.t0 = m.tick; q.plan.left = n; it.skill = q.plan.skill; it.move = q.plan.dir; return true
				q.plan = {"k": "hold"}; q.next = m.tick; return false
			return true
		"pump":
			it.shoot = m.tick - q.plan.t0 < 5
			if m.tick - q.plan.t0 > 8 and not p.busy(): q.plan = {"k": "hold"}; q.next = m.tick; return false
			return true
	return false

## Is this the moment for the signature move? Everybody waits for a use of it.
static func _ult(ai: AIDirector, m: MatchSim, p: PlayerSim) -> bool:
	if not Ult.ready(m, p) or m.use_shot_clock and m.shot_clock < 2.0 or p.busy(): return false
	var d := p.pos.length(); var gap := ai.open_dist(m, p)
	match Ult.kind(p):
		"phantom": return gap < 2.2 and d < 8.5
		"rain": return d > 5.0 and d < 7.8
		"bull": return d < 7.0 and gap < 2.5
		"sky": return d < 6.6
		"gift": return d > 4.0 and d < 7.0 if m.n < 2 else m.mates(p).any(func(t: PlayerSim) -> bool: return ai.open_dist(m, t) > 1.0 and t.pos.length() < 8.0)
		"quake": return d < 4.5 and gap < Ult.QUAKE_R
		"still": return m.cleared and d > 2.4 and d < 7.6 and gap < 3.0
		"comet": return m.cleared and d > 4.0 and d < 9.0
		"glide": return m.cleared and d < 7.0
	return false
## On the way up: round the man who stands in the way, down and up again past the one who jumps.
static func _in_finish(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	var wit: float = q.L.craft                             # how often he finds the way round a blocker
	if not p.air:
		if not q.plan.has("euro") and p.t == 2:
			q.plan["euro"] = 0.0; var u := (-p.pos).normalized()
			for o in m.opp_team(p.team):
				var r := o.pos - p.pos
				if r.dot(u) > 0.4 and r.dot(u) < 2.0 and absf(r.dot(Vector2(-u.y, u.x))) < 0.55 and ai.rng.randf() < 0.65 * wit: q.plan["euro"] = -signf(r.dot(Vector2(-u.y, u.x)) + 0.001)
		if q.plan.get("euro", 0.0) != 0.0:
			var u := (-p.pos).normalized(); it.move = Vector2(-u.y, u.x) * q.plan.euro
			if p.t == 3: it.skill = Intent.Skill.COMBO
	elif not q.plan.has("ct"):
		for o in m.opp_team(p.team):
			if o.act == Act.BLOCK and o.t > 6 and o.pos.distance_to(p.pos) < 1.5: q.plan["ct"] = true; if ai.rng.randf() < wit: it.skill = Intent.Skill.COMBO

## A team-mate stands set on that side of the defender.
static func _picked(m: MatchSim, p: PlayerSim, on: PlayerSim, side: Vector2) -> bool:
	for t in m.mates(p):
		var d := t.pos - on.pos
		if t.screening and d.length() < 1.1 and d.dot(side) > 0.2: return true
	return false

const SET_COST := 0.6                                # how much a man who stands there already takes from a drive, for one who sees everything; at the lowest level hardly anything (CR-227)
static func q_craft(ai: AIDirector, p: PlayerSim) -> float: return ai.minds[p.id].L.craft
static func _lane(ai: AIDirector, m: MatchSim, p: PlayerSim, side: float) -> Dictionary:
	var to := -p.pos; var d := to.length(); var u := to / maxf(d, 0.01)
	var on := _on_ball(m, p)
	var beat := 1.0; var help := 0.0
	var perp := Vector2(-u.y, u.x) * side
	for o in m.opp_team(p.team):
		var rel := o.pos + o.vel * 0.15 - p.pos
		var along := rel.dot(u); var lat := rel.dot(perp)
		if o == on and rel.length() < 3.2:
			if along < 0.15: beat = 1.0
			else:
				var free := -lat + (0.55 if _picked(m, p, o, perp) else 0.0)      # defender leaning to the other side, or held up by a screen
				beat = clampf(0.34 + 0.55 * free + 0.045 * o.slow + 0.26 * (p.vmax * p.carry - o.vmax * (0.62 + 0.45 * o.shuffle)) + (0.35 if o.act in [Act.STUMBLE, Act.STEAL, Act.BLOCK] else 0.0) + 0.12 * maxf(0.0, rel.length() - 1.6) - (SET_COST * float(q_craft(ai, p)) if Guard.set_(o) and Guard.fan(p, o) > 0.6 else 0.0), 0.05, 0.97)
		elif along > 0.3:
			var near_lane := absf(lat - 0.6 * sin(PI * clampf(along / maxf(d, 0.1), 0.0, 1.0)))          # the path bends to the chosen side, so help on that side is nearer
			var t_help := maxf(0.0, near_lane - 0.6) / 4.5
			var t_me := maxf(0.05, along / 5.0)
			help = maxf(help, clampf(1.0 - (t_help - t_me * 0.55) / 0.45, 0.0, 1.0) * clampf(o.reach / 2.5, 0.8, 1.15))
	return {"beat": beat, "help": help, "d": d}

## What going to the basket on that side is worth, for the man with the ball or for one who is about to get it.
static func _drive_value(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, side: float, cv: float, holder := true) -> float:
	var l := _lane(ai, m, p, side)
	var rim := Hype.likely(m, false, true, p) * clampf(0.92 - lerpf(0.62, 0.36, q.L.craft) * l.help - 0.0025 * (80 - p.data.layup) + (0.05 if Moves.can_dunk(p) else 0.0), 0.1, 0.96) + 0.10
	var kick := 0.0
	if holder: for t in m.mates(p): kick = maxf(kick, ai.shot_value(m, ai.minds[t.id], t, t.pos, 0.10, true) * 0.80)
	var good := lerpf(rim, maxf(rim, kick), 0.6 * l.help)
	if p.ult > 0 and Ult.kind(p) in ["bull", "sky", "quake", "phantom"]: good = maxf(good, 1.7); l.beat = maxf(l.beat, 0.85)
	elif p.ult > 0 and Ult.kind(p) in ["comet", "glide"]: good = maxf(good, 1.35); l.beat = maxf(l.beat, 0.65)
	if m.n == 1: l.beat = pow(l.beat, 2.2)            # nobody to pass to: set the defender up first
	return l.beat * good + (1.0 - l.beat) * cv * 0.62 - 0.012 * maxf(0.0, p.pos.length() - 6.5)

static func _decide(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim) -> void:
	var opts: Array = []
	var pers: Dictionary = p.data.ai
	var d := p.pos.length()
	var c := BallPlay.contest(m, p)
	var on := _on_ball(m, p)
	var gap := on.pos.distance_to(p.pos) if on != null else 9.0
	c = AIDirector.guarded_in(m, p, p.pos)          # as it will be at the release, not as it is now
	var cv := clock_value(m, q)
	var held := (m.tick - ai.since) / 60.0 if m.n > 1 else 0.0          # how long he has had the ball
	var deep := (m.tick - ai.deep) / 60.0 if ai.deep >= 0 else 0.0          # how long he has stood under the hoop with it: nothing gets better there, help only closes in
	var sv := ai.shot_value(m, q, p, p.pos, c)
	if Ult.on(p, "still"): sv = maxf(sv, Hype.likely(m, Court.is_three(p.pos), false, p) * lerpf(0.85, 0.55, c))
	if Ult.on(p, "rain") or p.mark > 0: sv = maxf(sv, Hype.likely(m, Court.is_three(p.pos), false, p) * lerpf(0.9, 0.6, c))
	# a foot inside the arc with room: a step back makes the same shot worth three (CR-026)
	var line := false
	if d > 5.7 and d < 7.2 and not Court.is_three(p.pos) and m.bstate == B.DRIBBLE and p.stamina > 25.0 and c < 0.45 and left(m, q) > 1.5:
		var far := ai.shot_value(m, q, p, p.pos.normalized() * (d + 1.2), c * 0.6) - 0.08
		if far > sv: sv = far; line = true
	if d < 8.4 or left(m, q) < 2.5: opts.append({"k": "shoot", "u": sv + 0.10 * pers.shoot - (0.0 if d < 7.6 else 0.12) + (0.12 * clampf((p.data.mid - 50) / 30.0, 0.0, 1.0) if d > AIDirector.FINISH and d < 6.4 else 0.0)})
	var can_drive: bool = not (m.bstate == B.HELD and m.dribble_used); var three := need_three(m, q)          # then nobody goes to the ring: whoever gets there finishes
	if can_drive and d > 2.1 and not three:                                 # closer in a drive and a shot are the same lay-up
		for side: float in [-1.0, 1.0]: opts.append({"k": "drive", "side": side, "u": _drive_value(ai, m, q, p, side, cv) + 0.05 * pers.risk})
	for t in m.mates(p):
		var safe := ai.pass_safety(m, p, t); var kind := 0
		var lob := ai.pass_safety(m, p, t, 1) - 0.05
		if lob > safe + 0.08: safe = lob; kind = 1
		var open := ai.open_dist(m, t)
		var at := AIDirector.catch_point(p, t, kind)      # where the ball will meet him, and who will be there by the time he shoots (docs/08 §3)
		var wait := AIDirector.WINDUP + AIDirector.flight(p.pos.distance_to(at), kind)
		var tv := ai.shot_value(m, ai.minds[t.id], t, at, AIDirector.guarded_in(m, t, at, wait), true, wait)
		if at.length() < 3.0 and open < 1.2: tv -= 0.15
		if at.length() > 2.6 and not three: for side: float in [-1.0, 1.0]: tv = maxf(tv, _drive_value(ai, m, ai.minds[t.id], t, side, cv, false) * 0.85)      # he may attack the man who runs at him
		tv = maxf(tv, cv * float(q.L.move))
		if t.calling > 0: tv += 0.10
		if t.id == m.human_id: tv += 0.07
		var up := Passing.chance(m, p, t)                  # high to the ring, for him to finish in the air (CR-028 F1)
		if up > 0.30 and not three and ai.rng.randf() < 0.25 + 0.75 * float(q.L.craft): opts.append({"k": "pass", "to": t.id, "kind": 3, "u": up * (Hype.base(m, false, true) + float(m.house == "flash") + Hype.pull(m, t)) - (1.0 - up) * 0.75 + 0.10 * pers.pass})
		opts.append({"k": "pass", "to": t.id, "kind": kind, "u": safe * tv - (1.0 - safe) * 1.0 + 0.07 * pers.pass})
	opts.append({"k": "hold", "u": cv * ((0.97 if can_drive else 0.70) - 0.07 * clampf(held - 1.2, 0.0, 3.0) - 0.60 * clampf(deep - 0.4, 0.0, 1.2))})      # a ball that does not move lets the defence set itself
	var tac: int = ai.tactic[p.team][0]
	if tac > 0:
		for o in opts: if o.k == "drive": o.u += 0.14 if tac == 2 else -0.10
		if tac == 1 and Court.is_three(p.pos): opts[0].u += 0.09
	q.why = opts; var ch := ai.pick(opts, q.L.temp)
	if ch.k in ["drive", "pass"] and q.plan.k != "drive" and left(m, q) > 4.0 and ai.rng.randf() < q.L.dawdle: ch = {"k": "hold"}   # beginners miss the moment
	var old: String = q.plan.k
	if old == "drive" and ch.k == "hold": return
	match ch.k:
		"shoot":
			if c > 0.55 and d > 2.0 and p.stamina > 20 and ai.rng.randf() < 0.30 and left(m, q) > 3.0: q.plan = {"k": "pump", "t0": m.tick}
			else:
				_shoot_plan(ai, m, q); if line: q.plan["back"] = true
				elif c > 0.25 and d > 4.6 and d < 7.6 and m.bstate == B.DRIBBLE and p.stamina > 30.0 and (p.data.three if d > 5.4 else p.data.mid) > 72 and ai.rng.randf() < 0.55: q.plan["back"] = true          # makes his own room first
		"pass": q.plan = {"k": "pass", "to": ch.to, "kind": ch.kind, "t0": m.tick}
		"drive":
			if old == "drive" and q.plan.side == ch.side: return
			q.plan = {"k": "drive", "side": ch.side, "t0": m.tick}
		_:
			if can_drive and m.bstate == B.DRIBBLE and gap < 2.3 and p.stamina > 25 and deep < 0.7 and ai.rng.randf() < 0.20 + p.data.handle * 0.0022:
				_dribble_move(ai, m, q, p); return
			if old != "hold" or p.pos.distance_to(q.goal) < 0.5:
				var a := atan2(p.pos.x, p.pos.y) + ai.rng.randf_range(-0.55, 0.55)
				q.goal = Court.dir(clampf(a, -1.0, 1.0)) * ai.rng.randf_range(6.6, 7.9)
			q.plan = {"k": "hold"}
			_maybe_screen(ai, m, p)

static func _shoot_plan(ai: AIDirector, m: MatchSim, q: AIDirector.Mind) -> void:
	q.plan = {"k": "shoot", "ms": clampf(ai.rng.randfn(), -2.6, 2.6) * float(q.L.time_ms) * AIDirector.far_nerves(m.players[q.id].pos.length()), "t0": m.tick}

static func _dribble_move(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim) -> void:
	var K := Intent.Skill; var s: Array = [K.CROSS, K.CROSS, K.HESI, K.INOUT, K.HOP, K.COMBO]
	if p.data.handle > 60: s.append_array([K.BEHIND, K.SPIN, K.COMBO, K.HOP])
	if p.data.mid > 68 or p.data.three > 68: s.append(Intent.Skill.STEPBACK)
	q.plan = {"k": "move", "skill": s[ai.rng.randi() % s.size()], "dir": (-p.pos).normalized() * 0.9, "t0": m.tick + 1, "left": 1 + ai.rng.randi() % 2 if ai.rng.randf() < (0.10 + 0.005 * p.data.handle) * (1.0 - float(q.L.lapse)) else 0}

static func _maybe_screen(ai: AIDirector, m: MatchSim, p: PlayerSim) -> void:          # discipline: how much he plays for the team action
	var pl: Dictionary = ai.play[p.team]
	if not pl.is_empty() or m.n < 2 or m.shot_clock < 5.0 or ai.rng.randf() > 0.16 * (1.0 + 0.6 * p.data.ai.get("discipline", 0.0)): return
	call_screen(ai, m, p)

## The best screener comes to the ball handler's defender. Also used when the human asks for a screen.
static func call_screen(ai: AIDirector, m: MatchSim, p: PlayerSim) -> void:
	var best: PlayerSim = null
	for t in m.mates(p):
		if t.id != m.human_id and (best == null or t.data.strength - 9.0 * t.pos.distance_to(p.pos) > best.data.strength - 9.0 * best.pos.distance_to(p.pos)): best = t
	if best == null: return
	ai.play[p.team] = {"k": "screen", "by": best.id, "for": p.id, "side": 1.0 if best.pos.x >= p.pos.x else -1.0, "t0": m.tick, "stage": 0}
	m.emit("SCREEN_CALL", best.id, {"for": p.id})

static func _off_ball(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	if q.plan.k in ["shoot", "move", "pump", "drive", "pass"]: q.plan = {"k": "space"}
	var pl: Dictionary = ai.play[p.team]
	if not pl.is_empty() and (m.tick - pl.t0 > 300 or m.owner != pl.for): ai.play[p.team] = {}; pl = {}
	if not pl.is_empty() and pl.by == p.id and _screen(ai, m, q, p, it, pl): return
	if m.owner < 0: ai.steer(p, it, q.goal, false); return
	var h := m.players[m.owner]
	if q.plan.k == "cut":
		var u: Vector2 = q.plan.to
		ai.steer(p, it, u, true); ai.avoid(m, p, it)
		if p.pos.distance_to(u) < 0.5 or m.tick - q.plan.t0 > 90: q.plan = {"k": "space"}; q.next = m.tick + 20
		elif p.pos.length() < 3.0: AIDirector.raise_hand(p, it, 2)
		return
	if m.tick >= q.next:
		q.next = m.tick + int(q.L.think) * 3 + ai.rng.randi() % 10
		_space(ai, m, q, p, h, it)
	ai.steer(p, it, q.goal, p.pos.distance_to(q.goal) > 2.5, 0.25); ai.avoid(m, p, it)

static func _space(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim, it: Intent) -> void:
	# back cut when the defender has lost the man or overplays the pass
	var g := m.players[q.man]
	var guard := _on_ball(m, p)
	var three := need_three(m, q)
	if not three and m.cleared and guard != null and p.pos.length() > 3.5 and ai.rng.randf() < 0.22 + 0.10 * p.data.ai.hustle:
		var between := guard.pos.length() < p.pos.length() - 0.5
		var blind := absf(wrapf(Court.yaw(p.pos - guard.pos) - guard.face, -PI, PI)) > 1.75
		var crowded := h.pos.length() < 3.6
		if (not between or blind) and not crowded:
			q.plan = {"k": "cut", "to": Vector2(clampf(p.pos.x * 0.14, -0.9, 0.9), 1.0), "t0": m.tick}; return
	var best := q.goal; var bs := -1e9
	var driving := h.pos.length() < 5.0
	for s in SPOTS:
		var r: float = p.data.three if Court.is_three(s) else p.data.mid * 0.72
		var big: bool = p.data.three < 62
		if s.length() < 3.2: r = 78.0 if big and not driving else 38.0
		if three and not Court.is_three(s): r *= TWO
		r *= 1.0 + 0.15 * Hype.lean(m) * (1.0 if Court.is_three(s) else -1.0)          # the rule of the day pays outside or at the ring
		var u := r * 0.012 - p.pos.distance_to(s) * 0.075
		var dh := h.pos.distance_to(s)
		if dh < 3.6: u -= (3.6 - dh) * 0.5
		if dh > 8.5: u -= 0.4
		for t in m.mates(p):
			if t == h: continue
			var other: Vector2 = ai.minds[t.id].goal if t.id != m.human_id else t.pos
			var dt := other.distance_to(s)
			if dt < 3.8: u -= (3.8 - dt) * 0.5
		var lane := -h.pos
		var k := clampf((s - h.pos).dot(lane) / maxf(lane.length_squared(), 0.1), 0.0, 1.0)
		if (h.pos + lane * k).distance_to(s) < 1.5: u -= 0.5
		var od := 9.0
		for o in m.opp_team(p.team): od = minf(od, o.pos.distance_to(s))
		u += minf(od, 3.0) * 0.10 + ai.rng.randf() * 0.18
		if s.distance_to(q.goal) < 0.4: u += 0.14
		var place := SPOTS.find(s)
		if q.chem > 0 and h.id == m.human_id and ai.touch >= 0 and place < AIDirector.PLACES - 1: u += 3.0 * AIDirector.TRUST[q.chem] * (ai.expects(ai.touch, place) - 1.0 / AIDirector.PLACES)      # where he usually finds somebody
		if u > bs: bs = u; best = s
	q.goal = best
	if ai.open_dist(m, p) > 2.4 and p.pos.length() < 7.8: AIDirector.raise_hand(p, it, 20)
	if g == null: return

static func _screen(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent, pl: Dictionary) -> bool:
	var h := m.players[pl.for]
	var on := _on_ball(m, h)
	if on == null: return false
	if pl.stage == 0:
		var perp := (Court.HOOP - h.pos).normalized(); perp = Vector2(-perp.y, perp.x)
		var side := signf(perp.x * pl.side) if perp.x != 0.0 else 1.0
		var spot := on.pos + perp * side * (p.radius + on.radius + 0.10)
		ai.steer(p, it, spot, true, 0.16); ai.avoid(m, p, it, on.id)
		if p.pos.distance_to(spot) < 0.35 or m.tick - pl.t0 > 170: pl.stage = 1; pl["set"] = m.tick; pl["at"] = p.pos
		return true
	if pl.stage == 1:
		it.guard = true
		var go: int = pl.get("go", 0); var mine: bool = pl.get("asked", false)          # called by the player: he waits longer for the word, and leaves on it. Else he goes when the man with the ball comes by, not while that one still stands there (CR-230)
		if go > 0 and m.tick - pl.set > 5 or m.tick - pl.set > (80 if mine else 44) or not mine and h.pos.distance_to(p.pos) < 1.0 and h.vel.length() > 1.2 and m.tick - pl.set > 14: pl.stage = 2; pl["roll"] = m.tick
		return true
	var pop: bool = p.data.three > 68 if pl.get("go", 0) == 0 else pl.go == 2
	if pl.get("to_k", -1) != int(pop):                       # one place, chosen when he leaves: worked out anew every tick it ran away from him along the arc (CR-026)
		pl["to_k"] = int(pop); pl["to"] = Vector2(clampf(p.pos.x, -1.2, 1.2), 1.1) if not pop else Court.dir(clampf(atan2(p.pos.x, p.pos.y) + 0.45 * pl.side, -1.25, 1.25)) * 7.3; pl.roll = m.tick
	var to: Vector2 = pl.to
	ai.steer(p, it, to, true); ai.avoid(m, p, it); AIDirector.raise_hand(p, it, 2)
	q.goal = to
	if p.pos.distance_to(to) < 0.5 or m.tick - pl.roll > 100:
		ai.play[p.team] = {}
		if pl.get("go", 0) > 0: q.next = m.tick + 90          # told to be there: he stays and waits for the ball
	return true
