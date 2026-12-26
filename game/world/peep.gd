class_name Peep
extends RefCounted
## What covers him gives way (CR-073, EASE-07). The camera is in no wall and in no trunk, but on its way round a trunk, or above the awning of a shop, something can still lie between it and him. A hole opens round him then in all that is nearer to the lens than he is, in a pattern of dots, and closes when he is free again. The camera does not move for it.
## Whether he is covered a table knows that is made from everything that is drawn there (tools/pipeline/world_cover.gd -> assets/world/cover_<place>.bin): in which cells of the air, 10 cm wide, there is something. Three rays to his chest in one picture, two to his head in the next. He is covered when most of either end in something; a thin post he runs past covers less.
## People who stand about give way in the same manner, but not while he talks to them. Whoever is right before the lens is not drawn anyway (thin.gd).
## Only a walk has this: the shaders of the match, word for word, with one line more. They are there from the first picture on: to change them when the hole opens would mean to make each of them twice, and the picture in which one is made stands still for some tenths of a second. As long as the hole is shut nothing is computed for it. The places throw no shadow and have no ink line, so nothing dark stays behind; the hoop throws one, and there the hole counts for the lens only.
const TIME := 0.15                         # s to open and to close
const RAYS := [[Vector2(-0.16, 1.2), Vector2(0.0, 1.2), Vector2(0.16, 1.2)], [Vector2(-0.10, 1.55), Vector2(0.10, 1.55)]]          # m: beside his middle, and how high: higher than troughs and boards, behind which one still sees him
const KINDS := ["env.gdshader", "fb_env.gdshader", "live.gdshader", "prop.gdshader", "fb_sign.gdshader", "fb_cage.gdshader"]
const NEAR := 9.0                          # m from him: what is further off cannot be between him and the lens
const MIDDLE := 0.95                       # m: the middle of the hole over his feet
const HALF := Vector2(0.75, 1.25)          # m: half as wide and half as high as it is where he stands
const EDGE := 0.75                         # from this share of it on the dots begin
const CLOSE := 4.5                         # so many times as big for what is right before the lens
const SPAN := Vector2(0.10, 0.42)          # that is, nearer than this share of the way to him, and from the second on no longer
const BEFORE := 0.20                       # m: what is not at least so much nearer than he is stays: the wall he leans on
const FLOOR := 0.12                        # m: and so does the ground
const PASS := Vector2(1.7, 2.6)           # m from the line between the lens and him: a car that drives through there is not drawn up to the first, and whole from the second on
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
const LINE := "if (peep_open > 0.0 && distance(CAMERA_POSITION_WORLD, peep_lens) < 0.5 && " + DOTS + " < peep((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) discard;"
## Where the cars are only the graphics chip knows (live.gdshader, kind 4), so there is no table and no ray for them. When the camera is over the road, a bus would fill the picture for three seconds: what of a car comes near the line from the lens to him is left out, always. On the road beside him, or behind him, it stays whole.
const CAR := """
varying flat float peep_car;
"""
const BY := """
float peep_by(vec3 w) {
	vec3 a = w - peep_lens, to = peep_him - peep_lens; float t = dot(a, to) / max(dot(to, to), 0.01);
	return (1.0 - smoothstep(PASS_X, PASS_Y, distance(a, to * clamp(t, 0.0, 1.0)))) * (1.0 - smoothstep(0.85, 1.0, t));
}
"""
const DOTS := "fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))"
const LINE_CAR := "if (peep_car > 0.5 && distance(CAMERA_POSITION_WORLD, peep_lens) < 0.5 && " + DOTS + " < peep_by((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) discard;"
## The painted signs have a material of the engine: the same picture with the hole.
const SIGN := """shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float cut = 0.0;
void fragment() {
	vec4 c = texture(art, UV) * tint; if (c.a < cut) discard;
	ALBEDO = c.rgb;
}
"""
static var made := {}                      # path of a shader -> the same with the hole
var mats: Array[ShaderMaterial] = []
var plain: Array[Shader] = []
var signs: Array = []                      # [the sign, its material, the one with the hole]
var folk: Array = []                       # [x, z] of everybody who stands about
var beside: Array = []                     # those of them that are near him
var cars: Array[ShaderMaterial] = []       # those of its materials that have cars in them
var bus: Node3D = null                     # the one that has brought him, as long as it is there: its box is in the way like everything in the table
var box := AABB()
var inside := false                        # the camera is in it: it is not drawn then
var skins: Array[ShaderMaterial] = []      # what they are painted with: Thin has put the hole into it already
var told := false                          # they know that it is open
var from_ := Vector2.INF                   # where he stood when they were picked
var shut := [false, false]                 # his chest and his head, when last looked at
var turn := 0
var open := 0.0
var lens := Vector3.ZERO
var him := Vector3.ZERO
func gather(place: Node) -> void:
	for n: Node in place.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D; var s := g.material_override as StandardMaterial3D
		if s != null and s.albedo_texture != null and s.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]: signs.append([g, s, _sign(s)]); g.material_override = signs[-1][2]; continue
		var m := g.material_override as ShaderMaterial; if m == null or m in mats or not m.shader.resource_path.get_file() in KINDS: continue
		var k := m.shader.resource_path; if not made.has(k): made[k] = _holed(m.shader.code.replace('#include "', '#include "' + k.get_base_dir() + "/"), k.ends_with("/live.gdshader"))
		mats.append(m); plain.append(m.shader); m.shader = made[k]; if k.ends_with("/live.gdshader"): cars.append(m)
## A shader nobody holds any more is thrown away, and the next place has to make it again: most of the time its first picture takes. So the ones that were drawn stay, of the match he comes from and of every place he walked through. Of a material of the engine a twin without its picture stays.
static var kept := {}
static func keep(place: Node) -> void:
	for n: Node in place.find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override; if m is ShaderMaterial and (m as ShaderMaterial).shader != null: kept[(m as ShaderMaterial).shader] = true
		var s := m as StandardMaterial3D; if s == null: continue
		var k := str([s.transparency, s.shading_mode, s.blend_mode, s.cull_mode, s.depth_draw_mode, s.billboard_mode, s.texture_filter, s.no_depth_test, s.vertex_color_use_as_albedo, s.vertex_color_is_srgb, s.texture_repeat, s.disable_receive_shadows, s.disable_fog]); if kept.has(k): continue
		var t := s.duplicate() as StandardMaterial3D; t.albedo_texture = null; t.next_pass = null; kept[k] = t
## b: the bus he came with. Looks along +x of its own, and its walls are painted like those of the place.
func watch(b: Node3D) -> void:
	bus = b; gather(b); box = AABB(); for i: Node in b.get_children(): if i is MeshInstance3D: box = (i as MeshInstance3D).mesh.get_aabb() if box.size == Vector3.ZERO else box.merge((i as MeshInstance3D).mesh.get_aabb())
static func _holed(code: String, with_cars := false) -> Shader:
	var s := Shader.new(); if with_cars: code = code.replace("void vertex() {", CAR + "void vertex() {\n\tpeep_car = float(floor(UV.y + 0.001) == 4.0);\n")
	s.code = code.replace("void fragment() {", rule(RULE + BY if with_cars else RULE) + "void fragment() {\n\t" + LINE + ("\n\t" + LINE_CAR if with_cars else "") + "\n"); assert(LINE in s.code and (not with_cars or LINE_CAR in s.code and "peep_car = " in s.code)); return s
static func _sign(s: StandardMaterial3D) -> ShaderMaterial:
	if not made.has("sign"): made["sign"] = _holed(SIGN)
	var m := ShaderMaterial.new(); m.shader = made["sign"]; m.set_shader_parameter("art", s.albedo_texture); m.set_shader_parameter("tint", s.albedo_color); m.set_shader_parameter("cut", s.alpha_scissor_threshold if s.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0); return m
## The numbers of this file in the words of the shader.
static func rule(s := RULE) -> String:
	var N := {"PASS_X": PASS.x, "PASS_Y": PASS.y, "BEFORE": BEFORE, "FLOOR": FLOOR, "EDGE": EDGE, "HALF_X": HALF.x, "HALF_Y": HALF.y, "CLOSE": CLOSE, "SPAN_X": SPAN.x, "SPAN_Y": SPAN.y}
	for k: String in N: s = s.replace(k, "%.4f" % N[k])
	return s
## Where the line from a to b meets somebody, 0..1 of the way, or -1: a body is BODY.x round and BODY.y high.
const BODY := Vector2(0.20, 1.72)
func _meets(a: Vector3, b: Vector3, q: Vector2) -> float:
	var f := Vector2(a.x, a.z); var d := Vector2(b.x, b.z) - f; var l := maxf(d.length(), 0.01); var u := (q - f).dot(d) / (l * l); var v := Thin.at(l)
	return u if u < 1.0 - BEFORE / l and u * l > (v.x + v.y) * 0.5 and (f + d * u).distance_to(q) < BODY.x and lerpf(a.y, b.y, u) < BODY.y else -1.0
## Does anything lie between the lens and that point of him?
func between(a: Vector3, b: Vector3) -> bool:
	for q: Vector2 in beside: if _meets(a, b, q) > 0.0: return true
	if is_instance_valid(bus) and not inside: var t := bus.global_transform.affine_inverse(); if box.intersects_segment(t * a, t * b) != null: return true
	return solid(a, b)
## The same as in the shader: 0..1 of what is drawn at w is gone.
func gone(w: Vector3) -> float:
	var a := w - lens; var to := him - lens; var l := maxf(to.length(), 0.1); var n := to / l; var t := a.dot(n) / l; if t > 1.0 - BEFORE / l or w.y < FLOOR: return 0.0
	var q := a / maxf(t, 0.02) - to; var side := Vector3(-n.z, 0.0001, n.x).normalized(); return open * (1.0 - smoothstep(EDGE, 1.0, Vector2(q.dot(side) / HALF.x, q.dot(side.cross(n)) / HALF.y).length() / lerpf(CLOSE, 1.0, smoothstep(SPAN.x, SPAN.y, t))))
## cam: what is nearer than its near plane is not drawn and covers nothing.
func step(dt: float, cam: Camera3D, at: Vector3, talks := false) -> void:
	if is_instance_valid(bus): inside = box.grow(0.3).has_point(bus.global_transform.affine_inverse() * cam.position); for i: Node in bus.get_children(): if i is Node3D: (i as Node3D).visible = not inside          # he stands at the kerb and looks along the road, and the bus drives through the camera: from in there one sees a floor and two mirrors in the air
	if bits.is_empty(): return
	var from := cam.position; var p := Vector2(at.x, at.z); lens = from; him = at + Vector3(0, MIDDLE, 0)
	if p.distance_to(from_) > 1.5: from_ = p; beside = folk.filter(func(q: Vector2) -> bool: return q.distance_to(p) < NEAR)
	var w := (p - Vector2(from.x, from.z)).normalized(); var rt := Vector3(-w.y, 0, w.x); var ahead := -cam.basis.z; turn = 1 - turn; var n := 0
	for r: Vector2 in RAYS[turn]: var v := at + rt * r.x + Vector3(0, r.y, 0) - from; var l := v.length(); n += int(between(from + v * clampf(cam.near / maxf(v.dot(ahead), 0.01), 0.0, 0.9), from + v * (1.0 - BEFORE / maxf(l, 0.5))))
	shut[turn] = n > 1; open = move_toward(open, float((shut[0] or shut[1]) and not talks), dt / TIME)
	for m in cars: _tell(m)
	if open <= 0.0 and not told: return
	told = open > 0.0; for m in mats: _tell(m)
	for q: Array in signs: _tell(q[2])
	for m in skins: _tell(m)
func _tell(m: ShaderMaterial) -> void: m.set_shader_parameter("peep_open", open); m.set_shader_parameter("peep_lens", lens); m.set_shader_parameter("peep_him", him)
## Everything as the match has it.
func leave() -> void:
	for i in mats.size(): mats[i].shader = plain[i]
	for q: Array in signs: if is_instance_valid(q[0]): (q[0] as GeometryInstance3D).material_override = q[1]

# ---------------------------------------------------------------- the table
const CELL := 0.10                         # m: a cell of the ground
const TILE := 16                           # cells to a side of a tile; where nothing stands there is none
const LOW := 0.28                          # m: the camera is never lower than 0.35
const LAYER := 0.13                        # m: 32 of them, one bit each, up to 4.4 m; higher the camera never gets
var x0 := 0                                # the corner of the table, in tiles
var z0 := 0
var wide := 0                              # how many of them
var deep := 0
var tiles := PackedInt32Array()            # number of the tile there, or -1
var bits := PackedInt32Array()             # the cells of all tiles one after the other
static var dir := "res://assets/world/"
static func path(place: String) -> String: return dir + "cover_%s.bin" % place
## It comes with the files of its place. false: it is not there, or not whole; then he walks there without the hole.
func read(place: String) -> bool:
	var f := FileAccess.open_compressed(path(place), FileAccess.READ, FileAccess.COMPRESSION_DEFLATE) if FileAccess.file_exists(path(place)) else null; if f == null: return false
	x0 = f.get_32(); z0 = f.get_32(); wide = f.get_32(); deep = f.get_32(); x0 = x0 - (1 << 32) if x0 >= 1 << 31 else x0; z0 = z0 - (1 << 32) if z0 >= 1 << 31 else z0; tiles = f.get_buffer(wide * deep * 4).to_int32_array(); var n := 0; for i in tiles: n = maxi(n, i + 1)
	bits = f.get_buffer(n * TILE * TILE * 4).to_int32_array(); if n > 0 and tiles.size() == wide * deep and bits.size() == n * TILE * TILE: return true
	tiles = PackedInt32Array(); bits = PackedInt32Array(); return false
## Is there something in the air between the two points? From cell to cell, over a tile without anything in one step.
func solid(a: Vector3, b: Vector3) -> bool:
	var x := a.x / CELL - x0 * TILE; var z := a.z / CELL - z0 * TILE; var dx := (b.x - a.x) / CELL; var dz := (b.z - a.z) / CELL; var dy := b.y - a.y; if absf(dx) < 1e-5: dx = 1e-5
	if absf(dz) < 1e-5: dz = 1e-5
	var i := floori(x); var j := floori(z); var sx := 1 if dx > 0.0 else -1; var sz := 1 if dz > 0.0 else -1; var ux := sx / dx; var uz := sz / dz; var tx := (i + int(sx > 0) - x) / dx; var tz := (j + int(sz > 0) - z) / dz; var t := 0.0
	while t < 1.0:
		var n := -1; var p := i >> 4; var q := j >> 4; if p >= 0 and q >= 0 and p < wide and q < deep: n = tiles[q * wide + p]
		if n < 0:
			t = minf(((p + int(sx > 0)) * TILE - x) / dx, ((q + int(sz > 0)) * TILE - z) / dz) + 1e-5; i = floori(x + dx * t); j = floori(z + dz * t); tx = (i + int(sx > 0) - x) / dx; tz = (j + int(sz > 0) - z) / dz; continue
		var e := minf(minf(tx, tz), 1.0); var y := a.y + dy * t; var y_ := a.y + dy * e; var l := maxi(floori((minf(y, y_) - LOW) / LAYER), 0); var h := mini(floori((maxf(y, y_) - LOW) / LAYER), 31)
		if h >= l and bits[(n * TILE + (j & 15)) * TILE + (i & 15)] & ((2 << h) - (1 << l)) != 0: return true
		t = e; if tx < tz: i += sx; tx += ux
		else: j += sz; tz += uz
	return false
