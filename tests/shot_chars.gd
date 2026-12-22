extends SceneTree
## godot --path game -s ../tests/shot_chars.gd -- out.png id,id [yaw] [zoom_head] [tpose]
var n := 0
var out := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var ids := a[1].split(","); var yaw := float(a[2]) if a.size() > 2 else 25.0; var zoom := a.size() > 3 and a[3] == "1"
	root.size = Vector2i(1600, 900)
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8d97a8"); w.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 35, 0); sun.light_energy = 0.84; sun.shadow_enabled = true; w.add_child(sun)
	var x := -(ids.size() - 1) * 0.5
	for i in ids.size():
		var c := CharModel.new().build(ids[i]); w.add_child(c); c.position = Vector3((x + i) * (1.25 if not zoom else 0.55), 0, 0); c.rotation_degrees.y = yaw
		if zoom: c.position.y = 1.65 - c.head.eye; c.expression(i % 4 if a.size() > 4 else 0)
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 20 if not zoom else 12
	cam.position = Vector3(0, 1.1, 8.2) if not zoom else Vector3(0, 1.66, 7.0 if ids.size() > 3 else 3.6); cam.look_at_from_position(cam.position, Vector3(0, 1.05 if not zoom else 1.64, 0)); cam.current = true
func _process(_d: float) -> bool:
	n += 1
	if n == 4: root.get_texture().get_image().save_png(out); quit()
	return false
