extends SceneTree
## CR-028 F: alley-oop, tip-in, hook shot, ways to pass and to block, each in staged situations.
const Act := PlayerSim.Act
var n_ok := 0; var n_bad := 0
func ok(c: bool, what: String, note := "") -> void:
	if c: n_ok += 1
	else: n_bad += 1
	print("%s  %s  %s" % ["PASS" if c else "FAIL", what, note])
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var only: String = a[0] if a.size() > 0 else ""
	for k: String in ["oop", "cut", "tip", "hook", "pass", "block", "bull", "under", "lay", "ai"]: if only == "" or only == k: call("_" + k)
	print("plays: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(1 if n_bad else 0)

static func stage(home: Array, away: Array, at: Array, sd: int) -> MatchSim:
	var m := MatchSim.new(); m.setup(home.map(Roster.by_id), away.map(Roster.by_id), sd, {"first": 0}); var its := []; for p in m.players: its.append(Intent.new())
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	for i in m.players.size(): var p := m.players[i]; p.pos = at[i]; p.was = p.pos; p.vel = Vector2.ZERO; p.act = Act.NONE; p.info = {}; p.face = Court.yaw(-p.pos)
	if m.owner != 0: m.owner = 0; BallPlay.give(m, m.players[0])          # the check goes to the best handler, the scene wants the first man
	m.ball.pos = BallPlay.hold_point(m.players[0]); m.hold_blend = 0; m.events.clear(); return m

## One alley-oop: the cutter runs from the wing, the passer throws it high after a third of the way. Returns what became of it.
func _try_oop(by: String, to: String, near: float, sd: int) -> Dictionary:
	var sx := 1.0 if sd % 2 else -1.0; var r := RandomNumberGenerator.new(); r.seed = sd * 7 + 1; var from := Vector2(5.0 * sx, r.randf_range(2.5, 5.0))
	var m := stage([by, to], ["rocco", "bao"], [Vector2(-3.5 * sx, r.randf_range(5.5, 7.5)), from, Vector2(-6.5 * sx, 9.0), Vector2(-6.8, 0.0) if near > 5.0 else from], sd); var its := []; for p in m.players: its.append(Intent.new())
	var got := {"thrown": false, "caught": false, "in": false, "slam": false, "gap": 0.0, "blocked": false}
	for i in 220:
		var c := m.players[1]; its[1].move = -c.pos.normalized(); its[1].sprint = true
		its[0].pass_ball = c.pos.length() < 4.6 and not got.thrown and m.owner == 0; its[0].pass_kind = 3; its[0].pass_to = 1
		if near < 5.0: var d := m.players[3]; if not d.busy(): d.pos = c.pos - c.pos.normalized() * near if c.pos.length() > 1.6 else d.pos; d.vel = c.vel; its[3].guard = true; its[3].shoot = c.air and c.y > 0.25
		m.step(its)
		for e: Dictionary in m.events:
			if e.type == "PASS" and e.st == "oop": got.thrown = true
			if e.type == "PASS" and e.st != "oop": got.gap = 99.0; return got
			if e.type == "CATCH" and e.get("st", "") == "oop": got.caught = true; got.gap = m.ball.pos.distance_to(m.players[1].hand())
			if e.type == "BLOCK": got.blocked = true
			if e.type == "DUNK": got.slam = true
			if e.type == "BASKET" and e.get("oop", false): got.in = true; return got
			if e.type in ["CHECK", "OUT", "FOUL"] : return got
		m.events.clear()
	return got
## The high pass does not arrive (CR-110): cut out or knocked away `after` ticks. Does he still jump for it?
func _cut() -> void:
	for how: String in ["taken", "knocked away"]:
		var n := 0; var jumped := 0; var late := 0; var reaching := 0; var stuck := 0
		for sd in 60:
			var sx := 1.0 if sd % 2 else -1.0; var r := RandomNumberGenerator.new(); r.seed = sd * 7 + 1; var its := []
			var m := stage(["lok", "bao"], ["rocco", "mika"], [Vector2(-3.5 * sx, r.randf_range(5.5, 7.5)), Vector2(5.0 * sx, r.randf_range(2.5, 5.0)), Vector2(-6.5 * sx, 9.0), Vector2(-6.8, 0.0)], sd); for p in m.players: its.append(Intent.new())
			var c := m.players[1]; var gone := -1; var in_air := false; var after := 3 + sd % 40
			for i in 200:
				its[1].move = -c.pos.normalized(); its[1].sprint = true; its[0].pass_ball = c.pos.length() < 4.6 and gone < 0 and m.owner == 0; its[0].pass_kind = 3; its[0].pass_to = 1; m.step(its)
				if gone < 0 and m.bstate == MatchSim.B.PASS and m.passing.kind == 3: gone = i
				if gone >= 0 and i == gone + after:
					if m.bstate != MatchSim.B.PASS: break
					in_air = c.air; n += 1; late += int(in_air)
					if how == "taken": m.ball.pos = m.players[3].hand(); BallPlay.gain(m, m.players[3], "INTERCEPT")
					else: m.passing = {}; BallPlay.set_free(m, MatchSim.B.LOOSE, Vector3(4.0 * sx, 2.0, 5.0))
				if gone >= 0 and i == gone + after + 2 and in_air: reaching += int(c.info.has("oop") and not c.info.get("lost", false))
				if gone >= 0 and i > gone + after + 1 and not in_air and c.info.has("oop"): stuck += int(not c.air); jumped += int(c.air); if c.air: break
				if m.phase != MatchSim.Phase.LIVE or gone >= 0 and i > gone + after + 60: break
		ok(n >= 40 and late >= 5 and n - late >= 20, "CUT the pass is %s, before and after he has jumped" % how, "%d, %d in the air" % [n, late])
		ok(jumped == 0 and stuck == 0, "CUT %s before he jumps: he stays down and plays on" % how, "jumped %d, still running for it %d ticks" % [jumped, stuck]); ok(reaching == 0, "CUT %s while he is in the air: his hands let it go" % how, str(reaching))
func _oop() -> void:
	var free := {}; var hard := {}
	for to: String in ["imani", "bao", "rocco", "chiu", "lok"]:
		for near: float in [9.0, 0.75]:
			var n := 0; var c := 0; var g := 0; var s := 0
			for sd in 160:
				var q := _try_oop("lok" if to != "lok" else "chiu", to, near, sd)
				if q.thrown: n += 1; c += int(q.caught); g += int(q.in); s += int(q.slam)
			(free if near > 5.0 else hard)[to] = float(g) / maxi(n, 1); print("  oop to %-6s %s: thrown %d, caught %d, slammed %d, in %.0f %%" % [to, "alone  " if near > 5.0 else "guarded", n, c, s, 100.0 * g / maxi(n, 1)]); ok(n > 100, "%s gets the pass thrown" % to, str(n))
	for to: String in ["imani", "bao", "rocco"]: ok(free[to] >= 0.45 and free[to] <= 0.75, "F1 %s alone finishes 45-75 %%" % to, "%.0f %%" % (free[to] * 100.0))
	ok(free.imani > free.lok, "F1 the leaper is better at it than the guard", "%.2f %.2f" % [free.imani, free.lok]); ok(hard.values().max() <= 0.30, "F1 with a man on him at most 30 %", str(hard))

## A miss comes down beside the ring in front of one man, d metres from the middle of the hoop. hold: he keeps the button down.
func _try_tip(id: String, d: float, hold: bool, sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = sd * 13 + 5; var a := r.randf_range(-1.2, 1.2); var at := Vector2(sin(a), cos(a)) * d; var m := stage([id, "mika"], ["rocco", "chiu"], [at, Vector2(-5, 7), Vector2(5, 8), Vector2(6, 7)], sd)
	var its := []; for p in m.players: its.append(Intent.new())
	var p := m.players[0]; var out := {"put": false, "slam": false, "in": false, "reb": false, "far": 0.0}; var b := at + p.fwd() * 0.25
	m.ball.pos = Vector3(b.x, 3.45, b.y); BallPlay.set_free(m, MatchSim.B.REBOUND, Vector3(0, 1.4, 0)); m.last_touch = 0; m.shot = {}; m.free_age = 6
	for i in 130:
		var th := sqrt(2.0 * p.hop_h() / Court.G) * 0.8 + PlayerSim.LOAD * Court.TICK; var yb := m.ball.pos.y + m.ball.vel.y * th - 0.5 * Court.G * th * th
		var go: bool = p.act == Act.NONE and m.owner < 0 and yb < p.grab + p.hop_h() * 0.95; its[0].shoot = go or hold and p.act == Act.REBOUND
		m.step(its)
		for e: Dictionary in m.events:
			if e.type == "PUTBACK": out.put = true; out.slam = e.slam; out.far = p.pos.length()
			if e.type == "GAIN" and e.how == "REBOUND": out.reb = true
			if e.type == "BASKET" and e.get("put", false): out["in"] = true
			if e.type in ["BASKET", "CHECK", "OUT"]: return out
		m.events.clear()
	return out
func _tip() -> void:
	var rate := {}; var far := 0.0; var slams := {}
	for id: String in ["bao", "imani", "chiu", "lok"]:
		var n := 0; var g := 0; var s := 0
		for sd in 200:
			var q := _try_tip(id, 0.8 + 0.6 * (sd % 10) / 10.0, true, sd)
			if q.put: n += 1; g += int(q["in"]); s += int(q.slam); far = maxf(far, q.far)
		rate[id] = float(g) / maxi(n, 1); slams[id] = s; print("  tip %-6s put back %d of 200, slammed %d, in %.0f %%" % [id, n, s, 100.0 * rate[id]])
	var late := 0; var wide := 0; var plain := 0
	for sd in 80: late += int(_try_tip("bao", 0.9, false, sd).put); var w := _try_tip("bao", 2.1, true, sd); wide += int(w.put); plain += int(w.reb)
	ok(late == 0, "F2 without the button he comes down with the ball", str(late)); ok(wide == 0 and plain > 20, "F2 never from more than 1.6 m", "%d put back, %d rebounds" % [wide, plain]); ok(far < 1.6, "F2 farthest put-back", "%.2f m" % far)
	ok(rate.bao > rate.lok or rate.imani > rate.lok, "F2 the rating decides", str(rate)); ok(rate.bao > 0.4 and rate.bao < 0.95, "F2 not a sure thing", "%.2f" % rate.bao); ok(slams.imani + slams.bao > 0 and slams.lok == 0 and slams.chiu == 0, "F2 only a dunker slams it", str(slams))

func _hook() -> void:
	var used := {}
	for id: String in ["bao", "chiu", "rocco", "lok", "mika", "imani"]:
		used[id] = 0; var m := stage([id, "mika"], ["bao", "chiu"], [Vector2(0.4, 2.2), Vector2(-5, 7), Vector2(0.2, 1.2), Vector2(6, 7)], 3)
		for i in 300: used[id] += int(Finish.layup(m, m.players[0]) == "hook")
	print("  hook chosen out of 300: ", used); ok(used.bao > 30 and used.chiu > 30, "F3 the big men use it"); ok(used.lok == 0 and used.mika == 0 and used.imani == 0, "F3 the small ones never")
	var blk := {"hook": 0, "jump": 0}; var got := {"hook": 0, "jump": 0}; var n := {"hook": 0, "jump": 0}
	for k: String in ["hook", "jump"]:
		for sd in 240:
			Finish.force = "hook" if k == "hook" else ""; var r := RandomNumberGenerator.new(); r.seed = sd; var at := Vector2(r.randf_range(-1.6, 1.6), r.randf_range(1.8, 2.6)); var m := stage(["chiu", "mika"], ["rocco", "bao"], [at, Vector2(-5, 7), Vector2(6, 7), at - at.normalized() * 0.95], sd)
			var its := []; for p in m.players: its.append(Intent.new())
			var p := m.players[0]; var o := m.players[3]; o.face = Court.yaw(p.pos - o.pos); var due: int = (Moves.ideal(p) if k == "jump" else 0) - 6 - sd % 14; var done := false          # he leaves the floor 6 to 19 ticks before the ball does, for both kinds alike
			for i in 170:
				if k == "hook" and i == 0: m.db = {}; Moves._start_layup(m, p, 1.0); due += int(p.info.rel); m.bstate = MatchSim.B.HELD; m.dribble_used = true
				if k == "jump" and i == 0: p.start(Act.SHOT, {})
				its[0].shoot = k == "jump" and p.act == Act.SHOT and p.t < Moves.ideal(p); its[3].guard = true; its[3].shoot = i >= due and i < due + 3
				m.step(its)
				for e: Dictionary in m.events:
					if e.type == "BLOCK": blk[k] += 1; done = true
					if e.type == "BASKET": got[k] += 1; done = true
					if e.type in ["CHECK", "OUT", "REBOUND", "LOOSE"]: done = true
				m.events.clear()
				if done: break
			n[k] += 1
	Finish.force = ""; print("  guarded by bao at 0.95 m: hook blocked %d, in %d; jumper blocked %d, in %d of %d" % [blk.hook, got.hook, blk.jump, got.jump, n.hook]); ok(blk.hook < blk.jump and blk.jump > 15, "F3 a hook is harder to block than a jump shot", str(blk)); ok(got.hook > 30, "F3 and it does go in", str(got))

func _pass() -> void:
	var seen := {}; var loose := 0; var worst := 0.0; var jump := 0.0; var fast := ""; var same := 0; var pairs := 0; var weak := {}
	for id: String in ["lok", "bao"]:
		var last := ""
		for sd in 240:
			var r := RandomNumberGenerator.new(); r.seed = sd * 3 + 2; var a := r.randf_range(-PI, PI); var m := stage([id, "mika"], ["mika" if sd % 2 else "rocco", "chiu"], [Vector2(0, 5), Vector2(0, 5) + Vector2(sin(a), cos(a)) * 4.0, Vector2(0, 5) + Vector2(sin(a + 0.9), cos(a + 0.9)) * 1.8, Vector2(7, 9)], sd)
			var its := []; for p in m.players: its.append(Intent.new())
			var p := m.players[0]; p.last_pass = last; var was := Vector3.INF
			for i in 80:
				its[0].pass_ball = i == 1; its[0].pass_to = 1; its[0].pass_kind = 0; m.step(its)
				if p.act == Act.PASS and m.owner == 0:
					var gap := m.ball.pos.distance_to(BallPlay.hold_point(p)); if p.t >= p.info.get("rel", 7) - 1: worst = maxf(worst, gap)
					if was != Vector3.INF and was.distance_to(m.ball.pos) > jump: jump = was.distance_to(m.ball.pos); fast = "%s %s tick %d of %s" % [id, p.info.get("st", "waiting"), p.t, p.info.get("rel")]
				was = m.ball.pos if m.owner == 0 and p.act == Act.PASS else Vector3.INF; var out := false
				for e: Dictionary in m.events:
					if e.type == "PASS": (seen if id == "lok" else weak)[e.st] = (seen if id == "lok" else weak).get(e.st, 0) + 1; pairs += 1; same += int(e.st == last); last = e.st
					if e.type == "CATCH" or e.type in ["STEAL", "OUT", "LOOSE"]: loose += int(e.type != "CATCH"); out = true
				m.events.clear()
				if out: break
	print("  passes of lok ", seen, ", of bao ", weak, "; same as the one before: %d of %d; lost %d" % [same, pairs, loose]); ok(seen.size() == 5, "F4 a playmaker has five ways", str(seen.keys())); ok(not weak.has("behind") and not weak.has("nolook"), "F4 a poor passer keeps it simple", str(weak.keys()))
	ok(same < pairs * 0.4, "F4 not always the same twice"); ok(pairs > 460, "F4 every press is a pass", str(pairs)); ok(worst < 0.12, "F4 the ball stays in the hands up to the release", "%.3f m" % worst); ok(jump < 0.24, "F4 and moves no faster than in the old chest pass (0.22)", "%.3f m in one tick, %s" % [jump, fast]); ok(loose < pairs * 0.12, "F4 open passes arrive", str(loose))

func _block() -> void:
	var path := {}; var n := {}; var wrong := 0; var inn := 0
	for sd in 300:
		var near := sd % 2 == 0; var r := RandomNumberGenerator.new(); r.seed = sd; var at := Vector3(r.randf_range(0.38, 0.75) * (1.0 if sd % 4 else -1.0), r.randf_range(2.85, 3.3), r.randf_range(-0.2, 0.1)) if near else Vector3(r.randf_range(-3, 3), 2.7, r.randf_range(2.5, 5.0)); var m := stage(["lok", "mika"], ["bao", "chiu"], [Vector2(at.x, at.z + 0.6), Vector2(-5, 7), Vector2(at.x, at.z + 0.3), Vector2(6, 7)], sd)
		var its := []; for p in m.players: its.append(Intent.new())
		m.ball.pos = at; m.players[2].start(Act.BLOCK); m.players[2].jump(0.6); m.players[2].y = 0.5; BallPlay._do_block(m, m.players[2], 0); var st := ""
		for e: Dictionary in m.events: if e.type == "BLOCK": st = e.st
		wrong += int(st == "pin" and not near) + int(st != "pin" and near); n[st] = n.get(st, 0) + 1; var board := false; var held: bool = m.owner == 2; var at18 := at; m.events.clear()
		for i in (90 if st == "pin" else 18):
			m.step(its)
			for e: Dictionary in m.events: board = board or e.type == "BOARD"
			if m.events.any(func(e: Dictionary) -> bool: return e.type == "BASKET"): inn += 1; break
			if i == 17: at18 = m.ball.pos
			m.events.clear()
		path[st] = path.get(st, Vector3.ZERO) + Vector3(Court.flat(at18).distance_to(Court.flat(at)), float(board), float(held))
	for st: String in path: path[st] /= n[st]
	print("  blocks ", n, "; [way of the ball in 0.3 s, off the board, in his hands] ", path); ok(n.size() == 3, "F6 three kinds of block", str(n)); ok(wrong == 0, "F6 pinned only at the board"); ok(inn <= n.pin * 0.03, "F6 a pinned ball does not drop in", "%d of %d" % [inn, n.pin]); ok(path.pin.y > 0.9 and path.swat.y < 0.1 and path.grab.z > 0.95 and path.swat.z == 0.0 and path.swat.x > path.pin.x, "F6 the ball goes three different ways")

## A charging bull throws a man out of his way, he does not run through him (KI-41): standing, backing off and already stumbling, hit in the middle or on the side.
func _bull() -> void:
	var worst := 0.0; var who := ""; var n := 0
	for id: String in ["lok", "mika", "imani", "chiu", "bao"]:
		for off: float in [-0.35, -0.12, 0.0, 0.2, 0.4]:
			for back: float in [0.0, 2.4]:
				var m := stage(["rocco", "lok"], [id, "mika" if id != "mika" else "lok"], [Vector2(0, 7.0), Vector2(-7, 8), Vector2(off, 5.2), Vector2(7, 2)], 7); var its := []; for p in m.players: its.append(Intent.new())
				var a := m.players[0]; var b := m.players[2]; m.cleared = true; a.ult = 300; a.vel = Vector2(0, -5.0); b.vel = Vector2(0, -back); if back > 0.0: b.start(Act.STUMBLE)
				for t in 60:
					its[0].move = Vector2(0, -1); its[0].sprint = true; m.step(its); if m.phase != MatchSim.Phase.LIVE: break
					var o := a.radius + b.radius - a.pos.distance_to(b.pos); n += int(o > -0.06)
					if o > worst and absf(a.y - b.y) < 1.2: worst = o; who = "%s off %.2f back %.1f tick %d" % [id, off, back, t]
	ok(n > 0 and worst < 0.06, "KI-41 a charge throws the man aside", "deepest overlap %.1f cm (%s), %d ticks of contact" % [worst * 100.0, who, n])

## CR-029 D1 (Owner, 2026-12-23): a lay-up is laid over the iron or against the glass, not thrown over the top of the board.
func _lay() -> void:
	var hoop := Vector3(0, Court.HOOP_Y, 0); var miss := 0; var n := 0; var glass := 0; var off := 0
	for d: float in [0.46, 0.6, 0.8, 1.0, 1.4]: for y: float in [2.45, 2.7, 2.9, 3.1, 3.3]: for a: float in [0.0, 0.5, 0.9, 1.2, -0.7, -1.2]:
		var f := Vector3(sin(a) * d, y, cos(a) * d)
		for v: Vector3 in [Shooting.lay(f, hoop, 0.30), Shooting.bank(f, hoop)]:
			if v == Vector3.ZERO: continue
			var b := BallSolver.new(); b.pos = f; b.vel = v; b.rot = Shooting.back(v, Shooting.BACK_LAY); b.gate.reset(f); n += 1; glass += int(v == Shooting.bank(f, hoop)); for i in 150: b.step(1.0 / 120.0); if b.gate.scored: break
			miss += int(not b.gate.scored); if v == Shooting.bank(f, hoop): off += int(not b.hit_board)
	ok(miss <= n / 50 and glass > 60 and off == 0, "without an error it drops, straight or off the glass", "%d of %d missed, %d off the glass" % [miss, n, glass])
	var tops := []; var boards := 0; var laid := 0; var made := 0
	for g in 16:
		var m := MatchSim.new(); var ai := AIDirector.new(); var L := Roster.LIST; m.setup([L[0], L[2], L[4]], [L[1], L[3], L[5]], 7000 + g, {"target": 21}); ai.setup(m, [2, 2, 2, 2, 2, 2], 7100 + g); var its := []; for i in 6: its.append(Intent.new())
		var fly := false; var top := 0.0
		while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
			ai.think(m, its); m.step(its)
			for e: Dictionary in m.events:
				if e.type == "SHOT": fly = e.kind == Act.LAYUP and m.players[e.who].act == Act.LAYUP and not str(e.st) in ["floater", "hook", "tip"] and not m.players[e.who].info.has("ct"); top = m.ball.pos.y; laid += int(fly)
				elif e.type == "BASKET" and fly: made += 1
			if fly: top = maxf(top, m.ball.pos.y); if m.bstate != MatchSim.B.SHOT or m.shot.get("board", false) or m.shot.get("rim", false): fly = false; tops.append(top - Court.HOOP_Y); boards += int(m.shot.get("board", false))
			m.events.clear()
	tops.sort(); var mid: float = tops[tops.size() / 2]; var most: float = tops[int(tops.size() * 0.95)]
	ok(tops.size() > 60 and mid > 0.15 and mid < 0.45, "the ball goes a hand's breadth over the ring", "half of them under %.2f m, of %d" % [mid, tops.size()]); ok(most < 0.80, "none is thrown over the top of the board, 0.90 m above the ring", "19 of 20 under %.2f m, the highest %.2f" % [most, tops[-1]]); ok(boards * 100 >= laid * 15, "some are laid against the glass", "%d of %d" % [boards, laid])

## CR-029 (KI-43): under the ring there is no way in. The ball leaves the hand at a speed a hand can give, and it never goes up through the net.
func _under() -> void:
	var top := 0.0; var where := Vector2.ZERO; var bad := 0
	for i in 700: for j in 20: for e: float in ([4.0, 13.0, 23.0] if i < 300 else [4.0]): var from := Vector3(i * 0.01, 1.5 + j * 0.1, 0.0); var v := Shooting.launch(from, Vector3(0, Court.HOOP_Y, 0), e); bad += int(not v.is_finite()); if v.length() > top: top = v.length(); where = Vector2(from.x, from.y)
	ok(bad == 0 and top < 12.5, "no throw from anywhere is faster than a man can throw", "%.1f m/s from %s" % [top, where])
	var through := 0; var lost := 0; var n := 0
	for i in 60:
		var m := stage(["lok"], ["bao"], [Vector2(0.3, 0.6), Vector2(-6, 8)], i + 1); var p := m.players[0]; var a := TAU * i / 60.0; var l := 0.02 + 0.20 * (i % 7) / 6.0
		p.pos = Vector2(cos(a), sin(a)) * (l + 0.27); p.start(Act.LAYUP, {"takeoff": 0, "rel": 1, "side": 1.0, "v": Vector2.ZERO, "h": 0.5, "spot": p.pos, "assist": -1, "feet": p.pos, "tap": true, "st": "overhand", "lost": true})
		m.ball.pos = Vector3(cos(a) * l, 2.45 + 0.05 * (i % 9), sin(a) * l); BallPlay.release_shot(m, p, 50.0); n += 1; var was := m.ball.pos
		for k in 60:
			m.ball.step(Court.TICK)
			if m.ball.invalid: lost += 1; break
			if was.y < Court.HOOP_Y and m.ball.pos.y >= Court.HOOP_Y and Court.flat(m.ball.pos).length() < Court.RIM_INNER: through += 1; break
			was = m.ball.pos
	ok(lost == 0, "the ball never breaks loose from the world", "%d of %d" % [lost, n]); ok(through == 0, "it does not go up through the ring", "%d of %d" % [through, n])
	Finish.force = "reverse"; var under := 0; var rev := 0
	for i in 60:
		var r := RandomNumberGenerator.new(); r.seed = i; var sx := 1.0 if i % 2 else -1.0; var m := stage(["lok"], ["bao"], [Vector2(sx * r.randf_range(0.9, 3.0), r.randf_range(-0.6, 1.2)), Vector2(-6 * sx, 8)], i + 1); var p := m.players[0]; p.vel = -p.pos.normalized() * r.randf_range(1.0, 6.0); Moves._start_layup(m, p, sx); var its := [Intent.new(), Intent.new()]
		for k in 90:
			var at := m.ball.pos; m.step(its)
			if m.events.any(func(e: Dictionary) -> bool: return e.type == "SHOT"): rev += 1; under += int(Court.flat(at).length() < 0.35 and at.y < Court.HOOP_Y); break
			m.events.clear()
	Finish.force = ""; ok(rev >= 50 and under <= rev / 20, "a reverse lay-up is let go on the far side, not under the ring", "%d of %d" % [under, rev])

func _ai() -> void:
	var a := OS.get_cmdline_user_args(); var c := {}; var t := 0; var mat := 10; var g0: int = int(a[1]) if a.size() > 1 else 0          # plays.gd -- ai 10: the next ten matches
	var all_blocks := func() -> bool: return ["swat", "pin", "grab"].all(func(s: String) -> bool: return c.get("block " + s, 0) > 0)
	for g in range(g0, g0 + mat * 4):
		if g >= g0 + mat and (a.size() > 2 or all_blocks.call()): break          # a ball plucked out of the air comes about once in ten matches: up to thirty more are played until one is seen, and only that is looked for in them
		var ids := [0, 1, 2, 3, 4, 5]; var r := RandomNumberGenerator.new(); r.seed = 90 + g
		for i in range(5, 0, -1): var j := r.randi() % (i + 1); var x: int = ids[i]; ids[i] = ids[j]; ids[j] = x
		var L := ids.map(func(i: int) -> Dictionary: return Roster.LIST[i]); var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(L.slice(0, 3), L.slice(3, 6), 500 + g, {"target": 0, "time": 180.0}); ai.setup(m, [4, 4, 4, 4, 4, 4], 600 + g); var its := []; for i in 6: its.append(Intent.new())
		while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
			ai.think(m, its); m.step(its)
			for e: Dictionary in m.events:
				var k: String = {"PASS": "pass ", "BLOCK": "block ", "SHOT": "shot "}.get(e.type, "") + str(e.get("st", "")) if e.type in ["PASS", "BLOCK", "SHOT"] else "PUTBACK" if e.type == "PUTBACK" else "oop in" if e.type == "BASKET" and e.get("oop", false) else "put in" if e.type == "BASKET" and e.get("put", false) else "oop caught" if e.type == "CATCH" and e.get("st", "") == "oop" else ""
				if k != "" and (g < g0 + mat or k.begins_with("block ") and not c.has(k)): c[k] = c.get(k, 0) + 1
			m.events.clear()
		if g < g0 + mat: t += m.tick
	if a.size() > 2: c["matches"] = mat; for k: String in c: print("COUNT|%s|%d" % [k, c[k]])
	if a.size() > 2: return          # judged together with the other sets by plays.py
	var keys := c.keys(); keys.sort(); for k: String in keys: print("  ai %-16s %5.2f a match of 3 minutes" % [k, float(c[k]) / mat])
	ok(c.get("pass oop", 0) >= mat, "F1 the AI throws them", str(c.get("pass oop", 0))); ok(c.get("PUTBACK", 0) >= 2, "F2 the AI puts misses back", str(c.get("PUTBACK", 0))); ok(c.get("shot hook", 0) >= 2, "F3 the AI uses the hook", str(c.get("shot hook", 0)))
	ok(["chest", "one", "behind", "nolook", "over"].all(func(s: String) -> bool: return c.get("pass " + s, 0) > 0), "F4 all ways of passing in play"); ok(all_blocks.call(), "F6 all blocks in play")
