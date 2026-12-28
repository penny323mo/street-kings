extends SceneTree
## The card before a match (CR-091): the match waits behind it without losing a tick, a touch opens it at once, its words fit, and a phone call does not break it.
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("%s %s  %s" % ["PASS" if c else "FAIL", m, d]) if not c else null
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
const B := {"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "mate_level": 2, "court": "macau", "seed": 4}
const F := {"sport": "football", "kind": "football", "home": ["mika", "lok", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "mate_level": 2, "pitch": "areia", "seed": 4}
## Everybody as the first of his side, in both sports, on a phone and on a square screen: his hair and that of the two behind him is in the picture (CR-161).
func _heads() -> void:
	var L: Array = Roster.LIST.map(func(d: Dictionary) -> String: return d.id); var hair := {}; var tops := []; var rooms := []; var edges := []
	# every one of them first with the next two; and the broad ones first with everybody at their shoulder
	var teams := []; for foot: bool in [false, true]: for i in 6: teams.append([foot, i, [L[i], L[(i + 1) % 6], L[(i + 2) % 6]]])
	for i: int in [L.find("bao"), L.find("chiu")]:
		for j in 6: if j != i and j != (i + 1) % 6: var third := (j + 1) % 6 if (j + 1) % 6 != i else (j + 2) % 6; teams.append([false, i, [L[i], L[j], L[third]]])
	for team: Array in teams:
		var foot: bool = team[0]; var i: int = team[1]
		var ids: Array = team[2]; var s := TeamView.new(Vector2(640, 640)); s.show_team(ids, i % 2 == 1, foot, 1.0 if i % 2 == 0 else -1.0); root.add_child(s); var heads := []
		for k in 3:
			var b := s.models[k].skel.find_bone("head")
			if not hair.has(ids[k]): hair[ids[k]] = _above(s.models[k], b)
			heads.append(b)
		for shape: Vector2 in [Vector2(779, 720), Vector2(640, 960)]:
			s.size = shape; var worst := -9.0; var who := ""; var low := 9.0; var free := 9.0; var hid := ""; var edge := 9.0
			for f in 10:          # three seconds of standing there
				s.t += 0.28; await process_frame
				for k in 3:
					var m := s.models[k]; var at := m.transform * (m.skel.get_bone_global_pose(heads[k]) * Vector3(0, hair[ids[k]], 0)); var l := s.cam.transform.affine_inverse() * at; var up := l.y / (-l.z * tan(deg_to_rad(s.cam.fov * 0.5)))
					if up > worst: worst = up; who = ids[k]
					if k == 0: low = minf(low, up); continue
					# his face against the shoulders and the head of the man in front, as they lie on the picture; and against its edge
					var inv := s.cam.transform.affine_inverse(); var face := _on(inv * (m.transform * (m.skel.get_bone_global_pose(heads[k]).origin + Vector3(0, 0.09, 0)))); var f0 := s.models[0]; var far := 9.0
					for g: Array in [[5, 6], [6, 7], [9, 10], [10, 11], [3, 4]]: far = minf(far, _way(face, _on(inv * (f0.transform * f0.skel.get_bone_global_pose(g[0]).origin)), _on(inv * (f0.transform * f0.skel.get_bone_global_pose(g[1]).origin))))
					if far < free: free = far; hid = ids[k]
					edge = minf(edge, tan(deg_to_rad(s.cam.fov * 0.5)) * shape.x / shape.y - absf(face.x))
			rooms.append(snappedf(free, 0.001)); edges.append(snappedf(edge, 0.001)); ok(free > 0.030, "his face is behind the man in front: %s first, football %s, %s" % [L[i], foot, shape], "%s %.3f" % [hid, free]); ok(edge > 0.020, "his face is at the edge: %s first, football %s, %s" % [L[i], foot, shape], "%.3f" % edge)
			tops.append(worst); ok(worst < 0.985, "a head is cut off: %s first, football %s, %s" % [L[i], foot, shape], "%s ends at %.3f of the upper half" % [who, worst]); ok(low > 0.0, "and the head of the first one is above the middle: %s, football %s, %s" % [L[i], foot, shape], "%.2f" % low)
		s.free()
	print("versus heads: the highest at ", tops.map(func(x: float) -> float: return snappedf(x, 0.01)))
	print("versus heads: from a face to the man in front ", rooms, " to the edge ", edges)
	print("versus heads: hair above the bone of the head ", hair)
static func _on(l: Vector3) -> Vector2: return Vector2(l.x, l.y) / maxf(-l.z, 0.01)
static func _way(p: Vector2, a: Vector2, b: Vector2) -> float: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
## How far the head with its hair goes on above its bone, as the model was made.
func _above(m: CharModel, b: int) -> float:
	var top := -9.0; var rest := m.skel.get_bone_global_rest(b)
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D; if mi.mesh == null or not mi.visible: continue
		for q in mi.mesh.get_surface_count():
			var V: PackedVector3Array = mi.mesh.surface_get_arrays(q)[Mesh.ARRAY_VERTEX]; for v in V: top = maxf(top, v.y)
	return top - rest.origin.y
func start(c: Dictionary) -> Versus: main.start_match(c.duplicate(true)); return main.versus
func tick() -> int: return main.fb.run.sim.tick if main.fb else main.run.sim.tick
## Until it is gone; how long it stood there by its own clock.
func over(v: Versus) -> float:
	var t := 0.0
	while is_instance_valid(v): t = v.t; await process_frame
	return t
## CR-193: the first of the others says something: on the page, beside his own head, over nobody's face and over no name.
func _dares() -> void:
	SaveGame.path = "user://test_versus.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; if main == null: main = Main.new(); root.add_child(main); await frames(4)
	var ids: Array = Roster.LIST.map(func(q: Dictionary) -> String: return q.id); var said := {}
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), -1.0], [Vector2i(1280, 720), -1.0]]:
		root.size = shape[0]; Kit.side = shape[1]
		for i in 6: for n in [1, 2, 3]:
			var lang: String = Tx.LANGS[(i + n) % Tx.LANGS.size()]; SaveGame.data.settings.lang = lang; main.apply_settings(); Versus.last = ""; var away := [ids[i], ids[(i + 2) % 6], ids[(i + 5) % 6]].slice(0, n); var home := [ids[(i + 1) % 6], ids[(i + 3) % 6], ids[(i + 4) % 6]].slice(0, n)
			var v := start((F if (i + n) % 2 else B).merged({"home": home, "away": away}, true)); var here := "%s %s %s" % [shape[0], lang, away]; Kit.spy = []; Engine.time_scale = 4.0; while v.t < 1.0: await process_frame
			var line := await _card(v, here, away); if line != "": said[ids[i]] = line
	ok(said.size() == 6 and said.values().size() == 6, "every one of them has his own words", str(said)); var c := B.merged({"home": [ids[0]], "away": [ids[1]]}, true); var one := start(c); await over(one); var two := start(c); while two.t < 0.9: await process_frame
	ok(two.length == Versus.SHORT and two.dare == null, "the same two again: no time for words"); await over(two)
## CR-198: what they say when they remember, all of it, in both languages, with three on a side; one screen at a time: met=phone, met=wide, met=tab
func _met(where: String) -> void:
	SaveGame.path = "user://test_versus_met_%s.json" % where; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(4); var ids: Array = Roster.LIST.map(func(q: Dictionary) -> String: return q.id)
	for r in 2:
		root.size = {"phone": Vector2i(1558, 720), "wide": Vector2i(1280, 720), "tab": Vector2i(1280, 960)}[where]; Kit.side = 54.0 if where == "phone" else -1.0; var said := {}
		for i in 6: for k in 4:
			var lang: String = Tx.LANGS[r]; SaveGame.data.settings.lang = lang; main.apply_settings(); Versus.last = ""; var row: int = [1, -1, 3, -3][k]; SaveGame.data.met = {ids[i]: {"won": 1, "lost": 1, "row": row, "at": ""}}
			var away := [ids[i], ids[(i + 2) % 6], ids[(i + 5) % 6]]; var v := start((F if (i + k) % 2 else B).merged({"home": [ids[(i + 1) % 6], ids[(i + 3) % 6], ids[(i + 4) % 6]], "away": away}, true)); var here := "%s %s %s" % [root.size, lang, v.words]; ok(v.words == "%s.%s" % [ids[i], "lwst"[k]], "%s: the right words" % here)
			Kit.spy = []; Engine.time_scale = 4.0; while v.t < 1.0: await process_frame
			var line := await _card(v, here, away); if line != "": said[line] = here
		ok(said.size() == 24, "%s: nobody says what another one says" % root.size, str(said.size()))
## The card stands: he says something, on the page, in front of nobody, and nobody else says it. Gives back what he says.
func _card(v: Versus, here: String, away: Array) -> String:
	Engine.time_scale = 1.0          # until here it went by faster: what is looked at is where it stands, not how long it takes
	var names: Array = Kit.spy.filter(func(d: Dictionary) -> bool: return d.c == v.front and v.t > 0.9).map(func(d: Dictionary) -> Rect2: return d.r); Kit.spy = null; var q := v.dare; ok(q != null and q.visible, "%s: he says something" % here); if q == null: v.skip(); await over(v); return ""
	var line := "".join(q.ls).replace(" ", ""); var s := v.sides[1]; var b := Rect2(q.position, q.size); var k := s.size.y / float(s.vp.size.y); ok(Kit.safe(v).grow(1.0).encloses(b), "%s: on the page" % here, "%s in %s" % [b, Kit.safe(v)]); ok(q.fs >= 19, "%s: it can be read" % here, str(q.fs))
	var faces := []
	for j in s.models.size():
		var h: float = Roster.by_id(away[j]).height; var at := s.cam.unproject_position(s.models[j].position + Vector3(0, h * 0.93, 0)) * k + s.position; var px := (s.cam.unproject_position(s.models[j].position).y - s.cam.unproject_position(s.models[j].position + Vector3(0, 1.0, 0)).y) * k * 0.12; var face := Rect2(at - Vector2(px, px), Vector2(px, px) * 2.0)
		ok(not b.intersects(face), "%s: the face of %s is free" % [here, away[j]], "%s and %s" % [b, face]); faces.append(at)
	var tip := q.position + q.tip; ok(faces.all(func(f: Vector2) -> bool: return tip.distance_to(f) >= tip.distance_to(faces[0])) and tip.distance_to(faces[0]) < 170.0, "%s: it is he who talks" % here, "tip %s, faces %s" % [tip, faces])
	ok(names.all(func(r: Rect2) -> bool: return not r.intersects(b)), "%s: no name is covered" % here); v.skip(); await over(v)
	return line
## Every stage of the street road and the final of every district has its own words (CR-194).
func _road() -> void:
	SaveGame.path = "user://test_versus.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(4)
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), -1.0]]:
		if "road=phone" in OS.get_cmdline_user_args() and shape[1] < 0.0 or "road=tab" in OS.get_cmdline_user_args() and shape[1] > 0.0: continue          # one half of it, to run them side by side
		root.size = shape[0]; Kit.side = shape[1]
		for lang: String in Tx.LANGS:
			SaveGame.data.settings.lang = lang; main.apply_settings(); var said := {}; var cards := []
			for i in Career.STAGES.size(): var s: Dictionary = Career.STAGES[i]; cards.append(B.merged({"kind": "career", "stage": i, "away": s.away.duplicate(), "home": Roster.LIST.map(func(q: Dictionary) -> String: return q.id).filter(func(q: String) -> bool: return not q in s.away).slice(0, s.n)}, true))
			for d in FbCareer.DISTRICTS.size(): for k in (6 if Kit.side > 0.0 else 2): var o := Roster.LIST.map(func(q: Dictionary) -> String: return q.id); cards.append(F.merged({"kind": "league", "final": true, "pitch": FbCareer.DISTRICTS[d].pitch, "away": [o[k], o[(k + 1 + d) % 6], o[(k + 2 + (d + 1) * 2) % 6 if (k + 2 + (d + 1) * 2) % 6 not in [k, (k + 1 + d) % 6] else (k + 5) % 6]], "home": []}, true)); cards[-1].home = o.filter(func(q: String) -> bool: return not q in cards[-1].away).slice(0, 3)
			for c: Dictionary in cards:
				Versus.last = ""; var v := start(c); var here := "%s %s %s %s" % [shape[0], lang, Versus.said(c), c.away]; Kit.spy = []; Engine.time_scale = 4.0; while v.t < 1.0: await process_frame
				var line := await _card(v, here, c.away); if line != "": said[line] = here
			ok(said.size() == Career.STAGES.size() + FbCareer.DISTRICTS.size(), "%s %s: every stage and every final has words nobody else has" % [shape[0], lang], str(said.size()))
	ok(Versus.said(F.merged({"kind": "league", "final": false, "away": ["bao"]}, true)) == "bao", "a match of the league that is not the final: his own words");
func _go() -> void:
	if "heads" in OS.get_cmdline_user_args(): await _heads(); print("versus: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0); return          # only that part
	if Array(OS.get_cmdline_user_args()).any(func(q: String) -> bool: return q.begins_with("road")): await _road(); print("versus: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0); return
	for w: String in OS.get_cmdline_user_args(): if w.begins_with("met="): await _met(w.trim_prefix("met=")); print("versus: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0); return
	if "dares" in OS.get_cmdline_user_args(): await _dares(); print("versus: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0); return
	SaveGame.path = "user://test_versus.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames(4)
	for c: Dictionary in [B, F]:
		var n := "football" if c.has("sport") else "basketball"; Versus.last = ""; var v := start(c); ok(v != null and paused, "%s: the card is there and the match waits" % n); if v == null: continue
		ok(not main.world.visible, "%s: the court is not drawn before the card is shut" % n); var t0 := tick(); while v.t < v.length - Versus.OUT - 0.06: await process_frame
		ok(main.world.visible, "%s: and then it is, behind it" % n); ok(tick() == t0 and paused, "%s: not a tick was played behind it" % n, "%d, %d" % [t0, tick()]); var long := await over(v); ok(long <= 2.45 and not paused and main.versus == null, "%s: it opens by itself" % n, "%.2f s" % long); for i in 5: await physics_frame
		ok(tick() > t0, "%s: and the match runs" % n); v = start(c); ok(v != null and v.length <= 1.4, "%s: the same sides again: shorter" % n)
		var e := InputEventScreenTouch.new(); e.pressed = true; e.position = Vector2(300, 300); await frames(3); v._gui_input(e); await process_frame; ok(not paused and v.t >= v.length - Versus.OUT and Versus.OUT <= 0.35 and v.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: a touch opens it, and the next touch belongs to the match" % n); await over(v)
		Versus.last = ""; v = start(c); await frames(6); main.pause(); await process_frame; ok(main.screens.current == "pause" and paused and main.versus == null, "%s: a phone call shows the pause page" % n); var c0 := root.get_camera_3d().global_position; main.resume(); await frames(2); var c1 := root.get_camera_3d().global_position; ok(c0.distance_to(c1) < 0.6 and c0.length() > 3.0, "%s: with the court behind it, seen from where the match begins (CR-095)" % n, "%s %s" % [c0, c1]); ok(not paused and main.screens.current == "none", "%s: and one comes back into the match" % n)
		v = start(c); await frames(4); main.to_menu(); await frames(2); ok(not paused and main.versus == null, "%s: leaving takes it away" % n)
	for c: Dictionary in [B.merged({"kind": "clutch", "clutch": "point", "step": 0}, true), F.merged({"kind": "drill"}, true), {"kind": "practice", "away": []}, B.merged({"kind": "shootout"}, true)]: ok(not Versus.wanted(c), "none before %s" % c.kind)
	# what was drawn once is not made again (KI-95), and the first page has the match of its sport behind it
	ok(Keep.pitch() and Keep.shaders.size() > 15 and Keep.shaders.size() + Keep.plain.size() < 80, "the shaders stay", "%d and %d" % [Keep.shaders.size(), Keep.plain.size()]); ok(Keep.plain.values().all(func(m: BaseMaterial3D) -> bool: return range(BaseMaterial3D.TEXTURE_MAX).all(func(i: int) -> bool: return m.get_texture(i) == null)), "without their pictures")
	for s: String in ["football", "basketball", "football"]: SaveGame.data.last.sport = s; main.screens.go("menu"); await create_timer(0.8).timeout; ok(main.demo and (main.fb != null) == (s == "football") and main.world.visible and not paused, "behind the page: %s" % s)
	var held := Keep.shaders; Keep.shaders = {}; SaveGame.data.last.sport = "basketball"; main.to_menu(); Keep.shaders = {}; SaveGame.data.last.sport = "football"; main.screens.go("menu"); await create_timer(0.6).timeout; ok(main.fb == null and not main.world.visible and main.screens.drawn(), "a drawing until the pitch has been on the screen once"); Keep.shaders = held; main.to_menu(); ok(main.fb != null, "and the match from then on")
	SaveGame.data.last.sport = "basketball"
	# the words
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1280, 960), -1.0]]:
		root.size = shape[0]; Kit.side = shape[1]
		for lang: String in Tx.LANGS:
			SaveGame.data.settings.lang = lang; main.apply_settings()
			for c: Dictionary in [B, F, B.merged({"kind": "career", "stage": 6, "level": 4}, true), F.merged({"kind": "duel", "home": ["mika"], "away": ["bao"]}, true), B.merged({"court": "kuniam", "home": ["mika"], "away": ["imani"]}, true)]:
				Versus.last = ""; var v := start(c); if v == null: ok(false, "no card"); continue
				while v.t < 1.0: await process_frame
				Kit.spy = []; v.front.queue_redraw(); await process_frame; await process_frame; var L: Array = Kit.spy.filter(func(d: Dictionary) -> bool: return d.c == v.front); Kit.spy = null; var seen := {}; var bad := []; var room := Rect2(Vector2.ZERO, v.size).grow(-4.0)
				for d: Dictionary in L: seen[d.s] = d.r
				for a: String in seen:
					if a == "VS": continue
					if not room.encloses(seen[a]) or "{" in a or a == "": bad.append(a)
					for b: String in seen: if b != "VS" and a < b and (seen[a] as Rect2).grow(-2.0).intersects((seen[b] as Rect2).grow(-2.0)): bad.append(a + " on " + b)
				ok(bad.is_empty() and seen.size() >= c.home.size() * 2 + 3, "the words fit: %s %s %s" % [shape[0], lang, c.kind], str(bad)); v.skip(); await process_frame
	await _dares(); Kit.side = -1.0; await _heads(); print("versus: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
