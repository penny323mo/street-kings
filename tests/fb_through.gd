extends SceneTree
## CR-086: a body before the ball does not hide it from the match camera, and nothing else gives it away. Judged by the picture itself. Needs a window, about 5 s, so it is not in all.sh:
## godot --path game --rendering-method gl_compatibility --resolution 320x180 -s ../tests/fb_through.gd
##   H1 a wall between ball and camera: the ball is seen through it      H2 the wall behind the ball: the ball has its own colours, no pale disc
##   H3 near the camera (a goal shown again) the wall hides it           H4 in the free roam the wall hides it from any distance
##   H5 in the sun it is as bright as the ball of the free roam, near and far: it does not stand in its own shadow
##   H6 on worn white paint, seen as in a match: a dark edge all round it, half as big as the ball itself; the camera looks down at 0.56 rad
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(240, 240); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var cam := Camera3D.new(); cam.fov = 6.0; vp.add_child(cam); var sun := DirectionalLight3D.new(); vp.add_child(sun); var wall := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(3, 3, 0.1); wall.mesh = b; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.8, 0.0, 0.8); wall.material_override = m; vp.add_child(wall)
	for row: Array in [["H1", 14.0, 1.0, true, true], ["H2", 14.0, -1.0, true, false], ["H3", 4.0, 1.0, true, false], ["H4", 14.0, 1.0, false, false]]:
		var ball := FbBallView.new(); if row[3]: ball.for_match()
		ball.skin("classic"); vp.add_child(ball); ball.position = Vector3(0, 0.11, 0); var d: float = row[1]; cam.position = Vector3(0, 0.11, d); wall.position = Vector3(0, 0, row[2])
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); var pale := 0; var pink := 0
		for y in 240: for x in 240: var c := img.get_pixel(x, y); pale += int(c.r > 0.55 and c.g > 0.40 and absf(c.r - c.g) < 0.35); pink += int(c.g < 0.1 and c.r > 0.5)
		var r := FbBallView.size_at(d) if row[3] else FbPitch.R; var want := PI * pow(r / (d * tan(deg_to_rad(3.0))) * 120.0, 2.0); var seen := pale > want * 0.35
		if row[0] == "H2": ok(seen and pale < want * 0.95, "H2 before the wall it is the ball itself", "%d pale pixels, its disc would be %d" % [pale, want])
		else: ok(seen == row[4], "%s %s" % [row[0], "seen through the wall" if row[4] else "hidden by the wall"], "%.0f m away%s: %d pale pixels of %d, wall %d" % [d, "" if row[3] else ", free roam", pale, want, pink])
		ball.free()
	# the sun behind the camera, with shadows
	wall.visible = false; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 40.0; sun.rotation = Vector3(-0.5, 0.4, 0)
	for d: float in [4.0, 14.0]:
		var bright := []
		for game: bool in [false, true]:
			var ball := FbBallView.new(); if game: ball.for_match()
			ball.skin("classic"); vp.add_child(ball); ball.position = Vector3(0, 0.11, 0); cam.position = Vector3(0, 0.11, d); for i in 6: await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image(); var n := 0; for y in 240: for x in 240: var c := img.get_pixel(x, y); n += int(c.r > 0.93 and c.g > 0.90)
			var r := FbBallView.size_at(d) if game else FbPitch.R; bright.append(100.0 * n / (PI * pow(r / (d * tan(deg_to_rad(3.0))) * 120.0, 2.0))); ball.free()
		ok(bright[1] > bright[0] * 0.8 and bright[0] > 5.0, "H5 not in its own shadow", "%.0f m away: %.0f %% of it bright white, in the free roam %.0f %%" % [d, bright[1], bright[0]])
	# white paint under it, the camera of a match
	sun.shadow_enabled = false; var paint := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(8, 8); paint.mesh = pm; var white := StandardMaterial3D.new(); white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; white.albedo_color = Color(0.86, 0.88, 0.92); paint.material_override = white; vp.add_child(paint)
	var marks := FbMarks.new(); vp.add_child(marks); var bv := FbBallView.new(); bv.for_match(); bv.skin("classic"); vp.add_child(bv); bv.position = Vector3(0, 0.11, 0); cam.position = Vector3(0, 0.11 + 14.0 * sin(FbCamera.PITCH), 14.0 * cos(FbCamera.PITCH)); cam.rotation = Vector3(-FbCamera.PITCH, 0, 0)
	var share := []
	for r: float in [0.19, FbView.shade_of(14.0)]:
		marks.begin(); marks.put(FbMarks.K.SHADOW, bv.position, r, Color(0.05, 0.04, 0.10, 0.78)); marks.end(); for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image(); var unit := 120.0 / (14.0 * tan(deg_to_rad(3.0))); var own := FbBallView.size_at(14.0) * unit; var mid := Vector2(120.0, 120.0 - (FbBallView.size_at(14.0) - FbPitch.R) * cos(FbCamera.PITCH) * unit); var floor_ := img.get_pixel(4, 4).v; var n := 0
		for y in 240: for x in 240: n += int(Vector2(x, y).distance_to(mid) > own * 1.2 and img.get_pixel(x, y).v < floor_ * 0.85)
		share.append(100.0 * n / (PI * own * own))
	ok(share[1] >= 50.0, "H6 a dark edge on white paint", "%.0f %% of the size of the ball, with a shadow of its true size %.0f %%" % [share[1], share[0]])
	print("fb_through: %d failed" % bad); quit(1 if bad else 0)
