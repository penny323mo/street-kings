extends SceneTree
## CR-053: the mark over a team-mate tells who gets the ball. godot --headless --path game -s ../tests/pass_mark.gd ; exit 1 on failure.
## P1 who is marked when the button goes down gets the pass, with and without the stick. P2 only a team-mate, only while I have the ball. P3 with the stick held still the mark does not flicker.
var bad := 0
func ok(c: bool, n: String, s := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
var stick := Vector2.ZERO
var press := false
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_passmark.json"; var hud := Hud.new(); var right := 0; var wrong := []; var still := 0; var odd := 0; var flips := 0; var frames := 0; var rng := RandomNumberGenerator.new(); rng.seed = 53
	for sd in 16:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], sd + 1, {"human": 0}); run.human_input = func(it: Intent) -> void: it.clear(); it.move = stick; it.pass_ball = press
		hud.run = run; var me := run.sim.players[0]; var last := -1; var wait := 40; var held := 0; press = false; stick = Vector2.ZERO
		for i in 60 * 45:
			if i % 45 == 0: stick = Vector2.ZERO if rng.randf() < 0.35 else Vector2.from_angle(rng.randf() * TAU) * 0.9; held = 0
			var mine := run.sim.owner == 0; var to := hud.aim(); held += 1
			if to >= 0 and (not mine or to == 0 or run.sim.players[to].team != me.team): odd += 1
			if mine and to >= 0 and last >= 0 and held > 2: frames += 1; flips += int(to != last)
			last = to if mine else -1; wait -= 1; press = wait <= 0 and mine and me.act == PlayerSim.Act.NONE and to >= 0 and held > 2 and held < 44
			run.tick()
			if press and me.act == PlayerSim.Act.PASS:
				wait = 50; if int(me.info.to) == to: right += 1; still += int(stick == Vector2.ZERO)
				else: wrong.append([sd, i, to, me.info.to])
		run.queue_free()
	ok(right > 60 and wrong.is_empty() and still > 10, "P1 the marked man gets it", "%d passes, %d without the stick, wrong %s" % [right, still, wrong.slice(0, 6)]); ok(odd == 0, "P2 only a team-mate, only with the ball", str(odd))
	var rate := 60.0 * flips / maxf(frames, 1.0); ok(rate < 1.5, "P3 it does not flicker", "%.2f changes a second in %d frames" % [rate, frames]); hud.free(); print("%d failed" % bad); quit(int(bad > 0))
