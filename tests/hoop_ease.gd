extends SceneTree
## CR-234: the hand a person gets in defence in basketball. Short set scenes, no whole match.
const Act = PlayerSim.Act
var n := 0; var bad := 0; var inp_: PlayerInput
func ok(b: bool, what: String, more := "") -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what, "  ", more)
func key(k: Key, on: bool) -> void:
	if Input.is_physical_key_pressed(k) == on: return
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
## The person is player 0 and defends, player 1 has the ball.
func scene(ease: float, at: Vector2, me: Vector2) -> Array:
	var m := MatchSim.new(); m.setup([Roster.by_id("rocco")], [Roster.by_id("mika")], 7, {"first": 1, "human": 0, "ease": ease}); var its := [Intent.new(), Intent.new()]
	for i in 400: if m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.cleared = true; var p := m.players[0]; var h := m.players[1]; p.pos = me; h.pos = at; p.vel = Vector2.ZERO; h.vel = Vector2.ZERO; p.face = Court.yaw(at - me); h.face = Court.yaw(-at)
	var inp := PlayerInput.new(); inp.me = p; inp.man = h; inp.sim = m; inp.on_ball = true; return [m, inp, its]
func step(s: Array) -> void:
	var m: MatchSim = s[0]; var inp: PlayerInput = s[1]; var it: Intent = s[2][0]; it.clear(); inp.on_ball = m.owner == 1; inp.fill(it); m.step(s[2]); m.events.clear()
func _init() -> void:
	# E1 the levels: most at the easiest, nothing at the two hard ones, and never for the computer
	ok(HoopEase.of(0) == 1.0 and HoopEase.of(1) > HoopEase.of(2) and HoopEase.of(2) > 0.0 and HoopEase.of(3) == 0.0 and HoopEase.of(4) == 0.0, "by level")
	var s := scene(0.0, Vector2(0, 5), Vector2(0, 4)); var m: MatchSim = s[0]; var p := m.players[0]; var h := m.players[1]; h.act = Act.LAYUP
	ok(HoopEase.contest(m, h, p) == 1.0 and HoopEase.steal(m, p) == 0.0 and HoopEase.rough(m, p) == 1.0 and HoopEase.body(m, h, p) == 0.0 and HoopEase.rub(m, h) == 1.0 and not HoopEase.hand(m, p), "without help nothing changes")
	ok(is_equal_approx(HoopEase.arm(m, p), 1.35) and HoopEase.arm(m, h) == 1.0, "but the hand that blocks is longer at every level (CR-237, asked for by the Owner), and only his")
	s = scene(1.0, Vector2(0, 5), Vector2(0, 4)); m = s[0]; p = m.players[0]; h = m.players[1]
	ok(HoopEase.arm(m, p) > 1.0 and HoopEase.arm(m, h) == 1.0 and HoopEase.body(m, p, h) == 0.0 and HoopEase.steal(m, h) == 0.0, "never for the computer")
	# E2 GUARD held, passed by half a step: he goes round the driver and is not stuck behind his back. At every level.
	for e: float in [0.0, 0.7, 1.0]:
		s = scene(e, Vector2(0.0, 7.0), Vector2(0.3, 7.7)); m = s[0]; p = m.players[0]; h = m.players[1]; key(KEY_K, true); var ran := false; var it: Intent = s[2][1]; var front := 0
		for i in 110:
			it.clear(); it.move = -h.pos.normalized() * 0.8; it.sprint = false; step(s); ran = ran or p.intent.sprint and not p.stance
			if p.pos.length() < h.pos.length() - 0.1: front += 1
		ok(ran and front > 0, "gets back in front of him, help %.1f" % e, "ran %s, %d ticks in front, he is at %.1f, me at %.1f" % [ran, front, h.pos.length(), p.pos.length()])
	# E3 he does not run out past a man who stands far away
	s = scene(0.7, Vector2(0, 7.6), Vector2(0, 2.5)); m = s[0]; p = m.players[0]; h = m.players[1]; var far := 0.0; s[2][1].clear()
	for i in 90: step(s); far = maxf(far, p.pos.length())
	ok(far < 7.3 and Guard.fan(h, p) > 0.9 or p.pos.length() < 6.9 and far < 6.9, "stops in front of him", "went out to %.2f" % far)
	# E4 before the ball has been taken out he waits inside
	s = scene(0.7, Vector2(0, 7.8), Vector2(0, 4.0)); m = s[0]; p = m.players[0]; far = 0.0; m.cleared = false
	for i in 40: m.cleared = false; step(s); far = maxf(far, p.pos.length())
	ok(far < HoopEase.HOME + 0.4, "waits inside", "%.2f" % far); key(KEY_K, false)
	# E5 BLOCK pressed early waits for the shot, once; without help it is a jump at once, as before
	s = scene(1.0, Vector2(0, 5), Vector2(0, 4)); m = s[0]; p = m.players[0]; h = m.players[1]; var jumps := 0; var when := -1; var was: int = Act.NONE; key(KEY_SPACE, true)
	for i in 80:
		s[2][1].clear(); s[2][1].shoot = i >= 12; step(s)
		if p.act == Act.BLOCK and was != Act.BLOCK: jumps += 1; when = i
		was = p.act
	key(KEY_SPACE, false); ok(jumps == 1 and when > 14, "one press, one jump, when he shoots", "%d jumps, first at %d" % [jumps, when])
	s = scene(1.0, Vector2(0, 5), Vector2(0, 4)); m = s[0]; p = m.players[0]; jumps = 0; key(KEY_SPACE, true)
	for i in 80: s[2][1].clear(); step(s); jumps += int(p.act == Act.BLOCK)
	key(KEY_SPACE, false); ok(jumps == 0, "no jump at a man who does not shoot")
	s = scene(0.0, Vector2(0, 5), Vector2(0, 4)); m = s[0]; p = m.players[0]; jumps = 0; key(KEY_SPACE, true)
	for i in 6: s[2][1].clear(); step(s); jumps += int(p.act == Act.BLOCK)
	key(KEY_SPACE, false); ok(jumps > 0, "without help he jumps at once")
	# E6 a body at his hip: no free way to a dunk
	s = scene(0.7, Vector2(0, 3.0), Vector2(0.8, 2.9)); m = s[0]; h = m.players[1]; var with_ := Moves._lane(m, h, h.pos); m.ease = 0.0; var bare := Moves._lane(m, h, h.pos)
	ok(with_ < Moves.dunk_lane(h) and bare > with_ + 0.5, "the lane is not free with a body beside him", "%.2f and %.2f" % [with_, bare])
	# E7 a ball off the ring (CR-237): BOARD pressed at once takes him there and jumps in time, at every level; pushed the other way he goes there; left alone he stays
	for e: float in [0.0, 0.7]:
		for how: String in ["near", "press", "bend", "away", "none", "guard"]:
			s = scene(e, Vector2(6.5, 6.0), Vector2(0.9, 2.6) if how == "near" else Vector2(2.4, 3.2)); m = s[0]; p = m.players[0]; inp_ = s[1]; m.ball.pos = Vector3(0.0, 3.35, 0.55); BallPlay.set_free(m, MatchSim.B.REBOUND, Vector3(-0.35, 3.4, 1.1)); var v := m.ball.predict(2.35, 2.0); inp_.land = Vector2(v.x, v.z); var from := p.pos; var got := -1; var first := -1; var near := 99.0
			for i in 75:
				key(KEY_SPACE, how in ["press", "near"] and i < 6 or how == "away" and i < 6); key(KEY_A, how == "bend"); key(KEY_D, how == "away"); key(KEY_K, how == "guard"); inp_.man = null; s[2][1].clear(); step(s); near = minf(near, p.pos.distance_to(inp_.land))
				if p.act == Act.REBOUND and first < 0: first = i
				if m.owner == 0 and got < 0: got = i
				if m.owner >= 0: break
			for k: Key in [KEY_SPACE, KEY_A, KEY_D, KEY_K]: key(k, false)
			var say := "help %.1f: first jump %d, has it at %d, nearest %.2f m, went %.2f m" % [e, first, got, near, from.distance_to(p.pos)]
			match how:
				"near": ok(got >= 0 and first > 8, "BOARD near it: he does not jump at once but in time, and has it", say)
				"press": ok(got >= 0, "BOARD from three metres: he runs there and has it", say)
				"bend": ok(near < 0.8, "a stick pushed roughly that way takes him there", say)
				"away": ok(p.pos.x > from.x, "pushed away from it the thumb decides", say)
				"none": ok(from.distance_to(p.pos) < 0.2, "left alone he stays", say)
				"guard": ok(near < 0.9, "GUARD goes there as well", say)
	# E8 in the air he leans to the ball, the computer does not
	s = scene(0.0, Vector2(0, 5), Vector2(0, 3.8)); m = s[0]; p = m.players[0]; h = m.players[1]; m.ball.pos = Vector3(0.9, 2.6, 3.8); BallPlay.set_free(m, MatchSim.B.REBOUND, Vector3.ZERO); p.vel = Vector2.ZERO; h.pos = Vector2(0.0, 3.8); h.vel = Vector2.ZERO; p.act = Act.REBOUND; h.act = Act.REBOUND
	ok(HoopEase.drift(m, p).x > 0.0 and HoopEase.drift(m, h) == Vector2.ZERO, "a lean to the ball, only for the person", str(HoopEase.drift(m, p)))
	print("hoop_ease: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
