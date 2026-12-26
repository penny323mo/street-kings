extends SceneTree
## CR-028: what the big upgrade promises about hoop, floor, effects and surroundings.
var n_ok := 0; var n_bad := 0
func ok(c: bool, what: String) -> void:
	if c: n_ok += 1
	else: n_bad += 1; print("FAIL ", what)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var only := OS.get_cmdline_user_args(); await process_frame
	if only.is_empty() or "hoop" in only: await _hoop()
	if only.is_empty() or "fx" in only: await _fx()
	if only.is_empty() or "place" in only: await _place()
	if only.is_empty() or "faces" in only: await _faces()
	print("spectacle: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(1 if n_bad or n_ok == 0 else 0)

func _hoop() -> void:
	var seen := {}
	for id: String in Stage.COURTS:
		Stage.now = id; var h := Hoop.new(); root.add_child(h); await process_frame; seen[Hoop.LOOK[id].frame] = true
		h.pull(1.0); var top := 0.0; var late := 0.0; var up := 0.0; var board := 0.0
		for i in 150:
			h.step(Vector3(5, 1, 5), Vector3.ZERO, 1.0 / 60.0); var a := rad_to_deg(h.rim_node.rotation.x); top = maxf(top, a); up = minf(up, a); board = maxf(board, absf(rad_to_deg(h.head.rotation.x)))
			if i > 60: late = maxf(late, absf(a))
		ok(top >= 6.0 and top <= 14.0, "%s: a dunk bends the ring %.1f degrees" % [id, top]); ok(late < 0.6, "%s: one second later it still moves %.2f degrees" % [id, late]); ok(up > -7.0, "%s: it springs up %.1f degrees" % [id, up]); ok(board > 0.3 and board < 2.5, "%s: the board shivers %.2f degrees" % [id, board])
		# the ropes stay on their hooks while the ring is down
		h.pull(1.0); for i in 6: h.step(Vector3(5, 1, 5), Vector3.ZERO, 1.0 / 60.0)
		var t := h.head.transform * h.rim_node.transform; var gap := 0.0; for k in Hoop.COLS: gap = maxf(gap, h.D[k].distance_to(t * (h.rest[k] - Hoop.MOUNT)))
		ok(gap < 0.004, "%s: a rope is %.1f mm off its hook" % [id, gap * 1000.0])
		# the clock says what the simulation says, red light only when it is out
		h.show_time(7.2, true, 95.4, 0.016); ok(h.clock.get_shader_parameter("shot") == 8 and h.clock.get_shader_parameter("secs") == 96, "%s: clock shows %s and %s" % [id, h.clock.get_shader_parameter("shot"), h.clock.get_shader_parameter("secs")])
		h.show_time(0.0, true, 95.0, 0.016); ok(h.edge.get_shader_parameter("power") > 1.0 and (h.edge.get_shader_parameter("col") as Color).r > 0.9, "%s: no red light at zero" % id)
		h.show_time(5.0, false, 95.0, 0.016); ok(h.clock.get_shader_parameter("shot") == -1, "%s: a game without a shot clock shows one" % id); h.free()
	Stage.now = "macau"; ok(seen.size() == Stage.COURTS.size(), "two courts have the same hoop")

## An Fx that only adds up how large the light round one man is.
class Paint extends Fx:
	var area := 0.0; var at := Vector3.ZERO; var balls := 0
	func near(p: Vector3) -> bool: return Vector2(p.x - at.x, p.z - at.z).length() < 1.6
	func line(p: Vector3, d: Vector3, _v: Vector3, w: float, _c: Color, _life: float, _wait := 0.0) -> void: area += 4.0 * d.length() * w if near(p) else 0.0
	func still(p: Vector3, d: Vector3, w: float, _c: Color, _life: float) -> void: area += 4.0 * d.length() * w if near(p) else 0.0
	func ring(p: Vector3, _c: Color, r := 1.4) -> void: area += TAU * r * 0.12 if near(p) else 0.0
	func glow(_p: Vector3, _r: float, _c: Color, _life := 0.3) -> void: balls += 1
	func burst(_at: Vector3, _c: Color, _n: int, _s: float, _z := 0.07, _u := 0.4, _l := 0.5) -> void: pass

## D1: every action has a look of its own; D2: big moments hold the picture for at most four ticks; the switch in the settings turns all of it off.
func _fx() -> void:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[0], Roster.LIST[3], Roster.LIST[5]], [Roster.LIST[1], Roster.LIST[2], Roster.LIST[4]], [3, 3, 3, 3, 3, 3], 5); run.fixed_alpha = 1.0
	var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); await process_frame; var L := PlayerSim.Act.LAYUP; var S := PlayerSim.Act.SHOT; var D := PlayerSim.Act.DUNK; var f := v.fx; var p := f.pop
	var acts := {"pass": {"type": "PASS", "who": 0, "to": 1, "kind": 0}, "catch": {"type": "CATCH", "who": 1, "from": 0, "feed": 0.9}, "shot": {"type": "SHOT", "who": 0, "kind": S, "tc": 1}, "perfect": {"type": "SHOT", "who": 0, "kind": S, "tc": 0}, "lay-up": {"type": "SHOT", "who": 0, "kind": L, "tc": 1},
		"block": {"type": "BLOCK", "who": 3, "on": 0}, "steal": {"type": "STEAL", "who": 3, "on": 0}, "deflect": {"type": "DEFLECT", "who": 3}, "rebound": {"type": "GAIN", "who": 3, "how": "REBOUND", "change": true}, "dribble": {"type": "BOUNCE", "who": 0, "v": 5.0}, "bounce": {"type": "BOUNCE", "who": -1, "v": 5.0}, "move": {"type": "MOVE", "who": 0, "act": PlayerSim.Act.CROSS, "chain": 1},
		"signature": {"type": "MOVE", "who": 0, "act": PlayerSim.Act.CROSS, "chain": 4, "sig": true}, "take-off": {"type": "TAKEOFF", "who": 0}, "dunk": {"type": "DUNK", "who": 0}, "swish": {"type": "BASKET", "who": 0, "team": 0, "pts": 2, "swish": true, "kind": S}, "three": {"type": "BASKET", "who": 0, "team": 0, "pts": 3, "swish": true, "kind": S}, "off the ring": {"type": "BASKET", "who": 0, "team": 0, "pts": 2, "swish": false, "kind": S},
		"lay-up in": {"type": "BASKET", "who": 0, "team": 0, "pts": 2, "swish": true, "kind": L}, "bump": {"type": "BUMP", "who": 0, "with": 3, "v": 4.0}, "ankles": {"type": "ANKLES", "who": 0, "on": 3}, "fooled": {"type": "FOOLED", "who": 0, "on": 3}, "clutch": {"type": "CLUTCH", "who": 0}, "euro": {"type": "EURO", "who": 0}, "on fire": {"type": "FIRE", "who": 0, "team": 0}, "stop": {"type": "STOP_POINT", "who": 3, "team": 1}, "ultimate": {"type": "ULT", "who": 0, "kind": "phantom"}}
	var looks := {}; var most := 0
	for k: String in acts:
		p.last.clear(); f.tr = {"c": Color(1, 1, 1, 0), "w": 0.0, "n": 0}; var n0 := p.born; f.event(acts[k], run.sim); var n := p.born - n0; most = maxi(most, n); var sig := str(p.last) + str(f.tr); ok(n >= 1 and n < 170, "%s draws %d pieces" % [k, n]); ok(not looks.has(sig), "%s looks like %s" % [k, looks.get(sig)]); looks[sig] = k
	var n1 := p.born; f.on = false; for k: String in acts: f.event(acts[k], run.sim)
	f.bodies(run.sim, v.chars, 0.016); ok(p.born == n1, "the switch leaves %d effects on" % (p.born - n1)); f.on = true
	for k: String in ["BLOCK", "STEAL", "DUNK"]: run.hold = 0; v._event({"type": k, "who": 3, "on": 0}); ok(run.hold >= 2 and run.hold <= 4, "%s holds the picture %d ticks" % [k, run.hold])
	# CR-121: while a signature move runs one sees it on him: light of some size near the man, every second of it, on the ball too when the ball is what it changes
	var c := Paint.new(); root.add_child(c); var show := UltShow.new(); show.fx = c; var man := run.sim.players[0]; var was: Dictionary = man.data; var had := run.sim.owner; var vel := man.vel
	for id: String in ["mika", "rocco", "imani", "chiu", "bao"]:
		man.data = Roster.by_id(id); man.ult = 300; man.vel = Vector2(3.0, 0.0); run.sim.owner = 0; c.area = 0.0; c.at = v.chars[0].global_position; c.balls = 0; for i in 60: show.step(run.sim, v.chars, c.at + Vector3(0.3, 0.8, 0.2), 1.0 / 60.0)
		print("  %s: %.2f square metres of light a second" % [Ult.kind(man), c.area]); ok(c.area > 2.0, "%s: only %.2f square metres of light a second round him" % [Ult.kind(man), c.area])
		if id == "mika": ok(c.balls >= 15, "rain: the ball shines %d times a second" % c.balls)
	man.data = was; man.ult = 0; man.vel = vel; run.sim.owner = had; c.free()
	# D2: the setting for camera shake reaches every hit: off means the picture neither trembles nor leans in
	var reach := {}
	for sc: float in [1.0, 0.0]:
		run.hold = 0; v.focus = -1; v.shake_scale = sc; v.shake = 0.0; v.punch = 0.0; v._process(0.0); var rest := v.cam.transform; var far := 0.0
		for k: String in ["DUNK", "BLOCK", "STEAL", "ANKLES"]:
			v._event({"type": k, "who": 3, "on": 0}); v.focus = -1; v.punch_t = 0.3
			for i in 12: v._process(0.0); far = maxf(far, v.cam.position.distance_to(rest.origin) + v.cam.basis.z.distance_to(rest.basis.z))
		reach[sc] = far
	v.shake_scale = 1.0; ok(reach[1.0] > 0.01 and reach[0.0] < 0.0001, "camera shake off still moves the picture: %s" % reach)
	# a whole minute of play: the pool never runs over, and what is dead is not drawn
	run.hold = 0; var busy := 0; var stamps: Array[int] = []
	for i in 3600: run.tick(); var b := p.born; v._process(1.0 / 60.0); stamps.append(p.born)
	for i in range(100, stamps.size()): busy = maxi(busy, stamps[i] - stamps[i - 100])
	ok(busy < Pop.N, "%d effects were born within the longest life of 1.6 s, the pool holds %d" % [busy, Pop.N]); p.step(5.0); ok(not p.visible, "dead effects are still drawn"); print("effects: biggest action %d pieces, busiest 1.6 s %d of %d" % [most, busy, Pop.N]); v.free(); run.free()

## CR-033 R3: in the close-up of a signature move the face is large, in the upper half and clear of the banner with the name; R4: the clouds close round the sky.
func _faces() -> void:
	await process_frame; var sz := root.get_visible_rect().size; var h := sz.y
	for k in 6:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var o := range(6).map(func(i: int) -> Dictionary: return Roster.LIST[(i + k) % 6]); run.start(o.slice(0, 3), o.slice(3), [2, 2, 2, 2, 2, 2], 5 + k); var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false)
		for i in 400: run.hold = 0; run.tick(); v._process(1.0 / 60.0)
		v._event({"type": "ULT", "who": 0, "kind": Ult.kind(run.sim.players[0])}); v._process(1.0 / 60.0); var c := v.chars[0]; var hd := c.skel.global_transform * c.skel.get_bone_global_pose(c.skel.find_bone("head")).origin
		var at := v.cam.unproject_position(hd); var top := v.cam.unproject_position(hd + Vector3(0, 0.26, 0)); var big := absf(at.y - top.y) / h
		ok(v.focus == 0 and top.y > 0.02 * h and at.y < 0.52 * h and absf(at.x / sz.x - 0.5) < 0.08 and big > 0.20 and v.cam.position.distance_to(hd) < 2.2, "R3 %s: chin at %.2f, crown at %.2f of the height" % [run.sim.players[0].data.id, at.y / h, top.y / h]); v.free(); run.free()
	var sky := FileAccess.get_file_as_string("res://shaders/sky.gdshader"); var layers := RegEx.create_from_string("n\\(vec2\\(turn \\* (\\d+)\\.0, [^)]*\\), (\\d+)\\.0\\)").search_all(sky)
	ok(layers.size() == 3 and layers.all(func(r: RegExMatch) -> bool: return r.get_string(1) == r.get_string(2)), "R4: %d layers of cloud close round the sky" % layers.size())

## C1/C2: at least five kinds of things move round every court, all in one mesh; everybody in the crowd has a second pose; the board answers what happened. E1: glow only on the highest level and only at night.
func _place() -> void:
	for id: String in Stage.COURTS:
		var st := Stage.new().build(id); root.add_child(st); await process_frame; var kinds := {}; var m := Stage._mesh("res://assets/env/%s.stg" % id)
		var a: Array = (m.live as ArrayMesh).surface_get_arrays(0); for uv: Vector2 in a[Mesh.ARRAY_TEX_UV]: kinds[int(uv.y + 0.001)] = true
		kinds.erase(0); ok(kinds.size() >= 4, "%s: only %s move" % [id, kinds.keys()]); ok(not kinds.keys().any(func(k: int) -> bool: return k > 10), "%s: unknown movement %s" % [id, kinds.keys()])
		var c: Array = (m.crowd as ArrayMesh).surface_get_arrays(0); var who := {}; var cu: PackedFloat32Array = c[Mesh.ARRAY_CUSTOM0]; var uvs: PackedVector2Array = c[Mesh.ARRAY_TEX_UV]
		for i in uvs.size(): var d := Vector3(cu[i * 4], cu[i * 4 + 1], cu[i * 4 + 2]).length(); who[uvs[i].x] = maxf(who.get(uvs[i].x, 0.0), d)
		ok(who.size() == st.spots.size() and who.size() >= 25, "%s: %d people, %d heads known" % [id, who.size(), st.spots.size()]); ok(who.values().min() > 0.35 and who.values().max() < 2.2, "%s: a hand travels %.2f to %.2f m to the second pose" % [id, who.values().min(), who.values().max()])
		# CR-031: a body is whole: no long torn triangle, soles on the floor he stands or sits over, all of one person in one place
		var cv: PackedVector3Array = c[Mesh.ARRAY_VERTEX]; var ci: PackedInt32Array = c[Mesh.ARRAY_INDEX]; var longest := 0.0; var mixed := 0; var sole := {}; var tris := {}; var box := {}
		for t in range(0, ci.size(), 3):
			tris[uvs[ci[t]].x] = tris.get(uvs[ci[t]].x, 0) + 1
			for e in 3: longest = maxf(longest, cv[ci[t + e]].distance_to(cv[ci[t + (e + 1) % 3]])); mixed += int(uvs[ci[t + e]].x != uvs[ci[t]].x)
		for i in cv.size(): var w := uvs[i].x; sole[w] = minf(sole.get(w, 9.0), floorf(uvs[i].y) / 64.0); var bb: AABB = box.get(w, AABB(cv[i], Vector3.ZERO)); box[w] = bb.expand(cv[i])
		ok(longest < 0.42 and mixed == 0, "%s: a triangle of a body %.2f m long, %d between two people" % [id, longest, mixed]); ok(m.built.size() == who.size() and m.built.min() >= 1500 and m.built.max() <= 3400 and tris.values().min() >= m.built.min() * 0.4, "%s: %d to %d triangles a person, %d to %d of them ever seen from the court" % [id, m.built.min(), m.built.max(), tris.values().min(), tris.values().max()])          # CR-034 M1; CR-035: a back that no camera can see is not drawn
		var lo := {}; for t in range(0, m.crowd_lo.size(), 3): lo[uvs[m.crowd_lo[t]].x] = lo.get(uvs[m.crowd_lo[t]].x, 0) + 1
		st.simple(true); var few: int = (st.people.mesh as ArrayMesh).surface_get_array_index_len(0); st.simple(false); ok(lo.size() == who.size() and lo.values().max() <= 1800 and few == m.crowd_lo.size() and st.people.mesh == st.fine, "%s: the simple level has %d people of at most %d triangles" % [id, lo.size(), lo.values().max()])
		var whole := {}; var gap := []          # CR-035: nobody loses his legs in the simple level: from the soles to the hair every eighth of a body has something in it
		for t in range(0, m.crowd_lo.size(), 3):
			var w := uvs[m.crowd_lo[t]].x; var bb: AABB = box[w]; var y0 := minf(cv[m.crowd_lo[t]].y, minf(cv[m.crowd_lo[t + 1]].y, cv[m.crowd_lo[t + 2]].y)); var y1 := maxf(cv[m.crowd_lo[t]].y, maxf(cv[m.crowd_lo[t + 1]].y, cv[m.crowd_lo[t + 2]].y))
			for e in 8: if y0 < bb.position.y + bb.size.y * (e + 0.6) / 8.0 and y1 > bb.position.y + bb.size.y * (e + 0.4) / 8.0: whole[[w, e]] = whole.get([w, e], 0) + 1
		for w: float in box: for e in 8: if whole.get([w, e], 0) < 4: gap.append([w, e])
		ok(gap.is_empty(), "%s: the simple level has holes in %d places %s" % [id, gap.size(), gap.slice(0, 3)])
		ok(sole.values().max() <= 0.30 and box.values().all(func(b: AABB) -> bool: return b.size.y > 0.75 and b.size.y < 2.0 and maxf(b.size.x, b.size.z) < 1.1), "%s: feet up to %.2f m over the floor" % [id, sole.values().max()])
		for q: Array in [[{"type": "BASKET", "pts": 3, "kind": PlayerSim.Act.SHOT}, true, 0.9], [{"type": "BASKET", "pts": 2, "kind": PlayerSim.Act.LAYUP}, false, 0.4], [{"type": "BLOCK"}, false, 0.7], [{"type": "GAME_OVER"}, true, 0.9]]:
			st.beat = 0.0; st.show = 9.0; st.event(q[0]); ok((st.show == 0.0) == q[1] and st.beat >= q[2], "%s: %s gives fireworks %s, noise %.2f" % [id, q[0], st.show == 0.0, st.beat])
		for i in 200: st._process(1.0 / 60.0)
		ok(st.show > 3.0 and st.beat < 0.15, "%s: quiet again after three seconds" % id)
		# CR-033: the fourth side stands behind the match camera, closes the view in every direction and the whole court keeps the limits of CR-034
		var bv: PackedVector3Array = (m.back as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var near := 99.0; var high := []; high.resize(11); high.fill(0.0); var all := 0
		for w: Vector3 in bv: near = minf(near, w.z); var yaw := rad_to_deg(atan2(w.x, w.z - 7.0)); if absf(yaw) < 55.0: var u := int((yaw + 55.0) / 10.0); high[u] = maxf(high[u], rad_to_deg(atan2(w.y - 1.2, Vector2(w.x, w.z - 7.0).length())))
		for k: String in m: if m[k] is ArrayMesh: all += (m[k] as ArrayMesh).surface_get_array_index_len(0) / 3
		var still: int = ((m.solid as ArrayMesh).surface_get_array_index_len(0) + (m.back as ArrayMesh).surface_get_array_index_len(0)) / 3
		ok(near >= (19.0 if id != "rooftop" else 15.9), "%s: the fourth side begins at %.1f m" % [id, near]); ok(high.min() > 3.0, "%s: a hole in the fourth side, heights %s" % [id, high.map(func(x: float) -> float: return snappedf(x, 0.1))]); var far := 0.0; for k: String in ["solid", "back"]: for w: Vector3 in (m[k] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: if w.y > 0.0: far = maxf(far, w.distance_to(Vector3(0, -4, 0)))
		ok(far < 145.0 and "CLIP_SPACE_FAR" in FileAccess.get_file_as_string("res://shaders/sky.gdshader"), "%s: something stands %.0f m away, the sky or the end of the view (160) cuts it" % [id, far]); ok(all <= 175000 and still <= 65000, "%s: %d triangles, %d of them stand still" % [id, all, still])
		var cm := Camera3D.new(); root.add_child(cm); cm.current = true; var shown := []
		for z: float in [6.0, 14.4, 18.0, 23.0]: cm.position = Vector3(0, 4.0, z); st._process(0.0); shown.append(st.back.visible)
		cm.free(); ok(shown == [true, true, false, false], "%s: the wall behind the match camera is shown %s" % [id, shown])
		# KI-53: time times wind grows without end and tears a leaf into a line across the picture; the middle of a leaf must also be the same number at its four corners. tests/shot_live.gd looks at the pictures
		var code := FileAccess.get_file_as_string("res://shaders/live.gdshader"); var bare := RegEx.create_from_string("//[^\\n]*").sub(code, "", true); ok(RegEx.create_from_string("\\bt \\* *((\\([^()]*\\)|[\\w.]+) *\\* *)*(\\([^()]*\\bwind\\b|wind\\b)").search(bare) == null and not "TIME" in bare, "%s: a movement multiplies time by the wind" % id)
		var la: Array = (m.live as ArrayMesh).surface_get_arrays(0); var lu: PackedVector2Array = la[Mesh.ARRAY_TEX_UV]; var lv: PackedVector3Array = la[Mesh.ARRAY_VERTEX]; var lc: PackedFloat32Array = la[Mesh.ARRAY_CUSTOM0]; var off := 0.0
		for i in lv.size(): if floorf(lu[i].y + 0.001) == 8.0: for x in 3: var q8 := (lv[i][x] - lc[i * 3 + x]) * 64.0; off = maxf(off, absf(q8 - roundf(q8)))
		ok(off < 0.05, "%s: the middle of a leaf is %.3f from its grid" % [id, off])
		# CR-030 T3: real places: no lanterns, no board of running lights, only the plates that hang there; fireworks belong to the lake and obey the switch for effects
		ok(not kinds.has(3) and not m.has("led") and ((m.signs as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() <= 12, "%s: decoration that was never there %s" % [id, kinds.keys()]); ok(kinds.has(10) == (id == "harbor"), "%s: fireworks %s" % [id, kinds.has(10)])
		st.party = false; st.show = 9.0; st.event({"type": "GAME_OVER"}); ok(st.show == 9.0, "%s: the switch leaves the fireworks on" % id); st.party = true
		var q := AutoQuality.new(); root.add_child(q); q.set_process(false); var glow := []; var was := AutoQuality.rung
		for r in 5: AutoQuality.rung = r; q.extras(); glow.append(get_nodes_in_group("air").any(func(w: Node) -> bool: return (w as WorldEnvironment).environment.glow_enabled))
		AutoQuality.rung = was; ok(glow == [false, false, false, false, id == "harbor"], "%s: glow by level %s" % [id, glow]); q.free(); st.free()
