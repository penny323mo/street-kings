class_name Peep
extends RefCounted
## What covers him gives way (CR-073, EASE-07). The camera is in no wall and in no trunk, but on its way round a trunk, or above the awning of a shop, something can still lie between it and him. A hole opens round him then in all that is nearer to the lens than he is, in a pattern of dots, and closes when he is free again. The camera does not move for it.
## Whether he is covered is found out with the triangles that are drawn: three rays to his chest in one picture, two to his head in the next. He is covered when most of either lies behind something; a thin post he runs past covers less. So nothing has to be listed, and whatever is built later gives way as well.
## People who stand about give way in the same manner, but not while he talks to them. Whoever is right before the lens is not drawn anyway (thin.gd).
## Only a walk has this: the shaders of the match, word for word, with one line more, and even here only while the hole is open: a shader that can leave out dots costs a phone more than one that cannot. The places throw no shadow and have no ink line, so nothing dark stays behind; the hoop throws one, and there the hole counts for the lens only.
const TIME := 0.15                         # s to open and to close
const RAYS := [[Vector2(-0.16, 1.2), Vector2(0.0, 1.2), Vector2(0.16, 1.2)], [Vector2(-0.10, 1.55), Vector2(0.10, 1.55)]]          # m: beside his middle, and how high: higher than troughs and boards, behind which one still sees him
const KINDS := ["env.gdshader", "fb_env.gdshader", "live.gdshader", "prop.gdshader"]
const STILL := [0, 1, 2, 3, 9]             # what live.gdshader leaves about where its points say: trees, cloth, lanterns, flags. Cars, birds and leaves are somewhere else
const NEAR := 9.0                          # m from him: what is further off cannot be between him and the lens
const MIDDLE := 0.95                       # m: the middle of the hole over his feet
const HALF := Vector2(0.75, 1.25)          # m: half as wide and half as high as it is where he stands
const EDGE := 0.75                         # from this share of it on the dots begin
const CLOSE := 4.5                         # so many times as big for what is right before the lens
const SPAN := Vector2(0.10, 0.42)          # that is, nearer than this share of the way to him, and from the second on no longer
const BEFORE := 0.20                       # m: what is not at least so much nearer than he is stays: the wall he leans on
const FLOOR := 0.12                        # m: and so does the ground
const RULE := """
uniform vec3 peep_lens;
uniform vec3 peep_him;
uniform float peep_open = 0.0;
float peep(vec3 w) {
	vec3 a = w - peep_lens, to = peep_him - peep_lens; float l = max(length(to), 0.1); vec3 n = to / l; float t = dot(a, n) / l; if (t > 1.0 - BEFORE / l || w.y < FLOOR) return 0.0;
	vec3 q = a / max(t, 0.02) - to, side = normalize(vec3(-n.z, 0.0001, n.x));
	return peep_open * (1.0 - smoothstep(EDGE, 1.0, length(vec2(dot(q, side) / HALF_X, dot(q, cross(side, n)) / HALF_Y)) / mix(CLOSE, 1.0, smoothstep(SPAN_X, SPAN_Y, t))));
}
"""
const LINE := "if (distance(CAMERA_POSITION_WORLD, peep_lens) < 0.5 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < peep((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) discard;"
static var made := {}                      # path of a shader -> the same with the hole
var mats: Array[ShaderMaterial] = []
var plain: Array[Shader] = []
var things: Array = []                     # [TriangleMesh, from the world into it, where it is]
var about: Array = []                      # those of them that are near him
var folk: Array = []                       # [x, z] of everybody who stands about
var beside: Array = []                     # those of them that are near him
var skins: Array[ShaderMaterial] = []      # what they are painted with: Thin has put the hole into it already
var told := false                          # they know that it is open
var from_ := Vector2.INF                   # where he stood when they were picked
var shut := [false, false]                 # his chest and his head, when last looked at
var turn := 0
var open := 0.0
var lens := Vector3.ZERO
var him := Vector3.ZERO
var warm := 3                              # pictures yet that are drawn with the hole there but shut: its shaders are made while the place opens, not when he first walks behind a tree
func gather(place: Node) -> void:
	for n: Node in place.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D; var m := g.material_override as ShaderMaterial; if m == null or not g.visible: continue          # not the pieces for the distance, which are the same once more
		var i := mats.find(m); var k := (plain[i] if i >= 0 else m.shader).resource_path; if not k.get_file() in KINDS: continue
		if i < 0: _add(m, k)
		var one := g as MeshInstance3D; var many := (g as MultiMeshInstance3D).multimesh if g is MultiMeshInstance3D else null; var mesh: Mesh = one.mesh if one != null else many.mesh if many != null else null; if mesh == null: continue
		var t: TriangleMesh = _still(mesh) if k.ends_with("live.gdshader") else mesh.generate_triangle_mesh(); if t == null: continue
		for j in 1 if many == null else many.instance_count: var x := g.global_transform if many == null else g.global_transform * many.get_instance_transform(j); things.append([t, x.affine_inverse(), x * mesh.get_aabb()])
func _add(m: ShaderMaterial, k: String) -> void:
	if not made.has(k):
		var s := Shader.new(); s.code = m.shader.code.replace('#include "', '#include "' + k.get_base_dir() + "/").replace("void fragment() {", rule() + "void fragment() {\n\t" + LINE + "\n"); assert(LINE in s.code); made[k] = s
	mats.append(m); plain.append(m.shader); m.shader = made[k]
## The numbers of this file in the words of the shader.
static func rule() -> String:
	var s := RULE; var N := {"BEFORE": BEFORE, "FLOOR": FLOOR, "EDGE": EDGE, "HALF_X": HALF.x, "HALF_Y": HALF.y, "CLOSE": CLOSE, "SPAN_X": SPAN.x, "SPAN_Y": SPAN.y}
	for k: String in N: s = s.replace(k, "%.4f" % N[k])
	return s
static func _still(m: Mesh) -> TriangleMesh:
	var out := PackedVector3Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in range(0, ix.size(), 3): if floori(uv[ix[j]].y + 0.001) in STILL: out.append(v[ix[j]]); out.append(v[ix[j + 1]]); out.append(v[ix[j + 2]])
	var t := TriangleMesh.new(); return t if out.size() > 0 and t.create_from_faces(out) else null
## Where the line from a to b meets somebody, 0..1 of the way, or -1: a body is BODY.x round and BODY.y high.
const BODY := Vector2(0.20, 1.72)
func _meets(a: Vector3, b: Vector3, q: Vector2) -> float:
	var f := Vector2(a.x, a.z); var d := Vector2(b.x, b.z) - f; var l := maxf(d.length(), 0.01); var u := (q - f).dot(d) / (l * l); var v := Thin.at(l)
	return u if u < 1.0 - BEFORE / l and u * l > (v.x + v.y) * 0.5 and (f + d * u).distance_to(q) < BODY.x and lerpf(a.y, b.y, u) < BODY.y else -1.0
## Does anything lie between the two points?
func between(a: Vector3, b: Vector3) -> bool:
	for q: Vector2 in beside: if _meets(a, b, q) > 0.0: return true
	for q: Array in about: if not (q[0] as TriangleMesh).intersect_segment(q[1] * a, q[1] * b).is_empty(): return true
	return false
## The same as in the shader: 0..1 of what is drawn at w is gone.
func gone(w: Vector3) -> float:
	var a := w - lens; var to := him - lens; var l := maxf(to.length(), 0.1); var n := to / l; var t := a.dot(n) / l; if t > 1.0 - BEFORE / l or w.y < FLOOR: return 0.0
	var q := a / maxf(t, 0.02) - to; var side := Vector3(-n.z, 0.0001, n.x).normalized(); return open * (1.0 - smoothstep(EDGE, 1.0, Vector2(q.dot(side) / HALF.x, q.dot(side.cross(n)) / HALF.y).length() / lerpf(CLOSE, 1.0, smoothstep(SPAN.x, SPAN.y, t))))
## For the tests: is he hidden, his head and his hips both, each in the middle and 10 (15) cm to both sides? drawn: by what is still drawn there; else by whatever stands there.
func hides(from: Vector3, at: Vector3, drawn: bool) -> bool:
	var w := Vector2(at.x - from.x, at.z - from.z).normalized(); var rt := Vector3(-w.y, 0, w.x)
	for y: float in [1.62, 0.95]: for x: float in [0.0, -1.0, 1.0]: if not _stops(from, at + rt * x * (0.10 if y > 1.0 else 0.15) + Vector3(0, y, 0), drawn): return false
	return true
func _stops(a: Vector3, b: Vector3, drawn: bool) -> bool:
	var d := (b - a).normalized() * 0.01
	for q: Array in about:
		var p := a
		for _i in 60:
			var h: Dictionary = (q[0] as TriangleMesh).intersect_segment(q[1] * p, q[1] * b); if h.is_empty(): break
			var x: Vector3 = (q[1] as Transform3D).affine_inverse() * (h.position as Vector3); if not drawn or gone(x) < 0.5: return true
			p = x + d
	for q: Vector2 in beside: var u := _meets(a, b, q); if u > 0.0 and (not drawn or gone(a.lerp(b, u)) < 0.5): return true
	return false
func step(dt: float, from: Vector3, at: Vector3, talks := false) -> void:
	var p := Vector2(at.x, at.z); lens = from; him = at + Vector3(0, MIDDLE, 0)
	if p.distance_to(from_) > 1.5: from_ = p; beside = folk.filter(func(q: Vector2) -> bool: return q.distance_to(p) < NEAR); about = things.filter(func(q: Array) -> bool: var b: AABB = q[2]; return Vector2(clampf(p.x, b.position.x, b.end.x), clampf(p.y, b.position.z, b.end.z)).distance_to(p) < NEAR)
	var w := (p - Vector2(from.x, from.z)).normalized(); var rt := Vector3(-w.y, 0, w.x); turn = 1 - turn; var n := 0; for r: Vector2 in RAYS[turn]: n += int(between(from, at + rt * r.x + Vector3(0, r.y, 0)))
	shut[turn] = n > 1; open = move_toward(open, float((shut[0] or shut[1]) and not talks), dt / TIME); warm = maxi(warm - 1, 0)
	for i in mats.size():
		var want: Shader = made[plain[i].resource_path] if open > 0.0 or warm > 0 else plain[i]; if mats[i].shader != want: mats[i].shader = want
		if open > 0.0: _tell(mats[i])
	if open > 0.0 or told: told = open > 0.0; for m in skins: _tell(m)
func _tell(m: ShaderMaterial) -> void: m.set_shader_parameter("peep_open", open); m.set_shader_parameter("peep_lens", lens); m.set_shader_parameter("peep_him", him)
## Everything as the match has it.
func leave() -> void: for i in mats.size(): mats[i].shader = plain[i]
