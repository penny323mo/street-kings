extends SceneTree
## An independent referee: watches whole AI matches and scripted cases, and works out every ruling itself. godot --headless --path game -s ../tests/rules.gd ; exit 1 on failure.
const B = MatchSim.B
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, " ", info)
func far(p: Vector2) -> bool: return absf(p.x) > 6.60 if p.y < 1.417 else sqrt(p.x * p.x + p.y * p.y) > 6.75      # FIBA lines, metres from the hoop
func _init() -> void: _watch(); _shot_clock(); _golden(); _slam(); print("rules: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)

func _watch() -> void:
	var bad := {}; var threes := 0; var twos := 0; var early := 0; var near := 0; var spaced := 0; var crowd := 0; var loose := 0; var fast := 99; var stale := 0; var jump := 0.0; var top := ""; var n := 0
	for sd in 30:          # enough of both: with tip-ins and hooks a match has fewer jump shots from two (CR-028)
		var m := MatchSim.new(); var ai := AIDirector.new(); var ids := [[0, 1, 2, 3, 4, 5], [5, 0, 3, 1, 4, 2], [2, 4, 1, 0, 5, 3]][sd % 3] as Array; var L := ids.map(func(i: int) -> Dictionary: return Roster.LIST[i])
		m.setup(L.slice(0, 3), L.slice(3, 6), 900 + sd); ai.setup(m, [[2, 3, 4][sd % 3], 3, 3, 3, 3, 3], 40 + sd); for q in ai.minds: q.chem = 3
		var its := []; for p in m.players: its.append(Intent.new())
		var must := false; var from := false; var began := {}; var was := []; for p in m.players: was.append(0)
		var ball := m.ball.pos; var live := false; var offense := m.offense; var since := 0; var loose_t := 0
		while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
			for p in m.players: if p.act != was[p.id]: was[p.id] = p.act; began[p.id] = m.tick
			ai.think(m, its); n += 1                 # what the decision could use, before the world moves on
			for q in ai.minds: for o in m.opp_team(m.players[q.id].team): if ai.knows(m, q, o.id) != 0 and ai.knows(m, q, o.id) == was[o.id] and began.has(o.id): fast = mini(fast, m.tick - began[o.id])
			m.step(its)
			for e in m.events:
				match e.type:
					"CHECK", "CLEARED": must = false
					"GAIN": if e.change: must = not far(m.players[e.who].pos)
					"SHOT":
						from = far(m.players[e.who].info.get("feet", m.players[e.who].pos)); early += int(must)
						if absf(m.players[e.who].info.get("feet", m.players[e.who].pos).length() - 6.75) < 0.02: from = e.pts == 3      # on the line to the millimetre
					"BASKET": if e.who >= 0 and e.has("kind") and e.kind == PlayerSim.Act.SHOT: threes += int(from); twos += int(not from); if (e.pts - int(e.get("and1", 0)) == 3) != from: bad["value of a basket"] = [sd, m.tick, e]
			m.events.clear()
			if must and m.owner >= 0 and far(m.players[m.owner].pos) and far(Vector2(m.ball.pos.x, m.ball.pos.z)): must = false
			if m.phase == MatchSim.Phase.LIVE:
				if live and m.ball.pos.distance_to(ball) > jump: jump = m.ball.pos.distance_to(ball); top = "state %d owner %d vel %.1f seed %d tick %d" % [m.bstate, m.owner, m.ball.vel.length(), sd, m.tick]
				if m.owner >= 0 and m.cleared:
					var mt := m.players.filter(func(p: PlayerSim) -> bool: return p.team == m.offense)
					for i in 3: for j in range(i + 1, 3): spaced += 1; near += int(mt[i].pos.distance_to(mt[j].pos) < 2.0)
				if m.bstate == B.LOOSE:
					loose_t += 1; loose += 1; var at := Court.flat(m.ball.pos)
					for t in 2: if m.players.filter(func(p: PlayerSim) -> bool: return p.team == t and p.vel.length() > 2.5 and p.vel.normalized().dot((at - p.pos).normalized()) > 0.9 and p.pos.distance_to(at) < 4.0).size() > 2: crowd += 1; break
				if m.offense != offense: offense = m.offense; since = m.tick
			live = m.phase == MatchSim.Phase.LIVE; ball = m.ball.pos
		ok(m.phase == MatchSim.Phase.OVER, "the match ends", str(sd)); ok(maxi(m.score[0], m.score[1]) >= 11 or m.over_reason != "TARGET", "target score", str(m.score))
	ok(bad.is_empty() and threes > 20 and twos > 20, "threes are threes and twos are twos", str(threes, " ", twos, " ", bad)); ok(early == 0, "no shot before the ball is cleared", str(early))
	ok(fast >= 12, "no AI knows an action within 200 ms", str(fast * 1000 / 60, " ms")); ok(jump < 0.45, "the ball never jumps", "%.2f m in a tick, %s" % [jump, top])
	ok(near < spaced * 0.08, "team-mates keep 2 m apart", "%.1f%%" % (100.0 * near / spaced)); ok(crowd < maxi(loose, 1) * 0.10, "no swarm on a loose ball", "%.1f%% of %d ticks" % [100.0 * crowd / maxi(loose, 1), loose])
	print("ticks %d  threes %d  twos %d  fastest reaction %d ms  spacing under 2 m %.1f%%  swarm %.1f%%  ball step %.2f m" % [n, threes, twos, fast * 1000 / 60, 100.0 * near / spaced, 100.0 * crowd / maxi(loose, 1), jump])

func _still() -> MatchSim:
	var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[5]], 5, {"first": 0}); var its := [Intent.new(), Intent.new()]
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.events.clear(); return m
func _shot_clock() -> void:                              # holding the ball for twelve seconds gives it away
	var m := _still(); var its := [Intent.new(), Intent.new()]; var t := 0; var hit := -1
	while t < 60 * 20 and hit < 0:
		m.step(its); t += 1
		for e in m.events: if e.type == "VIOLATION" and e.why == "SHOT_CLOCK": hit = t
		m.events.clear()
	ok(hit >= 719 and hit <= 722 and m.next_offense == 1, "shot clock", "%.2f s, next %d" % [hit / 60.0, m.next_offense])
func _slam() -> void:                                    # a dunk carries the ball to the ring in the hand: no skipping, one basket, two points
	var top := 0.0; var made := 0; var runs := 0
	for id in ["imani", "chiu", "bao", "rocco"]:
		for x: float in [-2.2, -1.0, 0.0, 1.2, 2.4]:
			var m := MatchSim.new(); m.setup([Roster.by_id(id)], [Roster.LIST[1]], 5, {"first": 0}); var its := [Intent.new(), Intent.new()]
			while m.phase != MatchSim.Phase.LIVE: m.step(its)
			m.events.clear(); m.players[1].pos = Vector2(-6, 9); m.players[0].pos = Vector2(x, 4.2); m.ball.pos = BallPlay.hold_point(m.players[0]); its[0].sprint = true; var was := m.ball.pos; var slam := false; runs += 1
			for i in 150:
				its[0].move = -m.players[0].pos.normalized(); its[0].shoot = m.players[0].pos.length() < 3.0; m.step(its)
				if m.players[0].act == PlayerSim.Act.DUNK: slam = true; top = maxf(top, m.ball.pos.distance_to(was))
				was = m.ball.pos
			made += int(slam and m.score[0] == 2)
	ok(made == runs, "open dunks all go in, once", "%d of %d" % [made, runs]); ok(top < 0.30, "the ball stays in the hand to the ring", "%.2f m in a tick" % top)
	print("dunks %d of %d, largest ball step %.2f m" % [made, runs, top])
func _golden() -> void:                                  # level at the horn: the next basket wins
	var m := _still(); m.score = [4, 4]; m.clock = 0.05; var its := [Intent.new(), Intent.new()]
	for i in 30: m.step(its)
	ok(m.overtime and m.phase != MatchSim.Phase.OVER, "level at the horn plays on"); while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.scored(2, 0, {}); m.step(its); for i in 200: m.step(its)
	ok(m.phase == MatchSim.Phase.OVER and m.winner == 0 and m.over_reason == "GOLDEN", "the next basket wins", str(m.over_reason))
