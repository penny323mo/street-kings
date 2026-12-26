extends SceneTree
## What can stand between the lens and him on a walk: the table that game/world/peep.gd asks (CR-073, EASE-07). Everything that is drawn at a place and cannot be seen through goes into cells of 10 cm; of these the ones stay that lie within reach of the camera of somebody who walks there.
## Usage: godot --headless --path game -s ../tools/pipeline/world_cover.gd [-- place ...]   writes assets/world/cover_<place>.bin. Again whenever something is built, moved or taken away at a place: tests/world_grounds.gd and tests/world_street.gd say so when it was forgotten.
const REACH := 5.4                         # m from where he can stand: further off the camera never is
const STILL := [0, 1, 2, 3, 9]             # what live.gdshader leaves about where its points say: trees, cloth, lanterns, flags. Cars, birds and leaves are somewhere else
## Drawn, but no cover: the sky, what lies flat on the floor, wire, nets and glass, little lights, puffs and rings, the ball and the mark that shows where it is behind somebody.
const OPEN := ["sky", "fb_sky", "ground", "fb_floor", "net", "fb_net", "fence", "fb_wire", "glass", "digits", "glowing", "pop", "fb_mark", "ball", "fb_ball_through", "crowd", "fb_crowd", "drip", "water", "fb_water", "sea", "fb_halo", "ghost"]
func _init() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://world_cover.json"; SaveGame.load_all(); var only := OS.get_cmdline_user_args()
	for id: String in Street.places():
		if not only.is_empty() and not id in only: continue
		var e := Explore.new(); root.add_child(e); e.setup("lok", id, "", Journey.fresh("lok")); e.set_physics_process(false); e.set_process(false); if e.peep.mats.is_empty(): e._give_way()          # it has no table yet
		var odd := []; var F := faces(e, odd); assert(odd.is_empty(), "not known whether this covers him: %s" % [odd])
		var t := bake(F, stands(e)); var raw := PackedInt32Array(t.head).to_byte_array(); raw.append_array((t.tiles as PackedInt32Array).to_byte_array()); raw.append_array((t.bits as PackedInt32Array).to_byte_array())
		var f := FileAccess.open(Peep.path(id), FileAccess.WRITE); f.store_32(raw.size()); f.store_buffer(raw.compress(FileAccess.COMPRESSION_DEFLATE)); f.close()          # as Peep.whole() reads it; tools/pipeline/world_tight.py packs it closer
		print("%s: %d triangles, %d x %d tiles, %d with something in them, %.0f KB, file %.0f KB" % [id, F.size() / 3, t.head[2], t.head[3], t.bits.size() / Peep.TILE / Peep.TILE, t.bits.size() / 256.0, FileAccess.get_file_as_bytes(Peep.path(id)).size() / 1024.0])
		e.queue_free(); await process_frame; await process_frame
	quit()
## Every triangle that covers what is behind it, three points each, in metres of the world. odd: what is neither in the list above nor can have a hole.
static func faces(e: Explore, odd := []) -> PackedVector3Array:
	var out := PackedVector3Array(); var far := []; if e.scene.blocks != null: far = e.scene.blocks.quarters.map(func(q: Dictionary) -> Node: return q.node)          # the same houses once more for the distance
	var signs := e.peep.signs.map(func(q: Array) -> Node: return q[0])
	for n: Node in e.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D; var up := n; var body := false; while up != null and up != e: body = body or up is CharModel or up is Pigeons or up is CageBall or up is StreetBus; up = up.get_parent()
		if body or not g.visible or n.has_meta("moves") or n in far or n.get_parent() != null and n.get_parent() is Node3D and not (n.get_parent() as Node3D).is_visible_in_tree(): continue
		var mesh: Mesh = null; var L: Array[Transform3D] = []
		if g is MeshInstance3D: mesh = (g as MeshInstance3D).mesh; L = [g.global_transform]
		elif g is MultiMeshInstance3D: var mm := (g as MultiMeshInstance3D).multimesh; mesh = mm.mesh if mm != null else null; for t: Transform3D in g.get_meta("at", []): L.append(g.global_transform * t)
		if mesh == null or mesh is ImmediateMesh or mesh is PlaneMesh and not mesh is QuadMesh or mesh is SphereMesh: continue
		var m := g.material_override as ShaderMaterial; var i := e.peep.mats.find(m) if m != null else -1; var k := (e.peep.plain[i] if i >= 0 else m.shader).resource_path.get_file().get_basename() if m != null else ""
		if (n in signs or i >= 0) and not L.is_empty(): var v := _still(mesh) if k == "live" else mesh.get_faces(); for t: Transform3D in L: out.append_array(t * v)
		elif not (k in OPEN or m != null and (m == e.scene.people or m in e.scene.skins) or _flat(mesh)): odd.append("%s %s %s" % [n.get_path(), k, mesh.get_aabb().size])
	return out
static func _flat(m: Mesh) -> bool: return m.get_aabb().size.y < 0.05
static func _still(m: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in range(0, ix.size(), 3): if floori(uv[ix[j]].y + 0.001) in STILL: out.append(v[ix[j]]); out.append(v[ix[j + 1]]); out.append(v[ix[j + 2]])
	return out
## Every point he can get to, half a metre apart.
static func stands(e: Explore) -> Array:
	const S := 0.5; var A: Array = e.street.plan.area; var out := []; for x in range(ceili(A[0] / S), floori(A[2] / S) + 1): for z in range(ceili(A[1] / S), floori(A[3] / S) + 1): var p := Vector2(x, z) * S; if e._inside(p) and e.street.free_at(p, Explore.BODY - 0.02): out.append(p)
	return out
static func bake(F: PackedVector3Array, at: Array) -> Dictionary:
	const T := Peep.CELL * Peep.TILE; var keep := {}; var r := ceili(REACH / T)
	for p: Vector2 in at:
		var c := Vector2i((p / T).floor()); for i in range(-r, r + 1): for j in range(-r, r + 1): var q := c + Vector2i(i, j); if not keep.has(q) and Rect2(Vector2(q) * T, Vector2(T, T)).grow(REACH).has_point(p) and p.distance_to(p.clamp(Vector2(q) * T, Vector2(q + Vector2i.ONE) * T)) < REACH: keep[q] = true
	var cells := {}; const TOP := Peep.LOW + Peep.LAYER * 32.0
	for i in range(0, F.size(), 3):
		var a := F[i]; var b := F[i + 1]; var c := F[i + 2]; if maxf(a.y, maxf(b.y, c.y)) <= Peep.LOW or minf(a.y, minf(b.y, c.y)) >= TOP: continue
		var P: Array[Vector3] = _cut(_cut([a, b, c], 1, Peep.LOW, 1.0), 1, TOP, -1.0); if P.size() < 3: continue
		var lo := P[0]; var hi := P[0]; for q in P: lo = lo.min(q); hi = hi.max(q)
		for x in range(floori(lo.x / T), floori(hi.x / T) + 1): for z in range(floori(lo.z / T), floori(hi.z / T) + 1): if keep.has(Vector2i(x, z)): _tile(cells, Vector2i(x, z), _cut(_cut(_cut(_cut(P, 0, x * T, 1.0), 0, (x + 1) * T, -1.0), 2, z * T, 1.0), 2, (z + 1) * T, -1.0))
	var K := cells.keys(); K.sort(); var m := Vector2i(1 << 30, 1 << 30); var n := -m; for q: Vector2i in K: m = m.min(q); n = n.max(q)
	var w := n.x - m.x + 1; var d := n.y - m.y + 1; var tiles := PackedInt32Array(); tiles.resize(w * d); tiles.fill(-1); var bits := PackedInt32Array(); for i in K.size(): tiles[(K[i].y - m.y) * w + K[i].x - m.x] = i; bits.append_array(cells[K[i]])
	return {"head": [m.x, m.y, w, d], "tiles": tiles, "bits": bits}
## The cells one piece of a triangle touches in one tile, each from its lowest to its highest point there.
static func _tile(cells: Dictionary, q: Vector2i, P: Array[Vector3]) -> void:
	if P.size() < 3: return
	if not cells.has(q): var e := PackedInt32Array(); e.resize(Peep.TILE * Peep.TILE); cells[q] = e
	var B: PackedInt32Array = cells[q]; var x := _span(P, 0, q.x)
	for i in range(x.x, x.y + 1):
		var R := _cut(_cut(P, 0, (q.x * Peep.TILE + i) * Peep.CELL, 1.0), 0, (q.x * Peep.TILE + i + 1) * Peep.CELL, -1.0); if R.size() < 3: continue
		var z := _span(R, 2, q.y)
		for j in range(z.x, z.y + 1):
			var S := _cut(_cut(R, 2, (q.y * Peep.TILE + j) * Peep.CELL, 1.0), 2, (q.y * Peep.TILE + j + 1) * Peep.CELL, -1.0); if S.size() < 3: continue
			var lo := INF; var hi := -INF; for p in S: lo = minf(lo, p.y); hi = maxf(hi, p.y)
			var l := clampi(floori((lo - Peep.LOW) / Peep.LAYER), 0, 31); var h := clampi(floori((hi - Peep.LOW) / Peep.LAYER), 0, 31); B[j * Peep.TILE + i] = B[j * Peep.TILE + i] | ((2 << h) - (1 << l))
	cells[q] = B
static func _span(P: Array[Vector3], k: int, tile: int) -> Vector2i:
	var lo := INF; var hi := -INF; for p in P: lo = minf(lo, p[k]); hi = maxf(hi, p[k])
	return Vector2i(clampi(floori(lo / Peep.CELL + 0.0001) - tile * Peep.TILE, 0, Peep.TILE - 1), clampi(floori(hi / Peep.CELL - 0.0001) - tile * Peep.TILE, 0, Peep.TILE - 1))
## What of a flat piece lies on that side of a plane across axis k.
static func _cut(P: Array[Vector3], k: int, at: float, s: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in P.size():
		var a := P[i]; var b := P[(i + 1) % P.size()]; var da := (a[k] - at) * s; var db := (b[k] - at) * s; if da >= 0.0: out.append(a)
		if da > 0.0 and db < 0.0 or da < 0.0 and db > 0.0: out.append(a.lerp(b, da / (da - db)))
	return out
## For the tests: how he is covered by the triangles themselves, not by the table. his head and his hips both, each in the middle and 10 (15) cm to both sides; drawn: by what is still drawn there, else by whatever stands there.
class Sight:
	var tri := TriangleMesh.new()
	func _init(F: PackedVector3Array) -> void: tri.create_from_faces(F)
	func hides(e: Explore, drawn: bool) -> bool:
		var cam := e.view.cam; var at := e.view.chars[0].position; var w := Vector2(at.x - cam.position.x, at.z - cam.position.z).normalized(); var rt := Vector3(-w.y, 0, w.x)
		for y: float in [1.62, 0.95]: for x: float in [0.0, -1.0, 1.0]: if not stops(e.peep, cam, at + rt * x * (0.10 if y > 1.0 else 0.15) + Vector3(0, y, 0), drawn): return false
		return true
	func stops(peep: Peep, cam: Camera3D, b: Vector3, drawn: bool) -> bool:
		var v := b - cam.position; var a := cam.position + v * clampf(cam.near / maxf(v.dot(-cam.basis.z), 0.01), 0.0, 0.9); var p := a
		for _i in 90:
			var h := tri.intersect_segment(p, b); if h.is_empty(): break
			if not drawn or peep.gone(h.position) < 0.5: return true
			p = (h.position as Vector3) + v.normalized() * 0.01
		for q: Vector2 in peep.beside: var u := peep._meets(a, b, q); if u > 0.0 and (not drawn or peep.gone(a.lerp(b, u)) < 0.5): return true
		return false
