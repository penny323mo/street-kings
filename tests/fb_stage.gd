extends SceneTree
## The football pitches: godot --headless --path game -s ../tests/fb_stage.gd
## Measures, names, budget, the net that answers the ball, boards that give way, the near side that never blocks the view.
const TRIS := 90000                                       # everything a pitch has, seen or not. The basketball court "macau" draws 161,117 with its hoop (measured 2026-12-24 with tests/shot_stage.gd on a Mac), but here six players run about
const DRAWS := 14
const BYTES := 1835008                                    # 1.75 MB for one pitch: all of them have to fit under the 25 MB of the whole game
const STG := 1024 * 1024
const STRAY := 12                                         # a grain of the jpeg, never a patch: the smallest one that was wrong had 240
var bad := 0
func ok(c: bool, t: String) -> void:
	print("PASS " if c else "FAIL ", t); if not c: bad += 1
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	for id: String in FbStage.PITCHES: await _pitch(id)
	for f: String in ["env/macau", "env/harbor", "env/rooftop", "world/map"] + FbStage.PITCHES.keys().map(func(k: String) -> String: return "fb/" + k): _file(f)
	ok(FbStage.has("areia") and not FbStage.has("nowhere"), "has() knows the pitches")
	print("fb_stage ", "PASS" if bad == 0 else "FAIL (%d)" % bad); quit(0 if bad == 0 else 1)
func _tris(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count(): n += (m as ArrayMesh).surface_get_array_index_len(i) / 3 if m is ArrayMesh else (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
func _pitch(id: String) -> void:
	for l: String in ["zh", "en"]: ok(FbStage.title(id, l) != "" and FbStage.subtitle(id, l) != "", "%s: name in %s: %s, %s" % [id, l, FbStage.title(id, l), FbStage.subtitle(id, l)])
	ok(Places.has(id) and Places.by_id(id).pitch == id and Places.built(id, "football") and FbStage.title(id, "zh") == Places.by_id(id).name[0], "%s: a place of the map, which knows this pitch and gives it its name" % id)
	var st := FbStage.new(); root.add_child(st); ok(st.build(id) == st and st is Stage and st.is_in_group("stage"), "%s: built, and the picture levels find it" % id)
	ok(FbStage.rim() == FbStage.PITCHES[id].rim, "%s: players get the rim light of this pitch" % id)
	# the baked place was made for the measures of today
	var hd := Stg.head("res://assets/fb/%s.stg" % id); var P: Dictionary = hd.pitch
	var same := true; var now := {"HALF_L": FbPitch.HALF_L, "HALF_W": FbPitch.HALF_W, "GOAL_W": FbPitch.GOAL_W, "GOAL_H": FbPitch.GOAL_H, "GOAL_D": FbPitch.GOAL_D, "POST": FbPitch.POST, "BOARD_H": FbPitch.BOARD_H, "CAGE_H": FbPitch.CAGE_H, "R": FbPitch.R}
	for k: String in now: if absf(float(P.get(k, -1.0)) - float(now[k])) > 1e-6: same = false; print("     ", k, " ", P.get(k), " in the assets, ", now[k], " in FbPitch")
	ok(same, "%s: assets were built for the measures in FbPitch" % id)
	var sn: Array = hd.get("sun", [0, 0, 0]); ok(Vector3(sn[0], sn[1], sn[2]).distance_to(FbStage._key(FbStage.PITCHES[id])) < 0.002, "%s: walls and players have the same sun" % id)
	var fl := FbStage.tex("floor_%s.jpg" % id); var want := (FbPitch.HALF_L + FbStage.EDGE) / (FbPitch.HALF_W + FbStage.EDGE); ok(absf(float(fl.get_width()) / fl.get_height() - want) < 0.003, "%s: the floor picture has the shape of the floor" % id)
	_paint(id, fl)
	# nobody stands on the pitch or in a goal, everybody has a head over the ground
	var inside := 0; for p: Vector3 in st.spots: if absf(p.x) < FbPitch.HALF_L + 0.2 and absf(p.z) < FbPitch.HALF_W + 0.2 or absf(p.x) < FbPitch.HALF_L + FbPitch.GOAL_D + 0.3 and absf(p.z) < FbPitch.GOAL_W * 0.5 + 0.3 or p.y < 0.7: inside += 1
	ok(st.spots.size() >= 24 and inside == 0, "%s: %d people, none of them on the pitch or in a goal" % [id, st.spots.size()])
	# budget
	var n := 0; var d := 0
	for c in st.find_children("*", "MeshInstance3D", true, false): n += _tris((c as MeshInstance3D).mesh); d += 1
	ok(n <= TRIS and d <= DRAWS, "%s: %d triangles in %d meshes, at most %d in %d" % [id, n, d, TRIS, DRAWS])
	var sz := 0; for f in DirAccess.get_files_at("res://assets/fb"): if not f.ends_with(".import") and id in f: sz += FileAccess.get_file_as_bytes("res://assets/fb/" + f).size()
	var stg := FileAccess.get_file_as_bytes("res://assets/fb/%s.stg" % id).size(); ok(sz <= BYTES and stg <= STG, "%s: files of its own %.2f MB, at most 1.75; the place itself %.2f MB, at most 1" % [id, sz / 1048576.0, stg / 1048576.0])
	for c in st.find_children("*", "GeometryInstance3D", true, false): if (c as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: ok(false, "%s: %s casts a shadow: the standing shadows are painted" % [id, c.name])
	var full := _tris(st.people.mesh); st.simple(true); var few := _tris(st.people.mesh); st.simple(false); ok(few < full * 0.75 and _tris(st.people.mesh) == full, "%s: simple people %d of %d triangles, and back" % [id, few, full])
	await _net(st, id); await _cage(st, id)
	# whatever comes, nothing breaks: events without a place, with a flat place, unknown ones
	for e: Dictionary in [{"type": "GOAL", "team": 0}, {"type": "WALL"}, {"type": "POST", "v": 9.0}, {"type": "NET", "v": 12.0}, {"type": "WALL", "pos": Vector2(3, 7.5), "v": 9.0}, {"type": "SOMETHING"}, {}]: st.event(e)
	ok(st.beat >= 0.99, "%s: a goal brings everybody to their feet" % id); st._process(4.0); ok(st.beat < 0.1, "%s: and they sit down again" % id)
	st.free()
## Every baked place opens (stg.gd): no number is lost on the way, every corner exists, and everybody in the crowd has a normal of length one for both of their poses.
func _file(f: String) -> void:
	var m := Stg.open("res://assets/%s.stg" % f); var wrong := []; var points := 0
	for k: String in m:
		if not m[k] is ArrayMesh: continue
		var a := (m[k] as ArrayMesh).surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; points += v.size(); var ix: Array = Array(a[Mesh.ARRAY_INDEX]); if ix.min() < 0 or ix.max() >= v.size() or m.has(k + "_lo") and Array(m[k + "_lo"]).max() >= v.size(): wrong.append(k + " corners")
		if not (m[k] as ArrayMesh).get_aabb().is_finite() or (m[k] as ArrayMesh).get_aabb().get_longest_axis_size() > 1000.0: wrong.append(k + " size")
		if k != "crowd": continue
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var odd := 0; if c.size() != v.size() * 4: wrong.append("poses"); continue
		for i in v.size(): var w := int(c[i * 4 + 3]); var q := (Vector3(w >> 14, w >> 7 & 127, w & 127) - Vector3.ONE * 64.0) / 60.0; odd += int(absf(q.length() - 1.0) > 0.12 or absf(n[i].length() - 1.0) > 0.05)
		if odd: wrong.append("%d normals of people" % odd)
	ok(points > 5000 and wrong.is_empty(), "%s: file opens, %d points %s" % [f, points, wrong if wrong else ""])
## The paint of the goal areas ends at their line, on both sides: a patch of it once stuck out into the ground. Read from the picture as it ships. Both paints are measured in the picture (the middle value of many places, so wear does not count).
## Between the two there is a straight line of mixtures; a pixel has the area's paint when it lies in the far part of that line and close to it. The line of the area itself is drawn by the shader over the border, so its width is left out.
const AREA := 4.0                                         # "marks" in fb_floor.gdshader and dee() in fb_floor.py
const LINE := 0.08
func _paint(id: String, tx: Texture2D) -> void:
	var im := tx.get_image(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGB8); var w := im.get_width(); var raw := im.get_data(); var k := w / (2.0 * (FbPitch.HALF_L + FbStage.EDGE)); var ground := [[], [], []]; var area := [[], [], []]; var at := PackedInt32Array(); var where := PackedByteArray()
	for y in im.get_height(): for x in w:
		var px := (x + 0.5) / k - FbPitch.HALF_L - FbStage.EDGE; var pz := (y + 0.5) / k - FbPitch.HALF_W - FbStage.EDGE; var band := minf(FbPitch.HALF_L - absf(px), FbPitch.HALF_W - absf(pz)); if band < 1.05 or Vector2(px, pz).length() < FbPitch.CIRCLE + LINE: continue
		var d := Vector2(FbPitch.HALF_L - absf(px), maxf(absf(pz) - FbPitch.GOAL_W * 0.5, 0.0)).length() - AREA; if absf(d) < LINE: continue
		var o := (y * w + x) * 3; at.append(o); where.append(int(d < 0.0)); if (x + y * 7) % 23 == 0: for c in 3: (area if d < 0.0 else ground)[c].append(raw[o + c])
	var g := _middle(ground); var r := _middle(area); var dir := r - g; var l := dir.length(); var out := 0; var inn := 0
	for i in at.size():
		var v := Vector3(raw[at[i]], raw[at[i] + 1], raw[at[i] + 2]) - g; var t := v.dot(dir) / (l * l); if (v - dir * t).length() > 0.25 * l: continue
		if where[i] == 0 and t > 0.62: out += 1
		if where[i] == 1 and t < 0.38: inn += 1
	ok(l > 45.0 and out <= STRAY and inn <= STRAY, "%s: the paint of the goal areas ends at their line: %d pixels of it outside, %d of the ground inside, at most %d" % [id, out, inn, STRAY])
func _middle(l: Array) -> Vector3:
	var v := Vector3.ZERO
	for c in 3: l[c].sort(); v[c] = l[c][l[c].size() / 2]
	return v
## A shot into the net, in steps of dt: the farthest any knot went, when it was still again, where the farthest knot was.
func _shoot(st: FbStage, v: float, dt: float, side := 1.0) -> Dictionary:
	var g: FbGoal = st.goals[1 if side > 0.0 else 0]; g.off.fill(Vector3.ZERO); g.vel.fill(Vector3.ZERO); g.awake = 0.0; g.last = Vector3.INF; g.spare = 0.0
	var plane := FbPitch.HALF_L + FbPitch.GOAL_D; var p := Vector3((plane - 1.6) * side, 0.95, 0.4); var bv := Vector3(v * side, 0, 0); var most := 0.0; var at := Vector3.ZERO; var out := 0.0; var t := 0.0; var told := false
	while t < 5.0:
		t += dt
		if absf(p.x) >= plane - FbPitch.R and not told: told = true; st.event({"type": "NET", "at": Vector3(plane * side, p.y, p.z), "v": v}); bv = Vector3(-0.8 * side, -1.0, 0)
		p += bv * dt; p.y = maxf(p.y, FbPitch.R); p.x = clampf(absf(p.x), 0.0, plane) * side; st.ball_at(p, bv); g.step(p, bv, dt)
		var r := g.reach(); if r > most: most = r; for k in g.off.size(): if g.off[k].length() >= r - 1e-6: at = g.rest[k]; out = g.off[k].normalized().dot(g.out[k])
	return {"most": most, "at": at, "out": out, "end": g.reach(), "awake": g.awake}
func _net(st: FbStage, id: String) -> void:
	var a := _shoot(st, 8.0, 1.0 / 60.0); var b := _shoot(st, 24.0, 1.0 / 60.0); var c := _shoot(st, 24.0, 1.0 / 30.0); var l := _shoot(st, 24.0, 1.0 / 60.0, -1.0)
	print("     net: 8 m/s ", snappedf(a.most, 0.001), " m, 24 m/s ", snappedf(b.most, 0.001), " m, at 30 pictures a second ", snappedf(c.most, 0.001), " m, left ", snappedf(l.most, 0.001), " m")
	ok(b.most > 0.22 and b.most <= FbGoal.MOST + 0.001 and a.most > 0.05 and b.most > a.most * 1.5, "%s: a hard shot bulges the net farther than a soft one" % id)
	ok((b.at as Vector3).distance_to(Vector3(FbPitch.HALF_L + FbPitch.GOAL_D, 0.95, 0.4)) < 0.45 and b.out > 0.7, "%s: where the ball struck, and outwards" % id)
	ok(b.end < 0.005 and b.awake <= 0.0, "%s: then it hangs still and sleeps" % id); ok(absf(c.most - b.most) < b.most * 0.25, "%s: the same at 30 and at 60 pictures a second" % id); ok(absf(l.most - b.most) < b.most * 0.15 and (l.at as Vector3).x < 0.0, "%s: and in the other goal" % id)
	var g: FbGoal = st.goals[1]; var tied := true; for k in g.rest.size(): if g.hold[k] < 0.0 and (absf(g.rest[k].x - FbPitch.HALF_L) > 0.03 or g.off[k] != Vector3.ZERO): tied = false
	ok(tied and g.rest.size() <= FbGoal.SLOTS, "%s: the net is tied to posts and bar, %d knots" % [id, g.rest.size()])
func _cage(st: FbStage, id: String) -> void:
	st.cage.ages = PackedFloat32Array([9.0, 9.0, 9.0, 9.0]); ok(st.cage.quiet(), "%s: the cage is still" % id); st.event({"type": "WALL", "at": Vector3(2, 2.5, -FbPitch.HALF_W), "v": 20.0}); ok(not st.cage.quiet(), "%s: a ball against the wire makes it ring" % id)
	for i in 130: st.cage.step(1.0 / 60.0, null)
	ok(st.cage.quiet(), "%s: for less than two seconds" % id)
	var cam := Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 7, 15); await process_frame; st.cage.step(0.01, cam); var h: Vector4 = st.cage.hard.get_shader_parameter("hide"); ok(h == Vector4(0, 0, 1, 0) and st.cage.hard.get_shader_parameter("lid") == 1.0, "%s: for the match camera the near side and the net above are away" % id)
	cam.position = Vector3(0, 2, 0); st.cage.step(0.01, cam); ok(st.cage.hard.get_shader_parameter("hide") == Vector4.ZERO, "%s: from inside the whole cage stands" % id); cam.free()
