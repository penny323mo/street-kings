extends SceneTree
## CR-020: finishes on demand, chained dribble moves, readable shot timing, signature moves, the net and the court paint. Real simulation, SIMULATED fingers.
## godot --headless --path game -s ../tests/play_depth.gd -- [part 1..5]   exit 1 on failure
const Act = PlayerSim.Act
const K = Intent.Skill
var done := 0
var fails := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1
	print("PASS " if c else "FAIL ", n, "  ", info)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var part := int(a[0]) if a.size() else 0
	if part in [0, 1]: _finishes()
	if part in [0, 2]: _air()
	if part in [0, 3]: _skill(); _wait_and_swing()
	if part in [0, 4]: _timing(); _ults()
	if part in [0, 5]: _net(); _court(); await _show()
	print("play_depth: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)

## One against one in play: attacker who at pos moving at v, defender at dpos. Both hold still until told.
func duel(who: int, foe: int, pos: Vector2, v: Vector2, dpos: Vector2, sd := 3) -> MatchSim:
	var m := MatchSim.new(); m.setup([Roster.LIST[who]], [Roster.LIST[foe]], sd, {"first": 0}); var its := [Intent.new(), Intent.new()]
	for i in 400:
		if m.phase == MatchSim.Phase.LIVE and m.owner == 0: break
		m.step(its)
	m.cleared = true; m.players[0].pos = pos; m.players[0].vel = v; m.players[0].face = Court.yaw(-pos); m.players[1].pos = dpos; m.players[1].vel = Vector2.ZERO; m.events.clear()
	BallPlay.give(m, m.players[0]); m.players[0].act = 0; m.players[0].stamina = 100.0; return m
func types(m: MatchSim) -> Array: return m.events.map(func(e: Dictionary) -> String: return e.type)

## Runs at the rim from 7 m and presses SHOOT at dist metres. Returns the act chosen, whether it scored.
func drive(who: int, sprint: bool, dist: float, side := 0.0, dpos := Vector2(-7, 9), roll := 0, sd := 3) -> Dictionary:
	var m := duel(who, 5, Vector2(side, 7.2), Vector2.ZERO, dpos, sd); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var act := 0; var at := -1; var ev := []
	for t in 260:
		its[0].move = (-p.pos).normalized(); its[0].sprint = sprint and (at < 0 or roll == 0) and not (roll > 0 and p.pos.length() < dist + 0.09 * roll); its[0].shoot = at >= 0 and t < at + 40
		if at < 0 and p.pos.length() < dist: at = t; its[0].shoot = true
		m.step(its); ev.append_array(types(m)); m.events.clear()
		if act == 0 and p.act in [Act.DUNK, Act.LAYUP, Act.SHOT] and not p.info.get("wait", false): act = p.act
		if "BASKET" in ev: break
	return {"act": act, "in": "BASKET" in ev, "ev": ev}
func _finishes() -> void:
	for sprint: bool in [true, false]:
		var bad := []; var made := 0; var n := 0
		for who in 6:
			for dist: float in [2.4, 3.0, 3.6, 4.1]:
				for side: float in [-3.0, 0.0, 3.0]:
					var r := drive(who, sprint, dist, side); n += 1; made += int(r.in); if r.act != (Act.DUNK if sprint else Act.LAYUP): bad.append([Roster.LIST[who].id, dist, side, r.act])
		ok(bad.size() == 0, "SPRINT + SHOOT with a free road dunks, everybody, from 2.4 to 4.1 m" if sprint else "SHOOT without SPRINT is a lay-up, everybody", "%d wrong of %d %s" % [bad.size(), n, bad.slice(0, 6)]); ok(made >= n * 0.93, "and it goes in", "%d of %d" % [made, n])
	var far := []
	for who in 6:
		for dist: float in [4.8, 5.4, 6.0]:
			var r := drive(who, true, dist, 0.5); if r.act != Act.DUNK or not r.in: far.append([Roster.LIST[who].id, dist, r.act, r.in])
	ok(far.is_empty(), "SPRINT + SHOOT from further out runs in first and then dunks", str(far))
	var pull := 0; var wide := 0
	for who in 6: pull += int(drive(who, false, 5.6).act == Act.SHOT); wide += int(drive(who, true, 6.9).act == Act.SHOT)
	ok(pull == 6 and wide == 6, "without SPRINT, or from behind the arc, it is a jump shot", "%d %d" % [pull, wide])
	var rolled := 0
	for who in 6: rolled += int(drive(who, true, 3.0, 1.0, Vector2(-7, 9), 1).act == Act.DUNK)
	var thumb := []
	for who in 6:
		for dist: float in [4.6, 5.2, 5.8]: var r := drive(who, true, dist, 0.5, Vector2(-7, 9), 1); if r.act != Act.DUNK: thumb.append([Roster.LIST[who].id, dist, r.act])
	ok(thumb.is_empty(), "one thumb from SPRINT to SHOOT further out still runs in and dunks", str(thumb))
	ok(rolled == 6, "letting go of SPRINT just before SHOOT still dunks: one thumb does both buttons", str(rolled))
	var wall := {}
	for who in 6: wall[Roster.LIST[who].id] = drive(who, true, 3.0, 0.0, Vector2(0.1, 1.5)).act
	ok(wall.lok != Act.DUNK and wall.mika != Act.DUNK, "a weak dunker does not jump over a big man in the lane", str(wall))
	# CR-026 R3: only a real dunker is promised a dunk from a standstill; a guard has to be on the run
	var g := duel(0, 5, Vector2(0, 3.4), Vector2.ZERO, Vector2(-7, 9)); g.players[0].intent.sprint = true; g.players[0].intent.move = Vector2(0, -1); ok(Moves.finish_kind(g, g.players[0]) != "dunk", "a guard who stands still is not promised a dunk", Moves.finish_kind(g, g.players[0]))
	var m := duel(3, 5, Vector2(0, 3.4), Vector2(0, -5), Vector2(-7, 9)); m.players[0].intent.sprint = true; m.players[0].intent.move = Vector2(0, -1); var a := Moves.finish_kind(m, m.players[0]); m.players[0].intent.sprint = false; m.players[0].ran_at = -999; var b := Moves.finish_kind(m, m.players[0]); m.players[0].pos = Vector2(0, 7.2); ok(a == "dunk" and b == "layup" and Moves.finish_kind(m, m.players[0]) == "shot", "the button can say beforehand what it will do", "%s %s" % [a, b])

func _air() -> void:                                          # second press in the air, euro step
	var n := 0; var ct := 0; var made := 0; var plain := [0, 0, 0]; var sw := [0, 0, 0]
	for sd in 90:
		for c in 2:
			var who := sd % 6; var m := duel(who, 5, Vector2(sd % 3 - 1.0, 3.8), Vector2(0, -4.6), Vector2(0.15 * (sd % 5 - 2), 0.9), 40 + sd); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var ev := []; var air := -1
			for t in 200:
				its[0].move = (-p.pos).normalized(); its[0].sprint = false; its[0].shoot = p.act != Act.LAYUP or c == 1 and p.air and m.players[1].act == Act.BLOCK and m.players[1].t > 5 and t % 2 == 0; its[1].shoot = p.act == Act.LAYUP and p.t >= p.info.takeoff - 3
				its[1].move = (p.pos - m.players[1].pos).limit_length(1.0) * 0.4
				m.step(its); ev.append_array(types(m)); m.events.clear()
				if "BASKET" in ev or "BLOCK" in ev or m.phase != MatchSim.Phase.LIVE or t > 150: break
			var g: Array = plain if c == 0 else sw; g[0] += 1; g[1] += int("BLOCK" in ev); g[2] += int("BASKET" in ev); if c == 1: n += 1; ct += int("CLUTCH" in ev)
	ok(ct > n * 0.6, "SHOOT again in the air switches hands", "%d of %d" % [ct, n]); ok(sw[1] < plain[1] * 0.6 and sw[2] > plain[2], "it gets past a shot blocker", "[tries, blocked, in] plain %s, switched %s" % [plain, sw])
	var open_in := 0; var once := true
	for sd in 40:
		var m := duel(sd % 6, 5, Vector2(sd % 3 - 1.0, 3.9), Vector2(0, -4.6), Vector2(-7, 9), 60 + sd); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var ev := []
		for t in 200:
			its[0].move = (-p.pos).normalized(); its[0].sprint = sd % 2 == 0; its[0].shoot = t % 3 == 0; m.step(its); ev.append_array(types(m)); m.events.clear()
			if "BASKET" in ev: break
		open_in += int("BASKET" in ev); once = once and ev.count("CLUTCH") <= 1
	ok(open_in >= 34 and once, "with nobody there it still goes in, one switch a jump", "%d of 40" % open_in)
	var off := []
	for s: float in [-1.0, 1.0]:
		var m := duel(0, 5, Vector2(0, 4.2), Vector2(0, -4.6), Vector2(-7, 9)); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var ev := []; var x := 0.0
		for t in 200:
			var run := p.act == Act.LAYUP; its[0].move = Vector2(s, 0) if run and p.t < 14 else (-p.pos).normalized(); its[0].skill = K.COMBO if run and p.t == 2 else 0; its[0].shoot = not run
			m.step(its); ev.append_array(types(m)); m.events.clear(); if run: x = maxf(x, p.pos.x * s)
			if "BASKET" in ev: break
		off.append(snappedf(x, 0.01)); ok("EURO" in ev and "BASKET" in ev, "SKILL in the run-up is a step to the side, then the lay-up", "%s" % [ev.filter(func(e: String) -> bool: return e in ["EURO", "BASKET", "DRIVE"])])
	ok(off[0] > 0.45 and off[1] > 0.45, "the step goes to the side of the stick", str(off))

func _skill() -> void:
	var pi := PlayerInput.new(); var m := duel(0, 5, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 5.6)); pi.me = m.players[0]; pi.ball_dir = Vector2(1, 0); var got := []
	for v: Vector2 in [Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]: pi._flick(v); got.append(pi.skill_q)
	ok(got == [K.COMBO, K.HOP, K.STEPBACK, K.CROSS, K.INOUT], "SKILL by direction: on the spot, hop, step-back, crossover, in and out", str(got))
	pi.me.intent.sprint = true; pi.me.vel = Vector2(0, -4); got = []
	for v: Vector2 in [Vector2(-1, 0), Vector2(1, 0)]: pi._flick(v); got.append(pi.skill_q)
	ok(got == [K.BEHIND, K.SPIN], "at full speed: behind the back and spin", str(got)); pi.free()
	# a chain of four (CR-021): two shared hand changes on the spot, then the character's own third and fourth move
	var last := {}; var A := PlayerSim.Act; var gaps := []; var far := 0.0; var bad := []; var lost := 0; var name := func(x: int) -> String: return A.keys()[x]
	for i in 6:
		for sd in 6:
			m = duel(i, 5, Vector2(0, 7.0), Vector2.ZERO, Vector2(-7, 10), 70 + sd); var its := [Intent.new(), Intent.new()]; var at := 0; var p := m.players[0]; var seq := []; var chains := []
			for t in 260:
				its[0].skill = K.COMBO if t % 2 == 0 else 0; m.step(its)
				for e in m.events: if e.type == "MOVE" and seq.size() < 4: seq.append(e.act); chains.append(e.chain); if at > 0: gaps.append(m.tick - at)
				for e in m.events: if e.type == "MOVE": at = m.tick
				m.events.clear(); if seq.size() == 2 and p.act != seq[1] or seq.size() < 2: far = maxf(far, p.pos.distance_to(Vector2(0, 7.0)))
				if seq.size() == 4: break
			lost += int(m.owner != 0); var uniq := {}; for x: int in seq: uniq[x] = 1
			if chains != [1, 2, 3, 4] or uniq.size() != 4 or seq.slice(2) != p.signature() or seq.slice(0, 2) != [A.CROSS, A.LEGS]: bad.append("%s %s %s" % [p.data.id, seq.map(name), chains])
			last[p.signature()[1]] = 1
	gaps.sort(); ok(bad.is_empty() and lost == 0, "a chain is four different moves, the last two are the character's own", str(bad.slice(0, 3))); ok(last.size() == 6, "all six finish it with another move", str(last.keys().map(name))); ok(gaps[gaps.size() / 2] <= 32, "they follow each other at once", "typical %d ticks" % gaps[gaps.size() / 2]); ok(far < 0.9, "the first two stay on the spot", "%.2f m" % far)
	# what the fourth move is good for: metres won toward the hoop, sideways and away, and how far the man in front is moved
	var F := {}
	for i in 6:
		var sum := [0.0, 0.0, 0.0]; var c := 0
		for sd in 8:
			m = duel(i, 2, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 5.9) if Roster.LIST[i].id in ["rocco", "bao"] else Vector2(-4, 5), 170 + sd); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var o := m.players[1]; p.chain = 3; p.chain_at = m.tick; p.chain_last = -1; its[0].skill = K.COMBO; m.step(its); its[0].skill = 0; var from := p.pos; var stood := o.pos; var n := 0
			while n < 60 and not (p.act == p.signature()[1] and p.t > 20): m.step(its); n += 1
			if m.owner == 0: sum[0] += from.y - p.pos.y; sum[1] += absf(p.pos.x - from.x); sum[2] += o.pos.distance_to(stood); c += 1
		F[Roster.LIST[i].id] = sum.map(func(x: float) -> float: return snappedf(x / maxf(c, 1), 0.01))
	ok(F.mika[0] < -0.7 and F.imani[1] > 0.9 and F.lok[0] > 0.6 and F.rocco[2] > 0.25 and F.bao[2] > 0.35, "each fourth move does another job (forward, sideways, man moved; m)", str(F))
	# every move does what its name says
	for c: Array in [["hop forward", K.HOP, Vector2(0, -1), 1.3, 0], ["step-back", K.STEPBACK, Vector2(0, 1), 0.9, 0], ["crossover", K.CROSS, Vector2.ZERO, 0.6, 1], ["in and out", K.INOUT, Vector2.ZERO, 0.35, 1]]:
		m = duel(0, 5, Vector2(0, 6.8), Vector2.ZERO, Vector2(-7, 10)); var its := [Intent.new(), Intent.new()]; var p := m.players[0]
		for t in 38: its[0].move = c[2]; its[0].skill = c[1] if t == 0 else 0; m.step(its)
		var d := p.pos - Vector2(0, 6.8); var go: float = absf(d.x) if c[4] == 1 else d.dot(c[2]); ok(go > c[3], "%s covers ground" % c[0], "%.2f m" % go)
	# linked straight into the next thing
	for sk: int in [K.CROSS, K.HOP, K.STEPBACK, K.COMBO, K.INOUT, K.BEHIND, K.SPIN]:
		var res := []
		for want: String in ["SHOT", "PASS"] + ([] if sk == K.STEPBACK else ["FINISH"]):
			m = duel(0, 5, Vector2(0, 3.8 if want == "FINISH" else 6.9), Vector2.ZERO, Vector2(-7, 10)); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var at := -1
			if want == "PASS": m = MatchSim.new(); m.setup(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), 5, {"first": 0}); its = []; for i in 6: its.append(Intent.new())
			if want == "PASS":
				for i in 400:
					if m.phase == MatchSim.Phase.LIVE and m.owner == 0: break
					m.step(its)
				m.cleared = true; p = m.players[0]
			for t in 90:
				its[0].skill = sk if t == 0 else 0; its[0].move = Vector2(0, -1) if want == "FINISH" else Vector2.ZERO; its[0].sprint = want == "FINISH"; var press: bool = t > 3 and (t % 8 < 6 or not p.act in PlayerSim.DRIBBLES); its[0].shoot = want != "PASS" and press; its[0].pass_ball = want == "PASS" and press; m.step(its)
				if at < 0 and (want == "FINISH" and p.act in [Act.LAYUP, Act.DUNK] or want == "SHOT" and p.act == Act.SHOT and not p.info.get("wait", false) or want == "PASS" and p.act == Act.PASS): at = t; break
			res.append(at)
		ok(res.min() >= 0 and res.max() <= (34 if sk == K.SPIN else 30), "SHOOT, PASS and a finish flow out of %s" % K.keys()[sk], "ticks after the press %s" % [res])
	# rhythm pays
	var broke := [0, 0]
	for sd in 80:
		for c in 2:
			m = duel(sd % 6, (sd + 1) % 6, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 5.75), 200 + sd); var its := [Intent.new(), Intent.new()]; var n := 0; var ev := []
			for t in 130:
				var free := not m.players[0].busy() or Moves.move_done(m.players[0], 1.0); its[0].skill = 0
				if free and t % 2 == 0 and n < (4 if c else 1): its[0].skill = ([K.COMBO, K.COMBO, K.CROSS, K.HOP][n] if c else K.CROSS); n += 1
				its[1].guard = true; its[1].move = (m.players[0].pos + Vector2(0, -1.3) - m.players[1].pos).limit_length(1.0); m.step(its); ev.append_array(types(m)); m.events.clear()
			broke[c] += int("ANKLES" in ev)
	ok(broke[1] > broke[0] and broke[1] >= 8 and broke[1] <= 60, "a chain shakes a defender off more often than one move, not always", "of 80: one %d, chain %d" % broke)

## Every move at every moment of the dribble: how long until it starts, and how far in the in-and-out brings the ball.
func _wait_and_swing() -> void:
	var worst := {}; var inside := -1.0
	for a: int in [K.COMBO, K.INOUT, K.HOP, K.CROSS, K.HESI, K.BEHIND, K.STEPBACK, K.SPIN]:
		for run: bool in [false, true]:
			for press in 30:
				var m := duel(1, 2, Vector2(0.4, 8.0), Vector2.ZERO, Vector2(-6, 10)); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; its[0].move = Vector2(0.5, 0)
				for t in 30: m.step(its)
				its[0].move = Vector2(0.9, -0.4) if run else Vector2.ZERO; its[0].sprint = run
				for t in 20 + press: m.step(its)
				its[0].skill = a; m.step(its); its[0].skill = K.NONE; var n := 0
				while p.info.get("wait", false) and n < 60: m.step(its); n += 1
				var key := "%d%s" % [a, " running" if run else ""]; worst[key] = maxi(worst.get(key, 0), n)
				if a == K.INOUT and p.act == Act.INOUT and not run:
					var hand: float = p.info.side; var least := 1.0
					while p.act == Act.INOUT: m.step(its); least = minf(least, hand * (Court.flat(m.ball.pos) - p.pos).dot(p.right()))
					inside = maxf(inside, least)
	print("longest wait ", worst.values().max()); ok(worst.values().max() <= 14, "a dribble move starts within 14 ticks wherever the ball is", str(worst)); ok(inside < 0.12, "in-and-out swings the ball to the middle", "%.2f m from the middle" % inside)

func _timing() -> void:
	for d: float in [4.6, 6.9]:
		var res := {}
		for ms: float in [0.0, 24.0, -24.0, 90.0, 110.0, -90.0]:
			var got := 0; var sw := 0; var r := RandomNumberGenerator.new(); r.seed = 9; var f := Vector3(0, 2.3, d); var tc := Shooting.timing_class(ms); var sg := Shooting.sigma(d, tc, 0.0)
			for i in 400:
				var t := Shooting.apply_error(f, Vector3(0, Court.HOOP_Y, 0), Shooting.bias(ms, d) + sg * Shooting.trunc_gauss(r), Shooting.side(sg, tc, 0.0) * Shooting.trunc_gauss(r)); var b := BallSolver.new(); b.pos = f; b.vel = Shooting.launch(f, t, 4.0); b.rot = Shooting.back(b.vel); b.gate.reset(f); var touch := false
				for k in 240:
					b.step(1.0 / 60.0); touch = touch or b.hit_rim or b.hit_board
					if b.gate.scored or b.hit_floor: break
				got += int(b.gate.scored); sw += int(b.gate.scored and not touch)
			res[ms] = [got / 4.0, sw / 4.0]
		ok(res[0.0][0] >= 95.0 and res[24.0][0] >= 95.0 and res[-24.0][0] >= 95.0, "open and perfect goes in, %.1f m" % d, str(res[0.0])); ok(res[90.0][0] <= 22.0 and res[110.0][0] <= 12.0 and res[90.0][1] <= 6.0, "too late hardly ever goes in and does not swish, %.1f m" % d, "%s" % [res])

func _ults() -> void:
	var m := duel(0, 5, Vector2(0, 7.0), Vector2.ZERO, Vector2(-7, 10)); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; p.energy = 99.0; its[0].ult = true; m.step(its); ok(p.ult == 0 and m.events.any(func(e: Dictionary) -> bool: return e.type == "REJECTED" and e.values().has("ENERGY")), "no signature move before the energy is full, and the reason is the energy", str(m.events))
	its[0].ult = false; m.step(its); Ult.gain(m, p, 5.0); m.events.clear(); its[0].ult = true; m.step(its); ok(p.ult > 0 and p.energy == 0.0 and "ULT" in types(m), "full energy fires it and uses it up"); Ult.gain(m, p, 50.0); ok(p.energy == 0.0, "nothing fills while it runs")
	var kinds := {}; for c: Dictionary in Roster.LIST: kinds[c.ult] = 1
	ok(kinds.size() == Roster.LIST.size(), "every character has his own", str(kinds.keys()))
	# points and helpers fill it
	m = duel(1, 5, Vector2(0, 7.0), Vector2.ZERO, Vector2(-7, 10)); m.scored(3, 0, {"kind": Act.SHOT, "assist": -1, "swish": true}); ok(m.players[0].energy == 38.0, "a three gives 38", str(m.players[0].energy))
	# sky: from far, over a man in the lane
	var sky := 0
	for sd in 6:
		m = duel(3, 5, Vector2(0.4, 6.3), Vector2(0, -4), Vector2(0.1, 2.2), sd); p = m.players[0]; p.energy = 100.0; its = [Intent.new(), Intent.new()]; its[0].ult = true; m.step(its); var ev := []
		for t in 120: its[0].ult = false; its[0].move = (-p.pos).normalized(); its[0].sprint = true; its[0].shoot = t > 6; its[1].shoot = p.act == Act.DUNK and p.t > p.info.takeoff; m.step(its); ev.append_array(types(m)); m.events.clear()
		sky += int("DUNK" in ev and "BASKET" in ev)
	ok(sky >= 5, "sky: a dunk from 6 m over the defender", "%d of 6" % sky)
	m = duel(5, 1, Vector2(0, 3.0), Vector2.ZERO, Vector2(0, 1.6)); p = m.players[0]; p.energy = 100.0; its = [Intent.new(), Intent.new()]; its[0].ult = true; m.step(its); ok(m.players[1].act == Act.STUMBLE, "quake: the man next to him loses his feet")
	m = duel(2, 1, Vector2(0, 5.0), Vector2(0, -5), Vector2(0, 3.4)); p = m.players[0]; p.energy = 100.0; its = [Intent.new(), Intent.new()]; its[0].ult = true; its[0].move = Vector2(0, -1); its[0].sprint = true; var y := 9.0
	for t in 45: m.step(its); its[0].ult = false; y = p.pos.y
	ok(y < 2.4 and m.players[1].act in [Act.STUMBLE, 0], "bull: he runs through the defender", "%.1f m from the rim" % y)
	m = duel(0, 1, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 5.7)); p = m.players[0]; p.energy = 100.0; its = [Intent.new(), Intent.new()]; its[0].ult = true; m.step(its); its[0].ult = false; its[0].skill = K.CROSS; var st := p.stamina
	for t in 25: m.step(its); its[0].skill = 0
	ok("ANKLES" in types(m) and p.stamina >= st - 0.5, "phantom: one move shakes the defender off, free of stamina")
	var up := []; var tries := 0          # the Owner, 2026-12-23: the other signature moves always end in a basket, so this one always puts the man in front on the floor
	for sk: int in [K.CROSS, K.INOUT, K.HESI, K.BEHIND, K.SPIN, K.STEPBACK, K.HOP, K.COMBO]:
		for how: String in ["set", "slides", "reaches", "jumps", "stumbles", "far"]:
			for who_: int in [1, 5]:
				m = duel(0, who_, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 4.6 if how == "far" else 5.7), sk * 7 + who_); p = m.players[0]; var o := m.players[1]; p.ult = 300; its = [Intent.new(), Intent.new()]; its[1].guard = true; tries += 1
				for t in 6: m.step(its)
				match how:
					"slides": o.vel = Vector2(2.4, 0); its[1].move = Vector2(1, 0)
					"reaches": o.start(Act.STEAL)
					"jumps": o.start(Act.BLOCK); o.t = PlayerSim.LOAD; o.jump(o.hop_h())
					"stumbles": o.start(Act.STUMBLE)
				its[0].skill = sk; var fell := false; m.owner = 0
				for t in 60: m.step(its); its[0].skill = 0; fell = fell or o.act == Act.FALL
				if not fell: up.append("%s against %s, he %s" % [Intent.Skill.keys()[sk], o.data.id, how])
	ok(up.is_empty(), "phantom: every dribble move puts the man in front on the floor, whatever he does", "%d tries, still up: %s" % [tries, ", ".join(up.slice(0, 6))])
	var rain := [0, 0]
	for sd in 120:
		for c in 2:
			m = duel(1, 5, Vector2(0, 7.0), Vector2.ZERO, Vector2(0, 5.9), 300 + sd); p = m.players[0]; if c: p.ult = 300
			p.start(Act.SHOT, {"wait": false, "assist": -1}); p.t = Moves.ideal(p); BallPlay.release_shot(m, p, 44.0); rain[c] += int(m.shot.tc == 0)
	ok(rain[1] == 120 and rain[0] == 0, "rain: a slightly late shot counts as perfect", str(rain))
	m = MatchSim.new(); m.setup(Roster.LIST.slice(4, 6) + [Roster.LIST[0]], Roster.LIST.slice(0, 3), 5, {"first": 0}); its = []; for i in 6: its.append(Intent.new())
	for i in 400:
		if m.phase == MatchSim.Phase.LIVE and m.owner == 0: break
		m.step(its)
	BallPlay.give(m, m.players[0]); m.offense = 0; m.cleared = true; m.players[0].energy = 100.0; its[0].ult = true; m.step(its); its[0].ult = false; its[0].pass_ball = true; var marked := false
	for t in 90: m.step(its); its[0].pass_ball = t < 2; marked = marked or m.players[1].mark > 0 or m.players[2].mark > 0
	ok(marked and m.players[0].ult == 0, "gift: the receiver gets the golden chance")
	var it := Intent.new(); it.ult = true; it.move = Vector2(0, 1); var rp := Replay.new(); rp.begin([{}], [], 1, {}); rp.record([it]); var back := Intent.new(); rp.intents(0, [back]); ok(back.ult and not back.alert, "a replay keeps the button")

func _net() -> void:
	for kind: String in ["swish", "three", "rim", "layup", "dunk"]:
		var top := []
		for fps: float in [60.0, 30.0]:
			var h := Hoop.new(); root.add_child(h); h.splash(kind); h.sp.ph = 0.0; var up := 0.0; var low := 0.0; var last := 0.0
			for i in int(fps * 2.6):
				h.step(Vector3(5, 1, 5), Vector3.ZERO, 1.0 / fps); var s := 0.0; for k in range(h.D.size() - Hoop.COLS, h.D.size()): s += (h.D[k].y - h.rest[k].y) / Hoop.COLS
				up = maxf(up, s); low = minf(low, s); last = absf(s)
			top.append([up, low, last]); h.free()
		ok(top[0][0] > (0.28 if kind in ["swish", "three", "dunk"] else 0.15) and top[0][1] < -0.05 and top[0][2] < 0.005, "%s: the net is pulled long, whips up and comes to rest" % kind, "%.0f cm up, %.0f cm down" % [top[0][0] * 100, -top[0][1] * 100]); ok(absf(top[0][0] - top[1][0]) < 0.05, "the same at 30 frames a second", "%.2f %.2f" % [top[0][0], top[1][0]])

## Just inside and just outside the three-point line there is one colour each: no wave touches the line.
func _court() -> void:
	for c: String in Stage.COURTS:
		var im := (load("res://assets/env/court_%s.jpg" % c) as Texture2D).get_image(); if im.is_compressed(): im.decompress()
		var at := func(x: float, z: float) -> Color:
			var s := Vector3.ZERO; var u := Vector2((x + 9.0) / 18.0 * im.get_width(), (z + 3.0) / 14.4 * im.get_height())
			for i in 9: var q := im.get_pixel(int(u.x) + (i % 3 - 1) * 2, int(u.y) + (i / 3 - 1) * 2); s += Vector3(q.r, q.g, q.b) / 9.0
			return Color(s.x, s.y, s.z)
		var worst := 0.0
		for r: float in [6.40, 6.55, 7.0]:
			var l: Array[Color] = []
			for i in 60: var a := lerpf(-1.2, 1.2, i / 59.0); l.append(at.call(sin(a) * r, cos(a) * r))
			for i in range(1, l.size()): worst = maxf(worst, absf(l[i].h - l[i - 1].h) if absf(l[i].h - l[i - 1].h) < 0.5 else 0.0)
		ok(worst < 0.045, "no paint touches the three-point line, " + c, "largest change of hue %.3f" % worst)

func _show() -> void:                                         # close-up, still picture and the clock of the match
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 11, {"human": -1}); var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); await process_frame
	run.happened.emit({"type": "BASKET", "team": 0, "who": 0, "pts": 3, "kind": Act.SHOT, "swish": true, "tc": 0, "assist": -1}); ok(v.close_t == 0.0 and v.close_k == "three" and v.close.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "a basket opens the net close-up")
	var put_on := func(c: CharModel) -> bool: return c.mesh.layers & MatchView.CLOSE_MAN != 0          # CR-087 FS-06: the net first, then the one who made it, and he alone
	var net_first := not v.close_man(); for i in 40: v._process(1.0 / 60.0)
	var alone := 0; for c in v.chars: alone += int(put_on.call(c))
	var head := v._head(v.chars[0]); ok(net_first and v.close_man() and v.close_who == 0 and put_on.call(v.chars[0]) and alone == 1 and v.close_cam.is_position_in_frustum(head) and v.anims[0].joy > 0.0, "then it shows the man who scored, and nobody else", "%d on the layer" % alone)
	for i in 50: v._process(1.0 / 60.0)
	alone = 0; for c in v.chars: alone += int(put_on.call(c))
	ok(alone == 0 and v.close_who < 0, "afterwards nobody is on the layer of the close-up")
	ok(v.close.render_target_update_mode == SubViewport.UPDATE_DISABLED and absf(v.cam.fov - v.FOV) < 0.3, "it closes by itself and costs nothing afterwards")
	run.happened.emit({"type": "BASKET", "team": 1, "who": 4, "pts": 2, "kind": Act.DUNK, "swish": false, "tc": 0, "assist": -1}); ok(v.close_man() and v.close_who == 4 and v.close_cam.cull_mask & MatchView.CLOSE != 0, "a dunk shows the man and the ring at once"); for i in 95: v._process(1.0 / 60.0)
	run.happened.emit({"type": "ULT", "who": 0, "kind": "phantom"}); var t := run.sim.tick; var calls := [0]; run.held = func() -> void: calls[0] += 1
	for i in 26: run._physics_process(0.0)
	var still := run.sim.tick == t; run._physics_process(0.0); ok(still and run.sim.tick == t + 1 and calls[0] == 1, "the picture holds for a signature move, then goes on from the same tick"); run.free(); v.free()
