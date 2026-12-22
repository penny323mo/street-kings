class_name Fx
extends Node3D
## Short impact effects: sparks, dust, a ring on dunks and a trail behind perfectly timed shots.
var trail := MeshInstance3D.new()
var im := ImmediateMesh.new()
var pts: Array[Vector3] = []
var hot := 0.0
var rings: Array = []
var on := true

static func _unlit(c: Color, add := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = c; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m
static var _soft: GradientTexture2D
static func soft() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new(); _soft.width = 32; _soft.height = 32; _soft.fill = GradientTexture2D.FILL_RADIAL; _soft.fill_from = Vector2(0.5, 0.5); _soft.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.55, Color.WHITE); _soft.gradient = g
	return _soft
## The engine throws a shader away with its last material and compiles it again at the next spark, which stops the picture for 0.1 s in a browser.
## So the first material of every kind that is really drawn stays alive (one that was never drawn has no shader and holds nothing),
## and warm() draws each of them once, invisible, before play starts.
static var _keep := {}
static func _hold(kind: String, m: StandardMaterial3D) -> StandardMaterial3D:
	if not _keep.has(kind): _keep[kind] = m
	return m
static func _spark(c: Color) -> StandardMaterial3D: var m := _unlit(c); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = soft(); return m
func warm(at: Vector3) -> void:
	var was := on; on = true; var none := Color(1, 1, 1, 0); burst(at, none, 4, 0.1, 0.02, 0.0, 0.3); ring(at, none, 0.2); line(at, Vector3(0, 0.05, 0), Vector3.ZERO, 0.01, none, 0.3); on = was
func _ready() -> void:
	trail.mesh = im; trail.material_override = _hold("line", _unlit(Color.WHITE, true)); trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(trail)

func burst(at: Vector3, col: Color, n: int, speed: float, size := 0.07, up := 0.4, life := 0.5) -> void:
	if not on: return
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 1.0; p.amount = n; p.lifetime = life; p.direction = Vector3(0, up, 0.3); p.spread = 90.0; p.initial_velocity_min = speed * 0.4; p.initial_velocity_max = speed; p.gravity = Vector3(0, -7, 0); p.scale_amount_min = 0.4; p.scale_amount_max = 1.0
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; var q := QuadMesh.new(); q.size = Vector2(size, size); p.mesh = q; p.layers = 3; var m := _hold("spark", _spark(col)); q.material = m
	add_child(p); p.position = at; p.emitting = true; get_tree().create_timer(life + 0.2, false).timeout.connect(p.queue_free)
func ring(at: Vector3, col: Color, r := 1.4) -> void:
	if not on: return
	var t := TorusMesh.new(); t.inner_radius = 0.92; t.outer_radius = 1.0; t.rings = 36; t.ring_segments = 4; var i := MeshInstance3D.new(); i.mesh = t; i.material_override = _hold("ring", _unlit(col)); i.layers = 3 if r < 1.0 else 1; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); i.position = at; rings.append([i, 0.0, r, col])

## Thin bright lines, each with its own path: {p: middle, d: half length vector, v: speed, w, c, t, life}. All in one mesh.
var lines: Array = []
const ULT_COL := {"phantom": Color("7de3ff"), "rain": Color("ffd257"), "bull": Color("ff6a3d"), "sky": Color("b79bff"), "gift": Color("6ff0b4"), "quake": Color("ffa52e")}
const RIM := Vector3(0, Court.HOOP_Y, 0)
func line(p: Vector3, d: Vector3, v: Vector3, w: float, c: Color, life: float, wait := 0.0) -> void:
	if on: lines.append({"p": p, "d": d, "v": v, "w": w, "c": c, "t": -wait, "life": life})
## Rays from a point, flat to the screen: the comic-book impact.
func rays(at: Vector3, n: int, r0: float, len_: float, speed: float, w: float, cols: Array, life: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var x := cam.global_basis.x if cam else Vector3.RIGHT; var y := cam.global_basis.y if cam else Vector3.UP
	for i in n: var a := TAU * (i + randf() * 0.7) / n; var d := x * cos(a) + y * sin(a); var l := len_ * randf_range(0.55, 1.2); line(at + d * (r0 + l), d * l, d * speed, w, cols[i % cols.size()], life * randf_range(0.7, 1.1))
func swish_fx(three: bool) -> void:                          # nothing but net: needles straight down through the ring, one clean ring, a few drops
	for i in 12: var a := TAU * i / 12.0; var r := randf_range(0.05, 0.20); line(RIM + Vector3(cos(a) * r, 0.42, sin(a) * r), Vector3(0, 0.30, 0), Vector3(0, -7.5, 0), 0.011, Color(1, 1, 1, 0.95) if i % 3 else Kit.GOLD, 0.24, i % 4 * 0.012)
	ring(RIM, Color.WHITE, 0.62); ring(RIM + Vector3(0, -0.42, 0), Kit.GOLD, 0.42); burst(RIM + Vector3(0, -0.45, 0), Color.WHITE, 14, 2.2, 0.035, -0.6, 0.55)
	if three: ring(RIM, Kit.GOLD, 1.35); rays(RIM + Vector3(0, -0.1, 0), 16, 0.45, 0.22, 4.5, 0.020, [Kit.GOLD, Color.WHITE], 0.32); confetti(RIM)
func confetti(at: Vector3) -> void: for c: Color in [Kit.GOLD, Kit.TEAL, Kit.ORANGE]: burst(at, c, 10, 4.6, 0.075, 1.0, 1.0)
func rim_fx() -> void: burst(RIM, Kit.ORANGE, 14, 3.0, 0.05, 0.5, 0.4); ring(RIM, Kit.ORANGE, 0.55)
func layup_fx(fancy: bool) -> void:                          # soft: ribbons that turn round the ring with the ball
	for i in 22 if fancy else 14:
		var a := TAU * i / 14.0; var q := Vector3(cos(a), 0, sin(a)); var tan_ := Vector3(-q.z, -0.25, q.x); line(RIM + q * (0.34 + 0.10 * (i % 2)) + Vector3(0, 0.12 - 0.02 * i, 0), tan_ * 0.13, tan_ * 2.6 + q * 0.5, 0.017, Kit.TEAL if i % 2 or not fancy else Kit.GOLD, 0.40, i * 0.010)
	burst(RIM + Vector3(0, -0.3, 0), Kit.GOLD if fancy else Kit.MIST, 8, 1.6, 0.045, 0.2, 0.45)
func dunk_fx(big: bool) -> void:                             # everything at once: rays, ring, floor
	rays(RIM, 30, 0.35, 0.55, 8.5, 0.034, [Color.WHITE, Kit.GOLD, Kit.ORANGE], 0.30); ring(RIM, Color.WHITE, 1.9); ring(RIM, Kit.GOLD, 1.2); ring(Vector3(0, 0.03, 0.4), Kit.MIST, 2.8); ring(Vector3(0, 0.04, 0.4), Kit.GOLD, 1.8)
	burst(RIM, Kit.GOLD, 30, 6.5, 0.10); burst(Vector3(0, 0.1, 0.4), Color(0.88, 0.84, 0.78, 0.7), 20, 4.2, 0.20, 0.3, 0.6)
	if big: rays(RIM, 24, 0.7, 0.9, 13.0, 0.05, [Kit.GOLD, Kit.RED], 0.42); confetti(RIM)
func ult_fx(at: Vector3, kind: String) -> void:
	var c: Color = ULT_COL[kind]; var f := Vector3(at.x, 0.03, at.z)
	for i in 26: var a := TAU * i / 26.0; var r := randf_range(0.35, 0.75); line(f + Vector3(cos(a) * r, 0.2, sin(a) * r), Vector3(0, randf_range(0.25, 0.6), 0), Vector3(0, randf_range(3.5, 8.0), 0), 0.022, c if i % 3 else Color.WHITE, randf_range(0.35, 0.6), randf() * 0.12)
	ring(f, c, Ult.QUAKE_R if kind == "quake" else 1.7); ring(f, Color.WHITE, 1.0); rays(f + Vector3(0, 1.1, 0), 26, 0.7, 0.6, 7.0, 0.035, [c, Color.WHITE], 0.45); burst(f, c, 22, 4.0, 0.08, 1.0, 0.7)
	if kind == "quake": burst(f, Color(0.88, 0.80, 0.70, 0.8), 30, 5.5, 0.24, 0.35, 0.8); ring(f, Kit.ORANGE, 2.2)
func aura(at: Vector3, kind: String) -> void:                # a signature move is running
	var a := randf() * TAU; line(at + Vector3(cos(a) * 0.42, 0.15, sin(a) * 0.42), Vector3(0, 0.16, 0), Vector3(0, randf_range(1.2, 2.6), 0), 0.016, ULT_COL[kind], 0.5)

func event(e: Dictionary, sim: MatchSim) -> void:
	var b := sim.ball.pos; var who: PlayerSim = sim.players[e.who] if e.get("who", -1) >= 0 else null; var at := Vector3(who.pos.x, 0.06, who.pos.y) if who else Vector3.ZERO
	match e.type:
		"DUNK": dunk_fx(who != null and who.ult > 0)
		"BLOCK": burst(b, Color.WHITE, 16, 5.0, 0.08); rays(b, 14, 0.15, 0.25, 5.0, 0.022, [Color.WHITE, Kit.RED], 0.22)
		"BASKET":
			if e.has("loose") or e.get("kind", 0) == PlayerSim.Act.DUNK: pass
			elif e.get("kind", 0) == PlayerSim.Act.LAYUP: layup_fx(e.get("clutch", false))
			elif e.swish: swish_fx(e.pts >= 3)
			else: rim_fx(); if e.pts >= 3: confetti(RIM)
		"STEAL", "DEFLECT": burst(b, Kit.MIST, 8, 3.0, 0.05)
		"SHOT": hot = 1.0 if e.tc == 0 else 0.0
		"TAKEOFF": burst(at, Color(0.85, 0.80, 0.74, 0.55), 7, 1.5, 0.14, 0.1, 0.4)
		"MOVE": if e.get("chain", 1) >= 2: ring(at, [Kit.MIST, Kit.TEAL, Kit.GOLD][clampi(e.chain - 2, 0, 2)], 0.45 + 0.15 * e.chain); burst(at, Color(0.85, 0.80, 0.74, 0.5), 5, 1.6, 0.11, 0.1, 0.35)
		"ANKLES": var o: PlayerSim = sim.players[e.on]; var q := Vector3(o.pos.x, 0.06, o.pos.y); burst(q, Color(0.88, 0.84, 0.78, 0.7), 14, 2.6, 0.17, 0.2, 0.5); rays(q + Vector3(0, 1.0, 0), 12, 0.45, 0.22, 3.0, 0.022, [Kit.GOLD], 0.3)
		"SHOVE": var o2: PlayerSim = sim.players[e.on]; burst(Vector3((o2.pos.x + sim.players[e.who].pos.x) * 0.5, 1.15, (o2.pos.y + sim.players[e.who].pos.y) * 0.5), Color(1.0, 0.93, 0.80, 0.7), 9, 2.4, 0.09, 0.3, 0.3)
		"CLUTCH": rays(b, 10, 0.16, 0.16, 2.4, 0.016, [Kit.TEAL, Color.WHITE], 0.24)
		"EURO": burst(at, Color(0.85, 0.80, 0.74, 0.55), 9, 2.2, 0.14, 0.1, 0.4)
		"ULT": ult_fx(at, e.kind)
		"RIM", "GAIN", "CHECK": hot = 0.0
func step(b: Vector3, cam: Camera3D, dt: float) -> void:
	for r in rings.duplicate():
		r[1] += dt / 0.45; var k: float = 1.0 - pow(1.0 - minf(r[1], 1.0), 3.0); r[0].scale = Vector3(1, 1, 1) * maxf(k * r[2], 0.01); (r[0].material_override as StandardMaterial3D).albedo_color = Color(r[3], 1.0 - minf(r[1], 1.0))
		if r[1] >= 1.0: r[0].queue_free(); rings.erase(r)
	im.clear_surfaces()
	if not lines.is_empty(): _lines(cam, dt)
	if hot <= 0.0: pts.clear(); return
	pts.append(b); if pts.size() > 22: pts.pop_front()
	if pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]); var s := d.cross(cam.global_position - pts[i]); s = s.normalized() if s.length() > 1e-5 else Vector3.UP; var u := float(i) / (pts.size() - 1)
		for q: float in [-1.0, 1.0]: im.surface_set_color(Color(1.0, 0.72, 0.22, u * 0.55)); im.surface_add_vertex(pts[i] + s * q * 0.09 * u)
	im.surface_end()
func _lines(cam: Camera3D, dt: float) -> void:
	for l: Dictionary in lines: l.t += dt; if l.t > 0.0: l.p += l.v * dt
	lines = lines.filter(func(l: Dictionary) -> bool: return l.t < l.life)
	var show := lines.filter(func(l: Dictionary) -> bool: return l.t >= 0.0)
	if show.is_empty(): return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for l: Dictionary in show:                               # a long thin diamond that closes as it fades
		var k: float = 1.0 - l.t / l.life; var d: Vector3 = l.d * (0.35 + 0.65 * k); var s := d.cross(cam.global_position - l.p); s = s.normalized() * l.w * (0.4 + 0.6 * k) if s.length() > 1e-6 else Vector3.RIGHT * l.w; var c := Color(l.c, l.c.a * minf(1.0, k * 2.0))
		for v: Vector3 in [l.p - d, l.p + s, l.p + d, l.p - d, l.p + d, l.p - s]: im.surface_set_color(c); im.surface_add_vertex(v)
	im.surface_end()
