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

## A criterion that is measured and not met. Never counted as passed; worse than what is known is a failure.
var n_gap := 0
func gap(met: bool, worse: bool, name: String, info: String) -> void:
	if met or worse: ok(met, name, info)
	else: n_gap += 1; print("NOT MET  %s  %s" % [name, info])

var share := 0                             # share=1..4: a quarter of the 50,000 passes, other seeds each; all four must pass. 0 = all in one go
func _init() -> void:
	var only := ""
	for s in OS.get_cmdline_user_args(): if s.begins_with("share="): share = int(s.get_slice("=", 1))
	for s in OS.get_cmdline_user_args(): if s.begins_with("only="): only = s.get_slice("=", 1)          # one name, or several with commas
	var all := {"core004": _core004, "core008": _core008, "phys004": _phys004, "phys005": _phys005, "phys008": _phys008, "phys009": _phys009, "phys010": _phys010, "input004": _input004, "anim007": _anim007, "anim008": _anim008, "pad": _rev_pad, "pause": _rev_pause, "tov": _rev_turnover, "lastfoul": _rev_last_foul}
	for k: String in all: if only == "" or k in only.split(","): (all[k] as Callable).call()
	if n_gap: print("not met and not counted as passed: %d" % n_gap)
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
func pct(a: Array, q: float) -> float: a.sort(); return a[int((a.size() - 1) * q)] if a.size() else 0.0
func R(i: int) -> Dictionary: return Roster.LIST[i]
func with(i: int, d: Dictionary) -> Dictionary: return Roster.LIST[i].merged(d, true)
const ZERO := 1.45 / 0.0065              # the rating at which the aim error is zero (docs/07 §5)
func to_hoop(p: PlayerSim) -> Vector2: return -p.pos.normalized()
## Puts the ball in the hand of a player who is already dribbling, with a given speed.
func dribbling(m: MatchSim, p: PlayerSim, at: Vector2, vel: Vector2, hand := 1) -> void:
	p.pos = at; p.vel = vel; p.face = Court.yaw(vel if vel.length() > 0.1 else -at); m.owner = p.id; m.bstate = B.HELD; m.dribble_used = false; m.hold_blend = 0; m.db = {"hand": hand}
	m.ball.pos = BallPlay.hold_point(p); BallPlay.start_dribble(m, p)

# ---------------------------------------------------------------- docs/02 criteria
## 18 places where the defence wins the ball. Both feet (0.2 m either side of the body) and the ball must be outside. Expected values worked out by hand from the FIBA lines.
func _core004() -> void:
	var cases := [
		["paint", 0.0, 1.5, "in", false], ["mid range", 3.0, 4.0, "in", false], ["standing on the arc", 0.0, 6.75, "out", false], ["one foot on the arc", 0.0, 6.85, "out", false],
		["just outside, ball outside", 0.0, 7.0, "out", true], ["just outside, ball held inside", 0.0, 7.0, "in", false], ["a step outside, facing the hoop", 0.0, 7.3, "in", true], ["feet inside, ball held outside", 0.0, 6.65, "out", false],
		["wing outside", 5.0, 5.0, "out", true], ["wing inside", 4.6, 4.8, "out", false], ["corner inside", 6.5, 0.0, "out", false], ["corner, foot on the line", 6.7, 0.0, "out", false],
		["corner outside", 6.95, 0.0, "out", true], ["corner outside, ball held inside", 6.95, 0.0, "in", false], ["left corner outside", -6.95, 0.5, "out", true], ["where line and arc meet", 6.62, 1.417, "out", false],
		["just above that point, outside", 6.7, 2.2, "out", true], ["far out", 0.0, 9.0, "in", true]]
	var good := 0; var bad := []
	for c: Array in cases:
		var m := live([R(0), R(1)], [R(5), R(4)]); var its := ints(m); var p := m.players[2]; p.pos = Vector2(c[1], c[2]); p.vel = Vector2.ZERO; p.face = Court.yaw(-p.pos if c[3] == "in" else p.pos)
		for q in 4: if q != 2: m.players[q].pos = Vector2(-7.0 + q, 3.0 if absf(c[1]) < 5.0 else 8.0)
		m.owner = -1; m.bstate = B.LOOSE; m.ball.pos = BallPlay.hold_point(p); m.last_touch = 0; BallPlay.gain(m, p, "LOOSE"); var now := m.cleared
		m.step(its); var after := m.cleared; m.events.clear()
		its[2].shoot = true; for i in 12: m.step(its)                       # and the ruling decides whether he may shoot
		var refused := m.events.any(func(e: Dictionary) -> bool: return e.type == "REJECTED" and e.why == "CLEAR")
		if now == c[4] and after == c[4] and refused != c[4]: good += 1
		else: bad.append("%s: %s %s refused %s" % [c[0], now, after, refused])
	# carried or passed out: cleared in the very tick in which feet and ball are both out
	var late := 0
	for i in 12:
		var m := live([R(0), R(1)], [R(5), R(3)]); var its := ints(m); var p := m.players[2]; var an := -1.4 + i * 0.25; p.pos = Vector2(sin(an), cos(an)) * 4.0
		for q in 4: if q != 2: m.players[q].pos = Vector2(-6.0 + q, -1.0)
		m.owner = -1; m.bstate = B.LOOSE; m.ball.pos = BallPlay.hold_point(p); BallPlay.gain(m, p, "LOOSE"); its[2].move = Vector2(sin(an), cos(an)); var t_out := -1; var t_clear := -1
		for t in 240:
			m.step(its)
			if m.phase != P.LIVE: break
			if t_out < 0 and Court.beyond_arc(p.pos) > 0.2 and Court.beyond_arc(Court.flat(m.ball.pos)) > 0.0: t_out = t
			if m.cleared: t_clear = t; break
		if t_out < 0 or t_clear - t_out > 1 or t_clear < t_out: late += 1; bad.append("way out %d: out %d cleared %d" % [i, t_out, t_clear])
	# in the basket without clearing: thrown, tipped or shot, it never counts
	var pts := 0; var turned := 0
	for st: int in [B.PASS, B.LOOSE, B.SHOT]:
		var m := live([R(0), R(1)], [R(5), R(4)]); var its := ints(m); m.players[2].pos = Vector2(0, 4); m.owner = -1; m.bstate = B.LOOSE; m.ball.pos = Vector3(0, 1.2, 4); BallPlay.gain(m, m.players[2], "LOOSE"); m.players[2].pos = Vector2(-7, 9)
		m.ball.pos = Vector3(0, 2.3, 4); BallPlay.set_free(m, st, Shooting.launch(m.ball.pos, Vector3(0, Court.HOOP_Y, 0), 4.0))
		if st == B.PASS: m.passing = {"by": 2, "to": 3, "aim": Vector2(0, -1), "T": 200, "kind": 0, "tick": m.tick}
		if st == B.SHOT: m.shot = {"by": 2, "pts": 2, "rim": false, "kind": Act.SHOT, "c": 0.0, "ms": 0.0, "tc": 0, "d": 4.0, "tick": m.tick, "assist": -1, "poss": 0}
		for i in 120:
			m.step(its)
			if m.phase != P.LIVE: break
		if m.phase != P.DEAD or m.next_offense != 0: bad.append("uncleared ball, state %d: phase %d next %d %s" % [st, m.phase, m.next_offense, types(m)])
		pts += m.score[0] + m.score[1]; turned += int(m.phase == P.DEAD and m.next_offense == 0)
	for b: String in bad: print("      ", b)
	ok(good == 18 and late == 0 and pts == 0 and turned == 3, "REQ-CORE-004 clear ball", "%d of 18 places, %d of 12 ways out late, points without clearing %d, ball turned over %d of 3" % [good, late, pts, turned])

## docs/01 §4 and §6, docs/07 §5: every number of the stamina rule, measured from outside.
func _core008() -> void:
	var bad := []; var worst := 0.0; var its: Array; var m: MatchSim; var p: PlayerSim; var checks := 0
	var near := func(name: String, got: float, want: float, tol: float) -> void:
		if absf(got - want) > tol: bad.append("%s: %.4f, formula %.4f" % [name, got, want])
	# rates per second
	for c: Array in [["sprint", 1.0, true, -8.0], ["walk", 0.5, false, 6.0], ["stand", 0.0, false, 10.0]]:
		m = live([R(0)], [R(5)], {"time": 999.0, "shot_clock": false}); its = ints(m); p = m.players[1]; m.players[0].pos = Vector2(-7, 9); p.pos = Vector2(5, -1.0); its[1].move = Vector2(0, c[1]); its[1].sprint = c[2]
		for i in 50: m.step(its)
		p.stamina = 50.0; for i in 30: m.step(its)
		near.call(c[0] + " per second", (p.stamina - 50.0) * 2.0, c[3], 0.02); checks += 1
	m = live([R(0)], [R(5)], {"time": 999.0, "shot_clock": false}); its = ints(m); p = m.players[1]; p.pos = m.players[0].pos + Vector2(0, -1.5); its[1].guard = true
	for i in 10: m.step(its)
	p.stamina = 50.0; for i in 30: m.step(its)
	near.call("hands up per second", (p.stamina - 50.0) * 2.0, -2.0, 0.02); checks += 1
	m.dead("TEST"); while m.phase == P.DEAD and m.phase_t < MatchSim.DEAD_TICKS: p.stamina = 40.0; m.step(its)
	p.stamina = 40.0; m.step(its); near.call("dead ball", p.stamina - 40.0, 15.0, 0.2); checks += 1
	# price of each action, taken once
	var K := Intent.Skill
	for c: Array in [["crossover", K.CROSS, 6.0], ["hesitation", K.HESI, 4.0], ["behind the back", K.BEHIND, 7.0], ["spin", K.SPIN, 10.0], ["step-back", K.STEPBACK, 10.0], ["pump fake", -1, 3.0], ["steal", -2, 8.0], ["block", -3, 12.0], ["cancelled shot", -4, 0.0]]:
		m = live([R(0)], [R(5)], {"time": 999.0, "shot_clock": false}); its = ints(m); var k: int = c[1]; var who := 1 if k in [-2, -3] else 0; p = m.players[who]; m.players[1].pos = Vector2(6, 0)
		if k == -4 or k > 0: dribbling(m, m.players[0], Vector2(0, 7), Vector2.ZERO)
		if k == -4: while not m.db.air or m.db.t < 5: m.step(its)
		p.stamina = 60.0; var paid := 0.0
		for i in 60:
			its[who].skill = k if k > 0 and i == 1 else 0; its[who].shoot = k in [-1, -3, -4] and i >= 1 and i < 5; its[who].pass_ball = k == -2 and i == 1
			var was := p.stamina; m.step(its); if was - p.stamina > 0.5: paid += was - p.stamina + 10.0 / 60.0
		near.call("price of " + c[0], paid, c[2], 0.2); checks += 1
	# what a tired player loses: f = (30 - stamina) / 30
	for st: float in [100.0, 30.0, 15.0, 0.0]:
		var f := clampf((30.0 - st) / 30.0, 0.0, 1.0); var got := []
		for s: float in [100.0, st]:
			m = live([R(0)], [R(5)], {"time": 999.0, "shot_clock": false}); its = ints(m); p = m.players[1]; m.players[0].pos = Vector2(-7, 9); p.pos = Vector2(5, -1.4); p.vel = Vector2.ZERO; its[1].move = Vector2(0, 1); its[1].sprint = true; p.stamina = s; m.step(its); var a := p.vel.length()
			for i in 75: p.stamina = s; m.step(its)
			var v := p.vel.length(); p.stamina = s; p.jump(0.6); var h := p.vy * p.vy
			m = live([R(0)], [R(5)], {}, 9); p = m.players[0]; m.players[1].pos = Vector2(6, 0); p.pos = Vector2(0, 5); p.vel = Vector2.ZERO; p.balance = 1.0; p.stamina = s; p.act = Act.SHOT; p.info = {"feet": p.pos}; m.ball.pos = Vector3(0, 2.3, 4.8); m.rng.seed = 77; BallPlay.release_shot(m, p, 0.0)
			var b := m.ball; var t := (b.vel.y + sqrt(b.vel.y * b.vel.y - 2.0 * Court.G * (Court.HOOP_Y - b.pos.y))) / Court.G; got.append([a, v, h, Vector2(b.pos.x + b.vel.x * t, b.pos.z + b.vel.z * t).length()])
		for i in 4: var want: float = [1.0 - 0.15 * f, 1.0 - 0.06 * f, 1.0 - 0.15 * f, 1.0 + 0.35 * f][i]; var q: float = got[1][i] / got[0][i]; worst = maxf(worst, absf(q - want)); checks += 1; near.call("%s at stamina %d" % [["acceleration", "top speed", "jump height", "shot error"][i], int(st)], q, want, 0.005)
	# at zero he still does everything he is asked; a move he cannot pay for is refused aloud
	var dead_ := []
	for c: Array in [["move", 0], ["shoot", 0], ["pass", 0], ["steal", 1], ["block", 1], ["crossover", 0]]:
		m = live([R(0), R(1)], [R(5), R(4)], {"time": 999.0, "shot_clock": false}); its = ints(m); var w: int = c[1] * 2; p = m.players[w]; p.stamina = 0.0; m.players[3 - w].pos = Vector2(6, 0); var x := p.pos
		if c[0] == "crossover": dribbling(m, p, p.pos, Vector2.ZERO)
		its[w].move = Vector2(0, -1) if c[0] == "move" else Vector2.ZERO; its[w].shoot = c[0] in ["shoot", "block"]; its[w].pass_ball = c[0] in ["pass", "steal"]; its[w].skill = K.CROSS if c[0] == "crossover" else 0; m.events.clear(); m.step(its)
		var yes := p.vel.length() > 0.05 if c[0] == "move" else m.events.any(func(e: Dictionary) -> bool: return e.who == w and (e.type in ["STARTED", "QUEUED"] or e.type == "REJECTED" and e.why == "TIRED"))
		its[w].clear(); for i in 120: p.stamina = 0.0; m.step(its)
		its[w].move = Vector2(1, 0); x = p.pos; for i in 20: p.stamina = 0.0; m.step(its)
		checks += 1; if not yes or m.phase == P.LIVE and not m.dribble_used and p.pos.distance_to(x) < 0.05: dead_.append(c[0])
	for b: String in bad: print("      ", b)
	ok(bad.is_empty() and dead_.is_empty(), "REQ-CORE-008 stamina follows its formula", "%d checks, %d off, worst factor error %.4f, no answer at zero stamina: %s" % [checks, bad.size(), worst, dead_])

## Arrows of the diagram in docs/07 §4 (state names of the game).
const ARROWS := ["DEAD>HELD", "HELD>DRIBBLE", "DRIBBLE>HELD", "HELD>PASS", "DRIBBLE>PASS", "HELD>SHOT", "DRIBBLE>LOOSE", "HELD>LOOSE", "PASS>HELD", "PASS>LOOSE", "SHOT>BLOCKED", "BLOCKED>LOOSE", "SHOT>HELD", "SHOT>LOOSE", "SHOT>OUT", "SHOT>DEAD", "BLOCKED>DEAD", "REBOUND>DEAD", "SHOT>SCORING", "SHOT>REBOUND", "REBOUND>SCORING", "REBOUND>HELD", "REBOUND>LOOSE", "LOOSE>HELD", "LOOSE>SCORING", "LOOSE>OUT", "PASS>OUT", "REBOUND>OUT", "SCORING>DEAD", "OUT>DEAD"]
## Several arrows inside one tick, and whistles: a release met by a hand, a stolen dribble, a shot clock or a line crossed with the ball in the hands, a pass that drops in, a tip that ends the play.
const JOINED := ["HELD>BLOCKED", "HELD>DEAD", "DRIBBLE>DEAD", "HELD>OUT", "DRIBBLE>OUT", "PASS>SCORING", "PASS>DEAD", "LOOSE>DEAD", "HELD>REBOUND", "HELD>SCORING", "BLOCKED>HELD", "BLOCKED>SCORING", "BLOCKED>OUT"]
var seen := {}
func watch(m: MatchSim, its: Array) -> void:
	var a := m.bstate; var e0 := m.events.size(); m.step(its)
	if m.bstate == B.DEAD and m.events.slice(e0).any(func(e: Dictionary) -> bool: return e.type == "BLOCK"): seen["BLOCKED>DEAD"] = seen.get("BLOCKED>DEAD", 0) + 1      # both arrows in one tick
	if a != m.bstate: var k := "%s>%s" % [B.keys()[a], B.keys()[m.bstate]]; seen[k] = seen.get(k, 0) + 1

func _phys004() -> void:
	var passes := 0; var wrong := {}; var open := 0; var got := 0; var t0 := Time.get_ticks_msec(); var claims := 0
	for part in 2:                                          # 25,000 to open men, 25,000 with three defenders in the way
		var want := (6250 if share else 25000) * (part + 1); var sd := share * 1000
		while passes < want:
			sd += 1; var m := MatchSim.new(); m.setup([R(sd % 6), R((sd + 1) % 6), R((sd + 2) % 6)], [R((sd + 3) % 6), R((sd + 4) % 6), R((sd + 5) % 6)], sd, {"time": 1e9, "target": 0, "shot_clock": false}); var its := ints(m); var r := RandomNumberGenerator.new(); r.seed = sd
			var owner := m.owner; var poss := m.possession; var last := -1; var last_t := -999; var from := -1
			while passes < want and m.tick < 60000:
				for i in 6:
					var p := m.players[i]; var it: Intent = its[i]; it.pass_ball = false
					if part == 0 and p.team != m.offense: p.pos = Vector2(-8.4 + (i % 3) * 0.7, -2.2); p.vel = Vector2.ZERO; it.clear(); continue
					if m.tick % 40 == i: it.move = Vector2.ZERO if p.team == m.offense and part == 0 else Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)).limit_length(0.7)
					var off := p.pos - Vector2(0, 5); if off.length() > 4.0: it.move = -off.normalized() * 0.5
					if m.owner == i: it.move = Vector2.ZERO; it.pass_ball = m.tick % 2 == 0 and p.act == Act.NONE; it.pass_to = m.mates(p)[r.randi() % 2].id; it.pass_kind = r.randi() % 3 if part else 0
				watch(m, its); var held := m.bstate in [B.HELD, B.DRIBBLE]
				if m.phase == P.LIVE:
					if held != (m.owner >= 0): wrong["state and owner disagree"] = 1
					if m.owner != owner and m.owner >= 0 and m.possession != poss + 1: wrong["possession number %d to %d" % [poss, m.possession]] = 1
					if m.owner == owner and m.possession != poss: wrong["possession number moves alone"] = 1
					if m.owner >= 0 and m.owner == last and m.tick - last_t < 15 and owner < 0: wrong["passer takes his own pass"] = 1
				var n := 0
				for e in m.events:
					match e.type:
						"PASS": passes += 1; open += int(part == 0); last = e.who; last_t = m.tick; from = e.who
						"CATCH": n += 1; got += int(part == 0 and e.from == from)
						"GAIN", "DEFLECT": n += 1
				claims += n; if n > 1: wrong["%d claims in one tick" % n] = 1
				if m.owner >= 0 and m.players.filter(func(p: PlayerSim) -> bool: return m.owner == p.id).size() != 1: wrong["owners"] = 1
				m.events.clear(); owner = m.owner; poss = m.possession
	ok(passes >= (12500 if share else 50000) and wrong.is_empty() and got >= open * 0.97, "REQ-PHYS-004 %s handovers, one owner" % ("12,500 of 50,000" if share else "50,000"), "%d passes, %d claims, broken rules %s, open men caught %d of %d = %.2f%%, %.0f s" % [passes, claims, wrong.keys(), got, open, 100.0 * got / open, (Time.get_ticks_msec() - t0) / 1000.0])
	if share > 1:                                           # the arrows are counted once, but a forbidden one fails everywhere
		var odd := seen.keys().filter(func(k: String) -> bool: return not k in ARROWS and not k in JOINED); ok(odd.is_empty(), "REQ-PHYS-004 no forbidden state change", str(odd)); return
	for sd in 40:                                           # every arrow of the diagram, in real play
		var m := MatchSim.new(); var ai := AIDirector.new(); m.setup([R(sd % 6), R((sd + 2) % 6), R((sd + 4) % 6)], [R((sd + 1) % 6), R((sd + 3) % 6), R((sd + 5) % 6)], 700 + sd, {"target": 21, "time": 120.0}); ai.setup(m, [sd % 5, 1, 2, 3, 4, sd % 5], sd); var its := ints(m)
		while m.phase != P.OVER and m.tick < 40000: ai.think(m, its); watch(m, its); m.events.clear()
	_rare()
	var missing := ARROWS.filter(func(k: String) -> bool: return not seen.has(k)); var illegal := seen.keys().filter(func(k: String) -> bool: return not k in ARROWS and not k in JOINED)
	print("      seen ", seen)
	# the game gathers the ball first (DRIBBLE>HELD>PASS), so the pass straight off the dribble of the diagram does not exist
	gap(missing.is_empty() and illegal.is_empty(), missing != ["DRIBBLE>PASS"] or not illegal.is_empty(), "REQ-PHYS-004 state changes", "%d of %d arrows of the diagram seen, missing %s, not allowed %s" % [ARROWS.size() - missing.size(), ARROWS.size(), missing, illegal])
## Arrows that real play shows only once in many matches.
func _rare() -> void:
	var fly := func(from: Vector3, v: Vector3, sc: float, st: int) -> void:
		var m := live([R(0)], [R(5)]); var its := ints(m); m.players[0].pos = Vector2(-6, 8); m.players[1].pos = Vector2(-6, 6); _free(m, 0, from, v, 2); m.bstate = st; m.shot_clock = sc
		if st == B.LOOSE: m.shot = {}
		for i in 200:
			watch(m, its)
			if m.phase == P.CHECK: break
	fly.call(Vector3(6, 1.5, 4), Vector3(9, 0, 0), 9.0, B.SHOT); fly.call(Vector3(0, 2.3, 4), Vector3(0, 2, 1), 0.1, B.SHOT); var sw := _course("swish", 2); fly.call(sw[0], sw[1], 9.0, B.LOOSE); fly.call(Vector3(6, 1.5, 4), Vector3(9, 0, 0), 9.0, B.REBOUND)
	if true:                                                # a real pass to a man by the line who slips: nobody touches it and it leaves the court
		var m := live([R(0), R(1)], [R(4), R(5)]); var its := ints(m); m.players[0].pos = Vector2(2.0, 5.0); m.players[1].pos = Vector2(7.0, 5.0); m.players[2].pos = Vector2(-6, 8); m.players[3].pos = Vector2(-6, 6); BallPlay.give(m, m.players[0]); m.players[0].info = {"to": 1, "kind": 0}; m.ball.pos = Vector3(2.2, 1.6, 5.0)
		BallPlay.release_pass(m, m.players[0]); m.players[1].pos = Vector2(6.2, 7.6); m.players[1].start(Act.STUMBLE); m.players[1].act_len = 90
		for i in 90:
			watch(m, its)
			if m.phase != P.LIVE: break
	for sc: float in [0.1, 9.0]:                            # a block after the shot clock, and one before it
		var m := live([R(0)], [R(5)]); var its := ints(m); m.players[0].pos = Vector2(0, 5); _free(m, 0, Vector3(0, 2.4, 4.6), Vector3(0, 6, -3), 2); m.shot_clock = 0.01 if sc < 1.0 else sc; for i in 5: watch(m, its)
		hand_at(m, 1, ahead(m)); for i in 4: watch(m, its)

## A shot in the air, from a given place with a given velocity.
func _free(m: MatchSim, by: int, from: Vector3, v: Vector3, pts: int) -> void:
	m.owner = -1; m.ball.pos = from; m.last_touch = by; BallPlay.set_free(m, B.SHOT, v); m.ball.rot = Shooting.back(v)          # spun like every shot (CR-035)
	m.shot = {"by": by, "pts": pts, "rim": false, "kind": Act.SHOT, "c": 0.0, "ms": 0.0, "tc": 1, "d": 5.0, "tick": m.tick, "assist": -1, "poss": m.possession}
## Where the ball will be after k quarters of a tick.
func ahead(m: MatchSim, k := 4) -> Vector3:
	var b := BallSolver.new(); b.pos = m.ball.pos; b.vel = m.ball.vel; b.rot = m.ball.rot
	for i in k: b.step(Court.TICK / 4)
	return b.pos
## Holds the blocking hand of player i at a point during the next tick.
func hand_at(m: MatchSim, i: int, at: Vector3, off := Vector3.ZERO) -> void:
	var p := m.players[i]; at += off; p.act = Act.BLOCK; p.t = 6; p.act_len = 42; p.info = {}; p.air = true; p.vel = Vector2.ZERO; p.vy = 0.5 * Court.G * Court.TICK; p.y = at.y - p.reach
	var away := Court.flat(at).normalized() if Court.flat(at).length() > 0.3 else Vector2(0, 1); p.pos = Court.flat(at) + away * 0.28; p.face = Court.yaw(-away)
func hand_down(m: MatchSim, i: int) -> void: var p := m.players[i]; p.finish(); p.air = false; p.y = 0.0; p.pos = Vector2(-7, 8)

func _phys005() -> void:
	var g := {"dribble": [], "shot": [], "lay-up": [], "dunk": [], "pass": [], "knocked loose": []}; var touched := 0
	for sd in 16:
		var m := MatchSim.new(); var ai := AIDirector.new(); m.setup([R(sd % 6), R((sd + 2) % 6), R((sd + 3) % 6)], [R((sd + 1) % 6), R((sd + 4) % 6), R((sd + 5) % 6)], 300 + sd, {"target": 21}); ai.setup(m, [3, 3, 3, 3, 3, 3], sd); var its := ints(m)
		while m.phase != P.OVER and m.tick < 40000: ai.think(m, its); touched += _gap_tick(m, its, g)
	for i in 120:                                           # open lay-ups and dunks on top, to have enough of each
		var who: int = [3, 4, 5, 2][i % 4]; var m := live([R(who) if i % 2 else with(who, {"dunk": 40})], [R(1)], {}, i); var its := ints(m); var an := -1.1 + (i % 12) * 0.2; m.players[1].pos = Vector2(-7, 9); m.cleared = true; dribbling(m, m.players[0], Vector2(sin(an), cos(an)) * 4.2, -Vector2(sin(an), cos(an)) * 3.0)
		for t in 110: its[0].move = to_hoop(m.players[0]); its[0].sprint = true; its[0].shoot = m.players[0].pos.length() < 3.0; touched += _gap_tick(m, its, g)
	var info := ""; var good := true
	for k: String in g: var n: int = g[k].size(); var p99 := pct(g[k], 0.99); var top := pct(g[k], 1.0); good = good and n >= 40 and p99 <= 0.02 and top <= 0.04 or k == "knocked loose" and p99 <= 0.02 and top <= 0.04 and n > 0; info += "%s n %d P99 %.2f max %.2f cm; " % [k, n, p99 * 100.0, top * 100.0]
	ok(good, "REQ-PHYS-005 release gap", info + "%d more hit something in the same tick" % touched)
## One tick; notes how far the free ball started from where the hands had it. Returns 1 when a contact in that tick hides it.
func _gap_tick(m: MatchSim, its: Array, g: Dictionary) -> int:
	var at := m.ball.pos; var own := m.owner; var air: bool = m.db.get("air", false); var body := m.players[own].pos if own >= 0 else Vector2.ZERO; var fw := m.players[own].fwd() if own >= 0 else Vector2.ZERO; var rt := m.players[own].right() if own >= 0 else Vector2.ZERO; var hidden := 0
	m.step(its); var dt := Court.TICK
	if m.phase == P.LIVE:
		if own >= 0 and m.owner == own and m.bstate == B.DRIBBLE and m.db.air and not air: pass
		elif own >= 0 and m.owner == own and m.bstate == B.DRIBBLE and air and m.db.air and m.db.t == 1:      # first tick of the dribble's flight, seen from the player
			var loc := Court.flat(at) - body; var f: Vector2 = m.db.from; g.dribble.append(Vector3(loc.dot(rt) - f.x, m.ball.pos.y + m.db.down * dt + 0.5 * Court.G * dt * dt - at.y, loc.dot(fw) - f.y).length())
		elif own >= 0 and m.owner < 0 and m.bstate in [B.PASS, B.SHOT, B.LOOSE]:
			var s := m.ball.pos - m.ball.vel * dt; s.y -= 0.5 * Court.G * dt * dt
			var k: String = "pass" if m.bstate == B.PASS else ("knocked loose" if m.bstate == B.LOOSE else {Act.DUNK: "dunk", Act.LAYUP: "lay-up"}.get(m.shot.kind, "shot"))
			if m.events.any(func(e: Dictionary) -> bool: return e.type in ["BOUNCE", "RIM", "BOARD", "FENCE", "DEFLECT", "BLOCK"] and (e.type != "BLOCK" or k != "knocked loose")): hidden = 1
			else:
				g[k].append(s.distance_to(at)); if s.distance_to(at) > 0.02: print("      gap %s %.3f %s vel %s at %s" % [k, s.distance_to(at), types(m), m.ball.vel, at])
	m.events.clear(); return hidden

## Flights with a known course: swish, in off the rim, off the board, rim out, board only, nothing at all.
func _course(kind: String, pts: int) -> Array:
	var from := Vector3(0, 2.3, 6.9 if pts == 3 else 4.6)
	for i in 400:
		var tg := Vector3(0, Court.HOOP_Y, 0)
		match kind:
			"rim in": tg.z = -0.05 - i * 0.001
			"rim out": tg.x = 0.18 + i * 0.001
			"bank": from = Vector3(1.2, 2.3, 2.4); tg = Vector3(-0.1 + i * 0.002, Court.HOOP_Y + 0.35, -0.35)
			"board only": tg = Vector3(0.65, 3.6, -0.3 - i * 0.002)
			"air": tg = Vector3(0.75, Court.HOOP_Y, 0.6)
		var v := Shooting.launch(from, tg, 6.0 if kind == "bank" else 4.0); var b := BallSolver.new(); b.pos = from; b.vel = v; b.rot = Shooting.back(v); b.gate.reset(from)
		for t in 240:
			b.step(1.0 / 240.0 * 4.0 / 4.0)
			if b.gate.scored or b.hit_floor: break
		for t in 400: if not b.gate.scored and not b.hit_floor: b.step(1.0 / 240.0)
		if {"swish": b.gate.scored and not b.hit_rim and not b.hit_board, "rim in": b.gate.scored and b.hit_rim and not b.hit_board, "rim out": not b.gate.scored and b.hit_rim, "bank": b.gate.scored and b.hit_board and not b.hit_rim, "board only": not b.gate.scored and b.hit_board and not b.hit_rim, "air": not b.gate.scored and not b.hit_rim and not b.hit_board}[kind]: return [from, v]
	print("      no course for ", kind); return [from, Vector3.ZERO]

const SCK := 0.2 - 1e-4
## docs/07 §4 and the cases of docs/evidence/phase0-r2/calc/rules.py, on the real simulation. Each runs with the two teams swapped and on odd and even ticks: who comes first in a list must not matter.
func _phys008() -> void:
	# name, course, points, shot clock, game clock, hand, expected [points, violation, match over, blocks, goaltends]
	var C := [
		["shot clock in flight, swish 2", "swish", 2, SCK, 99.0, "", [2, 0, 0, 0, 0]], ["shot clock in flight, swish 3", "swish", 3, SCK, 99.0, "", [3, 0, 0, 0, 0]],
		["shot clock in flight, in off the rim", "rim in", 3, SCK, 99.0, "", [3, 0, 0, 0, 0]], ["shot clock in flight, in off the board", "bank", 2, SCK, 99.0, "", [2, 0, 0, 0, 0]],
		["shot clock in flight, air ball", "air", 3, SCK, 99.0, "", [0, 1, 0, 0, 0]], ["shot clock in flight, rim, no basket: play on", "rim out", 3, SCK, 99.0, "", [0, 0, 0, 0, 0]],
		["shot clock in flight, board only", "board only", 2, SCK, 99.0, "", [0, 1, 0, 0, 0]], ["shot clock, then blocked", "swish", 2, 0.03, 99.0, "block3", [0, 1, 0, 1, 0]],
		["shot clock, then goaltending", "swish", 3, SCK, 99.0, "goaltend", [3, 0, 0, 0, 1]], ["horn in flight, swish", "swish", 3, 9.0, SCK, "", [3, 0, 1, 0, 0]],
		["horn in flight, in off the rim", "rim in", 3, 9.0, SCK, "", [3, 0, 1, 0, 0]], ["horn in flight, air ball", "air", 3, 9.0, SCK, "", [0, 0, 1, 0, 0]], ["horn in flight, rim out", "rim out", 3, 9.0, SCK, "", [0, 0, 1, 0, 0]],
		["horn, then blocked", "swish", 2, 9.0, 0.03, "block3", [0, 0, 1, 1, 0]], ["horn, then goaltending", "swish", 2, 9.0, SCK, "goaltend", [2, 0, 1, 0, 1]],
		["both clocks, swish", "swish", 3, SCK, SCK, "", [3, 0, 1, 0, 0]], ["both clocks, in off the rim", "rim in", 3, SCK, SCK, "", [3, 0, 1, 0, 0]], ["both clocks, air ball: no second ruling", "air", 3, SCK, SCK, "", [0, 0, 1, 0, 0]],
		["both clocks, then blocked: no second ruling", "swish", 2, 0.03, 0.03, "block3", [0, 0, 1, 1, 0]], ["shot clock runs out after the rim: ignored", "rim out", 2, 1.4, 99.0, "", [0, 0, 0, 0, 0]],
		["legal block on the way up", "swish", 2, 9.0, 99.0, "block1", [0, 0, 0, 1, 0]], ["goaltending on the way down", "swish", 2, 9.0, 99.0, "goaltend", [2, 0, 0, 0, 1]], ["goaltending on a three", "swish", 3, 9.0, 99.0, "goaltend", [3, 0, 0, 0, 1]],
		["hand and ring in the same tick: one basket", "swish", 3, 9.0, 99.0, "same", [3, 0, 0, 0, -1]], ["clock, hand and ring in the same tick", "swish", 3, 1.0, 99.0, "same clock", [3, 0, 0, 0, -1]],
		["falling short: a hand is no goaltending", "air", 2, 9.0, 99.0, "goaltend", [0, 0, 0, 0, 0]], ["hand first, rim later in the same tick", "", 2, 9.0, 99.0, "before rim", [0, 0, 0, 1, 0]], ["rim first, hand after it", "", 2, 9.0, 99.0, "after rim", [0, 0, 0, 0, 0]]]
	var good := 0; var runs := 0; var bad := []
	for c: Array in C:
		var res := []
		for perm in 4:
			var sh := perm / 2; var m := live([R(3)], [R(3)], {"first": sh, "human": sh, "target": 0, "time": 99.0}, 11); var its := ints(m); var de := 1 - sh
			if m.tick % 2 != perm % 2: m.step(its)
			m.score = [30, 30]; m.score[de] = 40; m.players[sh].pos = Vector2(-7, 9); hand_down(m, de); m.events.clear()
			var fl := _course(c[1], c[2]) if c[1] != "" else [Vector3(0, 2.75, 0.75), Vector3(0, 2.0, -3.4)]
			_free(m, sh, fl[0], fl[1], c[2]); m.shot_clock = c[3]; m.clock = c[4]; var blocks := 0; var gt := 0; var viol := 0; var stop := false; var hands := false
			for t in 200:
				var h: String = c[5]; var nx := ahead(m); var put := false
				if m.bstate == B.SHOT and not hands:
					var b := BallSolver.new(); b.pos = m.ball.pos; b.vel = m.ball.vel; b.rot = m.ball.rot; b.gate.reset(b.pos); b.gate.armed = m.ball.gate.armed; b.gate.inside = m.ball.gate.inside; b.gate.above = m.ball.gate.above; var rim_at := 9
					for k in 4: b.step(Court.TICK / 4); if b.hit_rim and rim_at == 9: rim_at = k
					match h:
						"block1": put = t == 5
						"block3": put = t == 3
						"goaltend": put = m.ball.vel.y < -2.0 and nx.y > 3.3 and nx.y < 3.75
						"same", "same clock": put = b.gate.scored; if put and h == "same clock": m.shot_clock = Court.TICK - 1e-4; if put: nx = b.pos
						"before rim": put = rim_at >= 1 and rim_at < 4; nx = ahead(m, 1)
				if h == "after rim" and m.bstate == B.REBOUND and not hands: put = true
				if put: hand_at(m, de, nx); hands = true
				m.step(its); if hands: hand_down(m, de)
				for e in m.events: blocks += int(e.type == "BLOCK"); gt += int(e.type == "GOALTEND"); viol += int(e.type == "VIOLATION")
				m.events.clear()
				if m.phase != P.LIVE or m.owner >= 0: break
			var need_hand: bool = c[5] != ""
			res.append([m.score[sh] - 30, viol, int(m.phase == P.OVER), blocks, gt, int(hands == need_hand), m.score[de] - 40])
		var w: Array = c[6]; var fine := true
		for q: Array in res: runs += 1; fine = fine and q[0] == w[0] and q[1] == w[1] and q[2] == w[2] and q[3] == w[3] and (w[4] < 0 or q[4] == w[4]) and q[5] == 1 and q[6] == 0
		good += int(fine); if not fine: bad.append("%s: expected %s got %s" % [c[0], w, res])
	# with real players: release against the clocks, a block, a steal and a dunk block, one tick before, in and after
	var more := _live_cases(); for k: Array in more: runs += k[2]; good += int(k[1]); if not k[1]: bad.append("%s: %s" % [k[0], k[3]])
	for b: String in bad: print("      ", b)
	ok(bad.is_empty(), "REQ-PHYS-008 block, steal, goaltending", "%d of %d cases right in every order, %d runs" % [good, C.size() + more.size(), runs])

## A real jump shot; returns the match just before the tick in which the ball is let go.
func _before_release(perm: int, a := {}, b := {}) -> Array:
	var sh := perm / 2; var home := with(3, a if sh == 0 else b); var away := with(3, b if sh == 0 else a); var n := 0; var out := []
	for go in 2:                                            # first run finds the tick, second stops in front of it
		var m := live([home], [away], {"first": sh, "human": sh, "target": 0, "time": 99.0}, 11); var its := ints(m); if m.tick % 2 != perm % 2: m.step(its)
		m.score = [30, 30]; m.score[1 - sh] = 40; m.players[1 - sh].pos = Vector2(-7, 8); m.players[sh].pos = Vector2(0, 5); m.ball.pos = BallPlay.hold_point(m.players[sh]); m.events.clear(); var t := 0
		while t < 80:
			its[sh].shoot = t >= 1 and t < 26
			if go == 1 and t == n: break
			m.step(its); t += 1
			if has_ev(m, "SHOT"): n = t - 1; break
		out = [m, its, sh]
	return out
func _live_cases() -> Array:
	var L := []
	for c: Array in [["shot clock at the moment of release: too late", 0, "shot", [1, 0]], ["shot clock one tick after the release: in time", 1, "shot", [0, 0]], ["horn at the moment of release: too late", 0, "game", [0, 1]], ["horn one tick after the release: in time", 1, "game", [0, 0]], ["both clocks with the ball in the hands: the horn counts", 0, "both", [0, 1]]]:
		var res := []; var fine := true
		for perm in 4:
			var x := _before_release(perm); var m: MatchSim = x[0]; var its: Array = x[1]; var k: int = c[1]
			if k == 0:                                      # the clock reaches zero at the end of the tick before
				var y := _before_release(perm); m = y[0]; its = y[1]; m.shot_clock = 0.0 if c[2] != "game" else 9.0; m.clock = 0.0 if c[2] != "shot" else 99.0; m._clocks(); if c[2] != "game" and m.phase == P.LIVE: m.shot_clock = 1e-6; m._clocks()
			else: m.shot_clock = Court.TICK - 1e-4 if c[2] == "shot" else 9.0; m.clock = Court.TICK - 1e-4 if c[2] == "game" else 99.0
			if m.phase == P.LIVE: m.step(its)
			var shot := has_ev(m, "SHOT"); var r := [types(m).count("VIOLATION"), int(m.phase == P.OVER), int(shot)]; res.append(r); fine = fine and r[0] == c[3][0] and r[1] == c[3][1] and shot == (k == 1)
		L.append([c[0], fine, 4, str(res)])
	var rb := []; var fb := true
	for perm in 4:
		var x := _before_release(perm); var m: MatchSim = x[0]; hand_at(m, 1 - x[2], m.ball.pos); m.players[x[2]].info["clean"] = true; m.step(x[1]); m.step(x[1]); var r := [types(m).count("BLOCK"), m.stats[1 - x[2]].blk, m.shot.is_empty(), m.stats[x[2]].fga]; rb.append(r); fb = fb and r == [1, 1, true, 1]
	L.append(["release and block in the same tick: blocked, one attempt", fb, 4, str(rb)])
	var rel := 0; var stl := 0; var other := 0                # the thief's hand arrives in the tick of the release, or five ticks sooner
	for early in 2:
		for perm in 4:
			for sd in 30:
				var o := perm / 2; var a := with(3, {"handle": 25}); var z := with(3, {"steal": 99}); var m := live([a, R(3)] if o == 0 else [z, z], [z, z] if o == 0 else [a, R(3)], {"first": o, "human": o * 2, "target": 0}, 11); var its := ints(m); if m.tick % 2 != perm % 2: m.step(its)
				for q in 4: m.players[q].pos = Vector2(-7.0, 2.0 + q * 1.5)
				var me := m.players[o * 2]; var th := m.players[(1 - o) * 2]; me.pos = Vector2(0, 5); me.face = Court.yaw(-me.pos); m.players[o * 2 + 1].pos = Vector2(4, 5); m.ball.pos = BallPlay.hold_point(me); m.rng.seed = sd      # a pass: a shot is let go above the reach of a thief
				me.start(Act.PASS, {"to": o * 2 + 1, "kind": 0}); me.t = 6 - early * 3; me.face = Court.yaw(m.players[o * 2 + 1].pos - me.pos); m.ball.pos = BallPlay.hold_point(me)
				th.pos = me.pos + me.fwd() * 0.75; th.face = Court.yaw(me.pos - th.pos); th.start(Act.STEAL); th.t = 6; m.events.clear(); m.step(its)
				if early: stl += int(has_ev(m, "STEAL"))
				else: rel += int(has_ev(m, "PASS") and not has_ev(m, "STEAL")); other += int(has_ev(m, "STEAL"))
	L.append(["release and steal in the same tick: the release stands; sooner, the steal does", rel == 120 and other == 0 and stl > 20, 240, "released %d of 120, stolen anyway %d, stolen when sooner %d of 120" % [rel, other, stl]])
	for c: Array in [["dunk met one tick before it is let go: loose ball", 1, [0, 1]], ["dunk met in the tick it is let go: it counts", 0, [2, 0]]]:
		var res := []; var fine := true
		for perm in 4:
			var sh := perm / 2; var du := with(5, {"dunk": 62, "strength": 30, "vertical": 95}); var bl := with(5, {"block": 99, "strength": 99}); var m := live([du if sh == 0 else bl], [bl if sh == 0 else du], {"first": sh, "human": sh, "target": 0}, 11); var its := ints(m); if m.tick % 2 != perm % 2: m.step(its)
			m.players[1 - sh].pos = Vector2(-7, 8); dribbling(m, m.players[sh], Vector2(0, 4.0), Vector2(0, -4)); m.events.clear(); var p := m.players[sh]; var hit := false; var loose := false
			for t in 160:
				its[sh].move = to_hoop(p); its[sh].sprint = true; its[sh].shoot = p.pos.length() < 3.0
				if not hit and p.act == Act.DUNK and p.t == p.info.slam - c[1]: hit = true; p.info["clean"] = true; hand_at(m, 1 - sh, m.ball.pos)
				m.step(its); if hit: hand_down(m, 1 - sh); loose = loose or m.bstate == B.LOOSE
				if hit and (m.phase != P.LIVE or m.owner >= 0): break
			var r := [m.score[sh], types(m).count("BLOCK")]; res.append(r + [hit, loose]); fine = fine and hit and r == c[2] and loose == (c[1] == 1)
		L.append([c[0], fine, 4, str(res)])
	for c: Array in [["receiver reaches the pass first in the tick", 0.03, 0.12, "CATCH"], ["defender reaches it first in the same tick", 0.12, 0.03, "GAIN"], ["both at the same moment: the defender's hand", 0.07, 0.07, "GAIN"]]:
		var res := []; var fine := true
		for perm in 4:
			var o := perm / 2; var m := live([R(3), R(3)], [R(3), R(3)], {"first": o, "human": o * 2, "target": 0}, 11); var its := ints(m); if m.tick % 2 != perm % 2: m.step(its)
			for q in 4: m.players[q].pos = Vector2(-7, 2.0 + q * 1.5)
			var by := o * 2; var to := by + 1; var de := (1 - o) * 2; var x0 := 1.0; m.owner = -1; m.ball.pos = Vector3(x0, 1.4, 5); BallPlay.set_free(m, B.PASS, Vector3(11.4, 0.1, 0)); m.free_age = 8; m.last_touch = by; m.passing = {"by": by, "to": to, "aim": Vector2(3, 5), "T": 20, "kind": 0, "tick": m.tick}
			m.players[to].pos = Vector2(x0 + c[1] + 0.62, 5); m.players[de].pos = Vector2(x0 + c[2] + 0.36 * 0.8, 5 - 0.36 * 0.6); for q: int in [to, de]: m.players[q].vel = Vector2.ZERO
			its[de].alert = false; m.events.clear(); var was: Vector2 = m.players[de].pos; m._separate(); m.players[to].pos = Vector2(x0 + c[1] + 0.62, 5); m.players[de].pos = was; BallPlay.update(m)
			var got := "CATCH" if has_ev(m, "CATCH") else ("GAIN" if has_ev(m, "GAIN") or has_ev(m, "DEFLECT") else "none"); res.append(got); fine = fine and got == c[3]
		L.append([c[0], fine, 4, str(res)])
	# after a block: BLOCKED for one tick, then loose, then anyone's; if it drops in it is two points for the attack
	var rp := []; var fp := true
	for perm in 4:
		var sh := perm / 2; var m := live([R(3)], [R(3)], {"first": sh, "human": sh, "target": 0}, 11); var its := ints(m); if m.tick % 2 != perm % 2: m.step(its)
		m.players[sh].pos = Vector2(-7, 9); var fl := _course("swish", 3); _free(m, sh, fl[0], fl[1], 3); var path := []
		for t in 40:
			if t == 4: hand_at(m, 1 - sh, ahead(m))
			m.step(its); if t == 4: hand_down(m, 1 - sh)
			if path.is_empty() or path[-1] != m.bstate: path.append(m.bstate)
			if t == 9: m.players[sh].pos = Court.flat(m.ball.pos); m.ball.vel *= 0.2
			if m.owner >= 0: break
		var p2 := path == [B.SHOT, B.BLOCKED, B.LOOSE, B.HELD]
		m = live([R(3)], [R(3)], {"first": sh, "human": sh, "target": 0}, 11); m.players[sh].pos = Vector2(-7, 9); hand_down(m, 1 - sh); _free(m, sh, fl[0], fl[1], 3); for k in 4: m.step(its)
		hand_at(m, 1 - sh, ahead(m)); m.step(its); hand_down(m, 1 - sh); m.ball.vel = Shooting.launch(m.ball.pos, Vector3(0, Court.HOOP_Y, 0), 4.0)
		for t in 120:
			m.step(its); if m.phase != P.LIVE: break
		rp.append([path, m.score]); fp = fp and p2 and m.score[sh] == 2 and m.score[1 - sh] == 0
	L.append(["blocked, loose, caught; and a blocked ball that drops in", fp, 8, str(rp)])
	return L

func _phys009() -> void:
	var pen := []; var idle := 0.0; var idle_n := 0; var fast := 0
	for sd in 16:
		var m := MatchSim.new(); var ai := AIDirector.new(); m.setup([R(sd % 6), R((sd + 2) % 6), R((sd + 3) % 6)], [R((sd + 1) % 6), R((sd + 4) % 6), R((sd + 5) % 6)], 50 + sd); ai.setup(m, [3, 3, 3, 3, 3, 3], sd); var its := ints(m)
		while m.phase != P.OVER and m.tick < 40000:
			ai.think(m, its); m.step(its); m.events.clear(); if m.phase == P.LIVE: _overlap(m, pen)
	var play := pct(pen, 0.95); var n_play := pen.size(); var play_top := pct(pen, 1.0)
	# a man who stands still is run into by every other, from every side; two at once; three squeezed on the side line
	var push := 0.0; var who := ""; var squeeze := []
	for a in 6:
		for b in 6:
			for c: int in [0, 1, 2]:
				if a == b: continue
				var m := live([R(a), R((a + 1) % 6)], [R(b), R((b + 1) % 6)], {"time": 999.0, "shot_clock": false}); var its := ints(m); var s := m.players[2]; m.players[1].pos = Vector2(-7, 9); m.players[3].pos = Vector2(-7, 7); s.vel = Vector2.ZERO
				var an := (a * 7 + b) * 0.9; s.pos = Vector2(0, 5) if c < 2 else Vector2(8.3, 5); var dir := Vector2(cos(an), sin(an)) if c < 2 else Vector2(-1, 0.15).normalized(); m.players[0].pos = s.pos + dir * 3.0; m.players[0].vel = Vector2.ZERO; m.ball.pos = BallPlay.hold_point(m.players[0])
				if c > 0: m.players[1].pos = s.pos + dir.rotated(0.5) * 3.0; m.players[1].vel = Vector2.ZERO
				for t in 90:
					for q in 2: its[q].move = (s.pos - m.players[q].pos).normalized() if q == 0 or c > 0 else Vector2.ZERO; its[q].sprint = true
					var was := s.pos; m.step(its); if m.phase != P.LIVE: break
					_overlap(m, squeeze); var v := s.pos.distance_to(was) * 60.0; v = maxf(0.0, v - (MatchSim._power(m.players[0], s) if m.owner == 0 else 0.0)); idle_n += 1; fast += int(v > 0.81); if v > push: push = v; who = "%s into %s, case %d tick %d" % [R(a).id, R(b).id, c, t]
	ok(play <= 0.03 and pct(squeeze, 0.95) <= 0.03 and push <= 0.81, "REQ-PHYS-009 bodies", "overlap P95 %.2f cm, max %.2f cm in %d contacts of real play; run into and squeezed P95 %.2f cm, max %.2f cm; beyond what the weight of a heavier ball handler gives (CR-026 R5, up to 1.8 m/s) a standing man moves at most %.2f m/s (%s), above 0.8 in %d of %d ticks" % [play * 100.0, play_top * 100.0, n_play, pct(squeeze, 0.95) * 100.0, pct(squeeze, 1.0) * 100.0, push, who, fast, idle_n])
func _overlap(m: MatchSim, out: Array) -> void:
	for i in m.players.size():
		for j in range(i + 1, m.players.size()):
			var a := m.players[i]; var b := m.players[j]; var need := a.radius + b.radius; var l := a.pos.distance_to(b.pos)
			if absf(a.y - b.y) < 1.2 and l < need + 0.052: out.append(maxf(0.0, need - l))

func _phys010() -> void:
	var n := {-1: 0, 1: 0}; var good := {-1: 0, 1: 0}; var why := {}; var gaps := []; var step := 0.0; var unexplained := 0; var K := Intent.Skill; var sd := 0
	while n[-1] < 200 or n[1] < 200:
		sd += 1; var thief := sd % 4 == 0; var m := live([R(sd % 6)], [with(0, {"steal": 90})], {"time": 999.0, "shot_clock": false}, sd); var its := ints(m); var r := RandomNumberGenerator.new(); r.seed = sd; var p := m.players[0]; var aim := 0; var h0 := 0.0; var from := 0
		dribbling(m, p, Vector2(r.randf_range(-2, 2), r.randf_range(3, 7)), Vector2.ZERO, 1 if sd % 2 else -1); m.players[1].pos = p.pos + Vector2(0, -1.0) if thief else Vector2(-8, -2)
		for t in 420:
			if m.phase != P.LIVE or m.owner != 0: break
			if t % 23 == 0: its[0].move = Vector2.from_angle(r.randf() * TAU) * [0.0, 0.5, 1.0][r.randi() % 3]; its[0].sprint = r.randf() < 0.4
			if (p.pos - Vector2(0, 5)).length() > 3.0: its[0].move = (Vector2(0, 5) - p.pos).normalized()
			its[0].skill = 0; if aim == 0 and p.act == Act.NONE and t % 9 == 0: p.stamina = 100.0; p.chain = 0; its[0].skill = [K.CROSS, K.CROSS, K.BEHIND, K.SPIN][r.randi() % 4]
			if thief: its[1].move = (p.pos + Vector2(0, -0.8) - m.players[1].pos).limit_length(1.0); its[1].pass_ball = t % 50 == 30
			var was := m.ball.pos; var hnd: int = m.db.get("hand", 0); h0 = m.db.get("h0", 0.0); m.step(its); step = maxf(step, m.ball.pos.distance_to(was)); var catch_ := false; var lost := ""
			for e in m.events:
				if e.type == "MOVE": from = hnd; aim = -from; n[from] += 1
				if e.type == "DRIBBLE_CATCH": catch_ = true
				if e.type in ["STEAL", "FOUL", "OUT", "VIOLATION"]: lost = e.type
			m.events.clear()
			if aim != 0 and catch_:
				var l := BallPlay.hand_local(p, aim); var w := p.pos + p.right() * l.x + p.fwd() * l.y; gaps.append(m.ball.pos.distance_to(Vector3(w.x, h0, w.y)))
				if m.db.hand == aim: good[from] += 1
				else: unexplained += 1
				aim = 0
			elif aim != 0 and (m.owner != 0 or m.phase != P.LIVE):
				if lost != "": why[lost] = why.get(lost, 0) + 1
				else: unexplained += 1
				aim = 0
		if aim != 0: n[from] -= 1                          # the script ended with the ball still in the air
	var share := minf(good[1] / float(n[1]), good[-1] / float(n[-1]))
	ok(share >= 0.95 and unexplained == 0 and pct(gaps, 0.95) <= 0.04 and pct(gaps, 1.0) <= 0.06 and step < 0.45, "REQ-PHYS-010 hand changes", "right to left %d of %d, left to right %d of %d, lost with a reason %s, without %d, catch gap P95 %.2f max %.2f cm, ball step at most %.2f m" % [good[1], n[1], good[-1], n[-1], why, unexplained, pct(gaps, 0.95) * 100.0, pct(gaps, 1.0) * 100.0, step])

## The ten cases of docs/09 §2.1 (docs/evidence/phase0-r2/calc/input_queue.py). Tick 0 is the push, so the ball is in the air from tick 1 to the catch.
func _input004() -> void:
	var S := "shoot"; var W := "pass"; var good := 0; var bad := []
	# name, {tick: buttons down}, {tick: extra}, expected outcomes with their ticks (C = the tick after the catch, which is the first with the ball in the hand)
	var L := [
		["held shot starts when the hands reach the ball", {6: [S]}, {}, [["QUEUED", S, 6], ["STARTED", S, "G"]]],
		["let go before that: withdrawn", {6: [S], 11: []}, {}, [["QUEUED", S, 6], ["CANCELLED", S, 11]]],
		["shot, then pass: the last press wins", {6: [S], 8: [S, W]}, {}, [["QUEUED", S, 6], ["REPLACED", S, 8], ["QUEUED", W, 8], ["STARTED", W, "G"]]],
		["shot and pass together: the shot, and the pass is refused", {6: [S, W]}, {}, [["REJECTED", "SAME_TICK", 6], ["QUEUED", S, 6], ["STARTED", S, "G"]]],
		["stolen: nothing happens later", {6: [S]}, {10: "knock"}, [["QUEUED", S, 6], ["CLEARED_LOST_BALL", S, 10]]],
		["stolen in the tick of the press", {12: [W]}, {12: "steal"}, [["REJECTED", "NO_BALL", 12]]],
		["cut and stop while waiting: the feet at once", {6: [S]}, {7: "cut", 13: "stop"}, [["QUEUED", S, 6], ["STARTED", S, "G"]]],
		["late ball: waits for the real one", {6: [S]}, {7: "late"}, [["QUEUED", S, 6], ["STARTED", S, "G"]]],
		["before the ball leaves the hand: at once", {-1: [W]}, {}, [["STARTED", W, -1]]],
		["on the catch: at once", {"C": [S]}, {}, [["STARTED", S, "C"]]],
		["just after the push the hand is still there: at once (KI-24)", {2: [S]}, {}, [["STARTED", S, 2]]]]
	var catches := []
	for c: Array in L:
		var fine := false; var info := ""
		for sd in (60 if c[2].values().has("steal") else 1):
			var m := live([R(0), R(1)], [with(0, {"steal": 99}), R(4)], {"time": 999.0, "shot_clock": false}, sd + 3); var its := ints(m); var p := m.players[0]; m.players[1].pos = Vector2(5, 4); m.players[2].pos = Vector2(-7, 0); m.players[3].pos = Vector2(-7, 2); dribbling(m, p, Vector2(0, 7), Vector2.ZERO); var log_ := []; var t := -99; var G := 999; var C := 999; var feet := ""; var down: Array = []
			while true:                                    # up to the second push; its last tick in the hand is tick 0
				var left: int = m.db.T - m.db.t if m.bstate == B.DRIBBLE and not m.db.air else 99
				if left <= 2 and m.tick > 30: t = 1 - left; break
				m.step(its)
			m.events.clear()
			for k in 60:
				var key: Variant = "C" if t == C else t
				if c[1].has(key): down = c[1][key]
				its[0].shoot = S in down; its[0].pass_ball = W in down; its[0].pass_to = -1; var x: String = c[2].get(t, ""); var v0 := p.vel
				if x == "cut": its[0].move = Vector2(1, 0)
				if x == "stop": its[0].move = Vector2.ZERO
				if x == "late": m.db.Tair += 2.0 * Court.TICK
				if x == "knock": BallPlay.knock_loose(m, m.players[2], Vector3(0, 1, 2))
				if x == "steal": var th := m.players[2]; th.pos = Court.flat(m.ball.pos) + p.fwd() * 0.45; th.face = Court.yaw(-p.fwd()); th.start(Act.STEAL); th.t = 6
				m.step(its)
				if x == "cut": feet += "cut" if p.vel.x > v0.x + 0.05 else ""
				if x == "stop": feet += " stop" if p.vel.length() < v0.length() - 0.02 else ""
				for e in m.events:
					if e.who == 0 and e.type in ["QUEUED", "STARTED", "CANCELLED", "REPLACED", "REJECTED", "CLEARED_LOST_BALL", "BUFFERED", "EXPIRED"]: log_.append([e.type, e.get("why", e.get("what", "")), t])
					if e.type == "DRIBBLE_CATCH" and C == 999: C = t + 1
				if G == 999 and t > 5 and m.bstate == B.DRIBBLE and BallPlay.in_reach(m, p): G = t + 1; catches.append(G)          # from the next tick on
				var stolen := has_ev(m, "STEAL"); m.events.clear()
				if x == "steal" and not stolen: log_ = ["not stolen"]; break
				t += 1
				if log_.size() and log_[-1][0] == "STARTED": break
			if log_ == ["not stolen"]: info = "never stolen"; continue
			var want := []; for w: Array in c[3]: want.append([w[0], w[1], {"C": C, "G": G}[w[2]] if w[2] is String else w[2]])
			fine = str(log_) == str(want) and (not c[2].values().has("cut") or feet == "cut stop") and (not (c[2].has(10) or c[2].has(12)) or p.act in [Act.NONE, Act.CATCH]); info = "%s, wanted %s, feet '%s'" % [log_, want, feet]
			break
		good += int(fine); if not fine: bad.append("%s: %s" % [c[0], info])
	# the 8-tick body window: pressed at most 8 ticks before he is free it happens, sooner it expires, and every press has one end
	var win := 0
	for early in range(1, 14):
		var m := live([R(0)], [R(5)], {"time": 999.0, "shot_clock": false}); var its := ints(m); var p := m.players[1]; p.pos = Vector2(5, 0); p.start(Act.LAND, {"len": 40}); m.events.clear()
		for t in 60: its[1].pass_ball = t == 40 - early; m.step(its)
		var ev := m.events.filter(func(e: Dictionary) -> bool: return e.who == 1 and e.type in ["BUFFERED", "STARTED", "EXPIRED", "REJECTED"]).map(func(e: Dictionary) -> String: return e.type)
		if ev == ["BUFFERED", "STARTED" if early <= 8 else "EXPIRED"]: win += 1
		else: bad.append("pressed %d ticks early: %s" % [early, ev])
	for b: String in bad: print("      ", b)
	ok(good == 11 and catches.min() > 8 and win == 13, "REQ-INPUT-004 buffer and queue", "%d of 11 cases, in reach at tick %s, body window %d of 13" % [good, catches, win])

## Start places written down before the run. Legal: 4 distances by 8 directions, driving at the hoop. Illegal: too far, standing, going away, not cleared, no ball.
func _anim007() -> void:
	var legal := 0; var made := 0; var refused := 0; var bad := []; var jump := 0.0; var body := 0.0; var n := 0
	for d: float in [1.6, 2.2, 2.8, 3.4]:
		for a: float in [-85.0, -60.0, -35.0, -10.0, 10.0, 35.0, 60.0, 85.0]:
			n += 1; var hand := 1 if n % 2 else -1; var who := n % 6; var r := _layup(with(who, {"layup": ZERO, "dunk": 30}), Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * d, 1.0, hand, "")
			legal += int(r.act); made += int(r.act and r.pts == 2 and r.baskets == 1 and r.side == hand); jump = maxf(jump, r.jump); body = maxf(body, r.body)
			if not (r.act and r.pts == 2 and r.baskets == 1 and r.side == hand): bad.append("%.1f m %d deg %s: %s" % [d, int(a), R(who).id, r])
	for c: Array in [["4.9 m", Vector2(0, 4.9), 1.0, ""], ["5.8 m, wing", Vector2(4.5, 3.7), 1.0, ""], ["7.5 m", Vector2(-1, 7.4), 1.0, ""], ["corner", Vector2(6.0, 0.5), 1.0, ""], ["standing at 3 m", Vector2(0, 3.0), 0.0, ""], ["going away at 3 m", Vector2(1.5, 2.6), -1.0, ""], ["not cleared", Vector2(0, 2.4), 1.0, "uncleared"], ["without the ball", Vector2(0, 2.4), 1.0, "no ball"]]:
		var r := _layup(with(0, {"layup": ZERO, "dunk": 30}), c[1], c[2], 1, c[3]); refused += int(not r.act); jump = maxf(jump, r.jump); if r.act: bad.append("%s became a lay-up: %s" % [c[0], r])
	for b: String in bad: print("      ", b)
	ok(legal == 32 and made == 32 and refused == 8 and jump < 0.45 and body < 0.001, "REQ-ANIM-007 lay-up from 40 places", "%d of 32 legal places finish, %d score once without error, %d of 8 illegal refused or changed, ball step at most %.2f m, no body step beyond top speed by more than %.1f cm" % [legal, made, refused, jump, body * 100.0])
func _layup(who: Dictionary, at: Vector2, way: float, hand: int, how: String) -> Dictionary:
	var m := live([who, R(1)], [R(1), R(5)], {"target": 0, "time": 99.0}); var its := ints(m); var p := m.players[0]; for q in range(1, 4): m.players[q].pos = Vector2(-8.0, 6.0 + q)
	dribbling(m, p, at, -at.normalized() * way * 3.5, hand); if how == "uncleared": m.cleared = false
	if how == "no ball": BallPlay.give(m, m.players[1]); m.ball.pos = BallPlay.hold_point(m.players[1])
	var out := {"act": false, "pts": 0, "baskets": 0, "jump": 0.0, "body": 0.0, "side": 0}; m.events.clear(); var was := m.ball.pos; var pw := p.pos
	for t in 200:
		its[0].move = to_hoop(p) * way if t < 40 else Vector2.ZERO; its[0].shoot = t < 60
		m.step(its); if m.phase != P.LIVE and m.phase != P.DEAD: break
		if p.act == Act.LAYUP: out.act = true; out.side = int(p.info.side)
		if m.owner == 0 or t > 0 and m.phase == P.LIVE: out.jump = maxf(out.jump, m.ball.pos.distance_to(was))
		if m.phase == P.LIVE: out.body = maxf(out.body, p.pos.distance_to(pw) - p.vmax * Court.TICK)
		was = m.ball.pos; pw = p.pos
	out.baskets = types(m).count("BASKET"); out.pts = m.score[0]; return out

## 30 legal, 10 illegal and 6 blocked dunks, places written down before the run. CR-020 lets a weak dunker up at full speed on a free road, so his three illegal cases have a man near it; and SPRINT + SHOOT from 5 m now runs in first, so that case is pressed without SPRINT and the run-in is checked for starting its jump inside 4.4 m.
func _anim008() -> void:
	var made := 0; var off := 0.0; var bad := []; var fix := 0.0; var turn := 0.0; var over := 9.0; var n := 0
	for a: float in [-70.0, -50.0, -30.0, -15.0, 0.0, 15.0, 30.0, 50.0, 70.0, 5.0]:
		for who: int in [3, 4, 5]:
			n += 1; var d := 3.4 + 0.2 * (n % 5); var r := _dunk(R(who), Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * d, {}); var good: bool = r.dunk and r.pts == 2 and r.baskets == 1
			made += int(good); if r.dunk: off = maxf(off, r.off); fix = maxf(fix, r.fix); turn = maxf(turn, r.turn); over = minf(over, r.over)
			if not good: bad.append("%s %d deg %.1f m: %s" % [R(who).id, int(a), d, r])
	var refused := 0
	for c: Array in [["LOK, a man near the way", 0, Vector2(0, 3.8), {"lane": true}], ["MIKA, a man near the way", 1, Vector2(2, 3), {"lane": true}], ["dunk rating 59, a man near the way", 3, Vector2(0, 3.8), {"rating": 59, "lane": true}], ["no strength left", 3, Vector2(0, 3.8), {"stamina": 8.0}], ["from 5 m without SPRINT", 3, Vector2(0, 5.4), {"press": 5.2, "walk": true}], ["from behind the board", 3, Vector2(1.6, -1.2), {}], ["standing at 3 m", 4, Vector2(0, 3.0), {"way": 0.0}], ["going away", 3, Vector2(0, 2.6), {"way": -1.0}], ["not cleared", 3, Vector2(0, 3.8), {"uncleared": true}], ["a man in the lane", 3, Vector2(0, 3.8), {"lane": true}]]:
		var r := _dunk(R(c[1]), c[2], c[3]); refused += int(not r.dunk and not r.started); if r.dunk or r.started: bad.append("%s became a dunk: %s" % [c[0], r])
	var far := 0.0; for who in 6: var r := _dunk(R(who), Vector2(0.3, 6.2), {"press": 6.1}); far = maxf(far, r.get("from", 9.0) if r.dunk else 9.0)
	ok(far <= 4.4, "CR-020 a run-in from 6 m starts its jump inside 4.4 m", "%.2f m" % far)
	var stopped := 0; var hits := []
	for c: Array in [[2, 0.0], [2, 30.0], [2, -30.0], [3, 0.0], [3, 25.0], [4, -20.0]]:       # a real jump by BAO from under the ring; the script looks for the moment that meets the ball
		var hit := {}
		for j in range(0, 40):
			for sd in 6:
				var a: float = deg_to_rad(c[1]); var r := _dunk(R(c[0]), Vector2(sin(a), cos(a)) * 3.8, {"block": j}, sd)
				if r.blocked: hit = r; break
			if not hit.is_empty(): break
		if not hit.is_empty() and hit.loose and not hit.dunk and hit.pts == 0: stopped += 1
		else: bad.append("blocked %s %d deg: %s" % [R(c[0]).id, int(c[1]), hit])
	for b: String in bad: print("      ", b)
	ok(made == 30 and refused == 10 and stopped == 6 and off <= 0.05 and fix <= 0.35 and turn <= 20.0 and over >= 3.07, "REQ-ANIM-008 dunk groups", "%d of 30 legal count once for 2, %d of 10 illegal refused, %d of 6 blocked go loose without points, ball at most %.1f cm off the ring's middle, take-off path bent by at most %.2f m and %.0f deg, let go at %.2f m or higher" % [made, refused, stopped, off * 100.0, fix, turn, over])
func _dunk(who: Dictionary, at: Vector2, o: Dictionary, sd := 5) -> Dictionary:
	if o.has("rating"): who = who.merged({"dunk": o.rating}, true)
	var m := live([who], [R(5)], {"target": 0, "time": 99.0}, sd); var its := ints(m); var p := m.players[0]; var b := m.players[1]; b.pos = Vector2(-8, 8); var way: float = o.get("way", 1.0); if o.has("uncleared"): m.cleared = false
	dribbling(m, p, at, -at.normalized() * way * 3.0); if o.has("stamina"): p.stamina = o.stamina
	var out := {"dunk": false, "started": false, "pts": 0, "baskets": 0, "off": 0.0, "fix": 0.0, "turn": 0.0, "over": 9.0, "blocked": false, "loose": false}; var plan := Vector2.ZERO; var dir := 0.0; var t0 := -1; m.events.clear()
	for t in 220:
		its[0].move = to_hoop(p) * way if t0 < 0 or t - t0 < 40 else Vector2.ZERO; its[0].sprint = way > 0.0 and not o.has("walk"); its[0].shoot = p.pos.length() < o.get("press", 3.0) and t < 70
		if o.has("lane"): b.pos = Vector2(0, 1.1); b.vel = Vector2.ZERO
		if o.has("block") and t0 >= 0 and not out.blocked:
			if t == t0 + 1: b.pos = -at.normalized() * 0.25; b.vel = Vector2.ZERO; b.face = Court.yaw(at)
			its[1].shoot = t - t0 == 2 + o.block
		var ball := m.ball.pos; var act := p.act; m.step(its)
		if p.act == Act.DUNK and act != Act.DUNK: out.started = true; out["from"] = p.pos.length(); t0 = t
		if has_ev(m, "TAKEOFF") and act == Act.DUNK and plan == Vector2.ZERO: plan = p.pos + p.vel * ((p.info.slam - p.info.takeoff) / 60.0); dir = Court.yaw(p.vel) if p.vel.length() > 0.3 else p.face
		if has_ev(m, "DUNK") and not out.dunk: out.dunk = true; out.off = Court.flat(ball).length(); out.over = ball.y; out.fix = plan.distance_to(p.pos); out.turn = absf(rad_to_deg(wrapf(p.face - dir, -PI, PI))) if at.length() > 0.0 else 0.0
		if has_ev(m, "BLOCK"): out.blocked = true
		if out.blocked and m.bstate == B.LOOSE: out.loose = true
		out.baskets += types(m).count("BASKET"); m.events.clear()
		if m.phase == P.CHECK: break
		if out.blocked and (m.owner >= 0 or m.phase != P.LIVE): break
	out.pts = m.score[0]; return out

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
