extends SceneTree
## The first minute with the game (KI-27): in every mode a thumb on the stick walks the player that way, whatever number the browser gives the finger, also with a second finger on a button.
## godot --headless --path game -s ../tests/basics.gd   exit 1 on failure. SIMULATED fingers through the real input path of the real app; no real phone.
const IDS := [0, 1, -1, -1590851200, -2147483648, 2147483647]          # Safari on an iPhone uses any 32-bit number
const TEAMS := {"home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 0, "time": 300, "target": 21, "court": "macau", "seed": 4}
var main: Main; var done := 0; var fails := 0
func ok(c: bool, n: String, info := "") -> void: done += 1; fails += int(not c); print("PASS " if c else "FAIL ", n, "  ", info)
func _initialize() -> void: Versus.off = true; _go.call_deferred()          # the card before a match takes the fingers until it is shut (tests/versus.gd)
func put(id: int, at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = id; e.position = at; e.pressed = down; root.push_input(e, true)
func drag(id: int, at: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = id; e.position = at; root.push_input(e, true)
func ticks(n: int) -> void: for i in n: main._physics_process(1.0 / 60.0); main.run.tick()
func start(c: Dictionary) -> void:
	main.start_match(c); main.run.set_physics_process(false); main.set_physics_process(false); main.touch.visible = true
	for i in 400: ticks(1); if main.run.sim.phase == MatchSim.Phase.LIVE: break
## Every button on the screen does something: with nobody to pass to there is no PASS and no SCREEN (found by playing, rc.8).
func _alone(quick: Dictionary) -> void:
	var one := quick.duplicate(); one["home"] = ["lok"]; one["away"] = ["mika"]
	for m: Array in [["practice", null], ["1v1", one], ["3v3", quick]]:
		if m[1] == null: main.screens.call("practice"); start(main.cfg)
		else: start(m[1])
		var out := {}; var pressed := {}
		for mode: String in ["ball", "def"]:
			main.touch.mode = mode; var up := []; var got := []
			for k: String in main.touch.spots():
				if main.touch.label(k) != "": up.append(k)
				main.touch.let_go(); put(5, main.touch.spots()[k][0], true); for h: Dictionary in main.touch.held.values(): got.append(h.b)
				put(5, main.touch.spots()[k][0], false)
			main.touch.let_go(); out[mode] = up; pressed[mode] = got
		var mates: bool = m[0] == "3v3"; var pass_: bool = mates or m[0] == "practice"          # the practice court has a partner to pass to, but nobody to set a pick against (CR-025)
		ok(out.ball.has("pass") == pass_ and out.ball.has("call") == mates and pressed.ball.has("pass") == pass_ and pressed.ball.has("call") == mates and out.ball.has("shoot") and out.ball.has("skill") and out.def.has("pass") and pressed.def.has("pass"), "every button has a use: " + m[0], str(out))
func _go() -> void:
	SaveGame.path = "user://test_basics_%d.json" % OS.get_process_id(); SaveGame.load_all(); root.size = Vector2i(1280, 720); main = Main.new(); root.add_child(main); for i in 4: await process_frame
	var quick := TEAMS.duplicate(); quick["kind"] = "quick"
	for mode: String in ["practice", "tutorial", "3v3 with the ball", "3v3 team-mate has it", "3v3 defending"]:
		var bad := []; var n := 0
		for id: int in IDS:
			if mode.begins_with("3v3"): start(quick)
			else: main.screens.call(mode); start(main.cfg)
			var s := main.run.sim; var p := s.players[0]
			for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				for two in [false, true]:
					var want := func() -> bool: return p.act == 0 and s.phase == MatchSim.Phase.LIVE and (not mode.begins_with("3v3") or (s.owner == 0 if mode.contains("ball") else (s.owner > 0 and s.owner < 3 if mode.contains("mate") else s.owner >= 3)))
					var left := 4000
					while left > 0 and not want.call(): left -= 1; ticks(1)
					if not want.call(): continue
					p.pos = Vector2(0, 5.5); p.vel = Vector2.ZERO; for o in s.players: if o != p and (o.pos - p.pos).dot(dir) > -0.3 and o.pos.distance_to(p.pos) < 2.2: o.pos = p.pos - dir * 1.6          # put down nose to nose with his own guard he would push against him, which is not the stick
					main.touch.let_go(); var at := Vector2(190, 520); put(id, at, true)
					for k in 5: drag(id, at + dir * 20.0 * (k + 1)); ticks(1)
					var other := id + 1 if id < 2147483647 else 5; if two: put(other, main.touch.spots().sprint[0], true)
					var from := p.pos; var took := 0
					while took < 30 and want.call(): ticks(1); took += 1
					var d := p.pos - from; put(id, at + dir * 100.0, false); if two: put(other, main.touch.spots().sprint[0], false)
					if took < 30: continue                                     # the ball changed hands: says nothing about the stick
					n += 1; if d.dot(dir) < 0.6 or absf(d.dot(dir.orthogonal())) > 0.7: bad.append("finger %d %s%s: %.2f m" % [id, dir, " +sprint" if two else "", d.dot(dir)])
		ok(n >= 24 and bad.is_empty(), "the stick walks the player: " + mode, "%d tries, %d dead %s" % [n, bad.size(), str(bad.slice(0, 3))])
	_alone(quick)
	for x: String in ["", ".bak", ".bak2", ".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("basics: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
