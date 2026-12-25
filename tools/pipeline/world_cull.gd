extends SceneTree
## Which triangles of the free-roam street can be seen by somebody who walks there? The same way as cull.gd: every triangle has a colour of its own, the colours that appear stay. The court of the match is looked at in the same way; what of it can be seen goes into a list, its own file stays as it is.
## Usage: godot --path game --rendering-method gl_compatibility -s ../tools/pipeline/world_cull.gd -- <place> <file>; world_street.py cull reads the file: a line of JSON, then for every picture its length (32 bit) and the zlib data, at the end the length 0.
## An ordinary file and not a pipe: Godot opens only ordinary files.
const W := 1024
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var arg := OS.get_cmdline_user_args(); var m := Stage._mesh("res://assets/world/street_%s.stg" % arg[0]); var c0 := Stage._mesh("res://assets/env/macau.stg"); root.size = Vector2i(64, 64); root.msaa_3d = Viewport.MSAA_DISABLED; var st := Street.new(arg[0])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var vps: Array[SubViewport] = []; var cams: Array[Camera3D] = []; var vp := SubViewport.new(); vp.own_world_3d = true          # four pictures in every frame, one to each side
	for i in 4: var v := vp if i == 0 else SubViewport.new(); v.size = Vector2i(W, W); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_DISABLED; root.add_child(v); vps.append(v); var c := Camera3D.new(); c.fov = 90; c.near = 0.05; c.far = 260; v.add_child(c); c.current = true; cams.append(c)
	for i in range(1, 4): vps[i].world_3d = vp.find_world_3d()
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; e.environment = env; vp.add_child(e)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_back; varying flat vec3 id; void vertex() { id = COLOR.rgb; } void fragment() { ALBEDO = id; }"; var mat := ShaderMaterial.new(); mat.shader = sh; var n := 1; var first := {}
	var dark := ShaderMaterial.new(); dark.shader = Shader.new(); dark.shader.code = "shader_type spatial; render_mode unshaded, cull_back; void fragment() { ALBEDO = vec3(0.0); }"; var o := MeshInstance3D.new(); o.mesh = c0.back; o.material_override = dark; o.visible = false; vp.add_child(o); m["court"] = c0.solid          # the fourth side of the match is not there when one walks
	for k: String in m:
		if not m[k] is Mesh or not (k.begins_with("solid") or k in ["floor_paving", "court"]): continue
		var a: Array = (m[k] as ArrayMesh).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var p := PackedVector3Array(); var c := PackedColorArray(); first[k] = n
		for i in ix.size(): p.append(v[ix[i]]); var q := n + i / 3; c.append(Color8(128 + (q & 63) * 2, 128 + (q >> 6 & 63) * 2, 128 + (q >> 12) * 2))
		n += ix.size() / 3; var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_COLOR] = c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mat; vp.add_child(mi)
	assert(n <= 262144, "more triangles than colours")
	await process_frame; var out := FileAccess.open(arg[1], FileAccess.WRITE)
	if out == null: printerr("ERROR: cannot write ", arg[1]); quit(1); return
	var spots: Array = []; var A: Array = st.plan.area; var x: float = A[0]
	while x <= A[2]:
		var z: float = A[1]
		while z <= A[3]:
			var q := st.push(Vector2(x, z), 0.28); if q.distance_to(Vector2(x, z)) < 1.4 and q.x >= A[0] and q.x <= A[2] and q.y <= A[3]: spots.append(q)
			z += 3.3
		x += 3.3
	out.store_line(JSON.stringify(first.merged({"end": n, "at": spots.map(func(q: Vector2) -> Array: return [q.x, q.y])}))); var shots := 0          # at: where the pictures were taken, twelve from every spot
	for q: Vector2 in spots:
		for y: float in [0.8, 2.3, 3.4]:
			for d in 4: cams[d].position = Vector3(q.x, y, q.y); cams[d].rotation = Vector3(0.22 if y < 2.0 else -0.10, PI * 0.5 * d + y, 0)
			await RenderingServer.frame_post_draw
			for d in 4: var im := vps[d].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var pack := im.get_data().compress(FileAccess.COMPRESSION_DEFLATE); out.store_32(pack.size()); out.store_buffer(pack); shots += 1
	out.store_32(0); out.close(); print("cull: %d pictures" % shots); quit()
