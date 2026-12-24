extends SceneTree
## The football itself: ball at the feet, first touch, passes, shots, duels and the life of a match, in small scenes (SPEC-FB-001: FB-BALL, FB-CTRL, FB-CORE).
##   godot --headless --path game -s ../tests/fb_play.gd [-- part]          part: ball, kick, duel, match
const A := FbPlayer.Act
const DT := 1.0 / 60.0
var bad := 0
var sd := 1
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func pct(a: Array, k: float) -> float:
	if a.is_empty(): return NAN
	a.sort(); return a[int((a.size() - 1) * k)]
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var part := a[0] if a.size() else ""
	if part in ["", "ball"]: _ball()
	if part in ["", "kick"]: _kick(); _first_time()
	if part in ["", "duel"]: _duel()
	if part in ["", "match"]: _match()
	print("fb_play: %d failed" % bad); quit(1 if bad else 0)

# ---- a stage for small scenes ----
var its: Array = []
func man(id: String, more := {}) -> Dictionary:
	var d := FbRoster.by_id(id)
	for k: String in more: d.fb[k] = more[k]
	return d
func scene(home: Array, away := [], opts := {}) -> FbSim:
	var m := FbSim.new(); var o := {"free": true, "first": 0}; o.merge(opts, true); sd += 1; m.setup(home, away, sd, o); its.clear()
	for p in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	m.events.clear(); m.circle = -1; m.direct = -1; return m
func put(m: FbSim, i: int, at: Vector2, face: Vector2, v := Vector2.ZERO) -> FbPlayer: var p := m.players[i]; p.pos = at; p.face = FbPitch.yaw(face); p.look = p.face; p.vel = v; return p
func give(m: FbSim, i: int) -> void:          # he has it, half a metre in front of him
	var p := m.players[i]; m.ball.place(p.pos + p.fwd() * 0.45 + p.right() * 0.13); m.ball.vel = FbPitch.up(p.vel); m.ball.spin = FbBall.rolling(p.vel); m.owner = i; m.last_touch = i; p.touched = m.tick - 20; p.foot_last = -1; m.fresh()
func go(m: FbSim, n: int, f: Callable = Callable()) -> Array:
	var ev := []
	for i in n:
		if f.is_valid(): f.call(i)
		m.step(its); ev.append_array(m.events); m.events.clear()
	return ev
func has(ev: Array, type: String, id := -9) -> bool: return ev.any(func(e: Dictionary) -> bool: return e.type == type and (id == -9 or e.id == id))
func first(ev: Array, type: String) -> Dictionary:
	for e: Dictionary in ev: if e.type == type: return e
	return {}

func _ball() -> void:
	# contacts in a real match
	var jump := 0; var far := []; var alt := [0, 0]; var frame := 0; var lead := []; var whole := []; var early := 0; var n := 0; var turn := 0
	for g in 2:
		var all := FbRoster.all(); var m := FbSim.new(); var ai := FbAI.new(); m.setup(all.slice(g, g + 3), all.slice(g + 3, 6) + all.slice(0, g), 50 + g); ai.setup(m, [3, 3, 3, 3, 3, 3], 60 + g); its.clear(); for p in m.players: its.append(FbIntent.new())
		var known := {}; var last := {}; var moved := true
		while m.phase != FbSim.Phase.OVER and m.tick < 9000:
			var b := m.ball.pos; var v := m.ball.vel; var plan := {}
			for p in m.players: if not p.next_touch.is_empty(): plan[p.id] = p.next_touch.duplicate()
			ai.think(m, its); m.step(its)
			var push := 0.0; var other := false          # a body and then the boards in one and the same step: in between the ball was faster than before and after it, by the speed of the knock. A body alone: the speed after the step contains the knock
			for h: Array in m.ball.hits: push += float(h[1]) if h[0] == "BODY" else 0.0; other = other or h[0] != "BODY"
			if not other: push = 0.0
			if m.live() and b.distance_to(m.ball.pos) > (maxf(v.length(), m.ball.vel.length()) + push) * DT + 0.02: jump += 1
			for p in m.players:
				if p.next_touch.is_empty(): known.erase(p.id); continue
				var k: int = p.next_touch.tick
				if known.get(p.id, [-1])[0] != k: known[p.id] = [k, m.tick]
			for e in m.events:
				if e.type in ["TOUCH", "TRAP", "PASS", "SHOT"]:
					var p := m.players[e.id]; far.append(Vector2(m.ball.pos.x, m.ball.pos.z).distance_to(p.pos)); n += 1
					if e.type == "TOUCH":
						if plan.has(p.id): frame += int((plan[p.id].at as Vector3).distance_to(m.ball.pos) > 0.05); lead.append(plan[p.id].tick - known.get(p.id, [0, m.tick])[1] if known.has(p.id) and known[p.id][0] == plan[p.id].tick else 12)
						if last.has(p.id): var gap: int = m.tick - last[p.id][0]; var st := gap / p.step_ticks(maxf(p.vel.length(), 1.5)); alt[int(last[p.id][1] != e.foot)] += int(p.act != A.SKILL); whole.append(absf(st - roundf(st)) if st < 3.0 else 0.0)
					if e.type in ["TOUCH", "TRAP"]: last[p.id] = [m.tick, e.foot]
					else: last.clear()
				elif e.type in ["STEAL", "GOAL", "STUMBLE"]: last.clear()
			m.events.clear()
	ok(jump == 0, "the ball only ever moves at its own speed", "%d contacts looked at" % n)
	ok(pct(far, 1.0) < 0.98 and pct(far, 0.95) < 0.62, "a foot is at the ball at every contact", "ball from the body P50 %.2f, P95 %.2f, most %.2f m (tackles and dribbles)" % [pct(far, 0.5), pct(far, 0.95), pct(far, 1.0)])
	ok(frame == 0, "a dribble touch happens where it was announced")
	ok(alt[1] > alt[0] * 6 and alt[1] > 100, "the feet take turns (a skill move has its own order of feet, see fb_skill)", "%d changes, %d times the same foot" % [alt[1], alt[0]])
	# one man alone: sprint against jog, and a sharp turn
	var out := {}
	for fast: bool in [false, true]:
		var m := scene([man("lok")]); put(m, 0, Vector2(-11, 0), Vector2.RIGHT); give(m, 0); var d := []; var t := []; var last := 0; var ahead := []
		for i in 200:
			its[0].clear(); its[0].move = Vector2.RIGHT; its[0].sprint = fast; m.step(its); d.append(m.ball.flat().distance_to(m.players[0].pos))
			for e in m.events: if e.type == "TOUCH": t.append(m.tick - last); last = m.tick
			if not m.players[0].next_touch.is_empty(): ahead.append(m.players[0].next_touch.tick - m.tick)
			m.events.clear(); if m.players[0].pos.x > 8.0: break
		out[fast] = [pct(d.slice(40), 0.9), pct(t.slice(1), 0.5), m.players[0].vel.length()]; ok(m.owner == 0, "%s with the ball he keeps it" % ("sprinting" if fast else "jogging"), "%.1f m/s" % out[fast][2])
	ok(out[true][0] > out[false][0] + 0.2 and out[true][1] > out[false][1] * 1.7, "at a sprint he pushes it further and touches it less often", "%.2f m every %d ticks, jogging %.2f m every %d" % [out[true][0], out[true][1], out[false][0], out[false][1]])
	var m := scene([man("lok")]); put(m, 0, Vector2(-8, 0), Vector2.RIGHT); give(m, 0); var bend := 0; var v0 := Vector2.ZERO; var touch := false; var asked := 0; var turned := 0; var body := 0
	for i in 160:
		its[0].clear(); its[0].move = Vector2.RIGHT if i < 60 else Vector2(0, 1); if i == 60: asked = m.tick
		var f := m.players[0].face; var v := m.players[0].vel; m.step(its); touch = m.events.any(func(e: Dictionary) -> bool: return e.type in ["TOUCH", "TRAP"]); m.events.clear()
		if i > 60 and body == 0 and (absf(wrapf(m.players[0].face - f, -PI, PI)) > 0.005 or (m.players[0].vel - v).length() > 0.03): body = m.tick - asked
		if i > 60 and not touch and v0.length() > 0.5 and m.ball.flat_vel().length() > 0.5 and absf(v0.angle_to(m.ball.flat_vel())) > 0.05: bend += 1
		if turned == 0 and i > 60 and m.ball.flat_vel().normalized().dot(Vector2(0, 1)) > 0.8: turned = m.tick - asked
		v0 = m.ball.flat_vel()
	ok(bend == 0 and turned > 0 and turned <= 40, "a sharp turn: the ball turns at a touch and only there", "after %.2f s" % (turned * DT))
	ok(body > 0 and body <= 3, "and his body answers the stick at once", "%d ticks" % body)
	# first touch: rating, speed, pressure
	var miss := {}
	for r: int in [40, 65, 90]: miss[r] = _first_touch(r, 11.0, false)
	ok(miss[40] > miss[65] and miss[65] > miss[90] and miss[40] > miss[90] + 0.10, "a first touch of a hard pass fails by rating", "40: %.0f%%, 65: %.0f%%, 90: %.0f%%" % [miss[40] * 100, miss[65] * 100, miss[90] * 100])
	var soft := _first_touch(65, 6.0, false); var hard := _first_touch(65, 16.0, false); var press := _first_touch(65, 11.0, true)
	ok(soft < miss[65] and hard > miss[65] + 0.08, "and by the speed of the ball", "6 m/s %.0f%%, 11 m/s %.0f%%, 16 m/s %.0f%%" % [soft * 100, miss[65] * 100, hard * 100])
	ok(press > miss[65] + 0.03, "and with a man at his back", "%.0f%%" % (press * 100))
	# loose ball: whoever is nearer has it first
	var near := 0
	for i in 60:
		var q := scene([man("lok")], [man("lok")]); put(q, 0, Vector2(-1.6, 0), Vector2.RIGHT); put(q, 1, Vector2(2.6, 0), Vector2.LEFT); q.ball.place(Vector2(0, 0)); q.fresh(); q.owner = -1; q.passing = {}
		var ev := go(q, 60, func(_i: int) -> void: its[0].move = Vector2.RIGHT; its[1].move = Vector2.LEFT; its[0].sprint = true; its[1].sprint = true); var f: Dictionary = first(ev, "TRAP"); near += int(f.get("id", -1) == 0)
	ok(near >= 58, "a loose ball goes to the man who gets a foot there first", "%d of 60" % near)

func _first_touch(r: int, v: float, close: bool) -> float:
	var fail := 0; var n := 160
	for i in n:
		var m := scene([man("rocco", {"control": r})], [man("rocco")]); put(m, 0, Vector2(4, 0), Vector2.LEFT); put(m, 1, Vector2(5.0, 0.2) if close else Vector2(12, 6), Vector2.LEFT); m.players[1].lock = 1 << 30
		m.ball.place(Vector2(-3, 0.1)); m.ball.vel = Vector3(v, 0, 0); m.ball.spin = FbBall.rolling(Vector2(v, 0)); m.fresh(); m.owner = -1; m.last_touch = -1
		var ev := go(m, 80); var e: Dictionary = first(ev, "TRAP"); fail += int(e.is_empty() or not e.ok)
	return fail / float(n)

func _kick() -> void:
	# the button works at once, the ball leaves exactly at the contact
	var m := scene([man("chiu"), man("lok"), man("mika")]); put(m, 0, Vector2(-6, 0), Vector2.RIGHT, Vector2(3, 0)); put(m, 1, Vector2(0, -4), Vector2.LEFT); put(m, 2, Vector2(0, 4), Vector2.LEFT); give(m, 0); go(m, 20, func(_i: int) -> void: its[0].move = Vector2.RIGHT)
	var wait := 0; var left := -1; var p := m.players[0]; var at := Vector3.ZERO; var good := false; var hit := 0
	for i in 40:
		its[0].move = Vector2(1, 0.7); its[0].pass_ball = i < 3; var b := m.ball.pos; m.step(its)
		if wait == 0 and p.act == A.PASS: wait = i + 1; hit = p.info.hit
		if p.act == A.PASS and p.t == hit: good = m.ball.pos.distance_to(p.info.at) < 0.001 and m.ball.vel.length() > 4.0 and p.info.dir == m.ball.vel; at = m.ball.pos; left = 0
		elif left == 0: left = 1; good = good and absf(b.distance_to(m.ball.pos) - m.ball.vel.length() * DT) < 0.02
	var ev := m.events.duplicate(); m.events.clear()
	ok(wait > 0 and wait <= 3, "from the button to the swing", "%d ticks" % wait); ok(hit >= 8 and good, "in the frame of the contact the ball is still at the foot with its new speed, then it goes", "contact at tick %d" % hit)
	ok(first(ev, "PASS").get("to", -1) == 2, "the pass goes to the man the stick points at")
	its[0].clear(); ev = go(m, 70); ok(has(ev, "TRAP", 2) and first(ev, "TRAP").ok, "and he gets it, without anybody steering him")
	# a defender in the lane
	var cut := 0; var through := 0; var banks := 0; var n := 40
	for i in n:
		m = scene([man("rocco"), man("lok")], [man("rocco")]); put(m, 0, Vector2(-5, 0), Vector2.RIGHT); put(m, 1, Vector2(4, 0), Vector2.LEFT); put(m, 2, Vector2(0, 0), Vector2.LEFT); give(m, 0); ev = go(m, 110, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].pass_ball = j < 3; its[0].pass_to = 1); banks += int(first(ev, "PASS").get("bank", false))
		if has(ev, "INTERCEPT", 2) or first(ev, "TRAP").get("id", -1) == 2 or not has(ev, "TRAP", 1): cut += 1
		elif not first(ev, "PASS").get("bank", false): through += 1
	ok(through <= 2, "nothing goes straight through a defender in the lane", "%d of %d; %d were played off the boards, %d were cut out" % [through, n, banks, cut])
	ok(banks > n / 2, "with the lane shut and the boards open he plays it off the boards", "%d of %d" % [banks, n])
	# lofted over him
	var over := 0
	for i in n:
		m = scene([man("chiu"), man("lok")], [man("lok")]); put(m, 0, Vector2(-6, 0), Vector2.RIGHT); put(m, 1, Vector2(5, 0), Vector2.LEFT); put(m, 2, Vector2(-1, 0), Vector2.LEFT); give(m, 0); ev = go(m, 130, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].pass_ball = j < 3; its[0].pass_to = 1; its[0].pass_kind = FbIntent.PassKind.LOFTED); over += int(first(ev, "TRAP").get("id", -1) == 1)
	ok(over > n * 0.6, "a lofted pass goes over him", "%d of %d" % [over, n])
	# what makes a shot stray (the mean of 90 shots is only good to 0.36 degrees, of 270 to 0.21)
	var base := _spread({}, 270); var weak := _spread({"foot": -1}); var poor := _spread({"finishing": 40, "shooting": 40}); var run := _spread({"run": 6.0}); var close := _spread({"man": true}); var wide := _spread({"face": 1.2})
	ok(poor[0] > base[0] * 1.4, "a poor shooter strays more", "%.1f against %.1f degrees" % [poor[0], base[0]]); ok(weak[0] > base[0] * 1.15, "the weaker foot strays more", "%.1f" % weak[0]); ok(close[0] > base[0] * 1.2, "a man close by makes it stray", "%.1f" % close[0]); ok(run[0] > base[0] * 1.08, "a shot at full speed strays more", "%.1f" % run[0]); ok(wide[0] > base[0] * 1.08, "a shot across the body strays more", "%.1f" % wide[0])
	var tap := _spread({"hold": 4}); ok(base[1] > tap[1] + 4.0 and base[1] < 31.0, "holding the button makes it harder", "%.1f and %.1f m/s" % [tap[1], base[1]])
	ok(absf(base[2]) < 1.2, "on average it goes where he points, not to the goal", "%.1f degrees off" % base[2]); var side := _spread({"aim": Vector2(0.4, 1.0)}); ok(absf(side[2]) < 2.0, "also when that is nowhere near the goal", "%.1f degrees off" % side[2])
	# kinds of kick by the height of the ball
	for c: Array in [["SHOT", 0.11, 0.0, Vector2.RIGHT], ["VOLLEY", 0.8, 2.9, Vector2.RIGHT], ["HEADER", 1.9, 3.6, Vector2.RIGHT], ["BICYCLE", 1.5, 4.2, Vector2.LEFT]]:
		var seen := {}
		for i in 24:
			m = scene([man("imani")]); p = put(m, 0, Vector2(6, 0), c[3]); m.ball.place(p.pos + p.fwd() * 5.0, c[1]); m.ball.vel = FbPitch.up(-p.fwd() * 7.0, c[2]); m.last_touch = 0; m.owner = -1; m.fresh(); m.passing = {"by": 0, "to": 0, "tick": m.tick, "at": p.pos, "bank": false}
			ev = go(m, 80, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].shoot = j < 9 + i % 5); var e: Dictionary = first(ev, "SHOT"); if not e.is_empty(): seen[A.keys()[e.kind]] = seen.get(A.keys()[e.kind], 0) + 1
		ok(seen.get(c[0], 0) >= 12, "ball at that height and he " + {"SHOT": "shoots first time", "VOLLEY": "hits a volley", "HEADER": "heads it", "BICYCLE": "goes for the bicycle kick"}[c[0]], str(seen))
	m = scene([man("lok")]); put(m, 0, Vector2(6, 0), Vector2.LEFT); give(m, 0); ev = go(m, 60, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].shoot = j < 8); ok(first(ev, "SHOT").get("kind", 0) == A.BACKHEEL, "with his back to where he points he uses the heel", str(first(ev, "SHOT").get("kind", 0)))
	# chip and curl
	var high := [0.0]; m = scene([man("lok")]); put(m, 0, Vector2(4, 0), Vector2.RIGHT); give(m, 0); go(m, 90, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].shoot = j < 12; its[0].chip = true; high[0] = maxf(high[0], m.ball.pos.y)); ok(high[0] > 1.9, "a chip goes over a man", "%.1f m" % high[0])
	var bow := []
	for c: float in [-1.0, 0.0, 1.0]:
		m = scene([man("mika")]); put(m, 0, Vector2(3, 0), Vector2.RIGHT); give(m, 0); var off := 0.0; var from := Vector2.ZERO; var path := []
		for j in 90:
			its[0].clear(); its[0].move = Vector2.RIGHT; its[0].shoot = j < roundi(0.7 * FbKick.FULL); its[0].curl = c; m.step(its); if has(m.events, "SHOT"): from = m.ball.flat(); path = [from]
			if path.size() and m.ball.pos.x < 12.9 and path[-1].x < m.ball.pos.x: path.append(m.ball.flat())
			m.events.clear()
		for q: Vector2 in path: var d: Vector2 = path[-1] - path[0]; var o: float = (q - path[0]).cross(d.normalized()); if absf(o) > absf(off): off = o
		bow.append(off)
	ok(bow[0] * bow[2] < 0.0 and absf(bow[0]) > 0.18 and absf(bow[2]) > 0.18 and absf(bow[1]) < 0.12, "curl bends the way of a shot to either side", "%.2f, %.2f, %.2f m off the straight line" % bow)
	# the ball is taken away while he swings
	m = scene([man("bao")]); put(m, 0, Vector2(0, 0), Vector2.RIGHT); give(m, 0); ev = go(m, 60, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].shoot = j < 10; if j == 16: m.ball.vel = Vector3(0, 0, 9); m.fresh())
	ok(has(ev, "MISS_KICK") and not has(ev, "SHOT"), "if the ball is gone when the leg comes through, he kicks air")

## Shots from the same place: spread of the direction (degrees), speed, mean error.
## SHOOT without the ball: a loose ball or a pass near him is struck first time, however long the button is held.
func _first_time() -> void:
	for kind: String in ["a ball that rolls towards him", "a ball that rolls across", "a pass from the side", "a ball that bounces"]:
		var yes := []
		for hold: int in [4, 12, 22]:
			var shots := 0
			for i in 12:
				var m := scene([man(["mika", "bao", "imani", "rocco"][i % 4]), man("chiu")], [man("lok")]); var p := put(m, 0, Vector2(4.5 + 0.08 * i, 0.25 * (i - 6)), Vector2.RIGHT); put(m, 1, Vector2(-9, -5), Vector2.RIGHT); put(m, 2, Vector2(-11, 5), Vector2.RIGHT); var b := p.pos + Vector2(2.4, 0.13 * (i - 6)); var v := (p.pos - b).normalized() * 4.0
				if kind.ends_with("across"): b = p.pos + Vector2(1.6, -2.6); v = Vector2(0, 4.5)
				if kind.begins_with("a pass"): b = p.pos + Vector2(3.0, -5.5); v = (p.pos + Vector2(0.6, 0) - b).normalized() * 9.0
				m.ball.place(b); m.ball.vel = FbPitch.up(v); m.ball.spin = FbBall.rolling(v)
				if kind.ends_with("bounces"): m.ball.pos.y = 1.1; m.ball.vel = Vector3(-2.5, 1.5, 0); m.ball.spin = Vector3.ZERO
				m.owner = -1; m.last_touch = 1; m.fresh(); p.aware = m.tick + 4
				if kind.begins_with("a pass"): m.passing = {"by": 1, "to": 0, "tick": m.tick, "at": p.pos, "bank": false}
				var goal := (FbPitch.goal(0) - p.pos).normalized(); var ev := go(m, 80, func(j: int) -> void: its[0].move = goal; its[0].shoot = j < hold)
				for e: Dictionary in ev:
					if e.get("id", -1) == 0 and e.type in ["SHOT", "TRAP", "TOUCH"]: shots += int(e.type == "SHOT"); break
			yes.append(shots)
		ok(yes.min() >= 8, "SHOOT without the ball: %s is struck first time" % kind, "%s of 12, button held 4, 12 and 22 ticks" % str(yes))

	# running to the ball one way and aiming another; and calling the shot off with SKILL before the ball is there
	var off := []; var shots := 0
	for i in 24:
		var m := scene([man(["mika", "bao", "imani", "rocco"][i % 4]), man("chiu")], [man("lok")]); var p := put(m, 0, Vector2(5, 3), Vector2.RIGHT); put(m, 1, Vector2(-9, -5), Vector2.RIGHT); put(m, 2, Vector2(-11, 5), Vector2.RIGHT); m.ball.place(Vector2(6.6, 4.6)); m.owner = -1; m.last_touch = 1; m.fresh()
		var ev := go(m, 80, func(j: int) -> void: its[0].move = (m.ball.flat() - p.pos).normalized() if m.shot.is_empty() else Vector2.ZERO; its[0].aim = (FbPitch.goal(0) - m.ball.flat()).normalized(); its[0].shoot = j < 8); var e := first(ev, "SHOT")
		if not e.is_empty(): off.append(absf(rad_to_deg(Vector2(e.dir.x, e.dir.z).angle_to(FbPitch.goal(0) - Vector2(6.6, 4.6)))))
		m = scene([man("mika"), man("chiu")], [man("lok")]); p = put(m, 0, Vector2(5, 3), Vector2.RIGHT); put(m, 1, Vector2(-9, -5), Vector2.RIGHT); put(m, 2, Vector2(-11, 5), Vector2.RIGHT); m.ball.place(Vector2(7.4, 4.6)); m.owner = -1; m.last_touch = 1; m.fresh()
		ev = go(m, 80, func(j: int) -> void: its[0].move = (m.ball.flat() - p.pos).normalized(); its[0].shoot = j < 6; its[0].skill = FbIntent.Skill.AUTO if j == 6 else FbIntent.Skill.NONE); shots += int(has(ev, "SHOT"))
	ok(off.size() >= 18 and pct(off, 0.5) < 12.0, "he runs to the ball one way and strikes it where he aims", "%d shots of 24, half within %.1f degrees" % [off.size(), pct(off, 0.5) if off.size() else -1.0]); ok(shots == 0, "SKILL before the ball is there calls the shot off", "%d shots of 24" % shots)

func _spread(o: Dictionary, n := 90) -> Array:
	var a := []; var v := 0.0
	for i in n:
		var d := {"finishing": 75, "shooting": 75, "weak_foot": 40}; d.merge({"finishing": o.get("finishing", 75), "shooting": o.get("shooting", 75), "foot": o.get("foot", 1)}, true); var m := scene([man("rocco", d)], [man("lok")]); var aim: Vector2 = o.get("aim", Vector2(1, 0)).normalized()
		var p := put(m, 0, Vector2(2, 0), aim.rotated(o.get("face", 0.0)), aim * o.get("run", 0.0)); put(m, 1, p.pos + Vector2(-0.9, 0.3) if o.has("man") else Vector2(-12, 6), Vector2.RIGHT); m.players[1].lock = 1 << 30; give(m, 0)
		if o.has("foot"): p.foot = 1; m.ball.place(p.pos + p.fwd() * 0.36 + p.right() * -0.14); m.ball.vel = FbPitch.up(p.vel); m.owner = 0; m.fresh(); p.foot = -1; p.foot = 1
		p.kick = {"k": "shot", "power": o.get("hold", 24) / 34.0, "left": 40, "curl": 0.0, "chip": false, "aim": aim}
		if o.has("foot"): p.start(A.SHOT, 30, {"foot": -1, "hit": 12, "at": m.ball.pos, "power": 24 / 34.0, "kind": 0, "aim": aim, "dir": Vector3.ZERO, "pass": false, "mate": -1, "curl": 0.0, "chip": false, "first": false, "via": {}, "path": m.path_no, "jump": 0.0}); p.kick = {}; p.spot = {"p": p.pos, "u": p.fwd(), "tick": m.tick + 12}
		var ev := go(m, 40, func(_j: int) -> void: its[0].move = aim * (1.0 if o.get("run", 0.0) > 0.0 else 0.01)); var e: Dictionary = first(ev, "SHOT")
		if e.is_empty(): continue
		var go_: Vector3 = e.dir
		a.append(rad_to_deg(aim.angle_to(Vector2(go_.x, go_.z)))); v += e.v
	var s := 0.0; for x: float in a: s += x
	s /= maxf(a.size(), 1.0); var q := 0.0; for x: float in a: q += (x - s) * (x - s)
	return [sqrt(q / maxf(a.size() - 1.0, 1.0)), v / maxf(a.size(), 1.0), s, a.size()]

func _duel() -> void:
	var win := {}
	for r: int in [40, 95]: win[r] = _tackle(r, "front")
	ok(win[95][0] > win[40][0] + 0.12 and win[95][0] < 0.92, "a tackle from the front is won by timing and rating, never surely", "rating 40: %.0f%%, 95: %.0f%%" % [win[40][0] * 100, win[95][0] * 100])
	var back := _tackle(95, "back"); ok(back[0] == 0.0, "through the back of a man there is no ball to win", "%.0f%%" % (back[0] * 100))
	ok(win[95][1] >= 20.0, "a tackle that fails costs time", "%.0f ticks on average" % win[95][1])
	var far := scene([man("lok")], [man("rocco")]); put(far, 0, Vector2(0, 0), Vector2.RIGHT); put(far, 1, Vector2(3, 0), Vector2.LEFT); give(far, 0); var ev := go(far, 40, func(j: int) -> void: its[1].tackle = j == 2); ok(not has(ev, "STEAL"), "nobody wins a ball from three metres")
	# just standing next to him wins nothing
	var free := 0
	for i in 20: var m := scene([man("chiu")], [man("rocco")]); put(m, 0, Vector2(0, 0), Vector2.RIGHT); put(m, 1, Vector2(1.3, 0), Vector2.LEFT); give(m, 0); free += int(has(go(m, 90), "STEAL"))
	ok(free == 0, "without a tackle a ball at the feet stays there", "%d of 20" % free)
	# slides
	var clean := 0; var foul := 0; var m := scene([man("lok")], [man("rocco")])
	for i in 40:
		m = scene([man("lok")], [man("rocco")]); put(m, 0, Vector2(0, 0), Vector2.RIGHT); put(m, 1, Vector2(2.4, 0.13), Vector2.LEFT); give(m, 0); ev = go(m, 50, func(j: int) -> void: its[1].slide = j == 1; its[1].move = Vector2.LEFT); clean += int(has(ev, "SLIDE") and not has(ev, "FOUL"))
		m = scene([man("lok")], [man("rocco")]); put(m, 0, Vector2(0, 0), Vector2.RIGHT); put(m, 1, Vector2(-2.4, 0), Vector2.RIGHT, Vector2(4, 0)); give(m, 0); ev = go(m, 50, func(j: int) -> void: its[1].slide = j == 1; its[1].move = Vector2.RIGHT); foul += int(has(ev, "FOUL", 1))
	ok(clean >= 34, "a slide that meets the ball first is clean", "%d of 40" % clean); ok(foul >= 34, "from behind into the man it is a foul", "%d of 40" % foul)
	ok(m.players[1].out > 0 or m.only == 0, "after a foul he sits out and the ball belongs to the other side"); m.ball.place(m.players[1].pos + Vector2(0.5, 0)); m.fresh(); m.owner = -1; m.only = 0; m.only_t = 200; ev = go(m, 60, func(_j: int) -> void: its[1].move = Vector2.RIGHT); ok(not has(ev, "TRAP", 1), "he cannot take it while he is out")
	m = scene([man("lok")], [man("bao")]); put(m, 0, Vector2(-11, 5), Vector2.RIGHT); var n := 0; for i in 900: its[1].slide = true; its[1].move = Vector2(1, 0) if i % 240 < 120 else Vector2(-1, 0); m.ball.place(Vector2(0, -6)); m.step(its); n += int(m.players[1].act == A.SLIDE and m.players[1].t == 0)
	ok(n <= 9, "slides cannot be repeated without end", "%d in 15 s of asking for them" % n)
	# legs
	var got := {true: 0, false: 0}
	for open: bool in [true, false]:
		for i in 20:
			m = scene([man("lok")], [man("bao")]); put(m, 0, Vector2(-3, 0), Vector2.RIGHT); put(m, 1, Vector2(0, 0), Vector2.LEFT); m.players[1].lock = 1 << 30; m.ball.place(Vector2(-1.2, 0)); m.ball.vel = Vector3(8, 0, 0); m.last_touch = 0; m.owner = -1; m.fresh()
			its[1].shield = open; m.players[1].stance = open; ev = go(m, 30, func(_j: int) -> void: its[1].shield = open); got[open] += int(has(ev, "NUTMEG", 0) and m.ball.pos.x > 0.5)
	ok(got[true] >= 18 and got[false] == 0, "a nutmeg goes through legs that are open and never through closed ones", "%d and %d of 20" % [got[true], got[false]])
	# strength
	m = scene([man("lok")], [man("bao")]); put(m, 0, Vector2(-0.5, 0), Vector2.RIGHT, Vector2(4, 0)); put(m, 1, Vector2(0.5, 0), Vector2.LEFT, Vector2(-4, 0)); m.ball.place(Vector2(0, 6)); m.owner = -1; go(m, 12); ok(m.players[1].vel.x < -0.2 or m.players[0].pos.x < -0.4, "the heavier man moves the lighter one", "%.2f and %.2f m" % [m.players[0].pos.x, m.players[1].pos.x])

func _tackle(r: int, way: String) -> Array:
	var won := 0; var n := 120; var cost := 0.0; var lost := 0
	for i in n:
		var m := scene([man("chiu")], [man("rocco", {"tackling": r})]); put(m, 0, Vector2(0, 0), Vector2.RIGHT); put(m, 1, Vector2(1.35, 0.1) if way == "front" else Vector2(-0.75, 0), Vector2.LEFT if way == "front" else Vector2.RIGHT); give(m, 0); var ev := []; var t0 := 0
		for j in 60:
			its[1].tackle = j == 1; m.step(its); ev.append_array(m.events); m.events.clear(); if m.players[1].busy() or m.players[1].slow > 0: t0 = j
		if has(ev, "STEAL", 1): won += 1
		else: lost += 1; cost += t0
	return [won / float(n), cost / maxf(lost, 1.0)]

func _match() -> void:
	# the same seed, the same match
	var sums := []
	for k in 2:
		var all := FbRoster.all(); var m := FbSim.new(); var ai := FbAI.new(); m.setup(all.slice(0, 3), all.slice(3, 6), 77); ai.setup(m, [3, 3, 3, 3, 3, 3], 78); its.clear(); for p in m.players: its.append(FbIntent.new())
		while m.phase != FbSim.Phase.OVER and m.tick < 5000: ai.think(m, its); m.step(its); m.events.clear()
		sums.append([m.tick, m.score.duplicate(), m.ball.pos, m.players.map(func(p: FbPlayer) -> Vector2: return p.pos)])
	ok(str(sums[0]) == str(sums[1]), "the same seed gives the same match", str(sums[0][1]))
	# kick-off
	var m := FbSim.new(); m.setup([man("bao")], [man("lok")], 5, {"first": 0}); its = [FbIntent.new(), FbIntent.new()]; var p := m.players[0]; while not m.live(): m.step(its)
	m.owner = 0; m.last_touch = 0; m.ball.vel = Vector3(28, 1, 0); m.circle = -1; m.fresh(); m.players[1].pos = Vector2(5, 6); var ev := go(m, 60); ok(has(ev, "NO_GOAL") and m.score == [0, 0], "no goal straight from the kick-off")
	ok(m.starts == 1, "and the other side starts again")
	m = FbSim.new(); m.setup([man("bao")], [man("lok")], 5, {"first": 0}); while not m.live(): m.step(its)
	var near := [9.0]; ev = go(m, 100, func(_i: int) -> void: its[1].move = Vector2.LEFT; its[1].sprint = true; near[0] = minf(near[0], m.players[1].pos.length())); its[1].clear(); ok(near[0] > 2.4 and near[0] < 3.6, "nobody runs at the ball before it is played", "%.1f m" % near[0])
	# clock, last shot, golden goal, decision
	var w := FbSim.new(); w.setup([man("bao")], [man("lok")], 9, {"first": 0, "time": 1.0}); while not w.live(): w.step(its)
	w.circle = -1; w.direct = -1; w.players[0].pos = Vector2(-8, 0); w.players[1].pos = Vector2(0, 6); go(w, 50); w.last_touch = 0; w.shot = {"by": 0, "tick": w.tick, "on": true, "from": Vector2(0, 0)}; w.ball.place(Vector2(0, 0)); w.ball.vel = Vector3(17, 1, 0); w.fresh(); ev = go(w, 330); ok(has(ev, "TIME_UP") and w.score == [1, 0] and w.winner == 0 and has(ev, "GAME_OVER"), "a shot in the air when time is up still counts, then it is over", "%s %s" % [w.score, w.over_reason])
	w = FbSim.new(); w.setup([man("bao")], [man("lok")], 9, {"first": 0, "time": 1.0}); ev = go(w, 60 * 90); ok(has(ev, "GOLDEN") and has(ev, "GAME_OVER") and w.winner >= 0 and w.over_reason != "", "level: golden goal, then a decision", "%s" % w.over_reason)
	w = FbSim.new(); w.setup([man("bao")], [man("lok")], 9, {"first": 0, "target": 2}); while not w.live(): w.step(its)
	var goals := 0
	for i in 2000:
		if w.live(): w.direct = -1; w.circle = -1; w.last_touch = 1; w.players[1].pos = Vector2(0, 6); w.players[0].pos = Vector2(0, -6); w.ball.vel = Vector3(25, 0, 0)
		w.step(its); goals += w.events.filter(func(e: Dictionary) -> bool: return e.type == "GOAL" and e.own).size(); w.events.clear(); if w.phase == FbSim.Phase.OVER: break
	ok(goals == 2 and w.score == [2, 0] and w.winner == 0 and w.players[1].stats.own == 2, "own goals count for the other side, and the match ends at the target", "%s" % [w.score])
	# a ball that is stuck
	m = scene([man("bao")], [man("lok")], {"free": false}); put(m, 0, Vector2(-9, 5), Vector2.RIGHT); put(m, 1, Vector2(9, 5), Vector2.LEFT); m.ball.place(Vector2(12.8, -7.3)); m.fresh(); m.owner = -1; ev = go(m, 480); ok(has(ev, "FREED"), "a ball nobody plays is brought back", "after %.1f s" % ((first(ev, "FREED").get("tick", 0) - 50) * DT))
	ok(m.players[0].stats.keys().size() >= 14 and FbSim.worth(p) >= 0.0, "statistics of every player are kept")
	# somebody who never touches the controls
	var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); var seen := {}; run.happened.connect(func(e: Dictionary) -> void: seen[e.type] = true); run.start([Roster.LIST[0], Roster.LIST[1], Roster.LIST[2]], [Roster.LIST[3], Roster.LIST[4], Roster.LIST[5]], [2, 2, 2, 2, 2, 2], 4, {"human": 0}); var t := 0
	while run.sim.phase != FbSim.Phase.OVER and t < 40000: run.tick(); t += 1
	ok(run.sim.phase == FbSim.Phase.OVER and seen.has("GAME_OVER") and seen.has("GOAL"), "a match with an idle human ends as well", "%s in %.1f min" % [run.sim.score, t / 3600.0]); ok(run.pos_of(1, 0.5).y >= 0.0 and run.ball_at(0.5).y > 0.0, "the runner answers like the one of basketball"); run.free()
