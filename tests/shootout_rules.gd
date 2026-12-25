extends SceneTree
## CR-066 one rule at a time: the buzzer, the line, the hands, the order of the table, the save file, the buttons.
var bad := 0; var n := 0
func ok(c: bool, what: String, more := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [what, more])
func _init() -> void: _go.call_deferred()
func fresh(seed_ := 5) -> Shootout.Turn: return Shootout.Turn.new(Roster.by_id("mika"), 0.0, seed_)
## Plays until `until` says stop; the computer shooter does the rest.
func play(u: Shootout.Turn, until: Callable, most := 4000) -> int:
	for i in most:
		if until.call(u): return i
		u.think(); u.sim.step([u.it]); u.sim.events.clear()
	return -1
func _go() -> void:
	_buzzer(); _line(); _ball(); _hands(); _side(); _order(); _save(); _buttons(); _early(); await _whole()
	print("shootout_rules: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

## The last ball is in the air when the time runs out: it counts. One still in the hands does not.
func _buzzer() -> void:
	var in_ := 0
	for sd in 6:                               # the same ball with and without the buzzer: it must come to the same end
		var ends := []
		for late in [false, true]:
			var v := fresh(20 + sd); play(v, func(t: Shootout.Turn) -> bool: return t.sim.contest.shots == 7 and t.sim.owner < 0 and t.sim.free_age == 2); var w := v.sim.contest
			if late: w.t = int(Shootout.SECONDS * 60.0) - 1; v.think(); v.sim.step([v.it]); ok(w.stage == Shootout.LAST and w.waiting() >= 1, "the ball is still in the air at the buzzer")
			play(v, func(t: Shootout.Turn) -> bool: return t.sim.contest.got[1][1] != -1, 400); ends.append(w.got[1][1])
			if late: play(v, func(t: Shootout.Turn) -> bool: return t.sim.phase == MatchSim.Phase.OVER, 500); ok(v.sim.phase == MatchSim.Phase.OVER and w.shots == 7, "and then it is over"); ok(w.pts == w.got.reduce(func(a: int, r: Array) -> int: return a + r.reduce(func(b: int, x: int) -> int: return b + x, 0), 0), "the points are those of the balls", str(w.got))
		ok(ends[0] == ends[1], "the buzzer changes nothing for a ball in the air", str(ends)); in_ += int(ends[1] == 1)
	ok(in_ >= 4, "and it counts", "%d of 6" % in_)
	var u := fresh(); play(u, func(t: Shootout.Turn) -> bool: return t.sim.contest.shots == 4 and t.sim.owner == 0 and t.sim.players[0].act == PlayerSim.Act.SHOT and t.sim.players[0].t > 4); var c := u.sim.contest
	c.t = int(Shootout.SECONDS * 60.0) - 1; u.sim.step([u.it]); ok(u.sim.owner < 0, "the ball leaves his hands at the buzzer")
	play(u, func(t: Shootout.Turn) -> bool: return t.sim.phase == MatchSim.Phase.OVER, 500); ok(c.shots == 4 and c.got[0].size() == 4 and u.sim.phase == MatchSim.Phase.OVER, "a ball in the hands does not count", str(c.got))

## From inside the line nothing is worth anything.
func _line() -> void:
	var u := fresh(); var c := u.sim.contest; play(u, func(t: Shootout.Turn) -> bool: return t.sim.owner == 0); var p := u.sim.players[0]; p.pos = Vector2(-3.0, 3.0); p.was = p.pos; var inside := [false]
	for i in 400:
		u.think(); u.sim.step([u.it]); for e in u.sim.events: if e.type == "INSIDE": inside[0] = true
		u.sim.events.clear(); if c.got[0].size() == 1 and c.got[0][0] != -1: break
	ok(inside[0] and c.got[0] == [0] and c.pts == 0, "a shot from inside the line is worth nothing", str(c.got))

## A ball only for one who stands behind the line; a thumb off the stick is taken the last step to the mark.
func _ball() -> void:
	for k in 5:
		var u := fresh(); var c := u.sim.contest; play(u, func(t: Shootout.Turn) -> bool: return t.sim.contest.stage == Shootout.GO); var p := u.sim.players[0]; for j in 5: c.left[j] = 5 if j == k else 0
		p.pos = Shootout.SPOTS[k] * 0.86; p.was = p.pos; var it := Intent.new(); it.move = -p.pos.normalized() * 0.13; var none := true
		for i in 20: u.sim.step([it]); u.sim.events.clear(); none = none and u.sim.owner != 0
		ok(none and Court.beyond_arc(p.pos) < Shootout.CLEAR, "no ball inside the line, rack %d" % k, "%.2f m" % Court.beyond_arc(p.pos)); it.move = Vector2.ZERO; var at := -1
		for i in 90: u.sim.step([it]); u.sim.events.clear(); if u.sim.owner == 0: at = i; break
		ok(at >= 0 and Court.beyond_arc(p.pos) >= Shootout.CLEAR, "and one as soon as he has stepped back, rack %d" % k, "%d ticks" % at)

## Nothing but running and shooting, and nothing at all before the start.
func _hands() -> void:
	var u := fresh(); var c := u.sim.contest; var it := Intent.new(); it.shoot = true; it.pass_ball = true; it.ult = true; it.skill = 1; it.move = Vector2(1, 0)
	var at := u.sim.players[0].pos; for i in 100: u.sim.step([it]); u.sim.events.clear()
	ok(c.stage == Shootout.READY and u.sim.players[0].pos.distance_to(at) < 0.15 and u.sim.owner < 0, "he waits for the start"); c.hold = true; for i in 400: u.sim.step([it]); u.sim.events.clear()
	ok(c.stage == Shootout.READY and c.t <= Shootout.WAIT - 60, "the count waits for the others"); c.hold = false; var acts := {}
	for i in 600: u.sim.step([it]); u.sim.events.clear(); acts[u.sim.players[0].act] = true
	ok(not acts.has(PlayerSim.Act.PASS) and not acts.has(PlayerSim.Act.REBOUND) and not acts.has(PlayerSim.Act.STEAL), "no pass, no jump for a rebound, no steal", str(acts.keys()))

## A rack is a thing: nobody stands in it.
func _side() -> void:
	var u := fresh(); var least := 9.0
	for i in 4000:
		u.think(); u.sim.step([u.it]); u.sim.events.clear(); var p := u.sim.players[0].pos
		for k in 5: var a := Shootout.RACKS[k] - Shootout.ALONG[k] * Shootout.LONG * 0.5; least = minf(least, p.distance_to(a + Shootout.ALONG[k] * clampf((p - a).dot(Shootout.ALONG[k]), 0.0, Shootout.LONG)))
		if u.sim.phase == MatchSim.Phase.OVER: break
	ok(least > 0.49, "nobody walks through a rack", "%.2f m" % least)
	for k in 5: ok(Court.beyond_arc(Shootout.SPOTS[k]) > 0.1 and Court.in_bounds(Shootout.SPOTS[k], 0.2), "mark %d is behind the arc and on the court" % k, str(Court.beyond_arc(Shootout.SPOTS[k])))

func _order() -> void:
	var f := ShootField.new("lok", 1, 3); ok(f.ids.size() == 3 and not "lok" in f.ids and f.ids[0] == "mika", "three others, the best shooter among them", str(f.ids)); var k := 0
	while not f.done() and k < 5000: f.work(50.0); k += 1
	ok(f.done() and f.table().size() == 3, "they finish"); var top := f.best(); var t := f.table(); ok(t[0].pts == top and t[1].pts <= t[0].pts and t[2].pts <= t[1].pts, "the best comes first")
	var g := ShootField.golds(t[0].got); var none := [[1, 1, 1, 1, 0], [0, 0, 0, 0, 0], [], [], []]; var all := [[1, 1, 1, 1, 2], [0, 0, 0, 0, 2], [0, 0, 0, 0, 2], [0, 0, 0, 0, 2], [0, 0, 0, 0, 2]]; ok(ShootField.golds(all) == 5 and ShootField.golds(none) == 0, "gold balls are counted")
	f.mine = {"pts": top + 1, "got": none}; ok(f.rank() == 1, "more points win"); f.mine = {"pts": top, "got": all}; ok(f.rank() == 1, "level on points: more gold balls, or the player")
	f.mine = {"pts": top, "got": none}; ok((f.rank() > 1) == (g > 0), "level on points with fewer gold balls does not win", "%d %d" % [f.rank(), g])

func _save() -> void:
	var z := SaveGame.merge(SaveGame.DEFAULTS, {"last": {"me": "bao"}}); ok(z.shoot == SaveGame.DEFAULTS.shoot, "an old save starts at nothing")
	var b := SaveGame.DEFAULTS.duplicate(true); b.shoot = {"best": 99, "wins": -4, "played": 7, "level": 12}; b = SaveGame.legal(b); ok(b.shoot.best == 0 and b.shoot.wins == 0 and b.shoot.played == 7 and b.shoot.level == 1, "bad values become the default, good ones stay", str(b.shoot))

func _buttons() -> void:
	var t := TouchControls.new(); t.bare = true
	for m: String in ["ball", "loose", "mate", "def"]:
		t.mode = m; var on := TouchControls.NAMES.filter(func(k: String) -> bool: return t.label(k) != ""); ok(on == ["shoot", "sprint"] and t.label("shoot") == "shoot", "two buttons in " + m, str(on))
	t.free()

## The button held before the ball has come: the shot starts with the ball.
func _early() -> void:
	var u := fresh(); var c := u.sim.contest; play(u, func(t: Shootout.Turn) -> bool: return t.sim.contest.shots == 1); var it := Intent.new(); it.shoot = true; var got := false
	for i in 90: u.sim.step([it]); u.sim.events.clear(); if u.sim.owner == 0 and u.sim.players[0].act == PlayerSim.Act.SHOT: got = true; break
	ok(got and u.sim.owner == 0 and c.left[0] == 3, "a button held early starts the next shot", "act %d" % u.sim.players[0].act)

## From the menu to the table and once more. The records of the matches do not move.
func _press(S: Control, t: String) -> bool:
	for b: Node in S.box.get_children(): if b is SlantButton and b.label == t: b.pressed.emit(); return true
	return false
func _wait(k := 3) -> void: for _i in k: await process_frame
func _whole() -> void:
	SaveGame.path = "user://shootout_test.json"; DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path)); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.last.me = "mika"; var main := Main.new(); root.add_child(main); await _wait(6); var S := main.screens
	S.go("menu"); await _wait(); ok(_press(S, Tx.s("menu.shoot")), "the menu has a button for it"); await _wait(); ok(S.current == "shoot", "and it opens", S.current); var totals := str(SaveGame.data.totals)
	ok(_press(S, Tx.s("shoot.start")), "start"); await _wait(); var run := main.run; ok(main.cfg.kind == "shootout" and run.sim.contest != null and run.sim.players.size() == 1, "a contest begins"); run.set_physics_process(false)
	var late := false; for i in 150: run.tick()
	if not main.cfg.field.done(): late = run.sim.contest.stage == Shootout.READY
	else: late = true
	ok(late, "nobody starts before the others have finished"); var k := 0
	while not main.cfg.field.done() and k < 3000: k += 1; await process_frame
	var u := fresh(); u.sim = run.sim; u.ms = 0.0; run.human_input = func(it: Intent) -> void: u.it = it; u.think()
	for i in 4000: run.tick(); if run.sim.phase == MatchSim.Phase.OVER: break
	var pts: int = run.sim.contest.pts; ok(pts > 10, "a good shooter scores", str(pts)); var t0 := Time.get_ticks_msec()
	while S.current != "shoot_end" and Time.get_ticks_msec() - t0 < 20000: await process_frame
	ok(S.current == "shoot_end" and S.ctx.pts == pts and S.ctx.table.size() == 4, "the table comes", S.current); ok(SaveGame.data.shoot.best == pts and SaveGame.data.shoot.played == 1 and SaveGame.data.shoot.wins == int(S.ctx.rank == 1), "the best score is kept", str(SaveGame.data.shoot)); ok(str(SaveGame.data.totals) == totals, "the totals of the matches have not moved")
	SaveGame.load_all(); ok(int(SaveGame.data.shoot.best) == pts, "also after a restart"); var f: ShootField = main.cfg.field; var need := f.best(); ok(_press(S, Tx.s("shoot.again")), "once more"); await _wait()
	ok(S.current == "none" and main.cfg.field == f and f.best() == need and f.mine.is_empty() and main.run.sim.contest.shots == 0, "against the same scores"); main.pause(); await _wait(); main.leave(); await _wait(); ok(S.current == "menu" and main.demo, "and out again", S.current)
	S.go("shoot"); await _wait(); S.back(); ok(S.current == "menu", "Back", S.current); main.queue_free(); await _wait(); DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))
