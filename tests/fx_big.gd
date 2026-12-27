extends SceneTree
## CR-140: effects one can see on a phone. godot --headless --path game -s ../tests/fx_big.gd
##   E1 the place goes dark for a great moment and always comes back: by itself within 1.6 s, at once when the match is left or the effects are switched off     E3 every action is large enough in the camera of the match
##   E5 a quick move leaves images in the colour of the side, a signature move lights the man and lets him go again     E6 the edge burns for one's own side only     E8 the switch turns all of it off
##   E9 the crown goes with the man who wears it, and it is not there when his head is out of the picture or a thumb is in the way (CR-154)
var bad := 0; var n := 0
var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
## Writes down how large each piece becomes, seen from the camera of the match: share of the height of the picture, once across.
class Size extends Pop:
	var tall := 0.0
	func add(k: int, at: Vector3, r0: float, r1: float, life: float, c: Color, v := Vector3.ZERO, heavy := 0.0, flat := false, turn := NAN, wait := 0.0) -> void: tall = maxf(tall, r1 if k == K.BEAM else 2.0 * maxf(r0, r1)); super.add(k, at, r0, r1, life, c, v, heavy, flat, turn, wait)
	func bolt(a: Vector3, b: Vector3, w: float, c: Color, life: float, wait := 0.0) -> void: tall = maxf(tall, a.distance_to(b)); super.bolt(a, b, w, c, life, wait)
## m across that an action has to reach at the least: 0.09 of the height of the picture for a small one, a quarter for the great ones
const LEAST := {"PASS": 0.9, "CATCH": 0.8, "STEAL": 2.2, "GAIN": 2.2, "MOVE": 1.8, "TAKEOFF": 2.0, "BLOCK": 3.6, "DUNK": 6.0, "THREE": 5.5, "TWO": 4.5, "LAYUP": 4.4, "ANKLES": 2.8, "FIRE": 4.0, "ULT": 6.0}
func _go() -> void:
	SaveGame.path = "user://test_fx_big.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); await frames(6); var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	for foot: bool in [false, true]:
		main.to_menu(); await frames(); var tag := "football " if foot else "basketball "
		if foot: main.start_match({"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3})
		else: main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")})
		await frames(12); var fx: Fx = main.fb.view.fx if foot else main.view.fx; if foot: main.fb.run.running = false
		else: main.run.running = false
		ok(Fx.dark == Fx.CALM, "E1 it begins in full light " + tag, str(Fx.dark)); var cam: Camera3D = main.fb.view.cam if foot else main.view.cam
		# E1: down quickly, a floor to it, up again
		fx.h_t = 99.0; fx.quiet(Fx.NIGHT, 0.8, 0.6, 0.6); var low := 0.0; var t := 0.0; var back := -1.0
		while t < 2.0: fx.step(Vector3(0, 1, 0), cam, 1.0 / 60.0); t += 1.0 / 60.0; low = maxf(low, Fx.dark.w); if low > 0.7 and back < 0.0 and Fx.dark == Fx.CALM: back = t
		ok(low > 0.75 and low <= 0.81, "E1 it goes dark " + tag, str(low)); ok(back > 0.6 and back < 1.6, "E1 it is light again after %.2f s %s" % [back, tag])
		fx.quiet(Fx.NIGHT, 0.8, 0.6); fx.step(Vector3(0, 1, 0), cam, 0.2); var was: float = Fx.dark.w; fx.quiet(Fx.NIGHT, 0.3, 0.1); fx.step(Vector3(0, 1, 0), cam, 0.02); ok(was > 0.7 and Fx.dark.w > 0.7, "E1 a small thing does not end a great one " + tag, "%s %s" % [was, Fx.dark.w])
		fx.on = false; fx.step(Vector3(0, 1, 0), cam, 0.016); ok(Fx.dark == Fx.CALM, "E8 switched off: light at once " + tag, str(Fx.dark)); var born := fx.pop.born; var w0 := fx.h_t; fx.quiet(Fx.NIGHT, 0.8, 0.6); fx.king(null); fx.paint(Vector3.ZERO, Kit.TEAL, 2.0, true); fx.beam(Vector3.ZERO, Kit.TEAL, 1.0, 5.0); fx.bolts(Vector3.ZERO, 5, 1.0, Kit.TEAL); fx.fire(Vector3.ZERO, Kit.TEAL, 0.5, 0.5); fx.floor_light(Vector3.ZERO, Kit.TEAL, 2.0, 0.5)
		ok(fx.pop.born == born and fx.h_t == w0, "E8 switched off: nothing is drawn " + tag); fx.on = true; fx.h_t = 99.0
		await _worn(fx, cam, tag)
		if foot: await _foot(fx as FbFx)
		else: await _basket(fx)
		# leaving in the dark
		fx.quiet(Fx.NIGHT, 0.8, 0.6); fx.step(Vector3(0, 1, 0), cam, 0.2); ok(Fx.dark.w > 0.7, "E1 dark before leaving " + tag); main.to_menu(); await frames(4); ok(Fx.dark == Fx.CALM, "E1 the menu has its light " + tag, str(Fx.dark))
	print("fx_big: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
## A man alone before the camera of the match, moved about by hand.
class Man extends Node3D:
	var height := 1.85
func _worn(fx: Fx, cam: Camera3D, tag: String) -> void:
	var man := Man.new(); root.add_child(man); var sz := cam.get_viewport().get_visible_rect().size; var was := fx.thumbs; var men := [man]; var kind := Pop.K.CROWN
	# a place on the ground that is seen at (x, y) of the picture
	var at := func(x: float, y: float) -> Vector3: var o := cam.project_ray_origin(sz * Vector2(x, y)); var d := cam.project_ray_normal(sz * Vector2(x, y)); return o - d * (o.y / d.y)
	var there := func() -> float: return 0.0 if fx.worn.is_empty() or fx.worn[0].p.is_empty() else float(fx.worn[0].seen)
	var place := func() -> Vector3: return fx.worn[0].at
	fx.thumbs = Callable(); fx.worn.clear(); man.global_position = at.call(0.40, 0.72); fx.crown(0); fx.wear(men, cam, 1.0 / 60.0); ok(there.call() == 1.0, "E9 he wears it at once " + tag)
	var a: Vector3 = man.global_position; var b: Vector3 = at.call(0.60, 0.76); var far := 0.0
	for i in 30: man.global_position = a.lerp(b, i / 29.0); fx.wear(men, cam, 1.0 / 60.0); var q: Vector3 = place.call() - man.global_position; far = maxf(far, Vector2(q.x, q.z).length())
	ok(far < 0.01 and there.call() == 1.0, "E9 it goes with him " + tag, "%.2f m from him while he runs %.1f m" % [far, a.distance_to(b)])
	for i in 60: fx.wear(men, cam, 1.0 / 60.0)
	ok(fx.worn.is_empty(), "E9 and it ends " + tag)
	# a thumb comes over it, and goes
	man.global_position = a; fx.crown(0); fx.wear(men, cam, 1.0 / 60.0); var c := cam.unproject_position(place.call()); var over := func() -> Array: return [[c + Vector2(30, 0), 60.0]]
	fx.thumbs = over; for i in 9: fx.wear(men, cam, 1.0 / 60.0)
	ok(there.call() == 0.0, "E9 gone under a thumb after 0.15 s " + tag, str(there.call())); fx.thumbs = Callable(); for i in 9: fx.wear(men, cam, 1.0 / 60.0)
	ok(there.call() == 1.0, "E9 and back " + tag, str(there.call())); fx.worn.clear()
	# never where his head is not seen: under the lower edge, beside the picture, behind the camera
	for bad_: Vector3 in [cam.global_position * Vector3(1, 0, 1) - Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized() * 0.6 + Vector3.DOWN * 0.0, a + cam.global_basis.x * 60.0, cam.global_position * Vector3(1, 0, 1) + Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized() * 6.0]:
		man.global_position = bad_; var n0: int = fx.pop.last.get(kind, 0); fx.crown(0); for i in 80: fx.wear(men, cam, 1.0 / 60.0)
		ok(fx.pop.last.get(kind, 0) == n0 and fx.worn.is_empty(), "E9 no crown without a head " + tag, str(bad_))
	fx.thumbs = was; man.queue_free()
func _swap(fx: Fx) -> Size:
	var p := Size.new(); fx.pop.queue_free(); fx.pop = p; fx.add_child(p); return p
func _basket(fx: Fx) -> void:
	var s := main.run.sim; var p := _swap(fx); var A := PlayerSim.Act; s.ball.vel = Vector3(4, 1, -4); await frames()
	var ev := {"PASS": {"type": "PASS", "to": 1, "kind": 0}, "CATCH": {"type": "CATCH", "from": 1, "feed": 0.9}, "STEAL": {"type": "STEAL", "on": 3}, "GAIN": {"type": "GAIN", "how": "REBOUND", "change": true}, "MOVE": {"type": "MOVE", "act": A.CROSS, "chain": 1}, "TAKEOFF": {"type": "TAKEOFF"}, "BLOCK": {"type": "BLOCK", "st": "swat"}, "DUNK": {"type": "DUNK"}, "THREE": {"type": "BASKET", "kind": A.SHOT, "pts": 3, "swish": true, "d": 7.6, "gold": false}, "TWO": {"type": "BASKET", "kind": A.SHOT, "pts": 2, "swish": true, "d": 4.0, "gold": false}, "LAYUP": {"type": "BASKET", "kind": A.LAYUP, "pts": 2, "swish": false, "gold": false}, "ANKLES": {"type": "ANKLES", "on": 3}, "FIRE": {"type": "FIRE", "team": 0}, "ULT": {"type": "ULT", "kind": "phantom"}}
	for k: String in ev:
		var e: Dictionary = ev[k].duplicate(); e.who = 0; if not e.has("team"): e["team"] = 0
		p.tall = 0.0; fx.event(e, s); ok(p.tall >= LEAST[k], "E3 %s is %.1f m across, at least %.1f" % [k, p.tall, LEAST[k]])
	# E6: whose edge
	var v := main.view; var h := main.run.human
	for team: int in [0, 1]:
		s.fire = [600 if team == 0 else 0, 600 if team == 1 else 0]; fx.edge.power = 0.0; fx.edge.want = 0.0; fx.edge.hold = 0.0; fx.edge.aim = 0.0; for i in 20: v._process(1.0 / 60.0)
		ok((fx.edge.power > 0.5) == (team == s.players[h].team), "E6 side %d on fire: the edge is at %.2f" % [team, fx.edge.power]); ok(v.shines[h] == (Kit.ORANGE if team == s.players[h].team else Color.TRANSPARENT), "E5 the light on him while side %d burns" % team, str(v.shines[h]))
	s.fire = [0, 0]; for i in 60: v._process(1.0 / 60.0)
	ok(fx.edge.power <= 0.01 and not fx.edge.visible, "E6 it goes out", str(fx.edge.power)); ok(v.shines.all(func(c: Color) -> bool: return c == Color.TRANSPARENT), "E5 nobody is lit any more", str(v.shines))
	s.players[h].ult = 200; for i in 20: v._process(1.0 / 60.0)
	ok(fx.edge.power > 0.5 and v.shines[h] == Fx.ULT_COL[Ult.kind(s.players[h])], "E5 E6 his own signature move"); s.players[h].ult = 0; for i in 60: v._process(1.0 / 60.0)
	ok(v.shines[h] == Color.TRANSPARENT, "E5 and after it")
	# E5: images of a quick move
	var g := v.ghosts; for q: Dictionary in g.pool: q.n.visible = false; q.t = 9.0
	g.gap.clear(); s.players[h].act = A.CROSS; var c := v.chars[h]; var at := c.position
	for i in 12: c.position = at + Vector3(0.13 * i, 0, 0); g.follow(s, v.chars, 1.0 / 60.0)
	var left := g.pool.filter(func(q: Dictionary) -> bool: return q.n.visible).size(); ok(left >= 2 and left <= 3, "E5 a quick move over 1.4 m leaves %d images" % left); c.position = at; s.players[h].act = A.NONE; g.follow(s, v.chars, 1.0 / 60.0); ok(g.gap.is_empty(), "E5 the next move begins anew")
func _foot(fx: FbFx) -> void:
	var s := main.fb.run.sim; var p := _swap(fx); var v := main.fb.view; await frames(); var least := {"SHOT": 3.2, "GOAL": 9.0, "TACKLE": 2.2, "BLOCK": 2.4, "NUTMEG": 4.0, "BEAT": 3.0, "SKILL": 1.8, "BAR": 2.6}
	for k: String in least: s.ball.vel = Vector3(20, 2, 0); p.tall = 0.0; fx.play({"type": k, "id": 0, "team": 0, "power": 0.95, "ok": true, "on": 3}, s, Vector3(2, 0.4, 0), v.chars); ok(p.tall >= least[k], "E7 %s is %.1f m across, at least %.1f" % [k, p.tall, least[k]])
	fx.play({"type": "SHOT", "id": 0, "power": 0.95}, s, Vector3(2, 0.4, 0), v.chars); ok(fx.hot > 0.0, "E7 a cannon burns"); fx.play({"type": "TRAP", "id": 3}, s, Vector3(2, 0.4, 0), v.chars); ok(fx.hot <= 0.0, "E7 until somebody stops it"); fx.play({"type": "SHOT", "id": 0, "power": 0.4}, s, Vector3(2, 0.4, 0), v.chars); ok(fx.hot <= 0.0, "E7 a soft one does not")
	ok(v.ults.mine == main.fb.run.human, "E6 football knows whom one steers", str(v.ults.mine))
