extends SceneTree
## Skill moves (SPEC-FB-001, FB-SKILL-01): each one alone, each one against a marker, and what the SKILL button picks.
##   godot --headless --path game -s ../tests/fb_skill.gd [-- alone | duel | pick]
const A := FbPlayer.Act
const K := FbIntent.Skill
var bad := 0
var sd := 100
var its: Array = []
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var part := a[0] if a.size() else ""
	if part in ["", "alone"]: _alone()
	if part in ["", "pick"]: _pick()
	if part in ["", "duel"]: _duel()
	print("fb_skill: %d failed" % bad); quit(1 if bad else 0)
func scene(home: Array, away: Array) -> FbSim:
	var m := FbSim.new(); sd += 1; m.setup(home.map(FbRoster.by_id), away.map(FbRoster.by_id), sd, {"free": true, "first": 0}); its.clear()
	for p in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	m.events.clear(); m.circle = -1; m.direct = -1; m.began = -999; return m
func put(m: FbSim, i: int, at: Vector2, u: Vector2, v := 0.0) -> FbPlayer: var p := m.players[i]; p.pos = at; p.face = FbPitch.yaw(u); p.look = p.face; p.vel = u * v; return p
func give(m: FbSim, i: int) -> void:
	var p := m.players[i]; m.ball.place(p.pos + p.fwd() * 0.45 + p.right() * 0.13); m.ball.vel = FbPitch.up(p.vel); m.ball.spin = FbBall.rolling(p.vel); m.owner = i; m.last_touch = i; p.touched = m.tick - 20; m.fresh()
static func nam(k: int) -> String: return K.keys()[k]

func _alone() -> void:
	for k: int in FbSkill.MOVES:
		var n := 0; var began := 0; var kept := 0; var late := []; var off := []; var reach := []; var jump := 0; var side := 0; var len_ := []; var wait := []
		for id: String in ["lok", "chiu", "bao", "imani"]:
			for v: float in [0.0, 2.5, 4.2]:
				for s: int in [-1, 1]:
					n += 1; var m := scene([id], []); var p := put(m, 0, Vector2(-7, -1.0 * s), Vector2.RIGHT, v); give(m, 0); its[0].move = Vector2.RIGHT * (0.0 if v == 0.0 else 1.0); its[0].sprint = v > 4.0
					for i in (12 if v > 0.0 else 3): m.step(its)
					m.events.clear(); its[0].move = Vector2.RIGHT.rotated(0.5 * s) if v > 0.0 else Vector2.RIGHT.rotated(0.4 * s) * 0.6; its[0].skill = k; var t0 := m.tick; var plan := []; var at0 := m.tick; var seen := 0; var u := Vector2.ZERO; var ended := -1
					for j in 110:
						var b := m.ball.pos; var sp := m.ball.vel.length(); m.step(its); its[0].skill = K.NONE
						if b.distance_to(m.ball.pos) > maxf(sp, m.ball.vel.length()) * FbPitch.TICK + 0.02: jump += 1
						if p.act == A.SKILL and plan.is_empty(): plan = p.info.touches.duplicate(true); at0 = m.tick - p.t; began += 1; u = p.info.u; wait.append(m.tick - t0)
						if seen < plan.size():
							for e in m.events:
								if e.type == "TOUCH" and p.act == A.SKILL: late.append(absi(m.tick - at0 - plan[seen][0])); off.append(m.ball.pos.distance_to(plan[seen][2])); reach.append(m.ball.flat().distance_to(p.pos)); seen += 1; if seen == plan.size(): break
						m.events.clear()
						if not plan.is_empty() and p.act != A.SKILL and ended < 0: ended = j; len_.append(m.tick - at0)
						if ended >= 0 and j > ended + 34: break
					kept += int(m.owner == 0 and seen == plan.size() and plan.size() > 0); if u != Vector2.ZERO: side += int((p.pos - Vector2(-7, -1.0 * s)).dot(Vector2(0, s)) > 0.2)
		late.sort(); off.sort(); reach.sort(); len_.sort(); wait.sort()
		ok(began >= n - 1 and kept >= began * 0.88 and jump == 0 and late.size() > 0 and late[-1] == 0 and off[int((off.size() - 1) * 0.95)] < 0.16 and reach[-1] < 0.71, "%s: touches when and where they were announced, and he keeps the ball" % nam(k),
			"%d of %d begun, %d kept; %.0f to %.0f ticks long, waits up to %d; off P95 %.2f m, foot to ball most %.2f m, to the right side %d" % [began, n, kept, len_[0], len_[-1], wait[-1], off[int((off.size() - 1) * 0.95)], reach[-1], side])

func _pick() -> void:
	for c: Array in [["nobody near, stick forward", Vector2(0, 5), 3.0, Vector2.RIGHT, [K.STEP_OVER]], ["a man 2 m in front", Vector2(2.0, 0.1), 3.0, Vector2.RIGHT, [K.STEP_OVER]], ["the same at speed", Vector2(2.4, 0.1), 5.2, Vector2.RIGHT, [K.BODY_FEINT]], ["a man right in front", Vector2(1.1, 0.1), 3.0, Vector2.RIGHT, [K.ROULETTE]], ["the same, stick to the side", Vector2(1.2, 0.1), 2.0, Vector2(0.1, 1), [K.CROQUETA]], ["stick back", Vector2(1.4, 0.0), 2.5, Vector2.LEFT, [K.DRAG_BACK]], ["standing, a man in front, no stick", Vector2(1.3, 0), 0.0, Vector2.ZERO, [K.DRAG_BACK]]]:
		var m := scene(["lok"], ["rocco"]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT, c[2]); put(m, 1, p.pos + c[1], Vector2.LEFT); give(m, 0); p.it.move = c[3]; var r := FbSkill.pick(m, p, K.AUTO); ok(r[0] in c[4], "AUTO: %s" % c[0], "%s side %d" % [nam(r[0]), r[1]])
	var m := scene(["lok"], ["rocco"]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT, 3.0); put(m, 1, Vector2(-1.2, 0.5), Vector2.LEFT); p.it.move = Vector2.RIGHT; ok(FbSkill.pick(m, p, K.AUTO)[1] == -1, "and away from the man")
	p.pos = Vector2(-3, 6.9); m.players[1].pos = Vector2(-1.2, 6.6); ok(FbSkill.pick(m, p, K.AUTO)[1] == -1, "but not into the boards")

## The marker is an AI of level 3. Past: 1.2 m nearer to the goal than he is, or for the drag-back, which is a turn away from him, 1.8 m of room, with the ball, within 1.6 s.
func _duel() -> void:
	var all := {}
	for k: int in [K.NONE] + FbSkill.MOVES.keys():
		var s := ""; var worst := 1.0; var best := 0.0; var fooled := 0; var tried := 0; var sum := 0.0; var lost := 0
		for how: String in ["waits", "comes", "tackles"]:
			var past := 0; var n := 40
			for i in n:
				var ids := ["lok", "mika", "rocco", "imani", "chiu", "bao"]; var m := scene([ids[i % 6]], [ids[(i + 1 + i / 6) % 6]]); if m.players[1].data.id == m.players[0].data.id: m = scene([ids[i % 6]], [ids[(i + 3) % 6]])
				var ai := FbAI.new(); ai.setup(m, [3, 3], 7 + i); var v: float = [1.5, 3.0, 4.5][i % 3]; var p := put(m, 0, Vector2(-2, 0), Vector2.RIGHT, v); var o := put(m, 1, Vector2(-2 + {"waits": 2.2, "comes": 2.8, "tackles": 1.5}[how], (i % 5 - 2) * 0.12), Vector2.LEFT, {"waits": 0.0, "comes": 3.2, "tackles": 0.5}[how]); give(m, 0); var won := false; var gone := false; var side := 0; var end := 999
				for j in 96:
					ai.think(m, its, [0]); its[0].clear(); its[0].move = Vector2.RIGHT; its[0].sprint = v > 2.0 or j > 25; if j == 1: its[0].skill = k
					if p.act == A.SKILL: side = p.info.side; end = j
					elif j < end + 26 and side != 0: its[0].move = Vector2.RIGHT.rotated(0.75 * side)          # round him, as a player would
					if k == K.DRAG_BACK: its[0].move = Vector2.LEFT if j < 40 else Vector2(0.3, 1.0)
					if how == "tackles" and j == 6: its[1].tackle = true
					m.step(its); fooled += m.events.filter(func(e: Dictionary) -> bool: return e.type == "FOOLED").size(); m.events.clear()
					if m.owner == 1 or m.owner == -1 and m.last_touch == 1: gone = true; break
					if j > 20 and m.owner == 0 and p.act != A.SKILL and (p.pos.distance_to(o.pos) > 1.8 if k == K.DRAG_BACK else o.pos.distance_to(FbPitch.goal(0)) > p.pos.distance_to(FbPitch.goal(0)) + 0.9): won = true; break
				past += int(won); lost += int(gone); tried += 1
			var q := past / float(n); worst = minf(worst, q); best = maxf(best, q); sum += q; s += "%s %d%%  " % [how, q * 100]
		all[k] = sum / 3.0; print("%-13s %s fooled %d%%, lost %d%%" % [nam(k), s, 100 * fooled / tried, 100 * lost / tried]); if k != K.NONE: ok(worst <= 0.70, "%s does not work everywhere" % nam(k), "worst %.0f%%, best %.0f%%" % [worst * 100, best * 100])
	var better := 0; for k: int in all: better += int(k != K.NONE and all[k] > all[K.NONE] + 0.04)
	ok(better >= 5, "moves help against a marker", "%d of %d better than just running (%.0f%%)" % [better, all.size() - 1, all[K.NONE] * 100])
	# he learns
	var m := scene(["lok"], ["rocco"]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT, 3.0); var o := put(m, 1, Vector2(-1, 0), Vector2.LEFT); var q0 := FbSkill.odds(p, o, K.STEP_OVER); p.shown[100 + K.STEP_OVER] = 3; ok(FbSkill.odds(p, o, K.STEP_OVER) < q0 - 0.3, "the same trick again and again stops working", "%.2f, then %.2f" % [q0, FbSkill.odds(p, o, K.STEP_OVER)])
	p.shown.clear(); var tl := FbSkill.odds(p, o, K.STEP_OVER); p = put(m, 0, Vector2(-3, 0), Vector2.RIGHT, 3.0); p.r.technique = 0.2; p.r.dribbling = 0.2; ok(FbSkill.odds(p, o, K.STEP_OVER) < tl - 0.2, "and a clumsy man fools fewer", "%.2f" % FbSkill.odds(p, o, K.STEP_OVER))
	m = scene(["lok"], []); p = put(m, 0, Vector2(-10, 0), Vector2.RIGHT, 2.0); give(m, 0); var n := 0; for i in 600: its[0].move = Vector2.RIGHT.rotated(i * 0.01); its[0].skill = K.STEP_OVER; m.step(its); n += m.events.filter(func(e: Dictionary) -> bool: return e.type == "SKILL").size(); m.events.clear()
	ok(n <= 16 and n > 2, "nobody can string them together without end", "%d in 10 s, stamina left %.2f" % [n, p.stamina])
