class_name Pigeons
extends MultiMeshInstance3D
## A flock on the square: they walk about and peck, and when somebody comes too fast or too close they go up all together and come down somewhere else. One order to the renderer for all of them.
const N := 11
const SHY := 1.7                          # m; whoever runs frightens them from further off
const HIGH := 5.2
const FACE := 2.65                       # m round the camera that no bird flies into: 26 cm of pigeon would fill an eighth of the picture
const GIVE := 3.2                         # from here on it begins to give way
var spots: Array = []                      # [x, z] where the flock likes to be, open ground
var at := 0                                # which of them it is on now
var birds: Array = []                      # {p, yaw, to, wait, peck, t (time in the air, < 0 on the ground), len, a, b, side, beat, high}
var rng := RandomNumberGenerator.new()
var took_off := 0                          # how often, for the tests
var eye := Vector3.INF                     # where the camera is; INF: nobody looks
func build(spots_: Array, street: Street, lit: Color, shade: Color) -> Pigeons:
	spots = spots_; rng.seed = 3; multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_custom_data = true; multimesh.use_colors = true; multimesh.mesh = _bird(); multimesh.instance_count = N; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-20, 0, 12), Vector3(40, 9, 30))
	var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/pigeon.gdshader"); m.set_shader_parameter("lit", lit); m.set_shader_parameter("shade", shade); material_override = m
	for i in N: var q := _seat(street); birds.append({"p": Vector3(q.x, 0, q.y), "yaw": rng.randf() * TAU, "to": q, "wait": rng.randf() * 3.0, "peck": 0.0, "t": -1.0, "len": 1.0, "a": Vector3.ZERO, "b": Vector3.ZERO, "side": 0.0, "beat": rng.randf(), "high": 1.0, "white": 1.0 if i == 4 else 0.0, "late": 0.0})
	step(0.0, Vector2(99, 99), 0.0, street); return self
func _seat(street: Street) -> Vector2:
	for i in 8: var q := Vector2(spots[at][0], spots[at][1]) + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 1.9; if street.free_at(q, 0.15): return q
	return Vector2(spots[at][0], spots[at][1])
func flying() -> bool: return birds.any(func(b: Dictionary) -> bool: return b.t >= 0.0)
## who: where he is, v: how fast. True when the flock goes up.
func step(dt: float, who: Vector2, v: float, street: Street) -> bool:
	var up := false
	if not flying():
		for b: Dictionary in birds: if Vector2(b.p.x, b.p.z).distance_to(who) < SHY + maxf(v - 1.6, 0.0) * 0.45: up = true
		if up:
			took_off += 1; var best := -1.0; var next := at
			for i in spots.size(): var far := Vector2(spots[i][0], spots[i][1]).distance_to(who) + rng.randf() * 4.0; if i != at and far > best: best = far; next = i
			at = next
			for b: Dictionary in birds: var q := _seat(street); b.a = b.p; b.b = Vector3(q.x, 0, q.y); b.t = 0.0; b.late = 0.04 * Vector2(b.p.x, b.p.z).distance_to(who) + rng.randf() * 0.22; b.len = 2.3 + b.a.distance_to(b.b) / 7.5 + rng.randf() * 0.7; b.peck = 0.0; _choose(b, 1.0 if (b.b - b.a).cross(Vector3.UP).dot(Vector3(who.x, 0, who.y) - b.a) < 0.0 else -1.0)
	for i in N:
		var b: Dictionary = birds[i]; var fly := 0.0; var tilt := 0.0
		if b.t >= 0.0:
			b.late = maxf(b.late - dt, 0.0)
			if b.late <= 0.0: b.t += dt
			var s: float = clampf(b.t / b.len, 0.0, 1.0); var p := _past(_way(b, s), smoothstep(0.0, 0.05, s) * (1.0 - smoothstep(0.95, 1.0, s))); var d := _way(b, minf(s + 0.02, 1.0)) - _way(b, maxf(s - 0.02, 0.0)); b.p = p; fly = smoothstep(0.0, 0.05, s) * (1.0 - smoothstep(0.95, 1.0, s)); var glide := smoothstep(0.55, 0.75, s) * (1.0 - smoothstep(0.86, 0.94, s)); b.beat = fposmod(b.beat + dt * lerpf(9.5, 2.0, glide), 1.0)
			if Vector2(d.x, d.z).length() > 0.001: b.yaw = lerp_angle(b.yaw, atan2(d.x, d.z), 1.0 - exp(-dt * 9.0))
			tilt = clampf(-d.y / maxf(d.length(), 0.001), -0.7, 0.5) * fly
			if s >= 1.0: b.t = -1.0; b.to = Vector2(b.p.x, b.p.z); b.wait = rng.randf() * 1.5
		else:
			b.wait -= dt; var to := (b.to as Vector2) - Vector2(b.p.x, b.p.z)
			if to.length() > 0.05: var w := to.normalized() * minf(0.42 * dt, to.length()); b.p += Vector3(w.x, 0, w.y); b.yaw = lerp_angle(b.yaw, atan2(to.x, to.y), 1.0 - exp(-dt * 7.0)); b.beat += dt; b.peck = 0.25 + 0.25 * sin(b.beat * 21.0)          # the head nods with every step
			else: b.peck = move_toward(b.peck, float(sin(b.beat * 7.0 + b.wait * 5.0) > 0.1 and b.wait > 0.5), dt * 6.0)
			if b.wait < 0.0: b.to = _seat(street); b.wait = rng.randf_range(1.6, 4.5)
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.yaw) * Basis(Vector3.RIGHT, tilt), b.p)); multimesh.set_instance_color(i, Color.WHITE); multimesh.set_instance_custom_data(i, Color(fly, b.beat, b.peck, b.white))
	return up
## Which way round and how high: away from him, and of a few such ways one that does not lead past the camera.
func _choose(b: Dictionary, away: float) -> void:
	var best := -1.0; var side := away; var high := HIGH
	for k in 6:
		b.side = rng.randf_range(1.0, 3.6) * (away if k < 4 else -away); b.high = HIGH * rng.randf_range(0.65, 1.0); if eye == Vector3.INF: return
		var near := INF; for i in 16: near = minf(near, _way(b, (i + 1) / 17.0).distance_to(eye))
		if near > best: best = near; side = b.side; high = b.high
		if near > GIVE + 0.5: return
	b.side = side; b.high = high
## The camera runs behind him and may still come close: then the way bends round it, softly from GIVE on, and never into the ground.
func _past(p: Vector3, much: float) -> Vector3:
	if eye == Vector3.INF: return p
	var o := p - eye; var r := o.length(); if r >= GIVE: return p
	var to := lerpf(FACE, GIVE, r / GIVE); var q := eye + (o / r if r > 0.01 else Vector3.UP) * to
	if q.y < 0.1: var f := Vector3(o.x, 0, o.z); q = Vector3(eye.x, 0.1, eye.z) + (f.normalized() if f.length() > 0.01 else Vector3.RIGHT) * sqrt(maxf(to * to - (eye.y - 0.1) * (eye.y - 0.1), 0.0))
	return p.lerp(q, much)
static func _way(b: Dictionary, s: float) -> Vector3:
	var e := s * s * (3.0 - 2.0 * s); var a: Vector3 = b.a; var z: Vector3 = b.b; var d := z - a; var r := Vector3(-d.z, 0, d.x).normalized(); return a.lerp(z, e) + Vector3(0, float(b.high) * pow(sin(PI * pow(s, 0.72)), 0.9), 0) + r * float(b.side) * sin(PI * s)
## About 26 cm from beak to tail, looking along +z.
static func _bird() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array(); var G := Color("8b93a6"); var D := Color("4a5066"); var P := Color("5c7f7a"); var V := Color("7d5f8a"); var F := Color("d06a5a")
	var skin := func(R: Array) -> void:                               # rings along the body: [y, z, half width, half height, colour, how much it pecks]
		var o := v.size(); var k := 8
		for r: Array in R: for i in k + 1: var t := TAU * i / k; var q := Vector3(sin(t) * float(r[2]), float(r[0]) + cos(t) * float(r[3]), r[1]); v.append(q); n.append(Vector3(sin(t), cos(t), 0)); c.append(r[4]); u.append(Vector2.ZERO); w.append(Vector2(r[5], 0))
		for j in R.size() - 1: for i in k: var a := o + j * (k + 1) + i; ix.append_array([a, a + k + 1, a + 1, a + 1, a + k + 1, a + k + 2])
	skin.call([[0.095, -0.150, 0.030, 0.006, D, 0.0], [0.100, -0.085, 0.036, 0.018, G, 0.0], [0.105, -0.040, 0.052, 0.042, G, 0.0], [0.106, 0.015, 0.057, 0.052, G, 0.0], [0.118, 0.058, 0.046, 0.046, V, 0.15], [0.150, 0.080, 0.028, 0.028, P, 0.5], [0.178, 0.090, 0.023, 0.022, P, 0.8], [0.190, 0.104, 0.021, 0.020, D, 1.0], [0.188, 0.122, 0.010, 0.010, D, 1.0], [0.184, 0.140, 0.003, 0.003, Color("e8d8c0"), 1.0]])
	for s: float in [-1.0, 1.0]:                                  # wings, three stations from the shoulder out; the legs
		var o := v.size()
		for j in 4: for e in 2: var x := j / 3.0; v.append(Vector3(s * (0.056 - 0.012 * x), 0.128 - 0.035 * e - 0.020 * x, (0.045 if e == 0 else -0.015) - 0.115 * x)); n.append(Vector3(s * 0.8, 0.6, 0)); c.append(D if e == 1 and j == 2 or j == 3 else G.lightened(0.10)); u.append(Vector2(s, x)); w.append(Vector2(0, e))
		for j in 3: var a := o + j * 2; ix.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
		o = v.size(); for q: Vector3 in [Vector3(s * 0.020 - 0.004, 0.066, 0.0), Vector3(s * 0.020 + 0.004, 0.066, 0.0), Vector3(s * 0.022 + 0.004, 0.0, 0.012), Vector3(s * 0.022 - 0.004, 0.0, 0.012), Vector3(s * 0.022, 0.002, 0.034)]: v.append(q); n.append(Vector3(0, 0.6, 0.8)); c.append(F); u.append(Vector2.ZERO); w.append(Vector2.ZERO)
		ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3, o + 3, o + 2, o + 4])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
