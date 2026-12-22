extends SceneTree
## The figure of the app icon: a whole player throwing one down. Called by tools/pipeline/icon.py; -- out.png [id], 1024 x 1024, transparent ground.
var c: CharModel
func _init() -> void: _go.call_deferred()
func b(n: String) -> int: return c.head.bones.find(n)
func turn(n: String, x: float, y: float, z: float) -> void: c.skel.set_bone_pose_rotation(b(n), Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))))
## Points a limb (arms rest along -X or +X, legs along -Y) in a direction of the model's space.
func aim(n: String, dir: Vector3, roll := 0.0) -> void:
	var rest := Vector3.DOWN if n.begins_with("thigh") or n.begins_with("shin") else (Vector3.LEFT if n.ends_with("R") else Vector3.RIGHT)
	var pg := c.skel.get_bone_global_pose(c.skel.get_bone_parent(b(n))).basis.get_rotation_quaternion(); dir = dir.normalized()
	c.skel.set_bone_pose_rotation(b(n), pg.inverse() * Quaternion(dir, deg_to_rad(roll)) * Quaternion(rest, dir))
func tube(path: PackedVector3Array, r: float, col: Color, to: Node3D, back := false) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size() - 1:
		var u := (path[i + 1] - path[i]).normalized(); var a := u.cross(Vector3(0.31, 0.9, 0.2)).normalized(); var e := u.cross(a)
		for k in 8:
			var q := func(j: int) -> Vector3: return a * cos(j * TAU / 8) + e * sin(j * TAU / 8)
			for t: Array in [[0, k], [1, k], [1, k + 1], [0, k], [1, k + 1], [0, k + 1]]: st.set_normal(q.call(t[1])); st.add_vertex(path[i + t[0]] + q.call(t[1]) * r)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var s := StandardMaterial3D.new(); s.albedo_color = col; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.cull_mode = BaseMaterial3D.CULL_FRONT if back else BaseMaterial3D.CULL_DISABLED; m.material_override = s; to.add_child(m)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(1024, 1024); root.msaa_3d = Viewport.MSAA_8X; root.transparent_bg = true
	var w := Node3D.new(); root.add_child(w); var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_CLEAR_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("8f94c0"); env.ambient_light_energy = 0.3; e.environment = env; w.add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, -35, 0); sun.light_energy = 1.05; w.add_child(sun)
	c = CharModel.new().build(a[1] if a.size() > 1 else "lok"); w.add_child(c); c.expression(1)
	turn("hips", -6, 0, 0); turn("spine", -10, -10, -5); turn("chest", -10, -14, -7); turn("neck", 14, 14, 2); turn("head", 10, 14, 6); await process_frame
	aim("clavR", Vector3(-0.8, 0.65, 0.0)); aim("clavL", Vector3(1, 0.05, 0)); await process_frame
	aim("uarmR", Vector3(-0.42, 1.0, 0.18)); aim("uarmL", Vector3(0.95, -0.35, 0.10)); aim("thighL", Vector3(0.55, 0.05, 0.95)); aim("thighR", Vector3(-0.40, -0.80, 0.10)); await process_frame
	aim("farmR", Vector3(-0.10, 1.0, 0.50)); aim("farmL", Vector3(0.25, 0.80, 0.55)); aim("shinL", Vector3(-0.15, -1.0, -0.30)); aim("shinR", Vector3(0.10, -0.30, -1.0)); await process_frame
	aim("handR", Vector3(0.0, 0.72, 0.85), 90); aim("handL", Vector3(0.3, 0.9, 0.3)); turn("footL", 28, 0, 0); turn("footR", 40, 0, 0); await process_frame
	var hand := c.skel.get_bone_global_pose(b("handR")); var palm := hand.origin + Vector3(0.03, 0.02, 0.18)
	var ball := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.135; s.height = 0.27; s.radial_segments = 96; s.rings = 48; ball.mesh = s; var m := ShaderMaterial.new(); m.shader = load("res://shaders/ball.gdshader"); ball.material_override = m
	m.set_shader_parameter("base", Color("f27a1a")); var line := ShaderMaterial.new(); line.shader = load("res://shaders/outline.gdshader"); m.next_pass = line; w.add_child(ball); ball.position = palm; ball.rotation = Vector3(0.45, 0.55, 0.40)
	var rim := Node3D.new(); w.add_child(rim); rim.position = palm + Vector3(0.05, -0.30, 0.30); var ring := PackedVector3Array(); var R := 0.235
	for i in 49: ring.append(Vector3(cos(i * TAU / 48) * R, 0, sin(i * TAU / 48) * R))
	tube(ring, 0.031, Color("141a2a"), rim, true); tube(ring, 0.022, Color("ff5a24"), rim)
	for i in 10:
		for d in [-1, 1]:
			var net := PackedVector3Array()
			for k in 6: var t := k / 5.0; var an: float = (i + d * k * 0.5) * TAU / 10; var r := lerpf(R, 0.125, sqrt(t)); net.append(Vector3(cos(an) * r + 0.05 * t * t, -0.40 * t, sin(an) * r))
			tube(net, 0.0085, Color("fbf7ee"), rim)
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true; cam.near = 0.02; cam.fov = a[2].to_float() if a.size() > 2 else 30.5
	var look := Vector3(-0.02, 1.31, 0.15); cam.look_at_from_position(Vector3(1.0, 0.85, 3.4), look); cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(-20))
	for f in 5: await process_frame
	root.get_texture().get_image().save_png(a[0]); quit()
