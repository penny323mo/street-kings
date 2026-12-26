class_name TaleProps
extends Node3D
## What the tales speak of is there to be seen (CR-073): the paper boat goes round in the fountain of Areia, and on the line on the roof of Guia hang two shirts, a dry one and one that still drips. Made by the game when the place opens, no texture and nothing to download.
## grounds.json, tell: boat [x, z, how far from the middle it goes, height of the water]; shirts [[x from, x to, z, 1 = wet] ...]: which pieces on the line are shirts
const LAP := 0.24                          # m/s the boat drifts
const PAPER := Color("fffaf0")
const INK := Color("a8a294")
const FOAM := Color("e4f0e6")
const HEAD := Color("c04f39")
const HEM := 1.46                          # m: so low hangs a shirt
const FROM := 2.35                         # m: the line
var boat: MeshInstance3D
var about: Array = []
var drops: ShaderMaterial
var t := 0.0
static func put(tell: Dictionary, walls: Material) -> TaleProps:
	var n := TaleProps.new(); n.name = "Tales"
	if tell.has("boat"): n.about = tell.boat; n.boat = n._add(paper_boat(), walls); n.boat.set_meta("moves", true); n.step(0.0)
	var wet: Array = tell.get("shirts", []).filter(func(q: Array) -> bool: return q[3] == 1)
	if not wet.is_empty(): n.drops = ShaderMaterial.new(); n.drops.shader = load("res://world/shaders/drip.gdshader"); var i := n._add(dripping(wet), n.drops); i.name = "Drops"
	return n
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
## Where that is now what a tale sends him to look at, or INF: it stays where the plan says.
func now(id: String) -> Vector3: return boat.position + Vector3(0, 0.15, 0) if boat != null and id == "boat_2" else Vector3.INF
func step(dt: float) -> void:
	t += dt; if drops != null: drops.set_shader_parameter("now", fmod(t, 570.0))          # 300 rounds of a drop: no jump, and small enough to be exact
	if boat == null: return
	var a := t * LAP / float(about[2]); var r: float = about[2] + 0.10 * sin(t * 0.31); boat.position = Vector3(about[0] + r * sin(a), about[3] - 0.015 + 0.008 * sin(t * 2.1), about[1] + r * cos(a))
	boat.basis = Basis(Vector3.UP, a + PI / 2 + 0.20 * sin(t * 0.53)) * Basis(Vector3.BACK, 0.05 * sin(t * 1.7)) * Basis(Vector3.RIGHT, 0.04 * sin(t * 1.3))

# ---------------------------------------------------------------- the boat
## Folded out of a double page of newspaper, 55 cm long, the bow towards +z: a hull that opens to both sides, the peak in the middle, lines of print, one red heading. Pale lines on the water behind it, or nobody finds it from the other side of the spray.
static func paper_boat() -> ArrayMesh:
	var v := PackedVector3Array(); var c := PackedColorArray(); var bow := Vector3(0, 0.135, 0.22); var stern := Vector3(0, 0.135, -0.22); var k1 := Vector3(0, 0, 0.11); var k2 := Vector3(0, 0, -0.11); var top := Vector3(0, 0.26, 0); var f0 := Vector3(0, 0.08, 0.115); var b0 := Vector3(0, 0.08, -0.115)
	for s: float in [1.0, -1.0]:
		var rim := Vector3(0.095 * s, 0.105, 0); var mid := Vector3(0.034 * s, 0.075, 0); var side := 1.0 if s > 0.0 else 0.93
		_tri(v, c, bow, rim, k1, 0.90 * side); _tri(v, c, k1, rim, k2, 0.82 * side); _tri(v, c, k2, rim, stern, 0.87 * side)          # outside
		_tri(v, c, bow, rim, f0, 0.70); _tri(v, c, f0, rim, mid, 0.62); _tri(v, c, mid, rim, b0, 0.62); _tri(v, c, b0, rim, stern, 0.70)          # inside, in its own shade
		_tri(v, c, f0, top, mid, 1.0 * side); _tri(v, c, mid, top, b0, 0.95 * side)
		for f: float in [0.22, 0.42, 0.62]: _line(v, c, k1, rim, k2, rim, f, 0.07, INK, s)
		for f: float in [0.12, 0.26, 0.40]: _line(v, c, f0, top, mid, top, f, 0.05, INK, s); _line(v, c, mid, top, b0, top, f, 0.05, INK, s)
		_line(v, c, f0, top, mid, top, 0.55, 0.13, HEAD, s); _line(v, c, mid, top, b0, top, 0.55, 0.13, HEAD, s)
		_flat(v, c, Vector3(0.012 * s, 0.045, 0.21), Vector3(0.105 * s, 0.045, 0.02), Vector3(0.135 * s, 0.045, 0.0)); _flat(v, c, Vector3(0.09 * s, 0.045, -0.02), Vector3(0.155 * s, 0.045, -0.40), Vector3(0.125 * s, 0.045, -0.42)); _flat(v, c, Vector3(0.03 * s, 0.045, -0.20), Vector3(0.060 * s, 0.045, -0.44), Vector3(0.040 * s, 0.045, -0.45))
	for i in v.size(): v[i] *= 1.25
	return _mesh(v, c)
static func _flat(v: PackedVector3Array, c: PackedColorArray, p: Vector3, q: Vector3, r: Vector3) -> void: _tri(v, c, p, q, r, 1.0, FOAM)
static func _tri(v: PackedVector3Array, c: PackedColorArray, p: Vector3, q: Vector3, r: Vector3, f: float, col := PAPER) -> void:          # both sides
	for x: Vector3 in [p, q, r, p, r, q]: v.append(x); c.append(Color(col.r * f, col.g * f, col.b * f))
## A line of print between two edges a-b and d-e, f of the way up, h thick; a hair before the paper.
static func _line(v: PackedVector3Array, c: PackedColorArray, a: Vector3, b: Vector3, d: Vector3, e: Vector3, f: float, h: float, col: Color, s: float) -> void:
	var p := [a.lerp(b, f), d.lerp(e, f), d.lerp(e, f + h), a.lerp(b, f + h)]; var m: Vector3 = (p[0] + p[1]) * 0.5; var w: Vector3 = (p[3] + p[2]) * 0.5; var out := Vector3(0.0025 * s, 0, 0)
	var q := [(p[0] as Vector3).lerp(m, 0.16) + out, (p[1] as Vector3).lerp(m, 0.16) + out, (p[2] as Vector3).lerp(w, 0.16) + out, (p[3] as Vector3).lerp(w, 0.16) + out]
	_tri(v, c, q[0], q[1], q[2], 1.0, col); _tri(v, c, q[0], q[2], q[3], 1.0, col)
static func _mesh(v: PackedVector3Array, c: PackedColorArray, uv := PackedVector2Array(), n := PackedVector3Array()) -> ArrayMesh:
	if uv.is_empty(): uv.resize(v.size())
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; if not n.is_empty(): a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

# ---------------------------------------------------------------- the shirts
## The washing of the place with a shirt on its hanger where a plain piece of cloth was: the same colour, the same wind (kind 2 of live.gdshader), no order more. A wet one is darker, most of all at its hem, and too heavy to fly.
static func shirts(m: ArrayMesh, L: Array) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var wide := cu.size() / v.size(); var keep := PackedInt32Array(); var was := {}          # number in L -> [sum of the colours, how many, phase, the way it flies]
	for i in range(0, ix.size(), 3):
		var p := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; var k := uv[ix[i]].y; var hit := -1
		if k > 1.995 and k < 2.995: for j in L.size(): if p.x > L[j][0] and p.x < L[j][1] and absf(p.z - float(L[j][2])) < 0.3: hit = j
		if hit < 0: keep.append_array(ix.slice(i, i + 3)); continue
		if not was.has(hit): was[hit] = [Color(0, 0, 0), 0, uv[ix[i]].x, Vector3(cu[ix[i] * wide], cu[ix[i] * wide + 1], cu[ix[i] * wide + 2])]
		was[hit][0] += c[ix[i]]; was[hit][1] += 1
	if was.is_empty(): return m
	for j: int in was:
		var q: Array = L[j]; var w: Array = was[j]; var wet: bool = q[3] == 1; var o := v.size(); _shirt(v, c, uv, Vector3((q[0] + q[1]) * 0.5, 0, q[2]), w[0] / float(w[1]), w[2], wet)
		for i in range(o, v.size()): keep.append(i)
		var d: Vector3 = w[3] * (0.3 if wet else 1.0); for i in range(o, v.size()): cu.append_array(PackedFloat32Array([d.x, d.y, d.z, 0.0]).slice(0, wide))
	for k: int in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV2]: if a[k] != null: var x: Variant = a[k]; x.resize(v.size()); a[k] = x
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_CUSTOM0] = cu; return WorldLod.cut(a, keep)
static func _shirt(v: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, at: Vector3, col: Color, phase: float, wet: bool) -> void:
	var put_ := func(p: Vector2, f: float, z := 0.0, k := Color(0, 0, 0, 0)) -> void:
		var low := clampf((2.22 - p.y) / (2.22 - HEM), 0.0, 1.0); var t_ := (lerpf(0.74, 0.50, smoothstep(0.1, 0.9, low)) if wet else 1.0) * f; var b := k if k.a > 0.0 else col; v.append(at + Vector3(p.x, p.y, z)); c.append(Color(minf(b.r * t_, 1.0), minf(b.g * t_, 1.0), minf(b.b * t_, 1.0))); uv.append(Vector2(phase, 2.0 + 0.98 * low))
	var quad := func(p: Array, f: Array, z := 0.0, k := Color(0, 0, 0, 0)) -> void: for i: int in [0, 1, 2, 0, 2, 3]: put_.call(p[i], f[i], z, k)
	var U := [-1.0, -0.62, -0.22, 0.20, 0.58, 1.0]; var tone := [0.86, 1.02, 0.92, 1.05, 0.94, 0.84]; var collar := [2.20, 2.235, 2.175, 2.175, 2.235, 2.20]; const N := 6          # folds fall from the shoulders
	var at_ := func(i: int, j: int) -> Vector2: var s := float(j) / N; return Vector2(U[i] * lerpf(0.165, 0.215, smoothstep(0.0, 0.35, s) * 0.6 + s * 0.4) + 0.008 * sin(j * 1.9 + i) * s, lerpf(collar[i], HEM + 0.012 * sin(i * 2.3), s))
	for j in N: for i in 5:
		var band := Color("f3ead8") if not wet and j == 2 else Color(0, 0, 0, 0)          # a pale stripe over the chest
		quad.call([at_.call(i, j), at_.call(i + 1, j), at_.call(i + 1, j + 1), at_.call(i, j + 1)], [tone[i], tone[i + 1], tone[i + 1], tone[i]], 0.0, band)
	for s: float in [-1.0, 1.0]:          # short sleeves, a shade darker towards the seam, and the hanger that shows in the neck
		quad.call([Vector2(0.160 * s, 2.202), Vector2(0.300 * s, 2.075), Vector2(0.262 * s, 1.955), Vector2(0.188 * s, 2.010)], [0.96, 1.02, 0.90, 0.80])
		quad.call([Vector2(0.300 * s, 2.075), Vector2(0.318 * s, 2.056), Vector2(0.279 * s, 1.940), Vector2(0.262 * s, 1.955)], [0.82, 0.82, 0.74, 0.74])
		quad.call([Vector2(0.0, 2.262), Vector2(0.10 * s, 2.222), Vector2(0.10 * s, 2.206), Vector2(0.0, 2.246)], [1.0, 1.0, 1.0, 1.0], -0.004, Color("5a4a3c"))
	quad.call([Vector2(-0.10, 2.232), Vector2(0.10, 2.232), Vector2(0.05, 2.17), Vector2(-0.05, 2.17)], [0.62, 0.62, 0.52, 0.52], -0.012)          # the inside of its back
	quad.call([Vector2(-0.006, FROM + 0.012), Vector2(0.006, FROM + 0.012), Vector2(0.006, 2.25), Vector2(-0.006, 2.25)], [1.0, 1.0, 1.0, 1.0], 0.0, Color("5a4a3c"))
## Three places at the hem where the water gathers, falls and splashes, and the dark floor under it. drip.gdshader: UV.x when, UV.y what (0 a drop, 1 its splash, 2 the floor), NORMAL where.
static func dripping(L: Array) -> ArrayMesh:
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var n := PackedVector3Array(); var add := func(p: Vector3, k: Color, w: Vector2, o: Vector3) -> void: v.append(p); c.append(k); uv.append(w); n.append(o)
	for q: Array in L:
		var mid := Vector3((q[0] + q[1]) * 0.5, 0, q[2] + 0.03); const E := 14; var dark := Color(0.17, 0.15, 0.13)
		for i in E:
			var r := func(j: int) -> Vector3: var a := TAU * (j % E) / E; var l := 1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.10 * sin(a * 5.0); return Vector3(sin(a) * 0.34 * l, 0, cos(a) * 0.21 * l)
			var a: Vector3 = r.call(i); var b: Vector3 = r.call(i + 1); var up := Vector3(0, 0.008, 0); var o := mid + up
			for p: Array in [[o, 0.36], [o + b * 0.72, 0.32], [o + a * 0.72, 0.32], [o + a * 0.72, 0.32], [o + b * 0.72, 0.32], [o + b, 0.0], [o + a * 0.72, 0.32], [o + b, 0.0], [o + a, 0.0]]: add.call(p[0], Color(dark, p[1]), Vector2(0, 2), Vector3.ZERO)
		for i in 3:
			var o := mid + Vector3([-0.13, 0.04, 0.17][i], HEM + 0.005, 0.0); var u: float = [0.0, 0.37, 0.71][i]; var light := Color(0.90, 0.95, 0.98, 0.92)
			for x: Vector3 in [Vector3(0.010, 0, 0), Vector3(0, 0, 0.010)]: for p: Vector3 in [Vector3(0, 0.026, 0), x, -x, x, Vector3(0, -0.014, 0), -x]: add.call(o + p, light, Vector2(u, 0), o)
			var g := Vector3(o.x, 0.014, o.z)
			for j in 8: var a := Vector3(sin(TAU * j / 8), 0, cos(TAU * j / 8)) * 0.09; var b := Vector3(sin(TAU * (j + 1) / 8), 0, cos(TAU * (j + 1) / 8)) * 0.09; for p: Vector3 in [a, b, b * 0.74, a, b * 0.74, a * 0.74]: add.call(g + p, light, Vector2(u, 1), Vector3(g.x, HEM, g.z))
	return _mesh(v, c, uv, n)
