class_name FbFoot
extends RefCounted
## The shape of a drawn shoe and how it meets a ball (FB-ANIM-01). The points come from the skin of the character himself, so the foot touches the ball where the picture shows it, with every size of shoe.
## Frame of a foot: origin in the ankle, +Z to the toes, +Y up. Everything here is written for a right foot, whose inner side is +X, and mirrored for the left one.
## out: toes turned outwards, down: toes down, sup: inner side lifted, rad; at: the part of the shoe that goes for the middle of the ball, m of a man of 1.85 m; low: how far under the middle of the ball it hits.
const KIND := {
	"laces": {"out": 0.42, "down": 0.62, "sup": 0.10, "at": Vector3(0.012, -0.035, 0.115), "low": 0.0},
	"inside": {"out": 1.36, "down": -0.10, "sup": 0.0, "at": Vector3(0.045, -0.070, 0.035), "low": 0.0},
	"curl": {"out": 0.95, "down": 0.32, "sup": 0.05, "at": Vector3(0.040, -0.055, 0.085), "low": 0.015},
	"outside": {"out": -0.72, "down": 0.42, "sup": 0.10, "at": Vector3(-0.060, -0.065, 0.115), "low": 0.0},
	"push": {"out": -0.30, "down": 0.46, "sup": 0.05, "at": Vector3(-0.030, -0.060, 0.170), "low": 0.0},
	"tap": {"out": 0.70, "down": 0.10, "sup": 0.0, "at": Vector3(0.035, -0.075, 0.130), "low": 0.0},
	"chip": {"out": 0.20, "down": 0.30, "sup": 0.0, "at": Vector3(-0.010, -0.070, 0.190), "low": 0.045},
	"volley": {"out": 0.10, "down": 0.95, "sup": 0.0, "at": Vector3(-0.010, -0.022, 0.110), "low": 0.0},
	"toe": {"out": 0.0, "down": 0.05, "sup": 0.0, "at": Vector3(-0.018, -0.080, 0.210), "low": 0.0},
	"poke": {"out": 0.45, "down": -0.04, "sup": 0.0, "at": Vector3(0.020, -0.080, 0.165), "low": 0.0},
	"heel": {"out": 3.04, "down": 0.12, "sup": 0.0, "at": Vector3(0.0, -0.065, -0.085), "low": 0.0},
	"sole": {"out": 0.10, "down": -0.34, "sup": 0.0, "at": Vector3(-0.012, -0.120, 0.105), "low": -0.075}}
static var shapes := {}

## The points of both shoes of a character, thinned out to one in a centimetre and a half: [left, right].
static func shape(m: CharModel) -> Array:
	var id: String = m.head.id
	if shapes.has(id): return shapes[id]
	var out: Array = [PackedVector3Array(), PackedVector3Array()]; var seen := [{}, {}]
	for s in m.mesh.mesh.get_surface_count():
		var a := m.mesh.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		for k in 2:
			var foot := 15 if k == 0 else 18; var toe := 19 + k; var q: Array = m.head.bind[foot]; var o := Vector3(q[9], q[10], q[11])
			for i in v.size():
				var t := 0.0
				for j in 4: if b[i * 4 + j] == foot or b[i * 4 + j] == toe: t += w[i * 4 + j]
				if t < 0.6: continue
				var p := v[i] - o
				if p.y > 0.03: continue
				var c := Vector3i((p / 0.012).round())
				if not seen[k].has(c): seen[k][c] = true; out[k].append(p)
	shapes[id] = out; return out

## Of those only the ones that are the lowest when the foot is turned in any of a hundred ways: corners of the convex hull, about one in seven. The answer is the same to a hundredth of a millimetre, at worst to a millimetre and a half (FB-PERF-01).
static var hulls := {}
static func hull(m: CharModel) -> Array:
	var id: String = m.head.id
	if hulls.has(id): return hulls[id]
	var out: Array = []
	for all: PackedVector3Array in shape(m):
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = all; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a); var few := PackedVector3Array(); var had := {}
		for c: Vector3 in me.create_convex_shape(true, false).points:          # its corners are rounded a little: the point itself is taken
			var best := 0; for i in all.size(): if all[i].distance_squared_to(c) < all[best].distance_squared_to(c): best = i
			if not had.has(best): had[best] = true; few.append(all[best])
		var low := PackedVector3Array(); had.clear()
		for i in 100:
			var y := 1.0 - 1.2 * (i + 0.5) / 100.0; var w := sqrt(1.0 - y * y); var up := Vector3(cos(i * 2.399963) * w, y, sin(i * 2.399963) * w); var best := 0; var lo := 9.0          # evenly over the ways a foot is held: never sole up
			for j in few.size(): var h := few[j].dot(up); if h < lo: lo = h; best = j
			if not had.has(best): had[best] = true; low.append(few[best])
		out.append(low)
	hulls[id] = out; return out
## How far the lowest point of shoe k is above the ankle when the foot is turned like this, m (below: negative). Only two or three points can be the lowest when the foot is turned about like this; those are looked up, the height is worked out (FB-PERF-01).
## A table of heights does not do: heel and toes of a foot that stands flat are equally low, and just there the height has a kink (4 mm wrong).
const GRID := 8.0                            # places to each side of a shoe that stands flat, laid out so that they are equally close wherever it is turned
const WIDE := 20
static var table := {}
static func lowest(m: CharModel, k: int, q: Quaternion) -> float:
	var up := q.inverse() * Vector3.UP
	if up.y < -0.05: return _exact(hull(m)[k], up)          # sole up: no table for that
	var id: String = m.head.id; var s := GRID / (1.0 + up.y); var n := int(up.x * s + WIDE * 0.5) * WIDE + int(up.z * s + WIDE * 0.5)
	if not table.has(id): var e := []; e.resize(WIDE * WIDE); table[id] = [e, e.duplicate()]
	var t: Array = table[id][k]
	if t[n] == null: t[n] = _few(hull(m)[k], n / WIDE, n % WIDE)
	return _exact(t[n], up)
static func _exact(h: PackedVector3Array, up: Vector3) -> float:
	var lo := 9.0
	for v in h: var y := v.dot(up); if y < lo: lo = y
	return lo
static func _few(h: PackedVector3Array, i: int, j: int) -> PackedVector3Array:          # the points that are the lowest somewhere in this place of the table
	var out := PackedVector3Array(); var had := {}
	for a in 7:
		for b in 7:
			var u := (i + a / 6.0 - WIDE * 0.5) / GRID; var w := (j + b / 6.0 - WIDE * 0.5) / GRID; var l := u * u + w * w; var up := Vector3(2.0 * u, 1.0 - l, 2.0 * w); var lo := 9.0; var best := 0
			for c in h.size(): var y := h[c].dot(up); if y < lo: lo = y; best = c
			if not had.has(best): had[best] = true; out.append(h[best])
	return out
## Nothing of the shoe is further from the ankle than this, m.
static var reaches := {}
static func reach(m: CharModel) -> float:
	var id: String = m.head.id
	if reaches.has(id): return reaches[id]
	var far := 0.0
	for h: PackedVector3Array in hull(m): for v in h: far = maxf(far, v.length())
	reaches[id] = far
	return reaches[id]

## How the foot is held for this kind of touch when the ball is to go along d (over the floor). k: 0 left, 1 right.
static func turn(kind: String, k: int, d: Vector3) -> Quaternion:
	var q: Dictionary = KIND[kind]; var s := 1.0 if k == 1 else -1.0
	return Quaternion(Vector3.UP, atan2(d.x, d.z)) * Quaternion(Vector3.UP, -s * q.out) * Quaternion(Vector3.RIGHT, q.down) * Quaternion(Vector3.BACK, s * q.sup)

## Where the ankle is when that foot just touches a ball whose middle is at c. d: the way the foot pushes.
static func ankle(m: CharModel, kind: String, k: int, q: Quaternion, c: Vector3, d: Vector3, floor_y: float) -> Vector3:
	var pts: PackedVector3Array = shape(m)[k]; var at: Vector3 = KIND[kind].at * (m.height / 1.85); if k == 0: at.x = -at.x
	var o := c - q * at; o.y -= KIND[kind].low
	if absf(d.y) < 0.7:
		var low := 9.0
		for p in pts: low = minf(low, (q * p).y)
		o.y = maxf(o.y, floor_y + 0.006 - low)          # neither the toes nor the sole in the floor
	return o - d * _slide(pts, q, o - c, d)
static func _slide(pts: PackedVector3Array, q: Quaternion, o: Vector3, d: Vector3) -> float:
	var most := -9.0; var r2 := FbPitch.R * FbPitch.R
	for p in pts:
		var x := o + q * p; var s := x.dot(d); var side := x.length_squared() - s * s
		if side < r2: most = maxf(most, s + sqrt(r2 - side))
	return most if most > -9.0 else 0.0

## Room between the shoe and the ball, m; below zero: the shoe is in the ball.
static func gap(m: CharModel, k: int, ankle_: Vector3, q: Quaternion, c: Vector3) -> float:
	var o := q.inverse() * (c - ankle_); var most := 1e9
	for p in shape(m)[k] as PackedVector3Array: most = minf(most, o.distance_squared_to(p))
	return sqrt(most) - FbPitch.R

## The ankle moved so far that the shoe no longer is in the ball: straight away from the point that is deepest in it, never into the floor.
static func out(m: CharModel, k: int, ankle_: Vector3, q: Quaternion, c: Vector3, floor_y: float, room := 0.0) -> Vector3:
	if ankle_.distance_squared_to(c) > 0.20: return ankle_
	var pts: PackedVector3Array = shape(m)[k]; var a := ankle_; var r := FbPitch.R + room
	for n in 3:
		var o := q.inverse() * (c - a); var most := 1e9; var deep := Vector3.ZERO
		for p in pts: var d2 := o.distance_squared_to(p); if d2 < most: most = d2; deep = p
		if most >= r * r: break
		var d := q * (deep - o); d.y = maxf(d.y, 0.0) if a.y < floor_y + m.ankle + 0.05 else d.y; a += (d.normalized() if d.length() > 0.001 else Vector3.UP) * (r - sqrt(most) + 0.001)
	return a

## The same for a foot that has just played the ball along d: it stays behind it.
static func behind(m: CharModel, k: int, ankle_: Vector3, q: Quaternion, c: Vector3, d: Vector3) -> Vector3:
	if ankle_.distance_squared_to(c) > 0.30: return ankle_
	var far := _slide(shape(m)[k], q, ankle_ - c, d); return ankle_ - d * maxf(far, 0.0) if far < 0.9 else ankle_
