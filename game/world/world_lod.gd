class_name WorldLod
extends RefCounted
## Lighter meshes for what is far from the camera, made while a place is built (about 50 ms for a street on this Mac). The distance decides, not the size of the screen, so the weight of a picture is the same everywhere.
var list: Array = []                       # {node, box (where it stands), m: [ArrayMesh, the full one first], d: [m from the camera where the next one begins], now, keep}
## keep: only the distance counts, `plain` does not. whole: nearer than this many metres it does not count either: a face one stands before is never the light one.
func add(node: MeshInstance3D, box: AABB, m: Array, d: Array, keep := false, whole := 0.0) -> void: list.append({"whole": whole, "node": node, "box": box, "m": m, "d": d, "now": 0, "keep": keep})
## plain: a weaker device, or somebody close by needs the triangles more: the full mesh is not used.
func step(cam: Vector3, plain: bool) -> void:
	for l: Dictionary in list:
		var box: AABB = l.box; var far := cam.distance_to(cam.clamp(box.position, box.end)); var k := 0
		for i in l.d.size(): if far > float(l.d[i]) * (0.94 if l.now > i else 1.0): k = i + 1          # a little slack, or it would flicker on the line
		if plain and not l.keep and far > l.whole * (0.94 if l.now > 0 else 1.0): k = maxi(k, 1)
		if k != l.now: l.now = k; (l.node as MeshInstance3D).mesh = l.m[k]
## The same surface with about these shares of the triangles; whatever the engine cannot make coarser without harm stays as it is.
static func coarser(m: ArrayMesh, shares: Array) -> Array:
	var a := m.surface_get_arrays(0); var full: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", _how(a)); im.generate_lods(25.0, 60.0, []); var out := [m]
	for s: float in shares:
		var best := full
		for i in im.get_surface_lod_count(0): var g := im.get_surface_lod_indices(0, i); if g.size() > full.size() * s * 0.7 and absf(g.size() - full.size() * s) < absf(best.size() - full.size() * s): best = g          # much coarser than asked for is seen: a crown of leaves becomes a paper hat
		out.append(m if best.size() == full.size() else cut(a, best))
	return out
## The same for people, whose heads the engine takes for small loose parts: at half the triangles they lost their hair. The head keeps HEAD of its own in the first step, the body pays for it, and the sum is the share asked for.
const HEAD := 0.5
const NECK := 0.30                         # m below the top of the hair
static func people(m: ArrayMesh, shares: Array) -> Array:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var who := PackedInt32Array(); who.resize(v.size()); var top := {}
	for i in v.size(): var w := roundi(fposmod(uv[i].x, 1.0) * 10000.0); who[i] = w; top[w] = maxf(top.get(w, -INF), v[i].y)
	var head := PackedInt32Array(); var body := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if (v[ix[i]].y + v[ix[i + 1]].y + v[ix[i + 2]].y) / 3.0 > float(top[who[ix[i]]]) - NECK: head.append_array(ix.slice(i, i + 3))
		else: body.append_array(ix.slice(i, i + 3))
	var out := coarser(m, shares); if head.is_empty() or body.is_empty(): return out
	var rest := clampf((float(shares[0]) * ix.size() - HEAD * head.size()) / body.size(), 0.15, 1.0); out[1] = join(coarser(cut(a, head), [HEAD])[1], coarser(cut(a, body), [rest])[1]); return out
static func _how(a: Array) -> int: return 0 if a[Mesh.ARRAY_CUSTOM0] == null else (Mesh.ARRAY_CUSTOM_RGBA_FLOAT if a[Mesh.ARRAY_CUSTOM0].size() == 4 * a[Mesh.ARRAY_VERTEX].size() else Mesh.ARRAY_CUSTOM_RGB_FLOAT) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
## These triangles as a mesh of their own, with the points they need and no others.
static func cut(a: Array, of: PackedInt32Array) -> ArrayMesh:
	var ix := of.duplicate(); var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(); var to := PackedInt32Array(); to.resize(nv); to.fill(-1); for i in ix: to[i] = 0
	var runs := PackedInt32Array(); var n := 0; var i := 0                   # runs of points that are used: whole pieces are copied, one by one would be slow
	while i < nv:
		if to[i] < 0: i += 1; continue
		var from := i
		while i < nv and to[i] == 0: to[i] = n; n += 1; i += 1
		runs.append(from); runs.append(i)
	for j in ix.size(): ix[j] = to[ix[j]]
	var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_INDEX] = ix
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
		if a[k] == null: continue
		var w: int = a[k].size() / nv; var b: Variant = a[k].slice(0, 0); for j in range(0, runs.size(), 2): b.append_array(a[k].slice(runs[j] * w, runs[j + 1] * w))
		out[k] = b
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, _how(a)); return m
## The room people need who sway, jump and throw their arms up.
static func room(m: ArrayMesh) -> AABB: var b := m.get_aabb(); return AABB(b.position - Vector3(0.3, 0.1, 0.3), b.size + Vector3(0.6, 1.1, 0.6))
## Two meshes with the same kinds of arrays in one.
static func join(m: ArrayMesh, n: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var b := n.surface_get_arrays(0); var by: int = a[Mesh.ARRAY_VERTEX].size(); var ix: PackedInt32Array = b[Mesh.ARRAY_INDEX]; for i in ix.size(): ix[i] += by
	b[Mesh.ARRAY_INDEX] = ix
	for k in Mesh.ARRAY_MAX: if a[k] != null: var to: Variant = a[k]; to.append_array(b[k]); a[k] = to
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, _how(a)); return out
## People of one mesh in groups by where they stand, cells of `size` metres: each has a number of his own in the fraction of UV.x (folk.py).
static func groups(m: ArrayMesh, size: float) -> Array: return cells(m, size).values()
static func cells(m: ArrayMesh, size: float) -> Dictionary:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var where := {}; var out := {}; var top := {}
	for i in v.size(): var w := roundi(fposmod(uv[i].x, 1.0) * 10000.0); if not top.has(w) or v[i].y > v[top[w]].y: top[w] = i          # where somebody stands is asked of all his points, so that his full and his light body come into the same group
	for i in range(0, ix.size(), 3):
		var who := roundi(fposmod(uv[ix[i]].x, 1.0) * 10000.0); if not where.has(who): var p := v[top[who]]; where[who] = Vector2i(floori(p.x / size), floori(p.z / size))
		var c: Vector2i = where[who]; if not out.has(c): out[c] = PackedInt32Array()
		out[c].append_array(ix.slice(i, i + 3))
	for c: Vector2i in out: out[c] = cut(a, out[c])
	return out
