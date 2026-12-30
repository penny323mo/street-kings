extends SceneTree
## Basketball skill training (CR-239). godot --headless --path game -s ../tests/bb_drill.gd ; exit 1 on failure.
## D1 everybody in place, who shoots does shoot, and the board exercise is a miss. D2 it ends by itself, or never when it goes on and on. D3 the reasons. D4 stars, points and what a file may say. D5 through the menus. D6 standing still brings no star, pressing at the right moment does (SIMULATED).
var main: Main
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what, "  ", more)
func frames(k := 3) -> void: for i in k: await process_frame
func _initialize() -> void: Versus.off = true; SaveGame.path = "user://test_bb_drill%s.json" % "".join(OS.get_cmdline_user_args()); _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
## how: "idle"; "right": presses the keys a player would, through the real input, at the right moment; "early": as soon as the try begins
func play(id: String, how: String, seed_: int, endless := false, most := 60 * 150) -> Dictionary:
	seed(seed_); var c := BbDrill.cfg(id, Roster.LIST[seed_ % 6].id, "macau"); var r := MatchRunner.new(); root.add_child(r); r.set_physics_process(false); var o := RuleSet.opts(c.rules); o.human = 0; o.ease = HoopEase.of(BbDrill.LEVEL)
	r.start(c.home.map(Roster.by_id), c.away.map(Roster.by_id), [1, 1, 1, 1], seed_, o); var d := BbDrill.new(); d.endless = endless; d.begin(r, id, seed_); var m := r.sim; var f := m.n
	var inp := PlayerInput.new(); var f_ := [0]; var rim := [-99]; inp.enabled = true; inp.clock = func() -> int: return f_[0] * 16667
	var out := {"why": {}, "shots": 0, "in": 0, "pumps": 0, "places": true, "told": []}; r.happened.connect(func(e: Dictionary) -> void:
		if e.type == "SHOT" and e.who == f: out.shots += 1
		if e.type == "BASKET": out.in += 1
		if e.type == "RIM" and f_[0] - rim[0] > 60: rim[0] = f_[0]
		if e.type == "SHOT" and e.who == f and d.wait > 0 and d.wait < BbDrill.GAP - 20: out.after = int(out.get("after", 0)) + 1
		if e.type == "PUMP": out.pumps += 1)
	d.judged.connect(func(_g: bool, _w: String) -> void: if id == "board" and d.told != "": ok(d._far < 5.0, "D2 the distance is of this jump", "%.1f m" % d._far))
	d.judged.connect(func(_g: bool, w: String) -> void: out.why[w] = int(out.why.get(w, 0)) + 1; out.told.append(d.told))
	r.human_input = func(it: Intent) -> void:
		var h := m.players[f]; var me := m.players[0]
		if how == "early": it.shoot = d.t in range(2, 6)
		if how != "right" or d.wait > 0: return
		f_[0] += 1; inp.me = me; inp.sim = m; inp.man = h if m.owner == f else null; inp.on_ball = m.owner == f; inp.has_ball = m.owner == 0; inp.coming = false; inp.land = r.ai.land
		var keys := {}; if id != "board": keys["guard"] = m.owner == f
		if id == "board": keys["shoot"] = m.owner < 0 and m.bstate == MatchSim.B.REBOUND and f_[0] - rim[0] in range(12, 18)          # a fifth of a second after the iron
		if id == "block" and m.owner == f and h.act in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP] and not h.info.get("wait", false): keys["shoot"] = h.t in range(9, 16); keys["guard"] = false
		press(keys); inp.fill(it)
	var t := 0
	while not d.over and t < most:
		r.tick(); t += 1
		if d.t == 1: out.places = out.places and m.owner == f and m.phase == MatchSim.Phase.LIVE and m.players.all(func(p: PlayerSim) -> bool: return Court.in_bounds(p.pos) and not p.air)
	ok(int(out.get("after", 0)) == 0, "D2 nobody plays on when it is decided", "%s %s %d" % [id, how, int(out.get("after", 0))])
	press({}); inp.free(); out.d = d; out.t = t; r.before_tick = Callable(); r.after_think = Callable(); r.free(); return out
func press(keys: Dictionary) -> void:
	for w: String in ["guard", "shoot"]:
		var k: int = PlayerInput.binds[w][0]; var on: bool = keys.get(w, false); if Input.is_physical_key_pressed(k) == on: continue
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e)
	Input.flush_buffered_events()
func _go() -> void:
	var only := OS.get_cmdline_user_args()          # the name of one exercise, or "rest": the parts can run side by side
	for k: Dictionary in BbDrill.LIST:
		if not only.is_empty() and not k.id in only: continue
		var sum := {}; for how: String in ["idle", "right", "early"]:
			if k.id == "stop" and how == "early": continue
			var s := 0; var why := {}; var x := {"shots": 0, "in": 0, "pumps": 0}; var secs := 0.0
			for q in 3:
				var o := play(k.id, how, 40 + q * 7); var d: BbDrill = o.d; s += d.score; secs += o.t / 180.0; ok(o.places, "D1 %s in place" % k.id); ok(d.over and d.marks.size() == k.tries, "D2 %s %s ends" % [k.id, how], "%d marks after %d s" % [d.marks.size(), o.t / 60])
				for w: String in o.why: why[w] = int(why.get(w, 0)) + int(o.why[w])
				for z: String in x: x[z] += o[z]
				ok(k.id != "block" or o.shots > 0 and o.pumps >= 3, "D1 he shoots and he fakes", "%d %d" % [o.shots, o.pumps]); ok(k.id != "board" or o.in <= 1, "D1 they miss", "%d of %d went in" % [o.in, o.shots])
			sum[how] = s / 3.0; print("  %-6s %-6s %.1f of %d, %.0f s, %s, %s" % [k.id, how, s / 3.0, k.tries, secs, why, x])
		ok(BbDrill.stars(k.id, int(sum.idle)) == 0, "D6 %s: standing still brings no star" % k.id, str(sum)); ok(sum.right >= k.stars[0] and sum.right > sum.idle, "D6 %s: at the right moment it works" % k.id, str(sum))
		for id: String in [k.id]: ok(["idle"].all(func(_h: String) -> bool: return Tx.TABLE.has("tr_d." + id)), "D3 words " + id)
	if not only.is_empty() and not "rest" in only: print("bb_drill: %d checks, %d failed" % [n, bad]); _wipe(); quit(1 if bad else 0); return
	var e := play("block", "early", 3); ok(e.why.keys().any(func(w: String) -> bool: return w in ["early", "fake"]) and e.told.any(func(s: String) -> bool: return s != ""), "D3 too early is called early, with numbers", str(e.why)); ok(play("block", "idle", 3).why.keys() == ["none"], "D3 no jump is called that")
	var on := play("block", "idle", 5, true, 60 * 70); ok(not on.d.over and on.d.marks.size() > 9, "D2 non-stop goes on", str(on.d.marks.size()))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var r1 := BbDrill.settle("board", 4, "lok"); var r2 := BbDrill.settle("board", 3, "lok"); ok(r1.points == 2 and r1.record and r2.points == 0 and r2.best == 4 and Career.sheet("lok").earned == 2 and SaveGame.data.totals.games == 0, "D4 stars, points, no record of matches", "%s %s" % [r1, r2])
	SaveGame.data.drill = {"board": 99, "nothing": 3, "block": 5}; ok(SaveGame.legal(SaveGame.data.duplicate(true)).drill == {"block": 5}, "D4 what a file may say"); await _menus()
	print("bb_drill: %d checks, %d failed" % [n, bad]); _wipe(); quit(1 if bad else 0)
func _menus() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main = Main.new(); root.add_child(main); await frames()
	for l: String in Tx.LANGS:
		SaveGame.data.settings.lang = l; main.apply_settings(); main.screens.go("train"); await frames(); var tiles := main.screens.box.get_children().filter(func(c: Node) -> bool: return c is DrillTile and not c.is_queued_for_deletion()); ok(tiles.size() == 4 and tiles.all(func(b: DrillTile) -> bool: return b.fits()), "D5 four tiles, their words have room (%s)" % l, str(tiles.map(func(b: DrillTile) -> String: return "%s %s" % [b.plan, b.fits()])))
	for on: bool in [true, false]:
		main.start_match(BbDrill.cfg("block", "lok", "macau", on)); await frames(); ok(main.drill != null and main.drill.endless == on and main.hud.drill == main.drill and main.tape != null, "D5 it begins"); main.pause(); await frames(); ok(main.screens.current == "pause", "D5 it can be left"); main.resume(); await frames()
	ok(main.hud.pops.is_empty(), "D5 the rules are not read out", str(main.hud.pops))
	main.drill.score = 4; main.drill.over = true; await frames(6); ok(main.screens.current == "train_done" and SaveGame.data.drill.get("block", 0) == 4, "D5 the page at the end", "%s %s" % [main.screens.current, SaveGame.data.drill]); main.to_menu(); await frames(); ok(main.drill == null, "D5 and back")
