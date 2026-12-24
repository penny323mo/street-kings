class_name FbCage
extends Node3D
## Boards, posts, rails, wire and the net over the cage, all from the measures in FbPitch. Two draw calls. A hard ball makes them give way and ring (fb_shake.gdshaderinc).
## The side through which the camera looks from outside is taken away, so the near boards never stand before the play.
const FAR := 1
const RIGHT := 2
const NEAR := 3
const LEFT := 4
const LID := 5
const GOAL_R := 6                                       # the goals shake like the side they stand in, but nobody takes them away
const GOAL_L := 7
const BAY := 12                                           # panels on a long side: 26 m / 12, as long as one panel of the picture is wide (twice its height)
const END := 3                                            # panels on either side of a goal
const PANEL := {FAR: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], NEAR: [12, 13, 14, 15, 4, 5, 6, 7, 0, 1, 2, 3], LEFT: [12, 13, 11, 14, 15, 7], RIGHT: [0, 1, 7, 14, 15, 8]}          # which of the 16 panels hangs where, left to right for somebody on the pitch
const POST_Z := FbPitch.GOAL_W * 0.5 + FbPitch.POST      # middle of a goal post
const BAR_Y := FbPitch.GOAL_H + FbPitch.POST
const OUT := 0.075                                        # the steel stands behind the boards
var cutaway := true                                       # false: nothing is ever taken away (somebody walks round the cage)
var hard: ShaderMaterial
var wire: ShaderMaterial
var hits: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var ages := PackedFloat32Array([9.0, 9.0, 9.0, 9.0])
var turn := 0
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _c := PackedColorArray(); var _u := PackedVector2Array(); var _w := PackedVector2Array(); var _i := PackedInt32Array()

func _point(p: Vector3, n: Vector3, c: Color, uv: Vector2, side: int, soft: float) -> int: _v.append(p); _n.append(n); _c.append(c); _u.append(uv); _w.append(Vector2(side, soft)); return _v.size() - 1
func _take() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_TEX_UV2] = _w; a[Mesh.ARRAY_INDEX] = _i; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_v = PackedVector3Array(); _n = PackedVector3Array(); _c = PackedColorArray(); _u = PackedVector2Array(); _w = PackedVector2Array(); _i = PackedInt32Array(); return m
## A sheet between four corners in nx by ny fields: a at uv0, along to b, up to d. Seen from the side n looks to.
func _sheet(a: Vector3, b: Vector3, d: Vector3, n: Vector3, nx: int, ny: int, uv0: Vector2, uv1: Vector2, c: Color, side: int, soft: float) -> void:
	var o := _v.size(); var flip := (b - a).cross(d - a).dot(n) < 0.0
	for y in ny + 1: for x in nx + 1: var s := Vector2(float(x) / nx, float(y) / ny); _point(a + (b - a) * s.x + (d - a) * s.y, n, c, uv0 + (uv1 - uv0) * s, side, soft)
	for y in ny: for x in nx: var i := o + y * (nx + 1) + x; var j := i + nx + 1; _i.append_array([i, i + 1, j + 1, i, j + 1, j] if flip else [i, j + 1, i + 1, i, j, j + 1])
## A round pipe cut into pieces, so that it can bend where it is struck.
func _pipe(a: Vector3, b: Vector3, r: float, c: Color, side: int, soft := 0.25, seg := 7, cut := 0.9, caps := true) -> void:
	var d := (b - a).normalized(); var e := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized(); var f := d.cross(e); var k := maxi(1, int(a.distance_to(b) / cut)); var o := _v.size()
	for j in k + 1: for q in seg + 1: var t := TAU * q / seg; var n := e * cos(t) + f * sin(t); _point(a.lerp(b, float(j) / k) + n * r, n, c, Vector2(-1, 0), side, soft)
	for j in k: for q in seg: var i := o + j * (seg + 1) + q; var m := i + seg + 1; _i.append_array([i, m, m + 1, i, m + 1, i + 1])
	for s in 2 if caps else 0:
		var n := -d if s == 0 else d; var p := a if s == 0 else b; var i := _point(p, n, c, Vector2(-1, 0), side, soft)
		for q in seg + 1: var t := TAU * q / seg; _point(p + (e * cos(t) + f * sin(t)) * r, n, c, Vector2(-1, 0), side, soft)
		for q in seg: _i.append_array([i, i + 1 + q, i + 2 + q] if s == 0 else [i, i + 2 + q, i + 1 + q])
## A stretch of the cage from a to b (left to right for somebody inside): boards with their panels, posts, rails, wire.
func _wall(a: Vector3, b: Vector3, side: int, panels: Array, L: Dictionary) -> void:
	var out := _out(side); var u := (b - a) / panels.size(); var up := Vector3(0, FbPitch.BOARD_H, 0); var cut := maxi(2, int(u.length() / 0.75))
	for k in panels.size():
		var p := a + u * k; var at := Vector2(int(panels[k]) % 4, int(panels[k]) / 4) * 0.25; var e := Vector2(0.0008, 0.0012)
		_sheet(p, p + u, p + up, -out, cut, 1, at + Vector2(e.x, 0.25 - e.y), at + Vector2(0.25 - e.x, e.y), Color.WHITE, side, 0.12)
		_sheet(p + out * 0.03, p + u + out * 0.03, p + up + out * 0.03, out, cut, 1, Vector2(-1, 0), Vector2(-1, 0), L.board_back, side, 0.12)
	_sheet(a + up, b + up, a + up + out * 0.03, Vector3.UP, panels.size() * cut, 1, Vector2(-1, 0), Vector2(-1, 0), L.rail, side, 0.12); _pipe(a + up + out * 0.015, b + up + out * 0.015, 0.032, L.rail, side, 0.12, 5, 1.1, false)
	for k in panels.size() + 1: _pipe(a + u * k + out * OUT, a + u * k + out * OUT + Vector3(0, FbPitch.CAGE_H, 0), 0.042, L.steel, side, 0.25, 6, 1.5, false)
	var top := Vector3(0, FbPitch.CAGE_H, 0); var mid := Vector3(0, (FbPitch.BOARD_H + FbPitch.CAGE_H) * 0.5, 0)
	for y: Vector3 in [mid, top]: _pipe(a + out * OUT + y, b + out * OUT + y, 0.028 if y == mid else 0.036, L.steel, side, 0.25, 4, 1.1, false)
	for k in range(0, panels.size(), 2): _pipe(a + u * k + out * OUT + top, a + u * (k + 0.5) + out * OUT + mid, 0.018, L.steel, side, 0.25, 4, 0.9, false); _pipe(a + u * (k + 0.5) + out * OUT + mid, a + u * (k + 1) + out * OUT + top, 0.018, L.steel, side, 0.25, 4, 0.9, false)          # the V of the city's own grounds
static func _out(side: int) -> Vector3: return Vector3(0, 0, -1) if side == FAR else Vector3(1, 0, 0) if side == RIGHT else Vector3(0, 0, 1) if side == NEAR else Vector3(-1, 0, 0)
func _net(a: Vector3, b: Vector3, y0: float, y1: float, side: int, c: Color, kind := 0, soft := 1.0) -> void:
	var l := a.distance_to(b); c.a = 1.0 - kind / 5.1; _sheet(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), a + Vector3(0, y1, 0), -_out(side), maxi(1, int(l / 0.9)), maxi(1, int((y1 - y0) / 0.9)), Vector2(0, y0), Vector2(l, y1), c, side, soft)

func build(L: Dictionary, art: Texture2D, C: Dictionary) -> FbCage:
	var x := FbPitch.HALF_L; var z := FbPitch.HALF_W; var g := POST_Z + FbPitch.POST; var bh := FbPitch.BOARD_H; var ch := FbPitch.CAGE_H
	_wall(Vector3(-x, 0, -z), Vector3(x, 0, -z), FAR, PANEL[FAR], L); _wall(Vector3(x, 0, z), Vector3(-x, 0, z), NEAR, PANEL[NEAR], L)
	_wall(Vector3(-x, 0, z), Vector3(-x, 0, g), LEFT, (PANEL[LEFT] as Array).slice(0, END), L); _wall(Vector3(-x, 0, -g), Vector3(-x, 0, -z), LEFT, (PANEL[LEFT] as Array).slice(END), L)
	_wall(Vector3(x, 0, -z), Vector3(x, 0, -g), RIGHT, (PANEL[RIGHT] as Array).slice(0, END), L); _wall(Vector3(x, 0, g), Vector3(x, 0, z), RIGHT, (PANEL[RIGHT] as Array).slice(END), L)
	for s: float in [-1.0, 1.0]:
		var side := RIGHT if s > 0.0 else LEFT; var o := Vector3(s * OUT, 0, 0); for y: float in [(bh + ch) * 0.5, ch]: _pipe(Vector3(s * x, y, -g) + o, Vector3(s * x, y, g) + o, 0.03, L.steel, side, 0.25, 4, 1.1, false)
		_goal(s, GOAL_R if s > 0.0 else GOAL_L, L)
	var h := MeshInstance3D.new(); h.mesh = _take(); hard = ShaderMaterial.new(); hard.shader = preload("fb_cage.gdshader"); hard.set_shader_parameter("art", art); hard.set_shader_parameter("lit", C.lit); hard.set_shader_parameter("shade", C.shade); h.material_override = hard; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(h)
	# wire above the boards, over the goals from the bar upwards
	var w := OUT - 0.02
	_net(Vector3(-x, 0, -z - w), Vector3(x, 0, -z - w), bh, ch, FAR, L.wire); _net(Vector3(x, 0, z + w), Vector3(-x, 0, z + w), bh, ch, NEAR, L.wire)
	for s: float in [-1.0, 1.0]:
		var side := RIGHT if s > 0.0 else LEFT; for q: float in [-1.0, 1.0]: _net(Vector3(s * (x + w), 0, q * z), Vector3(s * (x + w), 0, q * g), bh, ch, side, L.wire)
		_net(Vector3(s * (x + w), 0, -g), Vector3(s * (x + w), 0, g), BAR_Y + FbPitch.POST, ch, side, L.wire)
	# the slack net that closes the cage: hangs a little between its ropes
	var nx := 12; var nz := 6; var o := _v.size(); var lc: Color = L.lid; lc.a = 1.0 - 3.0 / 5.1
	for j in nz + 1: for i in nx + 1: var p := Vector2(float(i) / nx, float(j) / nz); var sag := 0.10 + 0.32 * sin(p.y * PI) + 0.05 * sin(p.x * 25.0 + p.y * 7.0); _point(Vector3((p.x * 2.0 - 1.0) * x, ch - sag * sin(p.y * PI) * minf(1.0, 0.35 + 3.0 * minf(p.x, 1.0 - p.x)), (p.y * 2.0 - 1.0) * z), Vector3.DOWN, lc, Vector2(p.x * x * 2.0, p.y * z * 2.0), LID, 0.0)
	for j in nz: for i in nx: var q := o + j * (nx + 1) + i; var m := q + nx + 1; _i.append_array([q, q + 1, m + 1, q, m + 1, m])
	var f := MeshInstance3D.new(); f.mesh = _take(); wire = ShaderMaterial.new(); wire.shader = preload("fb_wire.gdshader"); wire.set_shader_parameter("strength", L.get("wire_k", 0.8)); f.material_override = wire; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.custom_aabb = AABB(Vector3(-15, 0, -9), Vector3(30, 5, 18)); add_child(f); h.custom_aabb = f.custom_aabb; _tell(); return self
## Posts and bar are round and painted white, with the tape and the bare places of a goal that is used every day; behind them the frame that carries the net.
func _goal(s: float, side: int, L: Dictionary) -> void:
	var x := FbPitch.HALF_L * s; var r := FbPitch.POST; var d := FbPitch.GOAL_D * s; var white: Color = L.post; var band: Color = L.band; var soft := 0.22
	for q: float in [-1.0, 1.0]:
		var z := q * POST_Z; var cuts := [0.0, 0.10, 0.45, 0.80, 1.15, 1.50, BAR_Y]
		for k in cuts.size() - 1: _pipe(Vector3(x, cuts[k], z), Vector3(x, cuts[k + 1], z), r, L.foot if k == 0 else band if k % 2 == 0 else white, side, soft, 10, 0.6, false)
		_pipe(Vector3(x, 0.0, z), Vector3(x + d, 0.03, z), 0.022, L.stay, side, soft, 7); _pipe(Vector3(x, BAR_Y, z), Vector3(x + d, BAR_Y - 0.02, z), 0.022, L.stay, side, soft, 7); _pipe(Vector3(x + d, 0.0, z), Vector3(x + d, BAR_Y - 0.02, z), 0.022, L.stay, side, soft, 7)
	var n := 9
	for k in n: var a := lerpf(-POST_Z, POST_Z, float(k) / n); var b := lerpf(-POST_Z, POST_Z, float(k + 1) / n); _pipe(Vector3(x, BAR_Y, a - (r if k == 0 else 0.0)), Vector3(x, BAR_Y, b + (r if k == n - 1 else 0.0)), r, white if k % 2 == 0 else band, side, soft, 10, 0.6, false)
	_pipe(Vector3(x + d, 0.03, -POST_Z), Vector3(x + d, 0.03, POST_Z), 0.022, L.stay, side, soft, 7)

## The ball struck something at a place with that speed. kind: "wall", "post".
func strike(at: Vector3, v: float, kind := "wall") -> void:
	if v < 1.5: return
	hits[turn] = Vector4(at.x, at.y, at.z, clampf((v - 1.0) * 0.016, 0.0, 0.30) * (1.0 if kind == "wall" else 0.55)); ages[turn] = 0.0; turn = (turn + 1) % 4; _tell()
func _tell() -> void: for m: ShaderMaterial in [hard, wire]: m.set_shader_parameter("hit", hits); m.set_shader_parameter("age", ages)
func quiet() -> bool: return ages[0] > 1.7 and ages[1] > 1.7 and ages[2] > 1.7 and ages[3] > 1.7
func step(dt: float, cam: Camera3D) -> void:
	if not quiet(): for i in 4: ages[i] += dt
	if not quiet() or ages[0] < 2.0: _tell()
	var h := Vector4.ZERO; var roof := 0.0
	if cam and cutaway: var p := cam.global_position; h = Vector4(float(p.z < -FbPitch.HALF_W), float(p.x > FbPitch.HALF_L), float(p.z > FbPitch.HALF_W), float(p.x < -FbPitch.HALF_L)); roof = float(p.y > FbPitch.CAGE_H - 0.5)
	for m: ShaderMaterial in [hard, wire]: m.set_shader_parameter("hide", h); m.set_shader_parameter("lid", roof)
