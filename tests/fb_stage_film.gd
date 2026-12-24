extends SceneTree
## A short film with a moving camera, and what flickers in it (needs a window): godot --path game --rendering-method gl_compatibility -s ../tests/fb_stage_film.gd -- outprefix pitch [w] [h]
## The camera slides by a fraction of a pixel per frame and nothing else moves. A picture that is stable changes by very little then; thin lines that jump, and two faces in one place, change a lot.
## A line that wanders over a pixel makes it brighter and darker again: one turn. Flicker turns again and again: a pixel counts when it jumps by more than a tenth in the other direction three times or more.
## Prints the share of such pixels and saves a map of them (white), with the largest single change behind it (grey). Measured on a Mac; nobody has measured that on a phone.
const N := 20
const SHOTS := {"match": [Vector3(0, 7.2, 15.2), Vector3(0, 0.6, -0.8), 40.0, Vector3(0.012, 0, 0)], "rise": [Vector3(0, 7.2, 15.2), Vector3(0, 0.6, -0.8), 40.0, Vector3(0, 0.009, 0.004)], "eye": [Vector3(-3, 1.6, 5.5), Vector3(4, 1.9, -9), 50.0, Vector3(0.006, 0.001, 0)]}
var n := 0; var a: PackedStringArray; var vp := SubViewport.new(); var cam := Camera3D.new(); var st: Stage; var pics: Array[Image] = []
func _initialize() -> void:
	a = OS.get_cmdline_user_args(); root.size = Vector2i(320, 160); vp.size = Vector2i(int(a[2]) if a.size() > 2 else 844, int(a[3]) if a.size() > 3 else 390); vp.msaa_3d = Viewport.MSAA_2X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(cam); cam.far = 200; cam.current = true; st = (FbStage.new() if FbStage.has(a[1]) else Stage.new()); vp.add_child(st); st.build(a[1])          # a basketball court too, to compare with
	for c in st.get_children(): if c is MeshInstance3D and (c as MeshInstance3D).material_override in [st.live_mat, st.crowd_mat]: c.visible = false          # they move by themselves
	if not FbStage.has(a[1]): vp.add_child(Hoop.new())
func _process(_d: float) -> bool:
	var s := n / (N + 4); if s >= SHOTS.size(): return true
	var k: String = SHOTS.keys()[s]; var v: Array = SHOTS[k]; var i := n % (N + 4); var off: Vector3 = (v[3] as Vector3) * maxi(0, i - 3); st.set_process(true); cam.fov = v[2]; cam.look_at_from_position((v[0] as Vector3) + off, (v[1] as Vector3) + off)
	if i >= 4: pics.append(vp.get_texture().get_image())
	n += 1
	if pics.size() == N: _judge(k); pics.clear()
	return false
func _judge(k: String) -> void:
	var w := pics[0].get_width(); var h := pics[0].get_height(); var raw: Array[PackedByteArray] = []; for p in pics: p.convert(Image.FORMAT_L8); raw.append(p.get_data())
	var out := Image.create(w, h, false, Image.FORMAT_L8); var bad := 0; var sum := 0.0
	for y in h: for x in w:
		var o := y * w + x; var turns := 0; var last := 0; var most := 0
		for i in range(1, N): var d := raw[i][o] - raw[i - 1][o]; sum += absf(d); if absi(d) > 25: turns += 1 if last != 0 and signi(d) != last else 0; last = signi(d); most = maxi(most, absi(d))
		if turns > 2: bad += 1; out.set_pixel(x, y, Color(1, 1, 1))
		else: out.set_pixel(x, y, Color.from_hsv(0, 0, most / 255.0))
	out.save_png("%s_%s_flicker.png" % [a[0], k]); print("%s: mean change per frame %.2f of 255, flickering pixels %.3f %%" % [k, sum / float(w * h * (N - 1)), 100.0 * bad / float(w * h)])
