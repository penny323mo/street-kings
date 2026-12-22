extends SceneTree
## Scripted acceptance tests of the simulation against docs/02, and regression checks of reviewed defects.
## godot --headless --path game -s ../tests/accept_sim.gd [-- only=NAME]   exit 1 on failure
const B = MatchSim.B
const P = MatchSim.Phase
const Act = PlayerSim.Act
var n_ok := 0
var n_bad := 0
func ok(c: bool, name: String, info := "") -> void:
	if c: n_ok += 1
	else: n_bad += 1
	print("%s  %s  %s" % ["PASS" if c else "FAIL", name, info])

func _init() -> void:
	var only := ""
	for s in OS.get_cmdline_user_args(): if s.begins_with("only="): only = s.get_slice("=", 1)
	var all := {"pad": _rev_pad, "pause": _rev_pause, "tov": _rev_turnover, "lastfoul": _rev_last_foul}
	for k: String in all: if only == "" or only == k: (all[k] as Callable).call()
	print("accept_sim: %d passed, %d failed" % [n_ok, n_bad]); quit(1 if n_bad else 0)

# ---------------------------------------------------------------- helpers
func ints(m: MatchSim) -> Array:
	var a := []
	for p in m.players: a.append(Intent.new())
	return a
## A match that has just gone live, player 0 with the ball.
func live(home: Array, away: Array, opts := {}, sd := 5) -> MatchSim:
	var m := MatchSim.new(); m.setup(home, away, sd, {"first": 0, "human": 0}.merged(opts, true)); var its := ints(m)
	while m.phase != P.LIVE: m.step(its)
	m.events.clear(); return m
func types(m: MatchSim) -> Array: return m.events.map(func(e: Dictionary) -> String: return e.type)
func has_ev(m: MatchSim, t: String) -> bool: return t in types(m)

# ---------------------------------------------------------------- reviewed defects
## Review 1: on the web the age of the last key or finger release says nothing about a gamepad button.
func _rev_pad() -> void:
	var got := {}
	for dev: String in ["key", "pad"]:
		var pi := PlayerInput.new(); pi.clock = func() -> int: return 5000000
		pi.release_age = func() -> float: return 70.0
		var e: InputEvent
		if dev == "key": var k := InputEventKey.new(); k.physical_keycode = PlayerInput.binds.shoot[0]; k.pressed = false; e = k
		else: var j := InputEventJoypadButton.new(); j.button_index = JOY_BUTTON_X; j.pressed = false; e = j
		pi._input(e); got[dev] = (pi.shoot_up_us - 5000000) / 1000.0; pi.free()
	ok(got.pad == 0.0 and got.key == -70.0, "REVIEW-1 a gamepad release is timed when it arrives, a key by the browser", "pad %.0f ms, key %.0f ms" % [got.pad, got.key])

## Review 2: a release 8 ms before the tick reads as -8 ms, also right after a pause or a long hitch.
func _rev_pause() -> void:
	for how: String in ["steady", "pause", "pause and reset", "hitch 400 ms"]:
		var clk := {"now": 5000000}; var pi := PlayerInput.new(); pi.clock = func() -> int: return clk.now
		var it := Intent.new(); var worst := 0.0
		for i in 100: clk.now += 16667; it.clear(); pi.fill(it)
		if how.begins_with("pause"): clk.now += 10000000
		if how.begins_with("hitch"):                          # the engine catches up eight ticks at once and drops the rest
			clk.now += 400000
			for i in 8: it.clear(); pi.fill(it)
		if how == "pause and reset" and pi.has_method("reset_clock"): pi.call("reset_clock")
		for i in 60:
			clk.now += 16667; pi.shoot_was = true; pi.shoot_up_us = clk.now - 8000; it.clear(); pi.fill(it); worst = maxf(worst, absf(it.sub_ms + 8.0))
		ok(worst < 0.5, "REVIEW-2 release time, " + how, "off by at most %.1f ms" % worst); pi.free()
	var q := PlayerInput.new(); ok(q.has_method("reset_clock"), "REVIEW-2 reset_clock() exists"); q.free()

## Review 3: a miss that nobody touches is no turnover, but the ball still goes to the other team; a pass thrown away still is one.
func _rev_turnover() -> void:
	for c: Array in [["rim, then out", Vector3(7.0, 2.0, 0), Vector3(4, -2, 0), true, 0], ["air ball, floor, then out", Vector3(6.0, 1.2, 1), Vector3(5, 0, 0), false, 0], ["pass thrown out", Vector3(6.0, 1.2, 1), Vector3(5, 0, 0), false, 1]]:
		var m := live([Roster.LIST[0], Roster.LIST[1]], [Roster.LIST[5], Roster.LIST[4]]); var its := ints(m); var pass_: bool = c[0] == "pass thrown out"
		m.players[0].pos = Vector2(0, 5); m.players[1].pos = Vector2(-5, 7); m.players[2].pos = Vector2(-7, 9); m.players[3].pos = Vector2(-7, 7); m.ball.pos = c[1]
		m.last_touch = 0; BallPlay.set_free(m, B.PASS if pass_ else B.SHOT, c[2])
		if pass_: m.passing = {"by": 0, "to": 1, "aim": Vector2(-5, 7), "T": 20, "kind": 0, "tick": m.tick}
		else: m.shot = {"by": 0, "pts": 2, "rim": c[3], "kind": Act.SHOT, "c": 0.0, "ms": 0.0, "tc": 0, "d": 5.0, "tick": m.tick, "assist": -1, "poss": 0}
		if c[3]: m.bstate = B.REBOUND
		for i in 120:
			m.step(its)
			if m.phase != P.LIVE: break
		ok(has_ev(m, "OUT") and m.next_offense == 1 and m.stats[0].tov == c[4], "REVIEW-3 " + c[0], "turnovers %d, next ball to team %d" % [m.stats[0].tov, m.next_offense])

## The last shot of a match, fouled, misses after the horn.
func _fouled(score: Array, opts := {}) -> MatchSim:
	var m := live([Roster.LIST[0].merged({"mid": 223, "three": 223}, true)], [Roster.LIST[5]], {"time": 1.0, "target": 0}.merged(opts, true)); var its := ints(m)
	m.score = score.duplicate(); m.players[0].pos = Vector2(0, 6); m.players[1].pos = Vector2(5, 8); _miss(m); m.clock = 0.01
	while m.phase == P.LIVE: m.step(its)
	return m
func _miss(m: MatchSim) -> void:
	m.ball.pos = Vector3(0, 2.4, 5.6); m.last_touch = 0; BallPlay.set_free(m, B.SHOT, Vector3(0, 4, -1.0))
	m.shot = {"by": 0, "pts": 2, "rim": false, "kind": Act.SHOT, "c": 0.0, "ms": 0.0, "tc": 0, "d": 5.0, "tick": m.tick, "assist": -1, "poss": 0, "foul": 1}
## Live ticks until the match is over or has gone to overtime; do_ acts every live tick.
func _play(m: MatchSim, do_: Callable, limit := 60000) -> int:
	var its := ints(m); var n := 0
	for i in limit:
		if m.phase == P.OVER or m.overtime: return n
		if m.phase == P.LIVE: n += 1; do_.call(m, its, n)
		if m.phase != P.OVER: m.step(its)
	return -1
func _shoot_from(at: Vector2) -> Callable:                 # stands open, holds for the ideal time, lets go
	return func(m: MatchSim, its: Array, n: int) -> void:
		if n == 1: m.players[0].pos = at; m.players[1].pos = Vector2(-6, 9); m.ball.pos = BallPlay.hold_point(m.players[0])
		its[0].shoot = n >= 5 and n < 5 + Moves.ideal(m.players[0]) + 1

## Review 4: a foul on the last shot gives one more possession with the clock at 0.
func _rev_last_foul() -> void:
	var idle := func(_m: MatchSim, _i: Array, _n: int) -> void: pass
	var m := _fouled([4, 5]); var n := _play(m, idle)
	ok(n >= 715 and n <= 725 and m.over_reason == "TIME" and m.winner == 1 and m.clock == 0.0, "REVIEW-4 last possession lasts until the shot clock", "%d live ticks, %s" % [n, m.over_reason])
	m = _fouled([4, 5]); n = _play(m, _shoot_from(Vector2(0, 5)))
	ok(m.score == [6, 5] and m.phase == P.OVER and m.winner == 0, "REVIEW-4 a basket in the last possession wins", "%s" % [m.score])
	m = _fouled([4, 6]); n = _play(m, _shoot_from(Vector2(0, 5)))
	ok(m.score == [6, 6] and m.overtime and m.phase != P.OVER, "REVIEW-4 a level score goes to overtime", "%s overtime %s" % [m.score, m.overtime])
	m = _fouled([4, 5]); n = _play(m, func(x: MatchSim, _i: Array, k: int) -> void: if k == 30: x.owner = -1; BallPlay.gain(x, x.players[1], "STEAL"))
	ok(n == 30 and m.phase == P.OVER and m.winner == 1 and m.owner < 0, "REVIEW-4 losing the ball ends the match", "%d live ticks" % n)
	m = _fouled([4, 5]); n = _play(m, func(x: MatchSim, _i: Array, k: int) -> void: if k == 60: x.owner = -1; _miss(x))
	ok(n > 60 + 715 and n < 60 + 900, "REVIEW-4 another shooting foul gives another possession", "%d live ticks, fouls %s" % [n, m.fouls])
	m = _fouled([4, 5], {"shot_clock": false}); n = _play(m, idle)
	ok(n >= 715 and n <= 725, "REVIEW-4 no stalling when the match has no shot clock", "%d live ticks" % n)
	m = _fouled([4, 5]); n = _play(m, func(x: MatchSim, _i: Array, k: int) -> void: if k % 80 == 0: x.fouls = [0, 0]; x.owner = -1; _miss(x))
	ok(n > 1000 and n <= 3700, "REVIEW-4 fouls without end still end", "%d live ticks" % n)
	var found := 0; var same := 0; var over := 0; var sd := 0                       # from intents alone, played twice
	while found < 20 and sd < 400:
		sd += 1; var h := []
		for k in 2:
			var x := MatchSim.new(); x.setup([Roster.LIST[5]], [Roster.LIST[0]], sd, {"first": 0, "time": 1.0, "target": 0}); var its := ints(x); var t := 0; var lv := 0; var buzzer := false; var hs := 0
			while x.phase != P.OVER and x.tick < 6000 and not x.overtime:
				t = t + 1 if x.phase == P.LIVE else 0; lv += int(buzzer and t > 0)
				its[0].shoot = t >= 2 and t < 29; its[1].move = (x.players[0].pos - x.players[1].pos).limit_length(1.0); its[1].sprint = true; its[1].shoot = t == 12
				x.step(its); hs = hash([hs, x.state_hash()])
				for e in x.events: buzzer = buzzer or e.type == "FOUL" and x.clock == 0.0
				x.events.clear()
			if not buzzer: break
			h.append([hs, lv, x.phase == P.OVER or x.overtime])
		if h.size() == 2: found += 1; same += int(h[0] == h[1]); over += int(h[0][1] >= 20 and h[0][2])
	ok(found == 20 and same == 20 and over == 20, "REVIEW-4 real buzzer fouls end and replay bit for bit", "%d found in %d seeds, %d identical, %d ended" % [found, sd, same, over])
