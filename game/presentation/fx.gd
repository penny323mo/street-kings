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
func _ready() -> void: trail.mesh = im; trail.material_override = _unlit(Color.WHITE, true); trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(trail)

func burst(at: Vector3, col: Color, n: int, speed: float, size := 0.07, up := 0.4, life := 0.5) -> void:
	if not on: return
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 1.0; p.amount = n; p.lifetime = life; p.direction = Vector3(0, up, 0.3); p.spread = 90.0; p.initial_velocity_min = speed * 0.4; p.initial_velocity_max = speed; p.gravity = Vector3(0, -7, 0); p.scale_amount_min = 0.4; p.scale_amount_max = 1.0
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; var q := QuadMesh.new(); q.size = Vector2(size, size); p.mesh = q; var m := _unlit(col); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = soft(); q.material = m
	add_child(p); p.position = at; p.emitting = true; get_tree().create_timer(life + 0.2, false).timeout.connect(p.queue_free)
func ring(at: Vector3, col: Color, r := 1.4) -> void:
	if not on: return
	var t := TorusMesh.new(); t.inner_radius = 0.92; t.outer_radius = 1.0; t.rings = 36; t.ring_segments = 4; var i := MeshInstance3D.new(); i.mesh = t; i.material_override = _unlit(col); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); i.position = at; rings.append([i, 0.0, r, col])

func event(e: Dictionary, sim: MatchSim) -> void:
	var b := sim.ball.pos
	match e.type:
		"DUNK": burst(Vector3(0, 3.0, 0.1), Kit.GOLD, 26, 5.5, 0.09); ring(Vector3(0, 3.02, 0), Kit.GOLD, 1.5); ring(Vector3(0, 0.03, 0.4), Kit.MIST, 2.4)
		"BLOCK": burst(b, Color.WHITE, 16, 5.0, 0.08)
		"BASKET": if e.get("kind", 0) != PlayerSim.Act.DUNK and e.get("tc", 1) == 0: burst(Vector3(0, 2.85, 0), Kit.GOLD, 14, 2.6, 0.06, 0.8)
		"STEAL", "DEFLECT": burst(b, Kit.MIST, 8, 3.0, 0.05)
		"SHOT": hot = 1.0 if e.tc == 0 else 0.0
		"TAKEOFF": var p := sim.players[e.who].pos; burst(Vector3(p.x, 0.06, p.y), Color(0.85, 0.80, 0.74, 0.55), 7, 1.5, 0.14, 0.1, 0.4)
		"RIM", "GAIN", "CHECK": hot = 0.0
func step(b: Vector3, cam: Camera3D, dt: float) -> void:
	for r in rings.duplicate():
		r[1] += dt / 0.45; var k: float = 1.0 - pow(1.0 - minf(r[1], 1.0), 3.0); r[0].scale = Vector3(1, 1, 1) * maxf(k * r[2], 0.01); (r[0].material_override as StandardMaterial3D).albedo_color = Color(r[3], 1.0 - minf(r[1], 1.0))
		if r[1] >= 1.0: r[0].queue_free(); rings.erase(r)
	im.clear_surfaces()
	if hot <= 0.0: pts.clear(); return
	pts.append(b); if pts.size() > 22: pts.pop_front()
	if pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]); var s := d.cross(cam.global_position - pts[i]); s = s.normalized() if s.length() > 1e-5 else Vector3.UP; var u := float(i) / (pts.size() - 1)
		for q: float in [-1.0, 1.0]: im.surface_set_color(Color(1.0, 0.72, 0.22, u * 0.55)); im.surface_add_vertex(pts[i] + s * q * 0.09 * u)
	im.surface_end()
