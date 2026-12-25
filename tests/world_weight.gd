extends SceneTree
## godot --path game --rendering-method gl_compatibility --resolution 844x390 -s ../tests/world_weight.gd [-- part/of [place ...]]   (needs a window) What the street of Tap Seac and every other ground cost: from many places and to eight sides, triangles and orders to the renderer with everything on.
## Limits: 220,000 triangles and 80 orders in a frame (a match of the basketball game: 287,000 measured on 2026-12-24). part/of splits the places between runs that work side by side.
const TRIS := 220000
const DRAWS := 80
var e: Explore
func _initialize() -> void: _go.call_deferred()
func frame() -> void: e.tick(); e.view._process(1.0 / 60.0); e._process(1.0 / 60.0); await process_frame
func _go() -> void:
	var arg := (OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "0/1").split("/"); var part := int(arg[0]); var of := int(arg[1]); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); SaveGame.path = "user://test_world_weight%d.json" % part; SaveGame.load_all(); seed(5); var bad := false; var only := OS.get_cmdline_user_args().slice(1)
	for id: String in Street.places(): if only.is_empty() or id in only: bad = await _one(id, arg, part, of) or bad
	print("world_weight: ", "FAIL" if bad else "PASS"); quit(1 if bad else 0)
func _one(id: String, arg: PackedStringArray, part: int, of: int) -> bool:
	if e: e.queue_free(); await process_frame; await process_frame
	e = Explore.new(); root.add_child(e); e.setup("lok", id, "", Journey.fresh("lok")); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"; e.view.auto.set_process(false); for i in 30: await frame()
	e.clock = 60.0; e.hint_t = 60.0          # the sign of the arrival and the hint have gone
	var worst := [0, 0]; var at := ["", ""]; var n := 0; var over := 0; var sum := 0; var many := 0; var draws := 0; var k := 0; var A: Array = e.street.plan.area; var x: float = A[0] + 1.0
	while x < A[2]:
		var z: float = A[1] + 1.0
		while z < A[3]:
			k += 1; var q := e.street.push(Vector2(x, z), Explore.BODY)
			if k % of == part and e._inside(q) and q.distance_to(Vector2(x, z)) < 1.5:
				for i in 8:
					e._stand(q, TAU * i / 8.0, TAU * i / 8.0); for j in 3: await frame()
					var v := [int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]; n += 1; sum += v[0]; over += int(v[0] > TRIS); draws += v[1]; many += int(v[1] > DRAWS)
					for w in 2: if v[w] > worst[w]: worst[w] = v[w]; at[w] = "x %.1f z %.1f yaw %d" % [q.x, q.y, 45 * i]
			z += 4.0
		x += 4.0
	print("world_weight %s part %s: %d views, triangles: mean %d, most %d (%s), %d views over %d; orders: mean %d, most %d (%s), %d views over %d" % [id, "/".join(arg), n, sum / maxi(n, 1), worst[0], at[0], over, TRIS, draws / maxi(n, 1), worst[1], at[1], many, DRAWS]); return n == 0 or worst[0] == 0 or worst[0] > TRIS or worst[1] > DRAWS
