extends SceneTree
## godot --path game -s ../tests/shot_stage.gd -- outprefix court   Four fixed views of a court without a match.
var n := 0
var cam := Camera3D.new()
const V := [[Vector3(0, 5.2, 13), Vector3(0, 1.4, 1)], [Vector3(-5, 1.7, 7), Vector3(3, 2.2, -4)], [Vector3(5, 1.7, 3), Vector3(-6, 1.8, -5)], [Vector3(0, 14, 24), Vector3(0, 2, -4)]]
func _initialize() -> void:
	root.size = Vector2i(1280, 640); root.add_child(Stage.new().build(OS.get_cmdline_user_args()[1])); root.add_child(Hoop.new()); root.add_child(cam); cam.fov = 46; cam.far = 160; cam.current = true
func _process(_d: float) -> bool:
	if n % 4 == 0 and n / 4 < 4: cam.look_at_from_position(V[n / 4][0], V[n / 4][1])
	if n % 4 == 3: root.get_texture().get_image().save_png("%s%d.png" % [OS.get_cmdline_user_args()[0], n / 4])
	n += 1
	if n == 16: print("draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	return n >= 16
