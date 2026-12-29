extends SceneTree
## CR-059, accessories. godot --headless --path game -s ../tests/wear.gd ; exit 1 on failure.
## W1 the pieces: there for every body, whole, light. W2 the body does not come through, in rest and in the poses of a match. W3 what a save may hold. W4 the page. W5 nothing but the look changes.
var bad := 0; var n := 0; var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func _initialize() -> void: SaveGame.path = "user://test_wear.json"; _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
func full(id: String) -> Array:                         # every combination of slots
	var o := []
	for h in 3: for a in 4: for l in 3: if h + a + l > 0: o.append({"head": h, "arm": a, "leg": l, "col": 0})
	return o
func _go() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); _pieces(); _paint(); await _through(); _save(); await _page(); _same()
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("wear: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _pieces() -> void:
	var most := 0; var wrong := 0; var tight := 0.0
	for id: String in FbCheer.ALL:          # everybody there is (CR-225)
		var bones := CharModel._load(id).hd.bones.size() as int; var own := 0; var bm := CharModel._load(id).mesh as ArrayMesh
		for s in bm.get_surface_count(): own += (bm.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for w: Dictionary in full(id):
			if w.head == 0 and w.arm != 1: most = maxi(most, own); continue          # painted on the skin, no triangle more
			var a := Wear._mesh(id, w).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; most = maxi(most, own + ix.size() / 3)
			for i in v.size():
				var s := we[i * 4] + we[i * 4 + 1] + we[i * 4 + 2] + we[i * 4 + 3]; tight = maxf(tight, absf(s - 1.0)); wrong += int(not v[i].is_finite() or v[i].y < 0.0 or v[i].y > 2.4 or b[i * 4] >= bones)
			for i in ix: wrong += int(i >= v.size())
	ok(wrong == 0 and tight < 0.001, "W1 all bodies, every combination, whole", "%d wrong, weights off by %.4f" % [wrong, tight]); ok(most <= 14000, "W1 body and everything on it within the 14,000 triangles of docs/05", "%d at most" % most)
## Skinned places of a mesh on a skeleton.
func skin(a: Array, m: CharModel, pick: PackedInt32Array) -> PackedVector3Array:
	var t: Array[Transform3D] = []
	for i in m.skel.get_bone_count(): t.append(m.skel.get_bone_global_pose(i) * m.mesh.skin.get_bind_pose(i))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var o := PackedVector3Array()
	for i in pick:
		var p := Vector3.ZERO
		for k in 4: if w[i * 4 + k] > 0.0: p += (t[b[i * 4 + k]] * v[i]) * w[i * 4 + k]
		o.append(p)
	return o
## Triangles that touch an open edge of the cloth.
func _hem(S: PackedVector3Array, ix: PackedInt32Array) -> Dictionary:
	var e := {}; var rim := {}; var o := {}
	for t in range(0, ix.size(), 3):
		for k in 3: var a := S[ix[t + k]]; var b := S[ix[t + (k + 1) % 3]]; var q := [a, b] if a < b else [b, a]; e[q] = e.get(q, 0) + 1
	for q: Array in e: if e[q] == 1: rim[q[0]] = 1; rim[q[1]] = 1
	for t in range(0, ix.size(), 3): for k in 3: if rim.has(S[ix[t + k]]): o[t] = 1
	return o
func _through() -> void:
	var sets := [{"head": 1, "arm": 1, "leg": 2, "col": 0}, {"head": 2, "arm": 0, "leg": 0, "col": 0}]; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var L := Roster.LIST; run.start([L[0], L[2], L[4]], [L[1], L[3], L[5]], [3, 3, 3, 3, 3, 3], 7)
	var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); await frames(1); var pairs := []; var rest := 0; var covered := 0; var worst := 0.0; var who := ""
	for c in 6:
		var m: CharModel = view.chars[c]; var body: Array = (CharModel._load(m.head.id).mesh as ArrayMesh).surface_get_arrays(0); var V: PackedVector3Array = body[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = body[Mesh.ARRAY_TEX_UV]
		for w: Dictionary in sets:
			var s := Wear._mesh(m.head.id, w).surface_get_arrays(0); var S: PackedVector3Array = s[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = s[Mesh.ARRAY_INDEX]; var cells := {}; var hem := _hem(S, ix)          # triangles by place, 4 cm; the hem is turned in and goes into the skin
			for t in range(0, ix.size(), 3):
				if hem.has(t): continue
				var mid := (S[ix[t]] + S[ix[t + 1]] + S[ix[t + 2]]) / 3.0; var k := Vector3i((mid / 0.04).floor()); if not cells.has(k): cells[k] = []
				cells[k].append(t)
			for i in V.size():
				var k := Vector3i((V[i] / 0.04).floor()); var best := -1; var far := 0.03; var side := 0.0
				for dx in range(-1, 2): for dy in range(-1, 2): for dz in range(-1, 2): for t: int in cells.get(k + Vector3i(dx, dy, dz), []):
					var a := S[ix[t]]; var b := S[ix[t + 1]]; var d := S[ix[t + 2]]; var nr := (d - a).cross(b - a); if nr.length_squared() < 1e-14: continue
					nr = nr.normalized(); var h := (V[i] - a).dot(nr); var p := V[i] - nr * h
					if absf(h) < absf(far) and Geometry3D.ray_intersects_triangle(p + nr * 0.01, -nr, a, b, d) != null: far = h; best = t; side = h
				if best >= 0:
					covered += 1; if side > 0.0004 and (V[i].y > m.height * 0.8 or (uv[i].x < 0.0625 and uv[i].y > 0.75)): rest += 1          # on the head everything, hair and cap too; on the arms the skin, a shirt may hang over the cloth
					if side <= 0.0 and i % 3 == 0: pairs.append([c, w, i, ix[best], ix[best + 1], ix[best + 2]])
	ok(covered > 3000 and rest == 0, "W2 no skin and no hair lies outside the cloth", "%d places covered, %d outside" % [covered, rest]); var out := 0; var seen := 0
	for f in 24:
		for k in 45: run.hold = 0; run.tick(); view._process(1.0 / 60.0)
		for c in 6:
			var m: CharModel = view.chars[c]; var body: Array = (CharModel._load(m.head.id).mesh as ArrayMesh).surface_get_arrays(0)
			for w: Dictionary in sets:
				var mine := pairs.filter(func(q: Array) -> bool: return q[0] == c and q[1] == w).slice(f % 4, 100000, 4); var bi := PackedInt32Array(); var si := PackedInt32Array()
				for q: Array in mine: bi.append(q[2]); si.append_array([q[3], q[4], q[5]])
				var P := skin(body, m, bi); var T := skin(Wear._mesh(m.head.id, w).surface_get_arrays(0), m, si)
				for i in P.size():
					var nr := (T[i * 3 + 2] - T[i * 3]).cross(T[i * 3 + 1] - T[i * 3]); if nr.length_squared() < 1e-14: continue
					var h := (P[i] - T[i * 3]).dot(nr.normalized()); seen += 1; if h > 0.002: out += 1
					if h > worst: worst = h; who = "%s %s tick %d" % [m.head.id, w, run.sim.tick]
	ok(float(out) / maxi(seen, 1) < 0.002, "W2 nor in a match: less than 0.2 %% come through by over 2 mm", "%d of %d, worst %.1f mm, %s" % [out, seen, worst * 1000.0, who]); run.free(); view.free()
## The painted sleeves: where they lie, on every body.
func _paint() -> void:
	var few := 99999; var off := 0; var hid := []
	for c: Dictionary in Roster.LIST:
		var hd: Dictionary = CharModel._load(c.id).hd; var a := (CharModel._load(c.id).mesh as ArrayMesh).surface_get_arrays(0); var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n4 := [0, 0, 0, 0]
		for i in u.size():
			if uv[i].x >= 0.0625 or uv[i].y <= 0.75: continue
			for k in 2:
				var at := absf(u[i][k]); if at < [0.52, 1.20][k] or at > [1.93, 1.72][k]: continue
				var right := u[i][k] > 0.0; n4[k * 2 + int(right)] += 1; var joint: String = [["uarm", "farm", "hand"], ["thigh", "shin", "foot"]][k][mini(int(at), 1)] + ("R" if right else "L"); var next: String = [["uarm", "farm", "hand"], ["thigh", "shin", "foot"]][k][mini(int(at), 1) + 1] + ("R" if right else "L")
				var b0: Array = hd.bind[hd.bones.find(joint)]; var b1: Array = hd.bind[hd.bones.find(next)]; var p0 := Vector3(b0[9], b0[10], b0[11]); var p1 := Vector3(b1[9], b1[10], b1[11]); var q0 := p0.lerp(p1, at - mini(int(at), 1)); off += int((q0 - v[i]).length() > 0.18 or (q0 * Vector3(-1, 1, 1) - v[i]).length() < (q0 - v[i]).length())          # the back of Teo's calf is 0.164 m from the bone; and never nearer to the other limb
		few = mini(few, n4.min())
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var area := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]          # on each limb: what a sleeve is painted on (skin; on a calf his own sock as well), other cloth
		for t in range(0, ix.size(), 3):
			for k in 2:
				var at := (u[ix[t]][k] + u[ix[t + 1]][k] + u[ix[t + 2]][k]) / 3.0; if absf(at) < [0.52, 1.20][k] or absf(at) > [1.93, 1.72][k]: continue
				area[k * 2 + int(at > 0.0)][0 if (uv[ix[t]].x < 0.0625 or k == 1) and uv[ix[t]].y > 0.75 else 1] += (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length()
		for piece: String in ["sleeve", "calf"]: var on := Wear.tight(c.id, piece); for k in 4: if on[k] > 0.5 and area[k].y > area[k].x * 0.6: hid.append("%s %s" % [c.id, piece])
	ok(few >= 40 and off == 0, "W2 the painted sleeves lie on the right limb of every body", "at least %d places on each limb, %d far from it" % [few, off]); ok(hid.is_empty(), "W2 a single sleeve is on the side where it is seen", str(hid))
func _save() -> void:
	ok(Wear.mend(null) == Wear.NONE and Wear.mend({"head": 9, "arm": -1, "leg": "x", "col": 3.0}) == {"head": 0, "arm": 0, "leg": 0, "col": 3}, "W3 only what is there"); var d := SaveGame.DEFAULTS.duplicate(true); d.wear = {"lok": {"head": 1, "arm": 2, "leg": 1, "col": 2}, "nobody": {"head": 1}, "bao": 7}
	var r: Dictionary = SaveGame.decode(SaveGame.encode(d)).data; ok(r.wear.lok == {"head": 1, "arm": 2, "leg": 1, "col": 2} and not r.wear.has("nobody") and Wear.bare(Wear.mend(r.wear.get("bao"))), "W3 through the file", str(r.wear)); var old := SaveGame.DEFAULTS.duplicate(true); old.erase("wear"); ok(SaveGame.decode(SaveGame.encode(old)).data.wear == {}, "W3 a save from before")
func find(l: String, at: Node = null) -> SlantButton:
	for c in (at if at else main.screens).get_children():
		if c is SlantButton and c.label.begins_with(l) and not c.is_queued_for_deletion(): return c
		var r := find(l, c); if r: return r
	return null
## How many colours can be had: every open one is pressed and must be on him afterwards.
func _dyes(id: String) -> int:
	var k := 0
	for i in Wear.COLOURS.size():
		var b := find(Tx.s("dye." + Wear.COLOURS[i][0])) as Swatch
		if b.disabled:
			if b.need != int(Wear.COLOURS[i][3]): return -1
		else:
			b.pressed.emit(); await frames(1); k += int(Wear.of(id).col == i and b.on and main.screens.char_view.model.body_mat.get_shader_parameter("cloth") == Wear.COLOURS[i][1])
	return k
func _page() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.screens.go("chars"); await frames(); find(Tx.s("wear.title")).pressed.emit(); await frames(); ok(main.screens.current == "wear", "W4 the page opens")
	var id: String = main.screens.who; find(Tx.s("wear.none")).pressed.emit(); await frames(); ok(Wear.of(id).head == 1 and main.screens.char_view.model.skel.has_node("wear"), "W4 a headband, and he wears it at once", str(SaveGame.data.wear))
	ok(await _dyes(id) == 5, "W4 five colours without a star, the others say how many they take"); for i in 12: SaveGame.data.career[str(i)] = 3
	main.screens.go("wear"); await frames(); ok(await _dyes(id) == Wear.COLOURS.size(), "W4 all of them with 36 stars"); main.screens.back(); await frames(); ok(main.screens.current == "chars", "W4 and back"); main.screens.go("wear"); await frames(); find(Tx.s("wear.off")).pressed.emit(); await frames(); ok(Wear.bare(Wear.of(id)) and not main.screens.char_view.model.skel.has_node("wear"), "W4 everything off"); main.free()
func _same() -> void:
	var o := []
	for on in 2:
		SaveGame.data.wear = {"lok": {"head": 2, "arm": 3, "leg": 2, "col": 1}} if on else {}; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var L := Roster.LIST; run.start([L[0], L[2], L[4]], [L[1], L[3], L[5]], [3, 3, 3, 3, 3, 3], 11); for i in 1800: run.hold = 0; run.tick()
		var t := ""; for p in run.sim.players: t += "%.5f %.5f %d|" % [p.pos.x, p.pos.y, p.act]
		o.append(t + str(run.sim.score)); run.free()
	ok(o[0] == o[1], "W5 the match is the same with and without")
