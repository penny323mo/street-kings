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
func _init(sz := Vector2(420, 640)) -> void:
	custom_minimum_size = sz; stretch = true; mouse_filter = MOUSE_FILTER_IGNORE
	vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.size = Vector2i(sz); add_child(vp); vp.add_child(holder)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 40, 0); s.light_energy = 0.95; s.light_color = Color("fff0dc"); vp.add_child(s)
	cam.fov = 24; cam.position = Vector3(0, 1.05, 5.6); vp.add_child(cam)
func show_char(i: String, celebrate := false) -> void:
	if id == i and cheer == celebrate: return
	id = i; cheer = celebrate; t = 0.0
	if model: model.queue_free()
	model = CharModel.new().build(i, true, football); holder.add_child(model); anim = Animator.new(model); model.expression(1 if celebrate else 0)
	if them: model.dress(1); model.grey(true)
	sim = MatchSim.new(); sim.setup([Roster.by_id(i)], [], 1, {"practice": true}); sim.owner = -1; sim.bstate = MatchSim.B.DEAD
	var p := sim.players[0]; p.pos = Vector2.ZERO; p.vel = Vector2.ZERO; p.face = yaw
	if celebrate: p.start(PlayerSim.Act.CELEBRATE, {"len": 100000, "v": 0})
func _process(dt: float) -> void:
	if model == null: return
	t += dt; var p := sim.players[0]; p.t = int(t * 60.0); model.rotation.y = yaw
	anim.update(sim, p, Vector3.ZERO, yaw, Vector3(0.4, 1.7, 6.0), fmod(t * 60.0, 1.0), dt)
