extends SceneTree
## Is every place one can walk in closed all round? godot --path game --rendering-method gl_compatibility --resolution 480x270 -s ../tests/world_horizon.gd [-- [/outdir] [place ...]]   (needs a window)
## The sky below 2.5 degrees over the horizon is painted in one colour that nothing else has. From every spot and to eight sides no more than one pixel in two thousand may show it: there a road ends in the air or a house is missing.
## It lies behind everything, as the sky of the game does (sky.gdshader): at the 110 m of its sphere it would hide the hills that stand further off.
const LOW := 0.0436
const MOST := 0.0005
var e: Explore
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := Array(OS.get_cmdline_user_args()); var out := ""; if not a.is_empty() and str(a[0]).begins_with("/"): out = a.pop_front()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); SaveGame.path = "user://test_world_horizon%s.json" % "".join(a); SaveGame.load_all(); var bad := false
	for id: String in Street.places(): if a.is_empty() or id in a: bad = await _one(id, out) or bad
	print("world_horizon: ", "FAIL" if bad else "PASS"); quit(int(bad))
func _one(id: String, out: String) -> bool:
	if e: e.queue_free(); await process_frame; await process_frame
	e = Explore.new(); root.add_child(e); e.setup("lok", id, "", Journey.fresh("lok")); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.ui.visible = false; e.view.auto.set_process(false)
	var painted := false
	for c in e.stage.get_children(): if c is MeshInstance3D and c.mesh is SphereMesh: var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never; varying vec3 at; void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION.z = POSITION.w * CLIP_SPACE_FAR * 0.99999; } void fragment() { vec3 d = normalize(at - CAMERA_POSITION_WORLD); ALBEDO = d.y < %f ? vec3(1.0, 0.0, 1.0) : vec3(0.0); }" % LOW; var m := ShaderMaterial.new(); m.shader = sh; m.render_priority = -10; c.material_override = m; painted = true
	var bad := 0; var n := 0; var A: Array = e.street.plan.area; var worst := []; var x: float = A[0] + 1.0
	while x < A[2]:
		var z: float = A[1] + 1.0
		while z < A[3]:
			var q := e.street.push(Vector2(x, z), Explore.BODY)
			if e._inside(q) and q.distance_to(Vector2(x, z)) < 1.5:
				for i in 8:
					e._stand(q, TAU * i / 8.0, TAU * i / 8.0); e.tick(); e.view._process(1.0 / 60.0); e._process(1.0 / 60.0); await process_frame; await RenderingServer.frame_post_draw
					var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var b := im.get_data(); var k := 0
					for j in range(0, b.size(), 3): if b[j] > 235 and b[j + 1] < 20 and b[j + 2] > 235: k += 1
					n += 1; var part := float(k) / (b.size() / 3); if part > MOST: bad += 1; worst.append([part, "x %.1f z %.1f yaw %d" % [q.x, q.y, 45 * i], q, i])
			z += 6.5
		x += 6.5
	worst.sort_custom(func(p: Array, r: Array) -> bool: return p[0] > r[0]); for w: Array in worst.slice(0, 12): print("open: %.2f%%  %s" % [w[0] * 100.0, w[1]])
	if out != "": for j in mini(6, worst.size()): var w: Array = worst[j]; e._stand(w[2], TAU * w[3] / 8.0, TAU * w[3] / 8.0); e.tick(); e.view._process(0.016); e._process(0.016); await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/hz_%s%d.png" % [out, id, j])
	print("world_horizon %s: %d views, %d open" % [id, n, bad]); return bad > 0 or not painted or n < 100
