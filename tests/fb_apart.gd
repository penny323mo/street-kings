extends SceneTree
## CR-086: team-mates without the ball do not run to the same spot and lean on each other.
## godot --headless --path game -s ../tests/fb_apart.gd [-- why] [old]        old: without the rule, to compare; three short matches of 60 s, about 15 s
##   P1 two of the same side who are both without the ball, on their feet and not after the ball are within 0.25 m of touching for 1 % of the live time at most
##   P2 it never lasts longer than 0.5 s
##   P3 nobody runs in circles: a man without the ball turns round by a full turn within 2 s in 1 % of his time at most
##   Counted as well, no limit: the goals. This is no measure of win rates.
var SEEDS := [11, 13, 17]                    # or others: -- seeds 5,19,23
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
static func free_(m: FbSim, p: FbPlayer) -> bool: return p.out <= 0 and p.act == FbPlayer.Act.NONE and m.owner != p.id and not m.coming(p) and m.passing.get("to", -1) != p.id
func _go() -> void:
	var g := OS.get_cmdline_user_args(); if "seeds" in g: SEEDS = Array(g[g.find("seeds") + 1].split(",")).map(func(x: String) -> int: return int(x))
	var L := Roster.LIST; var why := "why" in OS.get_cmdline_user_args(); var near := 0; var live := 0; var most := 0; var spin := 0; var all := 0; var goals := []
	for sd: int in SEEDS:
		var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd, {"time": 60.0}); r.ai.apart = not "old" in g; var m := r.sim; var run := {}; var turns: Array = [[], [], [], [], [], []]; var was: Array = [INF, INF, INF, INF, INF, INF]
		for t in 5400:
			r.tick(); r.hold = 0; if m.phase == FbSim.Phase.OVER: break
			if m.phase != FbSim.Phase.LIVE: run.clear(); for i in 6: turns[i].clear(); was[i] = INF
			if m.phase != FbSim.Phase.LIVE: continue
			live += 1
			for i in 6:
				for j in range(i + 1, 6):
					var a := m.players[i]; var b := m.players[j]; if a.team != b.team: continue
					var k := i * 6 + j; var c: bool = free_(m, a) and free_(m, b) and a.pos.distance_to(b.pos) < a.radius + b.radius + 0.25
					run[k] = run.get(k, 0) + 1 if c else 0; near += int(c); most = maxi(most, run[k]); if why and run[k] == 20: print("     seed %d tick %d: %s and %s" % [sd, m.tick, a.data.id, b.data.id])
				var p := m.players[i]; if not free_(m, p) or p.vel.length() < 1.0: turns[i].clear(); was[i] = INF; continue
				var h := p.vel.angle(); if was[i] != INF: turns[i].append(wrapf(h - was[i], -PI, PI))
				was[i] = h; if turns[i].size() > 120: turns[i].pop_front()
				var s := 0.0; for x: float in turns[i]: s += x
				all += 1; spin += int(absf(s) > TAU)
		goals.append("%d:%d" % [m.score[0], m.score[1]]); r.free()
	ok(100.0 * near / live <= 1.0, "P1 they keep apart", "%.2f %% of %d s" % [100.0 * near / live, live / 60]); ok(most <= 30, "P2 not for long", "%.2f s at most" % (most / 60.0)); ok(100.0 * spin / maxi(all, 1) <= 1.0, "P3 nobody runs in circles", "%.2f %%" % (100.0 * spin / maxi(all, 1)))
	print("     goals (seeds %s): %s; not a measure of win rates" % [str(SEEDS), ", ".join(goals)]); print("fb_apart: %d failed" % bad); quit(1 if bad else 0)
