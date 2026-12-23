extends SceneTree
## Which triangles of a court can be seen at all (CR-033)? Every triangle gets a colour of its own; the court is drawn from everywhere a camera can stand and the colours that appear are kept.
## Usage: godot --path game --rendering-method gl_compatibility -s ../tools/pipeline/cull.gd -- <court> <out.bin>; env.py cull <court> does the rest.
const W := 1600
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var arg := OS.get_cmdline_user_args(); var m := Stage._mesh("res://assets/env/%s.stg" % arg[0]); root.size = Vector2i(64, 64); root.msaa_3d = Viewport.MSAA_DISABLED
	var vp := SubViewport.new(); vp.size = Vector2i(W, W); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.own_world_3d = true; root.add_child(vp)
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; e.environment = env; vp.add_child(e)
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_back; varying flat vec3 id; void vertex() { id = COLOR.rgb; } void fragment() { ALBEDO = id; }"
	var mat := ShaderMaterial.new(); mat.shader = sh; var n := 1; var first := {}
	for k: String in ["solid", "back", "paving"]:
		if not m.has(k): continue
		var a: Array = (m[k] as ArrayMesh).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var p := PackedVector3Array(); var c := PackedColorArray(); first[k] = n
		for i in ix.size(): p.append(v[ix[i]]); var q := n + i / 3; c.append(Color8(128 + (q & 63) * 2, 128 + (q >> 6 & 63) * 2, 128 + (q >> 12) * 2))          # bright only: the dark levels do not come back from a viewport as they were sent
		n += ix.size() / 3; var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = p; b[Mesh.ARRAY_COLOR] = c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mat; vp.add_child(mi)
	assert(n <= 262144, "more triangles than colours")
	var cam := Camera3D.new(); cam.fov = 90; cam.near = 0.05; cam.far = 240; vp.add_child(cam); cam.current = true; var out := FileAccess.open(arg[1], FileAccess.WRITE); out.store_line(JSON.stringify(first.merged({"end": n}))); var shots := 0
	var views := []          # [from, yaw, fov]: all round from the court, and finer to the front from where the match is seen
	for y: float in [0.6, 1.9, 4.5]:
		for x: float in [-9.0, -3.0, 3.0, 9.0]:
			for z: float in [-2.5, 3.0, 8.5, 14.5]:
				for d in 4: views.append([Vector3(x + 0.31 * y, y, z - 0.27 * y), PI * 0.5 * d, 90.0])
	for y: float in [2.4, 4.4, 6.0]:
		for x: float in [-6.0, 0.0, 6.0]:
			for z: float in [12.0, 16.5]:
				for d in [-1, 0, 1]: views.append([Vector3(x, y, z), 0.70 * d, 42.0])
	for w: Array in views:
		cam.fov = w[2]; cam.position = w[0]; cam.rotation = Vector3(0.10 if w[2] > 50.0 else 0.0, w[1], 0); await process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.store_buffer(im.get_data()); shots += 1
	print("cull: %d pictures" % shots); quit()
