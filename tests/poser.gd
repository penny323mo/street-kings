extends SceneTree
## CR-188: who stands in a menu stands at ease, everybody in his own way. In basketball he has the ball at his hip: the palm on it, the ball beside him and not in him, all of it in the picture; not where his clothes, his face or a footballer are to be seen, and never on the other side.
var fails := 0; var done := 0
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func view(id: String, set_: Callable, sz := Vector2(330, 540)) -> CharView:
	var v := CharView.new(sz); set_.call(v); root.add_child(v); v.size = sz; v.show_char(id); v.set_process(false); return v
func _go() -> void:
	SaveGame.path = "user://poser.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var stands := {}
	for q: Dictionary in Roster.LIST:
		var id: String = q.id; var v := view(id, func(_v: CharView) -> void: pass); await process_frame; var hands := []; var feet: Array[Vector3] = []
		for i in 240:
			v._process(1.0 / 60.0); if i < 2: continue          # from the first pictures on
			var a := v.anim as Poser; var k := a.arm(); var hand := a.gp[8 if k == 0 else 12]; var palm := hand + a.g[8 if k == 0 else 12] * (Vector3(0.075 * (1.0 if k == 0 else -1.0), 0, 0) * v.model.height / 1.85)
			hands.append(absf(palm.distance_to(a.ball_at) - Court.R)); feet.append(a.gp[15])
			if i % 60 == 2:
				ok(v.held.position.is_equal_approx(a.ball_at), "%s: the ball is drawn there" % id); var c := a.gp[0] - a.ball_at; var flat := Vector2(c.x, c.z).length(); ok(flat > Court.R + 0.12 and flat < Court.R + 0.30, "%s: beside him, not in him" % id, "%.3f" % flat)
				for yaw: float in [0.35, 0.0]:
					var at := v.cam.unproject_position(a.ball_at); var edge := v.cam.unproject_position(a.ball_at + Vector3.RIGHT * Court.R).x - at.x; ok(at.x - edge > 0.0 and at.x + edge < v.vp.size.x, "%s: all of it is in the picture" % id, "%s of %s" % [at, v.vp.size])
				ok(a.hip_w == float(1 in a._habit().hands) and a.rests > 1.0, "%s: he stands like that from the start" % id)
		ok(hands.max() < 0.045, "%s: the palm lies on the ball" % id, "%.3f m" % hands.max()); ok(feet.all(func(p: Vector3) -> bool: return p.distance_to(feet[0]) < 0.10), "%s: his feet stay" % id); var a2 := v.anim as Poser; stands[id] = [a2._habit().leg, a2._habit().hands, a2.arm()]; v.queue_free()
		for w: Array in [["clothes", func(x: CharView) -> void: x.bare = true], ["football", func(x: CharView) -> void: x.football = true], ["opponent", func(x: CharView) -> void: x.them = true]]:
			var u := view(id, w[1]); await process_frame; u._process(1.0 / 60.0); ok(u.anim is Poser and u.held == null, "%s, %s: at ease, no ball" % [id, w[0]]); u.queue_free()
		var c2 := CharView.new(Vector2(330, 540)); root.add_child(c2); c2.show_char(id, true); ok(not c2.anim is Poser and c2.held == null, "%s: who cheers has his hands free" % id); c2.show_char(id); ok(c2.held != null, "%s: and takes the ball again" % id); c2.queue_free()
		for h: HeroView in [HeroView.new(), FbHero.new()]: root.add_child(h); h.show_char(id); ok(not h.anim is Poser and h.held == null, "%s: on the first page he plays" % id); h.queue_free()
	ok(stands.values().all(func(a: Array) -> bool: return stands.values().count(a) <= 2), "they do not all stand alike", str(stands))
	SaveGame.data.settings.ball = Career.BALLS[1].id; var b := view("lok", func(_v: CharView) -> void: pass); ok((b.held.material_override as ShaderMaterial).get_shader_parameter("base") == Color(Career.BALLS[1].a), "it is the ball he has chosen"); b.queue_free()
	for foot: bool in [false, true]: for them: bool in [false, true]:
		var t := TeamView.new(Vector2(700, 640)); root.add_child(t); t.show_team(["lok", "mika", "rocco"], them, foot, -1.0 if them else 1.0); t._process(1.0 / 60.0); ok((t.held != null) == (not foot and not them) and t.anims.all(func(a: Animator) -> bool: return a is Poser), "a team, %s %s" % ["them" if them else "us", "football" if foot else "basketball"]); t.queue_free()
	print("poser: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
