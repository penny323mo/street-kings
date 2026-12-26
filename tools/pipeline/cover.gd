extends SceneTree
## The two figures of the loading page (CR-087 FS-02), cut out, from the game itself: a dunk and a shot with a football, played by the simulation. tools/pipeline/cover.py makes the pictures for the page of them.
## godot --path game --resolution 900x900 -s ../tools/pipeline/cover.gd -- OUTDIR WHO ball|foot FIRST LAST STEP YAW [FOV LOW SIZE]          LOW: how far the camera goes down, SIZE: heights of the figure in the picture
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); SaveGame.path = "user://cover.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Engine.max_fps = 0; var foot := a[2] == "foot"
	var v: HeroView = FbHero.new(Vector2(900, 900)) if foot else HeroView.new(Vector2(900, 900)); root.add_child(v); v.size = Vector2(900, 900); v.vp.size = Vector2i(900, 900); v.show_char(a[1]); v.set_process(false); var yaw := float(a[6]); v.cam.fov = float(a[7]) if a.size() > 7 else 24.0; var low := float(a[8]) if a.size() > 8 else 0.0; var room := float(a[9]) if a.size() > 9 else 1.9
	var step_ := 1.0 / 60.0; var h: float = Roster.by_id(a[1]).height
	if foot:
		var g: FbRunner = (v as FbHero).game; g.sim.players[0].pos = Vector2(1.0, 0.0); g.sim.ball.place(Vector2(1.5, 0.0)); g._snap(); g._snap()
		g.human_input = func(it: FbIntent) -> void: it.move = Vector2(1, 0.1); it.sprint = true; it.shoot = g.sim.tick > 24 and g.sim.tick < 58
	else:
		v.run.human_input = func(it: Intent) -> void: it.move = -v.sim.players[0].pos.normalized(); it.sprint = true; it.shoot = v.sim.tick > 40 and v.sim.tick < 100
	for i in int(a[4]) + 1:
		v.left_over = 0.0; v._process(step_ + 0.0001); var p := v.model.position; v.rig.transform = Transform3D(Basis(Vector3.UP, v.model.rotation.y + yaw), p); var far := h * room / (2.0 * tan(deg_to_rad(v.cam.fov * 0.5))); v.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, h * (0.55 - low), far)).looking_at(Vector3(0, h * 0.55, 0), Vector3.UP)
		if i >= int(a[3]) and (i - int(a[3])) % int(a[5]) == 0: await process_frame; await RenderingServer.frame_post_draw; v.vp.get_texture().get_image().save_png("%s/%s_%s_%03d.png" % [a[0], a[2], a[1], i])
	print("done"); quit()
