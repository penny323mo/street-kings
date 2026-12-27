extends SceneTree
## CR-137: the camera in the street. A street, a village lane, a roof, a football ground and the waterfront: in, once round him with every lens, back; the file is what it was.
## godot --headless --path game -s ../tests/world_photo.gd [-- place…] ; without a window nothing is drawn, then the photo itself (R6) is not looked at. exit 1 on failure.
const DT := 1.0 / 60.0
const SPOTS := {"tapseac": [[0.0, 16.0, 180.0]], "coloane": [[14.2, -33.5, 165.0], [22.0, -39.0, -20.0]], "guia": [], "areia": [], "kuniam": []}          # and where he arrives, everywhere
var fails := 0
var done := 0
var e: Explore
var took: Array = []
func ok(c: bool, n: String) -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n)
func _initialize() -> void: _go.call_deferred()
func step(n := 1) -> void:
	for i in n:
		e.tick(); e.view._process(DT); var t := Time.get_ticks_usec()
		if e.photo.on: e.photo.step(0.0); took.append(Time.get_ticks_usec() - t)
		e._process(DT)
## Nothing it must not be in: wall, trunk, ground, somebody who walks by; and he is in the picture.
func look(where: String, prev: Vector3) -> void:
	var c := e.view.cam.global_position; var h := e.view.chars[0].global_position; var o := h + Vector3.UP * 1.25; var bad := ""
	if c.y < StreetPhoto.UP.x - 0.01 or c.y > StreetPhoto.UP.y + 0.01: bad = "height %.2f" % c.y
	elif e.street.sight(o, c, 0.10) < 1.0: bad = "a wall between"
	elif Vector2(c.x - h.x, c.z - h.z).length() < 0.55: bad = "in his face"
	for q: Array in e.street.rnd: if q[2] >= 0.12 and q[3] > c.y and Vector2(c.x - q[0], c.z - q[1]).length() < q[2] + 0.05: bad = "in something round at %.1f %.1f" % [q[0], q[1]]
	for q: Array in e.street.box: if c.x > q[0] and c.x < q[2] and c.z > q[1] and c.z < q[3] and c.y > q[4] and c.y < q[5]: bad = "in a box"
	var g := e.scene as GroundScene; if g != null and g.passers != null and c.y < 1.85: for q: Dictionary in g.passers.men: if (q.p as Vector2).distance_to(Vector2(c.x, c.z)) < 0.45: bad = "in somebody who walks by"
	var v := root.get_visible_rect().size; var head := e.view.cam.unproject_position(h + Vector3.UP * 1.60); if e.view.cam.is_position_behind(h + Vector3.UP * 1.6) or not Rect2(Vector2.ZERO, v).grow(-6.0).has_point(head): bad = "his head is not in the picture: %s" % head
	ok(bad == "", "%s: %s, camera %s" % [where, bad, c.snapped(Vector3.ONE * 0.01)]); if prev != Vector3.INF: far = maxf(far, c.distance_to(prev))
var far := 0.0
func _go() -> void:
	SaveGame.path = "user://test_world_photo.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Photos.dir = OS.get_user_data_dir().path_join("photo_test"); root.size = Vector2i(844, 390); var A := OS.get_cmdline_user_args()
	for id: String in SPOTS: if A.is_empty() or id in A: await _place(id)
	if A.is_empty() or "tall" in A:
		for w: String in ["bao", "mika"]: await _whole(w)
	if A.is_empty() or "leave" in A: await _leave()
	ok(done > 0, "something was tested")
	took.sort(); print("world_photo: %d checks, %d failed; a step of the camera takes %.2f ms, one in a hundred more than %.2f ms" % [done, fails, took[took.size() / 2] / 1000.0, took[took.size() * 99 / 100] / 1000.0]); quit(int(fails > 0))
## Where it has come to rest nobody who stands about hides him.
func _alone(n: String) -> void:
	var P := e.photo; if P.far < P._ask() - 0.05: return
	var c := e.view.cam.global_position; var h := e.view.chars[0].global_position; var a := Vector2(h.x, h.z); var b := Vector2(c.x, c.z)
	for k: String in e.scene.locals: var q: Dictionary = e.scene.locals[k]; if q.node != null and q.eye > 1.25: var w := Geometry2D.get_closest_point_to_segment(q.p, a, b); ok(w == a or w == b or w.distance_to(q.p) > 0.28, "%s R4: %s stands in front of him, %.2f m off the line" % [n, k, w.distance_to(q.p)])
## Whatever ends the walk or the page while the finder is open, or while the two frames of a photo are drawn: nothing stays behind.
## Without a window no frame is drawn and nobody says that one was, so it is said here.
const PLAIN := [0.6, Viewport.MSAA_DISABLED]
func _drawn() -> Array: return [snappedf(root.scaling_3d_scale, 0.001), root.msaa_3d]
func _frames() -> void:
	for i in 3:
		if DisplayServer.get_name() == "headless": RenderingServer.frame_post_draw.emit(); await process_frame
		else: await RenderingServer.frame_post_draw
func _walk() -> StreetPhoto:
	e = Explore.new(); root.add_child(e); e.setup("lok", "guia", "", Journey.fresh("lok")); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"; step(30); return e.photo
func _leave() -> void:
	root.scaling_3d_scale = PLAIN[0]; root.msaa_3d = PLAIN[1]; var P := _walk(); var was := JSON.stringify(e.state()); var got := []; e.map.connect(func() -> void: got.append("map")); e.play.connect(func(_c: Dictionary) -> void: got.append("play"))
	for way: String in ["map", "play"]:
		P.open(); P.drag(Vector2(0.5, 0.0)); step(110); ok(P.on and P.pose != null, "leave, %s: he is having his picture taken" % way)
		if way == "map": e.to_map()
		else: e._start(false)
		ok(got == [way] and not P.on and P.box == null and P.pose == null and e.view.party == null, "leave, %s: the finder is closed first" % way); ok(JSON.stringify(e.d.street.guia) == was, "leave, %s: the file knows him as he stood before the photo: %s, was %s" % [way, JSON.stringify(e.d.street.guia), was]); got.clear(); step(3)
	# the page is closed between the shutter and the photo
	P.open(); step(100); Photos.last = PackedByteArray(); P.shoot(); ok(P.shooting and _drawn() == [1.0, Viewport.MSAA_4X], "leave: while a photo is drawn the picture is finer: %s" % [_drawn()]); P.close(); ok(_drawn() == PLAIN and not P.shooting, "leave: closed, and the drawing is as before at once: %s" % [_drawn()]); await _frames(); ok(_drawn() == PLAIN and Photos.last.is_empty(), "leave: and there is no photo of a page that is closed"); step(3)
	# and opened again before the old photo would have come out
	P.open(); step(100); P.shoot(); P.close(); P.open(); step(5); await _frames(); ok(P.on and not P.shooting and not P.frame.bare and P.frame.flash == 0.0 and Photos.last.is_empty() and _drawn() == PLAIN, "leave: the photo of the last page does not come out in this one")
	# somebody else has set the drawing meanwhile, as a match does that begins
	P.shoot(); root.scaling_3d_scale = 0.8; root.msaa_3d = Viewport.MSAA_2X; P.close(); ok(_drawn() == [0.8, Viewport.MSAA_2X], "leave: what a match has set stays: %s" % [_drawn()]); root.scaling_3d_scale = PLAIN[0]; root.msaa_3d = PLAIN[1]; await _frames(); step(3)
	# the window changes its size while the photo is drawn
	P.open(); step(100); P.shoot(); P.fit(); ok(P.frame.bare, "leave: a new size of the window does not bring the buttons onto the photo"); P.close(); await _frames(); step(3)
	# nobody calls him over while he poses: he would not see it
	e.calls = 0; e.call_t = 0.0; e.caller = {}; P.open(); step(900); ok(e.calls == 0 and e.caller.is_empty(), "leave: the three at the court wait with their call"); P.close()
	# the street is thrown away under the open page: a match begins, or the game goes elsewhere
	P.open(); step(100); P.shoot(); ok(_drawn() != PLAIN, "leave: a photo is being drawn"); e.queue_free(); await process_frame; await process_frame; await _frames(); ok(_drawn() == PLAIN, "leave: the street is gone, and the drawing is as before: %s" % [_drawn()]); root.scaling_3d_scale = 1.0
## The tallest and one of the smaller ones, from the shoes to the hair, on a phone and on a tablet.
func _whole(w: String) -> void:
	for z: Vector2i in [Vector2i(844, 390), Vector2i(1024, 768)]:
		root.size = z; await process_frame; e = Explore.new(); root.add_child(e); e.setup(w, "kuniam", "", Journey.fresh(w)); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; step(20); var P := e.photo; P.open(); step(100); var c := e.view.cam; var m := e.view.chars[0]; var v := root.get_visible_rect().grow(-PhotoFrame.EDGE)
		var n := "%s %s" % [w, z]; ok(absf(m.height - float(Roster.by_id(w).height)) < 0.05, n + ": the figure has his height, %.2f m with shoes and hair" % m.height); ok(P.far > 3.3 * P.tall, n + " R3: far enough for the whole man, %.2f m" % P.far)
		for h: float in [0.0, m.height + 0.05]: var q := c.unproject_position(m.global_position + Vector3.UP * h); ok(v.has_point(q), "%s R3: %.2f m up is in the picture: %s in %s" % [n, h, q, v])
		print("%s: %.2f m high, camera %.2f m from him" % [n, m.height, P.far]); e.queue_free(); await process_frame; await process_frame
	root.size = Vector2i(844, 390)
func _place(id: String) -> void:
	seed(7); e = Explore.new(); root.add_child(e); var d := Journey.fresh("lok"); e.setup("lok", id, "", d); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"; step(20); var P := e.photo; var spots: Array = [[e.me().pos.x, e.me().pos.y, rad_to_deg(e.view.yaw)]] + SPOTS[id]
	for s: Array in spots:
		var n := "%s %.1f %.1f" % [id, s[0], s[1]]; var y := deg_to_rad(s[2]); e._stand(e.street.push(Vector2(s[0], s[1]), Explore.BODY), y, y); step(40); e._process(0.0)
		ok(P.can() and e.snap.visible, n + " R1: the small button is there"); var was := JSON.stringify([e.state(), e.view.pitch]); var saved := JSON.stringify([SaveGame.data, d]); var cam := e.view.cam.transform; e.snap.pressed.emit(); step(1)
		ok(P.on and not e.pad.visible and not e.over.visible and P.frame != null and P.frame.names == Roster.title("lok") and P.frame.place == Places.title(id) and P.frame.score == "" and P.frame.day.length() == 10, n + " R3, R5: the finder with name, place and day, and without stick and map"); ok(not P.can(), n + ": it cannot be opened twice")
		step(100); ok(P.pose != null and P.pose.figures[0].style == Cheers.of("lok"), n + " R2: he shows his cheer")
		var to := e.view.cam.global_position - e.view.chars[0].global_position; var off := absf(wrapf(e.view.chars[0].rotation.y - atan2(to.x, to.z), -PI, PI)); ok(off < 0.35, n + " R2: he faces the camera (%.2f rad)" % off)
		var last := Vector3.INF
		for l in 3:
			var most := 0.0; far = 0.0; var saw := 0
			for i in 90:          # once round in six seconds, up and down on the way
				P.drag(Vector2(TAU / 2.4 / 90.0, 0.02 * (1.0 if i % 60 < 30 else -1.0)))
				for k in 4: step(1); look("%s R4 lens %d, %d of 90" % [n, l, i], last); last = e.view.cam.global_position
				most = maxf(most, P.far)
				if P.far >= StreetPhoto.NEAR: saw += 1
			ok(saw > 70, "%s R3 lens %d: it has at least %.2f m of room most of the way round (%d of 90)" % [n, l, StreetPhoto.NEAR, saw]); print("%s lens %d: up to %.2f m from him, largest step in one picture %.2f m" % [n, l, most, far])
			for i in 90: step(1); look("%s R4 lens %d, at rest" % [n, l], last); last = e.view.cam.global_position          # and the next lens begins from there
			_alone("%s lens %d" % [n, l]); ok(far < 0.65, "%s R4 lens %d: it never jumps, %.2f m in one picture" % [n, l, far]); P.next_lens()
		step(260); to = e.view.cam.global_position - e.view.chars[0].global_position; off = absf(wrapf(e.view.chars[0].rotation.y - atan2(to.x, to.z), -PI, PI)); ok(off < StreetPhoto.ASIDE + 0.3, n + " R2: when one has walked round him he turns after the camera (%.2f rad)" % off)
		ok(e.view.chars[0].global_position.distance_to(Vector3(e.me().pos.x, 0, e.me().pos.y)) < 0.35 and JSON.stringify([snappedf(e.me().pos.x, 0.01), snappedf(e.me().pos.y, 0.01)]) == JSON.stringify([e.state().x, e.state().z]), n + " R7: he stays where he stands")
		var gs := e.scene as GroundScene
		if gs != null and gs.passers != null:
			var one: Dictionary = gs.passers.men[0]; var at: Vector2 = one.p; var cam_ := e.view.cam.position; one.p = Vector2(cam_.x + 1.8, cam_.z); P._whole(); var dots := e.thin.mats.filter(func(m: ShaderMaterial) -> bool: var q: Vector2 = m.get_shader_parameter("thin"); return q.x > 0.0 and q.x < 90.0)
			ok(dots.is_empty() and one.mat.get_shader_parameter("thin").x == 90.0, n + " R6: nobody is on the photo in dots, and who is right before the lens is not on it"); one.p = at; step(1); ok(one.mat.get_shader_parameter("thin").x < 2.0, n + " R6: afterwards they are as in the walk"); ok(e.peep.open == 0.0, n + " R6: no hole round him")
		if DisplayServer.get_name() != "headless":
			Photos.last = PackedByteArray(); var q := [root.scaling_3d_scale, root.msaa_3d]; Kit.spy = []; P.shoot(); for i in 2: await RenderingServer.frame_post_draw
			var on_it: Array = Kit.spy.filter(func(j: Dictionary) -> bool: return j.c == P.frame).map(func(j: Dictionary) -> String: return j.s); Kit.spy = null; ok(P.frame.names in on_it and P.frame.place in on_it and not Tx.s("photo.take") in on_it and not Tx.s("back") in on_it and not Tx.s("photo.lens") in on_it, n + " R6: name and place are on the photo and no button: %s" % [on_it]); for i in 6: await process_frame
			var im := Image.new(); ok(Photos.last.size() > 0 and im.load_jpg_from_buffer(Photos.last) == OK and im.get_size() == DisplayServer.window_get_size() and q == [root.scaling_3d_scale, root.msaa_3d], n + " R6: the photo is the whole screen, and the drawing is as before")
		var esc := InputEventKey.new(); esc.physical_keycode = KEY_ESCAPE; esc.pressed = true; e._input(esc); ok(not P.on and P.pose == null and e.view.party == null and P.box == null, n + " R7: back"); step(3)
		ok(e.pad.visible and e.over.visible and JSON.stringify([e.state(), e.view.pitch]) == was and e.view.cam.transform.origin.distance_to(cam.origin) < 0.25, "%s R7: he stands and looks as before, and so does the camera: %s %s" % [n, was, JSON.stringify([e.state(), e.view.pitch])]); ok(JSON.stringify([SaveGame.data, d]) == saved, n + " R7: nothing in the file has changed")
	var p := InputEventKey.new(); p.physical_keycode = KEY_P; p.pressed = true; e._input(p); ok(P.on, id + " R1: P opens it"); p = p.duplicate(); e._input(p); ok(not P.on, id + " R1: and closes it")
	e.with_ball = true; ok(not P.can(), id + " R1: not with the ball"); e.with_ball = false; var g := e.scene.locals.keys(); if g.size(): e.talk(g[0]); ok(e.sheet == null or not P.can(), id + " R1: not while somebody talks"); if e.sheet != null: e.close_sheet()
	e.queue_free(); await process_frame; await process_frame
