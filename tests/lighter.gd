extends SceneTree
## CR-051: a match gives the graphics chip less to draw, and nobody may see it. godot --headless --path game -s ../tests/lighter.gd ; exit 1 on failure.
## G1 everybody, your own player too, has a lighter body that fits the one he has now. G2 the head keeps every triangle (hair lies millimetres over the scalp). G3 six players with outlines and shadow: under 115,000 triangles.
## G4 in a real match: light far from the camera, full near it, and only the coarse figure throws a shadow. G5 the air begins behind the court, and hardly touches Tap Seac.
const HEAD := 4
var bad := 0
func ok(c: bool, n: String, s := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
static func tris(m: Mesh, one := -1) -> int:
	var n := 0
	for s in m.get_surface_count(): if one < 0 or s == one: n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
static func on_head(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var k := b.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for i in range(0, ix.size(), 3):
			var all := true
			for q in 3:
				var own := false
				for j in k: own = own or b[ix[i + q] * k + j] == HEAD and w[ix[i + q] * k + j] > 0.5
				all = all and own
			n += int(all)
	return n
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_lighter.json"; var ids: Array = FbCheer.ALL.duplicate(); ids.append(MyPlayer.ID); var none := []; var heads := []; var cost := PackedInt32Array()
	for id: String in ids:
		var c := CharModel.new().build(id); var l := FbLod.new(c)
		if l.light == null: none.append(id); c.free(); continue
		var h := [on_head(l.full), on_head(l.light)]; if h[1] < h[0] or h[0] < 500: heads.append([id, h])
		if id != MyPlayer.ID: cost.append(tris(l.light) + tris(l.light, 0) + tris(l.shade.mesh))          # body, outline of the body, shadow
		c.free()
	ok(none.is_empty(), "G1 a lighter body for everybody", "%d bodies, missing or out of date %s (tests/fb_make_lods.gd)" % [ids.size(), none]); ok(heads.is_empty(), "G2 heads are complete", str(heads))
	cost.sort(); var six := 0; for i in 6: six += cost[-1 - i]          # any six may meet: the heaviest of all (CR-225)
	ok(six < 115000 and cost.size() == FbCheer.ALL.size(), "G3 the six heaviest players", "%d triangles" % six)
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 7); var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); var wrong := 0; var shown := 0; var seen := [0, 0]
	for i in 1500:
		run.tick(); v._process(1.0 / 60.0)
		for p in 6:
			var d := v.cam.position.distance_to(v.chars[p].position + Vector3.UP); if p == v.close_who and v.close_man(): d = 2.5; shown += 1          # the second camera shows him from near after a basket (CR-087 FS-06)
			var far := v.chars[p].mesh.mesh == v.lods[p].light; seen[int(far)] += 1; wrong += int(d > FbLod.NEAR + 0.51 and not far or d < FbLod.NEAR - 0.51 and far)
	var shade := v.chars.all(func(c: CharModel) -> bool: return c.mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) and v.lods.all(func(l: FbLod) -> bool: return l.shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and l.shade.get_node(l.shade.skeleton) == l.c.skel)
	var l0 := v.lods[0]; var walk := []          # the match camera hardly ever comes that near, a close-up does; no flicker at the edge between the two
	for x: float in [12.0, 7.9, 7.3, 7.0, 7.3, 7.9, 8.2]: l0.step(x); walk.append(l0.c.mesh.mesh == l0.full)
	ok(wrong == 0 and seen[1] > 5000 and walk == [false, false, false, true, true, true, false], "G4 full near the camera, light far away", "%d wrong; near %d (%d of them in the close-up), far %d pictures; walk %s" % [wrong, seen[0], shown, seen[1], walk]); ok(shade, "G4 only the coarse figure throws a shadow, on the same skeleton")
	var air := []
	for id: String in Stage.COURTS: var h: Vector3 = Stage.COURTS[id].haze; if h.x < 24.0 or h.z > 0.7 or id == "macau" and h.z > 0.301: air.append([id, h])
	ok(air.is_empty(), "G5 the air begins behind the court", str(air)); print("lighter: %d failed" % bad); quit(1 if bad else 0)
