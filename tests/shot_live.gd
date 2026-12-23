extends SceneTree
## godot --path game --rendering-method gl_compatibility -s ../tests/shot_live.gd -- court [picture prefix]     Needs a window; about 20 s.
## Draws nothing but the falling leaves and looks for a leaf that is pulled into a line across the picture (KI-53): at the start of a match and after 1, 5, 20 and 55 minutes.
const W := 1024
const H := 480
const AT := [2.0, 60.0, 300.0, 1200.0, 3300.0]
const N := 420                             # pictures from each moment on, 1/60 s apart
var mat: ShaderMaterial
var i := 0
var bad := {}
var worst := 0
func _initialize() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.size = Vector2i(W, H); RenderingServer.set_default_clear_color(Color.BLACK)
	var a := OS.get_cmdline_user_args(); var st := Stage.new().build(a[0]); mat = st.live_mat; var keep := ArrayMesh.new()
	for c in st.get_children(): if c is MeshInstance3D and c.material_override == mat:
		var s: Array = c.mesh.surface_get_arrays(0); var uv: PackedVector2Array = s[Mesh.ARRAY_TEX_UV]; var ix: PackedInt32Array = s[Mesh.ARRAY_INDEX]; var out := PackedInt32Array()
		for k in ix.size(): if floorf(uv[ix[k - k % 3]].y + 0.001) == 8.0: out.append(ix[k])
		s[Mesh.ARRAY_INDEX] = out; keep.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); print(a[0], ": ", out.size() / 6, " leaves")
	var m := MeshInstance3D.new(); m.mesh = keep; m.material_override = mat; m.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400)); root.add_child(m); st.free()
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 46; cam.far = 160; cam.look_at_from_position(Vector3(0, 5.2, 13), Vector3(0, 1.4, 1)); cam.current = true
func _process(_d: float) -> bool:
	if i > 0:
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_L8); var b := im.get_data(); var w := im.get_width(); var top := 0; var at: float = AT[(i - 1) / N]
		if b.count(0) < b.size(): for y in im.get_height(): top = maxi(top, w - b.slice(y * w, y * w + w).count(0))
		worst = maxi(worst, top * 100 / w)
		if top * 5 > w:
			bad[at] = int(bad.get(at, 0)) + 1
			if OS.get_cmdline_user_args().size() > 1 and bad[at] == 1: im.save_png("%s%d.png" % [OS.get_cmdline_user_args()[1], int(at)])
	if i >= AT.size() * N:
		for t: float in AT: print("from %4d s: %d of %d pictures with a line" % [int(t), int(bad.get(t, 0)), N])
		print("live %s: widest row %d %%, %d bad pictures  %s" % [OS.get_cmdline_user_args()[0], worst, bad.values().reduce(func(x: int, y: int) -> int: return x + y, 0), "FAIL" if bad else "PASS"]); quit(1 if bad else 0); return true
	mat.set_shader_parameter("now", AT[i / N] + (i % N) / 60.0); i += 1; return false
