extends SceneTree
## godot --headless --path game -s ../tests/world_grounds.gd [-- place ...]   Every ground of grounds.json as somebody finds it who gets off the bus there (CR-056): he can get to the three, the king, the ball and the stop; the ground ends at something one sees; whatever is solid is in the way and
## whatever is in the way can be seen; the camera is in no wall; the match is the one of the map and he comes back to the spot.
const DT := 1.0 / 60.0
const STEP := 0.25                         # m between the points somebody might stand on
const FINE := 0.1                          # m: how closely the surfaces are looked at
var good := 0; var bad := 0; var e: Explore; var got := []; var rng := RandomNumberGenerator.new(); var where := ""
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", where, ": ", what)
func _initialize() -> void: _all.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func make(d: Dictionary, spawn := "") -> void:
	if e: e.queue_free(); await frames(2)
	got = []; e = Explore.new(); root.add_child(e); e.setup("lok", where, spawn, d); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; e.device = "touch"
	e.play.connect(func(c: Dictionary) -> void: got.append(["play", c])); e.map.connect(func() -> void: got.append(["map"]))
func steer(v: Vector2) -> void: var c: Control = e.touch if e.with_ball else e.pad; e.touch.stick_id = TouchControls.NONE; e.pad.stick_id = TouchControls.NONE; if v != Vector2.ZERO: c.stick_id = 1; c.stick_v = v
func go(t: float, v := Vector2.ZERO, show := true) -> void: for i in roundi(t * 60.0): steer(v); e.tick(); if show: e.view._process(DT); e._process(DT)
func button(w: String) -> SlantButton:
	if e.sheet != null: for c in e.sheet.get_children(): if c is SlantButton and w in c.label: return c
	return null
## Every point he can get to from p, a step at a time. free: also over the edge of the area, to see what holds him.
func flood(p: Vector2, free: bool) -> Dictionary:
	var a: Array = e.street.plan.area; var o := Vector2i((p / STEP).round()); var seen := {}; var q: Array[Vector2i] = []
	for x in range(-2, 3): for y in range(-2, 3): var s := o + Vector2i(x, y); if e.street.free_at(Vector2(s) * STEP, Explore.BODY) and not seen.has(s): seen[s] = true; q.append(s)
	while not q.is_empty() and seen.size() < 90000:
		var c: Vector2i = q.pop_back()
		for v: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + v; var w := Vector2(n) * STEP; if seen.has(n): continue
			if not free and not e._inside(w) or not Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1]).grow(4.0).has_point(w): continue
			if e.street.free_at(w, Explore.BODY) and e.street.free_at(w - Vector2(v) * STEP * 0.5, Explore.BODY - 0.01): seen[n] = true; q.append(n)
	return seen
static func close(s: Dictionary, p: Vector2) -> float:
	var best := INF; for q: Vector2i in s: best = minf(best, (Vector2(q) * STEP).distance_squared_to(p))
	return sqrt(best)
## Where something solid is seen between the knee and the shoulder: cells of 0.1 m. Of what moves only trunks count, nets and people are left out: people are asked for by GroundScene.feet().
func solid() -> Dictionary:
	var S := {}; var A: Array = e.street.plan.area; var r := Rect2(A[0], A[1], A[2] - A[0], A[3] - A[1]).grow(1.0); var st: Node3D = e.stage; var todo: Array = [st, e.scene] + ([e.view.hoop] if e.hoops else []); var walls: Material = (e.scene.get_node("Fourth") as MeshInstance3D).material_override
	while not todo.is_empty():
		var n: Node = todo.pop_back(); if n is CharModel or n is CageBall or n is StreetBus or n is Node3D and not (n as Node3D).visible: continue
		todo.append_array(n.get_children()); var mm := (n as MultiMeshInstance3D).multimesh if n is MultiMeshInstance3D else null; var m: Mesh = mm.mesh if mm != null else (n as MeshInstance3D).mesh if n is MeshInstance3D else null; if m == null or m.get_surface_count() == 0: continue
		var piece: Array = e.scene.pieces.get(String(n.name).to_lower(), []) if mm != null else []; if (n as GeometryInstance3D).material_override != walls and piece.is_empty() and not e.view.hoop.is_ancestor_of(n) and not n.get_parent() is FbCage and not String(n.name).begins_with("Sit"): continue
		var a := m.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: Variant = a[Mesh.ARRAY_INDEX]; var I: PackedInt32Array = ix if ix != null else PackedInt32Array(range(V.size())); var T: Array = [(n as Node3D).global_transform]
		if mm != null: T = piece          # a run without a window does not keep what a MultiMesh was told
		for t: Transform3D in T:
			for i in range(0, I.size(), 3):
				var p := t * V[I[i]]; var q := t * V[I[i + 1]]; var s := t * V[I[i + 2]]; if minf(p.y, minf(q.y, s.y)) > 1.4 or maxf(p.y, maxf(q.y, s.y)) < 0.45: continue
				if not r.intersects(Rect2(p.x, p.z, 0, 0).expand(Vector2(q.x, q.z)).expand(Vector2(s.x, s.z)).grow(0.01)): continue
				var k := clampi(ceili(maxf(p.distance_to(q), maxf(q.distance_to(s), s.distance_to(p))) / FINE), 1, 400)
				for u in k + 1: for w in k + 1 - u: var c := p + (q - p) * (float(u) / k) + (s - p) * (float(w) / k); if c.y > 0.45 and c.y < 1.4: S[Vector2i((Vector2(c.x, c.z) / FINE).round())] = [n.name, c]
	return S
static func within(S: Dictionary, x0: float, z0: float, x1: float, z1: float) -> bool:
	for x in range(floori(x0 / FINE), ceili(x1 / FINE) + 1): for z in range(floori(z0 / FINE), ceili(z1 / FINE) + 1): if S.has(Vector2i(x, z)): return true
	return false
func _plan() -> void:
	await make(Journey.fresh("lok")); var st := e.street; var P := st.plan; var people := GroundScene.feet(e.stage); var A: Array = P.area
	ok(e.view.chars[0].body.ends_with("_fb") == (not e.hoops), "he is dressed for what is played here (CR-184): %s" % e.view.chars[0].body)
	for s: String in P.spawn: var a: Array = P.spawn[s]; ok(st.free_at(Vector2(a[0], a[1]), Explore.BODY) and e._inside(Vector2(a[0], a[1])), "the spot '%s' lies in something" % s)
	var bare := Street.new(where); for q: Vector2 in people: bare.add_round(q.x, q.y, 0.26)
	for g: Dictionary in e.gangs + e.kings: for m: Dictionary in g.men: ok(bare.free_at(m.p.pos, 0.34), "%s stands in something at %s" % [m.p.data.id, m.p.pos])
	var a0: Array = P.spawn.bus; var F := flood(Vector2(a0[0], a0[1]), false); ok(F.size() * STEP * STEP > 200.0, "only %.0f m² to walk on" % (F.size() * STEP * STEP))
	for g: Dictionary in e.gangs: ok(close(F, Explore.middle(g.men)) < 2.2, "nobody gets to the three")
	for g: Dictionary in e.kings: ok(close(F, g.men[0].p.pos) < 1.2, "nobody gets to the king")
	ok(close(F, Vector2(P.bus[0], P.bus[1])) < 0.6, "nobody gets to the stop"); ok(e.gangs.size() == Places.ready(where).size(), "%d groups for %s" % [e.gangs.size(), Places.ready(where)])
	if P.has("ball"): ok(close(F, Vector2(P.ball[0], P.ball[1])) < 1.0, "nobody gets to the ball")
	if P.has("cage"): var c: Array = P.cage; ok(close(F, Vector2((c[0] + c[2]) / 2, (c[1] + c[3]) / 2)) < 0.4 and e.scene.toy != null, "nobody gets into the cage"); ok(F.has(Vector2i((Vector2(a0[0], a0[1]) / STEP).round())), "the cage has no way out")
	# the edge: without the numbers of the table something one sees still holds him
	var W := flood(Vector2(a0[0], a0[1]), true); var out := {}
	for q: Vector2i in W: var p := Vector2(q) * STEP; if p.x < A[0] - STEP or p.x > A[2] + STEP or p.y < A[1] - STEP or p.y > A[3] + STEP: out[Vector2i((p / 3.0).round())] = p
	ok(out.is_empty(), "the ground ends in the open at %s" % [out.values().slice(0, 8)])
	# what is seen and what is in the way are the same things
	var S := solid(); ok(S.size() > 2000, "only %d cells with something in them" % S.size()); var holes := {}
	for q: Vector2i in F: var p := Vector2(q) * STEP; if within(S, p.x - 0.12, p.y - 0.12, p.x + 0.12, p.y + 0.12): holes[Vector2i((p / 1.5).round())] = p
	if OS.has_environment("WHAT"): for p: Vector2 in holes.values(): for c: Vector2i in S: if (Vector2(c) * FINE).distance_to(p) < 0.3: print("  ", p, " ", S[c]); break
	ok(holes.is_empty(), "he walks through something at %d places: %s" % [holes.size(), holes.values().slice(0, 14)])
	var air := []
	for b: Array in bare.box: if b[2] > A[0] and b[0] < A[2] and b[3] > A[1] and b[1] < A[3] and b[5] > 0.45 and not within(S, b[0] - 0.12, b[1] - 0.12, b[2] + 0.12, b[3] + 0.12): air.append(b)
	for c: Array in Street.new(where).rnd: if c[3] > 0.45 and e._inside(Vector2(c[0], c[1])) and not within(S, c[0] - c[2] - 0.1, c[1] - c[2] - 0.1, c[0] + c[2] + 0.1, c[1] + c[2] + 0.1): air.append(c)
	ok(air.is_empty(), "nothing is seen where something is in the way: %s" % [air.slice(0, 10)])
	for q: Vector2 in people: if e._inside(q): ok(not st.free_at(q, 0.1), "he walks through somebody at %s" % q)
const HIDDEN := 18                         # pictures at a stretch, 0.3 s: longer he is never behind anything (EASE-07)
const Cover := preload("../tools/pipeline/world_cover.gd")
## The table of what can cover him is the one of the place as it stands: made anew it is the same, and nothing is drawn of which nobody has said whether it covers him.
func _table() -> void:
	await make(Journey.fresh("lok")); var odd := []; var F: PackedVector3Array = Cover.faces(e, odd); ok(odd.is_empty(), "neither a hole nor on the list of what covers nothing: %s" % [odd]); var t: Dictionary = Cover.bake(F, Cover.stands(e)); var p := e.peep
	ok(t.head == [p.x0, p.z0, p.wide, p.deep] and t.tiles == p.tiles and t.bits == p.bits, "cover_%s.bin is not of this place any more: run tools/pipeline/world_cover.gd" % where); ok(p.bits.size() * 4 + p.tiles.size() * 4 < 2 << 20, "the table takes %d KB" % (p.bits.size() / 256))
	Peep.dir = "res://assets/nowhere/"; await make(Journey.fresh("lok")); for i in 40: e.tick(); e.view._process(DT); e._process(DT)
	ok(e.peep.mats.is_empty() and e.peep.signs.is_empty() and e.peep.open == 0.0 and e.me() != null, "without its table the place does not open as it did before there was one"); Peep.dir = "res://assets/world/"
var covered := 0                           # pictures in which he would be hidden if nothing gave way
func _walk() -> void:
	var row := 0; var longest := 0; var there := ""
	await make(Journey.fresh("lok")); var eye := Cover.Sight.new(Cover.faces(e)); var p := e.me(); var st := e.street; var n := 0; var in_wall := 0; var out := 0; var blind := 0; var inside := 0; var close_ := 0; var stuck := 0; var leap := 0.0; var cam_leap := 0.0; var worst := ""; var jump := ""; var wall := Vector2.ZERO; var edge_ := Vector2.ZERO; var A: Array = st.plan.area; var F := flood(p.pos, false).keys(); var low := 0
	for part in 40:
		if part % 4 == 0: var s: Vector2 = Vector2(F[rng.randi() % F.size()]) * STEP; e._stand(s, 0.0, rng.randf() * TAU)
		var v := Vector2.from_angle(rng.randf() * TAU) * float([0.5, 1.0, 1.5][part % 3]); e.view.turn(Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.2, 0.2))); var cp := Vector3.INF
		for i in 130:
			var was := p.pos; go(DT, v); n += 1; leap = maxf(leap, was.distance_to(p.pos)); out += int(not e._inside(p.pos)); if not e._inside(p.pos): edge_ = p.pos
			if not st.push(p.pos, Explore.BODY - 0.012).is_equal_approx(p.pos): in_wall += 1; wall = p.pos
			var c := e.view.cam.position; var o := e.view.chars[0].position + Vector3(0, 1.42, 0); if st.sight(o, c, 0.05) < 0.999: blind += 1; worst = "%s from %s" % [c, o]
			for q: Array in st.box: if q[6] and c.x > q[0] and c.x < q[2] and c.z > q[1] and c.z < q[3] and c.y < q[5]: inside += 1; worst = "in %s" % [q]
			for q: Array in st.thick: if Vector2(c.x - q[0], c.z - q[1]).length() < q[2] * 0.8 and c.y < 4.0: inside += 1; worst = "in the trunk %s" % [q]
			low += int(c.y < 0.2); close_ += int(c.distance_to(o) < 1.6); if cp != Vector3.INF and i > 30 and cp.distance_to(c) > cam_leap: cam_leap = cp.distance_to(c); jump = "from %s to %s, he %s" % [cp, c, p.pos]
			row = row + 1 if i > 0 and eye.hides(e, true) else 0; covered += int(eye.hides(e, false))
			if row > longest: longest = row; there = "%s from %s" % [p.pos, c]
			cp = c
		var stood := p.pos; var best := 0.0
		for a in 8: e._stand(stood, 0.0, 0.0); go(0.7, Vector2.from_angle(TAU * a / 8.0), false); best = maxf(best, p.pos.distance_to(stood))
		if best < 0.9: stuck += 1; worst += " stuck at %s" % stood
		e._stand(stood, 0.0, e.view.yaw)
	ok(longest <= HIDDEN, "he is hidden for %d pictures at a stretch, at %s" % [longest, there])
	var was_ := e.peep; e.queue_free(); await frames(2); e = null; ok(was_.mats.size() > 1 and range(was_.mats.size()).all(func(i: int) -> bool: return was_.mats[i].shader == was_.plain[i] and was_.plain[i].resource_path != ""), "a match would get the shaders of the walk")
	ok(Keep.shaders.size() + Keep.plain.size() < 80 and Keep.plain.values().all(func(v: BaseMaterial3D) -> bool: return v.albedo_texture == null), "%d shaders are kept for the next place, or one with its picture" % (Keep.shaders.size() + Keep.plain.size()))
	ok(in_wall == 0 and out == 0, "in %d ticks %d times in a wall (%s), %d times outside (%s)" % [n, in_wall, wall, out, edge_]); ok(leap < 0.16, "he jumped %.2f m in a tick" % leap); ok(stuck == 0, "%d of 40 places hold him fast %s" % [stuck, worst]); ok(blind == 0 and inside == 0 and low == 0, "the camera: %d times behind a wall, %d in something, %d in the ground, of %d; %s" % [blind, inside, low, n, worst]); ok(close_ == 0, "%d frames with the camera nearer than 1.6 m" % close_); ok(cam_leap < 0.9, "the camera jumps %.2f m in a frame %s" % [cam_leap, jump])
const AGAIN := {"areia": [6, 9], "saivan": [5], "taipa": [1571]}          # ways on which the camera once jumped along the end of a wall and went through a pier (CR-073), and round the corner of a house (CR-090)
func _again() -> void: for s: int in AGAIN.get(where, []): rng.seed = s; seed(s); await _walk()
## The three and the king: the same matches as on the map, and back on the spot after it.
func _ask() -> void:
	for rep: int in [0, 60]:
		var d := Journey.fresh("lok"); d.rep[where] = rep; await make(d)
		for g: Dictionary in e.gangs:
			var sp: String = g.sport; var spot := Vector2.INF
			for i in 16: var q := e.street.push(Explore.middle(g.men) + Vector2.from_angle(TAU * i / 16.0) * 1.7, Explore.BODY); if e._inside(q): e._stand(q, 0.0, 0.0); go(0.1); if e.near().get("icon") == sp: spot = q; break
			ok(spot != Vector2.INF, "one cannot talk to the three"); if spot == Vector2.INF: continue
			e.act(); go(2.0); ok(e.sheet != null and button(Wx.s("street.yes")) != null, "they do not ask"); var hidden := 0
			for m: Dictionary in g.men: var s := e.view.cam.unproject_position(m.model.position + Vector3(0, 1.5, 0)); hidden += int(s.x < 0 or s.x > e.over.size.x or s.y < 0 or e.view.cam.is_position_behind(m.model.position))
			var pale := 0; for m: Dictionary in g.men: var v: Variant = (m.model as CharModel).body_mat.get_shader_parameter("thin"); pale += int(v == null or smoothstep(v.x, v.y, Vector2(e.view.cam.position.x, e.view.cam.position.z).distance_to(m.p.pos)) < 0.99)
			ok(pale == 0, "%d of the three fade while he talks to them" % pale)
			ok(hidden == 0, "%d of the three are outside the picture when they are asked" % hidden); got = []; button(Wx.s("street.yes")).pressed.emit(); ok(got.size() == 1 and got[0] == ["play", Journey.cfg(d, where, sp)], "not the match of the map: %s" % [got]); var s1: Dictionary = d.street.get(where, {}); ok(not s1.is_empty() and Vector2(s1.x, s1.z).distance_to(spot) < 0.02, "the spot is not kept"); e.close_sheet()
		for k: Dictionary in e.kings:
			var at: Vector2 = k.men[0].p.pos; var spot := Vector2.INF; for i in 16: var q := e.street.push(at + Vector2.from_angle(TAU * i / 16.0) * 1.2, Explore.BODY); if e._inside(q): e._stand(q, 0.0, 0.0); go(0.1); if e.near().get("icon") == "crown": spot = q; break
			ok(spot != Vector2.INF, "one cannot talk to the king"); if spot == Vector2.INF: continue
			e.act(); go(0.5); ok(e.sheet != null, "the king does not answer"); got = []; var b := button(Wx.s("king.go")); ok((b != null) == (rep >= Journey.KING_AT), "the king at reputation %d" % rep); if b: b.pressed.emit(); ok(got.size() == 1 and got[0] == ["play", Journey.cfg(d, where, k.sport, true)], "not the king's match: %s" % [got])
			e.close_sheet()
		var s := e.state(); d.street[where] = s; await make(JSON.parse_string(JSON.stringify(d))); ok(e.me().pos.distance_to(Vector2(s.x, s.z)) < 0.02, "he comes back to %s, not to %s" % [e.me().pos, s])
		e._stand(e.street.push(Vector2(e.street.plan.bus[0], e.street.plan.bus[1]), Explore.BODY), 0.0, 0.0); go(0.1); got = []; ok(e.near().get("icon") == "bus", "nothing to press at the stop: %s" % [e.near()]); e.act(); ok(got == [["map"]] and WorldMap.from == where, "the stop does not open the map: %s %s" % [got, WorldMap.from]); WorldMap.from = ""
## Whoever stands between the lens and him, nearer to it than 1.5 m, is not drawn: with skin, clothes, ink line and what he wears. The people of the place go by the same rule.
func _lens() -> void:
	var wore: Variant = SaveGame.data.get("wear", {}); SaveGame.data["wear"] = {}; for o: Dictionary in Roster.LIST: SaveGame.data.wear[o.id] = {"head": 1, "arm": 1, "leg": 0, "col": 0}          # with a band on the head: that is a mesh of its own
	await make(Journey.fresh("lok")); SaveGame.data["wear"] = wore; var n := 0; var seen := []; var bare := {}; var worn := 0
	for g: Dictionary in e.gangs + e.kings:
		for c: Dictionary in g.men:
			var worst := 0.0; worn += int((c.model as CharModel).skel.has_node("wear"))
			for m: MeshInstance3D in (c.model as CharModel).find_children("*", "MeshInstance3D", true, false):
				if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
				for i in m.mesh.get_surface_count(): var q := m.get_active_material(i); while q != null: worst = maxf(worst, 0.0 if q is ShaderMaterial and Thin.RULE in (q as ShaderMaterial).shader.code else 1.0); q = q.next_pass
			if worst > 0.0: bare[c.p.data.id] = true
			for i in 24:
				var a := TAU * i / 24.0; var at: Vector2 = c.p.pos + Vector2(sin(a), cos(a)) * lerpf(2.6, 3.6, (i % 3) * 0.5); if not e.street.free_at(at, Explore.BODY) or not e._inside(at): continue
				e._stand(at, a, a); go(0.1); var l := e.view.cam.position; var o := Vector2(l.x, l.z).distance_to(at); var far := Vector2(l.x, l.z).distance_to(c.p.pos)
				if far > minf(1.5, o * 0.6): continue
				n += 1; var v: Variant = (c.model as CharModel).body_mat.get_shader_parameter("thin"); if v == null or smoothstep(v.x, v.y, far) > 0.0: seen.append([c.p.data.id, at, snappedf(far, 0.01)])
	ok(worn > 0, "nobody wears anything"); ok(n > 5, "only %d views with somebody right before the lens" % n); ok(bare.is_empty(), "drawn however near they are: %s" % [bare.keys()]); ok(seen.is_empty(), "%d of %d views with somebody before the lens: %s" % [seen.size(), n, seen.slice(0, 4)])
	ok(Thin.RULE in e.scene.people.shader.code and e.scene.people.get_shader_parameter("thin") == (e.gangs[0].men[0].model as CharModel).body_mat.get_shader_parameter("thin"), "the people of the place do not go by the rule")
func _ball() -> void:
	await make(Journey.fresh("lok")); var P := e.street.plan
	if P.has("ball"):
		e._stand(e.street.push(Vector2(P.ball[0], P.ball[1]) + Vector2(0.5, 0.6), Explore.BODY), PI, PI); go(0.2); ok(e.near().get("word") == Wx.s("street.take"), "the ball cannot be taken: %s" % [e.near()]); e.act(); go(3.0); ok(e.with_ball and e.run.sim.owner == 0, "he does not get the ball"); go(0.5, Vector2(0, 0.6)); ok(e.run.sim.owner == 0, "he loses it"); e.act(); go(1.5); ok(not e.with_ball, "he cannot put it down")
	if e.scene.toy != null:
		var t := e.scene.toy; var n := 0; var away := 0
		for i in 60 * 30:
			var to := Vector2(t.p.x, t.p.z) - e.me().pos; if to.length() > 6.0 or not t.field.has_point(e.me().pos): e._stand(e.street.push(Vector2(t.p.x, t.p.z).lerp(t.field.get_center(), 0.2), Explore.BODY), 0.0, 0.0)
			e.view.yaw = Court.yaw(to) + rng.randf_range(-0.25, 0.25); go(DT, Vector2(0, -1), false); n += int(t.cool == 9); away += int(t.in_goal == 0 and not t.field.has_point(Vector2(t.p.x, t.p.z)))
		ok(n > 6 and away == 0, "the ball in the cage: %d touches, %d ticks outside" % [n, away])
## Nothing is left out of the first picture for standing behind him, or its paint is made when he turns round and the picture stops. Without a window no picture is ever drawn, so the test says when it is.
func _once() -> void:
	await make(Journey.fresh("lok"))
	var L := e.find_children("*", "GeometryInstance3D", true, false); var wide := L.filter(func(n: GeometryInstance3D) -> bool: return n.extra_cull_margin > 1000.0).size(); ok(wide == L.size(), "%d of %d things are drawn in the first picture" % [wide, L.size()])
	RenderingServer.frame_post_draw.emit(); await frames(1); var left := L.filter(func(n: Variant) -> bool: return is_instance_valid(n)); wide = left.filter(func(n: Variant) -> bool: return n.extra_cull_margin > 0.0).size(); ok(left.size() > 40 and wide == 0, "%d things are still drawn wherever he looks, after the first picture" % wide)
## The bus has gone, and he does not stare down an empty road: the camera comes round to the place, where he sees the three who wait and no wall is before him. A thumb or a step stops it at once.
func _off_bus() -> void:
	var a: Array = Street.plan_of(where).spawn.get("bus", []); if a.size() < 4: return
	for how: String in ["", "thumb", "step"]:
		Explore.came = "bus"; await make(Journey.fresh("lok")); var fast := 0.0; var y0 := 0.0; var bus := 0
		for i in 60 * 6:
			var was := e.view.yaw
			if how == "thumb" and i == 170: e.view.turn(Vector2(0.01, 0.0)); y0 = e.view.yaw
			go(DT, Vector2(0, -1) if how == "step" and i > 170 else Vector2.ZERO); fast = maxf(fast, absf(wrapf(e.view.yaw - was, -PI, PI)) / DT); if how == "step" and i == 172: y0 = e.view.yaw
			if how == "step" and i == 215: break          # after that it follows him as it always does
			var b: StreetBus = (e.scene as GroundScene).bus; if b != null: var c := b.to_local(e.view.cam.position); bus += int(absf(c.x) < 5.2 and absf(c.z) < 1.25 and c.y < 3.0)
		ok(bus == 0, "the camera is in the bus for %d frames" % bus); if how != "": ok(e.view.show_ == INF and absf(wrapf(e.view.yaw - y0, -PI, PI)) < (0.02 if how == "thumb" else 0.3), "the view still goes its own way after a %s" % how); continue
		ok(absf(wrapf(float(a[3]) - e.view.yaw, -PI, PI)) < 0.03 and fast < 1.0, "it ends %.2f rad beside where it should and turns %.2f rad/s" % [wrapf(float(a[3]) - e.view.yaw, -PI, PI), fast])
		var p := Explore.middle(e.gangs[0].men); var c := e.view.cam; var s := c.unproject_position(Vector3(p.x, 1.2, p.y)); ok(not c.is_position_behind(Vector3(p.x, 1.2, p.y)) and s.x > 40.0 and s.x < root.size.x - 40.0, "he does not see the three who call him: %s" % s)
## Who walks about (CR-090, LIVE-A3): everybody gets round his way in the time it takes, touches nothing solid and nobody who stands there, his feet stay where he puts them, and he goes round whoever stands in his way; nobody walks through him.
func _passers() -> void:
	await make(Journey.fresh("lok")); var P: Passers = (e.scene as GroundScene).passers; ok(P != null and P.men.size() > 1, "nobody walks about"); if P == null: return
	var far := Vector2(500, 500); var stand: Array = e.scene.locals.values().map(func(l: Dictionary) -> Vector2: return l.p)
	for g: Dictionary in e.gangs + e.kings: for m: Dictionary in g.men: stand.append(m.p.pos)
	for i in P.men.size():
		var m: Dictionary = P.men[i]; var need := 6.0; var n: int = m.way.size(); for k in n: var q: Array = m.way[k]; var w: Array = m.way[(k + 1) % n]; need += Vector2(q[0], q[1]).distance_to(Vector2(w[0], w[1])) / m.pace * 1.12 + (float(q[2]) + 1.5 if q.size() > 2 else 0.0)
		var left := range(n); var touch := 0; var spot := Vector2.ZERO; var tight := 9.0; var by := Vector2.ZERO; var slip := 0.0; var held := [null, null]; var t := 0.0
		while t < need and not left.is_empty():
			var to: int = m.to; P.step(DT, far, null, 0.0); t += DT; if m.to != to: left.erase(to)
			if not e.street.free_at(m.p, Passers.BODY) or not e._inside(m.p): touch += 1; spot = m.p
			for q: Vector2 in stand: if q.distance_to(m.p) < tight: tight = q.distance_to(m.p); by = m.p
			for k in 2:
				var f: Vector3 = m.feet[k]; var flat: bool = m.down[k] == 1.0 and absf(f.z) < 0.001 and m.v == m.pace; var at: Vector3 = m.node.global_transform * Vector3(0.0, f.x - m.low, f.y); if flat and held[k] != null and absf(at.y - held[k].y) + Vector2(at.x - held[k].x, at.z - held[k].z).length() > slip and m.turned < 0.0005: slip = at.distance_to(held[k])
				held[k] = at if flat else null
		ok(left.is_empty(), "walker %d is not round after %.0f s: %s still to go, he is at %s" % [i, need, left, m.p]); ok(touch == 0, "walker %d touches something for %d frames, last at %s" % [i, touch, spot]); ok(tight > 0.62, "walker %d comes as near as %.2f m to somebody at %s" % [i, tight, by]); ok(slip < 0.002, "the foot of walker %d slides %.1f mm in a frame" % [i, slip * 1000.0])
		var a := Vector2(m.way[m.to][0], m.way[m.to][1]); var guard := 0
		while (a.distance_to(m.p) < 5.0 or m.wait > 0.0 or m.v < m.pace * 0.9) and guard < 6000: guard += 1; P.step(DT, far, e.street, 0.0); a = Vector2(m.way[m.to][0], m.way[m.to][1])
		var him: Vector2 = m.p + (a - m.p).normalized() * 3.0; var close_ := 9.0; var past := 0.0
		while past < 12.0 and (m.p as Vector2).distance_to(a) > him.distance_to(a) - 0.5: past += DT; P.step(DT, him, e.street, 0.0); close_ = minf(close_, m.p.distance_to(him))
		ok(past < 10.0 and close_ > Passers.BODY + 0.18, "walker %d needs %.1f s to get past him and comes as near as %.2f m" % [i, past, close_]); ok(P.make_way(m.p + Vector2(0.1, 0.0), Explore.BODY).distance_to(m.p) > Passers.BODY + Explore.BODY - 0.001, "one can walk through walker %d" % i)
## Those who sit there and the flock (CR-090, LIVE-03): where the table tells of them they are drawn, a group in one order, and one cannot walk through them; the pigeons rest where nobody's way leads, go up when he runs into them and come down on free ground.
func _square() -> void:
	await make(Journey.fresh("lok")); var P: Dictionary = Street.plan_of(where); var g: GroundScene = e.scene; var L: Array = P.get("sit", []); var groups := {}
	for q: Dictionary in L: groups[q.g] = true; ok(not e.street.free_at(Vector2(q.at[0], q.at[1]), 0.05), "one can walk through the %s at %s" % [q.who, q.at])
	for i in groups.size(): var n: MeshInstance3D = g.get_node_or_null("Sit%d" % i); ok(n != null and n.mesh != null and n.visible, "group %d of those who sit is not drawn" % i)
	ok(groups.size() <= 3 and g.get_node_or_null("Sit%d" % groups.size()) == null, "%d groups who sit: each costs an order" % groups.size()); ok((g.birds != null) == P.has("birds"), "a flock that nobody told of, or none"); if g.birds == null: return
	var b := g.birds; var ways: Array = g.passers.men.map(func(m: Dictionary) -> Array: return m.way)
	for s: Array in b.spots:
		var c := Vector2(s[0], s[1]); ok(e.street.free_at(c, 1.0), "the flock comes down on something at %s" % c)
		for w: Array in ways: for k in w.size(): var z: Array = w[(k + 1) % w.size()]; ok(Geometry2D.get_closest_point_to_segment(c, Vector2(w[k][0], w[k][1]), Vector2(z[0], z[1])).distance_to(c) > 1.9, "somebody's way leads through the flock at %s" % c)
	var top := 0.0; var at := Vector2(b.spots[0][0], b.spots[0][1]); for i in 180: b.step(DT, at + Vector2(0, -7.0), 0.0, e.street)
	ok(b.took_off == 0, "the pigeons fly from somebody who stands far off"); ok(b.step(DT, at, 5.0, e.street), "they do not mind somebody who runs among them")
	for i in 60 * 8: b.step(DT, at, 0.0, e.street); for q: Dictionary in b.birds: top = maxf(top, q.p.y); if not b.custom_aabb.has_point(q.p + Vector3(0, 0.01, 0)): top = 99.0
	ok(top > 2.0 and top < 8.0, "they fly %.1f m high" % top); ok(not b.flying(), "they never come down"); for q: Dictionary in b.birds: ok(absf(q.p.y) < 0.01 and e.street.free_at(Vector2(q.p.x, q.p.z), 0.05), "a pigeon sits in a wall or in the air: %s" % q.p)
	# he runs into them from every side, the camera behind him: none of them flies into its face, and none jumps to get out of its way
	var near := INF; var leap := 0.0; var ran := 0; var where_ := ""
	for i in 8:
		var y := TAU * i / 8.0; var d := Vector2(sin(y), cos(y)); var c := Vector2(b.spots[b.at][0], b.spots[b.at][1]); var from := c - d * 6.0
		if not e.street.free_at(from, 0.5) or not e._inside(from): continue
		e._stand(from, y, y); go(0.2); var n := b.took_off; var was := []
		for k in 200:
			go(DT, Vector2(0, -1) if k < 110 else Vector2.ZERO); var l := e.view.cam.position
			for j in b.birds.size():
				var q: Dictionary = b.birds[j]; if q.t < 0.0 or q.t / q.len < 0.05 or q.t / q.len > 0.95: continue
				if q.p.distance_to(l) < near: near = q.p.distance_to(l); where_ = "%s, camera %s" % [q.p, l]
				if was.size() > j: leap = maxf(leap, (was[j] as Vector3).distance_to(q.p))
			was = b.birds.map(func(q: Dictionary) -> Vector3: return q.p)
		ran += int(b.took_off > n); for k in 60 * 9: b.step(DT, Vector2(999, 999), 0.0, e.street)
	ok(ran >= 3, "he ran into the flock %d times" % ran); ok(near > 2.5, "a pigeon flies %.2f m before the camera: %s" % [near, where_]); ok(leap < 0.5, "a pigeon jumps %.2f m in a picture" % leap)
## The young trees beside the way (CR-090, LIVE-04): where the table has one it stands, in one order for all of them, and nothing of the flat-sided one of the match is left in its crown.
## Who of the crowd of the match is somewhere else while nobody plays (CR-090, LIVE-06): he is drawn where the table says, with his feet on the floor, once, and nobody walks through him.
func _guests() -> void:
	await make(Journey.fresh("lok")); var L: Array = Street.plan_of(where).get("guests", []); var N: Array = Street.plan_of(where).get("stand", [])
	for i in N.size():          # who has a place where one passes: a whole body, not one made for the far side of the fence
		var n: MeshInstance3D = e.scene.get_node_or_null("Nearby%d" % i); var at := Vector2(N[i].at[0], N[i].at[1]); ok(n != null and n.visible, "nobody stands at %s" % at); if n == null: continue
		var b := n.mesh.get_aabb(); var c := b.get_center(); ok(Vector2(c.x, c.z).distance_to(at) < 0.4 and absf(b.position.y) < 0.03 and b.size.y > 1.1 and b.size.y < 1.95, "who stands at %s is drawn in %s" % [at, b]); ok(not e.street.free_at(at, 0.05), "one can walk through who stands at %s" % at)
		var full := 0; for l: Dictionary in e.scene.lod.list: if l.node == n: full = l.m[0].surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3; ok(l.whole >= 5.0, "who stands at %s gets coarse before one's eyes" % at)
		ok(full > 2000, "who stands at %s has only %d triangles" % [at, full])
	if L.is_empty(): return
	var all := WorldLod._span(e.stage.fine); var had := {}
	for q: Array in L:
		var w := Folk.number(int(q[0])); var at := Vector2(q[1], q[2]); ok(all.has(w) and not had.has(w), "nobody of the crowd is number %d, or he is told twice" % int(q[0])); if not all.has(w): continue
		had[w] = at; var b: AABB = all[w]; var c := b.get_center(); ok(Vector2(c.x, c.z).distance_to(at) < 0.45 and maxf(b.size.x, b.size.z) < 1.6, "number %d is drawn %s m wide at %s and not at %s" % [int(q[0]), b.size, c, at])
		ok(absf(b.position.y - (float(q[4]) if q.size() > 4 else 0.0)) < 0.03 and b.size.y > 0.85, "number %d hangs in the air or in the floor: %.2f, %.2f m high" % [int(q[0]), b.position.y, b.size.y]); ok(not e.street.free_at(at, 0.05), "one can walk through number %d at %s" % [int(q[0]), at])
		for g: Dictionary in e.gangs + e.kings: for m: Dictionary in g.men: ok(at.distance_to(m.p.pos) > 0.9, "number %d stands in the way of %s" % [int(q[0]), m.p.data.id])
	var A: Array = had.values(); for i in A.size(): for j in i: ok(A[i].distance_to(A[j]) > 0.45, "two of them in one place at %s" % A[i])
## Whoever stands far off is drawn with fewer triangles and still has his head, his shirt and his shoes (from 22 m whole benches had lost their heads).
func _far() -> void:
	await make(Journey.fresh("lok")); var many := 0; var bad := []; var size := func(m: ArrayMesh) -> int: return (m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	for l: Dictionary in e.scene.lod.list:
		if l.m.size() < 3 or l.m[0].surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2] == null: continue
		var full := WorldLod._span(l.m[-3]); var n := [size.call(l.m[-3]), size.call(l.m[-2]), size.call(l.m[-1])]; many += full.size(); ok(n[1] < n[0] * 0.75 and n[2] <= n[1], "%s is not getting lighter: %s" % [l.node.name, n])
		for k in 2:
			var now := WorldLod._span(l.m[k - 2])
			for w: int in full: if not now.has(w) or full[w].end.y - now[w].end.y > 0.09 or now[w].position.y - full[w].position.y > 0.09: bad.append("%s, step %d: %.2f..%.2f m of %.2f..%.2f" % [l.node.name, k + 1, now[w].position.y if now.has(w) else 0.0, now[w].end.y if now.has(w) else 0.0, full[w].position.y, full[w].end.y])
	ok(many > 4, "only %d people" % many); ok(bad.is_empty(), "%d of %d people have lost their head or their feet: %s" % [bad.size(), many * 2, bad.slice(0, 4)])
func _young() -> void:
	await make(Journey.fresh("lok")); var L: Array = Street.plan_of(where).get("make", []).filter(func(q: Array) -> bool: return q[0] == "young"); var g: GroundScene = e.scene; var n: MultiMeshInstance3D = g.get_node_or_null("Young"); ok((n != null) == not L.is_empty(), "young trees where the table has none, or none where it has some"); if n == null: return
	ok(n.multimesh.instance_count == L.size() and n.multimesh.mesh != null, "%d young trees of %d stand" % [n.multimesh.instance_count, L.size()]); var left := {}
	for c in e.stage.get_children() + [g.get_node("Fourth")]:
		if not c is MeshInstance3D or c.mesh == null or c.mesh.get_surface_count() == 0 or c.material_override != e.stage.live_mat and c.name != "Fourth": continue
		var a: Array = c.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var p := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0          # the middle: the crown of a big neighbour may reach in with a corner
			for q: Array in L: if p.y > 0.55 * q[3] and p.y < 1.1 * q[3] and Vector2(p.x - q[1], p.z - q[2]).length() < 0.3 * q[3]: left[q] = left.get(q, 0) + 1
	ok(left.is_empty(), "of the trees of the match there is something left where a round one stands: %s" % left)
## The slide (CR-090, LIVE-05): the gate in the fence is open, one button takes him up and down, each of the six in under nine seconds, without a jump of any joint, never through the plastic, and he stands where he can walk on. Elsewhere there is none.
func _chute() -> void:
	var p := Street.plan_of(where); if not p.has("slide"): ok(Chute.of(p) == null, "a slide where the table has none"); return
	await make(Journey.fresh("lok")); var c := e.chute; var gate := Vector2((p.slide.gate[0] + p.slide.gate[1]) * 0.5, float(p.slide.gate[2])); var way := true; for i in 21: way = way and e.street.free_at(gate + Vector2(0, 0.1 * (i - 10)), Explore.BODY)
	ok(way, "the gate of the playground is shut"); ok(close(flood(gate + Vector2(0, 1.2), false), c.foot()) < STEP, "he cannot get to the ladder"); var to := c.at.affine_inverse(); var rest_ := 0
	for m in e.stage.get_children() + e.scene.get_children():
		if not m is MeshInstance3D or m.mesh == null or m.mesh.get_surface_count() == 0 or m.material_override == e.stage.live_mat: continue
		var a: Array = m.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; if a[Mesh.ARRAY_INDEX] == null: continue
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var f := AABB(v[ix[i]], Vector3.ZERO).expand(v[ix[i + 1]]).expand(v[ix[i + 2]]); rest_ += int(absf(f.position.z - float(p.slide.gate[2])) < 0.09 and f.size.z < 0.1 and f.position.y > 0.1 and f.end.y < 1.3 and f.end.x > p.slide.gate[0] + 0.1 and f.position.x < p.slide.gate[1] - 0.1); if m.get_parent() == e.scene: continue
			var q := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0; if absf(q.x - c.at.origin.x) > 7.0 or absf(q.z - c.at.origin.z) > 6.0: continue
			var l := to * q; for b: Array in p.slide.cut: rest_ += int(l.x > b[0] and l.y > b[1] and l.z > b[2] and l.x < b[3] and l.y < b[4] and l.z < b[5])
	ok(rest_ == 0, "%d triangles of the match stand in the chute or in the gate" % rest_)
	for who: String in ["lok", "mika", "rocco", "imani", "chiu", "bao"]:
		root.size = Vector2i(1558 if who in ["mika", "bao"] else 1280, 720)          # a phone is wider than a television
		if who != "lok": e.queue_free(); await frames(2); e = Explore.new(); root.add_child(e); e.setup(who, where, "", Journey.fresh(who)); e.set_physics_process(false); e.set_process(false); e.view.set_process(false); e.run.fixed_alpha = 1.0; c = e.chute
		e._stand(c.foot() + Vector2(0.6, 1.0), PI, PI); go(0.3); ok(e.near().get("word", "") == Wx.s("street.slide"), "%s: no button at the ladder but '%s'" % [who, e.near().get("word", "")]); var d0 := JSON.stringify(e.d.seen) + str(e.d.won) + str(e.d.get("rep", 0)); e.act(); go(0.1); go(0.1, Vector2(0, 1)); ok(not c.busy(), "%s: the stick does not call him back from the way to the ladder" % who); go(0.2); e.act()
		var n := 0; var last: Array = []; var jump := 0.0; var deep := -INF; var off := 0.0; var most := 0.0; var where_ := ""; var gap := -INF; var small := INF; var out := 0.0; var hid := 0; var worst := 0; var hid_at := ""; var small_at := ""; var out_at := ""
		while c.busy() and n < 900:
			go(DT, Vector2(0.7, -0.7) if c.phase > Chute.P.GO else Vector2.ZERO); n += 1; var w := e.view.walker(); var L: Array = w.gp.duplicate(); most = maxf(most, e.me().y)
			if c.phase > Chute.P.GO: ok(e.near().is_empty(), "%s: a button while he is up there" % who) if n % 60 == 0 else null
			if last.size() == L.size() and c.phase > Chute.P.CLIMB: for i in Animator.NB: if (L[i] as Vector3).distance_to(last[i]) > jump: jump = (L[i] as Vector3).distance_to(last[i]); where_ = "bone %d, part %d, %.2f s" % [i, c.phase, c.t]
			last = L
			if c.phase > Chute.P.GO and (c.phase > Chute.P.CLIMB or c.t > 0.5):          # near enough, the whole of him in the picture, and nothing before him for more than a blink
				var cam := e.view.cam; var H := cam.get_viewport().get_visible_rect().size.y; var m := H / (2.0 * tan(deg_to_rad(cam.fov / 2.0)) * cam.position.distance_to(L[2])); var y0 := INF; var y1 := -INF; for q: Vector3 in L: var y := cam.unproject_position(q).y; y0 = minf(y0, y); y1 = maxf(y1, y)
				y0 -= 0.14 * m; y1 += 0.06 * m; if (y1 - y0) / H < small: small = (y1 - y0) / H; small_at = "part %d, %.2f s" % [c.phase, c.t]
				if maxf(-y0, y1 - H) / H > out: out = maxf(-y0, y1 - H) / H; out_at = "part %d, %.2f s, %s" % [c.phase, c.t, "above" if -y0 > y1 - H else "below"]
				hid = hid + 1 if behind_real(cam.position, L[4]) and behind_real(cam.position, L[2]) else 0; if hid > worst: worst = hid; hid_at = "part %d, %.2f s" % [c.phase, c.t]
			if c.phase == Chute.P.CLIMB and c.t > 0.3: for k in 2: off = maxf(off, absf(w.gp[15 + 3 * k].distance_to(w.rides.shown.feet[k])))
			if c.phase == Chute.P.GLIDE and c.t > 0.25: for b: int in [0, 14, 15, 17, 18]: var q: Vector3 = to * (w.gp[b] as Vector3); var at := c.chute(c._l_at(clampf(q.x, 1.1, 5.9))); deep = maxf(deep, at.y - q.y); gap = maxf(gap, absf(q.z) - 0.31)
		ok(n < 540 and c.rode == 1, "%s: %.1f s for the slide, down %d times" % [who, n / 60.0, c.rode]); ok(jump < 0.17, "%s: a joint moves %.2f m from one picture to the next (%s)" % [who, jump, where_]); ok(off < 0.03, "%s: a foot misses the rung by %.2f m" % [who, off]); ok(deep < -0.02 and gap < 0.0, "%s: hip, knee or ankle %.2f m in the plastic, %.2f m beside it" % [who, deep, gap])
		ok(small > 0.25 and out <= 0.0, "%s: he is %.2f of the picture high at the least (%s), %.2f of it outside (%s)" % [who, small, small_at, out, out_at]); ok(worst < 12, "%s: something stands before him for %d pictures (%s)" % [who, worst, hid_at])
		var pos := e.me().pos; ok(most > c.deck - 0.05 and e.me().y == 0.0 and e.street.free_at(pos, Explore.BODY) and e.view.street == e.street and e.view.beside == INF, "%s: he does not stand on free ground again: %s, %.2f m up" % [who, pos, e.me().y]); go(0.6, Vector2(0, 1)); ok(e.me().pos.distance_to(pos) > 0.4, "%s: he cannot walk on" % who); ok(d0 == JSON.stringify(e.d.seen) + str(e.d.won) + str(e.d.get("rep", 0)), "%s: the slide has given him something" % who)
	root.size = Vector2i(1280, 720); e._stand(c.foot(), c.face_in(), PI); go(0.2); e.act(); while c.phase != Chute.P.GLIDE: go(DT)
	e.to_map(); var s: Dictionary = e.d.street[where]; ok(Vector2(s.x, s.z).distance_to(c.foot()) < 0.05 and e.restore(s), "who opens the map on the slide does not find himself before the ladder"); ok(e.me().y == 0.0 and not c.busy(), "he is still up there")
## On the road (CR-090, LIVE-A4): where a line is told of the bus comes back, stands at its stop and goes on, on its own side; somebody rides past on the other. From inside the bus nothing of it is drawn. Elsewhere only the bus that has brought him is there, and goes.
func _road() -> void:
	var line: float = Street.plan_of(where).get("line", 0.0); Explore.came = "bus"; await make(Journey.fresh("lok")); var g: GroundScene = e.scene; var P := g.passers; if not Street.plan_of(where).has("lane"): ok(g.bus == null and P.scooter == null, "there is a bus without a road"); return
	var stood := 0.0; var came := 0; var rides := 0; var close_ := 99.0; var back := 0; var was := g.bus.position; var there := false; var seen := false; var f := g.bus.basis.x
	for i in roundi((line * 2.0 + 60.0) / DT):
		g.step(DT, Vector2(500, 500), 0.0, e.street); if g.bus == null: break
		var d := (g.bus.position - was).dot(f); was = g.bus.position; back += int(d < -0.0001 and d > -40.0 and g.bus.visible); var at := g.bus.visible and g.bus.position.distance_to(g.stop) < 0.01; stood += DT * float(at); came += int(at and not there); there = at
		if P.scooter != null: rides += int(P.scooter.visible and not seen); seen = P.scooter.visible; if seen and g.bus.visible and absf((P.scooter.position - g.bus.position).dot(f)) < 7.0: close_ = minf(close_, absf((P.scooter.position - g.bus.position).dot(f.cross(Vector3.UP))))
	if line == 0.0: ok(g.bus == null and came == 1, "the bus that has brought him is still there or came %d times" % came); return
	ok(came == 3 and stood > 12.0 and back == 0, "the bus stood at the stop %d times, %.1f s in all, and drove backwards in %d pictures" % [came, stood, back]); ok(rides >= 4 and close_ > 2.4, "%d riders, %.2f m beside the bus" % [rides, close_])
	g.due = INF; g.bus.left = 0.0; g.bus.position = g.stop; g.bus.visible = true; g.wait = 9.0; var c := e.view.cam; c.position = g.stop + Vector3(0, 1.6, 0); e.peep.step(DT, c, Vector3(0, 0, 0)); ok(not (g.bus.get_child(0) as Node3D).visible, "one sees the bus from inside"); c.position = g.stop + Vector3(0, 1.6, 0) + f.cross(Vector3.UP) * 4.0; e.peep.step(DT, c, Vector3(0, 0, 0)); ok((g.bus.get_child(0) as Node3D).visible, "the bus stays away")
## What the tales speak of is there. The boat goes round in the water, bow first, between the spray and the rim; of the two shirts one is wet: darker than the piece of cloth it hangs in place of, most of all at the hem, and it drips.
func _tales() -> void:
	var T: Dictionary = Street.plan_of(where).get("tell", {}); if T.is_empty(): return
	await make(Journey.fresh("lok")); var t: TaleProps = e.scene.tales; ok(t != null, "nothing of the tales is there"); if t == null: return
	if T.has("boat"):
		var m := Vector2(T.boat[0], T.boat[1]); var b := t.boat.mesh.get_aabb(); var near := 9.0; var far := 0.0; var slow := 9.0; var fast := 0.0; var bow := 1.0; var deep := 9.0; var L: Array = e.street.plan.look.boat_2; var seen_ := 0; var n := 0; var was := t.boat.position
		e._stand(Vector2(L[0], L[1]), 1.5, 1.5); go(0.2); for s: Dictionary in Journey.stories(): if s.id == "boat_2": e.look(s)
		go(1.5); was = t.boat.transform.origin
		for i in 60 * 70:
			t.step(DT); var x := t.boat.transform; var d := (x.origin - was) * 60.0; was = x.origin; deep = minf(deep, x.origin.y - float(T.boat[3])); slow = minf(slow, Vector2(d.x, d.z).length()); fast = maxf(fast, Vector2(d.x, d.z).length()); if i > 0: bow = minf(bow, Vector2(d.x, d.z).normalized().dot(Vector2(x.basis.z.x, x.basis.z.z).normalized()))
			for k in 8: var c := x * b.get_endpoint(k); var r := Vector2(c.x, c.z).distance_to(m); near = minf(near, r); far = maxf(far, r)
			if i % 10 == 0: n += 1; var s := e.view.cam.unproject_position(x.origin + Vector3(0, 0.15, 0)); seen_ += int(s.x > 10.0 and s.x < e.over.size.x - 10.0 and s.y > 10.0 and s.y < e._sheet_box(1).position.y)
		ok(near > 1.66 and far < 2.60, "the boat is between %.2f and %.2f m from the middle: in the spray or in the rim" % [near, far]); ok(slow > 0.1 and fast < 0.45 and bow > 0.85 and absf(deep) < 0.05, "it drifts at %.2f to %.2f m/s, bow %.2f, %.3f m off the water" % [slow, fast, bow, deep]); ok(seen_ > n * 9 / 10, "from the spot of the tale the boat is in the picture %d of %d times" % [seen_, n]); e.close_sheet()
		# whenever he asks, a moment later it is there to be seen: not behind the fountain, not behind himself
		var hid := []
		for k in 12:
			e._stand(Vector2(L[0], L[1]), 1.5, 1.5); go(0.3); t.t = TAU * k / 12.0 * float(T.boat[2]) / TaleProps.LAP; t.step(0.0); for s: Dictionary in Journey.stories(): if s.id == "boat_2": e.look(s)
			go(1.2)
			var c := e.view.cam.position; var at := t.boat.position + Vector3(0, 0.2, 0); var h := behind_real(c, at); var s := e.view.cam.unproject_position(at); var me := e.me().pos; var near_ := Geometry2D.get_closest_point_to_segment(me, Vector2(c.x, c.z), Vector2(at.x, at.z)); var u := near_.distance_to(Vector2(c.x, c.z)) / Vector2(at.x - c.x, at.z - c.z).length()
			if h or s.y > e._sheet_box(1).position.y or s.x < 10.0 or s.x > e.over.size.x - 10.0 or near_.distance_to(me) < 0.24 and lerpf(c.y, at.y, u) < 1.85: hid.append([k, "fountain" if h else "him or the card"])
			e.close_sheet()
		ok(hid.size() <= 2, "when he looks for the boat it is hidden at %d of 12 moments of its round: %s" % [hid.size(), hid])
	if T.has("shirts"):
		var top := {}; var hem := {}; var low := {}
		for c in e.stage.get_children():
			if not c is MeshInstance3D or c.material_override != e.stage.live_mat: continue
			var a := (c.mesh as Mesh).surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var C: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in V.size():
				if U[i].y < 1.995 or U[i].y > 2.995: continue
				for j in T.shirts.size(): var q: Array = T.shirts[j]; if absf(V[i].x - (q[0] + q[1]) * 0.5) < 0.33 and absf(V[i].z - q[2]) < 0.05: low[j] = minf(low.get(j, 9.0), V[i].y); var l := C[i].get_luminance(); var to: Dictionary = top if V[i].y > 2.05 else hem; if V[i].y > 2.05 or V[i].y < 1.6: to[j] = to.get(j, []) + [l]
		var mean := func(L: Array) -> float: return L.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(L.size(), 1.0)
		for j in T.shirts.size(): var wet: bool = T.shirts[j][3] == 1; var share: float = mean.call(hem.get(j, [])) / maxf(mean.call(top.get(j, [])), 0.01); ok(low.get(j, 9.0) < 1.6 and (share < 0.80 if wet else share > 0.9), "shirt %d: hem at %.2f m, %.2f as light as its shoulders" % [j, low.get(j, 9.0), share])
		ok(t.drops != null and t.has_node("Drops"), "nothing drips"); go(0.5); var at: float = t.drops.get_shader_parameter("now"); go(0.5); ok(absf(float(t.drops.get_shader_parameter("now")) - at - 0.5) < 0.05, "the drops stand still")
## Who has a name turns round with steps: a foot turns only while it is off the ground, one after the other, and in the end he looks at whom he talks to.
func _feet() -> void:
	await make(Journey.fresh("lok")); var L: Dictionary = e.scene.locals; var slid := 0.0; var both := 0; var wide := 0.0; var off := 0.0; var steps := 0; var twist := 0.0; var n := 0; var late := 0.0
	for k: String in L:
		var l: Dictionary = L[k]; if l.sit: continue
		var shoe := [0, 0, 0]; for q in ((l.node as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array): if q.y < 0.10: shoe[0 if q.x > 0.012 else 1 if q.x < -0.012 else 2] += 1          # each foot turns by itself: what lies between the two would be torn
		ok(shoe[0] > 0 and shoe[1] > 0 and shoe[2] == 0, "%s: his shoes are not to the left and to the right of the middle: %s" % [k, shoe])
		for turn in 9:
			var a := rng.randf() * TAU; var who: Vector2 = l.p + Vector2(sin(a), cos(a)) * (1.4 if turn < 8 else 9.0); var goal: float = a if turn < 8 else l.home; n += 1; var done := 0.0
			for i in 60 * 5:
				var was: Array = l.feet.duplicate(); var up := [Folk.up(l, 0), Folk.up(l, 1)]; var hop: int = l.hop; Folk.step(l, DT, who, i * DT, false); steps += int(hop < 0 and l.hop >= 0)
				for f in 2: var d := absf(wrapf(l.feet[f] - was[f], -PI, PI)); if maxf(up[f], Folk.up(l, f)) < 0.004: slid = maxf(slid, d)
				both += int(Folk.up(l, 0) > 0.0 and Folk.up(l, 1) > 0.0); wide = maxf(wide, absf(wrapf(l.feet[1] - l.feet[0], -PI, PI))); for f in 2: twist = maxf(twist, absf(wrapf(l.feet[f] - l.yaw, -PI, PI)))
				if absf(wrapf(goal - l.yaw, -PI, PI)) > 0.35: done = i * DT
			off = maxf(off, absf(wrapf(goal - l.yaw, -PI, PI))); late = maxf(late, done)
	if n == 0: return
	ok(slid < 0.02, "a foot turns %.3f rad in a frame while it stands" % slid); ok(both == 0 and steps >= n / 2, "%d frames with both feet off the ground, %d steps for %d turns" % [both, steps, n]); ok(wide < 0.95 and twist < 0.95, "his feet point %.2f rad apart, %.2f away from his body" % [wide, twist]); ok(off < 0.25 and late < 2.8, "he ends %.2f rad beside whom he talks to, after %.1f s" % [off, late])
## Is it in the picture, above the card, and does nothing lie before it? Walls, trunks, posts and other people count, wire does not.
var drawn: TriangleMesh                    # the place as it is drawn, made when it is asked for
var drawn_of: Explore
func behind_real(from: Vector3, to: Vector3) -> bool:
	if drawn_of != e: drawn = TriangleMesh.new(); drawn.create_from_faces(Cover.faces(e)); drawn_of = e
	return not drawn.intersect_segment(from, to).is_empty()
func seen(at: Vector3, whose: Array) -> String:
	var c := e.view.cam; if c.is_position_behind(at): return "behind the camera"
	var s := c.unproject_position(at); if s.x < 24.0 or s.x > e.over.size.x - 24.0 or s.y < 12.0 or s.y > e._sheet_box(1).position.y: return "at %s, outside the picture" % s.round()
	var o := c.position; if e.street.between(o, at) and e.street.sight(o, at, 0.0) < 0.98: return "behind a wall"
	for q: Array in e.street.rnd:
		var m := Vector2(q[0], q[1]); if whose.any(func(w: Vector2) -> bool: return w.distance_to(m) < 0.2): continue
		var own := m.distance_to(Vector2(at.x, at.z)); if own > 0.5 and own < q[2]:          # it lies in this one, like the boat in the fountain: no drum of stone, so what is drawn there decides
			if behind_real(o, at): return "behind a part of %s" % [q]
			continue
		var n := Geometry2D.get_closest_point_to_segment(m, Vector2(o.x, o.z), Vector2(at.x, at.z)); var t := n.distance_to(Vector2(o.x, o.z)) / maxf(Vector2(at.x - o.x, at.z - o.z).length(), 0.01); if n.distance_to(m) < q[2] * 0.8 and lerpf(o.y, at.y, t) < q[3] and t < 0.97 and t * o.distance_to(at) > 1.5: return "behind %s" % [q]
	return ""
## Places from which he can talk to somebody, all round him.
func round_him(at: Vector2, F: Dictionary, word: String) -> Array:
	var out := []
	for i in 12:
		var q := e.street.push(at + Vector2.from_angle(TAU * i / 12.0) * (1.15 if i % 2 == 0 else 1.6), Explore.BODY); if not e._inside(q) or close(F, q) > 0.3 or out.any(func(w: Vector2) -> bool: return w.distance_to(q) < 0.3): continue
		e._stand(q, 0.0, 0.0); go(0.05); if e.near().get("word") == word: out.append(q)
	return out
## Everybody who has a name here can be reached. When he talks to one of them each looks at the other, and the picture shows both faces, wherever he stands and wherever the camera was.
func _talk() -> void:
	var d := Journey.fresh("lok"); await make(d); var a0: Array = e.street.plan.spawn.bus if e.street.plan.spawn.has("bus") else e.street.plan.spawn[""]; var F := flood(Vector2(a0[0], a0[1]), false); var n := 0; var poor := []; var names := e.scene.locals.keys().filter(func(k: String) -> bool: return k != "cat"); ok(names.size() >= 2, "only %s have a name" % [names])
	for k: String in names:
		var l: Dictionary = e.scene.locals[k]; var at: Vector2 = l.p; var L := round_him(at, F, Wx.s("street.talk")); ok(L.size() >= 3, "%s can be talked to from %d sides only" % [k, L.size()])
		for g: Dictionary in e.gangs + e.kings: for m: Dictionary in g.men: ok(at.distance_to(m.p.pos) > 1.8, "%s stands among the players" % k)
		for i in L.size():
			e._stand(L[i], TAU * i / 5.0, TAU * i / 3.0); go(0.4); e.talk(k); ok(e.talking == k and e.words != "", "%s says nothing" % k); go(2.0); n += 1; var him := e.me().pos; var face := e.view.chars[0].position + Vector3(0, 1.5, 0); var eyes := Vector3(at.x, l.eye, at.y)
			var turn := absf(wrapf(Court.yaw(him - at) - Folk.looks(l), -PI, PI)); var back := absf(wrapf(Court.yaw(at - him) - e.me().face, -PI, PI)); ok(turn < (0.65 if l.sit else 0.2) and back < 0.2, "%s looks %.2f rad past him, he %.2f past, from %s" % [k, turn, back, him])
			var s1 := seen(face, [him, at]); var s2 := seen(eyes, [him, at]); var w := e.view.walker(); var hd: Vector3 = w.g[4] * Vector3.BACK; var hip: float = e.view.chars[0].hip; ok(maxf(w.gp[8].y, w.gp[12].y) < hip, "his hands are up while he talks to %s, from %s" % [k, him]); ok(hd.angle_to(eyes - w.gp[4]) < 0.35, "his head does not turn to %s, from %s" % [k, him]); if s1 + s2 != "": poor.append([k, him.snappedf(0.1), s1, s2])
			var gap := absf(e.view.cam.unproject_position(face).x - e.view.cam.unproject_position(eyes).x); ok(gap > 80.0, "one stands before the other: %d px between him and %s, from %s" % [gap, k, him])
			var c := Vector2(e.view.cam.position.x, e.view.cam.position.z); var v: Vector2 = (l.mat as ShaderMaterial).get_shader_parameter("thin"); ok(smoothstep(v.x, v.y, c.distance_to(at)) > 0.99, "%s fades while he talks, from %s" % [k, him]); e.close_sheet()
	ok(poor.is_empty(), "%d of %d talks do not show both: %s" % [poor.size(), n, poor.slice(0, 6)])
	# the tales of this place from their first word to the last, saved and loaded after every step; the steps elsewhere are told there
	var mine := Journey.TALES.keys().filter(func(t: String) -> bool: return Journey.TALES[t].any(func(q: Array) -> bool: return q[0] == where)); var steps := Journey.stories().filter(func(s: Dictionary) -> bool: return s.id.get_slice("_", 0) in mine and s.id.get_slice("_", 1).is_valid_int() and s.id.get_slice("_", 0) in Journey.TALES)
	for turn in 2:          # whoever has something to say is asked, once in this order and once in that
		d = Journey.fresh("lok"); await make(d)
		for guard in 40:
			var due: Array = steps.filter(func(s: Dictionary) -> bool: return s.place != where and Journey._due(d, s)); if not due.is_empty(): Journey.told(d, due[0].id); continue
			for k: String in names: var s := Journey.story(d, where, k); if not s.is_empty() and s in steps: due.append(s)
			due.append_array(Journey.looks(d, where)); if due.is_empty(): break
			var st: Dictionary = due[0 if turn == 0 else rng.randi() % due.size()]; var id: String = st.id; var i := int(st.rep > 0) * 2; var q := [st.place, st.by]
			var look: bool = q[1] == "look"; var at: Vector2 = e.spot(id).at if look else e.scene.locals[q[1]].p; var L := round_him(at, F, Wx.s("street.look" if look else "street.talk")); ok(not L.is_empty(), "nobody can get to %s" % id); if L.is_empty(): continue
			var was := Journey.rep(d, where); e._stand(L[0], 1.0, 2.0); go(0.2); e.act(); ok(e.words == Wx.s("story." + id) and id in d.seen, "%s: he hears '%s'" % [id, e.words]); go(2.0); var bring := Journey.TALE if i == 2 else 0; ok(Journey.rep(d, where) == was + bring and e.gained == bring, "%s brings %d" % [id, Journey.rep(d, where) - was])
			if look: var to: Vector3 = e.target; var s := seen(to, [e.me().pos]); ok(s == "", "%s: what he looks at is %s" % [id, s]); ok(absf(wrapf(Court.yaw(Vector2(to.x, to.z) - e.me().pos) - e.me().face, -PI, PI)) < 0.2, "%s: he looks elsewhere" % id)
			e.close_sheet(); d = Journey.mend(JSON.parse_string(JSON.stringify(d)), "lok"); await make(d); ok(id in d.seen, "%s is not in the save" % id)
		ok(steps.all(func(s: Dictionary) -> bool: return s.id in d.seen), "%s: not every tale has an end" % turn)
	for g: Dictionary in e.gangs: var L := round_him(Explore.middle(g.men), F, Wx.s("street.game")); ok(not L.is_empty() or e.street.push(Explore.middle(g.men), 1.2) != Explore.middle(g.men), "the three cannot be asked any more")
func _all() -> void:
	SaveGame.path = "user://test_world_grounds.json"; SaveGame.load_all(); root.size = Vector2i(1280, 720); Tx.set_lang("zh"); var s0 := int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7; rng.seed = s0; seed(s0); var only := OS.get_cmdline_user_args()
	for id: String in Street.grounds():
		if not only.is_empty() and not id in only: continue
		where = id; ok(Places.has(id) and Places.has_street(id), "the map does not know that one can walk there"); if OS.has_environment("PART"): await call("_" + OS.get_environment("PART")); continue          # one part alone, and SEED for other ways through it, while one works at it
		await _table(); await _plan(); await _walk(); await _again(); await _ask(); await _talk(); await _feet(); await _tales(); await _once(); await _off_bus(); await _passers(); await _square(); await _guests(); await _young(); await _far(); await _chute(); await _road(); await _lens(); await _ball(); print("%s: %d checks, %d failed so far" % [id, good + bad, bad])
	if only.is_empty() or "tapseac" in only: where = "tapseac"; await _lens(); await _talk()          # the rest of Tap Seac has world_street and world_walk
	where = ""; if only.is_empty() and not OS.has_environment("PART"): ok(covered > 100, "only %d pictures in which anything would have covered him: these ways say nothing about it" % covered)
	ok(Wx.missing.is_empty(), "no text for %s" % [Wx.missing.keys()]); print("world_grounds: %d checks, %d failed" % [good + bad, bad]); quit(1 if bad else 0)
