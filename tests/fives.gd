extends SceneTree
## CR-201: after a basket two of the same side who come by each other slap hands. Whole matches, both sides played by the computer.
##   godot --headless --path game -s ../tests/fives.gd [-- show] [-- 11]
##   F1 it happens often enough to be seen, and once a basket at most     F2 the palms do meet, and the arms get there without a jump     F3 nobody lets go of a ball or a rebound for it, never while play is on
##   F4 no hand in the other's face or body     F5 whoever holds out his hand is hardly ever left standing     F6 play goes on as soon as without it
const DT := 1.0 / 60.0
const SEEDS := [11, 77, 5]
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_fives.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var show := "show" in OS.get_cmdline_user_args()
	MatchSim.meets = true          # not on in the game yet
	var main := Main.new(); root.add_child(main); for i in 4: await process_frame
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var baskets := 0; var tries := 0; var claps := 0; var gaps := []; var bests := []; var fast := 0.0; var jump := 0.0; var close := INF; var wrong := 0; var twice := 0; var when := []; var friends := 0; var with := []; var without := []; var late := 0
	var only := Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return x.is_valid_int()).map(func(x: String) -> int: return int(x))          # fives.gd -- 11: one match only, to look closer
	for sd: int in (only if only.size() else SEEDS):
		main.start_match({"kind": "quick", "home": [ids[0], ids[3], ids[5]], "away": [ids[1], ids[2], ids[4]], "level": 2, "court": "macau", "seed": sd, "first": 0, "rules": RuleSet.make("street")}); for i in 3: await process_frame
		var run := main.run; var v := main.view; run.running = false; v.set_process(false); run.fixed_alpha = 1.0; run.human_input = func(_it: Intent) -> void: run.ai.think(run.sim, run.intents, range(1, 6))
		var fv := v.fives; var last := {}; var was := {}; var before_met := -1.0; var had: Array[int] = []; var since := 0; var before := 0; var c0 := fv.claps; var track := []; var seen := [0]
		run.happened.connect(func(e: Dictionary) -> void: if e.type == "BASKET": seen[0] += 1)
		var two := false; var wait := -1; var met2 := false
		for t in 60 * 200:
			if run.sim.phase == MatchSim.Phase.OVER: break
			var b0: int = seen[0]; run.hold = 0; run.tick(); v._process(DT); if seen[0] > b0: before = fv.claps; wait = 0; met2 = false
			if wait >= 0:
				wait += 1; met2 = met2 or run.sim.friends.size() == 2; late += int(run.sim.friends.size() > 0 and (wait > MatchSim.MEET[1] + 60 or run.sim.phase == MatchSim.Phase.LIVE))
				if run.sim.phase == MatchSim.Phase.LIVE: (with if met2 else without).append(wait); wait = -1
			if fv.claps - before > 1: twice += 1
			if run.sim.friends.size() == 2 and not two: friends += 1
			two = run.sim.friends.size() == 2
			if fv.pair.is_empty():
				before_met = -1.0
				for i in 6:
					for k in 2: var key := "%d/%d" % [i, k]; var rel: Vector3 = (v.anims[i] as Animator).wrist_at(k) - v.chars[i].position; was[key] = rel.distance_to(last[key][1]) / DT if last.has(key) and last[key][0] == t - 1 else 0.0; last[key] = [t, rel]
			if fv.pair.size() and had.is_empty(): tries += 1
			if had.size() and fv.pair.is_empty() and track.size(): when.append([sd, t, had, "nearest palms %.2f at %.2f s, %.2f m between them" % track, fv.claps - c0]); track = []
			had = fv.pair.duplicate()
			if had.size(): var gap := (v.anims[had[0]] as Animator).palm(fv.hand[0]).distance_to((v.anims[had[1]] as Animator).palm(fv.hand[1])); if track.is_empty() or gap < track[0]: track = [gap, fv.u, v.chars[had[0]].position.distance_to(v.chars[had[1]].position)]
			if fv.pair.size():
				var p := run.sim.players[fv.pair[0]]; var q := run.sim.players[fv.pair[1]]; if run.sim.phase == MatchSim.Phase.LIVE or run.sim.owner in fv.pair or p.team != q.team: wrong += 1
				for k in 2:
					var an: Animator = v.anims[fv.pair[k]]; var ot: Animator = v.anims[fv.pair[1 - k]]; var h := an.palm(fv.hand[k]); var rel := an.wrist_at(fv.hand[k]) - v.chars[fv.pair[k]].position; var key := "%d/%d" % [fv.pair[k], fv.hand[k]]
					var v_: float = rel.distance_to(last[key][1]) / DT if last.has(key) and last[key][0] == t - 1 else 0.0; var jumps: bool = v_ > (9.0 if an.five.w > 0.3 else maxf(9.0, was.get(key, 0.0) + 1.0))          # an arm still on its way down from the shot may go as fast as it did
					if jumps: fast = maxf(fast, v_); if show: print("  fast %.1f m/s at %.2f s, before %.1f, seed %d tick %d, w %.2f" % [v_, fv.u, was.get(key, 0.0), sd, t, an.five.w])
					last[key] = [t, rel]; close = minf(close, h.distance_to(ot.gp[4]))          # the other's head
				if fv.met >= 0.0 and before_met < 0.0: bests.append(INF)
				if fv.met >= 0.0: gaps.append((v.anims[fv.pair[0]] as Animator).palm(fv.hand[0]).distance_to((v.anims[fv.pair[1]] as Animator).palm(fv.hand[1])))
				if fv.met >= 0.0: bests[-1] = minf(bests[-1], gaps[-1])
				before_met = fv.met
				if show and fv.met >= 0.0 and gaps[-1] > 0.10: print("  gap %.3f, %.2f s after, seed %d tick %d, friends %s" % [gaps[-1], fv.met, sd, t, run.sim.friends])
		baskets += seen[0]; claps += fv.claps - c0
	bests.sort(); var worst: float = bests[-1] if bests.size() else INF; var apart := gaps.filter(func(x: float) -> bool: return x > 0.13).size(); print("fives: %d baskets, %d pairs, %d tries, %d claps; palms no nearer than %.3f m in the worst of them, %d of %d pictures more than 0.13 m apart; fastest hand that jumps %.1f m/s; %.2f m from the head of the other" % [baskets, friends, tries, claps, worst, apart, gaps.size(), fast, close])
	if show: for w: Array in when: print("  ", w)
	ok(baskets >= 20 or only.size() > 0, "enough baskets to say anything", str(baskets)); ok(claps >= baskets * 0.25, "F1 often enough", "%d of %d" % [claps, baskets]); ok(twice == 0, "F1 once a basket"); ok(worst < 0.10, "F2 the palms meet", "%.3f" % worst); ok(apart <= gaps.size() * 0.1, "F2 and stay together", "%d of %d" % [apart, gaps.size()]);          # a third man may run into one of them at that very moment (seed 77)
	ok(fast == 0.0, "F2 no jump", "%.1f m/s" % fast); ok(wrong == 0, "F3 only when he is free and play is dead", str(wrong)); ok(close > 0.16, "F4 not in his face", "%.2f" % close); ok(tries - claps <= maxi(2, roundi(tries * 0.2)), "F5 nobody is left standing", "%d of %d" % [tries - claps, tries])
	var mean := func(L: Array) -> float: return L.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(L.size(), 1)
	print("  from the basket to play: %.0f ticks when two meet, %.0f when nobody does" % [mean.call(with), mean.call(without)]); ok(late == 0, "F6 whoever meets is done in time", str(late))
	if only.size(): print("fives: %d checks, %d failed" % [n, bad]); quit(int(bad > 0)); return
	var on := _wait(ids, true); var off := _wait(ids, false)
	print("  whole matches: %.1f ticks from the basket to play with it, %.1f without" % [on, off]); ok(on < off + 8.0, "F6 nobody waits for it", "%.1f and %.1f" % [on, off])
	print("fives: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
## Mean ticks from a basket to play, six matches without a picture.
func _wait(ids: Array, meet: bool) -> float:
	MatchSim.meets = meet; var L := []
	for sd in [11, 77, 5, 21, 9, 40]:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.set_process(false); var hit := [false]; run.happened.connect(func(e: Dictionary) -> void: if e.type == "BASKET": hit[0] = true)
		run.start([ids[0], ids[3], ids[5]].map(Roster.by_id), [ids[1], ids[2], ids[4]].map(Roster.by_id), [2, 2, 2, 2, 2, 2], sd, {"human": -1}); var t := -1
		for i in 60 * 240:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick()
			if hit[0]: hit[0] = false; t = 0
			if t >= 0: t += 1
			if t > 0 and run.sim.phase == MatchSim.Phase.LIVE: L.append(t); t = -1
		run.queue_free()
	MatchSim.meets = true; return L.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(L.size(), 1)
