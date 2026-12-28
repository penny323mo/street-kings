extends SceneTree
## CR-205: nobody is beaten by a long shot straight from the kick-off. Whole openings between computers, every skill level, counted from when the ball leaves the spot.
##   godot --headless --path game -s ../tests/fb_opening.gd [-- show]
##   O1 no shot from further than 6 m in the first four seconds     O2 it is played all the same: passes, runs, and shots afterwards     O3 who waits with the ball gains nothing by it
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var show := "show" in OS.get_cmdline_user_args(); var all := FbRoster.all(); var early := 0; var late := 0; var near := 0; var waited := 0; var goals := 0; var opened := 0; var longest := 0
	for g in 40:
		var m := FbSim.new(); var ai := FbAI.new(); var L := all.duplicate(); var r := RandomNumberGenerator.new(); r.seed = 300 + g
		for i in range(L.size() - 1, 0, -1): var j := r.randi() % (i + 1); var x: Dictionary = L[i]; L[i] = L[j]; L[j] = x
		var lv := 1 + g % 4; m.setup(L.slice(0, 3), L.slice(3, 6), 900 + g); ai.setup(m, [lv, lv, lv, lv, lv, lv], 950 + g); var its := []; for p in m.players: its.append(FbIntent.new())
		var left := -1; var hold: int = [0, 60, 150][g % 3]; var live := -1
		for t in 900:
			ai.think(m, its)
			if m.live() and live < 0: live = m.tick
			if live >= 0 and left < 0 and m.tick - live < hold: for it: FbIntent in its: it.clear()          # he who has the kick-off lets everybody wait
			m.step(its)
			if live >= 0 and left < 0 and m.ball.flat().length() > 1.0: left = m.tick; opened += 1; waited += int(hold > 0); longest = maxi(longest, left - live)
			for e: Dictionary in m.events:
				if e.type != "SHOT": continue
				var far: float = m.shot.get("from", Vector2.ZERO).distance_to(FbPitch.goal(m.players[e.id].team))
				if show: print("  match %d, level %d: a shot %.1f s after the start from %.1f m" % [g, lv, (m.tick - left) / 60.0, far])
				if left >= 0 and m.tick - left < 240: early += int(far > 6.0); near += int(far <= 6.0)
				else: late += 1
			m.events.clear()
			if m.score[0] + m.score[1] > 0: goals += int(left >= 0 and m.tick - left < 240); break
	print("  %d openings, %d of them after waiting (up to %.1f s); shots in the first four seconds: %d from afar, %d close by; %d later; %d goals in the first four seconds" % [opened, waited, longest / 60.0, early, near, late, goals])
	ok(early == 0, "O1 no long shot in the first four seconds", str(early)); ok(opened >= 38 and late >= 10, "O2 it is played all the same", "%d, %d" % [opened, late]); ok(waited >= 20 and longest >= 60, "O3 waiting does not help", "%d, %.1f s" % [waited, longest / 60.0])
	print("fb_opening: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
