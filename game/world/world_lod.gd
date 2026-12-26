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
## The second step, from 22 m, where somebody is still sixty dots tall. Made coarse in one piece heads were gone there and who sat on a bench was an empty shirt: head, trunk and shoes are made coarser each for itself, with these shares, and nobody may lose a piece.
const FAR := [0.30, 0.20, 0.34]
const SOLE := 9.0                          # 64ths of a metre over his own floor: his shoes
const LESS := Vector3(0.16, 0.09, 0.16)    # m: if somebody has become so much smaller, a sleeve or a blouse is missing
static func people(m: ArrayMesh, shares: Array) -> Array:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var top := {}
	for i in v.size(): var w := _who(uv[i]); top[w] = maxf(top.get(w, -INF), v[i].y)
	var P := _parts(a, top); var head: PackedInt32Array = P[0]; var body: PackedInt32Array = P[1] + P[2]; if head.is_empty() or body.is_empty(): return coarser(m, shares)
	var n: int = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size(); var rest := clampf((float(shares[0]) * n - HEAD * head.size()) / body.size(), 0.15, 1.0); var out := [m, join(coarser(cut(a, head), [HEAD])[1], _whole(cut(a, body), rest, a, body))]; if shares.size() < 2: return out
	var b: Array = out[1].surface_get_arrays(0); var Q := _parts(b, top); var far: ArrayMesh = null
	for k in 3:
		if P[k].is_empty(): continue
		var few := _whole(cut(a, P[k]), FAR[k], b, Q[k]); far = few if far == null else join(far, few)
	out.append(far if (far.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 0.9 * (b[Mesh.ARRAY_INDEX] as PackedInt32Array).size() else out[1]); return out          # as heavy as the step before: then that one stays
static func _who(uv: Vector2) -> int: return roundi(fposmod(uv.x, 1.0) * 10000.0)
## The triangles of heads, trunks and shoes.
static func _parts(a: Array, top: Dictionary) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var out := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in range(0, ix.size(), 3):
		var k := 0 if (v[ix[i]].y + v[ix[i + 1]].y + v[ix[i + 2]].y) / 3.0 > float(top[_who(uv[ix[i]])]) - NECK else 2 if minf(uv[ix[i]].y, minf(uv[ix[i + 1]].y, uv[ix[i + 2]].y)) < SOLE else 1
		out[k].append_array(ix.slice(i, i + 3))
	return out
## One part of everybody with this share of its triangles; who has become smaller by it keeps what he has in b, the step before (of: his part there). There is nothing between: the engine offers a half, a fifth, a fourteenth.
static func _whole(part: ArrayMesh, share: float, b: Array, of: PackedInt32Array) -> ArrayMesh:
	var few: ArrayMesh = coarser(part, [share])[1]; var was := _span(part); var now := _span(few); var fine := {}; var lost := {}
	for w: int in was: var ok: bool = now.has(w) and (was[w].size - now[w].size - LESS).sign().is_equal_approx(-Vector3.ONE); (fine if ok else lost)[w] = true
	if lost.is_empty(): return few
	var back := _of(b, of, lost); if back.is_empty(): return few
	if fine.is_empty(): return cut(b, back)
	var f := few.surface_get_arrays(0); return join(cut(f, _of(f, f[Mesh.ARRAY_INDEX], fine)), cut(b, back))
static func _of(a: Array, ix: PackedInt32Array, who: Dictionary) -> PackedInt32Array:
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var out := PackedInt32Array(); for i in range(0, ix.size(), 3): if who.has(_who(uv[ix[i]])): out.append_array(ix.slice(i, i + 3))
	return out
static func _span(m: ArrayMesh) -> Dictionary:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var out := {}
	for i in v.size(): var w := _who(uv[i]); out[w] = (out[w] as AABB).expand(v[i]) if out.has(w) else AABB(v[i], Vector3.ZERO)
	return out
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
