extends SceneTree
## Every dribble move of every player from four speeds, straight on and turning away: a foot that stands stays where it is (KI-64, ANIM-003). In matches some of these moves come up too seldom to be measured.
##   godot --headless --path game -s ../tests/move_feet.gd
const LIMIT := 14.0                          # mm in 1/60 s, the limit of anim_contact.gd
var NAMES := PlayerSim.Act.keys()
func _init() -> void: _go.call_deferred()
func _go() -> void:
	seed(37); var S := {}; var bad := 0
	for who in 6:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[who]], [Roster.LIST[(who + 1) % 6]], [3, 3], 60 + who); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false)
		var m := run.sim; var p := m.players[0]; var an: Animator = v.anims[0]; var its := [Intent.new(), Intent.new()]; var wait := 0
		while m.phase != MatchSim.Phase.LIVE and wait < 2000: wait += 1; m.step(its)
		for a: int in PlayerSim.DRIBBLES:
			for sp: float in [0.1, 0.3, 0.65, 1.0]:
				for turn: float in [0.0, 0.7]:
					its[0].clear(); m.phase = MatchSim.Phase.LIVE; m.players[1].pos = Vector2(-6.8, 9.0); m.players[1].was = m.players[1].pos; m.players[1].vel = Vector2.ZERO
					p.pos = Vector2(1.2 - who * 0.4, 7.8); p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.t = 0; p.info = {}; p.stamina = 100.0; p.face = Court.yaw(-p.pos); m.owner = 0; BallPlay.give(m, p); m.cleared = true; m.ball.pos = BallPlay.hold_point(p); m.hold_blend = 0; m.use_shot_clock = false
					var was := {}
					for i in 80:
						its[0].move = -p.pos.normalized().rotated(turn if i > 34 else 0.0) * sp
						if i == 24 + who * 2: p.last_moves = {}; Moves._begin(m, p, {"k": "skill", "act": a})
						m.step(its); v._process(1.0 / 60.0); m.events.clear()
						for k in 2:
							var q: Vector3 = an.gp[15 if k == 0 else 18]; var y := q.y - an.model.global_position.y - an.model.ankle
							if i > 24 and p.act == a and was.has(k) and y < 0.012 and was[k][1] < 0.012: S.get_or_add(a, []).append(Vector2(q.x - was[k][0].x, q.z - was[k][0].z).length() * 1000.0)
							was[k] = [q, y]
		v.free(); run.free()
	for a: int in PlayerSim.DRIBBLES:
		var l: Array = S.get(a, []); l.sort(); var good: bool = l.size() >= 40 and l[int(l.size() * 0.95)] <= LIMIT; bad += int(not good)
		print("%s %-9s %5d steps of a standing foot, p95 %.1f mm, p99 %.1f, most %.1f" % ["PASS" if good else "FAIL", NAMES[a], l.size(), l[int(l.size() * 0.95)] if l.size() else -1.0, l[int(l.size() * 0.99)] if l.size() else -1.0, l[-1] if l.size() else -1.0])
	print("move_feet: %d failed" % bad); quit(int(bad > 0))
