extends SceneTree
## FB-ANIM-03: a man who has gone for a feint loses a step but does not fall, a man who sits out after a foul shows it.
## godot --headless --path game -s ../tests/fb_anim_moods.gd
## The same scenes for the joints, the feet and the floor: godot --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_moods.gd [only=STEP_OVER] [why]
const WHO := ["lok", "chiu", "bao", "imani", "mika", "rocco"]
static var NAMES := {"STEP_OVER": 120, "BODY_FEINT": 120, "CUT": 120, "FAKE_SHOT": 120, "STOP_GO": 120, "OUT": 280}
static func make(n: String, who: int) -> Node:
	if n == "OUT": var r := Out.new(); r.begin(who); return r
	for sd in 60:          # the simulation throws a dice for it: the first seed with which he falls for it
		var t := Feint.new(); t.begin(WHO[who], n, sd); var ok_ := false
		for i in 40: t.tick(); ok_ = ok_ or t.sim.players[1].fooled > 0
		t.free()
		if ok_: var r := Feint.new(); r.begin(WHO[who], n, sd); return r
	return null

## Somebody runs at him with the ball and does his trick 25 ticks after the start.
class Feint extends FbRunner:
	var skill := 0; var n := 0; var its: Array = []
	func begin(id: String, name_: String, sd: int) -> void:
		skill = FbIntent.Skill.keys().find(name_); sim = FbSim.new(); sim.setup([FbRoster.by_id("mika" if id != "mika" else "lok")], [FbRoster.by_id(id)], sd, {"free": true, "first": 0}); its = [FbIntent.new(), FbIntent.new()]
		while not sim.live(): sim.step(its)
		sim.events.clear(); sim.circle = -1; sim.direct = -1; sim.began = -999; var p := sim.players[0]; var o := sim.players[1]
		p.pos = Vector2(-5, -1); p.face = FbPitch.yaw(Vector2.RIGHT); p.look = p.face; p.vel = Vector2.RIGHT * 2.5; o.pos = p.pos + Vector2(3.6, 0.1); o.face = FbPitch.yaw(Vector2.LEFT); o.look = o.face; o.vel = Vector2.ZERO
		sim.ball.place(p.pos + p.fwd() * 0.80 + p.right() * 0.13); sim.ball.vel = FbPitch.up(p.vel); sim.ball.spin = FbBall.rolling(p.vel); sim.owner = 0; sim.last_touch = 0; p.touched = sim.tick - 20; sim.fresh(); _snap(); _snap()
	func tick() -> void:
		_snap(); n += 1; for it: FbIntent in its: it.clear()
		its[0].move = Vector2.RIGHT.rotated(0.4 if n > 25 else 0.0) * 0.65; if n == 25: its[0].skill = skill
		sim.step(its); ball_now = sim.ball.pos; var ev := sim.events.duplicate(); sim.events.clear()
		for e in ev: happened.emit(e)
## A match of the computer; at tick 60 of it the simulation's own foul() sends one of them out.
class Out extends FbRunner:
	var who := 0; var n := 0
	func begin(w: int) -> void:
		var L := Roster.LIST.filter(func(x: Dictionary) -> bool: return x.id != WHO[w]); who = (w % 2) * 3; var a := [L[0], L[1]]; var b := [L[2], L[3], L[4]]; var me := Roster.by_id(WHO[w])
		if who == 0: start([me] + a, b, [3, 3, 3, 3, 3, 3], 11 + w, {"free": true})          # only an exercise sends anybody out since CR-223
		else: start(b, [me] + a, [3, 3, 3, 3, 3, 3], 11 + w, {"free": true})
		while not sim.live(): sim.step(intents)
		sim.events.clear(); _snap(); _snap()
	func tick() -> void:
		_snap(); n += 1; ai.think(sim, intents, []); if n == 60: FbDuel.foul(sim, sim.players[who], sim.players[(who + 3) % 6])
		sim.step(intents); ball_now = sim.ball.pos; var ev := sim.events.duplicate(); sim.events.clear()
		for e in ev: happened.emit(e)

var bad := 0
func ok(good: bool, what: String, more: String) -> void: print(("PASS " if good else "FAIL ") + what + "  " + more); bad += 0 if good else 1
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var shown := 0; var all := 0; var worst := {"step": 9.0, "low": 9.0, "head": 9.0, "free": 0.0}; var at := {}
	for n: String in NAMES:
		if n == "OUT": continue
		for w in 6:
			all += 1; var r := make(n, w); if r == null: print("     %s %s: nobody falls for it in 60 tries" % [n, WHO[w]]); continue
			var tag := "%s %s" % [n, WHO[w]]; var c := _man(r, 1); var an: FbAnimator = c[1]; var p: FbPlayer = r.sim.players[1]; var from := Vector3.INF; var far := 0.0; var low := 0.0; var hip := 0.0; var head := 9.0; var seen := false; var leg := an.leg_len(); var slow_l := 0; var over := 0
			for i in 130:
				var was := p.fooled; r.tick(); if was == 0 and p.fooled > 0: from = Vector3(p.pos.x, 0, p.pos.y); hip = an.gp[0].y
				_show(r, 1, c); if from == Vector3.INF: continue
				seen = seen or an.plan.on and FbMoods.PLAN.values().has(an.spec); var u := Vector3(p.fool.x, 0, p.fool.y)
				if p.fooled > 0 or p.slow > 0:
					for k in 2: if an.plan.on and an.plan.stands(k): far = maxf(far, (an.gp[15 if k == 0 else 18] - from).dot(u) / leg)
					low = maxf(low, hip - an.gp[0].y); slow_l = i
				elif p.act == 0 and an.mw > 0.0: over = i - slow_l
				head = minf(head, an.head_mid().y / p.data.height)
			if seen: shown += 1
			if far < worst.step: worst.step = far; at.step = tag
			if low < worst.low: worst.low = low; at.low = tag
			if head < worst.head: worst.head = head; at.head = tag
			if over > worst.free: worst.free = over; at.free = tag
			c[0].free(); r.free()
	ok(shown == all and all == 30, "M1 who is fooled goes for it", "%d of %d" % [shown, all])
	ok(worst.step >= 0.30, "M2 with a real step the wrong way", "the shortest %.2f of a leg, %s" % [worst.step, at.get("step", "")]); ok(worst.low >= 0.05, "M2 and his weight on it", "the hips go down %.0f cm at least, %s" % [worst.low * 100.0, at.get("low", "")])
	ok(worst.head >= 0.62, "M3 he does not fall over", "head at %.2f of his height at the lowest, %s" % [worst.head, at.get("head", "")]); ok(worst.free <= 24, "M4 then he is himself again", "%d pictures later at most, %s" % [int(worst.free), at.get("free", "")])
	var up := 0; var hips := 0; var stood := 0; var late := 0
	for w in 6:
		var r: Out = make("OUT", w); var c := _man(r, r.who); var an: FbAnimator = c[1]; var p: FbPlayer = r.sim.players[r.who]; var hand := 0.0; var near := 9.0; var still := 0; var v := 0.0
		for i in 280:
			r.tick(); _show(r, r.who, c); var t := 180 - p.out; still = still + 1 if p.out > 30 and p.vel.length() < 0.3 and p.act == 0 and t > 60 else 0
			if p.out > 0 and t < 60: hand = maxf(hand, minf(an.gp[8].y, an.gp[12].y) / p.data.height); v = maxf(v, p.vel.length() if t > 10 else 0.0)
			if still > 30: near = minf(near, maxf(an.gp[8].distance_to(an.gp[13]), an.gp[12].distance_to(an.gp[16])) / p.data.height)
			if i > 70 and p.out == 0 and an.mw > 0.0: late += 1
		if hand > 0.55 or v > 4.2: up += 1
		else: print("     %s: hands no higher than %.2f of his height, at most %.1f m/s" % [WHO[w], hand, v])
		if near < 9.0: stood += 1; hips += 1 if near < 0.13 else 0; if near >= 0.13: print("     %s: hands %.3f of his height from his hips" % [WHO[w], near])
		c[0].free(); r.free()
	ok(up == 6, "M5 who is sent out protests, unless he is at a run", "%d of 6" % up); ok(stood >= 3 and hips == stood, "M6 and stands at the side with his hands on his hips", "%d of the %d who had come to a stand" % [hips, stood]); ok(late == 0, "M7 he is ready when he may play again", "%d pictures late" % late)
	print("fb_anim_moods: %d failed" % bad); quit(1 if bad else 0)
func _man(r: Node, j: int) -> Array: root.add_child(r); r.set_physics_process(false); r.fixed_alpha = 1.0; var c := CharModel.new().build(r.sim.players[j].data.id); root.add_child(c); return [c, FbAnimator.new(c)]
func _show(r: Node, j: int, c: Array) -> void: var at: Vector3 = r.pos_of(j, 1.0); var f: float = r.face_of(j, 1.0); c[0].position = at; c[0].rotation.y = f; c[1].show(r.sim, r.sim.players[j], at, f, r.ball_at(1.0), 1.0, 1.0 / 60.0)
