extends SceneTree
## CR-234: the hand a person gets in defence in basketball. Short set scenes, no whole match.
const Act = PlayerSim.Act
var n := 0; var bad := 0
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
	ok(HoopEase.contest(m, h, p) == 1.0 and HoopEase.arm(m, p) == 1.0 and HoopEase.steal(m, p) == 0.0 and HoopEase.rough(m, p) == 1.0 and HoopEase.body(m, h, p) == 0.0 and HoopEase.rub(m, h) == 1.0 and not HoopEase.hand(m, p), "without help nothing changes")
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
	print("hoop_ease: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
