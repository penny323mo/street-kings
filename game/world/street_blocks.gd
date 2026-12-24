class_name StreetBlocks
extends Node3D
## The houses, walls and stands of a street, in blocks (tools/pipeline/world_blocks.py). What lies outside the picture costs nothing, what is far away has a version without the parts nobody can see from there, and a whole quarter seen from afar is drawn in one go.
## In every block the points and triangles for the distance come first, so a version is a piece cut from the front: nothing is computed when a street is opened. The very first are the boards behind shutters in the colour of their slats, which only the versions from afar use.
const HALF := 14.0                         # m from the camera to the box of a block: the same numbers as in world_blocks.py
const FAR := 28.0
const WHOLE := 24.0                        # the same to the box of a quarter
const SLACK := 1.05                        # it becomes lighter a little further off than it becomes full again, or it would change to and fro on the line
const FEW := 200                           # triangles: a quarter with fewer is never seen from afar
var quarters: Array = []                   # {node: the quarter from afar or null, box, far, blocks: [{node, box, m: [full, halfway, from afar], now}]}
var count := 0
## m: name -> mesh of the street file, list: "blocks" of its .json.
func build(m: Dictionary, list: Array, mat: Material) -> StreetBlocks:
	var joint: Array = []
	for b: Dictionary in list:
		var a := (m[b.name] as ArrayMesh).surface_get_arrays(0); var full := _front(a, b, 3); var q := int(b.quarter); while quarters.size() <= q: quarters.append({"node": null, "box": Rect2(), "far": false, "blocks": []}); joint.append([])
		var n := _add(full, mat); var box := Rect2(b.box[0], b.box[1], b.box[2] - b.box[0], b.box[3] - b.box[1]); quarters[q].box = box if quarters[q].blocks.is_empty() else (quarters[q].box as Rect2).merge(box); quarters[q].blocks.append({"node": n, "box": box, "m": [full, _front(a, b, 2), _front(a, b, 1)], "now": 0}); joint[q].append(_front(a, b, 0)); count += 1
	for q in quarters.size():
		var st := SurfaceTool.new(); var tris := 0
		for l: ArrayMesh in joint[q]: if l != null: st.append_from(l, 0, Transform3D.IDENTITY); tris += l.surface_get_array_index_len(0) / 3
		if tris >= FEW: quarters[q].node = _add(st.commit(), mat); quarters[q].node.visible = false
	return self
## The first points and triangles of a block, down to that level; null when there are none.
static func _front(a: Array, b: Dictionary, level: int) -> ArrayMesh:
	var n := int(b.points[level]); if n == 0: return null
	var out := []; out.resize(Mesh.ARRAY_MAX); for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]: out[k] = a[k].slice(0, n)
	out[Mesh.ARRAY_INDEX] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(int(b.boards) * 3 if level > 1 else 0, int(b.tris[level]) * 3); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out); return m
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
static func off(cam: Vector3, box: Rect2) -> float: var c := Vector2(cam.x, cam.z); return c.distance_to(c.clamp(box.position, box.end))
func step(cam: Vector3) -> void:
	for q: Dictionary in quarters:
		var far: bool = q.node != null and off(cam, q.box) > WHOLE * (1.0 if q.far else SLACK)
		if far != q.far: q.far = far; q.node.visible = far; for b: Dictionary in q.blocks: b.node.visible = not far
		if far: continue
		for b: Dictionary in q.blocks:
			var d := off(cam, b.box); var k := 2 if d > FAR * (1.0 if b.now == 2 else SLACK) else 1 if d > HALF * (1.0 if b.now >= 1 else SLACK) else 0
			if k != b.now: b.now = k; b.node.mesh = b.m[k]
