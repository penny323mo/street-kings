class_name Hoop
extends Node3D
## Glass board on an arm, a ring on a spring, a rope net that answers the ball, and the shot clock (CR-028 A). Only a picture: the simulation never looks at it.
const COLS := 12
const ROWS := 7
const LEN := 0.42
var net := MeshInstance3D.new()
var P: PackedVector3Array = []
var Q: PackedVector3Array = []
var rest: PackedVector3Array = []
var rim_node := Node3D.new()
var awake := 0.0
var sp_t := 9.0                            # seconds since the ball went through
var sp := {}                               # how the net answers: snap, long, swing, dir
var D: PackedVector3Array = []             # what is drawn: the cords plus the snap
## A ball through the ring: the net is pulled long, whips up past the ring, opens, and swings out (CR-020 §5). By the clock, so it looks the same at every frame rate.
const SNAP := {"swish": [1.0, 1.0, 0.6], "three": [1.18, 1.1, 0.7], "rim": [0.55, 0.7, 1.0], "layup": [0.62, 0.6, 0.9], "dunk": [0.85, 1.9, 1.7]}
func splash(kind: String, dir := Vector3.ZERO) -> void:
	if kind != "dunk" and sp_t < 0.4 and sp.get("k", "") == "dunk": return
	sp = {"k": kind, "a": SNAP[kind], "dir": dir.limit_length(1.0), "ph": randf() * TAU}; sp_t = 0.0; awake = 3.0
func _snap(k: int) -> Vector3:
	if sp_t > 1.9 or sp.is_empty(): return Vector3.ZERO
	var u := float(k / COLS) / (ROWS - 1); var r := rest[k]; var o := Vector3(r.x, 0, r.z).normalized(); var an := atan2(r.z, r.x); var t := sp_t / 1.25; var a: Array = sp.a
	var down := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.07, 0.13, t)); var up := smoothstep(0.09, 0.19, t) * (1.0 - smoothstep(0.21, 0.42, t)); var after := smoothstep(0.30, 0.42, t) * exp(-3.2 * maxf(t - 0.38, 0.0))
	var lip := 0.86 + 0.14 * sin(an * 3.0 + sp.ph)          # the hem is never level
	var y: float = -0.13 * down * u * a[1] + 0.47 * up * pow(u, 1.5) * a[0] * lip - 0.075 * after * u * cos((t - 0.42) * 19.0) * a[2]
	var out: float = -0.035 * down * u + 0.165 * up * sin(minf(u * 1.25, 1.0) * PI * 0.62) * a[0] + 0.022 * after * u * sin(u * 7.0 - t * 24.0)
	return o * out + Vector3(0, y, 0) + (sp.dir as Vector3) * (0.10 * up + 0.07 * after * sin((t - 0.42) * 11.0)) * u * a[2]

## One look per court; the size and the place of ring and board are those of Court for all of them.
const LOOK := {
	"macau": {"frame": Color("2b2f36"), "post": Color("e9ece8"), "arm": Color("41695f"), "pad": Color("2757a8"), "band": Color("e9ece8"), "mark": Color("f4f1e8"), "rope": Color("f1ede2"), "tint": Color(0.95, 1.0, 0.99, 0.44), "neon": 0.0},
	"harbor": {"frame": Color("dfe6ea"), "post": Color("2b62a6"), "arm": Color("2b62a6"), "pad": Color("1f4f8f"), "band": Color("dfe6ea"), "mark": Color("f4f1e8"), "rope": Color("e9eef0"), "tint": Color(0.62, 0.76, 0.92, 0.28), "neon": 0.0},
	"kuniam": {"frame": Color("f2f1ec"), "post": Color("28594f"), "arm": Color("28594f"), "pad": Color("2c6f66"), "band": Color("f2f1ec"), "mark": Color("d9603a"), "rope": Color("f4f1e8"), "tint": Color(0.95, 1.0, 1.0, 0.44), "neon": 0.0},
	"rooftop": {"frame": Color("b9c1bf"), "post": Color("8f9c9a"), "arm": Color("8f9c9a"), "pad": Color("8f3f38"), "band": Color("e9e4d6"), "mark": Color("b8402f"), "rope": Color("e9e4d6"), "tint": Color(0.95, 0.99, 1.0, 0.46), "neon": 0.0},
	"coloane": {"frame": Color("2f5d48"), "post": Color("d8a03c"), "arm": Color("d8a03c"), "pad": Color("2f5d48"), "band": Color("f1e8d2"), "mark": Color("2f5d48"), "rope": Color("f1ede2"), "tint": Color(0.94, 0.98, 1.0, 0.44), "neon": 0.0}}
const PIVOT := Vector3(0, 3.1, -2.2)                      # the arm bends here, the ring at MOUNT
const MOUNT := Vector3(0, Court.HOOP_Y, Court.BOARD_Z)
var head := Node3D.new()                                  # arm, board and clock: everything that sways
var glass: ShaderMaterial
var edge: ShaderMaterial                                  # the strip of light around the glass
var clock: ShaderMaterial
var bend := Vector2.ZERO                                  # ring: angle in rad and speed (down is positive)
var sway := Vector2.ZERO                                  # board, the same
var hang := 0.0                                           # seconds somebody still holds the ring
var jolt := 0.0
var flash := 0.0
var flash_c := Color.WHITE
func _put(m: Mesh, mt: Material, p: Node3D, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mt; p.add_child(i); if not shadow: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i

func _ready() -> void:
	var id := Stage.now; var L: Dictionary = LOOK[id]; var C: Dictionary = Stage.COURTS[id]; var env := {"pano": Stage.pano(id)}; var paint := Stage._sm("prop", env.merged({"lit": C.lit, "shade": C.shade}))
	var zf := Court.BOARD_Z; var y0 := Court.BOARD_Y0; var y1 := Court.BOARD_Y1; var cy := (y0 + y1) * 0.5; var hw := Court.BOARD_HW
	# post: foot plate with bolts, column, wrapped pad with a band
	var b := Mesher.new(); b.paint(L.post, 0.10); b.box(Vector3(0, 0.03, -2.2), Vector3(0.62, 0.06, 0.62), 0.02); b.tube(Vector3(0, 0.05, -2.2), Vector3(0, 3.22, -2.2), 0.105, 0.095, 16); b.paint(Color("c9ced2"), 0.5)
	for x: float in [-0.23, 0.23]: for z: float in [-0.23, 0.23]: b.tube(Vector3(x, 0.06, -2.2 + z), Vector3(x, 0.10, -2.2 + z), 0.03, 0.03, 6)
	b.paint(L.pad); b.tube(Vector3(0, 0.12, -2.2), Vector3(0, 0.18, -2.2), 0.17, 0.215, 18); b.tube(Vector3(0, 0.18, -2.2), Vector3(0, 1.92, -2.2), 0.215, 0.215, 18, false); b.tube(Vector3(0, 1.92, -2.2), Vector3(0, 1.98, -2.2), 0.215, 0.17, 18)
	b.paint(L.band, 0.0, L.neon * 0.8); for y: float in [0.42, 1.62]: b.tube(Vector3(0, y, -2.2), Vector3(0, y + 0.10, -2.2), 0.219, 0.219, 18, false)
	if id == "rooftop": for y: float in [0.80, 1.24]: b.tube(Vector3(0, y, -2.2), Vector3(0, y + 0.10, -2.2), 0.219, 0.219, 18, false)
	b.paint(L.post, 0.10); b.tube(Vector3(0, 3.20, -2.2), Vector3(0, 3.30, -2.2), 0.13, 0.06, 16); _put(b.mesh(), paint, self)
	# arm: two beams, a lower brace with a damper, and the frame the glass hangs on
	add_child(head); head.position = PIVOT; var h := Mesher.new(); var zb := zf - Court.BOARD_T
	var q := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z) - PIVOT
	h.paint(L.arm, 0.10); h.box(q.call(0, 3.10, -2.2), Vector3(0.44, 0.20, 0.30), 0.03)
	for x: float in [-0.17, 0.17]: h.pipe([q.call(x, 3.12, -2.2), q.call(x, 3.62, -1.30), q.call(x, 3.62, -0.52)], 0.042, 10); h.pipe([q.call(x, 2.94, -2.12), q.call(x, 3.02, -0.52)], 0.030, 8)
	h.paint(Color("c9ced2"), 0.6); h.tube(q.call(0, 3.02, -1.95), q.call(0, 3.42, -1.30), 0.022, 0.022, 10); h.paint(L.pad, 0.1); h.tube(q.call(0, 3.02, -1.95), q.call(0, 3.24, -1.59), 0.042, 0.042, 10)
	h.paint(L.arm, 0.10)
	for x: float in [-0.52, 0.52]: h.box(q.call(x, cy, zb - 0.045), Vector3(0.05, 0.98, 0.05), 0.008)
	for y: float in [3.05, 3.62]: h.box(q.call(0, y, zb - 0.05), Vector3(1.10, 0.06, 0.05), 0.008)
	h.box(q.call(0, 3.05, zb - 0.02), Vector3(0.24, 0.20, 0.05), 0.01)
	# frame around the glass, flush with its front
	var neon: bool = L.neon > 0.0; h.paint(Color("2b3658") if neon else L.frame, 0.45)
	for s: float in [-1.0, 1.0]: h.box(q.call(s * (hw - 0.012), cy, zf - 0.028), Vector3(0.034, y1 - y0, 0.056), 0.006); h.box(q.call(0, y0 + 0.012 if s < 0.0 else y1 - 0.012, zf - 0.028), Vector3(hw * 2.0, 0.034, 0.056), 0.006)
	for x: float in [-1.0, 1.0]: for y: float in [y0 + 0.03, y1 - 0.03]: h.paint(Color("dfe3e4"), 0.5); h.tube(q.call(x * (hw - 0.03), y, zf + 0.001), q.call(x * (hw - 0.03), y, zf + 0.006), 0.011, 0.011, 6)
	# padding along the lower edge and up the corners
	h.paint(L.pad); h.box(q.call(0, y0 - 0.012, zf - 0.030), Vector3(hw * 2.0 + 0.07, 0.085, 0.10), 0.022); for s: float in [-1.0, 1.0]: h.box(q.call(s * (hw + 0.008), y0 + 0.15, zf - 0.030), Vector3(0.055, 0.34, 0.10), 0.020)
	# painted lines on the front of the glass
	var f := zf + 0.0012; h.paint(Color.WHITE, 0.0, 0.55); var frame := func(x0: float, x1: float, ya: float, yb: float, w: float) -> void:
		for r: Array in [[x0, x1, ya, ya + w], [x0, x1, yb - w, yb], [x0, x0 + w, ya + w, yb - w], [x1 - w, x1, ya + w, yb - w]]: h.quad(q.call(r[0], r[2], f), q.call(r[0], r[3], f), q.call(r[1], r[3], f), q.call(r[1], r[2], f))
	frame.call(-hw + 0.03, hw - 0.03, y0 + 0.03, y1 - 0.03, 0.05); h.paint(L.mark, 0.0, 0.7 if neon else 0.35); frame.call(-0.295, 0.295, 3.05, 3.50, 0.05)
	# the box with the numbers
	h.paint(Color("1b2230"), 0.12); h.box(q.call(0, 4.235, zf - 0.13), Vector3(0.66, 0.47, 0.14), 0.02); for x: float in [-0.2, 0.2]: h.tube(q.call(x, 3.92, zf - 0.10), q.call(x, 4.02, zf - 0.12), 0.02, 0.02, 8)
	_put(h.mesh(), paint, head)
	var dq := QuadMesh.new(); dq.size = Vector2(0.62, 0.43); clock = Stage._sm("digits"); var di := _put(dq, clock, head, false); di.position = q.call(0, 4.235, zf - 0.058)
	var e := Mesher.new(); e.paint(Color.WHITE, 0.0, 1.0); for s: float in [-1.0, 1.0]: e.box(q.call(s * (hw - 0.012), cy, zf + 0.002), Vector3(0.012, y1 - y0 - 0.05, 0.010)); e.box(q.call(0, y0 + 0.045 if s < 0.0 else y1 - 0.012, zf + 0.002), Vector3(hw * 2.0 - 0.05, 0.012, 0.010))
	edge = Stage._sm("glowing", {"col": L.frame, "power": L.neon}); _put(e.mesh(), edge, head, false)
	var gq := QuadMesh.new(); gq.size = Vector2(hw * 2.0 - 0.03, y1 - y0 - 0.03); glass = Stage._sm("glass", env.merged({"tint": L.tint})); var gi := _put(gq, glass, head, false); gi.position = q.call(0, cy, zf - 0.012)
	# ring: plate, spring box, two braces, twelve hooks
	head.add_child(rim_node); rim_node.position = MOUNT - PIVOT; var o := Mesher.new(); var ring := Color("f0531a"); var c := -Court.BOARD_Z; o.paint(ring, 0.25, 0.22); o.torus(Vector3(0, 0, c), Court.RIM_C, 0.0105, 48, 10)
	o.box(Vector3(0, -0.005, 0.012), Vector3(0.17, 0.15, 0.022), 0.005); o.box(Vector3(0, -0.012, 0.075), Vector3(0.105, 0.062, 0.115), 0.010); for x: float in [-1.0, 1.0]: o.pipe([Vector3(x * 0.052, -0.030, 0.11), Vector3(x * 0.11, -0.018, 0.155), Vector3(x * 0.165, -0.002, c - 0.166)], 0.009, 8)
	o.paint(Color("d9dde0"), 0.6); for x: float in [-0.06, 0.06]: for y: float in [-0.055, 0.045]: o.tube(Vector3(x, y, 0.022), Vector3(x, y, 0.029), 0.011, 0.011, 6)
	o.tube(Vector3(0, -0.055, 0.05), Vector3(0, -0.055, 0.12), 0.013, 0.013, 8); o.paint(ring, 0.2, 0.2)
	for i in COLS: var a := TAU * i / COLS; var x := Vector3(cos(a), 0, sin(a)); o.pipe([Vector3(0, -0.006, c) + x * Court.RIM_C, Vector3(0, -0.022, c) + x * (Court.RIM_C - 0.008), Vector3(0, -0.012, c) + x * (Court.RIM_C - 0.016)], 0.0032, 5)
	_put(o.mesh(), paint, rim_node)
	for j in ROWS:
		var u := j / float(ROWS - 1); var rad := lerpf(Court.RIM_C - 0.004, 0.125, 1.0 - pow(1.0 - u, 1.7))
		for i in COLS: var a := TAU * (i + 0.5 * (j % 2)) / COLS; rest.append(Vector3(cos(a) * rad, Court.HOOP_Y - 0.018 - u * LEN, sin(a) * rad))
	P = rest.duplicate(); Q = rest.duplicate(); D = rest.duplicate()
	net.mesh = _ropes(); net.material_override = Stage._sm("net", {"top": L.rope}); add_child(net); _draw_net()
## The net as a mesh of ropes and knots that the shader hangs between the points of D.
func _ropes() -> ArrayMesh:
	var at := PackedVector3Array(); var uv := PackedVector2Array(); var cu := PackedFloat32Array(); var co := PackedColorArray(); var ix := PackedInt32Array()
	var add := func(a: int, b: int, along: float, around: float, r: float, off: float, k: float) -> void: at.append(Vector3.ZERO); uv.append(Vector2(r, off)); cu.append_array([a, b, along, around]); co.append(Color(k, 0, 0))
	for j in ROWS - 1:
		for i in COLS:
			var a := j * COLS + i; var o := 0 if j % 2 == 0 else 1; var k := 1.0 if j < 2 else 0.0
			for e: int in [(i + o) % COLS, (i + o + COLS - 1) % COLS]:
				var s := at.size(); var b := (j + 1) * COLS + e
				for w in 5: for t in 2: add.call(a, b, float(t), TAU * w / 4.0, 0.0066, 0.0, k)
				for w in 4: var m := s + w * 2; ix.append_array([m, m + 3, m + 1, m, m + 2, m + 3])
			var z := at.size(); var n0 := (j + 1) * COLS + (i + o) % COLS; add.call(a, n0, 0.0, 0.0, 0.0, -0.013, k); add.call(a, n0, 0.0, 0.0, 0.0, 0.013, k); for w in 5: add.call(a, n0, 0.0, TAU * w / 4.0, 0.0125, 0.0, k)
			for w in 4: ix.append_array([z, z + 3 + w, z + 2 + w, z + 1, z + 2 + w, z + 3 + w])
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = at; g[Mesh.ARRAY_TEX_UV] = uv; g[Mesh.ARRAY_CUSTOM0] = cu; g[Mesh.ARRAY_COLOR] = co; g[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-0.5, 2.2, -0.5), Vector3(1, 1.4, 1)); return m

func hit(v: float, board := false) -> void:
	bend.y += clampf(v * 0.10, 0.0, 0.7) * (0.25 if board else 1.0); sway.y -= clampf(v * 0.012, 0.0, 0.10) * (1.0 if board else 0.4); awake = 2.0; if board: jolt = maxf(jolt, clampf(v * 0.06, 0.0, 0.5))
	if board: return
	_kick(Vector3(0, -0.25 * clampf(v, 0.0, 3.0), 0.12 * clampf(v, 0.0, 3.0)))
## A dunk: the ring goes down on its spring while he holds it, the whole board shivers.
func pull(force: float) -> void:
	bend.y += 3.4 * force; hang = 0.22 * force; sway.y += 0.34 * force; jolt = 0.55 * force; awake = 2.5; _kick(Vector3(0, -3.2, 1.4) * force)
## Gives the free part of the net a speed, more the lower it hangs.
func _kick(v: Vector3) -> void: for k in range(COLS, P.size()): Q[k] -= v * STEP * (float(k / COLS) / (ROWS - 1))
const STEP := 1.0 / 120.0                                 # cords move in fixed small steps, so the net looks the same at 30 and at 60 frames a second
var spare := 0.0
var ball_l := Vector3.INF
func step(ball: Vector3, vel: Vector3, dt: float) -> void:
	if ball_l == Vector3.INF or ball.distance_to(ball_l) > 2.0: ball_l = ball
	var from := ball_l; ball_l = ball
	if minf(ball.distance_to(Vector3(0, 2.85, 0)), from.distance_to(Vector3(0, 2.85, 0))) < 0.7: awake = 2.0
	if awake <= 0.0: return
	awake -= dt; sp_t += dt; spare = minf(spare + dt, 0.1); var n := int(spare / STEP); spare -= n * STEP
	for i in n: _cords(from.lerp(ball, (i + 1.0) / n), vel); _springs()
	rim_node.rotation.x = bend.x; head.rotation.x = sway.x; jolt *= exp(-dt * 6.0); glass.set_shader_parameter("jolt", jolt)
	_draw_net()
func _springs() -> void:
	hang = maxf(0.0, hang - STEP); bend.y += ((0.13 if hang > 0.0 else 0.0) - bend.x) * 520.0 * STEP - bend.y * 9.6 * STEP; bend.x = clampf(bend.x + bend.y * STEP, -0.10, 0.24)
	sway.y += -sway.x * 900.0 * STEP - sway.y * 7.0 * STEP; sway.x += sway.y * STEP
## The numbers over the board and the light around it: red when the shot clock is out, the colour of the team after a basket.
func light(c: Color, secs := 1.2) -> void: flash_c = c; flash = secs
func show_time(shot: float, on: bool, left: float, dt: float) -> void:
	clock.set_shader_parameter("shot", int(ceilf(shot)) if on else -1); clock.set_shader_parameter("secs", int(ceilf(left))); flash = maxf(0.0, flash - dt); var L: Dictionary = LOOK[Stage.now]; var red := on and shot <= 0.0
	var k := clampf(flash * 1.6, 0.0, 1.0) * (0.65 + 0.35 * sin(flash * 26.0)); edge.set_shader_parameter("col", Color("ff2a1c") if red else (L.frame as Color).lerp(flash_c, clampf(flash * 3.0, 0.0, 1.0))); edge.set_shader_parameter("power", 1.6 if red else maxf(L.neon, 1.5 * k))
## One small step: soft springs towards the hanging shape (stiff at the ring, loose at the bottom) and the ball, which spreads the cords and drags them down with it.
func _cords(ball: Vector3, vel: Vector3) -> void:
	var inside := ball.y < Court.HOOP_Y + 0.05 and ball.y > Court.HOOP_Y - LEN - 0.16 and Vector2(ball.x, ball.z).length() < Court.RIM_C; var rr := Court.R + 0.022
	for k in range(COLS, P.size()):
		var u := float(k / COLS) / (ROWS - 1); var v := (P[k] - Q[k]) * 0.968; Q[k] = P[k]
		var p := P[k] + v + (rest[k] - P[k]) * lerpf(2600.0, 420.0, sqrt(u)) * STEP * STEP
		var d := p - ball; var l := d.length()
		if inside and absf(d.y) < 0.17: p.y += clampf(vel.y, -9.0, 5.0) * STEP * 0.12 * u * (1.0 - absf(d.y) / 0.17)
		if l < rr and l > 0.001: p = ball + d / l * rr
		P[k] = rest[k] + (p - rest[k]).limit_length(0.05 + 0.13 * u)
func _draw_net() -> void:
	var t := head.transform * rim_node.transform                  # the ring may be bent down: the ropes go with the hooks they hang on
	for k in P.size(): var h := rest[k % COLS]; D[k] = P[k] + _snap(k) + (t * (h - MOUNT) - h)
	(net.material_override as ShaderMaterial).set_shader_parameter("knot", D)
