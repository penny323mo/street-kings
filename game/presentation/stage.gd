class_name Stage
extends Node3D
## Court surface, light and the baked surroundings of one court (tools/pipeline/env.py).
const COURTS := {
	"macau": {"haze": Vector3(34, 45, 0.30), "air": Color("f3c49c"), "net": 0.42, "bloom": 0.0, "rim": Color("ffcf8a"), "name": "塔石球場", "sub": "荷蘭園黃昏", "sun": Color("ffe2bd"), "energy": 1.0, "top": Color("4f7db8"), "mid": Color("e9b59a"), "low": Color("ffdca6"), "cloud": Color("ffe0c6"), "lit": Color("fff0d8"), "shade": Color("7d749c"), "stars": 0.0, "ground": "paving", "gloss": 0.30, "wet": 0.0},
	"harbor": {"haze": Vector3(30, 60, 0.5), "air": Color("2b5f86"), "net": 0.38, "bloom": 0.90, "rim": Color("7fd0ff"), "name": "西灣湖波地", "sub": "湖畔夜場", "sun": Color("e8f0ff"), "energy": 0.95, "top": Color("0a2142"), "mid": Color("17456b"), "low": Color("5c7488"), "cloud": Color("2a5478"), "lit": Color("e2ecff"), "shade": Color("5a6aa0"), "stars": 0.8, "ground": "deck", "gloss": 0.55, "wet": 0.34},
	"rooftop": {"haze": Vector3(24, 42, 0.66), "air": Color("ffdca4"), "warm": Vector3(1.07, 0.99, 0.86), "net": 0.42, "bloom": 0.0, "rim": Color("ffd98f"), "name": "松山天台", "sub": "燈塔清晨", "sun": Color("ffecc4"), "energy": 1.05, "top": Color("5a93c4"), "mid": Color("efcdb4"), "low": Color("ffdb96"), "cloud": Color("fff0d4"), "lit": Color("fff1d8"), "shade": Color("948fb8"), "stars": 0.0, "ground": "tiles", "gloss": 0.26, "wet": 0.0}}
static var now := "macau"                                  # the court that was built last; the hoop dresses for it
static func pano(id: String) -> Texture2D: return load("res://assets/env/pano_%s.jpg" % id)
var crowd_mat: ShaderMaterial
var live_mat: ShaderMaterial
var people: MeshInstance3D
var fine: ArrayMesh
var coarse: ArrayMesh
var crowd_ix: PackedInt32Array                             # the same points with fewer triangles
var beat := 0.0                                            # how loud the crowd is, 0..1
var clock := 0.0
var back: MeshInstance3D                                   # the fourth side (CR-033). Behind the match camera; on a narrow screen that one goes back through the wall, so from there it is not shown
const BACK_Z := 17.5
var show := 99.0                                          # seconds since the last fireworks over the lake
var party := true                                          # the switch for effects
var spots: Array = []                                      # heads of the crowd: a phone flashes there after a great play
var burning := {}                            # teams that are on fire: nobody sits down (Hype)

static func _mesh(path: String) -> Dictionary:
	var b := FileAccess.get_file_as_bytes(path); assert(b.slice(0, 4).get_string_from_ascii() == "STG2"); b = b.slice(8).decompress(b.decode_u32(4), FileAccess.COMPRESSION_GZIP)
	var n := b.decode_u32(0); var hd: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()); var o := 4 + n; var out := {}
	for k: String in hd.surfaces:
		var s: Dictionary = hd.surfaces[k]; var nv := int(s.nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o + int(s.v), o + int(s.v) + nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = b.slice(o + int(s.uv), o + int(s.uv) + nv * 8).to_vector2_array()
		var q := b.slice(o + int(s.c), o + int(s.c) + nv * 4); q.resize((nv + 1023) / 1024 * 4096); var im := Image.create_from_data(1024, (nv + 1023) / 1024, false, Image.FORMAT_RGBA8, q); im.convert(Image.FORMAT_RGBAF); a[Mesh.ARRAY_COLOR] = im.get_data().slice(0, nv * 16).to_color_array()          # the engine reads the bytes: a loop over every point is slow on a phone
		a[Mesh.ARRAY_INDEX] = b.slice(o + int(s.i), o + int(s.i) + int(s.ni) * 4).to_int32_array()
		if s.has("n"): a[Mesh.ARRAY_NORMAL] = b.slice(o + int(s.n), o + int(s.n) + nv * 12).to_vector3_array()
		if s.has("uv2"): a[Mesh.ARRAY_TEX_UV2] = b.slice(o + int(s.uv2), o + int(s.uv2) + nv * 8).to_vector2_array()
		var how := 0
		if s.has("x"): a[Mesh.ARRAY_CUSTOM0] = b.slice(o + int(s.x), o + int(s.x) + nv * 4 * int(s.xw)).to_float32_array(); how = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT if int(s.xw) == 4 else Mesh.ARRAY_CUSTOM_RGB_FLOAT) << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, how); out[k] = m
		if s.has("lo"): out[k + "_lo"] = b.slice(o + int(s.lo), o + int(s.lo) + int(s.nlo) * 4).to_int32_array()
	out["built"] = hd.get("built", [])
	out["spots"] = hd.get("spots", []).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]))
	return out
static func _sm(path: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % path)
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
func _inst(m: Mesh, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
static func chain() -> ImageTexture:                          # chain-link pattern, drawn once
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64: for x in 64:
		var d := minf(absf(fposmod(x + y, 64.0) - 32.0), absf(fposmod(x - y, 64.0) - 32.0)); im.set_pixel(x, y, Color(1, 1, 1, clampf(4.2 - d, 0.0, 1.0)))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func build(id := "macau") -> Stage:
	if not COURTS.has(id): id = "macau"
	var C: Dictionary = COURTS[id]; now = id
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = C.mid
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("7f86b5"); env.ambient_light_energy = 0.75; e.environment = env; if C.bloom > 0.0: e.add_to_group("air")          # by day it only washes the colours out
	env.glow_intensity = C.bloom; env.glow_strength = 1.0; env.glow_bloom = 0.0; env.glow_hdr_threshold = 0.86; env.glow_hdr_scale = 2.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 48, 0); sun.light_color = C.sun; sun.light_energy = 0.9 * C.energy; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 34; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.add_to_group("sun"); add_child(sun)
	var pl := PlaneMesh.new(); pl.size = Vector2(18, 14.4); var g := {"lit": C.lit, "shade": C.shade, "pano": pano(id), "grain": load("res://assets/env/grain.jpg")}
	var f := _inst(pl, _sm("ground", g.merged({"tex": load("res://assets/env/court_%s.jpg" % id), "gloss": C.gloss, "wet": C.wet}))); f.position = Vector3(0, 0, 4.2)
	var s := SphereMesh.new(); s.radius = 110; s.height = 220; s.radial_segments = 32; s.rings = 16; var sky := _inst(s, _sm("sky", {"top": C.top, "mid": C.mid, "low": C.low, "cloud": C.cloud, "stars": C.stars})); sky.position.y = -4.0; (sky.material_override as Material).render_priority = -10
	var m := _mesh("res://assets/env/%s.stg" % id)
	var walls := _sm("env", {"detail": load("res://assets/env/detail.png"), "air": C.air, "haze": C.haze, "lamps": float(C.stars > 0.0), "warm": C.get("warm", Vector3.ONE)}); _inst(m.solid, walls); back = _inst(m.back, walls); process_priority = 10          # after the camera has moved
	crowd_mat = _sm("crowd", {"folk": load("res://assets/env/folk.png"), "lit": C.lit, "shade": C.shade, "rim_col": C.rim}); live_mat = _sm("live"); spots = m.spots
	crowd_ix = m.get("crowd_lo", PackedInt32Array()); add_to_group("stage")
	for k: Array in [["crowd", crowd_mat], ["live", live_mat]]:
		if not m.has(k[0]): continue
		var q := _inst(m[k[0]], k[1])
		if k[0] == "live": q.custom_aabb = AABB(Vector3(-160, -5, -120), Vector3(320, 60, 160))
		else: people = q; fine = m.crowd
	if m.has("water"): _inst(m.water, _sm("water", {"pano": g.pano}))
	_inst(m.paving, _sm("ground", g.merged({"tex": load("res://assets/env/%s.jpg" % C.ground), "gloss": C.gloss * 0.6, "wet": C.wet, "calm": 0.8})))
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load("res://assets/env/%s_signs.png" % id); sg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; _inst(m.signs, sg)
	if m.has("fence"): var fe := StandardMaterial3D.new(); fe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fe.albedo_texture = chain(); fe.albedo_color.a = C.net; fe.vertex_color_use_as_albedo = true; fe.vertex_color_is_srgb = true; fe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fe.cull_mode = BaseMaterial3D.CULL_DISABLED; _inst(m.fence, fe)
	return self
## Below the standard level everybody is drawn with half of the triangles (CR-034, CR-035): at 560 lines nobody can tell. That mesh is only built on a device that needs it.
func simple(on: bool) -> void:
	if on and coarse == null and not crowd_ix.is_empty():
		var a := fine.surface_get_arrays(0); a[Mesh.ARRAY_INDEX] = crowd_ix; coarse = ArrayMesh.new(); coarse.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	if people: people.mesh = coarse if on and coarse != null else fine
func cheer(v: float) -> void: beat = maxf(beat, v)
## What happened on the court, for the people round it. A great moment by the lake is answered over the water.
func event(e: Dictionary) -> void:
	var v := 0.0
	match e.type:
		"BASKET": v = 1.0 if e.get("kind", 0) == PlayerSim.Act.DUNK or Hype.is_three(e) else 0.5
		"GAME_OVER": v = 1.0
		"CATCH": v = 0.75 if e.get("st", "") == "oop" else 0.0
		"BLOCK", "ANKLES": v = 0.8
		"DUNK", "MATCH_POINT": v = 0.9
		"STEAL": v = 0.35
		"ULT": v = 0.45
		"FIRE": v = 1.0; burning[e.team] = true
		"FIRE_END": burning.erase(e.team)
	if v > 0.0: cheer(v)
	if v >= 0.9 and party and show > 2.6: show = 0.0
func _process(dt: float) -> void:
	beat = maxf(beat * exp(-dt * 0.75), 0.0 if burning.is_empty() else 0.55); clock += dt; show += dt
	if crowd_mat == null: return
	var cam := get_viewport().get_camera_3d(); back.visible = cam != null and cam.global_position.z < BACK_Z
	crowd_mat.set_shader_parameter("beat", beat); crowd_mat.set_shader_parameter("idle", clock); live_mat.set_shader_parameter("now", clock); live_mat.set_shader_parameter("gust", beat); live_mat.set_shader_parameter("show", show)
