extends SceneTree
## godot --headless --path game -s ../tests/sim_run.gd -- matches=20 seed=1 level=2 [n=3] [target=21] [verbose]
func _init() -> void:
	var a := {"matches": 10, "seed": 1, "level": 2, "level2": -1, "n": 3, "v": 0, "json": 0, "target": 21}
	for x in OS.get_cmdline_user_args():
		var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1])
	var tot := {}; var t0 := Time.get_ticks_msec(); var ticks := 0
	var wins := [0, 0]; var bad := 0; var pts := [0, 0]; var poss := 0; var why := {}; var margin := 0; var pstats := {}
	for g in a.matches:
		var m := MatchSim.new(); var ai := AIDirector.new()
		var ids := range(6); var r := RandomNumberGenerator.new(); r.seed = a.seed * 1000 + g
		for i in range(5, 0, -1): var j := r.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
		var home := []; var away := []
		for i in a.n: home.append(Roster.LIST[ids[i]].duplicate()); away.append(Roster.LIST[ids[i + 3]].duplicate())
		m.setup(home, away, a.seed * 7919 + g, {"target": a.target})
		var lv := []; for i in a.n: lv.append(a.level)
		for i in a.n: lv.append(a.level if a.level2 < 0 else a.level2)
		ai.setup(m, lv, a.seed * 104729 + g)
		var its := []; for i in m.players.size(): its.append(Intent.new())
		while m.phase != MatchSim.Phase.OVER and m.tick < 60 * 60 * 12:
			ai.think(m, its); m.step(its)
			for e in m.events:
				var k: String = e.type
				if k == "SHOT": k = "SHOT_" + ("LAY" if e.kind == PlayerSim.Act.LAYUP else ("3" if e.pts == 3 else "2"))
				if k == "BASKET" and not e.has("loose"): k = "MADE_" + ("DUNK" if e.kind == PlayerSim.Act.DUNK else ("LAY" if e.kind == PlayerSim.Act.LAYUP else ("3" if e.pts >= 3 else "2")))
				if k == "GAIN": k += "_" + e.how + ("_CHG" if e.change else "")
				if k == "VIOLATION": k += "_" + e.why
				if k == "REJECTED": k += "_" + e.why
				tot[k] = tot.get(k, 0) + 1
				if a.v and not e.type in ["BOUNCE", "DRIBBLE_PUSH", "DRIBBLE_CATCH", "BUMP", "RIM", "BOARD", "FENCE"]: print(m.tick, " ", m.score, " %.1f " % m.shot_clock, e)
			m.events.clear()
		ticks += m.tick
		if m.phase != MatchSim.Phase.OVER: bad += 1
		else: wins[m.winner] += 1; why[m.over_reason] = why.get(m.over_reason, 0) + 1
		margin += absi(m.score[0] - m.score[1])
		for i in m.players.size():
			var id: String = m.players[i].data.id
			if not pstats.has(id): pstats[id] = {"g": 0}
			pstats[id].g += 1
			for k in m.stats[i]: pstats[id][k] = pstats[id].get(k, 0) + m.stats[i][k]
		pts[0] += m.score[0]; pts[1] += m.score[1]
	var ms := Time.get_ticks_msec() - t0
	print("matches %d unfinished %d wins %s pts %s end %s | %.1f min/match | %.4f ms/tick" % [a.matches, bad, wins, pts, why, ticks / 3600.0 / a.matches, float(ms) / ticks])
	if a.json:
		print("JSON" + JSON.stringify({"matches": a.matches, "bad": bad, "wins": wins, "pts": pts, "why": why, "ticks": ticks, "ms": ms, "tot": tot, "margin": margin, "stats": pstats}))
		quit(1 if bad > 0 else 0); return
	var ks := tot.keys(); ks.sort()
	var line := ""
	for k in ks: line += "%s %.1f | " % [k, float(tot[k]) / a.matches]
	print(line)
	quit(1 if bad > 0 else 0)
