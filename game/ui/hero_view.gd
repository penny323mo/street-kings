class_name HeroView
extends CharView
## The character of the first page, with a ball (CR-087): he really plays, a match with nobody else in it, so he dribbles and shows a move from time to time exactly as on the court.
const MOVES := [Intent.Skill.CROSS, Intent.Skill.HESI, Intent.Skill.INOUT, Intent.Skill.BEHIND]
var run: MatchRunner
var ball := MeshInstance3D.new()
var rot := Basis.IDENTITY
var face := 0.0
var turn := 0
var asked := false                          # somebody has touched him: he shows something now (CR-148)
func show_off() -> void: asked = true
var rig := Node3D.new()                     # camera and lights go round with him: the figure itself has to stay where the match has it
func _init(sz := Vector2(420, 640)) -> void:
	super(sz); var s := SphereMesh.new(); s.radius = Court.R; s.height = Court.R * 2.0; ball.mesh = s; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ball.gdshader"); ball.material_override = m; holder.add_child(ball)
	for b: Dictionary in Career.BALLS: if b.id == SaveGame.data.settings.ball: m.set_shader_parameter("base", Color(b.a)); m.set_shader_parameter("line", Color(b.b))
	for q: Array in [[Vector3(-20, -150, 0), 0.55, "bfe4ff"], [Vector3(20, 200, 0), 0.25, "ffd9b0"]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = Color(q[2]); vp.add_child(l)          # light from behind draws his outline on the coloured band
	for q in vp.get_children(): if q != holder: vp.remove_child(q); rig.add_child(q)
	vp.add_child(rig)
func show_char(i: String, celebrate := false) -> void:
	super(i, celebrate); var h: float = Roster.by_id(i).height; cam.position = Vector3(0, h * 0.5 - 0.09, (h * 1.10 + 0.34) / (2.0 * tan(deg_to_rad(cam.fov * 0.5)))); model.expression(1); _play(i)
func _play(i: String) -> void:
	if run: run.queue_free()
	run = MatchRunner.new(); run.running = false; add_child(run); run.set_physics_process(false); run.start([Roster.by_id(i)], [], [2], 7, RuleSet.opts(RuleSet.make("court")).merged({"human": 0}, true)); sim = run.sim
	var p := sim.players[0]; p.pos = Vector2(0, 7.0); p.face = Court.yaw(-p.pos); sim.phase = MatchSim.Phase.LIVE; BallPlay.give(sim, p); sim.ball.pos = BallPlay.hold_point(p); run._snap(); run._snap(); face = p.face
	run.human_input = func(it: Intent) -> void:
		var n := sim.tick % 210
		if sim.bstate == MatchSim.B.HELD and n < 30: it.move = Vector2.from_angle(sim.tick * 0.02) * 0.3
		if (n == 120 or asked) and sim.bstate == MatchSim.B.DRIBBLE and not sim.players[0].busy(): asked = false; it.skill = MOVES[turn % MOVES.size()]; turn += 1
var left_over := 0.0
func _process(dt: float) -> void:
	if model == null or run == null: return
	t += dt; left_over = minf(left_over + dt * 60.0, 4.0)
	while left_over >= 1.0: left_over -= 1.0; run.tick()
	var a := left_over; var p := sim.players[0]; var at := run.pos_of(0, a); face = lerp_angle(face, p.face, 1.0 - exp(-dt * 3.0)); var bp := run.ball_at(a)
	model.position = at; model.rotation.y = p.face; anim.update(sim, p, at, p.face, bp, a, dt); ball.position = bp
	if sim.bstate == MatchSim.B.DRIBBLE: rot = (Basis(Vector3(cos(p.face), 0, -sin(p.face)), 6.0 * dt) * rot).orthonormalized()
	ball.basis = rot; rig.transform = Transform3D(Basis(Vector3.UP, face - 0.32), at)
