extends SceneTree
## CR-197: whose light it is. Everything that shines when a rival does something is red or white, never gold; what one's own side does is never red.
##   godot --headless --path game -s ../tests/whose_light.gd
##   L1 every event of both sports, done by a rival: no colour but red     L2 the same by one's own side: gold, orange and the colour of the side, no red (flames may have a red tongue)
##   L3 as much of it for both: the same number of pieces     L4 signature moves and a side on fire: the light round him, the images he leaves, his edges, the burning ball     L5 the band behind the ball
var bad := 0; var n := 0
var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
## Writes down the colour of every piece. Dust, smoke and earth are no light.
class Seen extends Pop:
	var cols: Array = []; var count := 0
	func _put(k: int, at: Vector3, v: Vector3, b: Vector3, life: float, w: float, c: Color, wait: float, heavy := 0.0, flat := false) -> void: count += 1; if k != K.PUFF: cols.append([k, c]); super._put(k, at, v, b, life, w, c, wait, heavy, flat)
	func hold(at: Vector3, half: Vector3, w: float, c: Color, life: float) -> void: count += 1; cols.append([K.STREAK, c]); super.hold(at, half, w, c, life)
static func strong(c: Color) -> bool: return c.s >= 0.28
static func red(c: Color) -> bool: return minf(absf(c.h - Kit.RED.h), 1.0 - absf(c.h - Kit.RED.h)) < 9.0 / 360.0
func wrong(p: Seen, own: bool, flames := false) -> Array:
	return p.cols.filter(func(q: Array) -> bool: return strong(q[1]) and red(q[1]) == own and not (own and (flames or q[0] == Pop.K.FLAME))).map(func(q: Array) -> String: return "%s %s" % [Pop.K.keys()[q[0]], (q[1] as Color).to_html(false)])
func swap(fx: Fx) -> Seen: var p := Seen.new(); fx.pop.queue_free(); fx.pop = p; fx.add_child(p); return p
func judge(p: Seen, own: bool, what: String, tail: Variant = null) -> void:
	var w := wrong(p, own); ok(w.is_empty(), ("L2 ours: " if own else "L1 theirs: ") + what, str(w.slice(0, 5)))
	if tail is Color: ok(not strong(tail) or red(tail) != own, "L5 the band behind the ball: %s, %s" % [what, "ours" if own else "theirs"], (tail as Color).to_html(false))
func _go() -> void:
	SaveGame.path = "user://test_whose_light.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); await frames(6); await _basket(); await _foot()
	for c: Color in Fx.ULT_COL.values() + FbUlts.COL.values() + [Kit.GOLD, Kit.ORANGE]: var t := Fx.tint(c, false); ok(Fx.tint(c, true) == c and t.s >= 0.65 and absf(t.v - c.v) < 0.01 and t.a == c.a, "L1 as bright as ours, and red, not pink", "%s %s" % [c.to_html(), t.to_html()])
	ok(Fx.tint(Color.WHITE, false) == Color.WHITE, "L1 white stays white")
	print("whose_light: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _basket() -> void:
	var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var A := PlayerSim.Act
	main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")}); await frames(12); main.run.running = false
	var v := main.view; var fx := v.fx; var s := main.run.sim; var p := swap(fx); await frames(); s.ball.vel = Vector3(4, 1, -4)
	var ev: Array = [{"type": "PASS", "kind": 0}, {"type": "PASS", "kind": 1, "st": "behind"}, {"type": "PASS", "kind": 1, "st": "nolook"}, {"type": "PASS", "kind": 1, "st": "oop"}, {"type": "CATCH", "feed": 0.9}, {"type": "CATCH", "feed": 0.1}, {"type": "CATCH", "st": "oop"}, {"type": "SHOT", "tc": 0, "kind": A.SHOT}, {"type": "SHOT", "tc": 2, "kind": A.SHOT}, {"type": "SHOT", "tc": 0, "kind": A.LAYUP},
		{"type": "BLOCK", "st": "pin"}, {"type": "BLOCK", "st": "grab"}, {"type": "BLOCK", "st": "swat"}, {"type": "STEAL"}, {"type": "GAIN", "how": "REBOUND"}, {"type": "GAIN", "how": "LOOSE"}, {"type": "MOVE", "act": A.CROSS, "chain": 1}, {"type": "MOVE", "act": A.CROSS, "chain": 3}, {"type": "MOVE", "act": A.CROSS, "chain": 5, "sig": true}, {"type": "PUTBACK"}, {"type": "TAKEOFF"}, {"type": "DUNK"}, {"type": "ANKLES"}, {"type": "FIRE"}, {"type": "STOP_POINT"}, {"type": "CLUTCH"}, {"type": "EURO"},
		{"type": "BASKET", "kind": A.SHOT, "pts": 2, "swish": true}, {"type": "BASKET", "kind": A.SHOT, "pts": 2, "swish": false}, {"type": "BASKET", "kind": A.SHOT, "pts": 3, "swish": true}, {"type": "BASKET", "kind": A.SHOT, "pts": 3, "swish": false}, {"type": "BASKET", "kind": A.LAYUP, "pts": 2, "swish": false}, {"type": "BASKET", "kind": A.LAYUP, "pts": 2, "swish": false, "clutch": true}]
	for a: String in ["corner", "needle", "wall", "x"]: ev.append({"type": "ART", "art": a})
	for k: String in Fx.ULT_COL: ev.append({"type": "ULT", "kind": k})
	for e0: Dictionary in ev:
		var many := []
		for who: int in [1, 4]:
			var e := e0.duplicate(); e.merge({"who": who, "team": int(who > 2), "on": 5 - who, "assist": -1, "to": who + 1}); p.cols.clear(); p.count = 0; seed(7); fx.tr = {"c": Color.WHITE, "w": 0.1, "n": 2}; fx.event(e, s); var name_ := "basketball %s" % [e0]
			judge(p, who < 3, name_, fx.tr.c); many.append(p.count)
			if e.type == "SHOT" and e.tc == 0: ok(fx.hot_ours == (who < 3), "L4 the burning ball belongs to him who threw it", name_)
		ok(many[0] == many[1], "L3 %s: as much for both" % [e0], str(many))
	# the burning ball, a side on fire, a signature move while it runs
	for own: bool in [true, false]:
		fx.ribbon(Color.WHITE, 0.1, 20, 3.0); fx.hot = 1.0; fx.hot_ours = own; p.cols.clear(); for i in 60: fx.step(Vector3(0, 2, 0), v.cam, 1.0 / 30.0)
		var w := wrong(p, own, true); ok(p.cols.size() > 40 and w.is_empty(), "L4 the sparks of a burning ball, ours %s" % own, str(w.slice(0, 4))); fx.hot = 0.0
		p.cols.clear(); for i in 40: fx.flame(Vector3.ZERO, own)
		w = wrong(p, own, true); ok(w.is_empty(), "L4 the flames round a side on fire, ours %s" % own, str(w.slice(0, 4)))
	for q in s.players:
		var own := q.team == 0; var k: String = q.data.ult if q.data.get("ult") is String else Ult.kind(q); q.ult = 200; s.owner = q.id; k = Ult.kind(q); v.show_ult.ours = own; v.show_ult.rain = false; p.cols.clear(); q.vel = Vector2(4, 0); fx.tr = {"c": Color.WHITE, "w": 0.1, "n": 2}; fx.tr_left = 0.0
		for i in 30: v.show_ult.step(s, v.chars, Vector3(0, 1.5, 0), 0.05); fx.aura(v.chars[q.id].position, k, own)
		var free := own and red(Fx.ULT_COL[k]); var w := wrong(p, own, free); ok(p.cols.size() > 20 and w.is_empty(), "L4 %s while it runs, ours %s" % [k, own], str(w.slice(0, 5))); ok(own or not strong(fx.tr.c) or red(fx.tr.c), "L5 %s: the band behind the ball" % k, (fx.tr.c as Color).to_html(false))
		v._lights(s, 0.016); ok(own and v.shines[q.id] == Fx.ULT_COL[k] or not own and red(v.shines[q.id]), "L4 %s: his edges" % k, (v.shines[q.id] as Color).to_html(false)); q.ult = 0; q.vel = Vector2.ZERO
	for team in 2: s.fire = [600 if team == 0 else 0, 600 if team == 1 else 0]; v._lights(s, 0.016); for q in s.players: if q.team == team: ok(v.shines[q.id] == Kit.ORANGE if team == 0 else red(v.shines[q.id]), "L4 on fire: his edges, side %d" % team, (v.shines[q.id] as Color).to_html(false))
	s.fire = [0, 0]; main.to_menu(); await frames()
func _foot() -> void:
	var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	main.start_match({"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3}); await frames(12); main.fb.run.running = false
	var v := main.fb.view; var fx: FbFx = v.fx; var s := main.fb.run.sim; var p := swap(fx); await frames(); var b := Vector3(3, 0.4, 0)
	var ev: Array = [{"type": "PASS"}, {"type": "SHOT", "power": 0.95}, {"type": "SHOT", "power": 0.6}, {"type": "SHOT", "power": 0.2}, {"type": "TRAP"}, {"type": "TACKLE", "ok": true}, {"type": "SLIDE", "ok": true}, {"type": "STEAL"}, {"type": "INTERCEPT"}, {"type": "CLEAR"}, {"type": "BLOCK"}, {"type": "SKILL"}, {"type": "BEAT"}, {"type": "NUTMEG"}, {"type": "POST"}, {"type": "BAR"}, {"type": "GOAL"}]
	for a: String in ["corner", "needle", "wall", "x"]: ev.append({"type": "ART", "art": a})
	for spin: float in [0.0, 30.0]:
		for e0: Dictionary in ev:
			var many := []
			for who: int in [1, 4]:
				var e := e0.duplicate(); e.merge({"id": who, "team": int(who > 2), "on": 5 - who}); s.ball.vel = Vector3(20, 2, 0); s.ball.spin = Vector3(0, spin, 0); p.cols.clear(); p.count = 0; seed(7); fx.tr = {"c": Color.WHITE, "w": 0.1, "n": 2}; fx.play(e, s, b, v.chars); judge(p, who < 3, "football %s" % [e0], fx.tr.c); many.append(p.count)
			ok(many[0] == many[1], "L3 football %s: as much for both" % [e0], str(many))
	for team in 2:
		p.cols.clear(); fx.kept_out(b, team); fx.won(b, Vector3.ZERO, Vector3(2, 0, 0), team); judge(p, team == 0, "a save and a ball won")
	for q: FbPlayer in s.players:
		var own := q.team == 0; q.ult = 200; var k := FbUlts.kind(q); p.cols.clear(); fx.tr = {"c": Color.WHITE, "w": 0.1, "n": 2}; q.vel = Vector2(4, 0)
		v.ults.event({"type": "ULT", "id": q.id, "kind": k}, s, b, v.chars); v.ults.event({"type": "SHOT", "id": q.id}, s, b, v.chars); for i in 30: v.ults.step(s, v.chars, v.anims, b, 0.05, 0.05)
		v.ults.event({"type": "TACKLE", "id": q.id, "ok": true}, s, b, v.chars); q.ult = 0; q.vel = Vector2.ZERO; v.ults.step(s, v.chars, v.anims, b, 0.05, 0.05)
		var w := wrong(p, own, own and red(FbUlts.COL[k])); ok(p.cols.size() > 40 and w.is_empty(), "L4 football %s, ours %s" % [k, own], str(w.slice(0, 5))); ok(own or not strong(fx.tr.c) or red(fx.tr.c), "L5 football %s" % k, (fx.tr.c as Color).to_html(false))
	main.to_menu(); await frames()
