class_name TeamView
extends CharView
## Up to three of one side, standing together in a little world of their own (CR-091): the first before the two others.
const PLACES := [[Vector3(0, 0, 0.55)], [Vector3(-0.34, 0, 0.5), Vector3(0.44, 0, -0.1)], [Vector3(-0.10, 0, 1.35), Vector3(-0.80, 0, -0.10), Vector3(0.74, 0, -0.45)]]
var models: Array[CharModel] = []
var anims: Array[Animator] = []
var high := 1.9
## On a square screen the half of it is narrow: farther away, so that all three are in it, and with their feet still at the lower edge.
func _stand_off() -> void: var z := 5.6 * clampf(1.05 / maxf(size.x / maxf(size.y, 1.0), 0.1), 1.0, 1.75); cam.position = Vector3(0, high * 0.62 + (z - 5.6) * 0.10, z)
## who: {id} of the team. them: the other side: dark, without colour. turn: which way they look, 1 to the right.
func show_team(who: Array, them: bool, foot: bool, turn: float) -> void:
	sim = MatchSim.new(); sim.setup(who.map(Roster.by_id), [], 1, {"practice": true}); sim.owner = -1; sim.bstate = MatchSim.B.DEAD; yaw = 0.42 * turn; football = foot; var tall := 0.0
	for i in who.size():
		var m := CharModel.new().build(who[i], true, foot); holder.add_child(m); models.append(m); anims.append(Animator.new(m)); m.dress(int(them)); m.grey(them); var at: Vector3 = PLACES[who.size() - 1][i]; at.x *= turn
		var p := sim.players[i]; p.pos = Vector2(at.x, at.z); p.vel = Vector2.ZERO; p.face = yaw - at.x * 0.25; m.position = at; m.rotation.y = p.face; tall = maxf(tall, Roster.by_id(who[i]).height)
	model = models[0]; cam.fov = 22; cam.rotation_degrees.x = -1.5; high = tall; _stand_off()
	if them: for q in vp.get_children(): if q is DirectionalLight3D: q.light_energy = 1.25          # without colour they need more light to have faces
func _process(dt: float) -> void:
	t += dt; _stand_off()
	for i in models.size(): var p := sim.players[i]; p.t = int(t * 60.0) + i * 37; anims[i].update(sim, p, models[i].position, p.face, Vector3(models[i].position.x + sin(yaw) * 6.0, 1.6, 6.0), fmod(t * 60.0, 1.0), dt)
