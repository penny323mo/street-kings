extends SceneTree
## godot --headless --path game -s ../tests/world_street.gd   Free roam: nobody gets stuck or walks through a wall, the camera stays in the street with him in sight, the ball can be taken, shot and put down with keys, pad and thumbs,
## the three who wait start the match the map would start, and he comes back to where he stood.
const DT := 1.0 / 60.0
const Cover := preload("../tools/pipeline/world_cover.gd")
var good := 0; var bad := 0; var e: Explore; var got := []; var rng := RandomNumberGenerator.new(); var spy: Array = []
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func _initialize() -> void: _all.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func make(d: Dictionary, who := "lok", spawn := "") -> void:
	if e: e.queue_free(); await frames(2)
	got = []; e = Explore.new(); root.add_child(e); e.setup(who, "tapseac", spawn, d); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0
	e.play.connect(func(c: Dictionary) -> void: got.append(["play", c])); e.map.connect(func() -> void: got.append(["map"]))
func steer(v: Vector2) -> void: var c: Control = e.touch if e.with_ball else e.pad; e.touch.stick_id = TouchControls.NONE; e.pad.stick_id = TouchControls.NONE; if v != Vector2.ZERO: c.stick_id = 1; c.stick_v = v
func beat(show := true) -> void: e.tick(); if show: e.view._process(DT); e._process(DT)
func go(t: float, v := Vector2.ZERO, show := true) -> void: for i in roundi(t * 60.0): steer(v); beat(show)
func key(k: Key, down: bool) -> void: var q := InputEventKey.new(); q.physical_keycode = k; q.keycode = k; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events()
func press(k: Key) -> void: key(k, true); await process_frame; key(k, false); await process_frame
func pad(b: JoyButton) -> void: for down: bool in [true, false]: var q := InputEventJoypadButton.new(); q.button_index = b; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events(); await process_frame
func finger(p: Vector2, down: bool, id := 3) -> void: var q := InputEventScreenTouch.new(); q.index = id; q.position = root.get_final_transform() * p; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events()
func tap(p: Vector2) -> void: finger(p, true); await process_frame; finger(p, false); await process_frame
func button(w: String) -> SlantButton:
	if e.sheet != null: for c in e.sheet.get_children(): if c is SlantButton and w in c.label: return c
	return null
## With the ball on the floor beside him, takes it and waits until he has it.
func fetch() -> float:
	e._stand(Vector2(3.4, 6.8), PI, PI); var m := e.run.sim; if m.owner < 0: m.ball.pos = Vector3(3.0, Court.R, 5.6); m.ball.vel = Vector3.ZERO
	if not e.with_ball: e._process(DT); e.act()
	for i in 300: beat(); if m.owner == 0: return i / 60.0
	return 99.0
## The houses in blocks: close by every triangle is drawn, further off a piece cut from the front of the same list, and a place is never drawn twice nor left out.
func _blocks() -> void:
	var b := e.scene.blocks; var list: Array = Street.data("tapseac").blocks; ok(b.count == list.size() and b.count >= 12, "%d blocks of %d" % [b.count, list.size()])
	for l: Dictionary in list: ok(l.tris[0] <= l.tris[1] and l.tris[1] <= l.tris[2] and l.tris[2] <= l.tris[3], "the versions of %s do not lie in each other: %s" % [l.name, l.tris])
	var all := 0; var light := 0
	for q: Dictionary in b.quarters:
		for k: Dictionary in q.blocks:
			var full: Mesh = k.m[0]; all += full.surface_get_array_index_len(0) / 3; light += k.m[2].surface_get_array_index_len(0) / 3
			for m: ArrayMesh in k.m:
				var a := m.surface_get_arrays(0); var top := 0
				for i: int in a[Mesh.ARRAY_INDEX]: top = maxi(top, i)
				ok(top == a[Mesh.ARRAY_VERTEX].size() - 1 and full.get_aabb().grow(0.01).encloses(m.get_aabb()), "a version needs points it does not have: %d of %d" % [top, a[Mesh.ARRAY_VERTEX].size()])
	ok(light < all * 0.75, "from afar still %d of %d triangles" % [light, all]); var near := 0; var far := 0
	for i in 60:
		var c := Vector3(rng.randf_range(-16, 26), 3.0, rng.randf_range(-10, 66)); b.step(c)
		for q: Dictionary in b.quarters:
			var off: bool = q.node != null and q.node.visible; far += int(off); ok(not off or StreetBlocks.off(c, q.box) > StreetBlocks.WHOLE, "a quarter close by is drawn as if it were far away")
			for k: Dictionary in q.blocks: var d := StreetBlocks.off(c, k.box); ok(k.node.visible != off, "a block is drawn twice or not at all"); near += int(d < StreetBlocks.HALF); ok(d >= StreetBlocks.HALF or off or k.node.mesh == k.m[0], "a block %.1f m away is not whole" % d); ok(d <= StreetBlocks.FAR * StreetBlocks.SLACK or off or k.node.mesh == k.m[2], "a block %.1f m away is not light" % d)
	ok(near > 60 and far > 10, "blocks: %d close by, %d quarters from afar" % [near, far])
	# the cars: one mesh that the shader drives along the whole avenue, so the renderer must take the avenue for its place, or a car would vanish in the picture
	var road := e.scene.lod.list.filter(func(l: Dictionary) -> bool: return l.d == CourtParts.ROAD); ok(road.size() == 1, "%d meshes of traffic" % road.size())
	for l: Dictionary in road: var r: Array = Street.PLAN.tapseac.road; ok(l.node.custom_aabb.encloses(AABB(Vector3(r[0], 0, r[1]), Vector3(r[2] - r[0], 4, r[3] - r[1]))), "the cars leave their box %s" % l.node.custom_aabb); ok(l.m[1].surface_get_array_index_len(0) < l.m[0].surface_get_array_index_len(0) * 0.6, "the cars have no lighter version")
## Everybody in the street can be reached and says something; a story is told once and is kept in the journey; the cat of the poster can be found.
func _neighbours() -> void:
	var d := Journey.fresh("lok"); await make(d); e.device = "touch"; var said := {}
	for k: String in e.scene.locals:
		var at: Vector2 = e.scene.locals[k].p; var spot := Vector2.INF
		for i in 16: var q := e.street.push(at + Vector2.from_angle(TAU * i / 16.0) * 1.25, Explore.BODY); if q.distance_to(at) < 1.9 and e._inside(q): e._stand(q, 0.0, 0.0); go(0.1); if e.near().get("word") == Wx.s("street.pet" if k == "cat" else "street.talk"): spot = q; break
		ok(spot != Vector2.INF, "nobody can get to talk to " + k); if spot == Vector2.INF: continue
		said[k] = []
		for i in 5:
			e.act(); go(0.2); ok(e.talking == k and e.sheet != null and e.words != "" and not e.words.begins_with("s"), "%s says '%s'" % [k, e.words]); ok(e.wish() == Vector2.ZERO, "he walks off while %s talks" % k); said[k].append(e.words)
			if i == 0: go(1.5); var s := e.view.cam.unproject_position(Vector3(at.x, 1.3 if not k in ["uncle", "cat"] else 0.9, at.y)); ok(s.x > 20.0 and s.x < e.over.size.x - 20.0 and s.y > 10.0 and s.y < e._sheet_box(1).position.y and not e.view.cam.is_position_behind(Vector3(at.x, 1.3, at.y)), "%s is not in the picture when talking: %s" % [k, s]); var c := e.view.cam.position; ok(not e.street.between(c, Vector3(at.x, 1.0, at.y)) and not e.street.between(c, Vector3(e.me().pos.x, 1.0, e.me().pos.y)), "something stands before %s or him when they talk" % k)
			await tap(button(Wx.s("street.bye")).get_global_rect().get_center()); ok(e.sheet == null and e.talking == "", "the talk with %s does not end" % k)
		for i in range(1, said[k].size()): ok(said[k][i] != said[k][i - 1], "%s says the same twice running: %s" % [k, said[k][i]])
	ok("hello" in d.seen and "cat" in d.seen, "told: %s" % [d.seen]); ok(said.keeper[0] == Wx.s("story.hello") and said.cat[0] == Wx.s("story.cat"), "the first things said: %s, %s" % [said.keeper[0], said.cat[0]]); ok(said.keeper.count(Wx.s("story.hello")) == 1, "the story comes twice"); ok(Journey.story(d, "tapseac", "keeper").get("id") == "cat_home", "the keeper does not hear of the cat")
	e._stand(e.street.push(Vector2(e.street.plan.bus[0], e.street.plan.bus[1]), Explore.BODY), 0.0, 0.0); go(0.1); ok(e.near().get("word") == Wx.s("street.bus"), "no bus at the stop: %s" % [e.near()]); e.act(); ok(got == [["map"]], "the bus does not go to the map")
## The football cage: the way in is free, the three in it start the football match of the map. Without a football ground nobody stands there.
func _cage() -> void:
	var was: Variant = Places._pitch_ids; Places._pitch_ids = []; await make(Journey.fresh("lok")); ok(e.gangs.size() == 1 and e.gang("football").is_empty(), "somebody waits for football where there is none")
	Places._pitch_ids = ["tapseac"]; var d := Journey.fresh("lok"); d.rep.tapseac = 60; await make(d, "lok", "cage"); e.device = "touch"; ok(e.gangs.size() == 2, "nobody waits in the cage"); go(1.6, Vector2(0, -1)); ok(e.me().pos.y > 40.0, "he does not get through the gate: %s" % e.me().pos)
	var g := e.gang("football"); e._stand(e.street.push(Explore.middle(g.men) - Vector2(1.6, -0.6), Explore.BODY), 1.5, 1.5); go(0.2); ok(e.near().get("icon") == "football", "beside the three in the cage: %s" % [e.near()]); e.act(); go(2.0); ok(e.sheet != null and e.asked.sport == "football", "they do not ask")
	if e.sheet != null:
		await tap(button(Wx.s("street.yes")).get_global_rect().get_center()); ok(got.size() == 1 and got[0][0] == "play" and got[0][1] == Journey.cfg(d, "tapseac", "football"), "not the football match of the map: %s" % [got]); got = []; await tap(button("挑戰").get_global_rect().get_center()); ok(got.size() == 1 and got[0][1].king and got[0][1].sport == "football" and got[0][1].pitch == "tapseac", "the king of the cage: %s" % [got])
	Places._pitch_ids = was
## The pigeons walk about, stay when somebody comes quietly, go up all together before whoever runs, and come down on open ground elsewhere.
func _birds() -> void:
	await make(Journey.fresh("lok")); var b := e.scene.birds; var c := Vector2(b.spots[b.at][0], b.spots[b.at][1]); e._stand(e.street.push(c + Vector2(0, -7.0), Explore.BODY), 0.0, 0.0); go(3.0); ok(b.took_off == 0 and not b.flying(), "the pigeons fly from somebody who stands far away")
	var was := b.at; go(1.6, Vector2(0, -1)); ok(b.took_off == 1 and b.flying() and b.at != was, "the pigeons stay when he runs into them"); var top := 0.0
	for i in 60 * 8: go(DT); for q: Dictionary in b.birds: top = maxf(top, q.p.y)
	ok(top > 2.0 and top < 8.0, "they fly %.1f m high" % top); ok(not b.flying(), "they never come down"); for q: Dictionary in b.birds: ok(absf(q.p.y) < 0.01 and e.street.free_at(Vector2(q.p.x, q.p.z), 0.05), "a pigeon sits in a wall or in the air: %s" % q.p)
## The football in the cage: he drives it, it stays inside the boards, a goal counts and the ball comes back; it never goes through him.
func _toy() -> void:
	var toy := e.scene.toy; ok(toy != null, "no football in the cage"); if toy == null: return
	var f := toy.field; var r := RandomNumberGenerator.new(); r.seed = 9; var kicks := 0; var out := 0; var fast := 0.0; var stuck := 0
	for i in 60 * 90:          # he runs after it for a minute and a half, now and then somewhere else
		if i % 40 == 0 and (not f.has_point(e.me().pos) or e.me().pos.distance_to(Vector2(toy.p.x, toy.p.z)) > 9.0):          # he may have run out by the gate: back in
			e._stand(e.street.push(Vector2(toy.p.x, toy.p.z) + Vector2.from_angle(r.randf() * TAU) * 2.0, Explore.BODY), 0.0, 0.0)
		var to := Vector2(toy.p.x, toy.p.z) - e.me().pos; var a := Court.yaw(to) + (r.randf() - 0.5) * 0.5; e.view.yaw = a; var v0 := toy.v; go(DT, Vector2(0, -1), false); kicks += int(toy.cool == 9); fast = maxf(fast, toy.v.length()); stuck = stuck + 1 if toy.in_goal == 0 and toy.v.length() < 0.01 and v0.length() < 0.01 else 0
		if toy.in_goal == 0: out += int(not f.grow(-CageBall.R + 0.01).has_point(Vector2(toy.p.x, toy.p.z)))
		else: out += int(not f.grow(1.0).has_point(Vector2(toy.p.x, toy.p.z)))
	ok(kicks > 20, "he touched it %d times" % kicks); ok(out == 0, "the ball left the cage in %d ticks" % out); ok(fast < 14.0, "it flies at %.1f m/s" % fast); ok(stuck < 60 * 12, "it lies where nobody can get it")
	toy.p = Vector3(f.end.x - 0.6, CageBall.R, f.get_center().y); toy.v = Vector3(5, 0, 0); toy.in_goal = 0; var g := toy.goals; e._stand(e.street.push(Vector2(0, 30), Explore.BODY), 0.0, 0.0); go(1.0); ok(toy.goals == g + 1 and toy.in_goal > 0, "a ball between the posts is no goal"); go(4.0); ok(toy.in_goal == 0 and f.has_point(Vector2(toy.p.x, toy.p.z)), "the ball does not come back")
## The picture opens by about six degrees when he runs, slowly, and closes again; it does not while he walks.
func _camera_runs() -> void:
	e.close_sheet(); e._stand(Vector2(-12.0, 28.5), PI / 2, PI / 2); go(1.0); var f0 := e.view.cam.fov; go(1.5, Vector2(0, -0.5)); ok(absf(e.view.cam.fov - f0) < 0.6, "walking opens the picture by %.1f" % (e.view.cam.fov - f0)); e._stand(Vector2(-12.0, 28.5), PI / 2, PI / 2); go(1.0); var fast := 0.0; var last := e.view.cam.fov
	for i in 150: go(DT, Vector2(0, -1)); fast = maxf(fast, absf(e.view.cam.fov - last)); last = e.view.cam.fov
	ok(last - f0 > 4.5 and last - f0 < 7.5, "running opens it by %.1f degrees" % (last - f0)); ok(fast < 0.25, "it opens by %.2f degrees in one frame" % fast); go(4.0); ok(e.view.cam.fov - f0 < 0.8, "it stays open: %.1f" % (e.view.cam.fov - f0))
## The call: who has just come hears where to go, wherever he looks; one of them waves; somebody who knows the street hears it once, and nobody is called who is there already.
## CR-218: a thumb is shown the way until he has walked and looked round once; then never again.
func _shown() -> void:
	SaveGame.data.told = {}; await make(Journey.fresh("lok")); e.device = "touch"; go(1.4); ok(e.pad.ask and e.hint_now() != "", "a beginner is not shown the stick"); go(0.4, Vector2(0, -1)); go(0.1); ok(e.pad.ask, "a touch is not a walk")
	go(0.8, Vector2(0, -1)); go(0.1); ok(not e.pad.ask and e.hint_now() != "", "he walks and is still shown the stick, or nobody tells him about the camera"); e.pad.turned.emit(Vector2(0.5, 0.0)); ok(e.hint_now() == "", "he knows both and is still told")
	await make(Journey.fresh("lok")); e.device = "touch"; go(1.4); ok(not e.pad.ask and e.hint_now() == "", "the next time it begins all over"); var d: Dictionary = SaveGame.DEFAULTS.duplicate(true); d.told = SaveGame.data.told.duplicate(); ok(SaveGame.legal(d).told == SaveGame.data.told, "the file forgets it"); SaveGame.data.told = {}
func _call() -> void:
	await make(Journey.fresh("lok")); e.device = "touch"; go(1.0); ok(e.caller.is_empty(), "they call before he has looked round"); go(1.4); ok(not e.caller.is_empty() and e.caller.sport == "basketball", "nobody calls him over"); if e.caller.is_empty(): return
	var p: PlayerSim = e.caller.men[1].p; ok(p.act == PlayerSim.Act.CELEBRATE, "nobody waves"); go(0.3); ok(p.t > 10, "the arm stands still"); var a := Kit.safe(e.over); var sides := {}
	for i in 24:
		e.view.yaw = TAU * i / 24.0; e.view.jump(); go(DT); var c := e.call_spot(a); sides[c.side] = true; ok(a.grow(1.0).has_point(c.at), "the call is outside the picture at %d degrees: %s" % [15 * i, c])
		if c.side != 0: var f := Vector2(sin(e.view.yaw), cos(e.view.yaw)); var to := Explore.middle(e.caller.men) - e.me().pos; ok(signf(Vector2(-f.y, f.x).dot(to)) == signf(c.side), "the arrow points the wrong way at %d degrees" % (15 * i))
	ok(sides.size() == 3, "seen ahead, to the left and to the right: %s" % [sides.keys()]); go(Explore.CALL[1]); ok(e.caller.is_empty() and p.act == PlayerSim.Act.NONE, "the call does not end"); go(8.0); ok(e.caller.is_empty(), "they call without a pause"); go(11.0); ok(not e.caller.is_empty() and e.calls == 2, "somebody new is not called again")
	e._stand(e.street.push(Explore.middle(e.caller.men) + Vector2(-2.0, 1.0), Explore.BODY), 0.0, 0.0); go(0.1); ok(e.caller.is_empty(), "they shout at somebody who stands before them")
	var d := Journey.fresh("lok"); d.won["tapseac/basketball"] = 1; await make(d); go(2.6); ok(not e.caller.is_empty(), "no greeting for a regular"); go(Explore.CALL[1] + Explore.CALL[2] + 2.0); ok(e.caller.is_empty() and e.calls == 1, "a regular is called again and again: %d" % e.calls)
	await make(Journey.fresh("lok"), "lok", "bus"); go(2.6); ok(not e.caller.is_empty() and e.caller.sport == "football", "nearest to the bus stop is the cage: %s" % [e.caller.get("sport", "nobody")])
func _all() -> void:
	SaveGame.path = "user://test_world_street.json"; SaveGame.load_all(); root.size = Vector2i(1280, 720); Tx.set_lang("zh"); rng.seed = 11; seed(11)
	await make(Journey.fresh("lok")); var odd := []; var F: PackedVector3Array = Cover.faces(e, odd); var p := e.me(); var st := e.street; e.device = ""; go(0.2); ok(e.hint_now() == "" and e.pad.key == "", "a hint before anything was touched")
	for s: String in st.plan.spawn: var a: Array = st.plan.spawn[s]; ok(st.free_at(Vector2(a[0], a[1]), Explore.BODY), "the spot '%s' lies in a wall" % s)
	for sp: String in st.plan.crew: for a: Array in st.plan.crew[sp]: ok(Street.new("tapseac").free_at(Vector2(a[0], a[1]), 0.34), "one of the three stands in something: %s" % [a])
	# speeds
	e._stand(Vector2(-7.0, 13.0), PI / 2, PI / 2); go(1.0, Vector2(0, -0.5)); var walk := p.vel.length(); go(1.0, Vector2(0, -1.0)); var jog := p.vel.length(); go(0.8, Vector2(0, -1.5)); var run := p.vel.length(); ok(walk > 1.0 and walk < 2.2 and jog > 3.4 and jog < 5.6 and run > jog + 0.8, "walk %.1f, run %.1f, sprint %.1f m/s" % [walk, jog, run]); go(0.8); ok(p.vel.length() < 0.05, "he does not stop")
	# a long walk without aim: never in a wall, never a jump, never stuck, the camera in the street and nothing but air between it and him
	var eye := Cover.Sight.new(F); ok(odd.is_empty(), "neither a hole nor on the list of what covers nothing: %s" % [odd]); var tab: Dictionary = Cover.bake(F, Cover.stands(e)); ok(tab.head == [e.peep.x0, e.peep.z0, e.peep.wide, e.peep.deep] and tab.tiles == e.peep.tiles and tab.bits == e.peep.bits, "cover_tapseac.bin is not of this street any more: run tools/pipeline/world_cover.gd")
	var row := 0; var longest := 0; var there := ""; var stuck := 0; var in_wall := 0; var leap := 0.0; var out := 0; var blind := 0; var cam_out := 0; var cam_leap := 0.0; var close := 0; var n := 0; var worst := ""; var jump := ""; var R: Array = st.plan.air; var inside := 0
	for part in 40:
		var v := Vector2.from_angle(rng.randf() * TAU) * float([0.5, 1.0, 1.5][part % 3]); var from := p.pos; e.view.turn(Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.2, 0.2))); var cp := Vector3.INF
		for i in 150:
			var was := p.pos; steer(v); beat(); n += 1; leap = maxf(leap, was.distance_to(p.pos)); in_wall += int(not st.push(p.pos, Explore.BODY - 0.012).is_equal_approx(p.pos)); out += int(not e._inside(p.pos))
			var c := e.view.cam.position; var o := e.view.chars[0].position + Vector3(0, 1.42, 0); if st.sight(o, c, 0.05) < 0.999: blind += 1; worst = "%s from %s" % [c, o]
			cam_out += int(c.x < R[0] or c.x > R[2] or c.z < R[1] or c.z > R[3] or c.y < 0.2); close += int(c.distance_to(o) < 1.6); if cp != Vector3.INF and i > 30 and cp.distance_to(c) > cam_leap: cam_leap = cp.distance_to(c); jump = "from %s to %s, he %s, yaw %.2f, part %d tick %d" % [cp, c, p.pos, e.view.yaw, part, i]
			row = row + 1 if i > 0 and eye.hides(e, true) else 0; if row > longest: longest = row; there = "%s from %s" % [p.pos, c]
			cp = c; for q: Array in st.thick: inside += int(Vector2(c.x - q[0], c.z - q[1]).length() < q[2] * 0.8)
		var stood := p.pos; var best := 0.0
		for a in 8: e._stand(stood, 0.0, 0.0); go(0.7, Vector2.from_angle(TAU * a / 8.0), false); best = maxf(best, p.pos.distance_to(stood))
		stuck += int(best < 0.9); e._stand(stood, 0.0, e.view.yaw)
	ok(in_wall == 0 and out == 0, "in %d ticks he was %d times in a wall and %d times out of the street" % [n, in_wall, out]); ok(leap < 0.16, "he jumped %.2f m in a tick" % leap); ok(stuck == 0, "%d of 40 places hold him fast" % stuck)
	ok(longest <= 18, "he is hidden for %d pictures at a stretch, at %s" % [longest, there])          # 0.3 s (EASE-07)
	ok(blind == 0 and cam_out == 0, "the camera: %d times behind a wall, %d times outside, of %d; %s" % [blind, cam_out, n, worst]); ok(inside < n / 200, "%d of %d frames from inside a trunk or a pier" % [inside, n]); ok(close == 0, "%d frames with the camera nearer than 1.6 m to his head" % close); ok(cam_leap < 0.9, "the camera jumps %.2f m in a frame %s" % [cam_leap, jump])
	# with his back to a wall or in a corner it comes round and shows him from beside, not from above
	var A: Array = st.plan.area
	for i in 24:
		var q := st.push(Vector2(rng.randf_range(A[0], A[2]), A[3] - 0.1) if i % 3 == 0 else Vector2(A[i % 3 * 2 - 2], rng.randf_range(12.0, A[3])), Explore.BODY); var away: float = PI if i % 3 == 0 else PI / 2 if i % 3 == 1 else -PI / 2; if i > 20: q = st.push(Vector2(A[0] if i == 21 else A[2], A[3]), Explore.BODY)
		e._stand(q, away, away); go(2.4); var c := e.view.cam.position; var fl := Vector2(c.x, c.z).distance_to(p.pos); ok(fl > 2.1 and c.y < 3.0, "back to the wall at %s: the camera is %.2f m behind him and %.2f m high" % [q, fl, c.y]); var y := e.view.yaw; go(0.5); ok(absf(wrapf(e.view.yaw - y, -PI, PI)) < 0.12, "at %s it keeps turning" % q)
	# the ball
	for i in 8:
		var t := fetch(); ok(t < 3.0, "ball taken after %.1f s" % t); go(0.6, Vector2(-0.4, -0.8)); ok(e.run.sim.owner == 0, "he lost it walking")
		if i % 2 == 0:
			e._process(DT); ok(e.pad.word == Wx.s("street.put"), "the button says " + e.pad.word); e.act(); go(5.0)
			var b := e.run.sim.ball; ok(not e.with_ball and e.run.sim.owner < 0 and b.pos.y < Court.R + 0.02 and b.vel.length() < 0.05 and Court.flat(b.pos).distance_to(p.pos) < 4.0, "put down: %s, ball at %s, speed %s" % [not e.with_ball, b.pos, b.vel])
		else:
			e.touch.held[5] = {"b": "shoot", "o": Vector2.ZERO, "used": false, "ball": true, "age": 0}; go(0.4, Vector2.ZERO); e.touch.visible = true; e.device = "touch"; e.touch.held[5] = {"b": "shoot", "o": Vector2.ZERO, "used": false, "ball": true, "age": 0}; go(0.45); e.touch.held.clear(); go(0.5); ok(e.run.sim.owner < 0, "SHOOT does not shoot")
			go(6.0); ok(not e.with_ball or e.run.sim.owner == 0 or Court.flat(e.run.sim.ball.pos).distance_to(p.pos) < 3.2, "the ball lies far away and he may not leave: ball %s, he %s, state %d, ticks %d" % [e.run.sim.ball.pos, p.pos, e.run.sim.bstate, e.away_t]); var b := e.run.sim.ball.pos; ok(absf(b.x) < 10.0 and b.z > -4.5 and b.z < 12.5 and b.y < 4.0, "the ball lies at %s" % b)
	fetch(); go(3.5, Vector2(0.2, 1.0)); ok(not e.with_ball and p.pos.y > 11.05, "out of the court with the ball: still held %s at %s" % [e.with_ball, p.pos]); var bz := e.run.sim.ball.pos.z; ok(bz < 12.5, "the ball stays at the court")
	# left to itself: its own clock, as in the game
	await make(Journey.fresh("lok")); e.run.fixed_alpha = -1.0; e.set_physics_process(true); e.set_process(true); e.view.set_process(true); steer(Vector2(0, -1)); var z0 := e.me().pos.y; for i in 90: await physics_frame
	ok(e.me().pos.y < z0 - 2.0, "left to itself he does not walk: %.2f m" % (z0 - e.me().pos.y)); ok(e.view.cam.position.distance_to(e.view.chars[0].position) < 6.0, "the camera did not follow")
	# keys
	await make(Journey.fresh("lok")); p = e.me(); e.device = ""; key(KEY_W, true); await process_frame; for i in 40: beat()
	key(KEY_W, false); await process_frame; ok(p.vel.length() > 2.0 and p.pos.y < 21.0, "W does not walk: %s" % p.pos); ok(e.hint_now() == Wx.s("street.hint_keys"), "keys are not explained"); fetch(); ok(e.with_ball, "no ball by key"); await press(KEY_F); go(0.8); ok(not e.with_ball, "F does not put it down")
	e._stand(Vector2(8.2, 12.6), 0.0, PI); go(0.1); ok(e.pad.word == Wx.s("street.game"), "beside the three the button says '%s'" % e.pad.word); await press(KEY_SPACE); ok(e.sheet != null and button(Wx.s("street.yes")).has_focus(), "Space does not ask"); await press(KEY_ESCAPE); ok(e.sheet == null and got.is_empty(), "Esc does not close the question")
	await press(KEY_SPACE); await press(KEY_ENTER); ok(got.size() == 1 and got[0][0] == "play", "Enter does not start: %s" % [got]); await press(KEY_M); ok(got.size() == 2 and got[1][0] == "map", "M does not open the map")
	# the pad
	await make(Journey.fresh("mika"), "mika"); e._stand(Vector2(8.2, 12.6), 0.0, PI); go(0.1); await pad(JOY_BUTTON_A); ok(e.sheet != null and e.device == "pad", "A does not ask"); await pad(JOY_BUTTON_B); ok(e.sheet == null and got.is_empty(), "B does not close the question"); await pad(JOY_BUTTON_B); ok(got == [["map"]], "B does not open the map: %s" % [got])
	# thumbs, on every shape of screen; the match is the one of the map
	for wh: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = wh; var d := Journey.fresh("lok"); d.rep.tapseac = 60; await make(d); p = e.me(); e.device = "touch"; go(0.1); var u := e.pad.unit(); var o := Vector2(17 * u, e.over.size.y - 24 * u)
		finger(o, true, 1); var g := InputEventScreenDrag.new(); g.index = 1; g.position = root.get_final_transform() * (o + Vector2(0, -9 * u)); Input.parse_input_event(g); Input.flush_buffered_events(); await process_frame; for i in 40: beat()
		ok(p.vel.length() > 2.0 and p.pos.y < 20.5, "%s: the thumb does not walk him: %s" % [wh, p.pos]); var y0 := e.view.yaw; finger(Vector2(e.over.size.x * 0.6, 200), true, 2); var g2 := InputEventScreenDrag.new(); g2.index = 2; g2.position = root.get_final_transform() * Vector2(e.over.size.x * 0.6 + 120, 200); Input.parse_input_event(g2); Input.flush_buffered_events(); await process_frame
		ok(absf(wrapf(e.view.yaw - y0, -PI, PI)) > 0.2, "%s: a drag does not turn the camera" % wh); finger(Vector2(e.over.size.x * 0.6, 200), false, 2); finger(o, false, 1); await process_frame; ok(not e.pad.steering(), "the thumb left and he still walks")
		e._stand(Vector2(8.2, 12.6), 0.0, PI); go(0.1); await tap(e.pad.spot()[0]); ok(e.sheet != null, "%s: the button does not ask" % wh); await frames(2)
		if e.sheet == null: continue
		var ref := Journey.cfg(d, "tapseac", "basketball", true); ok(button("挑戰") != null, "the king is ready and nobody says so"); var b := button("挑戰"); await tap(b.get_global_rect().get_center()); ok(got.size() == 1 and got[0][0] == "play" and got[0][1] == ref, "%s: the match is not the one of the map: %s" % [wh, got])
		await tap(button(Wx.s("street.later")).get_global_rect().get_center()); ok(e.sheet == null, "%s: later" % wh); await tap(e.over.get_child(0).get_global_rect().get_center()); ok(got.size() == 2 and got[1][0] == "map", "%s: the map button" % wh)
		var s := e.state(); ok(d.street.has("tapseac") and d.street.tapseac == s, "where he stood is not in the journey"); await make(JSON.parse_string(JSON.stringify(d))); ok(e.me().pos.distance_to(Vector2(s.x, s.z)) < 0.02 and absf(e.view.yaw - float(s.yaw)) < 0.02, "he comes back to %s, not to %s" % [e.me().pos, s])
	for s: Variant in [{}, {"x": 1.0}, {"x": 0.0, "z": -5.0, "face": 0.0, "yaw": 0.0}, {"x": NAN, "z": 3.0, "face": 0.0, "yaw": 0.0}, {"x": 500.0, "z": 3.0, "face": 0.0, "yaw": 0.0}, {"x": "a", "z": 3.0, "face": 0.0, "yaw": 0.0}]: ok(not e.restore(s), "restored to %s" % [s])
	# the question: from wherever he asks, the four are seen side by side and not behind the card
	await make(Journey.fresh("lok")); var hidden := 0; var low := 0; var asked := 0
	for i in 24:
		var q := e.street.push(Vector2(9.8, 10.9) + Vector2.from_angle(TAU * i / 24.0) * 1.9, Explore.BODY); if q.x > 10.0 and q.y < 10.0: continue
		e._stand(q, 0.0, TAU * i / 7.0); go(0.1); if e.near().get("word", "") != Wx.s("street.game"): continue
		e.act(); go(2.0); asked += 1; var heads := []; var men: Array = e.gang("basketball").men; for m: CharModel in [e.view.chars[0], men[0].model, men[1].model, men[2].model]: var s := e.view.cam.unproject_position(m.position + Vector3(0, 1.5, 0)); heads.append(s); low += int(s.y > e._sheet_box(2).position.y or s.y < 20.0 or s.x < 20.0 or s.x > e.over.size.x - 20.0)
		for a in 4: for b in range(a + 1, 4): hidden += int(absf(heads[a].x - heads[b].x) < 22.0)
		e.close_sheet()
	ok(e.lods.size() == e.gangs.size() * 3 and e.view.lods.size() == 1, "light bodies: %d for who waits, %d for him" % [e.lods.size(), e.view.lods.size()])
	ok(e.scene.court.parts == 7 and e.scene.blocks.count >= 12, "the court is not drawn in parts: %d of trees, traffic and benches, %d of houses" % [e.scene.court.parts, e.scene.blocks.count]); for l: Dictionary in e.scene.lod.list: for i in range(1, l.m.size()): ok(l.m[i].surface_get_array_index_len(0) <= l.m[i - 1].surface_get_array_index_len(0) and l.m[i].surface_get_array_index_len(0) > l.m[0].surface_get_array_index_len(0) * 0.08, "the lighter mesh %d of %s" % [i, l.node])
	_blocks(); await _neighbours(); await _cage(); _camera_runs(); await _birds(); await _call(); await _shown(); await _toy()
	ok(asked > 12 and low == 0, "asked from %d spots, %d heads outside or behind the card" % [asked, low]); ok(hidden <= asked / 4, "%d pairs of heads lie on each other in %d questions" % [hidden, asked])
	# the words on a phone
	root.size = Vector2i(844, 390); Kit.side = 47.0
	for l: String in Tx.LANGS:
		Tx.set_lang(l); for dev: String in ["keys", "pad", "touch"]:
			var d := Journey.fresh("lok"); d.rep.tapseac = 60; await make(d); e.device = dev; e._stand(Vector2(8.2, 12.6), 0.0, PI)
			for with: bool in [false, true]:
				if with: e.act()
				go(0.05); e.pad.pop = 0.0; spy = []; Kit.spy = spy; e.over.queue_redraw(); e.pad.queue_redraw(); if e.sheet: e.sheet.queue_redraw(); for c in e.sheet.get_children(): c.queue_redraw()
				await frames(2); Kit.spy = null; ok(spy.size() >= 3, "%s %s: only %d texts" % [l, dev, spy.size()])
				for t: Dictionary in spy: var r: Rect2 = (t.c as CanvasItem).get_global_transform() * (t.r as Rect2); ok(t.size >= Kit.SMALL and Rect2(Vector2.ZERO, e.over.size).encloses(r) and (t.max <= 0.0 or r.size.x <= t.max + 1.0), "%s %s: '%s' does not fit: %s" % [l, dev, t.s, r]); if t.c is SlantButton: ok((t.c as Control).get_global_rect().grow(1).encloses(r), "%s: '%s' sticks out of its button" % [l, t.s])
				if with:          # each of them by his face, with his name beside it, on the board (CR-113)
					var board := e._sheet_box(e.sheet.get_children().filter(func(c: Node) -> bool: return c is SlantButton).size())
					for id: String in e.asked.offer.away:
						var said := spy.filter(func(t: Dictionary) -> bool: return t.s == Roster.title(id) and t.c == e.sheet and board.encloses(t.r)); var k := Faces.key(id, true)
						ok(said.size() == 1 and (Faces.pics.has(k) or Faces.asked.any(func(q: Array) -> bool: return q[0] == k)), "%s %s: %s has no face or no name on the board" % [l, dev, id])
				for a in spy: for b in spy: if a.s != b.s and a.c == b.c: ok(not (a.r as Rect2).grow(-1.5).intersects((b.r as Rect2).grow(-1.5)), "%s %s: '%s' lies on '%s'" % [l, dev, a.s, b.s])
	ok(Wx.missing.is_empty(), "no text for %s" % [Wx.missing.keys()]); print("world_street: %d checks, %d failed" % [good + bad, bad]); quit(1 if bad else 0)
