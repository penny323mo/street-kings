extends SceneTree
## Bakes what surrounds a football pitch, as seen from its middle, into a 1024 x 256 picture of the upper half sphere; the floor mirrors it (fb_floor.gdshader). As tools/pano.gd. No test: a step of the build.
## Usage (needs a window): Godot --path game --rendering-method gl_compatibility -s ../tests/fb_stage_pano.gd -- <pitch>
const N := 640
func _init() -> void: _go.call_deferred()
func _go() -> void:
	for id: String in OS.get_cmdline_user_args():
		var vp := SubViewport.new(); vp.size = Vector2i(N, N); vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
		vp.add_child(FbStage.new().build(id)); var c := Camera3D.new(); c.fov = 90.0; c.near = 0.05; c.far = 200.0; vp.add_child(c); c.current = true; var face := []
		for d: Array in [[Vector3(0, 0, -1), Vector3.UP], [Vector3(1, 0, 0), Vector3.UP], [Vector3(0, 0, 1), Vector3.UP], [Vector3(-1, 0, 0), Vector3.UP], [Vector3(0, 1, 0), Vector3(0, 0, 1)]]:
			c.look_at_from_position(Vector3(0, 1.0, 0), Vector3(0, 1.0, 0) + d[0], d[1])
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw; face.append([vp.get_texture().get_image(), c.global_basis])
		var im := Image.create(1024, 256, false, Image.FORMAT_RGB8)
		for y in 256:
			for x in 1024:          # more lines near the horizon, where everything is
				var a := (x + 0.5) / 1024.0 * TAU - PI; var e := pow(1.0 - (y + 0.5) / 256.0, 1.7) * PI * 0.5; var v := Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e)); var best := 0; var bd := -1.0
				for k in face.size(): var q: float = v.dot(-(face[k][1] as Basis).z); if q > bd: bd = q; best = k
				var b: Basis = face[best][1]; var l := b.inverse() * v; var u := Vector2(l.x, -l.y) / -l.z * 0.5 + Vector2(0.5, 0.5)
				im.set_pixel(x, y, (face[best][0] as Image).get_pixel(clampi(int(u.x * N), 0, N - 1), clampi(int(u.y * N), 0, N - 1)))
		im.save_jpg("res://assets/fb/pano_%s.jpg" % id, 0.80); print(id); vp.queue_free(); await process_frame
	quit()
