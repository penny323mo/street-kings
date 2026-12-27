class_name FbStage
extends Stage
## A football cage and the place round it (docs/26-FOOTBALL-PITCHES.md). It has the outside of Stage, so the picture levels, the pause and the replays treat it like a basketball court; assets are loaded only when a pitch is built.
## Measures come from FbPitch. The places are baked by tools/pipeline/fb_*.py into assets/fb.
const EDGE := 2.0                                         # the floor picture goes that far beyond the boards; the same number stands in tools/pipeline/fb_common.py
const DIR := "res://assets/fb/"
const PITCHES := {
	"areia": {"hour": ["黃昏", "dusk"],
		"haze": Vector3(20, 40, 0.85), "key": Vector3(0.86, 0.42, -0.28), "sun_at": Vector4(0.86, 0.42, -0.28, 1.0), "glow": Color("ffcf7a"),
		"bloom": 0.0, "rim": Color("ffae66"), "sun": Color("ffe2bd"), "energy": 1.0, "top": Color("4f7db8"), "mid": Color("e9b59a"), "low": Color("ffdca6"), "cloud": Color("ffe0c6"), "lit": Color("fff0d8"), "shade": Color("7d749c"), "stars": 0.0, "gloss": 0.16, "wet": 0.0, "worn": 1.0, "wire_k": 0.62,
		"steel": Color("2f5b49"), "rail": Color("d9a441"), "board_back": Color("4d6c80"), "wire": Color("2c5445"), "lid": Color("37463f"), "post": Color("f3efe4"), "band": Color("d8503c"), "foot": Color("8c8a80"), "stay": Color("c9c6ba"), "net": Color("f6f3e8"), "chalk": Color("f8f3e4")},
	"tapseac": {"hour": ["黃昏", "dusk"],
		"bloom": 0.0, "rim": Color("ffcf8a"), "sun": Color("ffe2bd"), "energy": 1.0, "top": Color("4f7db8"), "mid": Color("e9b59a"), "low": Color("ffdca6"), "cloud": Color("ffe0c6"), "lit": Color("fff0d8"), "shade": Color("7d749c"), "stars": 0.0, "gloss": 0.18, "wet": 0.0, "worn": 0.8, "wire_k": 0.62,
		"court": {"tex": "res://assets/env/court_macau.jpg", "rect": Rect2(-9.0, -26.0, 18.0, 14.4)},          # the basketball court of Stage lies right behind the far boards
		"steel": Color("2b5546"), "rail": Color("2f6a55"), "board_back": Color("a88a4c"), "wire": Color("2c5445"), "lid": Color("37463f"), "post": Color("f3efe4"), "band": Color("2c56a8"), "foot": Color("8c8a80"), "stay": Color("c9c6ba"), "net": Color("f6f3e8"), "chalk": Color("f8f3e4")},
	"southshore": {"hour": ["入夜", "nightfall"],
		"haze": Vector3(34, 95, 0.80), "key": Vector3(0.35, 0.80, 0.48), "sun_at": Vector4(0.74, 0.03, -0.67, 0.95), "glow": Color("ff9a5e"),          # "key" is the light of the masts, "sun_at" where the day went down
		"bloom": 0.0, "rim": Color("a9c4ff"), "sun": Color("eef0ff"), "energy": 1.0, "top": Color("101f4a"), "mid": Color("474c8c"), "low": Color("b57a92"), "cloud": Color("8a6a94"), "lit": Color("fbf8f4"), "shade": Color("76799f"), "stars": 0.5, "gloss": 0.20, "wet": 0.10, "worn": 0.35, "wire_k": 0.62,
		"steel": Color("2c6f56"), "rail": Color("e9ddc8"), "board_back": Color("24466e"), "wire": Color("2f6a58"), "lid": Color("37505a"), "post": Color("f3efe4"), "band": Color("d8503c"), "foot": Color("8c8a90"), "stay": Color("c9c6c4"), "net": Color("f6f3e8"), "chalk": Color("fbf8f0")},
	"taipa": {"hour": ["早晨", "morning"],
		"haze": Vector3(38, 120, 0.62), "key": Vector3(-0.60, 0.66, 0.565), "sun_at": Vector4(-0.60, 0.66, 0.565, 0.55), "glow": Color("fff3d0"),
		"bloom": 0.0, "rim": Color("e4f1ff"), "sun": Color("fff7e6"), "energy": 1.0, "top": Color("2f7bd0"), "mid": Color("8ec6ee"), "low": Color("def0f3"), "cloud": Color("ffffff"), "lit": Color("fffaf0"), "shade": Color("8492ba"), "stars": 0.0, "gloss": 0.10, "wet": 0.0, "worn": 0.7, "wire_k": 0.62,
		"steel": Color("2b5a45"), "rail": Color("e8dcc0"), "board_back": Color("7a3a3a"), "wire": Color("2b5342"), "lid": Color("37503f"), "post": Color("f3efe4"), "band": Color("2f7f9e"), "foot": Color("a09a90"), "stay": Color("c9c6ba"), "net": Color("f6f3e8"), "chalk": Color("fdfaf2")}}
static var here := "areia"                              # the pitch that was built last, as Stage.now for the courts
var pitch := "areia"
var cage: FbCage
var goals: Array[FbGoal] = []                             # left, right
var _ball := Vector3(0, 0.11, 0)
var _bv := Vector3.ZERO
var _fed := false
static func has(id: String) -> bool: return PITCHES.has(id)
## A pitch has the id of its place on the map, and the map alone knows its name (places.gd). Only the hour belongs to the pitch.
static func title(id: String, lang := "zh") -> String: return Places.by_id(id).name[int(lang != "zh")]
static func subtitle(id: String, lang := "zh") -> String: var i := int(lang != "zh"); return Places.by_id(id).area[i] + ["", ", "][i] + PITCHES[id].hour[i]
## The light of the place on the edge of a body, for players and people alike.
static func rim() -> Color: return PITCHES[here].rim
static func shader(f: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://fb/view/stage/%s.gdshader" % f)
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
static func tex(f: String) -> Texture2D: return load(DIR + f) if ResourceLoader.exists(DIR + f) else null

func build(id := "areia") -> FbStage:
	if not PITCHES.has(id): id = "areia"
	pitch = id; here = id; var C: Dictionary = PITCHES[id]; process_priority = 10; add_to_group("stage")
	_air(C); var pano: Texture2D = tex("pano_%s.jpg" % id); var base := {"lit": C.lit, "shade": C.shade}
	var pl := PlaneMesh.new(); pl.size = Vector2(FbPitch.HALF_L + EDGE, FbPitch.HALF_W + EDGE) * 2.0
	_inst(pl, shader("fb_floor", base.merged({"tex": tex("floor_%s.jpg" % id), "sunny": tex("sun_%s.jpg" % id), "grain": load("res://assets/env/grain.jpg"), "pano": pano, "gloss": C.gloss if pano else 0.0, "wet": C.wet, "worn": C.worn, "chalk": C.chalk,
		"field": Vector4(FbPitch.HALF_L, FbPitch.HALF_W, FbPitch.GOAL_W * 0.5, FbPitch.POST)})))
	cage = FbCage.new(); add_child(cage); cage.build(C, tex("boards_%s.jpg" % id), C)
	for s: float in [-1.0, 1.0]: var g := FbGoal.new(); add_child(g); goals.append(g.build(s, C, C))
	if FileAccess.file_exists(DIR + id + ".stg"): _place(id, C, base, pano)
	return self
func _air(C: Dictionary) -> void:
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = C.mid; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("7f86b5"); env.ambient_light_energy = 0.75; e.environment = env
	if C.bloom > 0.0: e.add_to_group("air"); env.glow_intensity = C.bloom; env.glow_strength = 1.0; env.glow_bloom = 0.0; env.glow_hdr_threshold = 0.86; env.glow_hdr_scale = 2.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	add_child(e); var sun := DirectionalLight3D.new(); sun.basis = Basis.looking_at(-_key(C)); sun.light_color = C.sun; sun.light_energy = 0.9 * C.energy; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 34; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.add_to_group("sun"); add_child(sun)
	var s := SphereMesh.new(); s.radius = 110; s.height = 220; s.radial_segments = 12; s.rings = 6; var look := {"cloud": C.cloud, "stars": C.stars}; var sky := _inst(s, shader("fb_sky", look.merged(_haze(C))) if C.has("haze") else _sm("sky", look.merged({"top": C.top, "mid": C.mid, "low": C.low}))); sky.position.y = -4.0; (sky.material_override as Material).render_priority = -10
## Where the light comes from: behind the right shoulder of the match camera as on the basketball courts, or the place's own sun. The generators read it here for the baked colours and the painted shadows (key() in fb_common.py): after a change build the floor and the place again.
static func _key(C: Dictionary) -> Vector3: var k: Vector3 = C.get("key", Vector3(0.585, 0.616, 0.527)); return k.normalized()
## What fb_air.gdshaderinc wants to know. A pitch without "haze" is drawn with the shaders of the basketball courts and has only the air that was baked into its colours.
static func _haze(C: Dictionary) -> Dictionary:
	var a: Vector4 = C.get("sun_at", Vector4(0, 1, 0, 0)); var d := Vector3(a.x, a.y, a.z).normalized()
	return {"top": C.top, "mid": C.mid, "low": C.low, "glow": C.get("glow", C.low), "sun_at": Vector4(d.x, d.y, d.z, a.w), "haze": C.get("haze", Vector3(30, 60, 0)), "lamps": float(C.stars > 0.0), "warm": C.get("warm", Vector3.ONE)}
func _place(id: String, C: Dictionary, base: Dictionary, pano: Texture2D) -> void:
	var m := _mesh(DIR + id + ".stg"); var thick := C.has("haze"); var walls := shader("fb_env", {"detail": tex("detail.png")}.merged(_haze(C))) if thick else _sm("env", {"detail": tex("detail.png")}); _inst(m.solid, walls); if m.has("back"): back = _inst(m.back, walls)
	var folk := {"folk": load("res://assets/env/folk.png"), "lit": C.lit, "shade": C.shade, "rim_col": C.rim}; crowd_mat = shader("fb_crowd", folk.merged(_haze(C)).merged({"key": _key(C)})) if thick else _sm("crowd", folk); live_mat = _sm("live"); spots = m.spots; crowd_ix = m.get("crowd_lo", PackedInt32Array())
	if m.has("crowd"): people = _inst(m.crowd, crowd_mat); fine = m.crowd
	if m.has("live"): var l := _inst(m.live, live_mat); l.custom_aabb = AABB(Vector3(-160, -5, -120), Vector3(320, 60, 240))
	if m.has("water"): _inst(m.water, shader("fb_water", _haze(C)) if thick else _sm("water", {"pano": pano}))
	if m.has("halo"): var h := _inst(m.halo, shader("fb_halo")); h.custom_aabb = AABB(Vector3(-160, -5, -160), Vector3(320, 60, 240)); (h.material_override as Material).render_priority = 1          # after the wire, whose edges are see-through as well
	if m.has("signs") and thick: _inst(m.signs, shader("fb_sign", {"art": tex(id + "_signs.jpg")}.merged(_haze(C))))
	elif m.has("signs"): var sg := StandardMaterial3D.new(); sg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sg.albedo_texture = tex(id + "_signs.jpg"); _inst(m.signs, sg); flat = [sg]
	if C.has("court"):
		var k: Rect2 = C.court.rect; var p := PlaneMesh.new(); p.size = k.size; _inst(p, _sm("ground", {"lit": C.lit, "shade": C.shade, "pano": pano, "grain": load("res://assets/env/grain.jpg"), "tex": load(C.court.tex), "gloss": 0.0, "wet": 0.0})).position = Vector3(k.get_center().x, -0.01, k.get_center().y)
	if m.has("wire"): _inst(m.wire, shader("fb_wire", {"strength": 1.0}))
## Where the ball is and how fast it flies: call it every frame of the picture, also in slow motion and in replays.
func ball_at(pos: Vector3, vel: Vector3) -> void: _ball = pos; _bv = vel; _fed = true
## What happened in the match. Reads the place from "at" (or "pos") and the speed from "v"; without a place it takes where the ball is.
func event(e: Dictionary) -> void:
	var at: Vector3 = _where(e); var v := float(e.get("v", _bv.length())); var up := 0.0; var g: FbGoal = goals[0] if at.x < 0.0 else goals[1]
	match e.get("type", ""):
		"WALL": cage.strike(at, v)
		"POST", "BAR": cage.strike(at, v, "post"); g.jolt(v); up = 0.7
		"NET": if absf(at.x) > FbPitch.HALF_L - 0.2: g.hit(at, v, _bv)
		"GOAL": up = 1.0
		"GAME_OVER", "TIME_UP": up = 1.0
		"GOLDEN", "NUTMEG": up = 0.85
		"SHOT": up = 0.30
		"BLOCK", "BEAT": up = 0.5
		"SKILL", "STEAL", "INTERCEPT", "SLIDE": up = 0.3
		"ULT": up = 0.45
	if up > 0.0: cheer(up)
	if up >= 0.9 and party and show > 2.6: show = 0.0
func _where(e: Dictionary) -> Vector3:
	var p: Variant = e.get("at", e.get("pos", null)); if p is Vector3: return p
	if p is Vector2: return Vector3(p.x, _ball.y, p.y)
	return _ball
func _process(dt: float) -> void:
	beat = maxf(beat * exp(-dt * 0.75), 0.0 if burning.is_empty() else 0.55); clock += dt; show += dt; var cam := get_viewport().get_camera_3d()
	dim(); if cage: cage.step(dt, cam)
	if _fed: for g in goals: g.step(_ball, _bv, dt)
	if back: back.visible = cam != null and cam.global_position.z < BACK_Z
	if crowd_mat: crowd_mat.set_shader_parameter("beat", beat); crowd_mat.set_shader_parameter("idle", clock)
	if live_mat: live_mat.set_shader_parameter("now", clock); live_mat.set_shader_parameter("gust", beat); live_mat.set_shader_parameter("show", show)
