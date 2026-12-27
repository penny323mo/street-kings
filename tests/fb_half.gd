extends SceneTree
## CR-078: who is far from the ball is worked out in every second picture only. Whom it may touch, where he is drawn, and that the replay of a goal knows nothing of it. How he moves: tests/fb_anim.gd -- halves.
##   godot --headless --path game -s ../tests/fb_half.gd [-- secs=60 seed=3]
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
static func mid(a: Array, q := 0.5) -> float: var b := a.duplicate(); b.sort(); return 0.0 if b.is_empty() else b[mini(int(b.size() * q), b.size() - 1)]
func _go() -> void:
	var a := {"secs": 60, "seed": 3}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = int(k[1])
	var L := Roster.LIST; var fr := FbRunner.new(); root.add_child(fr); fr.set_physics_process(false); fr.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], a.seed); fr.fixed_alpha = 1.0
	var v := FbView.new(); root.add_child(v); v.setup(fr); v.set_process(false); v.size_ = Vector2(1280, 720)
	var off := []; var was := []; var wrong := {}; var half := 0; var all := 0; var even := []; var twice := 0; var jump := []; var holes := 0; var true_ := {}
	for f in a.secs * 60:
		fr.tick(); fr.hold = 0; var sim := fr.sim; var note := func() -> void: true_[snappedf(FbMoments.time(sim, 1.0), 0.0001)] = range(6).map(func(i: int) -> Array: return [fr.pos_of(i, 1.0)])
		note.call(); v.draw(1.0 / 60.0); note.call()          # twice: when a goal has been seen, the picture goes on to the kick-off by itself and is drawn once more
		var skipped := 0; var now := []
		for i in 6:
			var an := v.anims[i]; var p := sim.players[i]; now.append([fr.pos_of(i, 1.0), an.skipped]); all += 1; half += int(an.skipped); skipped += int(an.skipped)
			if an.skipped:
				var d := Vector2(p.pos.x - sim.ball.pos.x, p.pos.y - sim.ball.pos.z).length()
				var why := "the player's man" if i == fr.human else "has the ball" if sim.owner == i else "gets the ball" if sim.passing.get("to", -1) == i else "does something" if p.act != FbPlayer.Act.NONE or p.air or p.ult > 0 else "is about to touch it" if not p.next_touch.is_empty() else "near the ball" if d < FbView.FAR_BALL - 0.1 else "no play" if sim.phase != FbSim.Phase.LIVE else ""
				if why != "": wrong[why] = int(wrong.get(why, 0)) + 1
				if was.size() and was[i][1]: twice += 1
			if was.size() and an.behind >= 1.0 and (was[i][0] as Vector3).distance_to(now[i][0]) < 1.0: off.append(v.chars[i].position.distance_to(was[i][0]))
		was = now; if skipped or even.size() and even[-1] > 0: even.append(skipped)
		if f % 240 == 239:          # the tape, as a replay would find it
			var T: Array = v.moments.tape.shots; for one: Array in T: for m: Array in one[4]: holes += int(m.size() < 5)
			v.moments.tape.places(FbMoments.time(sim, 1.0) - 0.5)
			for n in T.size() - 1:          # the last picture has nothing after it yet
				var then: Array = true_.get(snappedf(T[n][0], 0.0001), [])
				for i in 6: jump.append(9.0 if then.is_empty() or (T[n][4][i] as Array).size() < 5 else (T[n][4][i][0] as Vector3).distance_to(then[i][0]))
	ok(half > all / 20 and twice == 0, "ESP-A4 it is used", "%.0f %% of all bodies were not worked out anew, nobody twice in a row (%d)" % [100.0 * half / all, twice])
	ok(wrong.is_empty(), "ESP-A4 and only for whom it may", str(wrong))
	ok(off.size() > 500 and mid(off, 1.0) <= 0.01, "ESP-A1 he is drawn where he was one picture ago", "most %.2f cm off (%d)" % [mid(off, 1.0) * 100.0, off.size()])
	ok(holes > 50 and jump.size() > 1000 and mid(jump, 1.0) <= 0.01, "ESP-A3 the replay has everybody in every picture", "%d gaps filled, most %.2f cm from where he was" % [holes, mid(jump, 1.0) * 100.0])
	print("  bodies left out in a picture: usual %d, most %d" % [int(mid(even)), int(mid(even, 1.0))]); print("fb_half: %d failed" % bad); quit(1 if bad else 0)
