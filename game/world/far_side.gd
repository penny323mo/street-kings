class_name FarSide
## What lies beyond a ground, so that no road, no water and no roof ends in the sky: land out to the horizon, blocks and lanes far below a roof, wooded hills one behind the other and towers before them (grounds.json: skirt, streets, ring).
## The game makes it when the place opens: baked it would be 15 KB more to download for every place. One piece, one order.
const LEAVES := 155.0 / 255.0              # the alpha that says foliage (env.py)
var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new()
static func build(make: Array) -> ArrayMesh:
	var f := FarSide.new()
	for q: Array in make:
		match q[0]:
			"skirt": f.skirt(Vector2(q[1], q[2]), q[3], q[4], q[5], Color(q[6]), q[7] if q.size() > 7 else -180.0, q[8] if q.size() > 8 else 180.0)
			"streets": f.streets(q[1], q[2], q[3], q[4], q[5], Color(q[6]), int(q[7]))
			"ring": f.ring(Vector2(q[1], q[2]), q[3], q[4], q[5], q[6], Color(q[7]), int(q[8]), Color(q[9]), int(q[10]) == 1, int(q[11]), q[12] if q.size() > 12 else -180.0, q[13] if q.size() > 13 else 180.0, LEAVES if q.size() < 15 else 1.0)
	if f.v.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.v; a[Mesh.ARRAY_COLOR] = f.c; a[Mesh.ARRAY_TEX_UV] = f.uv; a[Mesh.ARRAY_INDEX] = f.ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
## Four corners against the clock as somebody sees them who looks at the front.
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, low: Color, high: Color, made := 1.0) -> void:
	var o := v.size(); var x := absf(p1.x - p0.x) > absf(p1.z - p0.z)
	for p: Vector3 in [p0, p1, p2, p3]: v.append(p); uv.append(Vector2(p.x if x else p.z, -p.y) / 3.0)
	for k: Color in [low, low, high, high]: c.append(Color(k.r, k.g, k.b, made))
	for i: int in [0, 2, 1, 0, 3, 2]: ix.append(o + i)
static func at(o: Vector2, a: float, d: float, y: float) -> Vector3: return Vector3(o.x + d * sin(a), y, o.y + d * cos(a))
static func shade(k: Color, f: float) -> Color: return Color(minf(k.r * f, 1.0), minf(k.g * f, 1.0), minf(k.b * f, 1.0))
func skirt(o: Vector2, near: float, far: float, y: float, col: Color, from: float, to: float) -> void:
	var n := maxi(2, roundi((to - from) / 15.0)); var D := [0.0, 0.16, 0.4, 0.7, 1.0]          # in fields, so that the air can run over it
	for i in n:
		var a := deg_to_rad(lerpf(from, to, float(i) / n)); var b := deg_to_rad(lerpf(from, to, float(i + 1) / n))
		for j in 4: var d := lerpf(near, far, D[j]); var e := lerpf(near, far, D[j + 1]); quad(at(o, a, e, y), at(o, b, e, y), at(o, b, d, y), at(o, a, d, y), col, col)
func streets(x0: float, z0: float, x1: float, z1: float, y: float, col: Color, s: int) -> void:
	const W := 9.0
	r.seed = s; var i := 0; var x := x0
	while x < x1:
		var j := 0; var z := z0
		while z < z1: var k := shade(col, 0.80 if i % 4 == 1 or j % 3 == 2 else r.randf_range(0.94, 1.08)); quad(Vector3(x, y, z + W), Vector3(x + W, y, z + W), Vector3(x + W, y, z), Vector3(x, y, z), k, k); z += W; j += 1
		x += W; i += 1
func ring(o: Vector2, far: float, y: float, lo: float, hi: float, col: Color, towers: int, wall: Color, night: bool, s: int, from: float, to: float, made := LEAVES) -> void:          # made 1: so far away that no leaves are seen, only their colour
	var a0 := deg_to_rad(from); var part := deg_to_rad(to - from)
	r.seed = s; var q: Array[float] = [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	for layer in 2:
		var d := far - 8.0 * layer; var n := roundi(part * d / [7.0, 3.2][layer]); var tone: float = [1.10, 0.92][layer]; var H := PackedFloat32Array()
		for i in n + 1: var a := a0 + part * i / n; var w := clampf(0.5 + 0.24 * sin(2.0 * a + q[0]) + 0.16 * sin(5.0 * a + q[1]) + 0.10 * sin(11.0 * a + q[2]), 0.0, 1.0); H.append(maxf(lerpf(lo, hi, w) * [1.0, 0.56][layer], lo * [1.0, 0.6][layer]) + r.randf_range(-1, 1) * [0.5, 1.1][layer])
		if part > 6.2: H[n] = H[0]
		for i in n: var a := a0 + part * i / n; var b := a0 + part * (i + 1) / n; var t := tone * (r.randf_range(0.95, 1.05) if made < 1.0 else 1.0); quad(at(o, b, d, y), at(o, a, d, y), at(o, a, d, H[i]), at(o, b, d, H[i + 1]), shade(col, t * 1.06), shade(col, t * 0.94), made)
	for i in towers: _tower(at(o, a0 + part * (i + r.randf_range(0.2, 0.8)) / towers, far - 11.0, 0.0), o, y, lo + r.randf_range(0.9, 2.1) * (hi - lo), shade(wall, r.randf_range(0.92, 1.06)), night)
func _tower(p: Vector3, o: Vector2, y: float, top: float, k: Color, night: bool) -> void:
	var f := Vector3(o.x - p.x, 0, o.y - p.z).normalized(); var s := Vector3(f.z, 0, -f.x); var w := r.randf_range(8.0, 14.0); var h := w * 0.5; var U := Vector3.UP          # f: to the middle, s: to the right for somebody who looks at it from there
	quad(p - s * h + U * y, p + s * h + U * y, p + s * h + U * top, p - s * h + U * top, k, k); var side := shade(k, 0.84); var b := f * -9.0
	quad(p + s * h + U * y, p + s * h + b + U * y, p + s * h + b + U * top, p + s * h + U * top, side, side); quad(p - s * h + b + U * y, p - s * h + U * y, p - s * h + U * top, p - s * h + b + U * top, side, side)
	quad(p - s * w * 0.2 + U * top, p + s * w * 0.2 + U * top, p + s * w * 0.2 + U * (top + 1.8), p - s * w * 0.2 + U * (top + 1.8), shade(k, 0.9), shade(k, 0.9))
	var n := maxi(3, roundi(w / 3.2)); var g := maxf(y, 0.0); var e := f * 0.15; var dark := shade(k, 0.6 if night else 0.74)
	for j in int((top - g) / 3.4):
		var z := U * (g + 1.0 + 3.4 * j) + e
		if not night: quad(p - s * w * 0.43 + z, p + s * w * 0.43 + z, p + s * w * 0.43 + z + U * 1.6, p - s * w * 0.43 + z + U * 1.6, dark, dark)
		else: for i in n: var m := p + s * (w * ((i + 0.5) / n - 0.5)) + z; var l := Color("ffdf9c") if r.randf() < 0.34 else dark; quad(m - s * 0.8, m + s * 0.8, m + s * 0.8 + U * 1.7, m - s * 0.8 + U * 1.7, l, l)
