extends SceneTree
## CR-052: a glance tells friend from foe. godot --headless --path game -s ../tests/team_kits.gd ; exit 1 on failure.
## T1 both kits for everybody. T2 in a match a team wears one set, your own player too. T3 the shirts differ in light as well as in colour, also for red-green colour blindness. T4 numbers can be read.
## T5 skin, hair and shoes stay his own. T6 alone on the court everybody wears his own kit.
## T7 the other side has no colour at all, body, face and what he wears; one's own side keeps all of it; so does everybody when nobody plays (CR-076). T8 and in football. T9 seen in grey the dark parts are never as dark as the darkest floor.
## T12 football has clothes of its own (CR-088): boots, long socks, sleeves; both team kits; worn in a match and on the football pages; the head is the same one; basketball stays as it was. T13 a football kit has the contrast of T3 and T4.
## T10 a ring in the colour of the team under each team-mate, under nobody else, and none when nobody plays, alone or in a close-up. T11 the ball over the head: over the man who has it, never over your own.
var bad := 0
func ok(c: bool, n: String, s := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
static func lum(c: Color) -> float: return c.srgb_to_linear().get_luminance()
static func ratio(a: Color, b: Color) -> float: return (maxf(lum(a), lum(b)) + 0.05) / (minf(lum(a), lum(b)) + 0.05)
static func blind(c: Color) -> Color:                      # deuteranopia (Vienot 1999), linear light
	var l := c.srgb_to_linear(); var y := 0.29275 * l.r + 0.70725 * l.g; return Color(y, y, clampf(-0.02234 * l.r + 0.02234 * l.g + l.b, 0, 1))
static func img(id: String, kit: String) -> Image:
	var i: Image = (load("res://assets/chars/%s%s.png" % [id, kit]) as Texture2D).get_image()
	if i.is_compressed(): i.decompress()
	return i
## As toon.gdshader shows a man of the other side.
static func drab(c: Color) -> Color: var v := lum(c); v = v * 0.88 + 0.10 * exp(-16.0 * v); return Color(v, v, v).linear_to_srgb()
static func greys(c: CharModel) -> Array:
	var l := [c.body_mat, c.face_mat]; var w := c.skel.get_node_or_null("wear") as MeshInstance3D; if w: l.append(w.get_surface_override_material(0))
	return l.map(func(m: ShaderMaterial) -> float: var v: Variant = m.get_shader_parameter("grey"); return v if v != null else 0.0)
static func mean(i: Image, r: Rect2i, seen := false) -> Color:
	var c := Vector3.ZERO; var n := 0
	for y in range(r.position.y, r.end.y, 4):
		for x in range(r.position.x, r.end.x, 4):
			var p := i.get_pixel(x, y); if seen: p = drab(p)
			c += Vector3(p.r, p.g, p.b); n += 1
	c /= n; return Color(c.x, c.y, c.z)
func worn(c: CharModel) -> String: return (c.body_mat.get_shader_parameter("atlas") as Texture2D).resource_path.get_file()
func view(home: Array, away: Array, human := -1) -> MatchView:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var lv := []; lv.resize(home.size() + away.size()); lv.fill(3); run.start(home, away, lv, 7, {"human": human}); var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); return v
## How much is bare skin on a stretch of a limb. The figure is modelled with the arms hanging: the joints are those of the bind, not of the rest.
static func bare(c: CharModel, from: String, to: String, t0: float, t1: float) -> float:
	var at := func(n: String) -> Vector3: var q: Array = c.head.bind[c.head.bones.find(n)]; return Vector3(q[9], q[10], q[11])
	var a: Vector3 = at.call(from); var b: Vector3 = at.call(to); var arr: Array = c.mesh.mesh.surface_get_arrays(0); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var skin := 0; var all := 0
	for i in v.size():
		var t := (v[i] - a).dot(b - a) / (b - a).length_squared()
		if t > t0 and t < t1 and ((v[i] - a) - (b - a) * t).length() < 0.11: all += 1; skin += int(uv[i].y > 0.75 and Vector2i(uv[i] * 16.0) == Vector2i(0, 12))
	return float(skin) / maxi(all, 1)
func _football(fv: FbView, bb: MatchView) -> void:
	var wrong := []; var light := []; var dark := []; var dim := []; var s := Rect2i(0, 0, 1024, 500)
	for d: Dictionary in Roster.LIST:
		var id: String = d.id; if not CharModel.has_kit(id): wrong.append(id + ": none"); continue
		var h := img(id, "_fb_home"); var a := img(id, "_fb_away"); light.append(mean(h, s)); dark.append(mean(a, s, true))
		for i in [h, a]:
			var cloth := mean(i, Rect2i(530, 130, 60, 60)); var best := 0.0
			for y in range(130, 330, 3):
				for x in range(660, 900, 3): best = maxf(best, ratio(i.get_pixel(x, y), cloth))
			if best < 4.5: dim.append([id, snappedf(best, 0.1)])
		var b := CharModel.new().build(id); var f := CharModel.new().build(id, true, true); var arm := bare(f, "uarmL", "farmL", 0.1, 0.35); var shin := [bare(b, "shinL", "footL", 0.2, 0.7), bare(f, "shinL", "footL", 0.2, 0.7)]          # a jersey has sleeves, a sock reaches the knee
		if f.body != id + "_fb" or b.body != id or worn(f) != id + "_fb.png" or worn(b) != id + ".png": wrong.append([id, f.body, b.body, worn(f), worn(b)])
		if arm > 0.05 or shin[1] > 0.12 or shin[0] < shin[1] + 0.2: wrong.append([id, "arm", arm, "shin", shin])          # what is left of the shin lies inside the sock. Some of the later six wear long socks in basketball as well, but never as long
		if f.head.id != b.head.id: wrong.append([id, "another head"])
		b.free(); f.free()
	for i in 6:
		if fv.chars[i].body != fv.chars[i].head.id + "_fb" or worn(fv.chars[i]) != "%s_%s.png" % [fv.chars[i].body, "home" if fv.run.sim.players[i].team == 0 else "away"]: wrong.append([fv.chars[i].body, worn(fv.chars[i])])
		if bb.chars[i].body != bb.chars[i].head.id: wrong.append(bb.chars[i].body)
	var hero := FbHero.new(Vector2(300, 500)); root.add_child(hero); hero.show_char("mika"); if hero.model.body != "mika_fb": wrong.append("first page"); hero.queue_free()
	ok(wrong.is_empty(), "T12 football has clothes of its own", str(wrong)); var low := 99.0; var lowb := 99.0
	for x: Color in light:
		for y: Color in dark: low = minf(low, ratio(x, y)); var p := blind(x); var q := blind(y); lowb = minf(lowb, (p.get_luminance() + 0.05) / (q.get_luminance() + 0.05))
	ok(light.size() == Roster.LIST.size() and low > 2.5 and lowb > 2.5 and dim.is_empty(), "T13 light against dark, numbers can be read", "worst pair %.1f:1, red-green colour blind %.1f:1 %s" % [low, lowb, dim])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_kits.json"; var none := []; var light := []; var dark := []; var weak := []; var dim := []; var changed := []
	for d: Dictionary in Roster.LIST:
		var id: String = d.id
		if not ResourceLoader.exists("res://assets/chars/%s_home.png" % id) or not ResourceLoader.exists("res://assets/chars/%s_away.png" % id): none.append(id); continue
		var own := img(id, ""); var h := img(id, "_home"); var a := img(id, "_away"); var s := Rect2i(0, 0, 1024, 500); var mh := mean(h, s); var ma := mean(a, s, true); light.append(mh); dark.append(ma)
		for i in [h, a]:                                   # the number on the back: its darkest or lightest part against the plain cloth beside it
			var cloth := mean(i, Rect2i(530, 130, 60, 60)); var best := 0.0
			for y in range(130, 330, 3):
				for x in range(660, 900, 3): best = maxf(best, ratio(i.get_pixel(x, y), cloth))
			if best < 4.5: dim.append([id, snappedf(best, 0.1)])
		var c := CharModel.new().build(id); var arr: Array = c.mesh.mesh.surface_get_arrays(0); var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var cells := {}
		for u in uv:
			if u.y > 0.75: var k := Vector2i(u * 16.0); cells[k] = cells.get(k, 0) + 1
		var same := 0; var all := 0
		for k: Vector2i in cells:
			var p := Vector2i(k.x * 64 + 32, k.y * 64 + 32); all += cells[k]
			if own.get_pixelv(p).is_equal_approx(h.get_pixelv(p)) and own.get_pixelv(p).is_equal_approx(a.get_pixelv(p)): same += cells[k]
		if float(same) / maxi(all, 1) < 0.6: changed.append([id, same, all])
		c.free()
	ok(none.is_empty(), "T1 both kits for everybody", str(none))
	var low := 99.0; var lowb := 99.0
	for x: Color in light:
		for y: Color in dark: low = minf(low, ratio(x, y)); var p := blind(x); var q := blind(y); lowb = minf(lowb, (p.get_luminance() + 0.05) / (q.get_luminance() + 0.05))
	ok(light.size() == Roster.LIST.size() and low > 2.5 and lowb > 2.5, "T3 light against dark", "worst pair %.1f:1, red-green colour blind %.1f:1" % [low, lowb]); ok(dim.is_empty(), "T4 numbers can be read", str(dim)); ok(changed.is_empty(), "T5 skin, hair and shoes are his own", str(changed))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var v := view(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6)); var wrong := []
	for i in 6:
		if worn(v.chars[i]) != "%s_%s.png" % [v.chars[i].head.id, "home" if v.run.sim.players[i].team == 0 else "away"]: wrong.append(worn(v.chars[i]))
	var me := CharModel.new().build(MyPlayer.ID); me.body_mat.set_shader_parameter("kit", Vector3(0.4, 1, 1)); me.dress(0)
	ok(wrong.is_empty() and worn(me).ends_with("_home.png") and me.body_mat.get_shader_parameter("kit") == Vector3(0, 1, 1), "T2 a team wears one set", str(wrong)); me.free()
	var solo := view(Roster.LIST.slice(0, 1), []); ok(worn(solo.chars[0]) == "%s.png" % solo.chars[0].head.id, "T6 alone: his own kit", worn(solo.chars[0]))
	SaveGame.data.wear = {}; for d: Dictionary in Roster.LIST: SaveGame.data.wear[d.id] = {"head": 1, "arm": 1, "leg": 1, "col": 0}
	var play := view(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), 0); var off := []; var worn_ := 0
	for i in 6:
		var g := greys(play.chars[i]); worn_ += int(g.size() == 3); var w_ := 0.0 if play.run.sim.players[i].team == 0 else 1.0
		if g.any(func(x: float) -> bool: return x != w_): off.append([i, g])
	for c in v.chars: if greys(c).any(func(x: float) -> bool: return x != 0.0): off.append(["nobody plays", c.head.id])
	ok(off.is_empty() and worn_ == 6, "T7 only the other side is grey, with all he wears", str(off)); off = []
	var fr := FbRunner.new(); root.add_child(fr); fr.set_physics_process(false); var L := Roster.LIST; fr.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 3, {"human": 0}); var fv := FbView.new(); root.add_child(fv); fv.setup(fr); fv.set_process(false)
	for i in 6: if greys(fv.chars[i]).any(func(x: float) -> bool: return x != (0.0 if fr.sim.players[i].team == 0 else 1.0)): off.append([i, greys(fv.chars[i])])
	_football(fv, play)
	ok(off.is_empty(), "T8 and in football", str(off)); var least := lum(drab(Color.BLACK)); ok(least > 0.08, "T9 black cloth, hair and dark skin come up", "darkest %.3f" % least)
	var ringed := func(m: MatchView) -> Array:
		var who := m.ringed(); m._process(1.0 / 60.0); return who if m.marks.n == who.size() else ["%d drawn" % m.marks.n]
	var r_ := [ringed.call(play), ringed.call(v), ringed.call(solo)]; play.focus = 0; r_.append(ringed.call(play)); play.focus = -1; r_.append(ringed.call(play))
	ok(r_ == [[1, 2], [], [], [], [1, 2]], "T10 a ring under each team-mate", str(r_))
	var hud := Hud.new(); hud.run = play.run; var over := []
	for o in [-1, 0, 1, 4]: play.run.sim.owner = o; over.append(hud.ball_over())
	hud.aimed = PackedFloat32Array([0, 1, 0, 0, 0, 0]); play.run.sim.owner = 1; over.append(hud.ball_over()); hud.free()
	ok(over == [-1, -1, 1, 4, -1], "T11 whose ball it is", str(over))
	var top_ := Vector2(300, 200); var sign_ := Hud.ball_mark(top_, 2.5); var foot_ := -INF; var peak_ := INF; for q in sign_: foot_ = maxf(foot_, q.y); peak_ = minf(peak_, q.y)
	ok(sign_.size() == 4 and sign_[0].x == sign_[2].x and sign_[1].y == sign_[3].y and foot_ <= top_.y + 2.0 and top_.y - peak_ <= 28.0, "T14 the mark is a diamond, no second ball, close over the head (CR-179)", str(sign_))
	print("%d failed" % bad); quit(int(bad > 0))
