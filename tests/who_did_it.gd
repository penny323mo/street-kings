extends SceneTree
## CR-130: who did it, seen at a glance when it happens.
##   godot --headless --path game -s ../tests/who_did_it.gd
##   R1 football: the plate of the replays with how the goal was scored, his name and who helped     R2 basketball: his face before a block and a man sent to the floor; with a basket the close-up shows him, and once is enough
##   R3 the other side is grey     R4 inside the safe area, in football no further than 36 % of the width     R5 the faces are taken before the match     R6 gone when the match goes on     R7 the close-up card is no wider than 23 % of the screen
##   CR-138: C1 the close-up shows from its first picture whose basket it is     C2 what flies round the ring and off a block has the colour of the side that did it     C3 (CR-159) what is said of the best of moments is gold for us and red for them, never gold for both
var bad := 0
var n := 0
var main: Main
func ok(c: bool, t: String, s := "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
const SHAPES := [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), 0.0], [Vector2i(1280, 720), 0.0]]
func said(c: CanvasItem, s: String) -> bool: return (Kit.spy as Array).any(func(q: Dictionary) -> bool: return q.c == c and q.s == s)
func _go() -> void:
	SaveGame.path = "user://test_who_did_it.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	main = Main.new(); root.add_child(main); await frames(6)
	await _football(); await _basketball(); await _sparks()
	for sh: Array in SHAPES: var z := Vector2(sh[0]); ok(Hud.close_h(z) * 1.12 <= z.x * 0.23 and Hud.close_h(z) >= 240.0, "R7 the close-up card leaves the board free and stays large enough", str(z, " ", Hud.close_h(z)))
	for kind: String in ["swish", "three", "rim", "layup", "dunk"]:
		for man: bool in [false, true]:
			var us := Hud.card_cols(kind, man, false); var them := Hud.card_cols(kind, man, true)
			ok(us[0].b > us[0].r and them[0].r > them[0].b * 2.0, "C1 %s: ours on blue, theirs on red" % kind, str(us[0], them[0])); ok(not _red(us[1]) and _red(them[1]), "C1 %s: the lines" % kind, str(us[1], them[1]))
	print("who_did_it: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
func _sparks() -> void:
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); main.start_match({"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 3, "court": "macau", "seed": 21, "first": 0, "rules": RuleSet.make("street")}); await frames(4); main.run.running = false
	var fx: Fx = main.view.fx; var teal := func(c: Color) -> bool: return absf(c.h - Kit.TEAL.h) < 0.03 and c.s > 0.5
	for who: int in [1, 4]:
		for e: Dictionary in [{"type": "BASKET", "kind": PlayerSim.Act.LAYUP, "pts": 2, "assist": -1, "swish": false}, {"type": "BLOCK", "st": "swat"}, {"type": "BLOCK", "st": "pin"}, {"type": "BLOCK", "st": "grab"}, {"type": "CLUTCH"}, {"type": "MOVE", "chain": 3, "kind": PlayerSim.Act.CROSS}]:
			e.who = who; e.team = int(who > 2); Pop.spy = []; fx.event(e, main.run.sim); var c: Array = Pop.spy; Pop.spy = null; var own: bool = who < 3
			ok(c.any(teal if own else _red) and not c.any(_red if own else teal), "C2 %s %s by %s" % [e.type, e.get("st", ""), "us" if own else "them"], str(c.filter(func(q: Color) -> bool: return _red(q) or teal.call(q)).size(), " of ", c.size()))
	var h := main.hud; var m := main.run.sim; h.set_process(false)
	for who: int in [1, 4]:
		var team := int(who > 2); var basket := {"type": "BASKET", "kind": PlayerSim.Act.DUNK, "pts": 2, "assist": -1, "swish": false, "who": who, "team": team}
		for job: Array in [["the last basket of a match", basket, "pop"], ["an alley-oop", basket.merged({"oop": true}), "pop"], ["a dunk with style", basket.merged({"style": true}), "tag"], ["a steal", {"type": "STEAL", "who": who, "on": 5 - who}, "tag"], ["a point for a stop", {"type": "STOP_POINT", "who": who, "team": team}, "tag"], ["and one", {"type": "AND_ONE", "who": who, "by": 5 - who}, "pop"], ["a skill", {"type": "ART", "who": who, "art": "first"}, "tag"], ["fooled", {"type": "FOOLED", "who": who, "on": 5 - who}, "tag"]]:
			h.pops.clear(); h.tags.clear(); var was := m.phase
			if job[0] == "the last basket of a match": m.phase = MatchSim.Phase.OVER; m.winner = team; m.over_reason = "TARGET"
			h._on(job[1]); m.phase = was; var l: Array = h.pops if job[2] == "pop" else h.tags; ok(l.size() == 1 and l[0].col == (Kit.GOLD if team == 0 else Kit.RED), "C3 %s by %s" % [job[0], "us" if team == 0 else "them"], str(l))
	h.pops.clear(); h.tags.clear(); h.set_process(true)
	main.to_menu(); await frames()
## Red as the other side is: hue within 20 degrees of it. Orange and gold are not.
func _red(c: Color) -> bool: return minf(absf(c.h), 1.0 - absf(c.h)) < 20.0 / 360.0 and c.s > 0.3
func _faces(ps: Array, what: String) -> void:
	for i in 12: await process_frame
	for p: Variant in ps: ok(Faces.pics.has(Faces.key(p.data.id, p.team == 1)), "R5 %s: the face of %s" % [what, p.data.id])
func _football() -> void:
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	for sh: Array in SHAPES:
		root.size = sh[0]; Kit.side = sh[1]
		for lang: String in ["zh", "en"]:
			SaveGame.data.settings.lang = lang; main.apply_settings(); Faces.pics.clear()
			main.start_match({"sport": "football", "kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 2, "pitch": "areia", "time": 120.0, "target": 5, "seed": 11}); await frames(4)
			var fb := main.fb; fb.run.running = false; fb.set_process(false); fb.view.set_process(false); await _faces(fb.run.sim.players, "football"); var h := fb.hud; h.set_process(false); var s := Kit.safe(h); var at0 := "%s %s" % [sh[0], lang]
			for who in 6: for help: int in [-1, (who + 1) % 3 + (3 if who > 2 else 0)]: for k: String in ["bicycle", "volley", "header", "heel", "chip", "far", "assist", "goal", "own"]:
				var own := k == "own"; h.pops.clear(); h._on({"type": "POST", "id": who}); h.bare = true; fb.view.moments.kept = {"k": k}; h._on({"type": "GOAL", "id": who, "team": 1 - int(who > 2) if own else int(who > 2), "assist": help, "own": own}); ok(h.pops.size() == 1, "R1 nothing beside it"); h.pops[0].t = 0.5
				Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame; var at := "%s %d %d %s" % [at0, who, help, k]
				var word := FbText.s("gk.loud", [FbText.s("gk." + k)]) if k != "goal" else FbText.s("goal"); ok(said(h, word) and said(h, h.pops[0].sub), "R1 what it says " + at); ok(h.banner.size.x > 0.0 and h.banner.position.x >= s.position.x and h.banner.end.y <= s.end.y and h.banner.end.x < h.size.x * 0.36, "R4 where it is " + at, "%s of %s" % [h.banner, h.size])
				for q: Dictionary in Kit.spy: if q.c == h and q.s in [word, h.pops[0].sub]: ok(h.banner.encloses(q.r) and q.r.position.x > h.banner.position.x + h.banner.size.y * 0.8 and q.size >= Kit.SMALL, "R4 the words on the plate " + at, "%s %s" % [q.r, h.banner])
				h.bare = false; ok(h.pops.is_empty(), "R6 gone " + at)
				if k == "goal" or own:          # the moment it falls, before it is shown again
					h._on({"type": "GOAL", "id": who, "team": 1 - int(who > 2) if own else int(who > 2), "assist": help, "own": own}); h.pops[0].t = 0.5; Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame
					ok(said(h, FbText.s("goal.own" if own else "goal")) and s.encloses(h.banner) and absf(h.banner.get_center().x - h.size.x * 0.5) < 2.0, "R1 over the pitch " + at, str(h.banner))
			Kit.spy = null; fb.view.moments.kept = {}; main.to_menu(); await frames()
func _basketball() -> void:
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var A := PlayerSim.Act
	for sh: Array in SHAPES:
		root.size = sh[0]; Kit.side = sh[1]
		for lang: String in ["zh", "en"]: for big: float in [1.0, 1.4]:
			SaveGame.data.settings.lang = lang; SaveGame.data.settings.text = big; main.apply_settings(); Faces.pics.clear()
			main.start_match({"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 3, "court": "macau", "seed": 21, "first": 0, "rules": RuleSet.make("street")}); await frames(4)
			main.run.running = false; main.set_process(false); main.view.set_process(false); await _faces(main.run.sim.players, "basketball"); var h := main.hud; h.set_process(false); var s := Kit.safe(h); var at0 := "%s %s %.1f" % [sh[0], lang, big]
			for who in 6:
				var tm := int(who > 2); var mate := (who + 1) % 3 + tm * 3
				for e: Dictionary in [{"type": "BASKET", "kind": A.DUNK, "pts": 2, "assist": mate, "swish": false}, {"type": "BASKET", "kind": A.SHOT, "pts": 3, "assist": -1, "swish": false, "d": 7.6}, {"type": "BASKET", "kind": A.LAYUP, "pts": 2, "assist": mate, "swish": false}, {"type": "BASKET", "kind": A.SHOT, "pts": 2, "assist": -1, "swish": true}, {"type": "BLOCK", "on": 3 - tm * 3, "st": "pin"}, {"type": "ANKLES", "on": 3 - tm * 3, "down": true}]:
					e.who = who; e.team = tm; h.pops.clear(); h._on(e); var at := "%s %d %s" % [at0, who, e]; if e.type == "BASKET": ok(h.pops.size() == 1 and not h.pops[0].has("face"), "R2 not twice " + at); continue
					ok(h.pops.size() == 1 and h.pops[0].get("face", "") == ids[who] and h.pops[0].them == (tm == 1), "R2 R3 his face " + at, str(h.pops)); if h.pops.is_empty(): continue
					h.pops[0].t = 0.5; Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame; var b: Rect2 = h.pops[0].get("box", Rect2())
					ok(b.size.x > 0.0 and s.grow(1.0).encloses(b), "R4 where it is " + at, "%s in %s" % [b, s])
					for q: Dictionary in Kit.spy: if q.c == h and q.s in [h.pops[0].text, h.pops[0].sub]: ok(b.encloses(q.r) and q.r.position.x > b.position.x + b.size.y * 0.8, "R4 the words beside the face " + at, "%s %s" % [q.r, b])
			h.pops.clear(); h._on({"type": "OUT"}); ok(not h.pops[0].has("face"), "nobody's face where nobody did it"); Kit.spy = null; h.set_process(true); main.set_process(true); main.to_menu(); await frames()
