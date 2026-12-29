extends SceneTree
## CR-216, CR-217, CR-219, CR-220: what a beginner is shown in the football exercises, and a shot without the stick.
##   F1 somebody who does only what the ring and the thumb of gold show learns everything an exercise teaches   F2 whoever has a star there is shown nothing
##   F3 SHOOT without the stick goes at the goal, from every spot, with every character   F4 also with a stick that points elsewhere (CR-228; before that such a stick was obeyed)   F5 what the exercise asks for hides nobody on the pitch
##   F7 keep-ball cannot shoot (CR-219)   F8 the clock waits for a beginner (CR-220)
##   -- part=shot | learn | match: that part alone, so that the three can run at the same time; without it all of it
##   F6 in a match the button shows how the lesson on the screen is done, until all is known
var fails := 0; var done := 0; var main: Main
func ok(c: bool, m: String, d := "") -> void: done += 1; if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
func touch(i: int, at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = at; e.pressed = down; main.fb.touch._input(e)
func drag(i: int, at: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = at; main.fb.touch._input(e)
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var part := a[0].trim_prefix("part=") if not a.is_empty() else ""; assert(part in ["", "shot", "learn", "match"]); if part in ["", "shot"]: _still()
	Engine.max_fps = 0; SaveGame.path = "user://test_fb_lesson%s.json" % part; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true; main = Main.new(); root.add_child(main); await frames(); root.size = Vector2i(1558, 720); Kit.side = 54.0; await frames()
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
	if part in ["", "learn"]:
		for id: String in ["finish", "attack", "defend", "keep"]: for k in 3: await _learn(id, 5 + k)
	FbCareer.d().drill["keep"] = 1; await _open(FbDrill.cfg("keep", "lok", "tapseac").merged({"seed": 5})); await frames(60); ok(main.fb.tips == null and main.fb.touch.ask.is_empty(), "F2 with a star"); FbCareer.d().drill.erase("keep")
	if part in ["", "match"]: await _match()
	if part in ["", "shot"]: await _no_shots(); await _waits()
	print("fb_lesson: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
func _match() -> void:
	await _open({"sport": "football", "kind": "quick", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 1, "pitch": "tapseac", "seed": 3}); var q := await _watch(60 * 40); ok(q[0] > 0 and q[1] == 0, "F6 in a match the button shows the lesson that is there, and nothing else", str(q))
	var f := main.fb; for x: Dictionary in FbTips.ALL: f.tips.told[x.id] = Tips.TIMES
	f.tips.now = {}; q = await _watch(60 * 15); ok(q[0] == 0, "F6 who knows it all sees nothing of it", str(q))
## CR-220: the clock of an exercise waits for a beginner, who is still reading; his first press counts. Whoever has a star there starts at once.
func _waits() -> void:
	for id: String in ["finish", "attack", "defend", "keep"]:
		await _open(FbDrill.cfg(id, "lok", "tapseac").merged({"seed": 5})); var f := main.fb
		for i in 10: await physics_frame
		var full: int = f.drill.left; var said := false; var at: Vector2 = f.run.sim.players[-1].pos; ok(ceili(full / 60.0) == int(f.drill.k.time), "F8 %s: the clock is still full" % id, str(full))
		for i in 60 * 8: await physics_frame; said = said or not f.tips.now.is_empty()
		ok(f.drill.left == full and f.drill.marks.is_empty() and f.run.sim.players[-1].pos == at, "F8 %s waits" % id, "%d of %d, %s" % [f.drill.left, full, str(f.drill.marks)]); ok(said or id == "attack", "F8 %s: what to do is there meanwhile" % id)
		ok(f.touch.mode == ("def" if id == "defend" else "ball"), "F8 %s: the right buttons" % id, f.touch.mode); var b := {"finish": "shoot", "attack": "skill", "defend": "skill", "keep": "pass"}[id] as String
		touch(2, f.touch.spots()[b][0], true); for i in 14: await physics_frame
		var p := f.run.sim.players[0]; ok(f.drill.left < full and not f.run.waiting, "F8 %s starts with the first press" % id, str(f.drill.left)); if id == "finish": ok(p.charge > 0.0, "F8 the first press is the shot", str(p.charge))
		touch(2, f.touch.spots()[b][0], false); main.to_menu(); await frames()
	FbCareer.d().drill["finish"] = 1; await _open(FbDrill.cfg("finish", "lok", "tapseac").merged({"seed": 5})); for i in 30: await physics_frame
	ok(main.fb.drill.left < roundi(main.fb.drill.k.time * 60.0), "F8 with a star it starts at once"); FbCareer.d().drill.erase("finish"); main.to_menu(); await frames()
## CR-219: keep-ball has no button to shoot, no key does it either, and nothing lights it; to win the ball back there is TACKLE.
func _no_shots() -> void:
	await _open(FbDrill.cfg("keep", "lok", "tapseac").merged({"seed": 5})); var f := main.fb; var t := f.touch; f.run.waiting = false; await frames(20); var lit := 0; var it := FbIntent.new(); var seen := {}
	for m: String in ["ball", "mate", "loose", "def"]: t.mode = m; seen[m] = t.label("shoot")
	ok(seen == {"ball": "", "mate": "", "loose": "", "def": "tackle"}, "F7 the button", str(seen)); f.input.q["shoot"] = true; f.input.fill(it); ok(not it.shoot, "F7 a key")
	for i in 60 * 20: await process_frame; if is_instance_valid(f) and t.mode != "def" and t.look.best == "shoot": lit += 1          # both as the button shows them: the same moment
	ok(lit == 0 and f.run.sim.players[0].stats.shots == 0, "F7 the light", "%d frames" % lit); await _open(FbDrill.cfg("attack", "lok", "tapseac").merged({"seed": 5})); await frames(20); main.fb.touch.mode = "ball"; ok(main.fb.touch.label("shoot") == "shoot", "F7 it is there in the other exercises"); main.to_menu(); await frames()
## Frames with something shown, and how many of them were wrong.
class After extends Node:          # what is drawn: a tick comes before the buttons are set, so a look at process_frame sees the match of now and the button of a picture ago (CR-236)
	signal done
	func _process(_dt: float) -> void: done.emit()
func _watch(n: int) -> Array:
	var some := 0; var bad := 0; var t := main.fb.touch; var after := After.new(); after.process_priority = 1000; root.add_child(after)
	for i in n:
		await after.done; if t.ask.is_empty(): continue
		var x: Dictionary = main.fb.tips.now; some += 1; bad += int(x.is_empty() or x.b != t.ask.get("b", "") or t.label(x.b) == "" or not main.fb.run.sim.live())
	after.queue_free(); return [some, bad]
func _open(c: Dictionary) -> void: main.start_match(c); await frames(); main.fb.touch.visible = true; main.fb.input.device = "touch"

func _learn(id: String, k: int) -> void:
	seed(k); await _open(FbDrill.cfg(id, Roster.LIST[k % 6].id, "tapseac").merged({"seed": k})); var fb := main.fb; var t := fb.touch; var n := 0; var first := -1; var stick := false; var on := ""; var age := 0; var hold := 0; var wait := 0; var bad := 0; var hidden := 0; var all: Array = FbDrill.TEACH[id]
	while is_instance_valid(fb) and not fb.drill.over and n < 60 * 90 and not all.all(func(x: String) -> bool: return fb.tips.knows(x) and (fb.tips.now.is_empty() or fb.tips.good > 0.0)):
		await physics_frame; n += 1; wait -= 1; var a := t.ask; var b: String = a.get("b", ""); var s := t.spots()
		if b != "" and first < 0: first = n
		if b != "": bad += int(t.label(b) == "")
		if n % 15 == 0 and fb.hud.strip.size.x > 0.0:          # not one head behind the words
			for p in fb.run.sim.players: var q: Dictionary = fb.view.screen_of(p.id, p.height); hidden += int(q.inside and fb.hud.strip.has_point(q.at))
		if a.has("to"):
			if not stick: touch(1, t.base(), true); stick = true
			drag(1, t.stick_o + a.to * 8.5 * t.unit())
		elif stick and on == "": touch(1, t.stick_o, false); stick = false
		if on != "":
			age += 1; if age >= hold and not (hold == 999 and b == on): touch(2, s[on][0], false); on = ""; wait = 30
		elif b != "" and wait <= 0 and (not a.has("to") or a.how == "keep" or fb.run.sim.players[0].it.move.length() > 0.5): on = b; age = 0; hold = {"tap": 4, "hold": roundi(a.sec * 60.0), "keep": 999}[a.how]; touch(2, s[b][0], true)
	var got := all.filter(func(x: String) -> bool: return fb.tips.knows(x) and int(fb.tips.told.get(x, 0)) >= Tips.TIMES)
	print("%-7s first after %.1f s, %.0f s in all: %s, score %d of %s" % [id, first / 60.0, n / 60.0, str(fb.tips.told), fb.drill.score, str(fb.drill.marks)])
	ok(first >= 0 and first < 60 * (3 if id != "attack" else 5), "F1 %s: something is shown soon" % id, str(first)); ok(got.size() == all.size(), "F1 %s: all of it is learnt" % id, str(fb.tips.told)); ok(bad == 0, "F1 %s: only buttons that are there" % id, str(bad)); ok(hidden == 0, "F5 %s" % id, "%d times" % hidden)
	if stick: touch(1, t.stick_o, false)
	if on != "": touch(2, t.spots()[on][0], false)
	main.to_menu(); await frames()

## The finishing exercise with one thumb alone.
func _still() -> void:
	for id: String in Roster.LIST.map(func(q: Dictionary) -> String: return q.id):
		var n := shots(id, func(_p: FbPlayer) -> Vector2: return Vector2.ZERO, 14); ok(n >= 6, "F3 %s" % id, "%d of 8 go in" % n)
	var away := shots("lok", func(p: FbPlayer) -> Vector2: return (Vector2(p.pos.x, FbPitch.HALF_W) - p.pos).normalized(), 14); ok(away >= 6, "F4", "%d of 8 go in" % away)
func shots(id: String, stick: Callable, hold: int) -> int:
	var c := FbDrill.cfg("finish", id, "areia"); var r := FbRunner.new(); r.start(c.home.map(Roster.by_id), [], [2], 77, {"free": true, "target": 0, "time": 0.0, "human": 0}); var d := FbDrill.new(); d.begin(r, "finish", 77); var n := 0; var st := {"t": 0}
	r.human_input = func(it: FbIntent) -> void:
		it.clear(); if r.sim.owner != 0: st.t = 0; return
		st.t += 1; it.move = stick.call(r.sim.players[0]); it.shoot = st.t > 30 and st.t < 30 + hold
	while not d.over and n < 60 * 90: r.tick(); n += 1
	r.before_tick = Callable(); r.free(); return d.score
