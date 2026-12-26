class_name Folk
## The neighbours one can talk to. No body is made for them alone: the four of Tap Seac (folk.stg, tools/pipeline/world_folk.py) stand elsewhere with another face, other colours, another shirt and another height, and round a basketball court one of the crowd steps out of it and gets a name.
## grounds.json says who: folk {name: {at: [x, z, which way he looks when nobody is near], body: one of the four | crowd: number in the crowd of the match, and for a body face (number in folk.png), print, hair, top, leg, shoe, tall, wide}}
const FILE := "res://assets/world/folk.stg"
const CELL := Vector2(144.0 / 1536.0, 144.0 / 768.0)          # one face in folk.png, ten in a row, two for everybody; below 0.75 the prints
const SHIRT := 192.0 / 1536.0
const NEAR := 3.6                          # m: he turns to whoever comes so close
const SEEN := 5.5                          # and looks at him from here on
const TURN := 1.3                          # rad: so far go head and shoulders without the feet
const SITS := 1.85                         # who sits talks to nobody further round behind him than this
const STRIDE := 0.32                       # s one foot is off the ground when he turns round where he stands,
const WIDE := 0.75                         # rad it turns meanwhile, and no further from the other one than that
const SLACK := 0.20                        # rad his feet may point past whom he looks at: head and shoulders do the rest
const AFTER := 0.16                        # s the feet wait: the head goes first, then the shoulders
const LIFT := 0.055                        # m
const MOUTH := 0.075                       # s for each letter
static var _kit := {}
static func kit() -> Dictionary:
	if _kit.is_empty(): _kit = Stg.open(FILE)
	return _kit
static func _key(c: Array) -> int: return int(c[0]) << 16 | int(c[1]) << 8 | int(c[2])
## One of the four in other clothes; with an empty table as he is at Tap Seac. n: a number of his own, so that no two breathe together.
static func dress(body: String, q: Dictionary, n: int) -> ArrayMesh:
	return wear(kit()[body], kit().head.cloth[body], q, n, body == "uncle")
## was: what of the body has which colour (world_folk.py cloth()). limbs: he walks and keeps the numbers for it (passers.gd).
static func wear(body: ArrayMesh, was: Dictionary, q: Dictionary, n: int, sits := false, limbs := false) -> ArrayMesh:
	var a := body.surface_get_arrays(0); var to := {}; var face: int = q.get("face", was.face); var look := {"skin": kit().head.skins[face]}
	for k: String in ["skin", "hair", "top", "leg", "shoe"]: if was.has(k) and (q.has(k) or k == "skin"): to[_key(was[k])] = Color(str(q.get(k, look.get(k, ""))))
	if was.has("collar") and q.has("top"): to[_key(was.collar)] = Color(str(q.top)) * 1.1
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var uv := PackedVector2Array(); uv.resize(v.size()); var size := Vector3(q.get("wide", 1.0), q.get("tall", 1.0), q.get("wide", 1.0)); var sit := float(sits)
	var other := Vector2((face * 2 % 10) - (int(was.face) * 2 % 10), face / 5 - int(was.face) / 5) * CELL; var shirt := Vector2((int(q.get("print", was.print)) - int(was.print)) * SHIRT, 0.0); var id := fposmod(n * 0.618, 1.0) * 0.999 + sit; var e := 0.4 + 0.02 * (n % 7)
	for i in v.size():
		var k := c[i].to_rgba32() >> 8; if to.has(k): var d: Color = to[k]; d.a = c[i].a; c[i] = d
		if u[i].y > 0.75: u[i] += shirt
		elif u[i].x < 0.96 or u[i].y > 0.02: u[i] += other
		v[i] *= size; uv[i] = Vector2(id, floorf(clampf(v[i].y, 0.0, 2.0) * 64.0) + e)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV2] = u; a[Mesh.ARRAY_TEX_UV] = uv; if not limbs: a[Mesh.ARRAY_CUSTOM0] = null
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); return m
## The number that is written on the i-th of a crowd (env.py crowd()).
static func number(i: int) -> int: return roundi(fposmod(i * 0.618, 1.0) * 0.999 * 10000.0)
## Which triangles of a crowd belong to these, and what is left of it. want: number() -> name
static func sort(a: Array, ix: PackedInt32Array, want: Dictionary) -> Dictionary:
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var out := {"": PackedInt32Array()}; for k: String in want.values(): out[k] = PackedInt32Array()
	var i := 0; var last := -1; var from := 0; var now := ""          # everybody's triangles lie side by side: runs are copied, not single ones
	while i < ix.size():
		var w := ix[i]; if w != last: last = w; var k: String = want.get(roundi(fposmod(uv[w].x, 1.0) * 10000.0), ""); if k != now: out[now].append_array(ix.slice(from, i)); from = i; now = k
		i += 3
	out[now].append_array(ix.slice(from, i)); return out
## One of a crowd by himself: his feet at the origin, his face towards +z.
static func alone(a: Array, ix: PackedInt32Array, feet: Vector3) -> ArrayMesh:
	var b := WorldLod.cut(a, ix).surface_get_arrays(0); var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = b[Mesh.ARRAY_NORMAL]; var u: PackedVector2Array = b[Mesh.ARRAY_TEX_UV2]; var f := Vector3.ZERO
	for i in v.size(): if u[i].y < 0.75 and (u[i].x < 0.96 or u[i].y > 0.02): f += n[i]          # the skin of his face
	var t := Transform3D(Basis(Vector3.UP, -atan2(f.x, f.z)), Vector3.ZERO); b[Mesh.ARRAY_VERTEX] = t * (Transform3D(Basis.IDENTITY, -feet) * v); b[Mesh.ARRAY_NORMAL] = t * n; b[Mesh.ARRAY_CUSTOM0] = null
	var w: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]; for i in w.size(): w[i].y = floorf(w[i].y) + minf(w[i].y - floorf(w[i].y), 0.5)          # who has a name does not shout by himself: the way there is gone
	b[Mesh.ARRAY_TEX_UV] = w; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); return m
## Head and shoulders turn about his spine, the light stays where it is however he stands, and his mouth moves: the shader of the people of the walk with a few lines more.
static var _skins := {}                    # code of the people of a place -> the same with these lines
const LINES := [["uniform float beat = 0.0;", "uniform vec4 look = vec4(0.0, 1.3, 0.0, 0.0);          // how far he looks round, how high his shoulders are, where his spine is\nuniform vec4 feet = vec4(0.0);          // how far each foot points past the body, left and right, and how high it is off the ground\nuniform float hip = 0.9;\nuniform float say = 0.0;\nuniform float beat = 0.0;"],
	["VERTEX = v; ", "float z_ = 0.012 + 0.05 * smoothstep(0.12, 0.45, v.y), s_ = smoothstep(-z_, z_, v.x), d_ = 1.0 - smoothstep(0.10, hip, v.y), b_ = mix(feet.y, feet.x, s_) * d_; mat2 q_ = mat2(vec2(cos(b_), -sin(b_)), vec2(sin(b_), cos(b_))); v.xz = q_ * v.xz; v.y += mix(feet.w, feet.z, s_) * d_; float a_ = look.x * (0.35 * smoothstep(look.y - 0.42, look.y - 0.04, v.y) + 0.65 * smoothstep(look.y, look.y + 0.10, v.y)); mat2 r_ = mat2(vec2(cos(a_), -sin(a_)), vec2(sin(a_), cos(a_))); v.xz = r_ * (v.xz - look.zw) + look.zw; VERTEX = v; "],
	["nrm = NORMAL; open_ = step(0.45, max(up, lone));", "NORMAL.xz = r_ * (q_ * NORMAL.xz); nrm = normalize(mat3(MODEL_MATRIX) * NORMAL); open_ = say;"]]
static func skin(people: ShaderMaterial) -> ShaderMaterial:
	var code := people.shader.code
	if not _skins.has(code):
		var s := Shader.new(); _skins[code] = s; s.code = code
		for q: Array in LINES: assert(s.code.count(q[0]) == 1, q[0]); s.code = s.code.replace(q[0], q[1])
	var m := people.duplicate() as ShaderMaterial; m.shader = _skins[code]; return m
## Sets somebody down: what is drawn, how high his eyes are, and that he is in the list of those one can talk to.
static func stand(scene: StreetScene, k: String, m: ArrayMesh, at: Array, sits := false) -> void:
	var i := scene._add(m, skin(scene.people)); var b := m.get_aabb(); var mat := i.material_override as ShaderMaterial; i.position = Vector3(at[0], 0, at[1]); i.rotation.y = at[2]; var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var spine := Vector2.ZERO; var n := 0
	for p in v: if p.y > b.end.y - 0.22: spine += Vector2(p.x, p.z); n += 1
	scene.lod.add(i, AABB(i.position + Vector3(-0.45, 0, -0.45), Vector3(0.9, b.end.y + 0.1, 0.9)), WorldLod.people(m, [0.45, 0.2]), scene.FOLK, false, scene.FACE); scene.skins.append(mat); mat.set_shader_parameter("hip", b.end.y * 0.52)
	scene.locals[k] = {"node": i, "p": Vector2(at[0], at[1]), "home": float(at[2]), "yaw": float(at[2]), "turn": 0.0, "sit": sits, "eye": b.end.y - 0.14, "mat": mat, "arm": b.end.y - 0.37, "feet": [float(at[2]), float(at[2])], "hop": -1, "hop_t": 0.0, "hop_a": 0.0, "hop_b": 0.0, "wait": 0.0, "spine": spine / maxi(n, 1)}
## Which way he looks: feet and head.
static func looks(l: Dictionary) -> float: return wrapf(float(l.yaw) + float(l.get("turn", 0.0)), -PI, PI)
static func sees(l: Dictionary, p: Vector2) -> bool: return not l.get("sit", false) or absf(wrapf(Court.yaw(p - (l.p as Vector2)) - float(l.yaw), -PI, PI)) < SITS
## How high a foot is, 0 left, 1 right.
static func up(l: Dictionary, k: int) -> float: return LIFT * sin(PI * clampf(l.hop_t, 0.0, 1.0)) if l.hop == k else 0.0
## Round to where he wants to look, one foot after the other: a foot turns only while it is off the ground, and the body stands between the two.
static func _turn(l: Dictionary, goal: float, dt: float) -> void:
	var F: Array = l.feet; if l.sit: return
	if l.hop >= 0:
		l.hop_t += dt / STRIDE; F[l.hop] = lerp_angle(l.hop_a, l.hop_b, smoothstep(0.08, 0.92, l.hop_t))
		if l.hop_t >= 1.0: l.hop = -1
	if l.hop < 0:
		var half := wrapf(F[1] - F[0], -PI, PI) * 0.5; var d := wrapf(goal - F[0] - half, -PI, PI); var e := [d + half, d - half]; var k := 0 if absf(e[0]) > absf(e[1]) + 0.02 or absf(e[0] - e[1]) <= 0.02 and e[0] > 0.0 else 1          # the foot on the side he turns to goes first
		l.wait = l.wait + dt if absf(e[k]) > SLACK else 0.0
		if l.wait > AFTER: var apart := wrapf(F[1 - k] - F[k], -PI, PI); l.hop = k; l.hop_t = 0.0; l.hop_a = F[k]; l.hop_b = F[k] + clampf(e[k], apart - WIDE, apart + WIDE)
	l.yaw = lerp_angle(l.yaw, F[0] + wrapf(F[1] - F[0], -PI, PI) * 0.5, 1.0 - exp(-dt * 9.0))
## Every frame: he turns to whoever comes close, the head first, then the shoulders, then the feet; clock is the breath of everybody round here.
static func step(l: Dictionary, dt: float, who: Vector2, clock: float, says: bool) -> void:
	var to := who - (l.p as Vector2); var far := to.length(); var goal: float = Court.yaw(to) if far < NEAR and not l.sit else l.home; _turn(l, goal, dt); (l.node as Node3D).rotation.y = l.yaw
	var side := wrapf(Court.yaw(to) - float(l.yaw), -PI, PI); l.turn = lerpf(l.turn, clampf(side, -TURN, TURN) if far < SEEN and absf(side) < 2.4 else 0.0, 1.0 - exp(-dt * 5.0)); var s: Vector2 = l.spine
	var m: ShaderMaterial = l.mat; m.set_shader_parameter("look", Vector4(l.turn, l.arm, s.x, s.y)); m.set_shader_parameter("feet", Vector4(wrapf(l.feet[0] - l.yaw, -PI, PI), wrapf(l.feet[1] - l.yaw, -PI, PI), up(l, 0), up(l, 1))); m.set_shader_parameter("idle", clock); m.set_shader_parameter("say", float(says and sin(clock * 13.0) + 0.6 * sin(clock * 7.3) > 0.25))
