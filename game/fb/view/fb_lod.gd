class_name FbLod
extends RefCounted
## Lighter bodies for the distance of a match (FB-CAM-01). A character has about 13,000 triangles, drawn once for the body, once for the outline and both again for the shadow. Six of them seen from twelve metres do not need that.
## body: the same vertices with fewer triangles while he is far away, the full one near the camera. shade: a coarse figure on the same skeleton that is seen by the sun only; the body itself throws no shadow any more.
const NEAR := 7.6                            # m from the camera: nearer than that he is drawn in full
static var made := {}                        # id -> [body, shade], or [] when there are no lists that fit
var c: CharModel
var full: Mesh
var light: Mesh
var shade: MeshInstance3D
var far := false
static func key(m: ArrayMesh) -> Array:
	var k := []
	for s in m.get_surface_count(): var a := m.surface_get_arrays(s); k.append([(a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), hash(a[Mesh.ARRAY_INDEX])])
	return k
static func lists(id: String, m: ArrayMesh) -> Array:
	if made.has(id): return made[id]
	made[id] = []; var p := "res://fb/view/lod/%s.bin" % id
	if not FileAccess.file_exists(p): return []
	var f := FileAccess.open_compressed(p, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var d: Variant = f.get_var() if f else null
	if not d is Dictionary or d.key != key(m): push_warning("fb_lod: %s has a new body, run tests/fb_make_lods.gd" % id); return []
	var out := [ArrayMesh.new(), ArrayMesh.new()]
	for w in 2: for s in m.get_surface_count(): var a := _part(m.surface_get_arrays(s), d[["main_v", "shade_v"][w]][s], d[["main", "shade"][w]][s]); (out[w] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	made[id] = out; return out
## The arrays with these vertices only.
static func _part(a: Array, keep: PackedInt32Array, idx: PackedInt32Array) -> Array:
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_INDEX] = idx
	for k in Mesh.ARRAY_INDEX:
		if a[k] == null: continue
		var from: Variant = a[k]; var per: int = from.size() / n; var to: Variant = from.duplicate(); to.resize(keep.size() * per); var j := 0
		for i in keep: for q in per: to[j] = from[i * per + q]; j += 1
		o[k] = to
	return o
func _init(m: CharModel) -> void:
	c = m; full = m.mesh.mesh; var l := lists(m.head.id, full)
	if l.is_empty(): return
	light = l[0]; shade = MeshInstance3D.new(); shade.mesh = l[1]; shade.skin = m.mesh.skin; m.skel.add_child(shade); shade.skeleton = NodePath(".."); shade.custom_aabb = m.mesh.custom_aabb
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; shade.material_override = StandardMaterial3D.new(); m.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## d: m from the camera.
func step(d: float) -> void:
	if light == null: return
	var to := d > (NEAR - 0.5 if far else NEAR + 0.5)
	if to != far: far = to; c.mesh.mesh = light if far else full
