extends SceneTree
## godot --path game -s ../tests/world_shot_map.gd -- outdir WxH who script [progress.json]   Pictures of the map. Script: comma list of wait:<frames> | sec:<seconds> | go:<place> | put:<place> | step:<l|r|u|d> | pan:<x>:<z> | fov:<degrees> | all (overview) | stop:<place> (opened at a bus stop) | pick:<place> | ride:<place> | card | tap:<x>:<y> | snap:<name> | lang:<en> | perf
var map: WorldMap
var q: Array = []
var out := ""
var hold := 5
var until := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var wh := a[1].split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); DisplayServer.window_set_size(root.size); q = Array(a[3].split(",")); SaveGame.path = "user://test_world_map.json"; SaveGame.load_all(); root.msaa_3d = Viewport.MSAA_4X
	if "lang:en" in q: Tx.set_lang("en")
	var d := Journey.fresh(a[2]); if a.size() > 4: d = Journey.mend(JSON.parse_string(FileAccess.get_file_as_string(a[4])), a[2])
	for x: String in q: if x.begins_with("stop:"): WorldMap.from = x.substr(5); d.at = WorldMap.from
	var t := Time.get_ticks_msec(); map = WorldMap.new(); root.add_child.call_deferred(map); map.setup.call_deferred(a[2], d); (func() -> void: print("map built in %d ms" % (Time.get_ticks_msec() - t))).call_deferred()
	map.play.connect(func(c: Dictionary) -> void: print("PLAY ", c)); map.explore.connect(func(p: String, w: String) -> void: print("EXPLORE ", p, " ", w)); map.closed.connect(func() -> void: print("CLOSED"))
func _process(_d: float) -> bool:
	hold -= 1
	if hold > 0 or Time.get_ticks_msec() < until: return false
	if q.is_empty(): quit(); return false
	var s: PackedStringArray = q.pop_front().split(":"); hold = 2
	match s[0]:
		"go": map.go(s[1])
		"put": map.at = s[1]; map.look = s[1]; map.d.at = s[1]; map.pos = map._node_at(s[1]); map.focus = map.pos; map._card()
		"step": map.step({"l": Vector2.LEFT, "r": Vector2.RIGHT, "u": Vector2.UP, "d": Vector2.DOWN}[s[1]])
		"pan": map.pan = Vector3(float(s[1]), 0, float(s[2]))
		"fov": map.cam.fov = float(s[1])
		"all": map.overview()
		"card": map._enter_card()
		"pick": map.look = s[1]; map._card()
		"ride": map.ride(s[1])
		"wait": hold = int(s[1])
		"sec": until = Time.get_ticks_msec() + int(float(s[1]) * 1000.0)
		"tap": for down: bool in [true, false]: var e := InputEventScreenTouch.new(); e.index = 0; e.position = Vector2(float(s[1]), float(s[2])); e.pressed = down; Input.parse_input_event(e)
		"snap": root.get_texture().get_image().save_png("%s/%s.png" % [out, s[1]])
		"perf": print("draw %d  tris %d  objects %d  fps %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.TIME_FPS)])
	return false
