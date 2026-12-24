extends SceneTree
## Which triangles round a football pitch can be seen at all? As tools/pipeline/cull.gd, with the places where a camera of the football match can stand. No test: a step of the build.
## Usage: godot --path game --rendering-method gl_compatibility -s ../tests/fb_stage_cull.gd -- <pitch> <out.bin>; fb_<pitch>.py cull <out.bin> does the rest.
const W := 1600
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var arg := OS.get_cmdline_user_args(); var m := Stage._mesh("res://assets/fb/%s.stg" % arg[0]); root.size = Vector2i(64, 64); root.msaa_3d = Viewport.MSAA_DISABLED
	var vp := SubViewport.new(); vp.size = Vector2i(W, W); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.own_world_3d = true; root.add_child(vp)
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; e.environment = env; vp.add_child(e)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_back; varying flat vec3 id; void vertex() { id = COLOR.rgb; } void fragment() { ALBEDO = id; }"
	var mat := ShaderMaterial.new(); mat.shader = sh; var both := ShaderMaterial.new(); both.shader = Shader.new(); both.shader.code = sh.code.replace("cull_back", "cull_disabled"); var trees: MeshInstance3D; var n := 1; var first := {}
	var folk := []          # people in three poses: as they stand, half way up, both arms in the air
	for k: String in ["solid", "back", "paving", "live", "crowd"]:          # of what moves only the trees: the number of the others is not looked at
		if not m.has(k): first[k] = n; continue          # env.py asks where the paving begins
		var a: Array = (m[k] as ArrayMesh).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var p := PackedVector3Array(); var c := PackedColorArray(); first[k] = n
		for i in ix.size(): p.append(v[ix[i]]); var q := n + i / 3; c.append(Color8(128 + (q & 63) * 2, 128 + (q >> 6 & 63) * 2, 128 + (q >> 12) * 2))          # bright only: the dark levels do not come back from a viewport as they were sent
		if k == "live": var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; for i in ix.size(): if int(uv[ix[i - i % 3]].y + 0.001) != 1: p[i] = Vector3(0, -50, 0)
		n += ix.size() / 3; var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_COLOR] = c; var u: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0] if k == "crowd" else PackedFloat32Array()
		for go: float in [0.0, 0.5, 1.0] if k == "crowd" else [0.0]:
			if go > 0.0: for i in ix.size(): p[i] = v[ix[i]] + Vector3(u[ix[i] * 4], u[ix[i] * 4 + 1], u[ix[i] * 4 + 2]) * go
			b[Mesh.ARRAY_VERTEX] = p; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = both if k == "live" else mat; vp.add_child(mi); if k == "crowd": folk.append(mi)
			if k == "live": trees = mi
	assert(n <= 262144, "more triangles than colours")
	# the boards hide the legs of those who stand behind them; the near boards are not there for a camera outside
	var g := FbPitch.GOAL_W * 0.5 + FbPitch.POST * 2.0; var xl := FbPitch.HALF_L; var zw := FbPitch.HALF_W
	for q: Array in [[Vector3(-xl, 0, -zw), Vector3(xl, 0, -zw)], [Vector3(xl, 0, -zw), Vector3(xl, 0, -g)], [Vector3(xl, 0, g), Vector3(xl, 0, zw)], [Vector3(-xl, 0, -zw), Vector3(-xl, 0, -g)], [Vector3(-xl, 0, g), Vector3(-xl, 0, zw)]]:
		var up := Vector3(0, FbPitch.BOARD_H - 0.04, 0); var bm := ArrayMesh.new(); var ba := []; ba.resize(Mesh.ARRAY_MAX); ba[Mesh.ARRAY_VERTEX] = PackedVector3Array([q[0], q[1], q[1] + up, q[0], q[1] + up, q[0] + up]); ba[Mesh.ARRAY_COLOR] = PackedColorArray([Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK, Color.BLACK]); bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ba); var bi := MeshInstance3D.new(); bi.mesh = bm; bi.material_override = both; vp.add_child(bi)
	var cam := Camera3D.new(); cam.fov = 90; cam.near = 0.05; cam.far = 240; vp.add_child(cam); cam.current = true; var out := FileAccess.open(arg[1], FileAccess.WRITE); out.store_line(JSON.stringify(first.merged({"end": n}))); var shots := 0
	var views := []          # [from, yaw, fov]: all round from the court, and finer to the front from where the match is seen
	for y: float in [0.6, 1.9, 4.2]:                              # from everywhere on the pitch, all round
		for x: float in [-12.0, -4.0, 4.0, 12.0]:
			for z: float in [-6.4, 0.0, 6.4]:
				for d in 4: views.append([Vector3(x + 0.31 * y, y, z - 0.27 * y), PI * 0.5 * d, 90.0, 0.10])
	for v: Array in [[5.5, 12.0, -0.30], [7.0, 15.0, -0.36], [8.5, 17.0, -0.40]]:          # the match camera: height, distance, how far it looks down
		for x: float in [-8.0, 0.0, 8.0]:
			for d in [-1, 0, 1]: views.append([Vector3(x, v[0], v[1]), 0.62 * d, 44.0, v[2]])
	for x: float in [-10.0, 0.0, 10.0]: views.append([Vector3(x, 13.0, 21.0), -0.03 * x, 50.0, -0.50])          # from above, before the match
	for w: Array in views:
		cam.fov = w[2]; cam.position = w[0]; cam.rotation = Vector3(w[3], w[1], 0); 
		for go in range(-1, 3):                                # first the court without what moves, so that nobody hides a hole in a wall
			if go > 0 and w[1] == PI: break          # nobody sits behind the camera's end
			if trees: trees.visible = go >= 0
			for i in folk.size(): folk[i].visible = i == go
			if go == 0: cam.position = w[0]
			await process_frame; await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.store_buffer(im.get_data()); shots += 1
	print("cull: %d pictures" % shots); quit()
