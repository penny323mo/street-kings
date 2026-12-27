class_name FbBallView
extends MeshInstance3D
## The ball as it is seen: 32 panels in colours of our own, turned by the spin the simulation gives it, so that a rolling ball really rolls.
const LOOKS := {                             # base, tint, mark, line; the ids are those of the unlockable balls of Career.BALLS, other ids are made from their two colours
	"classic": ["fbf7ed", "f7cd57", "0f6b80", "12121f"]}
## The match camera is 10 to 19 m away, a ball of its true size is 11 of 390 pixels there. It is drawn bigger from far away, by no more than tests/fb_seen.gd S3 asks for on a tablet (CR-145), standing on the same spot; in close pictures (a foot at the ball, a goal shown again) it has its true size.
const GROW := 1.45
const FROM_TO := Vector2(7.0, 12.0)          # m from the camera: true size up to here, all of GROW from there
static func size_at(d: float) -> float: return FbPitch.R * lerpf(1.0, GROW, smoothstep(FROM_TO.x, FROM_TO.y, d))
var through := MeshInstance3D.new()          # shows where it is while a body hides it
var turned := Basis.IDENTITY
var mat := ShaderMaterial.new()
func _init() -> void:
	var s := SphereMesh.new(); s.radius = FbPitch.R; s.height = FbPitch.R * 2.0; s.radial_segments = 28; s.rings = 14; mesh = s
	mat.shader = preload("res://fb/view/fb_ball.gdshader"); var o := ShaderMaterial.new(); o.shader = preload("res://fb/view/fb_ball_line.gdshader"); mat.next_pass = o; material_override = mat
## For the camera of a match; in the free roam, with walls all round, it stays as it is.
func for_match() -> void:
	var o := mat.next_pass as ShaderMaterial; var t := ShaderMaterial.new(); t.shader = preload("res://fb/view/fb_ball_through.gdshader"); t.render_priority = 2; var q := QuadMesh.new(); q.size = Vector2(0.5, 0.5); through.mesh = q; through.material_override = t; through.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(through)
	for m: ShaderMaterial in [mat, o, t]: m.set_shader_parameter("grow", GROW); m.set_shader_parameter("from_to", FROM_TO); m.set_shader_parameter("radius", FbPitch.R)
func skin(id: String) -> void:
	var l: Array = LOOKS.get(id, [])
	if l.is_empty():
		for b: Dictionary in Career.BALLS: if b.id == id: var c := Color(b.a); l = ["fbf7ed", c.lerp(Color.WHITE, 0.55).to_html(false), c.to_html(false), Color(b.b).to_html(false)]
	if l.is_empty(): l = LOOKS.classic
	var names := ["base", "tint", "mark", "line"]
	for i in 4: mat.set_shader_parameter(names[i], Color(l[i]))
## v: the way it is drawn to move, m/s; a ball on the floor without a spin of its own rolls as it moves.
func step(at: Vector3, spin: Vector3, v: Vector3, dt: float) -> void:
	var w := spin
	if at.y < FbPitch.R + 0.01: var r := Vector3(v.z, 0, -v.x) / FbPitch.R; if w.length() < 0.2 * r.length(): w = r
	var a := w.length() * dt
	if a > 1e-4: turned = (Basis(w.normalized(), minf(a, 0.9)) * turned).orthonormalized()          # faster than that a picture of it only flickers
	position = at; basis = turned
