class_name StreetScene
extends Node3D
## What stands round the court when one walks there: baked by tools/pipeline/world_street.py, drawn with the materials of Stage, so that both halves look like one place.
const DIR := "res://assets/world/"
const LOCALS := {"keeper": [-8.6, 14.2, 2.4], "auntie": [7.6, 27.0, -1.2], "uncle": [-11.95, 24.2, 1.57], "kid": [2.3, 38.0, -0.5], "cat": [16.41, 43.59, 0.0]}          # x, z, which way he looks when nobody talks to him
var stage: Stage
var locals := {}                           # who -> {node, p, home}
var people: ShaderMaterial
var birds: Pigeons
var toy: CageBall                          # null without the football half of the game
var court: CourtParts
var blocks: StreetBlocks
var lod := WorldLod.new()
const TREES := [24.0]                      # m from the camera to the trees of one side: beyond that their smallest leaves are left out
const FACE := 5.0                          # m: nearer than this somebody is always drawn as he is
const FOLK := [9.0, 22.0]                  # m from the camera: full, half, a fifth of the triangles
func build(s: Stage, place: String) -> StreetScene:
	stage = s; var C: Dictionary = Stage.COURTS[Stage.now]; var f := DIR + "street_%s" % place; var m := Stage._mesh(f + ".stg"); var g := {"lit": C.lit, "shade": C.shade, "pano": Stage.pano(Stage.now), "grain": load("res://assets/env/grain.jpg")}
	var list: Array = Street.data(place).get("blocks", []); blocks = StreetBlocks.new(); add_child(blocks); blocks.build(m, list, s.back.material_override)          # the same material as in a match, so the court looks the same
	people = s.crowd_mat; _thin(people)
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load(f + "_signs.jpg")
	var fe := ShaderMaterial.new(); fe.shader = load("res://world/shaders/fence.gdshader"); fe.set_shader_parameter("chain", Stage.chain()); fe.set_shader_parameter("net", C.net)
	for k: String in m:
		if not m[k] is Mesh: continue
		if k.begins_with("solid"): continue
		elif k.begins_with("fence"): _add(m[k], fe)
		elif k == "signs": _add(m[k], sg)
		elif k in ["live_w", "live_e"]: var i := _add(m[k], s.live_mat); i.custom_aabb = (m[k] as ArrayMesh).get_aabb().grow(1.2); lod.add(i, i.custom_aabb, [m[k], WorldLod.cut((m[k] as ArrayMesh).surface_get_arrays(0), m[k + "_lo"])], TREES, true)
		elif k.begins_with("folk"): _folk(m[k])
		elif k.begins_with("floor_"): var w := k.trim_prefix("floor_"); _add(m[k], Stage._sm("ground", g.merged({"tex": load("res://assets/env/%s.jpg" % C.ground if w == "paving" else DIR + "floor_%s.jpg" % w), "gloss": C.gloss * (0.6 if w in ["paving", "waves"] else 1.0), "wet": 0.0, "calm": 0.8 if w in ["paving", "waves"] else 0.0})))
		elif k.begins_with("crowd_"): var who := k.trim_prefix("crowd_"); var a: Array = LOCALS[who]; var i := _add(m[k], people); i.position = Vector3(a[0], 0, a[1]); i.rotation.y = a[2]; lod.add(i, AABB(i.position + Vector3(-0.4, 0, -0.4), Vector3(0.8, 1.7, 0.8)), WorldLod.people(m[k], [0.45, 0.2]), FOLK, false, FACE); locals[who] = {"node": i, "p": Vector2(a[0], a[1]), "home": float(a[2]), "yaw": float(a[2])}
	var q: Array = LOCALS.cat; locals["cat"] = {"node": null, "p": Vector2(q[0], q[1]), "home": 0.0, "yaw": 0.0}          # it lies on the seat of a scooter and is part of what moves there
	birds = Pigeons.new().build(Street.PLAN[place].birds, Street.new(place), C.lit, C.shade); add_child(birds); toy = CageBall.make(Street.PLAN[place].cage); if toy != null: add_child(toy)
	court = CourtParts.new(); add_child(court); if not court.build(s, place, lod, m): for k: String in ["live_0", "live_1", "live_2"]: _add(m[k], s.live_mat)
	s.back.mesh = null                                     # the fourth side of the match is built anew further off, and its net goes with it
	for c in s.get_children(): if c is MeshInstance3D and c.material_override is StandardMaterial3D and (c.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: c.mesh = _until(c.mesh, 19.0); c.material_override = fe
	for c in s.get_children(): if c is MeshInstance3D and c.mesh is SphereMesh: c.position = Vector3(0, -4, 22); c.scale = Vector3.ONE * 1.15; _clear(c)          # the sky goes with him: the hill stands further off than in a match
	_air()
	return self
## The far end of the street melts into the evening: the engine mixes in the colour of the low sky by distance while it draws, so it costs no pass of its own. Up to HAZE.from nothing changes, and the match has none of it.
const HAZE := {"col": Color("efc09a"), "from": 20.0, "to": 116.0, "curve": 0.85, "most": 0.78}
func _air() -> void:
	for c in stage.get_children(): if c is WorldEnvironment: var e: Environment = c.environment; e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = HAZE.col; e.fog_light_energy = 1.0; e.fog_sun_scatter = 0.0; e.fog_density = HAZE.most; e.fog_depth_begin = HAZE.from; e.fog_depth_end = HAZE.to; e.fog_depth_curve = HAZE.curve
## The sky is what the haze fades into and must not fade itself: the shader of the stage, word for word, with the haze switched off.
static var _sky: Shader
func _clear(c: MeshInstance3D) -> void:
	var m := c.material_override as ShaderMaterial; if _sky == null: _sky = Shader.new(); _sky.code = m.shader.code.replace("render_mode unshaded,", "render_mode unshaded, fog_disabled,")
	assert("fog_disabled" in _sky.code); var n := m.duplicate() as ShaderMaterial; n.shader = _sky; c.material_override = n
## Somebody who stands right before the camera is seen through, or his face would fill the picture. Only the stage of a walk has it: the shader of the match, word for word, with one line more.
static var _crowd := {}                    # path of the shader -> what became of it
static func _thin(m: ShaderMaterial) -> void:
	var k := m.shader.resource_path; if not _crowd.has(k) and k != "": var s := Shader.new(); _crowd[k] = s; s.code = m.shader.code.replace('#include "', '#include "' + m.shader.resource_path.get_base_dir() + "/").replace("void fragment() {", "void fragment() {\n\tif (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= smoothstep(0.75, 1.9, length(VERTEX))) discard;")
	if k != "": assert("discard" in _crowd[k].code); m.shader = _crowd[k]
## The same mesh without what lies beyond z.
static func _until(m: ArrayMesh, z: float) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3): if minf(v[ix[i]].z, minf(v[ix[i + 1]].z, v[ix[i + 2]].z)) < z: keep.append_array(ix.slice(i, i + 3))
	a[Mesh.ARRAY_INDEX] = keep; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return out
func _folk(m: ArrayMesh) -> void: for q: ArrayMesh in WorldLod.groups(m, 20.0): var i := _add(q, people); i.custom_aabb = WorldLod.room(q); lod.add(i, i.custom_aabb, WorldLod.people(q, [0.45, 0.2]), FOLK, false, FACE)
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
## The locals turn to whoever comes close, the birds go up before whoever runs.
func step(dt: float, who: Vector2, v: float, street: Street) -> void:
	if birds.step(dt, who, v, street): Wx.ping("whoosh", 0.35)
	if toy != null: toy.visible = who.distance_to(Vector2(toy.p.x, toy.p.z)) < 30.0; toy.show_(dt)
	for k: String in locals:
		var l: Dictionary = locals[k]; if l.node == null: continue
		var to := who - (l.p as Vector2); var goal: float = Court.yaw(to) if to.length() < 3.6 and k != "uncle" else l.home; l.yaw = lerp_angle(l.yaw, goal, 1.0 - exp(-dt * 3.5)); (l.node as Node3D).rotation.y = l.yaw
