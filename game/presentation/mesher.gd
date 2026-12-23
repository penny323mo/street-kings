class_name Mesher
extends RefCounted
## Puts many painted parts into one mesh, so that a whole hoop is one draw call. mirror and glow go into UV for prop.gdshader.
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var idx := PackedInt32Array()
var col := Color.WHITE; var mir := 0.0; var glow := 0.0
func paint(k: Color, m := 0.0, g := 0.0) -> Mesher: col = k; mir = m; glow = g; return self
func _v(p: Vector3, q: Vector3) -> int: v.append(p); n.append(q); c.append(col); u.append(Vector2(mir, glow)); return v.size() - 1
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:          # clockwise seen from the front
	var q := (d - a).cross(b - a).normalized(); var i := _v(a, q); _v(b, q); _v(d, q); _v(e, q); idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
## The same four corners, turned so that the face looks towards o.
func face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, o: Vector3) -> void:
	if (d - a).cross(b - a).dot(o) > 0.0: quad(a, b, d, e)
	else: quad(a, e, d, b)
## A box with its edges cut off by r.
func box(at: Vector3, size: Vector3, r := 0.0, turn := Basis.IDENTITY) -> void:
	var h := size * 0.5; r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.99)
	for x in 3:
		var y := (x + 1) % 3; var z := (x + 2) % 3
		for s: float in [-1.0, 1.0]:
			var o := Vector3.ZERO; o[x] = s; var c := o * h[x]; var a := Vector3.ZERO; a[y] = h[y] - r; var b := Vector3.ZERO; b[z] = h[z] - r
			face(at + turn * (c - a - b), at + turn * (c - a + b), at + turn * (c + a + b), at + turn * (c + a - b), turn * o)
			if r <= 0.0: continue
			for q: float in [-1.0, 1.0]:                                      # the cut edge between this face and the next one
				var p0 := Vector3.ZERO; p0[x] = s * h[x]; p0[y] = q * (h[y] - r); var p1 := Vector3.ZERO; p1[x] = s * (h[x] - r); p1[y] = q * h[y]; var n1 := Vector3.ZERO; n1[x] = s; n1[y] = q
				face(at + turn * (p0 - b), at + turn * (p0 + b), at + turn * (p1 + b), at + turn * (p1 - b), turn * n1)
func tube(a: Vector3, b: Vector3, r0: float, r1 := -1.0, seg := 12, caps := true) -> void:
	if r1 < 0.0: r1 = r0
	var d := (b - a).normalized(); var e := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized(); var f := d.cross(e); var i := v.size()
	for k in seg + 1: var t := TAU * k / seg; var q := e * cos(t) + f * sin(t); _v(a + q * r0, q); _v(b + q * r1, q)
	for k in seg: var j := i + k * 2; idx.append_array([j, j + 1, j + 3, j, j + 3, j + 2])
	if caps: for s in 2: var o := _v(a if s == 0 else b, -d if s == 0 else d); var r := r0 if s == 0 else r1; for k in seg: var t0 := TAU * k / seg; var t1 := TAU * (k + 1) / seg; var x := _v((a if s == 0 else b) + (e * cos(t0) + f * sin(t0)) * r, n[o]); var y := _v((a if s == 0 else b) + (e * cos(t1) + f * sin(t1)) * r, n[o]); idx.append_array([o, x, y] if s == 0 else [o, y, x])
func pipe(pts: Array, r: float, seg := 8) -> void: for k in pts.size() - 1: tube(pts[k], pts[k + 1], r, r, seg, k == 0 or k == pts.size() - 2)
func torus(at: Vector3, R: float, r: float, rings := 48, seg := 10) -> void:
	var i := v.size()
	for j in rings + 1: for k in seg + 1: var a := TAU * j / rings; var b := TAU * k / seg; var o := Vector3(cos(a), 0, sin(a)); var q := o * cos(b) + Vector3.UP * sin(b); _v(at + o * R + q * r, q)
	for j in rings: for k in seg: var x := i + j * (seg + 1) + k; var y := x + seg + 1; idx.append_array([x, x + 1, y + 1, x, y + 1, y])
func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
