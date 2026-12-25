extends SceneTree
## Do the levels show? (SPEC-FB-001, FB-AI-02) Computer against computer, SIMULATED.
##   godot --headless --path game -s ../tests/fb_ladder.gd                  one man against one, levels 0, 2 and 4 against a level-2 defender; exit 1 on failure
##   … -- mode=beat a=4 b=2 rounds=160 seed=1    attacker of level A, defender of level B, 10 s, the places and the rule of the exercise "beat your man" (CR-062)
##   … -- mode=1v1 a=4 b=3 matches=48 seed=1    whole matches, one a side; every line-up twice, with the levels changed over
##   … -- mode=3v3 a=4 b=3 matches=48 seed=1    the same with three a side. These print and decide nothing: 48 matches say +-7 %.
var its: Array = []
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"mode": "", "a": 4, "b": 3, "rounds": 160, "matches": 48, "seed": 1}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1]) if k[0] != "mode" else k[1]
	if a.mode == "beat": var r := beat(a.a, a.b, a.rounds, a.seed); print("beat: level %d attacks level %d: %d rounds, goal %.0f%%, lost %.0f%%, time up %.0f%%, has tried a move in %.0f%%" % [a.a, a.b, a.rounds, r.goal * 100, r.lost * 100, r.time * 100, r.tried * 100]); quit(); return
	if a.mode in ["1v1", "3v3"]: var r := play(a.mode, a.a, a.b, a.matches, a.seed); print("%s: level %d against %d: %d matches, wins %.0f%% (a draw counts half, %d draws), goals %.2f : %.2f" % [a.mode, a.a, a.b, a.matches, r.win * 100, r.draws, r.goals[0], r.goals[1]]); quit(); return
	var bad := 0; var got := {}
	for l in [0, 2, 4]: got[l] = beat(l, 2, 100, 1)
	var t := "goals in %d, %d, %d%% of 100 rounds at levels 0, 2, 4; a move tried in %d, %d, %d%%" % [got[0].goal * 100, got[2].goal * 100, got[4].goal * 100, got[0].tried * 100, got[2].tried * 100, got[4].tried * 100]
	for c: Array in [["the best level beats his man clearly more often than the lowest", got[4].goal >= got[0].goal + 0.20], ["and more often than the middle one", got[4].goal >= got[2].goal + 0.10], ["nobody beats him every time", got[4].goal <= 0.80], ["the lowest level is not helpless", got[0].goal >= 0.08]]: print("%s %s  %s" % ["PASS" if c[1] else "FAIL", c[0], t]); bad += int(not c[1])
	for l in [0, 2, 4]:
		var w := still(l, 24); var c: bool = w[21] <= 5.0 and w[2] >= 0.8; print("%s a man who stands still with the ball is not left alone for ever, level %d  the first try after %.1f s (median), %.1f s in nine of ten rounds" % ["PASS" if c else "FAIL", l, w[12], w[21]]); bad += int(not c)
	print("fb_ladder: %d failed" % bad); quit(1 if bad else 0)

func _teams(g: int, sd: int) -> Array:
	var all := FbRoster.all(); var rr := RandomNumberGenerator.new(); rr.seed = sd * 1000 + g; var ids := range(6)
	for i in range(5, 0, -1): var j := rr.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
	return [ids.slice(0, 3).map(func(i: int) -> Variant: return all[i]), ids.slice(3).map(func(i: int) -> Variant: return all[i]), rr]

## Lost: the other one has had the ball for 10 ticks.
func beat(a: int, b: int, n: int, sd: int) -> Dictionary:
	var c := {"goal": 0.0, "lost": 0.0, "time": 0.0, "tried": 0.0}
	for g in n:
		var t := _teams(g, sd); var m := FbSim.new(); m.setup([t[0][0]], [t[1][0]], sd * 7919 + g, {"free": true, "target": 0, "time": 0.0}); var ai := FbAI.new(); ai.setup(m, [a, b], sd * 31 + g); its = [FbIntent.new(), FbIntent.new()]
		var y: float = t[2].randf_range(-2.8, 2.8); m.arrange([Vector2(2.6, y), Vector2(7.6, y * 0.6)], Vector2(3.2, y), 0); m.events.clear(); var end := "time"; var held := 0; var tried := false
		for j in 600:
			ai.think(m, its); m.step(its)
			for e in m.events:
				if e.type == "GOAL" and end == "time": end = "goal" if e.team == 0 else "lost"
				tried = tried or e.type == "SKILL" and e.id == 0
			m.events.clear(); held = held + 1 if m.owner == 1 else 0
			if held >= 10: end = "lost"
			if end != "time": break
		c[end] += 1.0 / n; c.tried += float(tried) / n
	return c

## A person has the ball in the middle and does nothing: seconds until the other one goes for it, sorted.
func still(level: int, n: int) -> Array:
	var out := []
	for g in n:
		var t := _teams(g, 7); var m := FbSim.new(); m.setup([t[0][0]], [t[1][0]], 500 + g, {"free": true, "target": 0, "time": 0.0}); var ai := FbAI.new(); ai.setup(m, [2, level], 900 + g); ai.human = 0; its = [FbIntent.new(), FbIntent.new()]
		m.arrange([Vector2(t[2].randf_range(-3.0, 3.0), t[2].randf_range(-3.0, 3.0)), Vector2(6.0, 0.0)], Vector2.ZERO, 0); m.ball.place(m.players[0].pos + Vector2(0.42, 0.12)); m.owner = 0; m.last_touch = 0; m.fresh(); m.events.clear(); var s := 15.0
		for j in 900:
			ai.think(m, its, [0]); its[0].clear(); m.step(its); var tries := m.events.any(func(e: Dictionary) -> bool: return e.type in ["TACKLE", "STEAL", "SLIDE", "INTERCEPT"] and e.id == 1); m.events.clear()
			if tries or m.players[1].act in [FbPlayer.Act.TACKLE, FbPlayer.Act.SLIDE] or m.owner == 1: s = j / 60.0; break
		out.append(s)
	out.sort(); return out

func play(mode: String, a: int, b: int, n: int, sd: int) -> Dictionary:
	var r := {"win": 0.0, "draws": 0, "goals": [0.0, 0.0]}; var men := 1 if mode == "1v1" else 3
	for g in n:
		var t := _teams(g / 2, sd); var flip := g % 2; var m := FbSim.new(); m.setup(t[0].slice(0, men), t[1].slice(0, men), sd * 7919 + g / 2); var ai := FbAI.new(); var levels := []; its = []
		for p in m.players: levels.append(a if p.team == flip else b); its.append(FbIntent.new())
		ai.setup(m, levels, sd * 31 + g)
		while m.phase != FbSim.Phase.OVER and m.tick < 40000: ai.think(m, its); m.step(its); m.events.clear()
		var x: int = m.score[flip]; var y: int = m.score[1 - flip]; r.goals[0] += x / float(n); r.goals[1] += y / float(n); r.draws += int(x == y); r.win += (1.0 if x > y else (0.5 if x == y else 0.0)) / n
	return r
