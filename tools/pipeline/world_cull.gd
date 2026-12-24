extends SceneTree
## Which triangles of the free-roam street can be seen by somebody who walks there? The same way as cull.gd: every triangle has a colour of its own, the colours that appear stay. The court of the match hides things, but is not cut again.
## Usage: godot --path game --rendering-method gl_compatibility -s ../tools/pipeline/world_cull.gd -- <place> <a pipe>; world_street.py cull reads the pictures from the pipe while they are drawn.
const W := 1024
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var arg := OS.get_cmdline_user_args(); var m := Stage._mesh("res://assets/world/street_%s.stg" % arg[0]); var c0 := Stage._mesh("res://assets/env/macau.stg"); root.size = Vector2i(64, 64); root.msaa_3d = Viewport.MSAA_DISABLED; var st := Street.new(arg[0])
	var vp := SubViewport.new(); vp.size = Vector2i(W, W); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.own_world_3d = true; root.add_child(vp)
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; e.environment = env; vp.add_child(e)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_back; varying flat vec3 id; void vertex() { id = COLOR.rgb; } void fragment() { ALBEDO = id; }"; var mat := ShaderMaterial.new(); mat.shader = sh; var n := 1; var first := {}
	var dark := ShaderMaterial.new(); dark.shader = Shader.new(); dark.shader.code = "shader_type spatial; render_mode unshaded, cull_back; void fragment() { ALBEDO = vec3(0.0); }"; var o := MeshInstance3D.new(); o.mesh = c0.solid; o.material_override = dark; vp.add_child(o)
	for k: String in m:
		if not m[k] is Mesh or not (k.begins_with("solid") or k == "floor_paving"): continue
		var a: Array = (m[k] as ArrayMesh).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var p := PackedVector3Array(); var c := PackedColorArray(); first[k] = n
		for i in ix.size(): p.append(v[ix[i]]); var q := n + i / 3; c.append(Color8(128 + (q & 63) * 2, 128 + (q >> 6 & 63) * 2, 128 + (q >> 12) * 2))
		n += ix.size() / 3; var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_COLOR] = c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mat; vp.add_child(mi)
	assert(n <= 262144, "more triangles than colours")
	var cam := Camera3D.new(); cam.fov = 90; cam.near = 0.05; cam.far = 260; vp.add_child(cam); cam.current = true; var out := FileAccess.open(arg[1], FileAccess.WRITE); out.store_line(JSON.stringify(first.merged({"end": n}))); var shots := 0; var A: Array = st.plan.area; var x: float = A[0]
	while x <= A[2]:
		var z: float = A[1]
		while z <= A[3]:
			var q := st.push(Vector2(x, z), 0.28)
			if q.distance_to(Vector2(x, z)) < 1.4 and q.x >= A[0] and q.x <= A[2] and q.y <= A[3]:
				for y: float in [0.8, 2.3, 3.4]:
					for d in 4:
						cam.position = Vector3(q.x, y, q.y); cam.rotation = Vector3(0.22 if y < 2.0 else -0.10, PI * 0.5 * d + y, 0); await process_frame; await RenderingServer.frame_post_draw
						var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.store_buffer(im.get_data()); shots += 1
			z += 3.3
		x += 3.3
	out.close(); print("cull: %d pictures" % shots); quit()
