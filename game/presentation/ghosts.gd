class_name Ghosts
extends Node3D
## After-images of a signature move (CR-026 R9): whole bodies left behind in the pose they had, not lines beside the player.
## A small pool of skeletons that share the mesh and the skin of the player; each is posed once and then only fades.
const N := 9
const LIFE := {"phantom": 0.85, "bull": 0.38, "sky": 0.60, "shadow": 0.45, "comet": 0.40, "glide": 0.45}
const MOVE_GAP := 0.52                     # m between two images of an ordinary move
const MOVE_LIFE := 0.34
var pool: Array = []                       # {n: Node3D, sk, mi, mat, t, life, a}
var gap := {}                              # player -> last place an image was left
var on := true
var n := 0

func _ready() -> void:
	for i in N:
		var root := Node3D.new(); var sk := Skeleton3D.new(); var mi := MeshInstance3D.new(); root.add_child(sk); sk.add_child(mi); add_child(root); root.visible = false
		var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/ghost.gdshader"); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.6), Vector3(3.2, 4.0, 3.2))
		pool.append({"n": root, "sk": sk, "mi": mi, "mat": mat, "t": 9.0, "life": 0.5, "a": 0.0})

func leave(c: CharModel, col: Color, life: float, a := 0.62) -> void:
	if not on or pool.is_empty(): return
	var g: Dictionary = pool[0]
	for q: Dictionary in pool: if q.t / q.life > g.t / g.life: g = q
	var sk: Skeleton3D = g.sk
	if sk.get_bone_count() != c.skel.get_bone_count():
		sk.clear_bones()
		for i in c.skel.get_bone_count():
			sk.add_bone("b%d" % i)
			if c.skel.get_bone_parent(i) >= 0: sk.set_bone_parent(i, c.skel.get_bone_parent(i))
	for i in c.skel.get_bone_count(): sk.set_bone_pose_position(i, c.skel.get_bone_pose_position(i)); sk.set_bone_pose_rotation(i, c.skel.get_bone_pose_rotation(i))
	var mi: MeshInstance3D = g.mi; mi.mesh = c.mesh.mesh; mi.skin = c.mesh.skin; mi.skeleton = NodePath("..")
	(g.n as Node3D).global_transform = c.global_transform; g.n.visible = true; g.t = 0.0; g.life = life; g.a = a; (g.mat as ShaderMaterial).set_shader_parameter("tint", col)

## Once a frame: who runs a move that leaves images, and has he gone far enough (or done enough) for the next one?
func follow(sim: MatchSim, chars: Array[CharModel], dt: float) -> void:
	for p in sim.players:
		var k := Ult.kind(p)
		if p.ult <= 0 and (p.act in PlayerSim.DRIBBLES or p.act in [PlayerSim.Act.DUNK, PlayerSim.Act.STEPBACK, PlayerSim.Act.SPIN]):          # a quick move leaves two or three images of him in the colour of his side (CR-140)
			var c := chars[p.id]; var at := c.global_position; var was: Array = gap.get(p.id, [at, 0.0]); gap[p.id] = was
			if at.distance_to(was[0]) > MOVE_GAP: was[0] = at; leave(c, (Kit.TEAM[p.team] as Color).lerp(Color.WHITE, 0.25), MOVE_LIFE, 0.60)
			continue
		if p.ult <= 0 or not LIFE.has(k): gap.erase(p.id); continue
		if k == "sky" and not p.air: continue
		var c := chars[p.id]; var at := c.global_position; var was: Array = gap.get(p.id, [at + Vector3(9, 0, 0), 0.0]); was[1] += dt; gap[p.id] = was
		var busy: bool = p.act in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] or p.act in PlayerSim.DRIBBLES          # on the spot the limbs move, not the feet
		var far := at.distance_to(was[0])          # apart enough to be read as separate figures
		if far > (0.72 if k == "phantom" else 0.60) or busy and was[1] > 0.12 and far > 0.10 or busy and was[1] > 0.24: n += 1; leave(c, Fx.tint((Fx.ULT_COL[k] as Color).lerp(Color("a06bff"), 0.65 * float(n % 2) if k == "phantom" else 0.0), p.team == 0), LIFE[k], 0.95 if k == "phantom" else 0.6); was[0] = at; was[1] = 0.0

func step(dt: float) -> void:
	for g: Dictionary in pool:
		if not g.n.visible: continue
		g.t += dt; var u: float = g.t / g.life
		if u >= 1.0: g.n.visible = false; continue
		(g.mat as ShaderMaterial).set_shader_parameter("fade", g.a * (1.0 - u) * smoothstep(0.0, 0.10, u))          # not over the player himself in the first moment
