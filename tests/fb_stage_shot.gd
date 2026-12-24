extends SceneTree
## Pictures of a football pitch (needs a window): godot --path game --rendering-method gl_compatibility -s ../tests/fb_stage_shot.gd -- outprefix pitch [views] [w] [h]
## m: match camera, l r: the same over the goals, t: from high, e f g: at eye height, n: behind the goal, b: from the far side back to the near one, s: a wall close by. Prints draw calls and triangles for each.
const V := {"m": [Vector3(0, 7.2, 15.2), Vector3(0, 0.6, -0.8), 40.0], "l": [Vector3(-6.5, 7.0, 14.6), Vector3(-7.5, 0.6, -0.8), 40.0], "r": [Vector3(6.5, 7.0, 14.6), Vector3(7.5, 0.6, -0.8), 40.0], "t": [Vector3(0, 17, 25), Vector3(0, 0, -3), 40.0],
	"e": [Vector3(-3, 1.6, 5.5), Vector3(6, 1.7, -9), 50.0], "f": [Vector3(4, 1.6, 4), Vector3(-13, 2.0, -5), 50.0], "g": [Vector3(-4, 1.6, 4), Vector3(13, 2.0, -5), 50.0], "n": [Vector3(8.6, 1.5, 2.6), Vector3(13.4, 1.0, -0.4), 50.0], "b": [Vector3(2, 1.7, -6), Vector3(-3, 2.2, 9), 50.0], "s": [Vector3(-2, 1.5, -4.2), Vector3(-3.2, 1.2, -9), 50.0],
	"k": [Vector3(0, 6.0, 13.0), Vector3(0, 0.8, -1.5), 45.0], "x": [Vector3(0, 12, 6), Vector3(0, 6, -20), 60.0]}
var n := 0; var cam := Camera3D.new(); var views := "mlrefgnbs"; var a: PackedStringArray; var st: FbStage; var vp := SubViewport.new()
func _initialize() -> void:
	a = OS.get_cmdline_user_args(); if a.size() > 2: views = a[2]
	root.size = Vector2i(320, 160); vp.size = Vector2i(int(a[3]) if a.size() > 3 else 844, int(a[4]) if a.size() > 4 else 390); vp.msaa_3d = Viewport.MSAA_2X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	vp.add_child(cam); cam.far = 200; cam.current = true; st = FbStage.new(); vp.add_child(st); st.build(a[1])
func _process(_d: float) -> bool:
	var i := n / 5; if i >= views.length(): return true
	var v: Array = V[views[i]]
	if n % 5 == 0: cam.fov = v[2]; cam.look_at_from_position(v[0], v[1])
	if n % 5 == 4: vp.get_texture().get_image().save_png("%s_%s.png" % [a[0], views[i]]); print(views[i], " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	n += 1; return false
