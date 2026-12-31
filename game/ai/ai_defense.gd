class_name AIDefense
## Man to man with help, rotation, switches, contests and rebounding (docs/08 §5).
const B = MatchSim.B
const Act = PlayerSim.Act

static func run(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	if m.owner < 0:                                     # a pass is in the air
		_pass_in_air(ai, m, q, p, it); return
	var h := m.players[m.owner]
	_read_screen(ai, m, q, p, h)
	_assign(ai, m, q, p, h)
	if q.man == h.id: _on_ball(ai, m, q, p, h, it)
	else: _off_ball(ai, m, q, p, h, it)
	if p.energy >= Ult.FULL and Ult.side(p) != "off" and not p.busy() and _ult(m, q, p, h): it.ult = not p.prev_ult

## Is this the moment for a signature move of the defence?
static func _ult(m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim) -> bool:
	if not m.cleared or not Ult.ready(m, p) or m.shot_clock < 3.0: return false
	match Ult.kind(p):
		"shadow": return q.man == h.id and p.pos.distance_to(h.pos) < 2.6
		"net": return m.n > 1 and h.pos.length() > 3.5 or q.man == h.id and h.pos.length() < 5.0
		"gate": return h.pos.length() < 6.0 and p.pos.length() < h.pos.length()
		"glide": return q.man == h.id and h.pos.length() < 7.5
	return false

static func _man_of(ai: AIDirector, m: MatchSim, id: int) -> PlayerSim:
	for q in ai.minds: if q.man == id and m.players[q.id].team != m.players[id].team: return m.players[q.id]
	return null

# ---------------------------------------------------------------- pick and roll
## The screener's defender sees the screen coming (after his reaction time), picks a coverage by what the attackers can do and calls it out.
## His partner hears it 100-350 ms later. Beginners call nothing and get in each other's way.
static func _read_screen(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim) -> void:
	var c: Dictionary = ai.cover[p.team]
	if not c.is_empty():
		if m.tick > c.end or c.h != h.id: ai.cover[p.team] = {}
		elif c.k == "SWITCH" and p.id == c.big and m.tick >= c.at and ai.seen_vel(h.id, q.react).length() > 1.5 and h.pos.distance_to(m.players[c.s].pos) < 1.7:      # he is using it
			ai.minds[c.big].man = c.h; ai.minds[c.g].man = c.s; _settle(m, c); m.emit("SWITCH", p.id, {"with": c.g})
		return
	if q.level < 1 or q.man == h.id or not m.cleared: return
	var g := _man_of(ai, m, h.id)
	if g == null or g == p or g.id == m.human_id: return
	var s := ai.seen_pos(q.man, q.react); var to_g := ai.seen_pos(g.id, q.react) - s; var v := ai.seen_vel(q.man, q.react)
	if to_g.length() > 1.8 or s.length() < 3.8 or v.length() > 1.5 and v.normalized().dot(to_g.normalized()) < 0.7 or s.distance_to(ai.seen_pos(h.id, q.react)) > 3.0: return
	var at := m.tick + ai.rng.randi_range(6, 21)
	ai.cover[p.team] = {"k": cover_for(ai, q.level, g.data, p.data, h), "h": h.id, "s": q.man, "g": g.id, "big": p.id, "t0": m.tick, "at": at, "end": m.tick + 110}

static func _settle(m: MatchSim, c: Dictionary) -> void: c.k = "DONE"; c.end = m.tick + 60          # this screen is dealt with; do not call it again

static func cover_for(ai: AIDirector, level: int, guard: Dictionary, big: Dictionary, h: PlayerSim) -> String:
	var slow_big: bool = big.speed < 62
	if level == 1: return "DROP"
	if level == 2: return "DROP" if slow_big else "OVER"
	var three: float = h.data.three
	var seen: Array = ai.shots.get(h.id, [0.0, 0.0, 0.0]); var n: float = seen[0] + seen[1] + seen[2]
	if level >= 4 and n >= 1.9: three += 20.0 * (seen[0] / n - 0.45)                    # the best also go by what he has been doing
	if three < 65: return "UNDER"                                                        # no shooter: meet him on the other side
	if absf(guard.height - big.height) < 0.13 and absi(guard.speed - big.speed) <= 14: return "SWITCH"      # the same kind of player: nothing is lost
	return "DROP" if slow_big else "OVER"

## Where the ball handler's defender goes while the screener's body is in his way.
static func _around(c: Dictionary, p: PlayerSim, s: Vector2, spot: Vector2) -> Vector2:
	var way := spot - p.pos; var l := way.length()
	if l < 0.2 or p.pos.distance_to(s) > 1.6: return spot
	var k := clampf((s - p.pos).dot(way) / (l * l), 0.0, 1.0)
	if k <= 0.02 or (p.pos + way * k).distance_to(s) > 0.72: return spot
	return s + s.normalized() * (-0.85 if c.k == "UNDER" else 0.80)

## Where the screener's defender stands until his partner is back in front of the ball.
static func _big_spot(c: Dictionary, s: Vector2, hp: Vector2) -> Vector2:
	match c.k:
		"DROP": return (hp.normalized() * clampf(hp.length() - 1.6, 1.0, 3.3)).lerp(s, 0.18 * clampf((hp.length() - 3.0) / 2.0, 0.0, 1.0))
		"UNDER": return s - s.normalized() * 1.65
	return s - s.normalized() * 0.75 + (hp - s).limit_length(0.45)

## Switch when a screen or a beaten defender makes the swap cheaper for both.
static func _assign(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim) -> void:
	if (m.tick + p.id * 3) % 9 != 0: return
	var mine := m.players[q.man]
	for q2 in ai.minds:
		var p2 := m.players[q2.id]
		if p2.team != p.team or p2 == p or p2.id == m.human_id: continue
		var his := m.players[q2.man]
		if his == mine: q2.man = m.matchup(p2).id; continue
		if not ai.cover[p.team].is_empty() and p.id in [ai.cover[p.team].g, ai.cover[p.team].big] and p2.id in [ai.cover[p.team].g, ai.cover[p.team].big]: continue      # these two have agreed what to do
		var now := _cost(p, mine, h) + _cost(p2, his, h)
		var swap := _cost(p, his, h) + _cost(p2, mine, h)
		if swap < now - 1.7: q.man = his.id; q2.man = mine.id; m.emit("SWITCH", p.id, {"with": p2.id}); return

static func _cost(p: PlayerSim, a: PlayerSim, h: PlayerSim) -> float:
	var spot := a.pos * (1.0 - 1.1 / maxf(a.pos.length(), 1.2))
	var c := p.pos.distance_to(spot) * (1.35 if a == h else 1.0)
	return c + absf(p.data.height - a.data.height) * 1.6 + (0.5 if p.slow > 0 or p.act == Act.STUMBLE else 0.0)

## A close-out is a sprint over the first six tenths of the way, then short steps with a hand up (docs/08 section 5): who runs all the way is passed.
static func _closing(q: AIDirector.Mind, left: float) -> bool: return left > 0.4 * float(q.plan.get("co", 0.0))

static func _on_ball(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim, it: Intent) -> void:
	var lag := int(q.react * 0.4 * (1.0 - 0.4 * float(p.data.ai.get("close", 0.0))))          # who is known for staying near keeps his eyes on him
	var hp := ai.seen_pos(h.id, lag); var hv := ai.seen_vel(h.id, lag)
	# a lapse of concentration: once per possession the first hard drive may catch the defender flat-footed
	if h.vel.dot(-h.pos.normalized()) > 2.4 and q.plan.get("lapse_poss", -1) != m.possession:
		q.plan["lapse_poss"] = m.possession; q.plan["lapse_to"] = m.tick + (int(q.react * 1.1) if ai.rng.randf() < q.L.lapse else 0)
	if m.tick < q.plan.get("lapse_to", 0): it.move = Vector2.ZERO; it.guard = true; return
	var guess := hp + hv * (lag / 60.0 + 0.16) + q.err * 0.35
	var d := guess.length()
	var act := ai.knows(m, q, h.id)
	var u := guess / maxf(d, 0.1)
	var gap := clampf(0.95 + (d - 6.0) * 0.18, 0.80, 2.4) if d > 5.0 else clampf(0.85 - (5.0 - d) * 0.04, 0.68, 0.9)
	gap += 0.35 * clampf((h.data.speed - p.data.speed) / 40.0, -0.3, 1.0) - 0.25 * clampf((h.data.three - 65) / 30.0, -0.5, 1.0) * (1.0 if d > 5.5 else 0.0)
	gap += ai.shade(m, h.id, p.team, q.level) - 0.15 * Hype.lean(m) - 0.25 * float(Hype.last(m, h)) - 0.50 * float(p.data.ai.get("close", 0.0))          # close: a team known for staying near (CR-207)
	if not m.cleared: gap = 1.0
	if h.act in [Act.SHOT] and act == Act.SHOT: gap = 0.72
	var spot := guess - u * maxf(gap, 0.7 - 0.1 * float(p.data.ai.get("close", 0.0)))
	if m.dribble_used and m.bstate == B.HELD: spot = guess - u * 0.75
	var far := p.pos.distance_to(spot)
	var beaten := p.pos.length() > d - 0.15 and d < 6.0
	if beaten: spot = guess * 0.62
	var c: Dictionary = ai.cover[p.team]
	if not c.is_empty() and c.g == p.id and m.tick >= c.at and c.k != "DONE": spot = _around(c, p, ai.seen_pos(c.s, lag), spot)
	var short: bool = not beaten and m.tick - int(q.plan.get("co_at", -999)) < 90 and far < 2.4 and not _closing(q, far)          # the last steps of a close-out
	ai.steer(p, it, spot, (far > 1.1 or beaten) and not short, 0.10)
	it.guard = short or not (far > 1.6 or beaten)
	var near := p.pos.distance_to(h.pos)
	if _bites(ai, m, q, p, h, near): it.guard = true; it.shoot = true; return
	# contest or jump
	if act in [Act.SHOT, Act.LAYUP, Act.DUNK]:
		it.guard = true
		if p.act == Act.NONE and not p.intent.shoot and near < (2.5 if act == Act.SHOT and h.pos.length() > 4.0 else 1.75) and not q.plan.get("jumped", -1) == m.possession:
			var ready: bool = h.act == Act.SHOT and h.t > 4 or h.act in [Act.LAYUP, Act.DUNK] and h.t > h.info.takeoff - 9
			if ready and ai.rng.randf() < clampf(-0.06 + p.data.block * 0.0060 + 0.30 * float(p.data.ai.get("wall", 0.0)), 0.08, 0.75 if p.data.ai.has("wall") else 0.55) * (0.5 if near > 1.3 else 1.0) + (0.55 * float(q.L.help) if act == Act.SHOT and near > 1.1 else 0.0): it.shoot = true          # too far to touch it: he flies at him with a hand up
			if ready: q.plan["jumped"] = m.possession
	elif m.tick % 6 == p.id and near < 1.25 and p.act == Act.NONE:
		var chance: float = 0.018 + 0.028 * (p.data.steal - 50) / 40.0 + 0.014 * p.data.ai.gamble
		if m.bstate == B.DRIBBLE and m.db.air: chance *= 2.4
		if m.foul_limit > 0 and m.fouls[p.team] >= m.foul_limit - 1: chance *= 0.4
		if ai.rng.randf() < chance: it.pass_ball = true

## The ball goes up to the forehead and he leaves the floor by reflex, before he can tell a fake from a shot: that is what a fake lives on (CR-069). He decides once for each fake.
## The better the shooter from here the easier he is taken in, and the same trick works less often each time within one possession. Until CR-069 he had to notice the fake first, which took all but the best longer than the fake lasts.
const FAKE_NEAR := 2.2
static func threat(p: PlayerSim) -> float: return 1.0 if p.pos.length() < 3.0 else clampf(((p.data.three if Court.is_three(p.pos) else p.data.mid) - 25.0) / 50.0, 0.30, 1.0)
static func _bites(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim, near: float) -> bool:
	if h.act == Act.PUMP and q.plan.get("fk", -1) != m.tick - h.t:
		q.plan["fk"] = m.tick - h.t; var n: int = q.plan.get("fk_n", 0) if q.plan.get("fk_poss", -1) == m.possession else 0; q.plan["fk_poss"] = m.possession; q.plan["fk_n"] = n + 1
		q.plan["fk_at"] = m.tick - h.t + clampi(int(q.react * 0.5), 12, 24) if near < FAKE_NEAR and ai.rng.randf() < q.L.bite * threat(h) * pow(0.6, n) else -1
	if q.plan.get("fk_at", -1) < 0 or m.tick < q.plan.fk_at: return false
	q.plan["fk_at"] = -1; return p.act == Act.NONE and near < FAKE_NEAR and m.owner == h.id and h.act in [Act.NONE, Act.PUMP]

static func _off_ball(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, h: PlayerSim, it: Intent) -> void:
	var a := m.players[q.man]
	var lag := q.react / 2
	var ap := ai.seen_pos(a.id, lag) + ai.seen_vel(a.id, lag) * (lag / 60.0 + 0.1) + q.err * 0.4
	var hp := ai.seen_pos(h.id, lag); var hv := ai.seen_vel(h.id, lag)
	var ad := ap.length()
	var to_ball := hp - ap
	var sag := clampf((to_ball.length() - 1.75) / 4.0, 0.0, 1.0) * smoothstep(2.5, 5.5, ad) * lerpf(1.15, 0.75, clampf((a.data.three - 45) / 40.0, 0.0, 1.0))          # towards the ball and the basket, but nobody is left alone under it
	sag *= 1.0 - 0.25 * Hype.lean(m)
	var line := AIOffense.guard_line(m, q) and ad > 5.4; if line: sag = 0.0          # three ahead and one shot to come: nobody leaves the arc (CR-084)
	var spot := ap - ap.normalized() * minf(1.05, ad * 0.45) * (1.0 + sag) + to_ball.normalized() * sag * 1.3
	spot = ap + (spot - ap).limit_length(2.6)          # near enough to be on him while a pass flies
	# help: the ball handler has beaten his man and nobody closer can stop him
	var guard := _man_of(ai, m, h.id)
	var hd := hp.length()
	# where the ball will be when he gets there: who runs to where it was is passed. A driver ends at the hoop whatever way he starts, so only his way in is run ahead (CR-024)
	var inward := maxf(hv.dot(-hp / maxf(hd, 0.1)), 0.0); var soon := hp + hv * (lag / 60.0) * Vector2(0.5, 1.0); soon *= clampf(1.0 - inward * 0.40 * float(q.L.help) / maxf(hd, 0.1), 0.3, 1.0)
	var beaten: bool = guard != null and guard.pos.length() > hd - 0.1 and guard.pos.distance_to(h.pos) > 0.5 or guard != null and guard.act == Act.STUMBLE
	if hv.dot(-hp.normalized()) > 1.6: q.plan["drive_t"] = m.tick
	var stopped: bool = m.tick - q.plan.get("drive_t", -999) > 24 + q.react          # the drive is over: back to your own man
	var driving := hd < 6.4 and not stopped
	var helping := false
	if beaten and driving and hd < 6.4 and m.cleared and not line:
		var stop := soon * clampf(1.0 - 1.3 / maxf(soon.length(), 0.1), 0.35, 0.7)
		var closer := false
		for t in m.mates(p):
			if t != guard and t.pos.distance_to(stop) < p.pos.distance_to(stop) - 0.2: closer = true
		if not closer and q.plan.get("help_poss", -1) != m.possession:
			q.plan["help_poss"] = m.possession; q.plan["help"] = ai.rng.randf() < q.L.help * [1.0, 0.6, 1.25][ai.tactic[p.team][1]]
		if not closer and q.plan.get("help", false): spot = stop; helping = true
	var c: Dictionary = ai.cover[p.team]
	if not helping and not c.is_empty() and c.big == p.id and not c.k in ["SWITCH", "DONE"]:
		if guard != null and m.tick > c.t0 + 30 and guard.pos.length() < hd - 0.4 and guard.pos.distance_to(hp) < 1.6 and h.pos.distance_to(a.pos) > 1.6: _settle(m, c)
		else: spot = _big_spot(c, ap, soon if c.k == "DROP" else hp)
	var far := p.pos.distance_to(spot)
	ai.steer(p, it, spot, far > 1.2 or helping, 0.15)
	if not helping: ai.avoid(m, p, it)
	it.guard = far < 1.4 and not helping
	if helping and p.pos.distance_to(h.pos) < 1.7:
		it.guard = true
		if ai.knows(m, q, h.id) in [Act.LAYUP, Act.DUNK] and p.act == Act.NONE and q.plan.get("jumped", -1) != m.possession and h.t > h.info.get("takeoff", 0) - 8:
			q.plan["jumped"] = m.possession
			if ai.rng.randf() < -0.05 + p.data.block * 0.0065: it.shoot = true

const WINDUP := 7                       # ticks from the start of the passing motion to the throw; he may read it from the first of them
static func _pass_in_air(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	var to := m.players[m.passing.to] if m.passing.has("to") else null
	if to == null: return
	var aim: Vector2 = m.passing.aim
	var age: int = m.tick - m.passing.tick
	if age + WINDUP < q.react:                         # he has yet to see where it goes: he plays on as if the passer still had it
		var h := m.players[m.passing.by]
		if q.man == h.id: _on_ball(ai, m, q, p, h, it)
		else: _off_ball(ai, m, q, p, h, it)
		it.pass_ball = false; it.shoot = false; return
	if age >= q.react * 0.8: it.alert = true
	if q.man == to.id:                                 # close out
		var spot := aim - aim.normalized() * 1.0; var left := p.pos.distance_to(spot)
		if q.plan.get("co_at", -1) != m.passing.tick: q.plan["co_at"] = m.passing.tick; q.plan["co"] = left
		ai.steer(p, it, spot, _closing(q, left), 0.12); it.guard = not it.sprint
	else:
		var a := m.players[q.man]
		ai.steer(p, it, a.pos - a.pos.normalized() * 1.3, p.pos.distance_to(a.pos) > 2.5, 0.2)

## The defender of the man farthest out leaves the board to the others, or that man stands alone after an offensive rebound. Beginners forget it.
static func _stays_out(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim) -> bool:
	if p.team == m.offense or m.n < 3 or not m.bstate in [B.SHOT, B.REBOUND]: return false
	if q.plan_shot != m.shot.get("tick", 0): q.plan_shot = m.shot.get("tick", 0); q.stays = ai.rng.randf() < q.L.stay
	var far := m.players[q.man].pos.length()
	if not q.stays or far < 5.5: return false
	for t in m.mates(p): if t != p and m.players[ai.minds[t.id].man].pos.length() > far: return false
	return true

## Shot in the air, rebound or loose ball: box out first, then one or two players go (docs/08 §5).
static func scramble(ai: AIDirector, m: MatchSim, q: AIDirector.Mind, p: PlayerSim, it: Intent) -> void:
	if p.act == Act.REBOUND and p.team == m.offense and q.tip: it.shoot = true; return          # up there for a tip-in
	q.plan = {"k": "idle"}
	var land: Vector2 = ai.land + Vector2(q.err.x, q.err.y) * (q.L.land_err / maxf(q.L.pos_err, 0.1)) * (0.6 if m.bstate == B.SHOT else 0.35)
	var ball2 := Court.flat(m.ball.pos)
	if m.bstate in [B.LOOSE, B.BLOCKED] and m.ball.pos.y < 1.6: land = ball2 + Court.flat(m.ball.vel) * 0.22
	var mine := p.pos.distance_to(land) / p.vmax
	var rank := 0
	var stays := _stays_out(ai, m, q, p)
	for t in m.mates(p): if t.pos.distance_to(land) / t.vmax < mine - 0.02 and not _stays_out(ai, m, ai.minds[t.id], t): rank += 1
	var limit := 1 if m.bstate != B.LOOSE and p.team != m.offense else 0          # the offence sends one, the others get back
	if p.data.ai.hustle > 0.5: limit += 1
	if m.n == 1: limit = 1
	elif p.team != m.offense: limit = mini(limit, maxi(1, m.n - 2))          # one defender always stays out: three in the air leave everybody else free after an offensive rebound
	var go := rank <= limit and not stays
	if go:
		var spot := land
		var foe: PlayerSim = null
		for o in m.opp_team(p.team): if o.pos.distance_to(land) < 2.4 and (foe == null or o.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)): foe = o
		if foe != null and m.bstate == B.SHOT: spot = land + (foe.pos - land).limit_length(0.55)     # seal the man
		ai.steer(p, it, spot, p.pos.distance_to(spot) > 0.9, 0.10)
		it.guard = m.bstate == B.SHOT
		# jump when the ball can be met near the top
		if m.bstate == B.REBOUND and m.ball.vel.y < 1.0 and p.act == Act.NONE and not p.air and ball2.distance_to(p.pos) < 0.95:
			var th := sqrt(2.0 * p.hop_h() / Court.G) * 0.8 + PlayerSim.LOAD * Court.TICK
			var yb := m.ball.pos.y + m.ball.vel.y * th - 0.5 * Court.G * th * th
			if yb < p.grab + p.hop_h() * 0.95 and yb > p.grab - 0.25: it.shoot = not p.prev_shoot; q.tip = ai.rng.randf() < 0.30 + 0.55 * float(q.L.craft)
	elif p.team == m.offense: ai.steer(p, it, Vector2(p.pos.x * 0.6, 6.4), false, 0.5)          # get back
	else:
		var a := m.players[q.man]
		ai.steer(p, it, a.pos - a.pos.normalized() * 0.8, false, 0.3); it.guard = true
