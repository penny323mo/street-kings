class_name FbMarks
extends MultiMeshInstance3D
## Shadows and rings on the floor and the arrow over the player's man: one mesh, one draw call (FB-CAM-01). Written anew every frame.
enum K { SHADOW, TEAM, MINE, TARGET, LAND, ARROW, POINT, FAN, ZONE, AIM }          # the numbers are those of fb_mark.gdshader. ZONE: nobody of the others in here, and how much of the four seconds is left; AIM: where a penalty would go now (CR-223)
const N := 24
const HIGH := 0.016                          # over the floor, m
const TEAM_COL := [Color(0.16, 0.86, 0.80), Color(1.0, 0.36, 0.30)]          # Kit.TEAL and Kit.RED, brighter: they lie on a floor in the shade
const EDGE := [1.0, -0.85]                    # the outer half of the ring, white or dark: the kits are white with teal, and dark red (CR-052)
const MINE := Color(1.0, 0.86, 0.25)
var n := 0
var kinds := 0                               # a bit for each kind in this picture, for tests
func _init() -> void:
	var q := PlaneMesh.new(); q.size = Vector2(2, 2); multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = N
	var m := ShaderMaterial.new(); m.shader = preload("res://fb/view/fb_mark.gdshader"); m.render_priority = -1; material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 8, 40))
func begin() -> void: n = 0; kinds = 0
## face: the way it points, 0 is +z.
func put(k: int, at: Vector3, r: float, c: Color, face := 0.0, t := 0.0, s := 0.0) -> void:
	if n >= N: return
	kinds |= 1 << k
	multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, face).scaled(Vector3(r, 1.0, r)), at if k == K.ARROW or k == K.AIM else Vector3(at.x, HIGH + 0.0006 * n, at.z))); multimesh.set_instance_color(n, c); multimesh.set_instance_custom_data(n, Color(k, t, s, 0.0)); n += 1
func end() -> void: multimesh.visible_instance_count = n
