class_name TeamView
extends CharView
## Up to three of one side, standing together in a little world of their own (CR-091): the first before the two others.
const PLACES := [[Vector3(0, 0, 0.55)], [Vector3(-0.34, 0, 0.5), Vector3(0.44, 0, -0.1)], [Vector3(-0.05, 0, 1.35), Vector3(-0.90, 0, -0.10), Vector3(0.74, 0, -0.45)]]
var models: Array[CharModel] = []
var anims: Array[Animator] = []
var high := 1.9
var beyond := 0.0                         # so much of the picture at the left and at the right is only there so that no arm ends in the air: it does not count for how far away they stand
var tops: Array[Vector2] = []              # of every one of them: where the hair ends, and how far in front he stands
const EDGE := 0.155                        # how steeply the camera sees upwards, a little less than to the edge of the picture
## On a square screen the half of it is narrow: farther away, so that all three are in it, and with their feet still at the lower edge. It rises for a tall man in front: a face counts for more than shoes (CR-161).
func _stand_off() -> void:
	var z := 5.6 * clampf(1.05 / maxf((size.x - beyond * 2.0) / maxf(size.y, 1.0), 0.1), 1.0, 1.75); var y := high * 0.62 + (z - 5.6) * 0.10
	for o in tops: y = maxf(y, o.x - EDGE * (z - o.y))
	cam.position = Vector3(0, y, z)
## who: {id} of the team. them: the other side: dark, without colour. turn: which way they look, 1 to the right.
func show_team(who: Array, them: bool, foot: bool, turn: float) -> void:
	if not LateOne.here(self, who, foot, show_team.bind(who, them, foot, turn)): return
	sim = MatchSim.new(); sim.setup(who.map(Roster.by_id), [], 1, {"practice": true}); sim.owner = -1; sim.bstate = MatchSim.B.DEAD; yaw = 0.42 * turn; football = foot; var tall := 0.0
	for i in who.size():
		var m := CharModel.new().build(who[i], true, foot); holder.add_child(m); models.append(m); var an := Poser.new(m); an.carries = i == 0 and not them; an.big = FbPitch.R if foot else Court.R; anims.append(an);          # the first one of his side has the ball (CR-188)
		if i == 0 and not them: held = kicked() if foot else basketball(); holder.add_child(held)
		m.dress(int(them)); m.grey(them); var at: Vector3 = PLACES[who.size() - 1][i]; at.x *= turn
		var p := sim.players[i]; p.pos = Vector2(at.x, at.z); p.vel = Vector2.ZERO; p.face = yaw - at.x * 0.25; m.position = at; m.rotation.y = p.face; tall = maxf(tall, Roster.by_id(who[i]).height); tops.append(Vector2(Roster.by_id(who[i]).height * 1.05, at.z))
	model = models[0]; cam.fov = 22; cam.rotation_degrees.x = -1.5; high = tall; _stand_off()
	if them: for q in vp.get_children(): if q is DirectionalLight3D: q.light_energy = 1.25          # without colour they need more light to have faces
func _process(dt: float) -> void:
	t += dt; _stand_off()
	for i in models.size(): var p := sim.players[i]; p.t = int(t * 60.0) + i * 37; anims[i].update(sim, p, models[i].position, p.face, Vector3(models[i].position.x + sin(yaw) * 6.0, 1.6, 6.0), fmod(t * 60.0, 1.0), dt)
	if held: held.position = (anims[0] as Poser).ball_at; held.rotation = Vector3(0.3, yaw + 0.5, 0.2)
