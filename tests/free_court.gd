extends SceneTree
## The free practice court (CR-025, from the Owner: "after a basket it locks and starts again from the top, that makes no sense").
##   godot --headless --path game -s ../tests/free_court.gd
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func court(seed_: int) -> MatchRunner:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var o := RuleSet.opts(RuleSet.of({"kind": "practice"})); o["human"] = 0
	run.start([Roster.by_id("lok"), Roster.by_id("mika")], [], [1, 1], seed_, o); return run
func _go() -> void:
	var st := {"it": Intent.new()}; var makes := 0; var locked := 0; var moved := 0; var got := []; var stolen := 0; var brought := []; var asked := 0; var lost := 0; var jump := 0.0; var checks := 0; var fed := 0; var no_jump := 0
	for s in 8:
		var run := court(40 + s); var m := run.sim; var me := m.players[0]; var ev := []; run.happened.connect(func(e: Dictionary) -> void: ev.append(e)); run.human_input = func(it: Intent) -> void: it.copy_from(st.it)
		var it: Intent = st.it; var mode := "shoot"; var t0 := 0; var spot := Vector2(-3.0 + s, 5.0); var from := Vector2.ZERO; var pb := m.ball.pos; var call := s % 2 == 1; var made := false
		for i in 60 * 60:
			it.clear(); ev.clear()
			if m.phase == MatchSim.Phase.LIVE:
				match mode:
					"shoot":                                     # walk to the spot, shoot, let go at the best moment
						var d := spot - me.pos
						if m.owner == 0 and d.length() > 0.4 and me.act == 0: it.move = d.normalized()
						elif m.owner == 0: it.shoot = me.act == 0 and i % 2 == 0 or me.act == PlayerSim.Act.SHOT and me.t < Moves.ideal(me)
						if m.owner < 0 and m.bstate != MatchSim.B.SHOT: mode = "after"; t0 = i; from = me.pos
					"after":
						if i - t0 < 30: it.move = Vector2(1, 0)
						elif call:
							if i - t0 == 30: asked += 1
							it.pass_ball = i - t0 < 34
							if i - t0 > 30 and m.owner != 0: it.move = Vector2.ZERO
						else:
							var d := Court.flat(m.ball.pos) - me.pos; it.move = d.normalized() if d.length() > 0.2 else Vector2.ZERO; it.sprint = d.length() > 2.0
						if i - t0 == 30: moved += int(me.pos.distance_to(from) > 0.7); locked += 1
						if m.owner == 0: (brought if call else got).append((i - t0) / 60.0); mode = "shoot"; made = false
						elif i - t0 > 60 * 14: lost += 1; mode = "shoot"; print("lost: seed %d ball %s v %s state %d owner %d me %s partner %s fetch %s" % [s, m.ball.pos, m.ball.vel, m.bstate, m.owner, me.pos, m.players[1].pos, m.fetch]); break
			run.tick(); jump = maxf(jump, pb.distance_to(m.ball.pos) if m.owner < 0 else 0.0); pb = m.ball.pos
			if m.owner < 0 and m.bstate in [MatchSim.B.SHOT, MatchSim.B.REBOUND] and not m.passing.is_empty(): fed += 1; no_jump += int(Main.role(m) != "loose")
			for e: Dictionary in ev:
				if e.type == "BASKET": makes += 1
				if e.type == "CHECK" and i > 5: checks += 1          # the first one opens the session
				if e.type == "GAIN" and e.who == 1 and not m.fetch and not call: stolen += 1
		ok(m.stats[0].fga >= 3 and m.phase == MatchSim.Phase.LIVE, "court %d: one shot after another without a stop" % s, "%d of %d made" % [m.stats[0].fgm, m.stats[0].fga]); run.free()
	ok(makes >= 6 and checks == 0, "a basket does not start play again from the top", "%d baskets, %d restarts" % [makes, checks])
	ok(locked > 10 and moved == locked, "I can move at once after every shot", "%d of %d" % [moved, locked])
	ok(got.size() >= 6 and lost == 0, "I can always pick my own ball up", "%d times, longest %.1f s; %d lost" % [got.size(), got.max() if got.size() else 0.0, lost])
	ok(brought.size() >= 6 and brought.max() < 11.0, "asked for it, the partner brings it", "%d times of %d, mean %.1f, longest %.1f s" % [brought.size(), asked, brought.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(brought.size(), 1), brought.max() if brought.size() else 0.0])
	ok(stolen == 0, "not asked, he leaves the ball alone", str(stolen)); ok(jump < 0.35, "the ball never jumps", "%.2f m in a tick at most" % jump)
	ok(fed > 100 and no_jump == 0, "after a catch and shoot I can go up for the rebound", "JUMP missing in %d of %d ticks" % [no_jump, fed])
	var u := court(9); var labels := TouchControls.new(); labels.court = true; labels.mode = "loose"; ok(labels.label("pass") == "call" and labels.label("call") == "", "the button says so"); labels.free(); u.free()
	print("free_court: %d failed" % bad); quit(1 if bad else 0)
