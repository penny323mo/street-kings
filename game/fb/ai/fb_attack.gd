class_name FbAttack
extends RefCounted
## With the ball: the man on it, the man it comes to, and the two who offer themselves.
const A := FbPlayer.Act
const K := FbIntent.PassKind

# ---- the man on the ball ----
static func ball(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	for o in m.players: if o.id == ai.human and o.calling > 57 and o.team == p.team and (q.plan.k in ["drive", "hold", "duel"] or q.plan.k == "shoot" and m.tick < q.plan.go and q.plan.p < 0.8): q.next = mini(q.next, m.tick + 5); if q.plan.k == "shoot": q.plan.to_tick = mini(q.plan.to_tick, m.tick + 5)          # somebody shouts for it
	if q.plan.k == "skill":
		if p.act == A.SKILL: it.move = p.info.exit; return
		if p.skilled >= q.plan.at: q.trick_to = m.tick + roundi(ai.rng.randf_range(150.0, 330.0) * (1.15 - float(p.data.fb.ai.dribble))); var on := 8 if q.plan.has("goal") else 16; q.plan = {"k": "drive", "dir": q.plan.dir if on == 16 else (FbPitch.goal(p.team) - p.pos).normalized(), "fast": true, "to_tick": m.tick + on}; q.next = m.tick + on          # and on past him
		elif m.tick < q.plan.to_tick: it.move = q.plan.dir; it.skill = q.plan.move; return
	if q.plan.k in ["shoot", "pass"] and m.tick >= q.plan.go and _swings(p): q.plan.to_tick = maxi(q.plan.to_tick, m.tick + 2)          # no second thoughts while the ball is a stride ahead of him: the kick would go where the new thought leads
	if not q.plan.k in ["drive", "shoot", "pass", "hold", "duel"] or m.tick >= q.next and q.plan.k in ["drive", "hold", "none", "duel"] or m.tick >= q.plan.get("to_tick", 0): decide(ai, m, q, p)
	act(ai, m, q, p, it)
	_answers(ai, m, q, p)
const HEARS := 24                            # ticks: he has heard it, has looked, and has had a thought about it
const NO_WAY := 0.55                         # a pass that arrives less often than that is not one he would play because somebody asks
## The player calls and the ball does not come: he shakes his head, once for each call, so that one sees that he has heard it (CR-153). As long as that call lasts he plays it to him only when there is a way, or he would say no and pass into the man in one breath.
static func _answers(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer) -> void:
	if m.tick - q.had > 6: q.got = m.tick
	q.had = m.tick
	if ai.human < 0 or ai.human == p.id: return
	var me: FbPlayer = m.players[ai.human]
	if me.team != p.team or me.calling <= 0 or me.out > 0 or q.told == me.called or m.tick - maxi(me.called, q.got) < HEARS: return
	if p.act != A.NONE or not p.kick.is_empty() or not q.plan.k in ["drive", "hold", "duel"]: return          # a pass, a shot, a trick: that is an answer too
	for kind: int in [K.GROUND, K.LOFTED]: if pass_odds(m, p, me, kind, m.ball.flat(), Vector2.ZERO).sure >= NO_WAY: return
	q.told = me.called; p.refuses = 40; p.refuse_to = me.id; m.emit("NO_LANE", p.id)
## His foot is on its way to the ball: what he has begun he finishes.
static func _swings(p: FbPlayer) -> bool: return not p.kick.is_empty() or p.act in FbKick.FOLLOW and p.t < p.info.get("hit", -1)
static func act(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	var pl := q.plan
	match pl.k:
		"shoot":
			if m.tick < pl.go - 1 and p.charge > 0.12 and m.tick % int(q.L.think) == 0 and pl.get("p", 0.0) > 0.0 and ai.rng.randf() < q.L.trick and m.tick - p.skilled > FbSkill.REST:          # a second look while he swings: is the way still open?
				var c := _strike(m, p, m.ball.flat(), FbPitch.goal(p.team), 0.4, pl.go - m.tick, q.err * 0.3)
				if c.p < 0.40 * pl.p and c.p < 0.30: it.skill = FbIntent.Skill.FAKE_SHOT; it.move = _side(m, p); q.plan = {"k": "drive", "dir": it.move, "fast": false, "to_tick": m.tick + 40}; q.next = m.tick + 40; return
			if m.tick < pl.go - 1 and p.charge > 0.18 and not pl.get("first", false) and pl.get("hot", true):          # a man is nearly there: now, with the power he has, not when the bar is right
				for o in m.players: if o.team != p.team and o.out <= 0 and not o.act in [A.FALL, A.GETUP] and _there(o, m.ball.flat() + p.vel * 0.2, 0.28) > 0.5: pl["hot"] = false; if ai.rng.randf() < q.L.one: pl.to_tick -= pl.go - m.tick; pl.go = m.tick; break
			if m.tick == pl.go and not pl.get("first", false) and pl.get("late", 0) < 12 and absf(p.fwd().angle_to(pl.aim - m.ball.flat())) > FbKick.TURN - 0.15: pl.go += 3; pl.to_tick += 3; pl["late"] = pl.get("late", 0) + 3          # not yet round: a moment longer rather than with the heel
			var from: Vector2 = pl.get("from", m.ball.flat() + p.vel * 0.25); if p.act in FbKick.FOLLOW and p.t <= p.info.get("hit", -1): from = Vector2(p.info.at.x, p.info.at.z)
			var d: Vector2 = pl.aim - from; var up := FbPitch.ahead(p.team); if d.x * up < 0.5: d.x = 0.5 * up          # a stride before the line: into the net, not back out of it
			it.move = d.normalized(); it.aim = it.move; it.sprint = m.tick < pl.go and pl.get("run", false); it.shoot = m.tick < pl.go; it.curl = pl.get("curl", 0.0); it.chip = pl.get("chip", false)
		"pass":
			it.move = pl.dir; it.pass_ball = m.tick < pl.go; it.pass_to = pl.to; it.pass_kind = pl.kind
		"hold": it.shield = true; it.move = pl.dir * 0.5
		"drive": it.move = pl.dir; it.sprint = pl.fast
		"duel":          # at a pace at which he can still do something, and the move so early that the feint comes when the man is near enough to believe it
			var o: FbPlayer = m.players[pl.on]; var M: Dictionary = FbSkill.MOVES[pl.move]; var s := (int(M.first) + int(M.tell) + 3) * FbPitch.TICK; var d := o.pos - p.pos; var l := d.length()
			it.move = (d / maxf(l, 0.1)).lerp((FbPitch.goal(p.team) - p.pos).normalized(), 0.3).normalized() * (0.6 if l < 5.0 else 1.0); it.sprint = l > 5.5
			if m.owner == p.id and (o.pos + o.vel * s).distance_to(p.pos + p.vel * s) < pl.near: var out := (FbPitch.goal(p.team) - o.pos).normalized(); q.plan = {"k": "skill", "move": pl.move, "dir": out, "goal": true, "at": m.tick, "to_tick": m.tick + 12}; it.move = out; it.skill = pl.move          # past him on the side where there is room, and out of it towards the goal

static func decide(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer) -> void:
	ai.busy = true
	var L := q.L; var at := m.ball.flat(); var t := p.team; var goal := FbPitch.goal(t); var taste: Dictionary = p.data.fb.ai; var near := FbAI.room(m, t, p.pos); near = lerpf(near, minf(near, _soon(m, p)), L.one); var own := FbAI.value(t, at); var opts := []; var brk := float(taste.get("break", 0.0))          # a team that breaks: forward before anything else (CR-206)
	q.next = m.tick + int(L.think); var late: bool = m.clock < 25.0 and m.score[t] < m.score[1 - t]
	var danger := 0.08 + own * 0.35 + FbAI.value(1 - t, at) * (1.0 if FbAI.behind(m, p) > 0 else 1.5)          # what it costs to lose the ball here: with nobody behind him in front of his own goal it is a goal
	# shoot
	var fresh := m.opens()
	var gold := ai.leans(p, FbArts.SHOTS); var round_ := ai.leans(p, ["swerve"]); var far_ := ai.leans(p, ["cannon"])          # a shot that would be a skill of his
	if m.direct < 0 and at.distance_to(goal) < (17.0 if FbUlt.on(p, "quake") else maxf(13.0 if far_ <= 0.0 else 15.0, 13.0 + 3.0 * float(taste.get("far", 0.0)))) and not ai.only_passes and at.distance_to(goal) <= ai.within:
		var full := clampf(0.18 + at.distance_to(goal) * 0.040, 0.26, 0.75); var foes_ := m.players.filter(func(o: FbPlayer) -> bool: return o.team != t and o.out <= 0 and not o.act in [A.FALL, A.GETUP])
		for pw: float in [full, 0.25] if full > 0.34 and at.distance_to(goal) < 8.0 and near < 2.2 else [full]:          # with a proper swing, or near the goal quickly before the man is there
			var hold := maxi(int(pw * FbKick.FULL), 6); var c := _strike(m, p, at, goal, pw, hold, q.err * 0.3); var rob := 0.0
			for o: FbPlayer in foes_: rob = maxf(rob, _there(o, c.from, (hold + 11) * FbPitch.TICK) * 0.55)          # what he sees less well the weaker he is: q.err is in the chance above
			var luck: float = maxf(c.p * (1.0 + 0.25 * gold), 0.36 * round_)          # round the man who stands in the way: about two of five go in (tests/fb_skills.gd)
			var v: float = 0.05 * gold + luck * 0.80 * (1.0 - rob) - rob * 0.06 + 0.05 * taste.shoot - 0.03 + (0.05 if late else 0.0) + (0.20 * float(taste.get("far", 0.0)) if at.distance_to(goal) > 7.0 else 0.0)          # far: a team that shoots on sight (CR-206)
			if fresh and (c.p < 0.75 or at.distance_to(goal) > 6.0 or q.level < 3 and near < 2.5): v = -1.0          # nobody shoots straight from a kick-off unless the way is really open
			opts.append([v, {"k": "shoot", "aim": c.aim + Vector2(0, rng_n(ai) * float(L.aim) * strays(at.distance_to(goal))), "go": m.tick + hold, "to_tick": m.tick + hold + 30, "curl": 0.0, "p": c.p if round_ <= 0.0 else 0.0, "run": at.distance_to(goal) > 3.5 and near > 0.9}])
	# pass
	var passer := float(L.lean) > 0.0 and FbArts.passer(m, p); var top := -INF; for o: Array in opts: top = maxf(top, o[0])
	for o in m.players:
		if o.team != t or o.id == p.id or o.out > 0 or o.act in [A.FALL, A.GETUP]: continue
		for kind: int in [K.GROUND, K.THROUGH, K.LOFTED]:
			if kind == K.THROUGH and o.vel.x * FbPitch.ahead(t) < 1.2: continue
			var ld := FbKick.lead(m, p, o, kind, 0.3); var to: Vector2 = ld.p; var l := to.distance_to(at)
			if l < 2.2 or l > (21.0 if kind == K.LOFTED else 15.0) or kind == K.LOFTED and l < 5.0: continue
			if l > 8.0 and o.calling <= 0 and m.tick - ai.free_at[o.id] < int(L.react): continue          # a man far away is not seen the moment he is free: the better the player, the sooner
			var w := pass_odds(m, p, o, kind, at, q.err * 0.2, ld); var free: float = w.free; var sure: float = w.sure
			if o.id == ai.human and o.calling > 0 and q.told == o.called and sure < NO_WAY: continue          # he has just said that there is a man in the way
			var there := FbAI.worth(t, to) + FbAI.value(t, to) * lerpf(-0.25, 0.25, clampf(free / 3.0, 0.0, 1.0)); if to.distance_to(goal) < 9.0: there = maxf(there, 0.75 * FbAI.chance(m, o, to, 0.4, Vector2.ZERO, float(w.s) * 0.5).p)          # a friend free in front of the goal
			var lost := 0.08 + own * 0.35 + FbAI.value(1 - t, to if kind == K.LOFTED else at.lerp(to, 0.4)) * (1.0 if FbAI.behind(m, p) > 0 else 1.5)          # a ball that is lost far up the pitch costs less than one lost here
			var v := sure * there - (1.0 - sure) * (lost + (0.5 if fresh else 0.0)) - 0.012
			if passer and v + maxf(0.75 - sure, 0.0) * (there + lost) + 0.05 > top - 4.0 * float(L.temp):          # one of his own skills? Asked only for a pass that could still be the best idea
				var own_ := FbArts.pass_for(m, p, o.id, kind, to)
				if own_ != "": var more := (maxf(sure, {"boards": 0.75, "thread": 0.55}.get(own_, sure)) - sure) * float(L.lean); v += more * (there + lost + (0.5 if fresh else 0.0)) + 0.05 * float(L.lean); sure += more          # what arrives with it and without (tests/fb_skills.gd)
			if kind == K.LOFTED and FbKick.crossing(t, at, to) and free > 0.7: v += CROSS * sure          # across to the man in front of the goal: he need not take it down (CR-204)
			top = maxf(top, v)
			if FbUlt.ready(o) and o.data.fb.ult in ["quake", "bend", "phantom", "still"] and to.x * FbPitch.ahead(t) > -5.0: v += 0.07 * sure          # everybody sees that his bar is full: give it to him
			v += 0.03 * float(taste["pass"]) + 0.09 * float(taste.get("keep", 0.0)) + 0.012 * brk * clampf((to.x - at.x) * FbPitch.ahead(t), -4.0, 8.0) + (0.05 if near < 1.5 else 0.0) + ((0.95 * minf(sure * 1.7, 1.0) * clampf(free, 0.3, 1.0) if o.calling > 0 else 0.04 * clampf(free - 1.0, 0.0, 2.0)) if o.id == ai.human else (0.02 if o.calling > 0 else 0.0)) - (0.05 if m.tick - ai.minds[o.id].gave < 50 and to.x * FbPitch.ahead(t) < at.x * FbPitch.ahead(t) else 0.0)
			if m.direct == p.id: v += 0.05 * float((to.x - at.x) * FbPitch.ahead(t) < -1.0)          # a kick-off goes back to somebody who has room
			opts.append([v, {"k": "pass", "sure": sure, "to": o.id, "kind": kind, "dir": (to - at).normalized(), "go": m.tick + (3 if l < 6.0 or kind == K.THROUGH else 10), "to_tick": m.tick + 34}])
	# run with it
	if m.direct < 0 or m.tick % 2 == 0:
		var lose := danger; var foes := m.players.filter(func(o: FbPlayer) -> bool: return o.team != t and o.out <= 0 and not o.act in [A.FALL, A.GETUP]); var v0 := p.vel; var by := m.nearest(p, 1 - t); var hug := clampf((1.7 - near) / 1.1, 0.0, 1.0) * lerpf(1.0, 0.75, p.r.dribbling)
		var cry: FbPlayer = m.players[ai.human] if ai.human >= 0 and ai.human != p.id and m.players[ai.human].team == t and m.players[ai.human].calling > 0 and m.players[ai.human].out <= 0 and shut(m, t, at, m.players[ai.human].pos) else null          # he calls and there is a man in front of the ball: a step to the side, then it can go
		var held: Array[float] = []; for o: FbPlayer in foes: held.append(_held_up(o))
		var up_ := FbPitch.ahead(t); var easy := lerpf(0.92, 0.62, p.r.dribbling); var trot := p.vmax * 0.80; var n_foes := foes.size(); var run_ := p.vel if p.vel.length() > 1.0 else p.fwd(); var eye := q.err * 0.4
		for i in 14:
			var d := (goal - at).normalized() if i == 0 else ((goal - at).normalized().rotated(0.38) if i == 13 else Vector2.from_angle(TAU * i / 12.0)); var turn := absf(run_.angle_to(d)); var on := maxf(v0.dot(d), 0.0); var risk := hug * (0.32 + 0.30 * cos(d.angle_to(by.pos - p.pos))) if by != null else 0.0;          # a man at his heels: away from him is better than towards him
			var got := -INF; var far := 0.0          # risk: once somebody is there for certain the others add nothing
			for step in 4:                                     # how far does he get on this way before somebody is there?
				var l := 2.0 + 1.9 * step; var to := at + d * l; var line := (absf(goal.x - at.x)) / maxf(d.x * up_, 0.01); var cross := at.y + d.y * line
				if line < l + 0.8 and line < 8.0 and absf(cross) < FbPitch.GOAL_W * 0.5 - 0.35:          # this way leads between the posts: he can carry it over the line
					var sl := line / trot + turn * 0.10; for n in n_foes: risk = maxf(risk, _there_in(foes[n], Vector2(goal.x, cross) - d * 0.4, sl, held[n]) * easy)
					var vl := 0.72 * (1.0 - risk) - risk * lose; if vl > got: got = vl; far = line + 1.0
					break
				if absf(to.x) > FbPitch.HALF_L - 0.7 or absf(to.y) > FbPitch.HALF_W - 0.7: break
				var s := l / lerpf(trot, on, clampf(0.4 - l * 0.03, 0.0, 1.0) if on < trot else 0.0) + turn * 0.10
				for n in n_foes: risk = maxf(risk, _there_in(foes[n], to + eye, s, held[n]) * easy)
				var worth := FbAI.worth(t, to); var left := to.distance_to(goal)
				if left < 8.0 and risk < 0.7:                      # and what would he have there: a man in the way, or the open goal?
					var open := 0.0
					for n in n_foes: open = maxf(open, _there_in(foes[n], to.lerp(goal, 0.45), s + 0.25, held[n]))
					var foot := maxf(absf(goal.x - to.x) - 0.40 * p.vmax * 0.8, 0.0)          # a swing takes a third of a second: at a run his foot meets the ball a good two metres further on, and there has to be some way left to the goal
					worth = maxf(worth, 0.72 * clampf(foot / 0.8, 0.0, 1.0) * (1.0 - 0.75 * open) * clampf(1.25 - left / 10.0, 0.0, 1.0) * clampf(absf(goal.x - to.x) / maxf(left, 0.1) * 1.4, 0.0, 1.0))
				var v := worth * (1.0 - risk) - risk * lose
				if v > got: got = v; far = l
				if 0.7201 * (1.0 - risk) - risk * lose < got: break          # nowhere further on this way can be worth more than what he has already: no place is worth more than 0.72, and the risk only grows
			if got == -INF: continue
			if cry != null and not shut(m, t, FbPitch.clamp_in(at + d * 1.4, 0.4), cry.pos): got += 0.30 * (1.0 - clampf(_near_on(m, t, at + d * 1.0), 0.0, 1.0))
			opts.append([got + 0.030 * float(taste.dribble) - 0.010 * turn + 0.05 * brk * d.x * up_, {"k": "drive", "dir": d, "fast": far > 3.0 and turn < 0.9 and p.stamina > 0.15, "to_tick": m.tick + int(L.think)}])
	var tight := clampf((1.7 - near) / 1.1, 0.0, 1.0)
	if m.direct < 0 and at.distance_to(FbPitch.own(t)) < 11.0 and near < 2.6:          # nothing on in front of his own goal: away with it, up the pitch and where nobody of theirs stands
		for i in 7:
			var d := Vector2(FbPitch.ahead(t), 0.0).rotated((i - 3) * 0.36); var to := FbPitch.clamp_in(at + d * 10.0, 0.5); var clear := FbKick.lane(m, t, at + q.err * 0.2, at + d * 6.0); var ours := 9.0; var theirs := 9.0          # and rather to where one of his own can fetch it
			for o in m.players: if o.id != p.id and o.out <= 0: var far := (o.pos + o.vel * 0.8).distance_to(to); ours = minf(ours, far) if o.team == t else ours; theirs = minf(theirs, far) if o.team != t else theirs
			opts.append([-0.05 + 0.10 * clampf((theirs - ours) / 3.0, -1.0, 1.0) * float(L.run) - (1.0 - clear) * danger - 0.5 * FbAI.value(1 - t, to), {"k": "pass", "sure": 0.0, "to": -2, "kind": K.GROUND, "dir": d, "go": m.tick + 10, "to_tick": m.tick + 34}])
	opts.append([FbAI.worth(t, at) - own * 0.5 - 0.02 - tight * danger * lerpf(0.55, 0.30, p.r.strength), {"k": "hold", "dir": (p.pos - at).normalized(), "to_tick": m.tick + 24}])
	var move_ := ai.leans(p, FbArts.MOVES)
	if ai.rng.randf() < L.trick or move_ > 0.0 and ai.rng.randf() < move_ * 0.7: _tricks(ai, m, p, opts, own, danger, move_)
	_take_on(ai, m, q, p, opts, danger)
	var best := -INF; var pick := {}; var whim := {}          # his misjudgement of an idea (to shoot, to run, to give it to him), and a little one of each way to do it: else the idea with the most ways would always win
	for o: Array in opts:
		var idea := str(o[1].k, o[1].get("to", "")); if not whim.has(idea): whim[idea] = rng_n(ai)
		var v: float = o[0] + (float(whim[idea]) * 0.95 + rng_n(ai) * 0.30) * float(L.temp) * (0.35 + own * 2.0)          # far from the goal the ideas differ by little, and so does his judgement
		if v > best: best = v; pick = o[1]
	q.why = opts; q.plan = pick
	if pick.k == "pass": q.gave = m.tick
## Will a pass to that friend arrive? What decides is by how many seconds the first opponent is at the place before the ball is under control; measured with some 750 passes that were ordered in matches.
static func pass_odds(m: FbSim, p: FbPlayer, o: FbPlayer, kind: int, at: Vector2, eye: Vector2, ld := {}) -> Dictionary:          # ld: FbKick.lead, if it is known already
	if ld.is_empty(): ld = FbKick.lead(m, p, o, kind, 0.3)
	var to: Vector2 = ld.p; var high := kind == K.LOFTED; var early := -1.0
	var lane := FbKick.lane(m, p.team, at + eye, to, high); if kind == K.GROUND and lane < 0.5 and not FbKick.bank(m, p, at, to, Vector2.ZERO).is_empty(): lane = 0.50          # off the boards about every second one arrives (measured)
	for e in m.players: if e.team != p.team and e.out <= 0 and not e.act in [A.FALL, A.GETUP]: early = maxf(early, float(ld.s) + 0.1 - (maxf((to - e.pos - e.vel * 0.3).length() - 0.6, 0.0) / (e.vmax * 0.80)))
	var sure := lane * clampf(0.78 - 0.30 * early, 0.45, 0.97) * (0.72 if kind == K.THROUGH else 1.0) if not high else lerpf(0.45, 1.0, lane) * clampf(0.60 - 0.31 * early, 0.05, 0.85) * (0.15 if shut(m, p.team, at, to) else 1.0)
	return {"to": to, "s": ld.s, "l": to.distance_to(at), "lane": lane, "early": early, "free": FbAI.room(m, p.team, to), "sure": sure * lerpf(0.82, 1.0, p.r.passing)}
## A man right in front of the ball: no lob gets over him.
static func shut(m: FbSim, team: int, at: Vector2, to: Vector2) -> bool:
	var u := (to - at).normalized()
	for o in m.players: if o.team != team and o.out <= 0 and not o.act in [A.FALL, A.GETUP]: var e := o.pos - at; if e.dot(u) > 0.1 and e.dot(u) < 1.9 and absf(u.cross(e)) < 0.55: return true
	return false
## A shot asked for now: what is it worth when his foot gets to the ball? The ball may be a stride ahead of him, he has gone on by then, and perhaps not yet turned to the goal.
static func _strike(m: FbSim, p: FbPlayer, at: Vector2, goal: Vector2, power: float, hold: int, eye: Vector2) -> Dictionary:
	var touch: int = p.next_touch.get("tick", m.tick) - m.tick; var s := (hold + 13 if touch <= 0 else (touch if touch >= hold + 13 else maxi(hold + 13, touch + 15))) * FbPitch.TICK; var u := (goal - at).normalized(); var spot := at + p.vel * minf(s, 0.25) + u * p.vel.length() * 0.7 * maxf(s - 0.25, 0.0); var back := absf(p.fwd().angle_to(goal - at)) - 4.5 * maxf(hold * FbPitch.TICK - 0.05, 0.0)
	if touch >= hold + 8 and p.next_touch.has("at"): spot = Vector2(p.next_touch.at.x, p.next_touch.at.z)          # the ball is a stride ahead: that is where his foot gets to it
	for o in m.players:          # he does not run through a man: who backs off in front of him is still in front of him when his foot gets to the ball
		if o.team == p.team or o.out > 0 or o.fooled > 0 or o.act in [A.FALL, A.GETUP]: continue
		var e := o.pos - at; var on := e.dot(u); if on < 0.25 or absf(u.cross(e)) > 0.75: continue
		var gap := maxf(on + o.vel.dot(u) * minf(s, 0.5) - (spot - at).dot(u), 0.7); if on - gap < (spot - at).dot(u): spot = at + u * maxf(on - gap, 0.0) + u.orthogonal() * (spot - at).dot(u.orthogonal())
	spot = FbPitch.clamp_in(spot, 0.3); var c := FbAI.chance(m, p, spot, power, eye, s * 0.7, back > FbKick.TURN); c["from"] = spot; return c
## A bad eye is wrong by an angle: from three metres he misses the place he aims at by less than from eight. LEVELS.aim is metres from AIMED and beyond.
const AIMED := 8.0
static func strays(d: float) -> float: return clampf(d / AIMED, 0.35, 1.0)
static func _near_on(m: FbSim, team: int, at: Vector2) -> float: return 1.0 - clampf((FbAI.room(m, team, at) - 0.6) / 0.8, 0.0, 1.0)
## To the side on which there is room.
static func _side(m: FbSim, p: FbPlayer) -> Vector2:
	var u := FbSkill.way(p); var a := u.rotated(1.05); var b := u.rotated(-1.05); return a if FbAI.room(m, p.team, FbPitch.clamp_in(p.pos + a * 2.2, 0.8)) >= FbAI.room(m, p.team, FbPitch.clamp_in(p.pos + b * 2.2, 0.8)) else b
## How near the nearest opponent will be when a pass could leave his foot. Good players see him come.
static func _soon(m: FbSim, p: FbPlayer) -> float:
	var best := 9.0; for o in m.players: if o.team != p.team and o.out <= 0 and not o.act in [A.FALL, A.GETUP]: best = minf(best, (o.pos + o.vel * 0.45).distance_to(p.pos + p.vel * 0.45))
	return best
## 0..1: is that opponent at a place in so many seconds?
static func _there(o: FbPlayer, to: Vector2, s: float) -> float: return _there_in(o, to, s, _held_up(o))
## s before he can go: he has missed and has to find his feet first, that is the moment to go; or he goes the wrong way.
static func _held_up(o: FbPlayer) -> float:
	if o.act in [A.TACKLE, A.BLOCK, A.SLIDE, A.STUMBLE] and o.info.get("done", true): return (maxi(o.act_len - o.t, 0) + 0.4 * o.slow) * FbPitch.TICK
	return o.fooled * FbPitch.TICK if o.fooled > 0 else 0.0
static func _there_in(o: FbPlayer, to: Vector2, s: float, late: float) -> float:
	var l := (to - o.pos - o.vel * minf(s, 0.35)).length() - 0.75
	return 1.0 / (1.0 + exp((l / (o.vmax * 0.80) + 0.22 + late - s) / 0.11)) if l > 0.0 else 1.0
## Moves that suit the man who comes: how often each keeps the ball was measured in duels (tests/fb_skill.gd) and in matches.
const KEEP := {FbIntent.Skill.STEP_OVER: 0.36, FbIntent.Skill.BODY_FEINT: 0.40, FbIntent.Skill.CROQUETA: 0.60, FbIntent.Skill.ELASTICO: 0.46, FbIntent.Skill.ROULETTE: 0.48, FbIntent.Skill.CUT: 0.56, FbIntent.Skill.DRAG_BACK: 0.66}
static func _tricks(ai: FbAI, m: FbSim, p: FbPlayer, opts: Array, own: float, danger: float, gold := 0.0) -> void:          # gold: how much he leans towards a move that is a skill of his just now
	if (m.tick < ai.minds[p.id].trick_to and gold <= 0.0 or m.tick - p.skilled < FbSkill.REST + (30 if gold <= 0.0 else 0) and not p.lit.has("chain")) and not FbUlt.on(p, "phantom") or p.stamina < 0.15 or m.direct >= 0 or p.busy() and p.act != A.TRAP: return
	var u := FbSkill.way(p); var o := FbSkill.marker(m, p, u, 2.4); if o == null: return
	for k: int in KEEP:
		if k in [FbIntent.Skill.ROULETTE, FbIntent.Skill.ELASTICO] and p.r.technique < 0.45: continue          # not everybody can
		var M: Dictionary = FbSkill.MOVES[k]; var fool := FbSkill.odds(p, o, k)
		for s: int in [-1, 1]:
			var d := u.rotated(s * float(M.exit)); var to := p.pos + d * 2.6; if absf(to.x) > FbPitch.HALF_L - 0.5 or absf(to.y) > FbPitch.HALF_W - 0.5: continue
			var free := clampf((FbAI.room(m, p.team, to) - 0.6) / 1.4, 0.0, 1.0); var keep := clampf((float(KEEP[k]) + 0.5 * (fool - 0.35)) * lerpf(0.75, 1.0, free), 0.05, 0.92); keep = maxf(keep - 0.05 * minf(p.shown.get(o.id * 100 + k, 0), 4.0), 0.05); var past := fool * 0.80 * free if k != FbIntent.Skill.DRAG_BACK else 0.0
			opts.append([past * FbAI.worth(p.team, to) + maxf(keep - past, 0.0) * (FbAI.worth(p.team, m.ball.flat()) - own * 0.1) - (1.0 - keep) * danger + 0.05 * float(p.data.fb.ai.dribble) + 0.09 * gold, {"k": "skill", "move": k, "dir": d, "at": m.tick, "to_tick": m.tick + 12}])
## Takes on the man who stands between him and the goal: up to him under control, past him with a move, and then there is nobody left. Who can do that sees it before the man is there; a beginner shoots at his legs.
const TAKE := {FbIntent.Skill.CROQUETA: 1.2, FbIntent.Skill.ROULETTE: 1.2, FbIntent.Skill.BODY_FEINT: 1.5, FbIntent.Skill.STEP_OVER: 1.6}          # how near the man has to be at the feint (measured one against one)
static func _take_on(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, opts: Array, danger: float) -> void:
	if m.tick >= q.bold_to: q.bold = ai.rng.randf() < pow(float(q.L.trick), 0.7); q.bold_to = m.tick + 150
	if not q.bold or m.tick < q.trick_to or m.tick - p.skilled < FbSkill.REST or p.stamina < 0.15 or m.direct >= 0 or p.busy() and p.act != A.TRAP: return
	var goal := FbPitch.goal(p.team); var u := (goal - p.pos).normalized(); var o: FbPlayer = null; var best := 7.0
	for e in m.players:
		if e.team == p.team or e.out > 0 or e.act in [A.FALL, A.GETUP]: continue
		var d := e.pos - p.pos; var l := d.length(); if l > 1.0 and l < best and absf(u.angle_to(d)) < 0.55: best = l; o = e
	if o == null: return
	var past := FbPitch.clamp_in(o.pos + u * 1.4, 0.6); var s := (best + 1.4) / (p.vmax * 0.65); var help := 0.0          # who else could be there by then: behind him, or on his heels while he walks up
	for e in m.players: if e.team != p.team and e.id != o.id and e.out <= 0 and not e.act in [A.FALL, A.GETUP]: help = maxf(help, maxf(_there(e, past, s), _there(e, past.lerp(goal, 0.5), s + 0.5)))
	var left := past.distance_to(goal); var after := maxf(FbAI.worth(p.team, past), 0.72 * clampf(1.25 - left / 10.0, 0.0, 1.0)) * (1.0 - 0.8 * help)
	for k: int in TAKE:
		if k == FbIntent.Skill.ROULETTE and p.r.technique < 0.45: continue
		var fool := FbSkill.odds(p, o, k, TAKE[k] - 0.1, p.vmax * 0.6)
		opts.append([fool * 0.85 * after + (1.0 - fool) * (0.40 * FbAI.worth(p.team, m.ball.flat()) - 0.60 * danger) + 0.03 * float(p.data.fb.ai.dribble), {"k": "duel", "on": o.id, "move": k, "near": float(TAKE[k]) + rng_n(ai) * float(q.L.err) * 0.35, "to_tick": m.tick + int(q.L.think) + 1}])
static func rng_n(ai: FbAI) -> float: return ai.rng.randfn()

# ---- the man the ball comes to ----
static func meet(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	if q.plan.k in ["shoot", "pass"] and m.tick < q.plan.get("to_tick", 0) and q.plan.get("first", false): act(ai, m, q, p, it); _reach(m, p, it, q.plan.get("high", FbControl.CHEST)); return
	if not p.kick.is_empty() or p.act != A.NONE and p.info.has("aim"): it.move = p.info.get("aim", p.kick.get("aim", Vector2.ZERO)); return
	if _in_the_air(ai, m, q, p, it): return
	var f := _reach(m, p, it)
	if f.is_empty(): return
	# time to think about playing it first time
	if f.k < 30 and f.k > 9 and m.tick >= q.first_to and m.only < 0 and (not m.passing.is_empty() or ai._first(m, 1 - p.team) > f.k + 8):
		q.first_to = m.tick + 40
		var gold := ai.leans(p, ["onetouch"])
		if ai.rng.randf() > maxf(q.L.one, 0.9 * gold): return
		var at := Vector2(f.at.x, f.at.z); var c := FbAI.chance(m, p, at, 0.55, q.err * 0.3)
		if at.distance_to(FbPitch.goal(p.team)) < 10.0 and c.p > 0.25 - 0.10 * gold and not m.opens() and not ai.only_passes and at.distance_to(FbPitch.goal(p.team)) <= ai.within: q.plan = {"k": "shoot", "aim": c.aim + Vector2(0, rng_n(ai) * float(q.L.aim) * strays(at.distance_to(FbPitch.goal(p.team)))), "from": at, "go": m.tick + clampi(f.k - 13, 3, 15), "to_tick": m.tick + 44, "p": c.p, "first": true}; return
		if FbAI.room(m, p.team, at) < 1.6 and not m.passing.is_empty():
			for o in m.players:
				if o.team != p.team or o.id == p.id or o.out > 0: continue
				var to: Vector2 = FbKick.lead(m, p, o, K.GROUND, 0.2).p
				if to.distance_to(at) > 2.5 and FbKick.lane(m, p.team, at, to) > 0.9 and FbAI.room(m, p.team, to) > 1.5 and FbAI.value(p.team, to) > FbAI.value(p.team, at) - 0.03: q.plan = {"k": "pass", "to": o.id, "kind": K.GROUND, "dir": (to - at).normalized(), "go": m.tick + 4, "to_tick": m.tick + 40, "first": true}; q.gave = m.tick; return

## A lob that comes down in front of the goal: he does not wait until it is down, he meets it in the air, with his head or with his foot (CR-204).
const CROSS := 0.25                          # how much more a ball across to him is worth than one that has to be taken down first
const AIR := 7.5                             # m from the goal
static func _in_the_air(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> bool:
	if m.passing.is_empty() or m.ball.pos.y < 0.9 or m.only >= 0 or ai.only_passes or m.tick < q.air_to or m.opens(): return false
	var high := p.height * 0.93 + 0.30 if p.height >= FbKick.TALL else 1.12; var f := FbControl.find(m, p, Vector2.ZERO, 6, 90, high, true, 0.8)          # a small one lets it drop to where his foot is
	if f.is_empty() or f.at.y < 0.55: return false
	var goal := FbPitch.goal(p.team); var at := Vector2(f.at.x, f.at.z); if at.distance_to(goal) > AIR: return false
	_reach(m, p, it, high); var up := 7 + int(sqrt(2.0 * maxf(f.at.y - p.height * 0.93, 0.0) / FbKick.G) * 60.0) if f.at.y > 1.22 else 11          # ticks for the jump, or for the swing of a leg
	if f.k > up + (9 if p.height >= FbKick.TALL else 15): return true          # on his way there
	q.air_to = m.tick + 40
	if ai.rng.randf() > maxf(q.L.one, 0.70 if m.passing.get("cross", false) else 0.35): return false          # he would rather have it at his feet
	var c := FbAI.chance(m, p, at, 0.4, q.err * 0.3); if c.p < 0.10: return false
	q.plan = {"k": "shoot", "aim": c.aim + Vector2(0, rng_n(ai) * float(q.L.aim) * strays(at.distance_to(goal))), "from": at, "go": m.tick + clampi(f.k - up, 2, 16), "to_tick": m.tick + 44, "p": 0.0, "first": true, "high": high}; return true

static func _reach(m: FbSim, p: FbPlayer, it: FbIntent, high := FbControl.CHEST) -> Dictionary:
	var f := FbControl.find(m, p, Vector2.ZERO, 6, 90, high, true, 0.8)
	if f.is_empty(): var b := m.ball_at(m.tick + 20); it.move = (Vector2(b.x, b.z) - p.pos).normalized(); it.sprint = true; return f
	var d: Vector2 = f.p - p.pos; var need := d.length() / clampf(f.k * FbPitch.TICK, 0.05, 0.30 if f.at.y > 0.5 else 9.0); it.move = d.normalized() * clampf(need / (p.vmax * 0.70), 0.0, 1.0) if d.length() > 0.12 else Vector2.ZERO; it.sprint = need > p.vmax * 0.68
	return f

# ---- the two without the ball ----
static func support(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, it: FbIntent) -> void:
	q.plan = {"k": "none"}; var role: String = ai.roles[p.team].get(p.id, "back")
	if m.tick >= q.goal_to or p.pos.distance_to(q.goal) < 0.5 and m.tick >= q.goal_to - 25: _spot(ai, m, q, p, role)
	ai._go(p, it, q.goal, 0.35, q.fast)
	var c := m.players[m.owner] if m.owner >= 0 else null
	if c != null and c.team == p.team and m.tick % 50 == p.id * 7 and FbAI.room(m, p.team, p.pos) > 2.2 and FbKick.lane(m, p.team, m.ball.flat(), p.pos) > 0.8: it.pass_ball = true          # he is free and says so

## A place where he can be found: open to the ball, away from opponents and from his team-mate, one ahead of the ball and one behind it.
static func _spot(ai: FbAI, m: FbSim, q: FbAI.Mind, p: FbPlayer, role: String) -> void:
	var t := p.team; var s := FbPitch.ahead(t); var b := m.ball.flat(); var other: FbPlayer = null; var best := -INF; var pick := p.pos
	for o in m.players: if o.team == t and o.id != p.id and o.id != m.owner: other = o
	var just := m.tick - q.gave < 70                            # he has just given it: he goes on towards the goal (give and go)
	var foe: FbPlayer = null if role == "run" and not just else FbAI.deepest(m, t); var own := FbPitch.own(t); var brk := float(p.data.fb.ai.get("break", 0.0)) if role == "run" else 0.0
	for i in 16:
		var to := Vector2.ZERO
		if role == "run" or just: to = Vector2(b.x + s * ai.rng.randf_range(1.0, 7.5), ai.rng.randf_range(-6.2, 6.2)); to.x = clampf(to.x * s, -6.0, FbPitch.HALF_L - 2.2) * s
		else: to = Vector2(b.x - s * ai.rng.randf_range(-0.5, 5.0), clampf(b.y + ai.rng.randf_range(-6.5, 6.5), -6.0, 6.0)); to.x = clampf(to.x * s, -FbPitch.HALF_L + 2.5, FbPitch.HALF_L - 4.5) * s
		if i == 0: to = q.goal
		elif i < 4 and role == "run": to = Vector2(minf(b.x * s + ai.rng.randf_range(4.0, 7.0), 10.2) * s, -signf(b.y + 0.01) * ai.rng.randf_range(0.6, 3.4))          # the man in front of the goal, away from the side the ball is on
		var l := to.distance_to(b); var v1 := 0.30 * clampf(FbAI.room(m, t, to), 0.0, 3.0); var v2 := 0.16 * absf(l - 6.5); var v3 := 0.05 * to.distance_to(p.pos); var v4 := 4.4 * FbAI.value(t, to) * (1.0 if role == "run" else 0.15)
		if i > 0 and 0.901 + v1 - v2 - v3 + v4 - (1.0 if l < 3.2 else 0.0) + 1.2 * brk < best: continue          # not even with an open lane, and nothing below adds to it
		var v := 0.9 * FbKick.lane(m, t, b, to) + v1 - v2 - v3 + v4
		if other != null: v -= 0.8 * clampf((5.0 - to.distance_to(other.pos)) / 5.0, 0.0, 1.0) + 0.5 * float(absf(to.y - other.pos.y) < 1.6)
		if l < 3.2: v -= 1.0
		if foe != null and role != "run": v -= float(q.L.guard) * (1.1 * clampf((to.distance_to(own) - foe.pos.distance_to(own) + 0.6) / 2.0, 0.0, 1.0) + 0.10 * maxf(to.distance_to(foe.pos) - 3.0, 0.0))          # the last man keeps the other side's front man in view
		if i == 0: v += 0.12
		if brk > 0.0: v += 0.15 * brk * clampf((to.x - b.x) * s, 0.0, 8.0)
		if v > best: best = v; pick = to
	q.goal = FbPitch.clamp_in(pick, 0.8); var far := pick.distance_to(p.pos); q.fast = (role == "run" or just) and far > 2.5 and ai.rng.randf() < maxf(q.L.run, brk) or far > 6.0
	q.goal_to = m.tick + ai.rng.randi_range(35, 70)
