class_name FbHero
extends HeroView
## The character of the first page in football (CR-087, CR-088): his football clothes, the ball at his feet and a trick from time to time. It is the football of the match, with nobody else on the pitch.
const TRICKS := [FbIntent.Skill.STEP_OVER, FbIntent.Skill.BALL_ROLL, FbIntent.Skill.DRAG_BACK, FbIntent.Skill.SCISSORS, FbIntent.Skill.ELASTICO]
var game: FbRunner
var quiet := 0                              # ticks since he and the ball stand still
var foot: FbAnimator
var fball := FbBallView.new()
func _init(sz := Vector2(420, 640)) -> void: super(sz); football = true; ball.visible = false; fball.skin("classic"); holder.add_child(fball)
func _play(i: String) -> void:
	if game: game.queue_free()
	game = FbRunner.new(); add_child(game); game.set_physics_process(false); game.start([Roster.by_id(i)], [], [2], 7, {"human": 0, "free": true, "time": 9999.0}); foot = FbAnimator.new(model); var p: FbPlayer = game.sim.players[0]; foot.pup.setup(p.id, p.team, p.data)
	game.sim.phase = FbSim.Phase.LIVE; p.pos = Vector2(0.5, 0.0); p.face = PI * 0.5; game.sim.owner = 0; game.sim.ball.place(p.pos + Vector2(0.45, 0.1)); face = p.face; game._snap(); game._snap()
	game.human_input = func(it: FbIntent) -> void:
		var n := game.sim.tick % 230; var q: FbPlayer = game.sim.players[0]
		quiet = quiet + 1 if q.act == FbPlayer.Act.NONE and q.vel.length() < 0.1 and game.sim.ball.vel.length() < 0.1 and foot.touches.is_empty() else 0; if quiet == 12 and n < 96 and not asked and game.sim.owner == 0 and not foot.plan.on: foot.rests(q, model.position, (124 - n) / 60.0 - 0.34)          # until the next trick (CR-187)
		if asked and foot.plan.on and q.act == FbPlayer.Act.NONE: foot.plan.on = false
		if q.pos.length() > (7.0 if asked else 3.0) and q.act == FbPlayer.Act.NONE: it.move = -q.pos.normalized() * 0.35          # his tricks take him along; he comes back on his own
		elif (n == 130 or asked) and game.sim.owner == 0 and q.act == FbPlayer.Act.NONE: asked = false; it.skill = TRICKS[turn % TRICKS.size()]; it.move = Vector2.from_angle(PI * 0.5 - q.face) * 0.2; turn += 1
func _process(dt: float) -> void:
	if model == null or game == null: return
	t += dt; left_over = minf(left_over + dt * 60.0, 4.0)
	while left_over >= 1.0: left_over -= 1.0; game.tick()
	var a := left_over; var sim_: FbSim = game.sim; var p: FbPlayer = sim_.players[0]; var at := game.pos_of(0, a); var f := game.face_of(0, a); var bp := game.ball_at(a); face = lerp_angle(face, f, 1.0 - exp(-dt * 2.0))
	model.position = at; model.rotation.y = f; foot.picture(sim_, p, at, f, bp, a, dt, false, true); fball.step(bp, sim_.ball.spin, sim_.ball.vel, dt); rig.transform = Transform3D(Basis(Vector3.UP, face - 0.42), at)
