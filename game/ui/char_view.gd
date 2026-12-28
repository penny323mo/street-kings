class_name CharView
extends SubViewportContainer
## One character standing in a menu, rendered in its own little world.
var vp := SubViewport.new()
var holder := Node3D.new()
var cam := Camera3D.new()
var model: CharModel
var anim: Animator
var sim: MatchSim
var id := ""
var yaw := 0.35
var t := 0.0
var cheer := false
var football := false                         # in the clothes of the pitch (CR-088)
var them := false                             # an opponent: dark, without colour (CR-168)
var bare := false                             # without the ball: there is something else to look at, his clothes or his face
var held: MeshInstance3D                      # the ball at his hip (CR-188)
var late: LateOne                             # he is not here yet (CR-225)
## The ball the player has chosen.
static func basketball() -> MeshInstance3D:
	var b := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = Court.R; s.height = Court.R * 2.0; b.mesh = s; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ball.gdshader"); b.material_override = m
	for q: Dictionary in Career.BALLS: if q.id == SaveGame.data.settings.ball: m.set_shader_parameter("base", Color(q.a)); m.set_shader_parameter("line", Color(q.b))
	return b
## The football of the front page.
static func kicked() -> MeshInstance3D: var b := FbBallView.new(); b.skin("classic"); return b
func _mover(celebrate: bool) -> Animator:
	if celebrate: return Animator.new(model)
	var q := Poser.new(model); q.carries = not (football or them or bare); q.treads = football and not (them or bare); return q
func _init(sz := Vector2(420, 640)) -> void:
	custom_minimum_size = sz; stretch = true; mouse_filter = MOUSE_FILTER_IGNORE
	vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.size = Vector2i(sz); add_child(vp); vp.add_child(holder)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 40, 0); s.light_energy = 0.95; s.light_color = Color("fff0dc"); vp.add_child(s)
	cam.fov = 24; cam.position = Vector3(0, 1.05, 5.6); vp.add_child(cam)
func show_char(i: String, celebrate := false) -> void:
	if id == i and cheer == celebrate and late == null: return
	if not LateOne.here(self, [i], football, show_char.bind(i, celebrate)): forget(); return
	id = i; cheer = celebrate; t = 0.0
	if model: model.queue_free()
	model = CharModel.new().build(i, true, football); holder.add_child(model); anim = _mover(celebrate); model.expression(1 if celebrate else 0)
	if them: model.dress(1); model.grey(true)
	sim = MatchSim.new(); sim.setup([Roster.by_id(i)], [], 1, {"practice": true}); sim.owner = -1; sim.bstate = MatchSim.B.DEAD
	var p := sim.players[0]; p.pos = Vector2.ZERO; p.vel = Vector2.ZERO; p.face = yaw
	if held: held.queue_free(); held = null
	if anim is Poser and ((anim as Poser).carries or (anim as Poser).treads): held = basketball() if (anim as Poser).carries else kicked(); holder.add_child(held)
	if celebrate: p.start(PlayerSim.Act.CELEBRATE, {"len": 100000, "v": 0})
## Nobody stands here.
func forget() -> void:
	id = ""; if model: model.queue_free(); model = null
	if held: held.queue_free(); held = null
func _process(dt: float) -> void:
	if model == null: return
	t += dt; var p := sim.players[0]; p.t = int(t * 60.0); model.rotation.y = yaw
	anim.update(sim, p, Vector3.ZERO, yaw, Vector3(0.4, 1.7, 6.0), fmod(t * 60.0, 1.0), dt)
	if held: held.position = (anim as Poser).ball_at; held.rotation = Vector3(0.3, yaw + 0.5, 0.2)
