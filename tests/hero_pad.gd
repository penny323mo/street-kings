extends SceneTree
## The finger on the big character (CR-148), with real touch events through the engine. godot --headless --path game -s ../tests/hero_pad.gd   exit 1 on failure.
## W1 a swipe brings the next one, both ways, both sports. W2 a short one does not. W3 a tap: a move, the same page. W4 every button is still pressed at its middle. W5 where he is looked at, he turns.
var n := 0
var bad := 0
var main: Main
func ok(c: bool, what: String, d := "") -> void:
	n += 1; bad += int(not c)
	if not c: print("FAIL ", what, "  ", d)
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
func touch(at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 0; e.position = root.get_final_transform() * at; e.pressed = down; Input.parse_input_event(e)
func drag(at: Vector2, by: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = 0; var f := root.get_final_transform(); e.position = f * at; e.relative = f.basis_xform(by); Input.parse_input_event(e)
func swipe(from: Vector2, by: Vector2, steps := 6) -> void:
	touch(from, true); await frames(1)
	for i in steps: drag(from + by * float(i + 1) / steps, by / steps); await frames(1)
	touch(from + by, false); await frames(3)
func pads() -> Array: return main.screens.box.get_children().filter(func(c: Node) -> bool: return c is HeroPad)
func _go() -> void:
	SaveGame.path = "user://test_pad.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main); await frames(8); var L: Dictionary = SaveGame.data.last; var s := main.screens
	for foot in 2:          # W6 whenever he is tapped he answers at once: he used to walk back first, up to three seconds (football, found on 2026-12-30)
		var h: HeroView = FbHero.new() if foot else HeroView.new(); root.add_child(h); h.set_process(false); h.show_char("lok"); var most := 0; ok(h.model != null, "W6 he is there")
		for j in 40:
			for i in 37: h._process(1.0 / 60.0)
			h.show_off(); var w := 0
			while h.asked and w < 300: h._process(1.0 / 60.0); w += 1
			most = maxi(most, w)
		ok(most <= 24, "W6 %s: he answers a tap at once" % ["basketball", "football"][foot], "%d ticks" % most); h.queue_free()
	for shape: Array in [[Vector2i(1558, 720), 54.0], [Vector2i(1280, 960), -1.0]]:
		root.size = shape[0]; Kit.side = shape[1]
		for sport: String in ["basketball", "football"]:
			if sport == "football" and not s.fb_on(): continue
			var tag := "%s %s: " % [shape[0], sport]; L.sport = sport; L.me = s.people()[0].id; s.go("menu"); await frames(6); var ppl: Array = s.people().map(func(c: Dictionary) -> String: return c.id); var mid := Vector2(s.centre, s.size.y * 0.45); var k: int = ppl.size()
			ok(pads().size() == 1, tag + "a pad"); var seen := []
			for i in k: await swipe(mid, Vector2(-160, 6)); seen.append(L.me); ok(s.current == "menu", tag + "still the first page", s.current)
			ok(seen == ppl.slice(1) + [ppl[0]], "W1 " + tag + "to the left: the next one, all the way round", str(seen)); await swipe(mid, Vector2(160, -6)); ok(L.me == ppl[-1], "W1 " + tag + "to the right: the one before", L.me)
			await frames(60); ok(absf(s.char_view.position.x - (s.centre - s.char_view.size.x / 2.0)) < 0.6 and s.char_view.modulate.a > 0.99, "W1 " + tag + "he stands in his place", str(s.char_view.position.x))
			var me: String = L.me; touch(mid, true); await frames(1)
			for i in 20: drag(mid + Vector2(-i - 1.0, 0), Vector2(-1, 0)); await frames(1)
			OS.delay_msec(280); touch(mid + Vector2(-20, 0), false); await frames(50); ok(L.me == me and absf(pads()[0].gone) < 0.6, "W2 " + tag + "a short one changes nothing", "%s %.1f" % [L.me, pads()[0].gone])
			var v: HeroView = s.char_view; await frames(40); var was := v.turn; var held := 999
			for again in 5:          # a picture that takes 0.4 s on a busy computer makes a long press of it, and that is no tap
				if held < 380: break
				held = Time.get_ticks_msec(); touch(mid, true); await frames(2); touch(mid, false); await frames(1); held = Time.get_ticks_msec() - held
			var from := v.t; while v.turn == was and v.t < from + 0.67: await frames(1)          # by his own clock, not in pictures: he first ends a trick that he has begun himself, 36 ticks at most
			ok(held < 380 and v == s.char_view and v.turn > was and L.me == me and s.current == "menu", "W3 " + tag + "a tap: he shows something", "%d %d, held %d ms" % [was, v.turn, held])
			for b: Node in s.box.get_children():
				if not b is BaseButton or not b.visible or b.disabled: continue
				var c: Vector2 = b.get_global_rect().get_center(); var top: Control = null
				for q: Control in s.box.get_children(): if q.visible and q.mouse_filter != Control.MOUSE_FILTER_IGNORE and q.get_global_rect().has_point(c): top = q
				ok(top == b, "W4 " + tag + "a button under the pad", str(b))
		for page: String in ["chars", "wear"]:
			s.who = "mika"; s.go(page); await frames(6); if pads().is_empty(): ok(false, "W5 %s %s: a pad" % [shape[0], page]); continue
			var v: CharView = s.char_view; var y0 := v.yaw; var c := v.get_global_rect().get_center(); await swipe(c, Vector2(100, 0)); ok(s.char_view == v and absf(v.yaw - y0 - 1.1) < 0.1 and s.current == page, "W5 %s %s: he turns" % [shape[0], page], "%.2f %.2f" % [y0, v.yaw]); s.go(page); await frames(3); ok(absf(s.char_view.yaw - y0 - 1.1) < 0.1, "W5 %s %s: the page again, the same side" % [shape[0], page], "%.2f" % s.char_view.yaw)
			s.go("menu"); await frames(2); s.go(page); await frames(3); ok(absf(s.char_view.yaw - y0) < 0.01, "W5 %s %s: coming back, from the front" % [shape[0], page], "%.2f" % s.char_view.yaw)
	print("hero_pad: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
