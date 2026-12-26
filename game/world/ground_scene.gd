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
	people = s.crowd_mat; Thin.put(people, people.shader.resource_path.ends_with("crowd.gdshader")); _named(P.get("folk", {})); if s.people != null: _folk(_fewer(s)); s.people.mesh = null; s.people = null; s.crowd_ix = PackedInt32Array()
	var fe := ShaderMaterial.new(); fe.shader = load("res://world/shaders/fence.gdshader"); fe.set_shader_parameter("chain", Stage.chain()); fe.set_shader_parameter("net", _look().get("net", 0.4) if not s is FbStage else 0.4)
	for c in s.get_children(): if c is MeshInstance3D and c.material_override is StandardMaterial3D and (c.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA: c.material_override = fe          # a net right before the lens is only a grey bar
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load(DIR + "ground_signs.jpg"); if night: sg.albedo_color = Color(NIGHT, NIGHT, NIGHT)
	var f := DIR + "ground_%s.stg" % place
	if FileAccess.file_exists(f):
		var m := Stage._mesh(f); for k: String in ["solid", "live", "signs", "fence"]: if m.has(k): _add(m[k], {"solid": walls, "live": s.live_mat, "signs": sg, "fence": fe}[k])
		if P.has("pass"): passers = Passers.put(self, P["pass"], m); if P.has("line"): line = P.line; passers.drive(self, m, P.lane)
		Passers.seats(self, m); if m.has("live_young"): grown = m.live_young
	if P.has("birds"): var L := _look(); birds = Pigeons.new().build(P.birds, Street.new(place), L.lit, L.shade); birds.custom_aabb = AABB(Vector3(P.area[0], 0, P.area[1]), Vector3(P.area[2] - P.area[0], 9, P.area[3] - P.area[1])); add_child(birds)
	var beyond := FarSide.build(P.get("make", [])); if beyond != null: _add(beyond, walls).name = "Beyond"
	_pieces(P.get("make", []), walls, night); for c in s.get_children(): if c is MeshInstance3D and c.material_override == s.live_mat: c.mesh = _felled(_bare(c.mesh, P.make.filter(func(q: Array) -> bool: return q[0] == "tree")), young, true)
	var T: Dictionary = P.get("tell", {})
	if T.has("shirts"): for c in s.get_children(): if c is MeshInstance3D and c.material_override == s.live_mat: c.mesh = TaleProps.shirts(c.mesh, T.shirts)
	if not T.is_empty(): tales = TaleProps.put(T, walls); add_child(tales)
	if s is FbStage and P.has("cage"): GateCage.put_into(s, int(P.gate)); toy = CageBall.make(P.cage); if toy != null: add_child(toy)
	return self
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
## What moves in the place of the match, without the trees that stand anew: UV.y of a tree is 1 to 2 (live.gdshader).
static func _bare(m: ArrayMesh, trees: Array) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var k := uv[ix[i]].y; var p := v[ix[i]]; var gone := false
		if k > 0.99 and k < 1.995: for t: Array in trees: gone = gone or Vector2(p.x - t[1], p.z - t[2]).length() < 0.78 * float(t[3])
		if not gone: keep.append_array(ix.slice(i, i + 3))
	return m if keep.size() == ix.size() else WorldLod.cut(a, keep)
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
