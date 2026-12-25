extends SceneTree
## godot --path game -s ../tests/world_shot_street.gd -- outdir WxH who script [progress.json]   Pictures of the free-roam street, by a clock of its own so that a slow Mac shows the same.
## Script: comma list of run:<seconds>:<stick x>:<stick y> (y up is -1) | at:<x>:<z>:<yaw in degrees, 180 is north> | look:<yaw>:<pitch> | act | dev:<keys|pad|touch> | shoot:<ticks held> | snap:<name> | perf | lang:en | in:<place> | by:bus | top:<x>:<z>:<height> | eye:<x>:<y>:<z>:<x>:<y>:<z> (from, to: a close look) | plain (the lighter bodies of a weaker device) | cage (somebody waits there) | clock:<seconds since he came>
var e: Explore; var q: Array = []; var out := ""; var hold := 0; var stick := Vector2.ZERO; var left := 0; var trig := 0; var above := Vector3.ZERO; var to := Vector3.ZERO; var plain := false
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var wh := a[1].split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); DisplayServer.window_set_size(root.size); q = Array(a[3].split(",")); SaveGame.path = "user://test_world_street.json"; SaveGame.load_all(); seed(4)
	if "lang:en" in q: Tx.set_lang("en")
	if "cage" in q: Places._pitch_ids = ["tapseac"]          # as if the football ground were there already
	var d := Journey.fresh(a[2]); if a.size() > 4: d = Journey.mend(JSON.parse_string(FileAccess.get_file_as_string(a[4])), a[2])
	var place := "tapseac"; for w: String in q: if w.begins_with("in:"): place = w.split(":")[1]
	if "by:bus" in q: Explore.came = "bus"
	var t := Time.get_ticks_msec(); e = Explore.new(); root.add_child(e); e.setup(a[2], place, "", d); print("street built in %d ms" % (Time.get_ticks_msec() - t)); e.set_physics_process(false); e.run.fixed_alpha = 1.0; e.set_process(false); e.view.set_process(false)
	e.play.connect(func(c: Dictionary) -> void: print("PLAY ", c)); e.map.connect(func() -> void: print("MAP ", e.d.street)); hold = 4
func _steer() -> void: e.pad.stick_id = 1 if stick != Vector2.ZERO and not e.with_ball else TouchControls.NONE; e.pad.stick_v = stick; e.touch.stick_id = 1 if stick != Vector2.ZERO and e.with_ball else TouchControls.NONE; e.touch.stick_v = stick
func _process(_dt: float) -> bool:
	if e == null: return false
	if left > 0:
		left -= 1; _steer(); if trig > 0: trig -= 1; if trig == 0: e.touch.held.clear()
		e.tick(); e.view._process(1.0 / 60.0); e._process(1.0 / 60.0); if left == 0: stick = Vector2.ZERO; _steer()
		return false
	hold -= 1; if above == Vector3.ZERO: e.view._process(0.001); e._process(0.001)
	if hold > 0: return false
	if above != Vector3.ZERO: e.view.cam.look_at_from_position(above, Vector3(above.x, 0, above.z - above.y * 0.6) if to == Vector3.ZERO else to)
	if q.is_empty(): quit(); return false
	var s: PackedStringArray = q.pop_front().split(":"); hold = 2
	match s[0]:
		"run": left = int(float(s[1]) * 60.0); stick = Vector2(float(s[2]), float(s[3])) if s.size() > 3 else Vector2.ZERO
		"at": e.close_sheet(); e._stand(Vector2(float(s[1]), float(s[2])), deg_to_rad(float(s[3])), deg_to_rad(float(s[3]))); left = 20
		"look": e.view.yaw = deg_to_rad(float(s[1])); e.view.pitch = float(s[2]); e.view.jump(); hold = 3
		"act": e.act(); hold = 3
		"talk": e.view.jump(); e.talk(s[1]); left = 70
		"see": e.look(Journey.stories().filter(func(k: Dictionary) -> bool: return k.id == s[1])[0]); left = 70
		"dev": e.device = s[1]
		"shoot": e.touch.held[5] = {"b": "shoot", "o": Vector2.ZERO, "used": false, "ball": true, "age": 0}; trig = int(s[1]); left = trig + 1
		"clock": e.clock = float(s[1]); hold = 3
		"hide":
			match s[1]:
				"crewshadow": for c: Dictionary in e.crew: c.model.mesh.cast_shadow = 0
				"meshadow": e.view.chars[0].mesh.cast_shadow = 0
				"outline": for c: Dictionary in e.crew: c.model.outline(false)
				"crew": for c: Dictionary in e.crew: c.model.visible = false
				"crowd": e.stage.people.visible = false
				"me": e.view.chars[0].scale = Vector3.ZERO
				"solid": for c in e.stage.get_children(): if c is MeshInstance3D: c.visible = false
				"shadow": for l in get_nodes_in_group("sun"): l.shadow_enabled = false
				"simple": e.stage.simple(true)
			hold = 4
		"plain": plain = true
		"eye": above = Vector3(float(s[1]), float(s[2]), float(s[3])); to = Vector3(float(s[4]), float(s[5]), float(s[6])); hold = 3; e.view.cam.look_at_from_position(above, to); e.scene.lod.step(above, plain); if e.scene.blocks != null: e.scene.blocks.step(above)          # what is drawn finely goes by this eye, not by him
		"top": to = Vector3.ZERO; above = Vector3(float(s[1]), float(s[3]), float(s[2])); hold = 3
		"snap": print(s[1], " ", e.state(), " cam ", e.view.cam.position.snappedf(0.1), " word ", e.pad.word); root.get_texture().get_image().save_png("%s/%s.png" % [out, s[1]])
		"perf": print("draw %d  tris %d  fps %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second()])
	return false
