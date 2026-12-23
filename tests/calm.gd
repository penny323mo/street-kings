extends SceneTree
## Calm legs (CR-039): a man does not push and brake in turn like a shaking machine.
##   godot --headless --path game -s ../tests/calm.gd [-- seed]
## S1: how often the pull on a computer player's body turns round three times within 24 ticks (0.4 s), both ways over 5 m/s2. S2: how often he runs to and fro and gets nowhere.
const RUNS := 8          # with four the same game gave 4.9 to 6.8 (CR-046)
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var from := int(a[0]) if a.size() else 1; var L := Roster.LIST; var live := 0; var shakes := 0; var paces := 0; var where := {}; var bad := 0
	for s in RUNS:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], from + s); var m := run.sim
		var was := []; var pull := []; var flips := []; var way := []; var mute := []; var mute2 := []
		for i in 6: was.append(Vector2.ZERO); pull.append(Vector2.ZERO); flips.append([]); way.append([]); mute.append(0); mute2.append(0)
		for i in 7200:
			if m.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); live += int(m.phase == MatchSim.Phase.LIVE)
			for p in m.players:
				var k := p.id; var acc: Vector2 = (p.vel - was[k]) * 60.0; was[k] = p.vel; mute[k] = maxi(0, mute[k] - 1); mute2[k] = maxi(0, mute2[k] - 1)
				if m.phase != MatchSim.Phase.LIVE or p.act != PlayerSim.Act.NONE: flips[k].clear(); way[k].clear(); pull[k] = Vector2.ZERO; continue
				if acc.length() > 5.0:
					if acc.dot(pull[k]) < 0.0: flips[k].append(m.tick)
					pull[k] = acc
				while flips[k].size() and flips[k][0] < m.tick - 24: flips[k].pop_front()
				if flips[k].size() >= 3 and mute[k] == 0: shakes += 1; mute[k] = 40; var r := "loose" if m.owner < 0 else "ball" if m.owner == k else "attack" if m.players[m.owner].team == p.team else "defence"; where[r] = where.get(r, 0) + 1
				way[k].append([p.pos, p.vel]); if way[k].size() > 24: way[k].pop_front()
				if way[k].size() < 24 or mute2[k] > 0: continue
				var turns := 0; var last := Vector2.ZERO; var far := 0.0
				for j in 24:
					var v: Vector2 = way[k][j][1]
					if j: far += (way[k][j][0] - way[k][j - 1][0]).length()
					if v.length() < 0.25: continue
					turns += int(v.dot(last) < 0.0); last = v
				if turns >= 2 and (way[k][23][0] - way[k][0][0]).length() < 0.35 * far: paces += 1; mute2[k] = 40
		run.free()
	var min_ := live / 3600.0 * 6.0; var s1 := shakes / min_; var s2 := paces / min_
	bad += int(s1 > 6.0 or live < 10000); print("%s S1 his legs do not shake  %.1f times a minute for each man (6 at most), %s, %.1f minutes" % ["PASS" if s1 <= 6.0 and live >= 10000 else "FAIL", s1, where, live / 3600.0])
	bad += int(s2 > 0.4); print("%s S2 he does not run to and fro on the spot  %.2f times a minute (0.4 at most)" % ["PASS" if s2 <= 0.4 else "FAIL", s2])
	print("calm: %d failed" % bad); quit(int(bad > 0))
