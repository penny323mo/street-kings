class_name GroundScene
extends StreetScene
## Every ground besides Tap Seac when somebody walks there: the place of the match as it is, plus the few things world_ground.py has built (assets/world/ground_<place>.stg), an open gate in the cage and the ball in it (CR-056).
const CELL := 10.0                         # m: people in groups, so that who stands behind the camera costs nothing
const STANDS := 6.0                        # s the bus of the line stands at the stop
const NIGHT := 0.80                        # lit signs of a night ground are not brighter than its lamps
var bus: StreetBus                         # the one that has brought him, until it is out of sight
var wait := 0.0
var line := 0.0                            # s from one bus of the line to the next, 0: only the one that has brought him
var passers: Passers                       # who walks about
var tales: TaleProps                       # what is told of here and can be seen
func build(s: Stage, place: String) -> StreetScene:
	stage = s; var P := Street.plan_of(place); var walls: Material = s.back.material_override; var night: bool = _look().stars > 0.0
	var young: Array = P.get("make", []).filter(func(q: Array) -> bool: return q[0] == "young"); var b := _add(_felled(_without(s.back.mesh, P.get("drop", [])), young, false), walls); s.back.mesh = null; b.name = "Fourth"          # the match takes this side away for its camera
	people = s.crowd_mat; Thin.put(people, people.shader.resource_path.ends_with("crowd.gdshader")); _guests(P.get("guests", [])); _nearby(P.get("stand", [])); _named(P.get("folk", {})); if s.people != null: _folk(_fewer(s)); s.people.mesh = null; s.people = null; s.crowd_ix = PackedInt32Array()
	var fe := ShaderMaterial.new(); fe.shader = load("res://world/shaders/fence.gdshader"); fe.set_shader_parameter("chain", Stage.chain()); fe.set_shader_parameter("net", _look().get("net", 0.4) if not s is FbStage else 0.4)
	for c in s.get_children(): if c is MeshInstance3D and c.material_override is StandardMaterial3D and (c.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: c.material_override = fe          # a net right before the lens is only a grey bar
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load(DIR + "ground_signs.jpg"); if night: sg.albedo_color = Color(NIGHT, NIGHT, NIGHT)
	var f := DIR + "ground_%s.stg" % place
	if FileAccess.file_exists(f):
		var m := Stage._mesh(f); for k: String in ["solid", "live", "signs", "fence"]: if m.has(k): _add(m[k], {"solid": walls, "live": s.live_mat, "signs": sg, "fence": fe}[k])
		for k: String in m: if k.begins_with("solid_across"): _close(_add(m[k], walls), k.ends_with("near"))          # what stands beyond the road, in stretches: with his back to it none of it is drawn
		_make_way(s, b, m.head.get("cut", {}), fe); for k: String in m.head.get("set", {}): _many(k, m["solid_one_" + k.get_slice("@", 0)], m.head.set[k], walls)
		if m.has("signs_own"): var own := sg.duplicate() as StandardMaterial3D; own.albedo_texture = load(DIR + "ground_%s_shops.jpg" % place); _add(m.signs_own, own)          # the shops of this place (tools/pipeline/world_arcade.py)
		if P.has("line"): line = P.line
		if P.has("pass"): passers = Passers.put(self, P["pass"], m); if P.has("ride"): passers.drive(self, P.lane, P.ride)
		Passers.seats(self, m); if m.has("live_young"): grown = m.live_young
	if P.has("birds"): var L := _look(); birds = Pigeons.new().build(P.birds, Street.new(place), L.lit, L.shade); birds.custom_aabb = AABB(Vector3(P.area[0], 0, P.area[1]), Vector3(P.area[2] - P.area[0], 9, P.area[3] - P.area[1])); add_child(birds)
	if P.has("slide"): _open(s, walls, P.slide)
	if P.has("soft"): _soft(P.soft)
	var beyond := FarSide.build(P.get("make", [])); if beyond != null: _add(beyond, walls).name = "Beyond"
	_pieces(P.get("make", []), walls, night); for c in s.get_children(): if c is MeshInstance3D and c.material_override == s.live_mat: c.mesh = _felled(_bare(c.mesh, P.make.filter(func(q: Array) -> bool: return q[0] == "tree")), young, true)
	var T: Dictionary = P.get("tell", {})
	if T.has("shirts"): for c in s.get_children(): if c is MeshInstance3D and c.material_override == s.live_mat: c.mesh = TaleProps.shirts(c.mesh, T.shirts)
	if not T.is_empty(): tales = TaleProps.put(T, walls); add_child(tales)
	if s is FbStage and P.has("cage"): GateCage.put_into(s, int(P.gate)); toy = CageBall.make(P.cage); if toy != null: add_child(toy)
	return self
## What the walk has anew is taken out of the place of the match (tools/pipeline/world_ground.py, clearing): it has looked up the runs of triangles, nobody goes through them here.
func _make_way(s: Stage, fourth: MeshInstance3D, cut: Dictionary, wire: Material) -> void:
	for k: String in cut:
		var n := fourth; if k in ["solid", "fence"]: for c in s.get_children(): if c is MeshInstance3D and c != s.back and c.material_override == (fourth.material_override if k == "solid" else wire): n = c; break
		var a := n.mesh.surface_get_arrays(0); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; if ix.size() != int(cut[k][0]): continue          # another file: tests/world_grounds.gd says so
		var keep := PackedInt32Array(); var at := 0
		for r: Array in cut[k].slice(1): keep.append_array(ix.slice(at, int(r[0]) * 3)); at = int(r[1]) * 3
		keep.append_array(ix.slice(at)); a[Mesh.ARRAY_INDEX] = keep; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); n.mesh = m
## What only somebody in the lane sees is not drawn from further off: the court lies on the other side of the houses.
const LANE := 44.0                         # m from the middle of it
func _close(n: GeometryInstance3D, near: bool) -> void: if near: n.visibility_range_end = LANE
## One piece that stands there many times: [x, y, z, its long side x, y, z, how high, how deep, red, green, blue], in hundredths. The long side may climb: a balustrade beside a road does.
func _many(k: String, piece: Mesh, rows: Array, mat: Material) -> void:
	var L: Array[Transform3D] = []; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = piece; mm.instance_count = rows.size()
	for j in rows.size(): var q: Array = rows[j].map(func(v: float) -> float: return v * 0.01); var x := Vector3(q[3], q[4], q[5]); L.append(Transform3D(Basis(x, Vector3(0, q[6], 0), x.cross(Vector3.UP).normalized() * float(q[7])), Vector3(q[0], q[1], q[2]))); mm.set_instance_transform(j, L[j]); mm.set_instance_color(j, Color(q[8], q[9], q[10]))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); i.name = "Many" + k.replace("@", "_").to_pascal_case(); i.set_meta("at", L); _close(i, k.ends_with("@w"))          # w: what stands in the lane
## The trees of the fourth side were made for a camera that never comes near them: those beside the way are taken out and a good one stands there instead, the same everywhere, turned and as tall as the table says.
const TALL := 6.0
const YOUNG := 5.5                         # m, as in world_ground.py
var grown: ArrayMesh                       # the young tree of this place, in its own light (ground_<place>.stg)
const PIECE := {"rail": 3.4, "plant": 6.8}          # m, the same numbers as in world_ground.py
const DIM := Color(0.62, 0.72, 0.92)       # by night: the pieces are baked in the light of Tap Seac
static var _kit := {}
var pieces := {}                           # where they stand: kind -> [Transform3D]
## Railings, troughs and trees: one piece of each (kit.stg), set down where the table says.
func _pieces(make: Array, walls: Material, night: bool) -> void:
	var at := {"rail": [], "plant": [], "tree": [], "young": []}; pieces = at
	for q: Array in make:
		if q[0] == "tree": at.tree.append(Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * float(q[3]) / TALL), Vector3(q[1], 0, q[2])))
		elif q[0] == "young": at.young.append(Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3(0.94 + 0.04 * (at.young.size() % 4), 1.0, 0.94 + 0.04 * (at.young.size() % 4)) * float(q[3]) / YOUNG), Vector3(q[1], q[5] if q.size() > 5 else 0.0, q[2])))
		elif at.has(q[0]):
			var a := Vector2(q[1], q[2]); var b := Vector2(q[3], q[4]); var x := b.x - a.x >= b.y - a.y; var wide := 1.0; if q[0] == "plant": var m := (a + b) * 0.5; wide = (b.y - a.y if x else b.x - a.x) / 0.9; a = Vector2(a.x, m.y) if x else Vector2(m.x, a.y); b = Vector2(b.x, m.y) if x else Vector2(m.x, b.y)
			var l := a.distance_to(b); var n := maxi(1, roundi(l / float(PIECE[q[0]])))
			for i in n: var p := a.lerp(b, (i + 0.5) / n); at[q[0]].append(Transform3D(Basis(Vector3.UP, 0.0 if x else PI / 2) * Basis.from_scale(Vector3(l / n / float(PIECE[q[0]]), 1.0, wide)), Vector3(p.x, 0, p.y)))
	if _kit.is_empty(): _kit = Stage._mesh(DIR + "kit.stg")
	for k: String in at:
		var L: Array = at[k]; if L.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _kit.live if k == "tree" else grown if k == "young" else _kit["solid_" + k]; mm.instance_count = L.size(); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = stage.live_mat if k in ["tree", "young"] else walls; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); i.name = k.capitalize()
		i.set_meta("at", L)          # without a window the engine forgets where they stand, and world_cover.gd has to know
		for j in L.size(): mm.set_instance_transform(j, L[j]); mm.set_instance_color(j, Color.WHITE.darkened(0.06 * (j % 3)) if k == "young" else DIM if night else Color.WHITE)
## Light and shade on a floor that is one picture (CR-090, LIVE-06): round patches that fade out, [x, z, half as wide, half as long, colour, how strong], the light first. All of them are one order.
func _soft(list: Array) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 20
	for q: Array in list:
		var c := Color(q[4]); var at := Vector3(q[0], 0.012, q[1]); var p := func(i: int, r: float) -> Vector3: return at + Vector3(cos(TAU * i / n) * float(q[2]) * r, 0.0, sin(TAU * i / n) * float(q[3]) * r)
		for i in n:
			for t: Array in [[at, 1.0, p.call(i, 0.5), 0.6, p.call(i + 1, 0.5), 0.6], [p.call(i, 0.5), 0.6, p.call(i, 1.0), 0.0, p.call(i + 1, 1.0), 0.0], [p.call(i, 0.5), 0.6, p.call(i + 1, 1.0), 0.0, p.call(i + 1, 0.5), 0.6]]:
				for k in 3: st.set_color(Color(c, float(q[5]) * float(t[k * 2 + 1]))); st.add_vertex(t[k * 2])
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; _add(st.commit(), mat).name = "Soft"
## What moves in the place of the match, without the trees that stand anew: UV.y of a tree is 1 to 2 (live.gdshader).
static func _bare(m: ArrayMesh, trees: Array) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var k := uv[ix[i]].y; var p := v[ix[i]]; var gone := false
		if k > 0.99 and k < 1.995: for t: Array in trees: gone = gone or Vector2(p.x - t[1], p.z - t[2]).length() < 0.78 * float(t[3])
		if not gone: keep.append_array(ix.slice(i, i + 3))
	return m if keep.size() == ix.size() else WorldLod.cut(a, keep)
## The playground (CR-090, LIVE-05): what is in the way of an open slide is taken out of its tower, and the fence gets a gate between two of its posts. A rail runs along the whole fence in one piece: it is cut there.
func _open(s: Stage, walls: Material, q: Dictionary) -> void:
	var at := Transform3D(Basis(Vector3.UP, q.at[2]), Vector3(q.at[0], 0, q.at[1])).affine_inverse(); var rooms: Array = q.cut.map(func(b: Array) -> AABB: return AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2])))
	for c in s.get_children():
		if not c is MeshInstance3D or c.mesh == null or c.mesh.get_surface_count() == 0: continue
		if c.material_override == walls: c.mesh = _gap(c.mesh, at, rooms, q.gate)
		elif c.material_override is ShaderMaterial and (c.material_override as ShaderMaterial).shader.resource_path.ends_with("fb_wire.gdshader"): c.mesh = _gap(c.mesh, at, [], q.gate)
static func _gap(m: ArrayMesh, at: Transform3D, rooms: Array, gate: Array) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array(); var z: float = gate[2]; var from := 0; a[Mesh.ARRAY_TANGENT] = null
	for i in range(0, ix.size(), 3):          # what stays is copied in runs: nearly everything stays
		var p := v[ix[i]]; var near := absf(p.z - z) < 0.12 and p.y < 1.4 and p.y > 0.08
		if not near and (rooms.is_empty() or absf(p.x - at.affine_inverse().origin.x) > 7.0): continue
		var q := v[ix[i + 1]]; var r := v[ix[i + 2]]; var gone := false
		if near and absf(q.z - z) < 0.12 and absf(r.z - z) < 0.12 and minf(p.x, minf(q.x, r.x)) < gate[1] - 0.07 and maxf(p.x, maxf(q.x, r.x)) > gate[0] + 0.07: gone = true
		else: var c := at * ((p + q + r) / 3.0); gone = rooms.any(func(b: AABB) -> bool: return b.has_point(c))
		if not gone: continue
		keep.append_array(ix.slice(from, i)); from = i + 3
		if near: for side in 2: keep.append_array(_beside(a, ix.slice(i, i + 3), gate[side], 1.0 if side == 1 else -1.0))
	keep.append_array(ix.slice(from)); a[Mesh.ARRAY_INDEX] = keep; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); return out
## What of a triangle lies beyond x on that side, with new points where it is cut.
static func _beside(a: Array, t: PackedInt32Array, x: float, side: float) -> PackedInt32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var P := PackedInt32Array(); var out := PackedInt32Array()
	for i in 3:
		var p := t[i]; var q := t[(i + 1) % 3]; var d := (v[p].x - x) * side; var e := (v[q].x - x) * side
		if d >= 0.0: P.append(p)
		if d * e < 0.0:
			var n: int = a[Mesh.ARRAY_VERTEX].size(); P.append(n); if a[Mesh.ARRAY_CUSTOM0] != null: var L: Variant = a[Mesh.ARRAY_CUSTOM0]; var w: int = L.size() / n; L.append_array(L.slice(p * w, p * w + w)); a[Mesh.ARRAY_CUSTOM0] = L
			for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]: if a[k] != null: var L: Variant = a[k]; L.append(lerp(L[p], L[q], d / (d - e))); a[k] = L
	for i in range(2, P.size()): out.append_array([P[0], P[i - 1], P[i]])
	return out
## The young trees of the match, a few lumps with flat sides: taken away where a rounder one stands instead, crown and trunk, but not the stakes. kind: only what moves like a tree.
static func _felled(m: ArrayMesh, young: Array, kind: bool) -> ArrayMesh:
	if young.is_empty(): return m
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var c := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; var gone := false
		if not kind or uv[ix[i]].y > 0.99 and uv[ix[i]].y < 1.995: for t: Array in young: var d := Vector2(c.x - t[1], c.z - t[2]).length(); gone = gone or d < 0.42 * float(t[3]) and c.y > 0.345 * float(t[3]) and c.y < 1.3 * float(t[3]) or d < 0.2 and c.y > 0.05
		if not gone: keep.append_array(ix.slice(i, i + 3))
	return m if keep.size() == ix.size() else WorldLod.cut(a, keep)
static func _without(m: ArrayMesh, boxes: Array) -> ArrayMesh:
	if boxes.is_empty(): return m
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array(); var R := boxes.map(func(q: Array) -> Rect2: return Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	for i in range(0, ix.size(), 3): var c := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; if not R.any(func(r: Rect2) -> bool: return r.has_point(Vector2(c.x, c.z))): keep.append_array(ix.slice(i, i + 3))
	return WorldLod.cut(a, keep)
func _look() -> Dictionary: return FbStage.PITCHES[FbStage.here] if stage is FbStage else Stage.COURTS[Stage.now]
## Who has a name here: out of the crowd of the match, or one of the four of Tap Seac in other clothes. They stand in the list of all who are in the way (feet()) like everybody else.
func _named(F: Dictionary) -> void:
	var want := {}; for k: String in F: if F[k].has("crowd"): want[Folk.number(int(F[k].crowd))] = k
	if not want.is_empty():
		var a := stage.fine.surface_get_arrays(0); var L := Folk.sort(a, a[Mesh.ARRAY_INDEX], want); a[Mesh.ARRAY_INDEX] = L[""]; var rest := ArrayMesh.new(); rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); stage.fine = rest; if not stage.crowd_ix.is_empty(): stage.crowd_ix = Folk.sort(a, stage.crowd_ix, want)[""]
		for k: String in want.values(): var i := int(F[k].crowd); var p := _v(stage.spots[i]); Folk.stand(self, k, Folk.alone(a, L[k], Vector3(p.x, 0, p.z)), F[k].at); stage.spots[i] = Vector3(F[k].at[0], 1.6, F[k].at[1])
	for k: String in F: if F[k].has("body"): Folk.stand(self, k, Folk.dress(F[k].body, F[k], locals.size() + 1), F[k].at, F[k].body == "uncle"); stage.spots.append(Vector3(F[k].at[0], 1.6, F[k].at[1]))
## Who of the crowd of the match stands or sits somewhere else while nobody plays (CR-090, LIVE-06): [number, x, z, where he looks, how high the floor lies there if not 0]. The same body in the same order of the picture: it costs nothing.
func _guests(list: Array) -> void:
	if list.is_empty(): return
	var a := stage.fine.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var w: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var size := c.size() / v.size(); var who := {}
	for q: Array in list: who[Folk.number(int(q[0]))] = {"q": q, "at": PackedInt32Array(), "face": Vector3.ZERO, "low": 9.0}
	for i in v.size():
		var g: Dictionary = who.get(roundi(fposmod(w[i].x, 1.0) * 10000.0), {}); if g.is_empty(): continue
		g.at.append(i); g.low = minf(g.low, v[i].y); if u[i].y < 0.75 and (u[i].x < 0.96 or u[i].y > 0.02): g.face += n[i]
	for g: Dictionary in who.values():
		if g.at.is_empty(): continue          # nobody has this number: 25 lies on the edge of being rounded, for one
		var q: Array = g.q; var up := float(q[4]) if q.size() > 4 else 0.0; var p := _v(stage.spots[int(q[0])]); var turn := Basis(Vector3.UP, float(q[3]) - atan2(g.face.x, g.face.z)); var t := Transform3D(turn, Vector3(q[1], up, q[2])) * Transform3D(Basis.IDENTITY, Vector3(-p.x, -g.low, -p.z)); stage.spots[int(q[0])] = Vector3(q[1], p.y - g.low + up, q[2])
		for i: int in g.at: v[i] = t * v[i]; n[i] = turn * n[i]; w[i].y = floorf(w[i].y) + minf(w[i].y - floorf(w[i].y), 0.5); for k in mini(size, 3): c[i * size + k] = 0.0
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = w; a[Mesh.ARRAY_CUSTOM0] = c; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); stage.fine = m
## Who has a place beside the way, where one passes within arm's length: a spectator is made for the far side of the fence and looks poor there. One of the bodies of the neighbours in other clothes: {body, at: [x, z, where he looks], face, top …}. Nothing to load, one order each.
func _nearby(list: Array) -> void:
	for i in list.size():
		var q: Dictionary = list[i]; var a := Folk.dress(q.body, q, 50 + i).surface_get_arrays(0); var turn := Basis(Vector3.UP, float(q.at[2])); a[Mesh.ARRAY_VERTEX] = Transform3D(turn, Vector3(q.at[0], 0, q.at[1])) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); a[Mesh.ARRAY_NORMAL] = Transform3D(turn, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); var n := _add(m, people); n.name = "Nearby%d" % i; n.custom_aabb = WorldLod.room(m); lod.add(n, n.custom_aabb, WorldLod.people(m, [0.45, 0.2]), FOLK, false, FACE); stage.spots.append(Vector3(q.at[0], 1.6, q.at[1]))
## Nobody plays: the simple bodies are enough, close by there are the players.
func _fewer(s: Stage) -> ArrayMesh:
	if s.crowd_ix.is_empty(): return s.fine
	return WorldLod.cut(s.fine.surface_get_arrays(0), s.crowd_ix)
func _folk(m: ArrayMesh) -> void:
	var light := WorldLod.cells(m, CELL); var fine := WorldLod.cells(stage.fine, CELL)          # whom he stands before is drawn as in a match seen from close by
	for c: Vector2i in light: var i := _add(fine.get(c, light[c]), people); i.custom_aabb = WorldLod.room(light[c]); lod.add(i, i.custom_aabb, [fine.get(c, light[c])] + WorldLod.people(light[c], [0.5, 0.25]), [FACE] + FOLK)
## Who stands at the side is in the way: x, z of everybody whose feet are on the ground and who is not on a bench the table already has.
static func feet(s: Stage) -> Array: return s.spots.filter(func(p: Variant) -> bool: return _v(p).y < 2.1).map(func(p: Variant) -> Vector2: return Vector2(_v(p).x, _v(p).z))
static func _v(p: Variant) -> Vector3: return p if p is Vector3 else Vector3(p[0], p[1], p[2])
## off: he has just got off, the bus stands behind him, closes its doors and goes. Where there is nothing else on the road (line: seconds) the next one comes after a while, stops and goes on.
var due := INF                             # s until the next one comes
var stop := Vector3.ZERO
func bring(place: String, off := true) -> void:
	var P := Street.plan_of(place); if not P.has("lane") or not off and not P.has("line"): return
	bus = StreetBus.make((get_node("Fourth") as MeshInstance3D).material_override, NIGHT if _look().stars > 0.0 else 1.0); add_child(bus); stop = Vector3(P.lane[0], 0.0, P.lane[1]); bus.position = stop; bus.face(P.lane[2]); wait = 0.7; if not off: _away(P.line * 0.35)
## It is not there for so long.
func _away(s: float) -> void: due = s; bus.visible = false; bus.position = stop + Vector3(0, -50, 0)
func make_way(p: Vector2, r: float) -> Vector2: return p if passers == null else passers.make_way(p, r)
func step(dt: float, who: Vector2, v: float, street: Street) -> void:
	if birds != null and birds.step(dt, who, v, street): Wx.ping("whoosh", 0.35)
	if sitting != null: sitting.set_shader_parameter("idle", stage.clock)
	_neighbours(dt, who); if passers != null: passers.step(dt, who, street, stage.clock)
	if tales != null: tales.step(dt)
	if toy != null: toy.visible = who.distance_to(Vector2(toy.p.x, toy.p.z)) < 40.0; toy.show_(dt)
	if bus != null: _line(dt)
func _line(dt: float) -> void:
	if due != INF:
		due -= dt; if due < 0.0: due = INF; wait = STANDS; bus.start(stop)
	elif bus.left > 0.0: bus.come(dt)
	else:
		wait -= dt; if wait < 0.0 and not bus.leave(dt): _away(line) if line > 0.0 else _gone()
func _gone() -> void: bus.queue_free(); bus = null
