extends SceneTree
## AI against AI: whole football matches, what happens in them, and the limits of SPEC-FB-001 (FB-CORE-01, FB-CORE-02, FB-AI-01).
##   godot --headless --path game -s ../tests/fb_match.gd -- matches=20 seed=1 level=2 [level2=3] [v=1] [json=1]
const A := FbPlayer.Act
const FOLLOW := FbKick.FOLLOW
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"matches": 10, "seed": 1, "level": 3, "level2": -1, "v": 0, "json": 0}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1])
	var party := [0, 0]; var hero := -1; var late := 0; var bare := 0; var stray := 0; var struck := 0; var ults := {}; var met := {}; var again := 0; var tot := {}; var why := {}; var wins := [0, 0]; var goals := []; var unfinished := 0; var ticks := 0; var stall := 0; var chase := 0; var live := 0; var camp := []; var pass_runs := []; var from_off := 0; var by := {}; var spread := []; var speed := 0.0; var home_goal := {}; var kinds := {}; var ms := 0; var sides := [0, 0]; var over := 0
	for g in a.matches:
		var r := RandomNumberGenerator.new(); r.seed = a.seed * 1000 + g; var ids := range(6)
		for i in range(5, 0, -1): var j := r.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
		var all := FbRoster.all(); var home := []; var away := []; for i in 3: home.append(all[ids[i]]); away.append(all[ids[i + 3]])
		var m := FbSim.new(); var ai := FbAI.new(); m.setup(home, away, a.seed * 7919 + g); var lv := [a.level, a.level, a.level]; for i in 3: lv.append(a.level if a.level2 < 0 else a.level2)
		ai.setup(m, lv, a.seed * 104729 + g); var its := []; for p in m.players: its.append(FbIntent.new())
		var lost := {}; var still := 0; var at := Vector2.ZERO; var line := [0, 0, 0, 0, 0, 0]; var def := [0, 0, 0, 0, 0, 0]; var run := 0; var run_team := -1; var ko := -9999; var t0 := Time.get_ticks_usec()
		while m.phase != FbSim.Phase.OVER and m.tick < 60 * 60 * 9:
			ai.think(m, its); m.step(its)
			if hero >= 0 and m.phase == FbSim.Phase.GOAL and m.phase_t >= 60 and m.phase_t < 140: party[0] += 1; party[1] += int(m.players[hero].vel.length() < 0.5)
			if m.live():
				live += 1; var near := 0
				for p in m.players:
					near += int(p.pos.distance_to(m.ball.flat()) < 2.2); speed = maxf(speed, p.vel.length() / p.vmax)
					if ai.side == 1 - p.team: def[p.id] += 1; line[p.id] += int(p.pos.distance_to(FbPitch.own(p.team)) < 3.0)
				chase += int(near >= 6)
				if m.tick % 30 == 0: for t in 2: spread.append(m.players[t * 3].pos.distance_to(m.players[t * 3 + 1].pos)); spread.append(m.players[t * 3 + 1].pos.distance_to(m.players[t * 3 + 2].pos))
				if m.ball.flat().distance_to(at) > 1.5: at = m.ball.flat(); still = 0
				else: still += 1; stall = maxi(stall, still)
			for e in m.events:
				var k: String = e.type; if e.has("ok"): k += "+" if e.ok else "-"
				tot[k] = tot.get(k, 0) + 1
				if e.type == "KICKOFF": ko = m.tick; run = 0; for p in m.players: over += int(p.pos.x * FbPitch.ahead(p.team) > 0.05)
				if e.type == "STEAL": lost[e.from] = m.tick
				elif e.type in ["TRAP", "TOUCH", "TACKLE"]: lost.erase(e.id)
				elif e.type in ["PASS", "SHOT"]:
					var p := m.players[e.id]; late += int(m.tick - lost.get(e.id, -99) < 24); bare += int(m.phase == FbSim.Phase.LIVE and (not p.act in FOLLOW or p.t != p.info.get("hit", -1)))          # not in the step in which time runs out: they already stand on their spots
				if e.type == "SHOT": struck += 1; stray += int(Vector2(e.dir.x, e.dir.z).angle_to(FbPitch.goal(m.players[e.id].team) - m.ball.flat()) > 0.7 or Vector2(e.dir.x, e.dir.z).angle_to(FbPitch.goal(m.players[e.id].team) - m.ball.flat()) < -0.7)
				if e.type == "SHOT": kinds[A.keys()[e.kind]] = kinds.get(A.keys()[e.kind], 0) + 1
				if e.type == "ULT": ults[e.kind] = ults.get(e.kind, 0) + 1
				if e.type == "GOAL": hero = -1 if e.own else e.by
				if e.type == "SHOT": met.clear()
				if e.type == "BLOCK": again += int(met.has(e.id)); met[e.id] = true
				if e.type == "GOAL": from_off += int(m.tick - ko < 240)
				if e.type == "PASS": var t: int = m.players[e.id].team; run = run + 1 if t == run_team else 1; run_team = t; if run > 6: pass_runs.append(run)
				if e.type in ["SHOT", "STEAL", "INTERCEPT"]: run = 0
				if a.v and not e.type in ["TOUCH", "BOUNCE", "WALL", "NET"]: print("%5d %.0f %s " % [m.tick, m.clock, m.score], m.players[e.id].data.id if e.id >= 0 else "-", " ", e)
			m.events.clear()
		ms += Time.get_ticks_usec() - t0; ticks += m.tick
		if m.phase != FbSim.Phase.OVER: unfinished += 1; continue
		wins[m.winner] += 1; why[m.over_reason] = why.get(m.over_reason, 0) + 1; goals.append(m.score[0] + m.score[1]); sides[0] += m.score[0]; sides[1] += m.score[1]
		for i in 6: if def[i] > 600: camp.append(float(line[i]) / def[i])
		for p in m.players:
			var d: Dictionary = by.get(p.data.id, {"n": 0, "won": 0}); d.n += 1; d.won += int(p.team == m.winner); d["mvp"] = d.get("mvp", 0) + int(m.mvp == p.id); by[p.data.id] = d
			for k: String in p.stats: d[k] = d.get(k, 0) + p.stats[k]
	var n := float(a.matches); goals.sort(); camp.sort(); var sum := 0.0; for x: int in goals: sum += x
	if a.json: print("JSON" + JSON.stringify({"matches": a.matches, "unfinished": unfinished, "wins": wins, "goals": sum, "stall": stall, "tot": tot, "by": by, "why": why}))
	print("%d matches, %.1f min of play each, %.3f ms a tick, ends %s, wins %s, goals of the two sides %s" % [a.matches, ticks / 3600.0 / n, ms / 1000.0 / ticks, why, wins, sides])
	var keys := tot.keys(); keys.sort(); var s := ""; for k: String in keys: s += "%s %.1f | " % [k, tot[k] / n]
	print(s); print("shots ", kinds)
	for id: String in by: var d: Dictionary = by[id]; print("  %-6s n %d won %d%%  goals %.1f assists %.1f shots %.1f on %.1f passes %.1f/%.1f dribbles %.1f tackles %.1f int %.1f blocks %.1f lost %.1f km %.2f mvp %d" % [id, d.n, 100 * d.won / d.n, d.goals / float(d.n), d.assists / float(d.n), d.shots / float(d.n), d.on_target / float(d.n), d.completed / float(d.n), d.passes / float(d.n), d.dribbles / float(d.n), d.tackles / float(d.n), d.interceptions / float(d.n), d.blocks / float(d.n), d.lost / float(d.n), d.run / d.n / 1000.0, d.mvp])
	ok(unfinished == 0, "every match comes to an end")
	ok(stall < 600, "the ball never lies in one place for 10 s", "longest %.1f s" % (stall / 60.0))
	ok(chase < live * 0.02, "all six after the ball less than 2% of the time", "%.2f%%" % (100.0 * chase / live))
	ok(sum / n >= 4.0 and sum / n <= 9.0, "4 to 9 goals a match", "%.1f, from %d to %d" % [sum / n, goals[0], goals[-1]])
	ok(camp.is_empty() or camp[-1] < 0.40, "nobody stands within 3 m of his goal for 40% of the defending", "most %.0f%%" % (100.0 * camp[-1] if camp.size() else 0.0))
	ok(from_off < maxf(sum * 0.15, 1.0), "goals within 4 s of a kick-off are rare", "%d of %d" % [from_off, int(sum)])
	ok(over == 0, "at the whistle everybody is in his own half", "%d men over the line" % over)
	ok(pass_runs.is_empty() or pass_runs.max() <= 14, "no endless passing", "longest run without a shot %d" % (pass_runs.max() if pass_runs.size() else 6))
	ok(party[0] == 0 or party[1] > party[0] * 0.8, "the scorer stands and celebrates from 1.0 to 2.3 s after the goal", "%d%% of the time" % (100 * party[1] / maxi(party[0], 1)))
	if a.level >= 1: var ul: float = tot.get("ULT", 0) / n; ok(ul >= 1.0 and ul <= 14.0, "signature moves: some in every match, not all the time", "%.1f a match among six men" % ul)
	if a.level >= 2 and n >= 6: ok(ults.size() == 6, "each of the six finds an occasion for his signature move", str(ults))
	ok(stray <= struck * 0.12, "shots go towards the goal", "%d of %d more than 40 degrees off" % [stray, struck])
	ok(again == 0, "one shot that one man blocks is one block", "%d counted again" % again)
	ok(late == 0, "who has lost the ball does not kick it any more", "%d kicks within 0.4 s of a steal" % late)
	ok(bare == 0, "every pass and shot is the contact of a swing that could be seen coming", "%d without" % bare)
	if a.level2 < 0: var few: Array = [[0.0, 4.0], [0.5, 9.0], [3.0, 24.0], [8.0, 40.0], [8.0, 45.0]][clampi(a.level, 0, 4)]; var sk: float = tot.get("SKILL", 0) / n; ok(sk >= few[0] and sk <= few[1], "skill moves: hardly any at the lowest levels, a part of the game at the highest", "%.1f a match at level %d (%.0f to %.0f)" % [sk, a.level, few[0], few[1]])
	ok(speed < 1.12, "nobody is faster than his rating allows", "%.2f of the top speed" % speed)
	print("fb_match: %d failed" % bad); quit(1 if bad else 0)
