extends SceneTree
## FB-PERF-01: a picture of football asks no more of the processor than a picture of basketball. Whole AI matches in turns of ten seconds, so that both meet the same state of the machine; only the ratio counts, never the milliseconds.
##   godot --headless --path game -s ../tests/fb_perf.gd [-- turns=6 seed=3]
## Rules, computer players and everything the view works out (bodies, feet, camera, effects). Drawing itself is not in it: that is fb_load and world_weight.
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
static func mid(a: Array, q := 0.5) -> float: var b := a.duplicate(); b.sort(); return b[mini(int(b.size() * q), b.size() - 1)]
func _go() -> void:
	var a := {"turns": 6, "seed": 3}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1])
	var L := Roster.LIST
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], a.seed); run.fixed_alpha = 1.0
	var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false)
	var fr := FbRunner.new(); root.add_child(fr); fr.set_physics_process(false); fr.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], a.seed); fr.fixed_alpha = 1.0
	var fv := FbView.new(); root.add_child(fv); fv.setup(fr); fv.set_process(false)
	var t := {"bb_sim": [], "bb_view": [], "fb_sim": [], "fb_view": []}; var ratio := []; var went := {"bb": 0.0, "fb": 0.0}
	for i in 120: run.tick(); view._process(1.0 / 60.0); fr.tick(); fv.draw(1.0 / 60.0)          # the first pictures load and warm up
	for turn: int in a.turns:
		var one := {}
		var s := {"bb": [], "fb": []}; var v := {"bb": [], "fb": []}
		for block in 60:          # ten pictures of the one, ten of the other: whatever else the machine does meets both alike
			for sport: String in (["bb", "fb"] if (turn + block) % 2 == 0 else ["fb", "bb"]):
				for i in 10:
					var t0 := Time.get_ticks_usec()
					if sport == "bb": run.tick()
					else: fr.tick()
					var t1 := Time.get_ticks_usec()
					if sport == "bb": view._process(1.0 / 60.0)
					else: fr.hold = 0; fv.draw(1.0 / 60.0)
					var t2 := Time.get_ticks_usec(); s[sport].append(t1 - t0); v[sport].append(t2 - t1); went[sport] += (run.sim.players[0].vel if sport == "bb" else fr.sim.players[0].vel).length() / 60.0
		for sport: String in s:
			t[sport + "_sim"].append_array(s[sport]); t[sport + "_view"].append_array(v[sport]); var w := []; for i in s[sport].size(): w.append(s[sport][i] + v[sport][i])
			one[sport] = [mid(w), mid(w, 0.95)]
		ratio.append([one.fb[0] / one.bb[0], one.fb[1] / one.bb[1]])
		if run.sim.phase == MatchSim.Phase.OVER or fr.sim.phase == FbSim.Phase.OVER: break
	for k: String in t: print("  %-8s median %.2f ms, slowest twentieth %.2f ms" % [k, mid(t[k]) / 1000.0, mid(t[k], 0.95) / 1000.0])
	var m := mid(ratio.map(func(r: Array) -> float: return r[0])); var p := mid(ratio.map(func(r: Array) -> float: return r[1]))
	ok(ratio.size() >= 4, "enough turns", "%d of ten seconds for each sport" % ratio.size())
	ok(went.bb > 30.0 and went.fb > 30.0, "both matches were really played", "the first man of each ran %.0f m and %.0f m" % [went.bb, went.fb])
	ok(m <= 1.0, "FB-PERF-01 the usual picture", "football needs %.2f times the processor time of basketball (each turn: %s)" % [m, ", ".join(ratio.map(func(r: Array) -> String: return "%.2f" % r[0]))])
	ok(p <= 1.0, "FB-PERF-01 the slow pictures", "%.2f times (each turn: %s)" % [p, ", ".join(ratio.map(func(r: Array) -> String: return "%.2f" % r[1]))])
	print("fb_perf: %d failed" % bad); quit(1 if bad else 0)
