class_name Thin
## Whoever stands between the lens and him is not drawn, or a back would fill the picture. Only a walk has this: the shaders of the match, word for word, with one line more, and the one that lets him be seen past them (peep.gd). What counts is the way along the ground, so that nobody leaves his feet behind.
const GONE := 1.5                          # m from the lens: nearer than that nobody is drawn
const WHOLE := 2.4                         # and from here on all of him
const RULE := "smoothstep(thin.x, thin.y, length((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xz))"
static var made := {}                      # path of a shader -> what became of it
var mats: Array[ShaderMaterial] = []
var now := Vector2.ZERO
## Between the lens and him: with a wall at its back the camera comes close, and then so does all this, or whoever he talks to would fade.
static func at(d: float) -> Vector2: return Vector2(minf(GONE, d * 0.6), minf(WHOLE, d * 0.9))
## The people round a court have lost whatever the cameras of a match never see: hems, shoulders, hair at the back. Where the outside is missing, somebody who walks behind them sees the inside of the cloth, a little darker, and in a head only the dark, but not the sky.
const INSIDE := [["cull_back", "cull_disabled"], ["varying float open_;", "varying float open_;\nvarying float tall_;"], ["VERTEX = v; ", "tall_ = floor(UV.y) / 64.0; VERTEX = v; "], ["n = normalize(nrm);", "n = normalize(nrm) * (FRONT_FACING ? 1.0 : -1.0); if (!FRONT_FACING) c = q.y < 0.75 && (tall_ > 1.02 || q.x < 0.96 || q.y > 0.02) ? vec3(0.07, 0.055, 0.06) : c * 0.72;"], ["float f = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);", "float f = FRONT_FACING ? 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0) : 0.0;"]]
static func put(m: ShaderMaterial, inside := false) -> void:
	var k := m.shader.resource_path; if k == "": return          # it has been here before
	if not made.has(k):
		var s := Shader.new(); made[k] = s; s.code = m.shader.code.replace('#include "', '#include "' + k.get_base_dir() + "/").replace("void fragment() {", Peep.rule() + "uniform vec2 thin = vec2(1.5, 2.4);\nvoid fragment() {\n\t" + Peep.LINE + "\n\tif (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= %s) discard;" % RULE)
		if inside: for q: Array in INSIDE: assert(q[0] in s.code); s.code = s.code.replace(q[0], q[1])
	m.shader = made[k]; assert(RULE in m.shader.code)
## Everything a body is painted with: skin and clothes, face, ink line, what he wears.
static func body(c: CharModel) -> Array[ShaderMaterial]:
	var L: Array[ShaderMaterial] = [c.body_mat, c.face_mat]; var o := c.skel.get_node_or_null("wear") as MeshInstance3D; if o != null: L.append(o.get_surface_override_material(0))
	var line: Material = c.line_mat if c.line_mat != null else c.body_mat.next_pass; if line is ShaderMaterial: L.append(line)
	for m in L: put(m)
	return L
func add(L: Array[ShaderMaterial]) -> void: mats.append_array(L); now = Vector2.ZERO
func step(lens: Vector3, him: Vector3) -> void:
	var v := at(Vector2(lens.x - him.x, lens.z - him.z).length()); if v.distance_to(now) < 0.02: return
	now = v; for m in mats: m.set_shader_parameter("thin", v)
