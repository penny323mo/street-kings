class_name FbGoal
extends Node3D
## The net of one goal: a curtain round three sides and a roof, 220 knots. Every knot is held by its neighbours and by the frame, the ball pushes them out, and the push runs through the cloth as a wave.
## Only a picture: the simulation never looks at it. It works in fixed small steps and sleeps when nothing moves.
const SIDE := 4                                          # fields along a side, across the back, up, and from the bar backwards
const BACK := 11
const UP := 7
const DEEP := 4
const COLS := SIDE * 2 + BACK + 1
const ROWS := UP + 1
const RC := BACK + 1
const RR := DEEP + 1
const FIRST := COLS * ROWS                                # first knot of the roof
const STEP := 1.0 / 120.0
const MOST := 0.52                                        # no knot goes farther than that from its place, m
const POST_Z := FbPitch.GOAL_W * 0.5 + FbPitch.POST
const TOP := FbPitch.GOAL_H + FbPitch.POST
var s := 1.0                                              # which end: +1 right, -1 left
var rest := PackedVector3Array()                          # where the knots hang
var off := PackedVector3Array()                           # how far they are from there
var vel := PackedVector3Array()
var out := PackedVector3Array()                           # which way is out of the goal
var hold := PackedFloat32Array()                          # how firmly the frame holds a knot; below zero it is tied
var near := PackedInt32Array()                            # four neighbours each, itself where there is none
var show_ := PackedVector3Array()
var awake := 0.0
var spare := 0.0
var last := Vector3.INF
var mat: ShaderMaterial

func build(side: float, L: Dictionary, C: Dictionary) -> FbGoal:
	s = side; var g := RandomNumberGenerator.new(); g.seed = 7 + int(side); var x := FbPitch.HALF_L; var d := FbPitch.GOAL_D
	for j in ROWS:
		for i in COLS:
			var y := lerpf(0.02, TOP, float(j) / UP); var p: Vector3; var n: Vector3; var slack := sin(PI * j / UP)
			if i <= SIDE: p = Vector3(x + d * i / SIDE, y, POST_Z); n = Vector3(0, 0, 1); slack *= sin(PI * i / SIDE)
			elif i < SIDE + BACK: p = Vector3(x + d, y, lerpf(POST_Z, -POST_Z, float(i - SIDE) / BACK)); n = Vector3(1, 0, 0); slack *= sin(PI * (i - SIDE) / BACK)
			else: p = Vector3(x + d * (COLS - 1 - i) / SIDE, y, -POST_Z); n = Vector3(0, 0, -1); slack *= sin(PI * (COLS - 1 - i) / SIDE)
			var tied := i == 0 or i == COLS - 1; var firm := 900.0 if j == ROWS - 1 or i == SIDE or i == SIDE + BACK else 420.0 if j == 0 else 34.0
			_knot(p + n * slack * 0.07 + Vector3(0, -0.03 * slack, 0) + n * g.randf_range(-0.012, 0.012) * slack, n, -1.0 if tied else firm)
	for j in RR:
		for i in RC:
			var slack := sin(PI * j / DEEP) * sin(PI * i / BACK); _knot(Vector3(x + d * j / DEEP, TOP - 0.10 * slack, lerpf(POST_Z, -POST_Z, float(i) / BACK)), Vector3.UP, -1.0 if j == 0 else 900.0 if i == 0 or i == RC - 1 or j == RR - 1 else 40.0)
	if s < 0.0: for k in rest.size(): rest[k].x *= -1.0; out[k].x *= -1.0
	for k in FIRST: var i := k % COLS; var j := k / COLS; near.append_array([k - 1 if i > 0 else k, k + 1 if i < COLS - 1 else k, k - COLS if j > 0 else k, k + COLS if j < ROWS - 1 else k])
	for q in RC * RR: var k := FIRST + q; var i := q % RC; var j := q / RC; near.append_array([k - 1 if i > 0 else k, k + 1 if i < RC - 1 else k, k - RC if j > 0 else k, k + RC if j < RR - 1 else k])
	off.resize(rest.size()); vel.resize(rest.size()); show_ = rest.duplicate()
	var m := MeshInstance3D.new(); m.mesh = _cloth(); mat = ShaderMaterial.new(); mat.shader = preload("fb_net.gdshader"); mat.set_shader_parameter("cord", L.net); mat.set_shader_parameter("shade", C.shade); mat.set_shader_parameter("knot", _full()); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3((x - 0.1) if s > 0.0 else -(x + d + 0.7), -0.1, -POST_Z - 0.7), Vector3(d + 0.8, TOP + 0.7, POST_Z * 2.0 + 1.4)); add_child(m); return self
func _knot(p: Vector3, n: Vector3, h: float) -> void: rest.append(p); out.append(n); hold.append(h)
const SLOTS := 272                                        # as in fb_net.gdshader
func _full() -> PackedVector3Array: var a := show_.duplicate(); a.resize(SLOTS); return a
## Two pieces of cloth, two fields of the picture for every field of knots; the shader puts them where the knots are.
func _cloth() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var c := PackedFloat32Array(); var ix := PackedInt32Array()
	for q: Array in [[0, COLS, ROWS], [FIRST, RC, RR]]:
		var nx := (int(q[1]) - 1) * 2; var ny := (int(q[2]) - 1) * 2; var o := v.size(); var along := PackedFloat32Array([0.0]); var high := PackedFloat32Array([0.0]); var f := int(q[0]); var cs := int(q[1])
		for i in range(1, cs): along.append(along[i - 1] + rest[f + i].distance_to(rest[f + i - 1]))
		for j in range(1, int(q[2])): high.append(high[j - 1] + rest[f + j * cs + 1].distance_to(rest[f + (j - 1) * cs + 1]))
		for y in ny + 1: for x in nx + 1: v.append(rest[f + (y / 2) * cs + x / 2]); u.append(Vector2(x * 0.5, y * 0.5)); w.append(Vector2((along[x / 2] + along[(x + 1) / 2]) * 0.5, (high[y / 2] + high[(y + 1) / 2]) * 0.5)); c.append_array([float(f), float(cs), float(q[2]), 0.0])
		for y in ny: for x in nx: var i := o + y * (nx + 1) + x; var j := i + nx + 1; ix.append_array([i, i + 1, j + 1, i, j + 1, j])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_CUSTOM0] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

## The ball met the net at a place with a speed (m/s); it gives way there. dir: the way the ball flew, if known.
func hit(at: Vector3, v: float, dir := Vector3.ZERO) -> void:
	awake = 3.0; var a := clampf(v, 0.0, 30.0)
	for k in rest.size():
		if hold[k] < 0.0: continue
		var w := exp(-rest[k].distance_squared_to(at) / 0.16); if w < 0.01: continue
		var n := out[k]; var push := n if dir == Vector3.ZERO else (n * 0.6 + dir.normalized() * maxf(0.0, dir.normalized().dot(n)) * 0.6); vel[k] += push * a * 0.42 * w
## A post or the bar was struck: the whole net trembles.
func jolt(v: float) -> void:
	awake = 2.0; for k in rest.size(): if hold[k] >= 0.0: vel[k] += out[k] * sin(k * 2.4) * clampf(v, 0.0, 25.0) * 0.035
func _full_of(ball: Vector3) -> bool: return absf(ball.x) > FbPitch.HALF_L - 0.3 and ball.x * s > 0.0 and absf(ball.x) < FbPitch.HALF_L + FbPitch.GOAL_D + 1.0 and absf(ball.z) < POST_Z + 0.9 and ball.y < TOP + 0.9
func step(ball: Vector3, bv: Vector3, dt: float) -> void:
	if last == Vector3.INF or last.distance_to(ball) > 3.0: last = ball
	var from := last; last = ball; var inside := _full_of(ball) or _full_of(from); if inside and bv.length() > 0.3: awake = maxf(awake, 2.0)
	if awake <= 0.0: return
	awake -= dt; spare = minf(spare + dt, 0.07); var n := int(spare / STEP); spare -= n * STEP
	for i in n: _move(from.lerp(ball, (i + 1.0) / n), inside)
	for k in rest.size(): show_[k] = rest[k] + off[k]
	mat.set_shader_parameter("knot", _full())
	if awake <= 0.0: off.fill(Vector3.ZERO); vel.fill(Vector3.ZERO); show_ = rest.duplicate(); mat.set_shader_parameter("knot", _full())
func _move(ball: Vector3, inside: bool) -> void:
	var fade := clampf(awake * 2.0, 0.0, 1.0)
	for k in rest.size():
		if hold[k] < 0.0: continue
		var q := k * 4; var o := off[k]; var pull := off[near[q]] + off[near[q + 1]] + off[near[q + 2]] + off[near[q + 3]] - o * 4.0
		var v := vel[k] + (pull * 420.0 - o * (hold[k] + 160.0 * (1.0 - fade))) * STEP; vel[k] = v * 0.972
	for k in rest.size():
		if hold[k] < 0.0: continue
		var o := off[k] + vel[k] * STEP
		if inside:                                            # the cloth lies on the ball where the ball is beyond it
			var d := ball - rest[k]; var n := out[k]; var deep := d.dot(n) + FbPitch.R; var aside := (d - n * d.dot(n)).length_squared(); var want := deep * exp(-aside / 0.075)
			if deep > 0.0 and want > o.dot(n): var more := want - o.dot(n); o += n * more; vel[k] += n * (more / STEP * 0.10)
		off[k] = o.limit_length(MOST)
	for i in RC:                                              # roof and curtain are sewn together along the top
		var a := FIRST - COLS + SIDE + i; var b := FIRST + (RR - 1) * RC + i; var m := (off[a] + off[b]) * 0.5; off[a] = m; off[b] = m
	for j in range(1, RR): for e in 2: var a := FIRST - COLS + (j if e == 0 else COLS - 1 - j); var b := FIRST + j * RC + (0 if e == 0 else RC - 1); var m := (off[a] + off[b]) * 0.5; off[a] = m; off[b] = m
## The farthest any knot is from its place: for the tests.
func reach() -> float:
	var m := 0.0
	for o in off: m = maxf(m, o.length())
	return m
