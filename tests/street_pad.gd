extends SceneTree
## CR-099: the thumbs in the street. The stick and the button are as large, as strong and on the side that the settings say, like the buttons of a match; alone with a ball there is no button that needs an opponent. godot --headless --path game -s ../tests/street_pad.gd
var done := 0
var fails := 0
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://street_pad_test.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); root.size = Vector2i(1558, 720); var S: Dictionary = SaveGame.data.settings; var e: Explore; var last := 0.0
	for q: Array in [[0.8, 0.3, true], [1.0, 0.55, false], [1.3, 0.8, false]]:
		S.touch_size = q[0]; S.touch_alpha = q[1]; S.flip = q[2]; if e: e.queue_free(); await process_frame
		e = Explore.new(); root.add_child(e); await e.setup("lok", "tapseac", "", Journey.fresh("lok")); e._stand(Vector2(8.2, 12.6), 0.0, PI); e.device = "touch"; for i in 3: e.device = "touch"; await process_frame
		var s: Array = e.pad.spot(); ok(is_equal_approx(e.pad.unit(), e.touch.unit()), "%s: as large as in a match" % q[0], "%.2f %.2f" % [e.pad.unit(), e.touch.unit()]); ok(float(s[1]) > last, "%s: larger than the size before" % q[0], str(s[1])); last = s[1]
		ok((s[0].x < 779.0) == q[2] and e.pad.alpha == q[1], "%s: the side and the tint" % q[0], str(s[0])); ok(Rect2(0, 0, 1558, 720).encloses(Rect2(s[0] - Vector2.ONE * s[1], Vector2.ONE * 2.0 * s[1])), "%s: all of it on the screen" % q[0], str(s))
	e.take(); await process_frame; ok(e.going and e.touch.fetch, "he goes to the ball")
	var there := TouchControls.NAMES.filter(func(k: String) -> bool: return e.touch.label(k) != ""); ok(there == ["sprint"], "on the way he can run and nothing else", str(there))
	for i in 900:
		if e.run.sim.owner == 0: break
		e.device = "touch"; await process_frame
	e.device = "touch"; await process_frame; ok(e.run.sim.owner == 0 and not e.touch.fetch and e.touch.label("shoot") == "shoot" and e.touch.label("skill") == "skill", "with the ball the buttons of the ball are there", str(e.run.sim.owner))
	var small: Array = e.pad.spot(); var hit := ""
	for k: String in e.touch.spots(): var b: Array = e.touch.spots()[k]; if e.touch.label(k) != "" and small[0].distance_to(b[0]) < small[1] + b[1]: hit += k + " "
	ok(e.pad.small and hit == "", "the button that puts it down lies on no other, with the largest buttons too", hit)
	var t := TouchControls.new(); t.solo = true; t.mode = "loose"; ok(t.label("shoot") == "board" and t.label("pass") == "" and t.label("skill") == "", "alone nobody is held off"); t.solo = false; ok(t.label("pass") == "tip" and t.label("skill") == "box", "in a match they stay"); t.free()
	e.queue_free(); await process_frame; print("street_pad: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
