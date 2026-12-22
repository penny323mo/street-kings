class_name Hoop
extends Node3D
## Rim, board, post and a small cloth net that reacts to the ball.
const COLS := 12
const ROWS := 7
const LEN := 0.42
var net := MeshInstance3D.new()
var nm := ImmediateMesh.new()
var P: PackedVector3Array = []
var Q: PackedVector3Array = []
var rest: PackedVector3Array = []
var shake := 0.0
var rim_node := Node3D.new()
var awake := 0.0

static func mat(c: Color, rough := 0.7, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; return m
func _box(size: Vector3, at: Vector3, m: Material, parent: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size; var i := MeshInstance3D.new(); i.mesh = b; i.material_override = m; i.position = at; parent.add_child(i); return i
func _bar(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 12; var i := MeshInstance3D.new(); i.mesh = c; i.material_override = m
	var u := (b - a).normalized(); i.basis = Basis(Quaternion(Vector3.UP, u)); i.position = (a + b) / 2; add_child(i)

func _ready() -> void:
	var steel := mat(Color("2b3f52"), 0.5); var white := mat(Color("f4efe2"), 0.6); var orange := mat(Color("f0571c"), 0.4)
	orange.emission_enabled = true; orange.emission = Color("f0571c"); orange.emission_energy_multiplier = 0.25
	add_child(rim_node)
	var t := TorusMesh.new(); t.inner_radius = Court.RIM_C - 0.011; t.outer_radius = Court.RIM_C + 0.011; t.rings = 32; t.ring_segments = 8
	var r := MeshInstance3D.new(); r.mesh = t; r.material_override = orange; r.position.y = Court.HOOP_Y; rim_node.add_child(r)
	_box(Vector3(0.10, 0.04, 0.13), Vector3(0, 3.035, -0.31), orange, rim_node); _box(Vector3(0.16, 0.14, 0.02), Vector3(0, 3.0, -0.365), orange, rim_node)
	var z := Court.BOARD_Z - Court.BOARD_T / 2; var cy := (Court.BOARD_Y0 + Court.BOARD_Y1) / 2
	_box(Vector3(1.8, 1.05, 0.026), Vector3(0, cy, z), mat(Color("e9edf0"), 0.35))
	var zf := Court.BOARD_Z + 0.002
	for q: Array in [[Vector3(1.8, 0.05, 0.004), Vector3(0, 3.925, zf)], [Vector3(1.8, 0.05, 0.004), Vector3(0, 2.925, zf)], [Vector3(0.05, 1.05, 0.004), Vector3(-0.875, cy, zf)], [Vector3(0.05, 1.05, 0.004), Vector3(0.875, cy, zf)]]: _box(q[0], q[1], mat(Color("1b6f77")))
	for q: Array in [[Vector3(0.59, 0.05, 0.004), Vector3(0, 3.475, zf)], [Vector3(0.59, 0.05, 0.004), Vector3(0, 3.075, zf)], [Vector3(0.05, 0.45, 0.004), Vector3(-0.27, 3.275, zf)], [Vector3(0.05, 0.45, 0.004), Vector3(0.27, 3.275, zf)]]: _box(q[0], q[1], mat(Color("e0483e")))
	_box(Vector3(1.86, 0.10, 0.09), Vector3(0, 2.86, z - 0.01), mat(Color("f2a83a"), 0.8))
	_bar(Vector3(0, 0, -2.2), Vector3(0, 3.1, -2.2), 0.095, steel); _bar(Vector3(0, 3.02, -2.2), Vector3(0, 3.62, -0.46), 0.05, steel); _bar(Vector3(0, 2.3, -2.2), Vector3(0, 3.12, -0.46), 0.05, steel)
	var pad := CylinderMesh.new(); pad.top_radius = 0.19; pad.bottom_radius = 0.19; pad.height = 1.8; var pi_ := MeshInstance3D.new(); pi_.mesh = pad; pi_.material_override = mat(Color("e0483e"), 0.9); pi_.position = Vector3(0, 0.95, -2.2); add_child(pi_)
	for j in ROWS:
		var u := j / float(ROWS - 1); var rad := lerpf(Court.RIM_C - 0.004, 0.125, 1.0 - pow(1.0 - u, 1.7))
		for i in COLS: var a := TAU * (i + 0.5 * (j % 2)) / COLS; rest.append(Vector3(cos(a) * rad, Court.HOOP_Y - 0.012 - u * LEN, sin(a) * rad))
	P = rest.duplicate(); Q = rest.duplicate()
	net.mesh = nm; var m := mat(Color("f6f2e8")); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; net.material_override = m; add_child(net); _draw_net()

func hit(v: float) -> void: shake = maxf(shake, clampf(v * 0.012, 0.0, 0.07)); awake = 1.5
func pull(force: float) -> void: shake = 0.07 * force; awake = 1.5
func step(ball: Vector3, vel: Vector3, dt: float) -> void:
	shake *= exp(-dt * 7.0); rim_node.rotation.x = sin(Time.get_ticks_msec() * 0.045) * shake
	if ball.distance_to(Vector3(0, 2.85, 0)) < 0.7: awake = 1.4
	if awake <= 0.0: return
	awake -= dt
	var h := minf(dt, 0.02)
	for k in range(COLS, P.size()):
		var v := (P[k] - Q[k]) * 0.93; Q[k] = P[k]; var p := P[k] + v + (rest[k] - P[k]) * minf(38.0 * h, 0.5) + Vector3(0, -3.0 * h * h, 0)
		var d := p - ball; var l := d.length(); var rr := Court.R + 0.008
		if l < rr and l > 0.001: p = ball + d / l * rr; p.y += clampf(vel.y, -9.0, 9.0) * h * 0.30
		P[k] = p
	_draw_net()
func _draw_net() -> void:
	nm.clear_surfaces(); nm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ROWS - 1:
		for i in COLS:
			var a := P[j * COLS + i]; var o := 0 if j % 2 == 0 else 1
			for e: int in [(i + o) % COLS, (i + o + COLS - 1) % COLS]: _cord(a, P[(j + 1) * COLS + e])
	nm.surface_end()
func _cord(a: Vector3, b: Vector3) -> void:
	var n := (b - a).cross(Vector3((a.x + b.x), 0, (a.z + b.z))).normalized() * 0.0055
	for v: Vector3 in [a - n, a + n, b + n, a - n, b + n, b - n]: nm.surface_add_vertex(v)
