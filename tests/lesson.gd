extends SceneTree
## CR-215: in the training the light is on the button the step asks for.
##   L1 somebody who knows nothing and does only what is lit gets through all the steps, with every character
##   L2 what is lit is a button that is there, never another one; the others are paler   L3 in a match and in the free practice nothing of it is left
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
func touch(i: int, at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = at; e.pressed = down; main.touch._input(e)
func drag(i: int, at: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = at; main.touch._input(e)
func _go() -> void:
	Engine.max_fps = 0; SaveGame.path = "user://test_lesson.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true; main = Main.new(); root.add_child(main); await frames(); root.size = Vector2i(1558, 720); Kit.side = 54.0; await frames()
	for id: String in Roster.LIST.map(func(q: Dictionary) -> String: return q.id): await _learn(id)
	SaveGame.data.last.me = "lok"; main.screens.practice(); main.touch.visible = true; await frames(20); ok(main.touch.ask.is_empty() and main.touch.back("pass") == 1.0, "L3 the free practice")
	main.start_match({"kind": "quick", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")}); main.touch.visible = true; await frames(20); ok(main.touch.ask.is_empty() and not main.touch.lesson, "L3 a match")
	print("lesson: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
func _learn(id: String) -> void:
	SaveGame.data.last.me = id; main.screens.tutorial(); await frames(); var t := main.touch; t.visible = true; main.input.device = "touch"; var co := main.coach; var step := -1; var n := 0; var since := 0; var log := []; var stick := false; var on := ""; var age := 0; var wait := 0; var bad := 0; var pale := 0
	while main.screens.current != "tutorial_done" and n < 60 * 150:
		await physics_frame; n += 1; if not is_instance_valid(co): break
		if co.i != step:
			if step >= 0: log.append("%s %.1f" % [Coach.STEPS[step].id, since / 60.0])
			step = co.i; since = 0
		since += 1; if since > 60 * 25: break
		var l: Array = t.ask.get("on", []); var b := t.asked(); var s := t.spots()
		if b != "": bad += int(not s.has(b) or b != "ult" and t.label(b) == "" or t.look.best != b); pale += int(NAMES_.any(func(k: String) -> bool: return not k in l and t.back(k) > 0.5))
		if "stick" in l:          # the stick: where the thumb of gold goes
			var u := t.unit(); var to: Vector2 = t.ask.get("to", Vector2.ZERO); if to == Vector2.ZERO: to = Vector2.from_angle(n / 60.0 * 2.4)
			if not stick: touch(1, t.rest(), true); stick = true
			drag(1, t.stick_o + to * 8.5 * u)
		elif stick: touch(1, t.stick_o, false); stick = false
		wait -= 1
		if on != "":
			age += 1; var how: String = t.ask.get("how", "tap"); var out := on != b or how == "tap" and age >= 3 or how == "hold" and age >= roundi(t.ask.sec * 60.0)
			if out: touch(2, s[on][0], false); wait = 45 if on == b else 12; on = ""          # a fifth of a second from one button to the next
		elif b != "" and wait <= 0: touch(2, s[b][0], true); on = b; age = 0
	if stick: touch(1, t.stick_o, false)
	if on != "": touch(2, t.spots()[on][0], false)
	print("%s  %.0f s: %s" % [id, n / 60.0, ", ".join(log)])
	ok(main.screens.current == "tutorial_done", "L1 %s gets through" % id, "stuck at step %d" % (step + 1)); ok(bad == 0 and pale == 0, "L2 %s: only what is asked for" % id, "%d wrong, %d not paler" % [bad, pale]); main.to_menu(); await frames()
const NAMES_ := ["shoot", "pass", "skill", "sprint"]
