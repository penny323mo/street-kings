extends SceneTree
## The figure of the app icon: Lok pushes the ball at the viewer. Called by tools/pipeline/icon.py; -- out.png, 1024 x 1024, transparent ground.
var c: CharModel
func _init() -> void: _go.call_deferred()
func b(n: String) -> int: return c.head.bones.find(n)
func turn(n: String, q: Quaternion) -> void: c.skel.set_bone_pose_rotation(b(n), q)
func eul(x: float, y: float, z: float) -> Quaternion: return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))
func aim(n: String, dir: Vector3, roll := 0.0) -> void:        # points a limb (rest along -X or +X) in a direction of the model's space
	var rest := Vector3.LEFT if n.ends_with("R") else Vector3.RIGHT; var par := c.skel.get_bone_parent(b(n)); var pg := c.skel.get_bone_global_pose(par).basis.get_rotation_quaternion()
	var g := Quaternion(rest, dir.normalized()); g = Quaternion(dir.normalized(), roll) * g; c.skel.set_bone_pose_rotation(b(n), pg.inverse() * g)
func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]; root.size = Vector2i(1024, 1024); root.msaa_3d = Viewport.MSAA_8X; root.transparent_bg = true
	var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8f94c0"); env.ambient_light_energy = 0.8; e.environment = env; w.add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, -35, 0); sun.light_energy = 1.05; w.add_child(sun)
	c = CharModel.new().build("lok"); w.add_child(c)
	var ball := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.125; s.height = 0.25; s.radial_segments = 96; s.rings = 48; ball.mesh = s; var m := ShaderMaterial.new(); m.shader = load("res://shaders/ball.gdshader"); ball.material_override = m
	m.set_shader_parameter("base", Color("f27a1a")); w.add_child(ball); var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.near = 0.02
	var line := ShaderMaterial.new(); line.shader = load("res://shaders/outline.gdshader"); m.next_pass = line
	var v: Dictionary = {"fov": 41.0, "cam": Vector3(0.05, 1.38, 0.98), "look": Vector3(0.0, 1.605, 0), "ball": Vector3(-0.08, 1.350, 0.36), "ex": 1, "tilt": 9.0}
	c.expression(v.ex)
	turn("spine", eul(12, 18, 0)); turn("chest", eul(8, 14, -4)); turn("neck", eul(-6, -16, 3)); turn("head", eul(-8, -14, 9)); await process_frame
	ball.position = v.ball; ball.rotation = Vector3(0.45, 0.55, 0.40)
	turn("head", eul(-6, -10, v.tilt)); await process_frame
	var sh := c.skel.get_bone_global_pose(b("uarmR")).origin; var to: Vector3 = v.ball + Vector3(-0.03, -0.03, -0.17); var d := to - sh; var l := minf(d.length(), 0.51); var up := 0.268; var fo := 0.262
	var ca := clampf((l * l + up * up - fo * fo) / (2.0 * l * up), -1.0, 1.0); var side := (Vector3(-0.7, -0.7, -0.1) - d.normalized() * Vector3(-0.7, -0.7, -0.1).dot(d.normalized())).normalized(); var el := sh + d.normalized() * up * ca + side * up * sqrt(1.0 - ca * ca)
	aim("uarmR", el - sh); await process_frame; aim("farmR", to - el); await process_frame; aim("handR", Vector3(0.15, 0.9, 0.35)); aim("uarmL", Vector3(0.7, -0.85, -0.2)); await process_frame; aim("farmL", Vector3(0.2, -0.75, 0.5)); await process_frame
	cam.fov = v.fov; cam.look_at_from_position(v.cam, v.look)
	for f in 5: await process_frame
	root.get_texture().get_image().save_png(out)
	quit()
