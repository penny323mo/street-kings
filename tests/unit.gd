extends SceneTree
## godot --headless --path game -s ../tests/unit.gd   exit 1 on any failure
var fails := 0
var passed := 0
func ok(c: bool, name: String, info := "") -> void:
	if c: passed += 1
	else: fails += 1; print("FAIL ", name, " ", info)

func fly(from: Vector3, v: Vector3, hz: int, limit := 4.0) -> BallSolver:
	var b := BallSolver.new(); b.pos = from; b.vel = v; b.rot = Shooting.back(v); b.gate.reset(from)
	for _i in int(limit * hz):
		b.step(1.0 / hz)
		if b.gate.scored or b.hit_floor: break
	return b

func _init() -> void:
	_identity()
	_solver(); _shooting(); _determinism(); _rules(); _rhythm(); _late_catch(); _moves(); _stand(); _replay(); _fonts()
	print("unit: %d passed, %d failed" % [passed, fails])
	quit(1 if fails else 0)

## docs/24: everybody has something outstanding and something others must make up for; nobody is good at nearly everything (CR-021).
func _identity() -> void:
	for c: Dictionary in Roster.LIST:
		var v: Array = Roster.KEYS.map(func(k: String) -> int: return c[k]); var up := v.filter(func(x: int) -> bool: return x >= 85).size(); var low := v.filter(func(x: int) -> bool: return x <= 60).size(); var high := v.filter(func(x: int) -> bool: return x >= 86).size()
		ok(up >= 3 and low >= 3 and high <= 7, c.id + " has peaks and gaps", "%d at 85 or more, %d at 60 or less" % [up, low])
	for k: String in Roster.KEYS:
		var top := 0; var low := 99
		for c: Dictionary in Roster.LIST: top = maxi(top, c[k]); low = mini(low, c[k])
		ok(top - low >= 15, k + " tells the players apart", "%d..%d" % [low, top])
func _solver() -> void:
	var hoop := Vector3(0, Court.HOOP_Y, 0)
	for d: float in [1.5, 3.0, 4.6, 6.75, 8.5]:
		for a: float in [0.0, 0.7, -1.2]:
			var f := Vector3(sin(a) * d, 2.3, cos(a) * d)
			ok(fly(f, Shooting.launch(f, hoop, 4.0), 240).gate.scored, "zero error shot scores", str(d, " ", a))
	# an open lay-up without error always drops, for every reach and approach side
	for d: float in [0.44, 0.6, 0.8, 1.1]:
		for y: float in [2.6, 2.75, 2.9, 3.0, 3.1, 3.3]:
			for a: float in [0.0, 0.8, -1.3]:
				var f := Vector3(sin(a) * d, y, cos(a) * d)
				ok(fly(f, Shooting.lay(f, hoop, BallPlay.OVER.overhand), 240).gate.scored, "zero error lay-up scores", str(d, " ", y, " ", a))
	# same outcome whatever the step rate
	var r := RandomNumberGenerator.new(); r.seed = 5; var diff := 0; var made := 0
	for i in 300:
		var f := Vector3(r.randf_range(-3, 3), 2.3, r.randf_range(3, 7))
		var v := Shooting.launch(f, hoop + Vector3(r.randfn(0, .12), 0, r.randfn(0, .12)), 4.0)
		var a := fly(f, v, 240).gate.scored; var b := fly(f, v, 60).gate.scored
		if a != b: diff += 1
		if a: made += 1
	ok(diff <= 6, "60 Hz and 240 Hz agree", str(diff, "/300")); ok(made > 60 and made < 260, "spread of results", str(made))
	var up := BallSolver.new(); up.pos = Vector3(0, 2.2, 0); up.vel = Vector3(0, 7, 0); up.gate.reset(up.pos)
	for _i in 60: up.step(1.0 / 240)
	ok(not up.gate.scored, "ball from below does not score")
	var fast := BallSolver.new(); fast.pos = Vector3(0, 3.6, 4); fast.vel = Vector3(0, 0, -30)
	for _i in 240: fast.step(1.0 / 60)
	ok(fast.pos.z > -1.0 or fast.hit_board or fast.hit_rim, "no tunnelling through the board"); ok(fast.pos.y >= Court.R - 1e-3, "stays above the floor", str(fast.pos))
	var drop := BallSolver.new(); drop.pos = Vector3(3, 1.8 + Court.R, 5); var top := 0.0; var hit := false
	for _i in 480:
		drop.step(1.0 / 240)
		if drop.hit_floor: hit = true
		if hit: top = maxf(top, drop.pos.y - Court.R)
	ok(absf(top - 1.8 * Court.E_FLOOR * Court.E_FLOOR) < 0.02, "bounce height", str(top))

func _shooting() -> void:
	var c := [0, 0, 0]; var n := 3000; var r := RandomNumberGenerator.new(); r.seed = 3
	for k in 3:
		for i in n:
			var f := Vector3(0, 2.4, 6.9); var sg := Shooting.sigma(6.9, k, 0.0)
			var tg := Shooting.apply_error(f, Vector3(0, Court.HOOP_Y, 0), (0.0 if k < 2 else Shooting.bias(90.0 if i % 2 else -90.0, 6.9)) + sg * Shooting.trunc_gauss(r), Shooting.side(sg, k, 0.0) * Shooting.trunc_gauss(r))
			if i < 700 and fly(f, Shooting.launch(f, tg, 4.0), 120).gate.scored: c[k] += 1
	ok(c[0] > c[1] and c[1] > c[2], "better timing scores more", str(c))
	ok(Shooting.timing_class(0) == 0 and Shooting.timing_class(-24) == 0 and Shooting.timing_class(50) == 1 and Shooting.timing_class(-90) == 2, "timing windows")

func match_of(seed_: int, n := 3) -> Array:
	var m := MatchSim.new(); var ai := AIDirector.new(); var h := []; var a := []
	for i in n: h.append(Roster.LIST[i]); a.append(Roster.LIST[i + 3])
	m.setup(h, a, seed_); ai.setup(m, [2, 2, 2, 2, 2, 2], seed_)
	var its := []; for p in m.players: its.append(Intent.new())
	return [m, ai, its]

func _determinism() -> void:
	var out := []
	for k in 2:
		var x := match_of(77); var h := 0
		for i in 4000:
			x[1].think(x[0], x[2]); x[0].step(x[2]); x[0].events.clear()
			if i % 20 == 0: h = hash([h, x[0].state_hash()])
		out.append(h)
	ok(out[0] == out[1], "same seed, same match", str(out))
	# replay from recorded intents alone, without the AI
	var x := match_of(78); var rec := []
	for i in 3000:
		x[1].think(x[0], x[2]); var row := []
		for q: Intent in x[2]: var c := Intent.new(); c.copy_from(q); row.append(c)
		rec.append(row); x[0].step(x[2])
	var y := match_of(78)
	for row in rec: y[0].step(row)
	ok(x[0].state_hash() == y[0].state_hash(), "intent replay reproduces the match")

func _rules() -> void:
	for sd in 12:
		var x := match_of(200 + sd); var m: MatchSim = x[0]; var last := [0, 0]; var bad := ""
		while m.phase != MatchSim.Phase.OVER and m.tick < 40000 and bad == "":
			x[1].think(m, x[2]); m.step(x[2])
			var held := m.bstate == MatchSim.B.HELD or m.bstate == MatchSim.B.DRIBBLE
			if m.phase == MatchSim.Phase.LIVE and held != (m.owner >= 0): bad = "owner and ball state disagree"
			for k in 2: if m.score[k] < last[k] or m.score[k] - last[k] > 4: bad = "score jump"
			last = m.score.duplicate()
			if m.shot_clock < 0 or m.shot_clock > 12.0 or m.clock < 0: bad = "clock range"
			for p in m.players:
				if not p.pos.is_finite() or p.y < -0.001 or p.y > 1.6: bad = "player state"
				if p.act != 0 and p.t > 260 and p.act != PlayerSim.Act.CELEBRATE: bad = str("stuck action ", p.act)
			for e in m.events: if str(e.type).begins_with("ERR"): bad = e.type
			m.events.clear()
		var sum := 0; for i in 3: sum += m.stats[i].pts
		ok(bad == "" and m.phase == MatchSim.Phase.OVER, "match invariants", str(200 + sd, " ", bad, " t", m.tick))
		ok(sum == m.score[0], "player points add up to the score", str(sum, " ", m.score))

func solo() -> MatchSim:
	var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[5]], 9, {"first": 0, "human": 0})
	var its := [Intent.new(), Intent.new()]
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.events.clear(); return m

func types(m: MatchSim) -> Array: return m.events.map(func(e: Dictionary) -> String: return e.type)

func _moves() -> void:
	var m := solo(); var a := Intent.new(); var its := [a, Intent.new()]
	var p := m.players[0]; var z := p.pos
	a.move = Vector2(1, 0); m.step(its); ok(p.vel.length() > 0.05, "movement answers within one tick", str(p.vel))
	for i in 60: m.step(its)
	ok(p.pos.x - z.x > 2.0 and m.bstate == MatchSim.B.DRIBBLE, "moving starts the dribble", str(p.pos))
	a.move = Vector2.ZERO
	for i in 40: m.step(its)
	var hand: int = m.db.hand; a.skill = Intent.Skill.CROSS; m.step(its); a.skill = 0
	for i in 60: m.step(its)
	ok(m.db.get("hand", 0) == -hand, "crossover changes the hand", str(m.db.get("hand", 0)))
	m = solo(); a.clear(); a.shoot = true
	for i in 26: m.step(its)
	a.shoot = false
	for i in 4: m.step(its)
	ok("SHOT" in types(m), "holding and letting go shoots", str(types(m)))
	m = solo(); a.clear(); a.shoot = true
	for i in 4: m.step(its)
	a.shoot = false
	for i in 30: m.step(its)
	ok("PUMP" in types(m) and not "SHOT" in types(m), "a tap is a pump fake", str(types(m)))
	# docs/01 section 3: a drive may follow the fake as long as he has not dribbled yet; after a dribble only a pass or a shot is left
	z = p_at(m); a.move = Vector2(0.9, 0.3); a.sprint = true
	for i in 40: m.step(its)
	ok(m.bstate == MatchSim.B.DRIBBLE and p_at(m).distance_to(z) > 1.2, "catch, fake, drive", "moved %.2f m, dribble used %s" % [p_at(m).distance_to(z), m.dribble_used])
	m = solo(); a.clear(); a.move = Vector2(1, 0)
	for i in 40: m.step(its)
	a.clear(); a.shoot = true
	for i in 4: m.step(its)
	a.shoot = false
	for i in 50: m.step(its)
	z = p_at(m); var faked := "PUMP" in types(m); a.move = Vector2(-1, 0)
	for i in 40: m.step(its)
	ok(faked and m.bstate == MatchSim.B.HELD and p_at(m).distance_to(z) < 0.3, "no second dribble after dribble and fake", "faked %s moved %.2f m" % [faked, p_at(m).distance_to(z)])
func p_at(m: MatchSim) -> Vector2: return m.players[0].pos

## docs/01 section 4: whoever stands his ground against a crossover, spin or behind-the-back stays in front; whoever goes to the side the ball shows first is beaten.
func _stand() -> void:
	var who := func(id: String) -> Dictionary: return Roster.LIST.filter(func(r: Dictionary) -> bool: return r.id == id)[0]
	for mv: Array in [["crossover", Intent.Skill.CROSS], ["behind the back", Intent.Skill.BEHIND], ["spin", Intent.Skill.SPIN]]:
		var off := {}; var quick := {}
		for bite: bool in [false, true]:
			var m := MatchSim.new(); m.setup([who.call("lok")], [who.call("rocco")], 9, {"first": 0, "human": 0}); var a := Intent.new(); var b := Intent.new(); var its := [a, b]
			while m.phase != MatchSim.Phase.LIVE: m.step(its)
			var p := m.players[0]; var d := m.players[1]; a.move = -p.pos.normalized() * 0.3
			for i in 12: m.step(its)
			d.pos = p.pos - p.pos.normalized(); d.vel = Vector2.ZERO; d.lean = 0.0; d.balance = 1.0; b.guard = true
			for i in 6: b.move = ((p.pos - p.pos.normalized()) - d.pos).limit_length(1.0); m.step(its)
			a.sprint = true; a.skill = mv[1]; quick[bite] = false
			for i in 60:
				a.move = -p.pos.normalized(); var home := p.pos - p.pos.normalized() * 0.9
				b.move = (home - d.pos).limit_length(1.0) if home.distance_to(d.pos) > 0.1 else Vector2.ZERO
				if bite and p.act in PlayerSim.DRIBBLES: b.move = -Vector2(p.pos.normalized().y, -p.pos.normalized().x) * float(p.info.get("side", 1.0))
				b.guard = i <= 30; b.sprint = i > 30; m.step(its); a.skill = 0; quick[bite] = quick[bite] or d.ready > 0          # once the move is over he runs with him
			off[bite] = (d.pos - p.pos).dot(-p.pos.normalized())
		ok(off[false] > 0.15 and off[true] < -0.3 and quick[false] and not quick[true], "standing your ground answers the %s, biting does not" % mv[0], "ahead %.2f m, after biting %.2f m; quick first slide %s and %s" % [off[false], off[true], quick[false], quick[true]])

## Rhythm (CR-022): little time between two plays. docs/01 section 2: 1.2 s from the check to live.
func _rhythm() -> void:
	var check := []; var gap := []; var left := 0; var timeouts := 0
	for g in 8:
		var r := match_of(70 + g); var m: MatchSim = r[0]; var ai: AIDirector = r[1]; var its: Array = r[2]
		var c0 := -1; var d0 := -1; var ph := m.phase
		while m.phase != MatchSim.Phase.OVER and m.tick < 14000:
			ai.think(m, its); m.step(its)
			if m.phase == MatchSim.Phase.DEAD and ph != m.phase: d0 = m.tick
			ph = m.phase
			for e in m.events:
				match e.type:
					"CHECK": c0 = m.tick
					"CHECK_TIMEOUT": timeouts += 1
					"LIVE":
						if c0 > 0 and d0 > 0: check.append(m.tick - c0); gap.append(m.tick - d0)
						for p in m.players: left += int(p.pos.distance_to(m.check_spot(p)) > (1.3 if p.id == m.owner else (1.9 if p.id == m.matchup(m.players[m.owner]).id else 2.5)))
			m.events.clear()
	check.sort(); gap.sort(); var p90 := func(x: Array) -> float: return x[int(x.size() * 0.9)] / 60.0
	# the document names no share; the slowest are those whose ball handler was under the basket: eight metres take a runner about 1.4 s
	ok(check.size() > 40 and check[check.size() / 2] <= 72 and p90.call(check) <= 1.5, "check to live: 1.2 s in the middle, 1.5 s for nine in ten", "median %.2f p90 %.2f s of %d" % [check[check.size() / 2] / 60.0, p90.call(check), check.size()])
	ok(gap[gap.size() / 2] <= 120 and p90.call(gap) <= 2.5, "from the whistle to the next play: 2.0 s in the middle, 2.5 s for nine in ten", "median %.2f p90 %.2f s" % [gap[gap.size() / 2] / 60.0, p90.call(gap)])
	ok(left == 0 and timeouts == 0, "when the ball goes live the handler is at the top, his guard within 1.9 m, the others within 2.5 m", "%d out of place, %d timeouts" % [left, timeouts])

func _late_catch() -> void:                             # a pass may reach a player who is still coming down from a lay-up
	for act: int in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK, PlayerSim.Act.SHOT, PlayerSim.Act.BLOCK]:
		var m := match_of(3)[0] as MatchSim; var its := []; for i in 6: its.append(Intent.new())
		while m.phase != MatchSim.Phase.LIVE or m.owner < 0: m.step(its)
		var a := m.players[m.owner]; var b: PlayerSim = m.mates(a)[0]; b.pos = a.pos + Vector2(2.6, 0.4)
		for i in 60: m.step(its)
		b.start(act, {"takeoff": 4, "rel": 20, "slam": 20, "side": 1.0, "v": Vector2.ZERO, "h": 0.6, "spot": b.pos, "assist": -1, "feet": b.pos, "tap": true, "lost": true, "done": true}); b.act_len = 90; b.t = 21; b.y = 0.5; b.air = true
		a.info = {"to": b.id, "kind": 0}; BallPlay.release_pass(m, a); var got := false
		for i in 90: m.step(its); got = got or m.owner == b.id
		ok(got and b.act == 0 and not b.air, "catch while landing", str(act, " ", b.act, " ", b.air))

func _replay() -> void:                                 # intents alone must reproduce the match, bit for bit
	for sd in 3:
		var r := MatchRunner.new(); r.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [2, 3, 1, 4, 2, 3], 70 + sd, {"target": 7})
		var mid := 0
		while r.sim.phase != MatchSim.Phase.OVER and r.sim.tick < 30000: r.tick(); if r.sim.tick == 900: mid = r.sim.state_hash()
		ok(r.rec.sim_at(r.rec.ticks).state_hash() == r.sim.state_hash() and r.rec.sim_at(900).state_hash() == mid, "replay reproduces the match", str(sd))
		ok(not r.rec.best().is_empty(), "a match has highlights"); r.free()

func _fonts() -> void:                                  # a browser has no system fonts to borrow from: every character must be in the shipped files
	for f: FontFile in [Kit.body, Kit.bold, Kit.num]:
		ok(not f.allow_system_fallback, "no borrowed glyphs", f.resource_path); var used := {}; var stack: Array = ["res://"]
		while not stack.is_empty():
			var d: String = stack.pop_back()
			for x in DirAccess.get_directories_at(d): if not x.begins_with("."): stack.append(d.path_join(x))
			for x in DirAccess.get_files_at(d): if x.ends_with(".gd"): for ch in FileAccess.get_file_as_string(d.path_join(x)): if ch.unicode_at(0) > 126: used[ch] = true
		var lost := ""
		for ch: String in used: if not f.has_char(ch.unicode_at(0)) and not f.fallbacks.any(func(b: Font) -> bool: return b.has_char(ch.unicode_at(0))): lost += ch
		ok(used.size() > 300 and lost == "", "every character has a glyph: " + f.resource_path.get_file(), "%d used, missing %s" % [used.size(), lost.left(40)])
