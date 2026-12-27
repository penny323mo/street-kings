class_name Pop
extends MultiMeshInstance3D
## Every spark, puff, ring and impact on the court: one mesh, one shader, one draw call. The processor writes an effect once, when it is born.
enum K { STREAK, PUFF, GLINT, RING, BANG, SLASH, PAPER, GLOW, SHOCK, BEAM, FLAME, BOLT, SPLAT, CROWN }
const N := 1024                                           # a signature move, a dunk and a team on fire within 1.6 seconds need 660, gold rain some 280 more (CR-121)
const H := 64                                             # places apart for pieces that are drawn anew every frame: in the ring they pushed out what was still burning (KI-44)
var h := 0
const SHADER := preload("res://shaders/pop.gdshader")      # stays loaded as long as the program runs
var next := 0
var now := 0.0
static var spy: Variant = null                            # an array while a test looks at the colours
var born := 0                                             # how many so far; tests count with it
var stamp := PackedInt32Array()                            # which piece stands in each place, by its number
var shape := Basis()                                       # of the last one; not asked back from the renderer, that would make it wait
var last := {}                                            # kind -> how many
var mat := ShaderMaterial.new()
var ends := 0.0
var big := 1.0                                            # football is seen from further away: the same pieces, larger (CR-140)
func _init() -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE; multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = N + H; stamp.resize(N)
	for i in N + H: multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3(-9, 0.001, 0)), Vector3(0, -99, 0)))
	mat.shader = SHADER; mat.render_priority = 2;          # over the fence, which is as clear as they are and drawn in any order
	material_override = mat; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 30, 80)); layers = 3
func _put(k: int, at: Vector3, v: Vector3, b: Vector3, life: float, w: float, c: Color, wait: float, heavy := 0.0, flat := false) -> void:
	shape = Basis(v, b, Vector3(now + wait, life, w)); multimesh.set_instance_transform(next, Transform3D(shape, at)); multimesh.set_instance_color(next, c); multimesh.set_instance_custom_data(next, Color(k, randf(), heavy, 1.0 if flat else 0.0))
	if spy != null: spy.append(c)
	born += 1; stamp[next] = born; next = (next + 1) % N; last[k] = last.get(k, 0) + 1; ends = maxf(ends, now + wait + life)
func streak(at: Vector3, half: Vector3, v: Vector3, w: float, c: Color, life: float, wait := 0.0) -> void: _put(K.STREAK, at, v * big, half * big, life, w * big, c, wait)
## Lightning between two places, w wide with its light (CR-140).
func bolt(a: Vector3, b: Vector3, w: float, c: Color, life: float, wait := 0.0) -> void: _put(K.BOLT, (a + b) * 0.5, Vector3.ZERO, (b - a) * 0.5 * big, life, w * big, c, wait)
## The piece that was the last to be added, to be moved about later: [its place, its number, the rest of its data].
func newest() -> Array: var i := (next + N - 1) % N; return [i, born, shape]
## What a man wears goes with him. False when the piece has long been another one.
func carry(p: Array, at: Vector3, c: Color, r := 0.0) -> bool:
	if stamp[p[0]] != p[1]: return false
	if r > 0.0: var b: Basis = p[2]; b.y.y = r; p[2] = b
	multimesh.set_instance_transform(p[0], Transform3D(p[2], at)); multimesh.set_instance_color(p[0], c); return true
## A streak for this frame only.
func hold(at: Vector3, half: Vector3, w: float, c: Color, life: float) -> void:
	var i := N + h; h = (h + 1) % H; ends = maxf(ends, now + life)
	multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, half, Vector3(now, life, w)), at)); multimesh.set_instance_color(i, c); multimesh.set_instance_custom_data(i, Color(K.STREAK, 0.5, 0.0, 0.0))
## heavy > 0: falls with that weight; heavy < 0: air stops it at once.
func add(k: int, at: Vector3, r0: float, r1: float, life: float, c: Color, v := Vector3.ZERO, heavy := 0.0, flat := false, turn := NAN, wait := 0.0) -> void: var z := 1.0 if k in [K.PUFF, K.PAPER] else big; _put(k, at, v, Vector3(r0 * z, r1 * z, randf() * TAU if is_nan(turn) else turn), life, 0.0, c, wait, heavy, flat)
func step(dt: float) -> void:
	now += dt; mat.set_shader_parameter("now", now); visible = now < ends + 0.1
	if now > 600.0 and now > ends + 1.0: now = 0.0; ends = 0.0; for i in N + H: multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3(-9, 0.001, 0)), Vector3(0, -99, 0)))      # keeps the numbers small in a long session
