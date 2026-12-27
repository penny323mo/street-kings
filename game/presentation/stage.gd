class_name Stage
extends Node3D
## Court surface, light and the baked surroundings of one court (tools/pipeline/env.py).
const COURTS := {
	"macau": {"haze": Vector3(34, 45, 0.30), "air": Color("f3c49c"), "net": 0.42, "bloom": 0.0, "rim": Color("ffcf8a"), "name": "塔石球場", "sub": "荷蘭園黃昏", "sun": Color("ffe2bd"), "energy": 1.0, "top": Color("4f7db8"), "mid": Color("e9b59a"), "low": Color("ffdca6"), "cloud": Color("ffe0c6"), "lit": Color("fff0d8"), "shade": Color("7d749c"), "stars": 0.0, "ground": "paving", "gloss": 0.30, "wet": 0.0},
	"harbor": {"haze": Vector3(30, 60, 0.5), "air": Color("2b5f86"), "net": 0.38, "bloom": 0.90, "rim": Color("7fd0ff"), "name": "西灣湖波地", "sub": "湖畔夜場", "sun": Color("e8f0ff"), "energy": 0.95, "top": Color("0a2142"), "mid": Color("17456b"), "low": Color("5c7488"), "cloud": Color("2a5478"), "lit": Color("e2ecff"), "shade": Color("5a6aa0"), "stars": 0.8, "ground": "deck", "gloss": 0.55, "wet": 0.34},
	"kuniam": {"haze": Vector3(36, 70, 0.34), "air": Color("cfe4f0"), "net": 0.40, "bloom": 0.0, "rim": Color("fff2d6"), "sea": Color("3f8a92"), "name": "觀音像海濱球場", "sub": "新口岸晴天", "sun": Color("fff8ea"), "energy": 1.08, "top": Color("2f86d6"), "mid": Color("9fd0ee"), "low": Color("e6f3f2"), "cloud": Color("ffffff"), "lit": Color("fffaf0"), "shade": Color("8f9dbd"), "stars": 0.0, "ground": "pavers", "gloss": 0.26, "wet": 0.0},
	"rooftop": {"haze": Vector3(24, 42, 0.66), "air": Color("ffdca4"), "warm": Vector3(1.07, 0.99, 0.86), "net": 0.42, "bloom": 0.0, "rim": Color("ffd98f"), "name": "松山天台", "sub": "燈塔清晨", "sun": Color("ffecc4"), "energy": 1.05, "top": Color("5a93c4"), "mid": Color("efcdb4"), "low": Color("ffdb96"), "cloud": Color("fff0d4"), "lit": Color("fff1d8"), "shade": Color("948fb8"), "stars": 0.0, "ground": "tiles", "gloss": 0.26, "wet": 0.0},
	"coloane": {"haze": Vector3(34, 80, 0.36), "air": Color("b4bfcb"), "net": 0.36, "bloom": 0.0, "rim": Color("ffe0ae"), "sea": Color("74897f"), "name": "路環市政球場", "sub": "漁村雨後", "sun": Color("ffe9c8"), "energy": 1.05, "top": Color("55667f"), "mid": Color("8f9bab"), "low": Color("f0d9b4"), "cloud": Color("c3c5cc"), "lit": Color("fff0d6"), "shade": Color("858ca6"), "stars": 0.0, "ground": "bricks", "gloss": 0.70, "wet": 0.24, "flare": 0.0}}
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
var dark := Fx.CALM
var flat: Array[StandardMaterial3D] = []      # signs and fence: plain materials, they are told by hand when the place goes dark (CR-140)
var burning := {}                            # teams that are on fire, and whose moment that is: nobody sits down (Hype)
var foe := 0.0                                            # 1: the others are glad (CR-190)
var want := 0.0

static func _mesh(path: String) -> Dictionary: return Stg.open(path)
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
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 48, 0); sun.light_color = C.sun; sun.light_energy = 0.9 * C.energy; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 34; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.add_to_group("sun"); sun.layers = 0xFFFFF; add_child(sun)          # a camera that does not see the layer of a light has no light: the close-up of a basket was in the dark
	var pl := PlaneMesh.new(); pl.size = Vector2(18, 14.4); var g := {"lit": C.lit, "shade": C.shade, "pano": pano(id), "grain": load("res://assets/env/grain.jpg")}
	var f := _inst(pl, _sm("ground", g.merged({"tex": load("res://assets/env/court_%s.jpg" % id), "gloss": C.gloss, "wet": C.wet, "flare": C.get("flare", 1.0)}))); f.position = Vector3(0, 0, 4.2)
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
	if m.has("water"): _inst(m.water, _sm("water", {"pano": g.pano} if not C.has("sea") else {"pano": g.pano, "deep": C.sea, "day": 1.0}))
	_inst(m.paving, _sm("ground", g.merged({"tex": load("res://assets/env/%s.jpg" % C.ground), "gloss": C.gloss * 0.6, "wet": C.wet, "calm": 0.8, "flare": C.get("flare", 1.0)})))
	var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = load("res://assets/env/%s_signs.png" % id); sg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; _inst(m.signs, sg); flat = [sg]
	if m.has("fence"): var fe := StandardMaterial3D.new(); fe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fe.albedo_texture = chain(); fe.albedo_color.a = C.net; fe.vertex_color_use_as_albedo = true; fe.vertex_color_is_srgb = true; fe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fe.cull_mode = BaseMaterial3D.CULL_DISABLED; _inst(m.fence, fe); flat.append(fe)
	return self
## Below the standard level everybody is drawn with half of the triangles (CR-034, CR-035): at 560 lines nobody can tell. That mesh is only built on a device that needs it.
func simple(on: bool) -> void:
	if on and coarse == null and not crowd_ix.is_empty():
		var a := fine.surface_get_arrays(0); a[Mesh.ARRAY_INDEX] = crowd_ix; coarse = ArrayMesh.new(); coarse.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Stg.FLAGS_PEOPLE)
	if people: people.mesh = coarse if on and coarse != null else fine
## side 1: it is the others who are glad (CR-190); -1: seen once more, nobody changes his mind. What is louder than the last thing says whose moment it is.
func cheer(v: float, side := 0) -> void:
	if side >= 0 and v >= beat: want = float(side); if beat < 0.2: foe = want
	beat = maxf(beat, v)
## Whose moment it is. Only points and the match divide the people round a court: a block or a man on the floor is a good thing to see, whoever does it. me: somebody plays for side 0.
static func whose(e: Dictionary, sim: RefCounted, me: bool) -> int:
	if not me: return 0
	match e.type:
		"BASKET", "GOAL", "FIRE": return int(e.team == 1)
		"MATCH_POINT": return int(e.team == 1 and not e.both)
		"DUNK": return int(sim.players[e.who].team == 1)
		"GAME_OVER": return int(e.get("winner", 0) == 1)
	return 0
## The people for one frame.
func _people(dt: float) -> void:
	if not burning.is_empty() and beat <= 0.56: want = float(burning.values().min())
	foe = move_toward(foe, want, dt * 6.0); if crowd_mat: crowd_mat.set_shader_parameter("beat", beat); crowd_mat.set_shader_parameter("idle", clock); crowd_mat.set_shader_parameter("foe", foe)
var close_ := SoClose.new()
## What happened on the court, for the people round it. A great moment by the lake is answered over the water.
func event(e: Dictionary, side := 0) -> void:
	var v := 0.60 if close_.hear(e) else 0.0
	match e.type:
		"BASKET": v = (0.9 if e.gold else 0.3) if e.has("contest") else 1.0 if e.get("kind", 0) == PlayerSim.Act.DUNK or Hype.is_three(e) else 0.5
		"GAME_OVER", "SHOOTOUT": v = 1.0
		"CATCH": v = 0.75 if e.get("st", "") == "oop" else 0.0
		"BLOCK", "ANKLES": v = 0.8
		"DUNK", "MATCH_POINT": v = 0.9
		"STEAL", "FOOLED": v = 0.35
		"ULT": v = 0.45
		"FIRE": v = 1.0; burning[e.team] = side
		"FIRE_END": burning.erase(e.team)
	if v > 0.0: cheer(v, side)
	if v >= 0.9 and side == 0 and party and show > 2.6: show = 0.0
func dim() -> void:
	if Fx.dark == dark: return
	dark = Fx.dark; for f in flat: f.albedo_color = Color(lerpf(1.0, dark.x, dark.w), lerpf(1.0, dark.y, dark.w), lerpf(1.0, dark.z, dark.w), f.albedo_color.a)
func _process(dt: float) -> void:
	beat = maxf(beat * exp(-dt * 0.75), 0.0 if burning.is_empty() else 0.55); clock += dt; show += dt
	if crowd_mat == null: return
	dim()
	var cam := get_viewport().get_camera_3d(); back.visible = cam != null and cam.global_position.z < BACK_Z
	_people(dt); live_mat.set_shader_parameter("now", clock); live_mat.set_shader_parameter("gust", beat); live_mat.set_shader_parameter("show", show)
