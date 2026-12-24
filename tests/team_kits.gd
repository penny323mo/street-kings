extends SceneTree
## CR-052: a glance tells friend from foe. godot --headless --path game -s ../tests/team_kits.gd ; exit 1 on failure.
## T1 both kits for everybody. T2 in a match a team wears one set, your own player too. T3 the shirts differ in light as well as in colour, also for red-green colour blindness. T4 numbers can be read.
## T5 skin, hair and shoes stay his own. T6 alone on the court everybody wears his own kit.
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
static func mean(i: Image, r: Rect2i) -> Color:
	var c := Vector3.ZERO; var n := 0
	for y in range(r.position.y, r.end.y, 4):
		for x in range(r.position.x, r.end.x, 4): var p := i.get_pixel(x, y); c += Vector3(p.r, p.g, p.b); n += 1
	c /= n; return Color(c.x, c.y, c.z)
func worn(c: CharModel) -> String: return (c.body_mat.get_shader_parameter("atlas") as Texture2D).resource_path.get_file()
func view(home: Array, away: Array) -> MatchView:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var lv := []; lv.resize(home.size() + away.size()); lv.fill(3); run.start(home, away, lv, 7); var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); return v
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_kits.json"; var none := []; var light := []; var dark := []; var weak := []; var dim := []; var changed := []
	for d: Dictionary in Roster.LIST:
		var id: String = d.id
		if not ResourceLoader.exists("res://assets/chars/%s_home.png" % id) or not ResourceLoader.exists("res://assets/chars/%s_away.png" % id): none.append(id); continue
		var own := img(id, ""); var h := img(id, "_home"); var a := img(id, "_away"); var s := Rect2i(0, 0, 1024, 500); var mh := mean(h, s); var ma := mean(a, s); light.append(mh); dark.append(ma)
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
	ok(light.size() == 6 and low > 2.5 and lowb > 2.5, "T3 light against dark", "worst pair %.1f:1, red-green colour blind %.1f:1" % [low, lowb]); ok(dim.is_empty(), "T4 numbers can be read", str(dim)); ok(changed.is_empty(), "T5 skin, hair and shoes are his own", str(changed))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var v := view(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6)); var wrong := []
	for i in 6:
		if worn(v.chars[i]) != "%s_%s.png" % [v.chars[i].head.id, "home" if v.run.sim.players[i].team == 0 else "away"]: wrong.append(worn(v.chars[i]))
	var me := CharModel.new().build(MyPlayer.ID); me.body_mat.set_shader_parameter("kit", Vector3(0.4, 1, 1)); me.dress(0)
	ok(wrong.is_empty() and worn(me).ends_with("_home.png") and me.body_mat.get_shader_parameter("kit") == Vector3(0, 1, 1), "T2 a team wears one set", str(wrong)); me.free()
	var solo := view(Roster.LIST.slice(0, 1), []); ok(worn(solo.chars[0]) == "%s.png" % solo.chars[0].head.id, "T6 alone: his own kit", worn(solo.chars[0]))
	print("%d failed" % bad); quit(int(bad > 0))
