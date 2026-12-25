extends SceneTree
## godot --path game --rendering-method gl_compatibility --resolution 320x180 -s ../tests/world_seen.gd [-- place ...]   (needs a window)
## Is he seen? The picture itself is asked, not a ray: he is painted in one flat colour, and what of him is left behind everything else is counted against what there would be of him alone (CR-073, EASE-07). Rays were wrong both ways: they did not know the signs, and they counted what lies before the near plane.
## SEEDS: the ways, 40 stretches of 130 pictures each. MODES: free (the stick is held, the camera swings round), hold (he keeps his way over the ground), cars and bus (see there). EVERY: only one picture in so many is counted, and then a stretch is as long as it can have been at most. LOG=1 writes a line for every picture.
const DT := 1.0 / 60.0
const HIDDEN := 18                         # pictures at a stretch, 0.3 s
const LEAST := 0.10                        # of him: less counts as hidden
const HIM := 1 << 18                       # the layer he alone is on
var bad := 0; var e: Explore; var rng := RandomNumberGenerator.new(); var where := ""
var vps: Array[SubViewport] = []; var cams: Array[Camera3D] = []
func _initialize() -> void: _all.call_deferred()
func make() -> void:
	if e: e.queue_free(); await process_frame; await process_frame
	e = Explore.new(); root.add_child(e); e.setup("lok", where, "", Journey.fresh("lok")); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.stage.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"
	var flat := ShaderMaterial.new(); flat.shader = Shader.new(); flat.shader.code = "shader_type spatial; render_mode unshaded, fog_disabled; void fragment() { ALBEDO = vec3(1.0, 0.0, 1.0); }"
	for n: Node in e.view.chars[0].find_children("*", "MeshInstance3D", true, false): var g := n as MeshInstance3D; if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: g.layers |= HIM; g.material_override = flat
func go(v: Vector2) -> void: e.pad.stick_id = 1 if v != Vector2.ZERO else TouchControls.NONE; e.pad.stick_v = v; e.tick(); e.view._process(DT); e.stage._process(DT); e._process(DT)          # the cars keep the time of the pictures, not of this Mac
## The share of him that is seen, -1 when he is not in the picture at all.
func seen() -> float:
	for c in cams: c.global_transform = e.view.cam.global_transform; c.fov = e.view.cam.fov; c.near = e.view.cam.near; c.far = e.view.cam.far
	await RenderingServer.frame_post_draw; var n := [0, 0]
	for i in 2:
		var im := vps[i].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var D := im.get_data()
		for j in range(0, D.size(), 3): n[i] += int(D[j] > 150 and D[j + 1] < 90 and D[j + 2] > 150)
	return float(n[0]) / n[1] if n[1] > 0 else -1.0
func _way(q: int, hold: bool, every: int) -> void:
	rng.seed = q; seed(q); await make(); var p := e.me(); var A: Array = e.street.plan.area; var row := 0; var longest := 0; var there := ""; var n := 0; var gone := 0; var off := 0; var log_ := OS.has_environment("LOG")
	for part in 40:
		if part % 4 == 0: var s := Vector2(rng.randf_range(A[0], A[2]), rng.randf_range(A[1], A[3])); e._stand(e.street.push(s, Explore.BODY), 0.0, rng.randf() * TAU); if not e._inside(p.pos): e._stand(Vector2(e.street.plan.spawn[""][0], e.street.plan.spawn[""][1]), 0.0, 0.0)
		if hold: e.view.yaw = wrapf(part * 2.399 + q, -PI, PI)
		var v := Vector2.from_angle(rng.randf() * TAU) * float([0.5, 1.0, 1.5][part % 3]); e.view.turn(Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.2, 0.2))); var way := e.ground(v); row = 0
		for i in 130:
			if hold: var f := Vector2(sin(e.view.yaw), cos(e.view.yaw)); v = Vector2(way.dot(Vector2(-f.y, f.x)), -way.dot(f))
			go(v); if i % every != 0: continue
			var s: float = await seen(); n += 1; off += int(s < 0.0); gone += int(s >= 0.0 and s < LEAST); row = row + 1 if s >= 0.0 and s < LEAST else 0; var l := row * every if row > 0 else 0; if l > longest: longest = l; there = "part %d picture %d, %s from %s" % [part, i, p.pos, e.view.cam.position]
			if log_: print("T %s %d %s %d %d %.3f" % [where, q, "hold" if hold else "free", part, i, s])
	var good := longest <= HIDDEN; bad += int(not good); print("%s %s way %d %s: less than %d %% of him in %d of %d pictures (%.2f %%), at a stretch at most %d %s; not in the picture %d" % ["    " if good else "FAIL", where, q, "hold" if hold else "free", LEAST * 100, gone, n, 100.0 * gone / n, longest, there, off])
## A minute at the railing, the camera over the road, with everything that drives past there.
const ROAD := {"tapseac": [Vector2(-14.5, -7.05), 0.0], "areia": [Vector2(-17.85, -10.83), 0.2]}
func _cars(every: int) -> void:
	await make(); e._stand(ROAD[where][0], ROAD[where][1], ROAD[where][1]); await _still("at the road", 3600, every)
## He has just got off the bus, and looks round it to all four sides while it goes.
func _bus(every: int) -> void:
	for k in 4:
		Explore.came = "bus"; await make(); if e.scene.get("bus") == null: return
		e.view.yaw = wrapf(e.view.yaw + k * PI / 2, -PI, PI); await _still("off the bus, side %d" % k, 480, every)
func _still(what: String, pictures: int, every: int) -> void:
	var n := 0; var gone := 0; var row := 0; var longest := 0; var least := 1.0
	for i in pictures:
		go(Vector2.ZERO); if i % every != 0: continue
		var s: float = await seen(); n += 1; least = minf(least, s); gone += int(s < LEAST); row = row + 1 if s < LEAST else 0; longest = maxi(longest, row * every)
		if OS.has_environment("LOG"): print("T %s %s %d %.3f" % [where, what, i, s])
	var good := longest <= HIDDEN; bad += int(not good); print("%s %s %s: less than %d %% of him in %d of %d pictures, at a stretch at most %d; the least %.2f" % ["    " if good else "FAIL", where, what, LEAST * 100, gone, n, longest, least])
func _all() -> void:
	SaveGame.path = "user://test_world_seen.json"; SaveGame.load_all(); root.size = Vector2i(1280, 720); root.disable_3d = true; Tx.set_lang("zh"); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var only := OS.get_cmdline_user_args()
	for i in 2: var v := SubViewport.new(); v.size = Vector2i(176, 99); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_DISABLED; root.add_child(v); v.world_3d = root.find_world_3d(); var c := Camera3D.new(); v.add_child(c); c.current = true; c.cull_mask = 0xFFFFF if i == 0 else HIM; vps.append(v); cams.append(c)
	var env := func(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
	for id: String in Street.places():
		if not only.is_empty() and not id in only: continue
		where = id; var every := int(env.call("EVERY", "3"))
		for m: String in env.call("MODES", "free,hold,cars,bus").split(","):
			if m == "bus": await _bus(every); continue
			if m == "cars" and ROAD.has(id): await _cars(every)
			if m != "cars": for q: String in env.call("SEEDS", "3").split(","): await _way(int(q), m == "hold", every)
	print("world_seen: %s" % ("PASS" if bad == 0 else "%d ways on which he is out of sight for longer than %d pictures" % [bad, HIDDEN])); quit(1 if bad else 0)
