extends SceneTree
## One player steered by a stand-in for a person, everybody else by the AI: does he get the ball, do his mates play around him, can he score, what happens after a kick-off? SIMULATED people, not real ones.
##   godot --headless --path game -s ../tests/fb_human.gd -- who=straight level=0 matches=8 seed=1 [mates=2] [check=1]
## who: idle (never touches anything), straight (runs at the ball, then straight at the goal and shoots), ai (an AI of the same level)
func _init() -> void: _go.call_deferred()
var a := {"who": "straight", "level": 1, "mates": -1, "matches": 8, "seed": 1, "check": 0}
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _go() -> void:
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = k[1] if k[0] == "who" else int(k[1])
	if a.check: _check()
	else: _show(play(a.who, a.level, a.mates, a.matches, a.seed))
	print("fb_human: %d failed" % bad); quit(1 if bad else 0)

func _check() -> void:
	var n: int = a.matches; var r := play("ai", 1, -1, n, a.seed); _show(r); ok(r.touches >= 5.0 and r.spells >= 3.0, "the player's man is in the game", "%.1f touches and %.1f times on the ball a minute" % [r.touches, r.spells])
	r = play("straight", 0, 2, n, a.seed + 50); _show(r); ok(r.mine >= 0.5, "who only runs straight and shoots does score against level 0", "%.1f goals a match" % r.mine); var easy: float = r["for"] - r.against
	var h := play("straight", 4, 2, n, a.seed + 50); _show(h); ok(easy > h["for"] - h.against + 1.0, "level 4 is much harder than level 0", "goal difference %.1f against %.1f a match" % [h["for"] - h.against, easy])
	r = play("idle", 1, 1, n, a.seed + 90); _show(r); ok(r.quick == 0, "with a player who stands still nobody scores within 4 s of a kick-off at level 1", "%d of %d goals" % [r.quick, r.goals]); ok(r.first > 8.0, "and the first goal takes its time", "earliest %.1f s" % r.first)

func _show(r: Dictionary) -> void: print("%s level %d mates %d: %.1f min, for %.1f against %.1f (his own %.1f) won %d of %d | he: touches/min %.1f, spells/min %.1f, passes to him/min %.1f, calls answered %d of %d | within 4 s of a kick-off: goals %d (%d of them ours), shots %d of %d kick-offs, within 8 s goals %d; earliest %.1f s" % [r.who, r.level, r.mates, r.min, r["for"], r.against, r.mine, r.won, r.n, r.touches, r.spells, r.passes, r.answered, r.calls, r.quick, r.quick_us, r.qshots, r.kos, r.quick8, r.first])

func play(who: String, level: int, mates: int, n: int, seed_: int) -> Dictionary:
	var r := {"who": who, "level": level, "mates": mates if mates >= 0 else level, "n": n, "min": 0.0, "for": 0.0, "against": 0.0, "mine": 0.0, "won": 0, "touches": 0.0, "spells": 0.0, "passes": 0.0, "calls": 0, "answered": 0, "quick": 0, "quick_us": 0, "quick8": 0, "qshots": 0, "kos": 0, "goals": 0, "first": 999.0}
	for g in n:
		var rr := RandomNumberGenerator.new(); rr.seed = seed_ * 1000 + g; var ids := range(6)
		for i in range(5, 0, -1): var j := rr.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
		var all := FbRoster.all(); var home := []; var away := []; for i in 3: home.append(all[ids[i]]); away.append(all[ids[i + 3]])
		var m := FbSim.new(); var ai := FbAI.new(); var me := FbAI.new(); m.setup(home, away, seed_ * 7919 + g, {"human": 0}); ai.setup(m, [r.mates, r.mates, r.mates, level, level, level], seed_ * 31 + g); ai.human = 0; me.setup(m, [level, level, level, level, level, level], seed_ * 37 + g)
		var its := []; for p in m.players: its.append(FbIntent.new())
		var ko := -9999; var had := -1; var called := -999; var st := {"hold": 0, "aim": 0.0, "tackled": 0}
		while m.phase != FbSim.Phase.OVER and m.tick < 40000:
			ai.think(m, its, [0])
			if who == "ai": me.think(m, its, [1, 2, 3, 4, 5])
			else:
				its[0].clear()
				if who == "straight": _straight(m, its[0], st, rr)
			if its[0].pass_ball and m.owner >= 1 and m.owner < 3 and m.tick - called > 90: called = m.tick; r.calls += 1
			m.step(its); if m.live(): r.min += 1 / 3600.0
			if m.owner == 0 and had != 0: r.spells += 1
			if m.owner >= 0: had = m.owner
			for e in m.events:
				match e.type:
					"KICKOFF": ko = m.tick; had = -1; r.kos += 1
					"PASS": if e.to == 0: r.passes += 1; if m.tick - called < 90: r.answered += 1; called = -999
					"SHOT": r.qshots += int(m.tick - ko < 240)
					"GOAL":
						r.goals += 1; r["for" if e.team == 0 else "against"] += 1; r.mine += int(e.by == 0 and not e.own); r.quick += int(m.tick - ko < 240); r.quick_us += int(m.tick - ko < 240 and e.team == 0); r.quick8 += int(m.tick - ko < 480); r.first = minf(r.first, (m.tick - ko) / 60.0)
			m.events.clear()
		r.won += int(m.winner == 0); r.touches += m.players[0].stats.touches
	for k: String in ["touches", "spells", "passes"]: r[k] /= maxf(r.min, 0.01)
	for k: String in ["for", "against", "mine", "min"]: r[k] /= n
	return r

## What a beginner does: to the ball, straight on, shoot. His thumb is slow and not exact.
func _straight(m: FbSim, it: FbIntent, st: Dictionary, rr: RandomNumberGenerator) -> void:
	var p := m.players[0]; var g := FbPitch.goal(0); var b := m.ball.flat()
	if m.owner == 0:
		if m.tick % 20 == 0: st.aim = rr.randfn() * 0.10
		it.move = (g - p.pos).normalized().rotated(st.aim); it.sprint = p.pos.distance_to(g) > 6.0
		if p.pos.distance_to(g) < 8.5: st.hold = st.hold + 1; it.shoot = st.hold % 60 < 20
		return
	st.hold = 0
	var mate := m.owner > 0 and m.owner < 3
	if mate: var c := m.players[m.owner]; var to := Vector2(clampf(c.pos.x + 5.0, -9.0, 10.0), -signf(c.pos.y + 0.01) * 2.5); it.move = (to - p.pos).limit_length(1.0); it.pass_ball = m.tick % 120 < 4; return
	var ahead := m.ball_at(m.tick + 15); it.move = (Vector2(ahead.x, ahead.z) - p.pos).limit_length(1.0); it.sprint = p.pos.distance_to(b) > 2.0
	if m.owner >= 3 and p.pos.distance_to(b) < 1.2 and m.tick - st.tackled > 50: st.tackled = m.tick; it.tackle = true
