extends SceneTree
## A button that is gold keeps its word, also for somebody who presses it 0.4 s after he saw it (CR-150). godot --headless --path game -s ../tests/gold.gd   exit 1 on failure.
## G2 what is still gold when it is pressed comes, in played matches. G3 the first step without the stick goes for the ring. G4 a lay-up that was promised does not turn into a jumper. G5 a steal that was promised counts, near or not. How many come in all (G1) is printed, not judged.
const D := 24
var n := 0
var bad := 0
func ok(c: bool, what: String, d := "") -> void:
	n += 1; bad += int(not c); print("PASS " if c else "FAIL ", what, "  ", d)
func _initialize() -> void: _go.call_deferred()
func man(id: String, arts := {}) -> Dictionary: var d: Dictionary = Roster.by_id(id).duplicate(true); d["arts"] = arts; return d
func _go() -> void:
	await process_frame; _step(); _layup(); _steal(); _matches(); print("gold: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
## A half court with nobody but the two at the ball anywhere near it.
func scene(me: String, art: String, at: Vector2, foe: String, there: Vector2, mine: bool, sd: int) -> Array:
	var m := MatchSim.new(); m.setup([man(me, {art: 0}), man("mika"), man("chiu")], [man(foe), man("imani"), man("bao")], sd, {"first": 0 if mine else 1, "shot_clock": false, "time": 900.0}); var its := []; for i in 6: its.append(Intent.new())
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	var spots := [at, Vector2(-5.6, 5.0), Vector2(6.0, 4.4), there, Vector2(-4.4, 4.2), Vector2(4.6, 3.6)]
	for i in 6: var p := m.players[i]; p.pos = spots[i]; p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.air = false; p.y = 0.0; p.face = Court.yaw(-p.pos) if (p.team == 0) == mine else Court.yaw(p.pos)
	m.cleared = true; m.offense = 0 if mine else 1; m.shot = {}; m.passing = {}; m.owner = -1; var h := m.players[0 if mine else 3]; BallPlay.give(m, h); m.ball.pos = BallPlay.hold_point(h); m.hold_blend = 0; BallPlay.start_dribble(m, h)
	for i in 24: h.pos = h.was; h.vel = Vector2.ZERO; m.step(its)
	return [m, its]
func came(m: MatchSim, a: String) -> bool: var r: bool = m.events.any(func(e: Dictionary) -> bool: return e.type == "ART" and e.who == 0 and e.art == a); m.events.clear(); return r
func _step() -> void:
	var went := 0; var lit := 0; var far := 0
	for sd in 10:
		var x := scene("lok", "first", Vector2(0.6, 6.8), "rocco", Vector2(0.5, 5.0), true, 100 + sd); var m: MatchSim = x[0]; var its: Array = x[1]; var me := m.players[0]
		for i in 6: its[0].move = -me.pos.normalized() * 0.5; m.step(its)
		lit += int("first" in Arts.now(m, me).values()); its[0].move = Vector2.ZERO
		for i in 20: m.step(its)
		var from := me.pos.length(); m.events.clear(); its[0].skill = Intent.Skill.CROSS; m.step(its); its[0].skill = 0; var c := came(m, "first")
		for i in 50: m.step(its); c = came(m, "first") or c
		went += int(c); far += int(from - me.pos.length() > 0.5)
	ok(lit == 10 and went == 10, "G3 the first step comes a third of a second after the stick was let go", "%d lit, %d came" % [lit, went]); ok(far >= 9, "G3 it goes for the ring", "%d of 10" % far)
func _layup() -> void:
	var kept := 0; var came_ := 0
	for sd in 10:
		var x := scene("rocco", "power", Vector2(1.4, 3.9), "lok", Vector2(0.75, 2.6), true, 100 + sd); var m: MatchSim = x[0]; var its: Array = x[1]; var me := m.players[0]; its[0].move = -me.pos.normalized(); its[0].sprint = true; var lit := false
		for i in 30:
			m.step(its); if "power" in Arts.now(m, me).values(): lit = true; break
		its[0].sprint = false; its[0].move = -me.pos.normalized() * 0.4; var same := lit
		for i in 14: m.step(its); same = same and Moves.finish_kind(m, me, 0.12) != "shot"
		kept += int(same); m.events.clear(); its[0].shoot = true; var c := false
		for i in 60: m.step(its); c = came(m, "power") or c; its[0].shoot = i < 3
		came_ += int(c)
	ok(kept >= 9, "G4 what was a lay-up does not become a jumper", "%d of 10" % kept); ok(came_ >= 8, "G4 the strong one comes", "%d of 10" % came_)
func _steal() -> void:
	var lit := 0; var went := 0; var rests := 0; var got := 0
	for sd in 20:
		var x := scene("lok", "pick", Vector2(0.45, 5.15), "mika", Vector2(0.6, 6.5), false, 100 + sd); var m: MatchSim = x[0]; var its: Array = x[1]; var me := m.players[0]; var i := 0
		while i < 60 and not "pick" in Arts.now(m, me).values(): m.step(its); i += 1
		if i == 60: continue
		lit += 1; m.events.clear(); its[0].pass_ball = true; m.step(its); its[0].pass_ball = false; went += int(came(m, "pick")); rests += int(not Arts.ready(m, me, "pick"))
		for k in 30: m.step(its); got += int(m.events.any(func(e: Dictionary) -> bool: return e.type == "STEAL" and e.who == 0)); m.events.clear()
	ok(lit >= 15, "G5 there was something to steal", str(lit)); ok(went == lit and rests == lit, "G5 the press on a golden steal always counts, and it rests after", "%d and %d of %d, %d balls won" % [went, rests, lit, got])
func _matches() -> void:
	var all := ["lok", "mika", "rocco", "imani", "chiu", "bao"]; var sum := [0, 0, 0, 0]; var wrong := {}
	for id: String in all:
		var rest := all.filter(func(x: String) -> bool: return x != id)
		for sd: int in [3, 4]:
			var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var mk := func(x: String) -> Dictionary: return man(x, Arts.plain(Roster.by_id(x)))
			run.start([mk.call(id), mk.call(rest[0]), mk.call(rest[1])], [mk.call(rest[2]), mk.call(rest[3]), mk.call(rest[4])], [2, 2, 2, 2, 2, 2], sd, {"rules": RuleSet.make("street"), "human": 0}); var s := run.sim; var F := {"a": "", "t": -999, "ok": false, "lit": false, "move": Vector2.ZERO}
			run.happened.connect(func(e: Dictionary) -> void: if e.type == "ART" and e.who == 0 and e.art == F.a: F.ok = true)
			run.human_input = func(it: Intent) -> void:          # the computer walks for him; from the light on his thumb stays where it is, and then he presses
				run.ai.think(run.sim, run.intents, range(1, 6))
				if F.a == "": it.guard = it.guard and s.owner < 0; return
				it.shoot = false; it.pass_ball = false; it.skill = Intent.Skill.NONE; it.ult = false; it.guard = false
				if s.offense == 0 and F.move.length() > 0.35: it.move = F.move
				var t: int = s.tick - F.t - D
				if s.coming(0): F.t += int(t >= 0); return          # pressed while the ball is in the air: it counts when he has it (CR-144)
				if t < 0: return
				if t == 0: F.lit = F.a in Arts.now(s, s.players[0]).values()
				match Arts.ALL[F.a] as String:
					"shoot": it.shoot = t < 26
					"pass": it.pass_ball = t < 3
					_: if t == 0: it.skill = Intent.Skill.CROSS
			var was := []; var live := 0; var i := 0
			while live < 4800 and i < 14000 and s.phase != MatchSim.Phase.OVER:
				i += 1; run.tick(); live += int(s.phase == MatchSim.Phase.LIVE); var now := Arts.now(s, s.players[0]).values()
				if F.a == "":
					for a: String in now: if not a in was and F.a == "" and not a in ["wall", "lane"]: F.a = a; F.t = s.tick; F.ok = false; F.lit = false; F.move = s.players[0].intent.move          # those two want GUARD held, not pressed
				elif F.ok or s.tick - F.t > D + 50:
					sum[0] += int(F.ok); sum[1] += 1; if F.lit: sum[2] += int(F.ok); sum[3] += 1; if not F.ok: wrong[F.a] = wrong.get(F.a, 0) + 1
					F.a = ""
				was = now
			run.queue_free()
	print("G1 pressed 0.4 s after the light: %d of %d came" % [sum[0], sum[1]]); ok(sum[3] >= 30, "there was something to press", str(sum[3])); ok(sum[2] * 10 >= sum[3] * 9, "G2 what is still gold when it is pressed comes", "%d of %d %s" % [sum[2], sum[3], wrong])
