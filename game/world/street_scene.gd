class_name StreetScene
extends Node3D
## What stands round the court when one walks there: baked by tools/pipeline/world_street.py, drawn with the materials of Stage, so that both halves look like one place.
const DIR := "res://assets/world/"
const LOCALS := {"keeper": [-8.6, 14.2, 2.4], "auntie": [7.6, 27.0, -1.2], "uncle": [-11.95, 24.2, 1.57], "kid": [2.3, 38.0, -0.5]}          # x, z, which way he looks when nobody talks to him
var stage: Stage
var locals := {}                           # who -> {node, p, home}
var people: ShaderMaterial
func build(s: Stage, place: String) -> StreetScene:
	stage = s; var C: Dictionary = Stage.COURTS[Stage.now]; var f := DIR + "street_%s" % place; var m := Stage._mesh(f + ".stg"); var g := {"lit": C.lit, "shade": C.shade, "pano": Stage.pano(Stage.now), "grain": load("res://assets/env/grain.jpg")}
	var walls := Stage._sm("env", {"detail": load("res://assets/env/detail.png")}); people = s.crowd_mat
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load(f + "_signs.jpg")
	var fe := StandardMaterial3D.new(); fe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fe.albedo_texture = Stage.chain(); fe.albedo_color.a = C.net; fe.vertex_color_use_as_albedo = true; fe.vertex_color_is_srgb = true; fe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fe.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k: String in m:
		if not m[k] is Mesh: continue
		if k.begins_with("solid"): _add(m[k], walls)
		elif k.begins_with("fence"): _add(m[k], fe)
		elif k == "signs": _add(m[k], sg)
		elif k == "live": _add(m[k], s.live_mat).custom_aabb = AABB(Vector3(-40, -1, 5), Vector3(80, 16, 60))
		elif k.begins_with("folk"): _add(m[k], people)
		elif k.begins_with("floor_"): var w := k.trim_prefix("floor_"); _add(m[k], Stage._sm("ground", g.merged({"tex": load("res://assets/env/%s.jpg" % C.ground if w == "paving" else DIR + "floor_%s.jpg" % w), "gloss": C.gloss * (0.6 if w in ["paving", "waves"] else 1.0), "wet": 0.0, "calm": 0.8 if w in ["paving", "waves"] else 0.0})))
		elif k.begins_with("crowd_"): var who := k.trim_prefix("crowd_"); var a: Array = LOCALS[who]; var i := _add(m[k], people); i.position = Vector3(a[0], 0, a[1]); i.rotation.y = a[2]; locals[who] = {"node": i, "p": Vector2(a[0], a[1]), "home": float(a[2]), "yaw": float(a[2])}
	s.back.mesh = null                                     # the fourth side of the match is built anew further off, and its net goes with it
	for c in s.get_children(): if c is MeshInstance3D and c.material_override is StandardMaterial3D and (c.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: c.mesh = _until(c.mesh, 19.0)
	for c in s.get_children(): if c is MeshInstance3D and c.mesh is SphereMesh: c.position = Vector3(0, -4, 22); c.scale = Vector3.ONE * 1.15          # the sky goes with him: the hill stands further off than in a match
	return self
## The same mesh without what lies beyond z.
static func _until(m: ArrayMesh, z: float) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3): if minf(v[ix[i]].z, minf(v[ix[i + 1]].z, v[ix[i + 2]].z)) < z: keep.append_array(ix.slice(i, i + 3))
	a[Mesh.ARRAY_INDEX] = keep; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return out
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
## The locals turn to whoever comes close.
func step(dt: float, who: Vector2) -> void:
	for k: String in locals: var l: Dictionary = locals[k]; var to := who - (l.p as Vector2); var goal: float = Court.yaw(to) if to.length() < 3.6 and k != "uncle" else l.home; l.yaw = lerp_angle(l.yaw, goal, 1.0 - exp(-dt * 3.5)); (l.node as Node3D).rotation.y = l.yaw
