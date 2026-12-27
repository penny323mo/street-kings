extends SceneTree
## CR-158: what covers the ground (paint, crown, dust) goes to the colour of the ground, never through something darker than both. Judged by the points of the picture, so it needs a window; 5 s.
## godot --path game --rendering-method gl_compatibility --resolution 640x360 -s ../tests/paint_look.gd ; exit 1 on failure.
var fails := 0; var done := 0
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func look() -> Color:
	await process_frame; await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); return im.get_pixel(im.get_width() / 2, im.get_height() / 2)
func _go() -> void:
	if DisplayServer.get_name() == "headless": print("paint_look: needs a window"); quit(1); return
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.0; root.add_child(cam); cam.position = Vector3(0, 5, 0); cam.rotation.x = -PI / 2.0; cam.make_current()
	var air := WorldEnvironment.new(); air.environment = Environment.new(); root.add_child(air); var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); ground.mesh = pm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ground.material_override = m; root.add_child(ground); var worst := 0.0
	for glow: bool in [false, true]:
		air.environment.glow_enabled = glow; air.environment.background_mode = Environment.BG_COLOR
		for g: Color in [Color(0.28, 0.42, 0.60), Color(0.80, 0.37, 0.20), Color(0.16, 0.50, 0.30)]:
			m.albedo_color = g; var bare: Color = await look()
			for job: Array in [[Pop.K.SPLAT, Kit.RED, "paint"], [Pop.K.SPLAT, Kit.TEAL, "paint"], [Pop.K.CROWN, Color.WHITE, "crown"], [Pop.K.PAPER, Kit.GOLD, "paper"]]:
				var full := Color.BLACK
				for a: float in [1.0, 0.75, 0.5, 0.25, 0.1]:          # a new one each time: an old piece must not lie below
					var pop := Pop.new(); root.add_child(pop); pop.add(job[0], Vector3(0, 0.02, 0), 1.0, 1.0, 1.0, Color(job[1], a), Vector3.ZERO, 0.0, true, 0.0); pop.step(0.3); var seen: Color = await look(); pop.free()
					if a == 1.0: full = seen; ok(maxf(absf(seen.r - bare.r), maxf(absf(seen.g - bare.g), absf(seen.b - bare.b))) > 0.05, "it is seen: %s" % job[2], "%s on %s" % [seen, bare]); continue
					var want := bare.lerp(full, a); var off := maxf(absf(seen.r - want.r), maxf(absf(seen.g - want.g), absf(seen.b - want.b))); worst = maxf(worst, off); ok(off < 0.03, "%s, %.0f %% of it, glow %s" % [job[2], a * 100.0, glow], "%s, honest %s, ground %s" % [seen.to_html(false), want.to_html(false), bare.to_html(false)])
	print("paint_look: %d checks, %d failed; the worst is %.1f %% off" % [done, fails, worst * 100.0]); quit(1 if fails else 0)
