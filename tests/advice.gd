extends SceneTree
## CR-087 FS-05: the buttons for the thumbs have pictures, and one of them is lit when it is worth pressing.
## godot --headless --path game -s ../tests/advice.gd
##   G1 every word a button can have in either sport has a picture of its own
##   G2 only a button that is there is lit, in matches of both sports, man 0 seen as the player
##   G3 the light is calm: while the buttons keep their meaning it does not move from one to another more than 40 times a minute (when the ball changes hands every button means something else, so that does not count), it never shines on a button for something it no longer does, and a shot and a defence are lit at some time
##   G4 the light changes nothing: the same match with and without asking
var bad := 0
func ok(c: bool, n: String, s := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
## Every pause of two minutes of play: the roles shown in it, and whether they fit the side that has the ball after it.
func _between(tick: Callable, live: Callable, role: Callable, side: Callable) -> Dictionary:
	var r := {"n": 0, "sides": {}, "odd": []}; var seen := {}
	for i in 60 * 120:
		tick.call()
		if not live.call(): seen[role.call()] = 1
		elif not seen.is_empty():
			var mine: bool = side.call() == 0; r.n += 1; r.sides[mine] = 1; var said := seen.keys(); seen = {}
			if said.size() != 1 or (said[0] in ["ball", "mate"]) != mine: r.odd.append([said, "mine" if mine else "theirs"])
	r.odd = r.odd.slice(0, 6); return r
func _go() -> void:
	var code := FileAccess.get_file_as_string("res://ui/touch_glyph.gd"); var none := []; var words := {}
	for l: Array in TouchControls.LABEL.values(): for w: String in l: words[w] = 1
	for w: String in TouchControls.FINISH.values() + ["euro", "oop", "put", "roll", "pop"]: words[w] = 1
	for l: Array in FbTouch.LABEL.values(): for w: String in l: words[w] = 1
	for w: String in words: if not w in ["", "ult"] and not "\"%s\"" % w in code: none.append(w)
	ok(none.is_empty(), "G1 every word has a picture", "%d words, none for %s" % [words.size(), none])
	var L := Roster.LIST; var sums := []
	for ask: bool in [true, false]:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(L.slice(0, 3), L.slice(3, 6), [3, 3, 3, 3, 3, 3], 77); var m := run.sim; var t := TouchControls.new(); var lit := {}; var gone := []; var flips := 0; var live := 0; var h := 0
		for i in 60 * 80:
			run.tick(); h = hash([h, m.ball.pos])
			if not ask or m.phase != MatchSim.Phase.LIVE: continue
			var me := m.players[0]; t.mode = Main.role(m); t.finish = Moves.finish_kind(m, me, 0.12) if m.owner == 0 and m.cleared and not me.busy() else "shot"; t.look.best = Advice.best(m, me, t); var was := t.look.shown; var of := t.look.of; t.look.step(1.0 / 60.0, TouchControls.NAMES, t.mode); live += 1; flips += int(was != t.look.shown and of == t.mode); lit[t.mode + " " + t.look.shown] = lit.get(t.mode + " " + t.look.shown, 0) + 1
			if t.look.shown != "" and t.label(t.look.shown) == "": gone.append(t.mode + " " + t.look.best)
		sums.append(h); run.free(); t.free(); if not ask: continue
		ok(gone.is_empty(), "G2 basketball: only a button that is there", str(gone.slice(0, 4))); var a := flips * 3600.0 / maxi(live, 1); ok(a <= 40.0 and lit.has("ball shoot") and lit.has("def skill"), "G3 basketball: calm", "%.0f changes a minute; %s" % [a, lit])
	var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 5, {"time": 240.0}); var f := FbTouch.new(); var lit_ := {}; var gone_ := []; var flips_ := 0; var live_ := 0
	for i in 60 * 240:          # in eighty seconds he may never stand where a shot is worth it
		r.tick(); if not r.sim.live(): continue
		f.mode = FbInput.role(r.sim, 0); f.look.best = FbInput.best(r.sim, 0); var was := f.look.shown; var of := f.look.of; f.look.step(1.0 / 60.0, FbTouch.NAMES, f.mode); live_ += 1; flips_ += int(was != f.look.shown and of == f.mode); lit_[f.mode + " " + f.look.shown] = lit_.get(f.mode + " " + f.look.shown, 0) + 1
		if f.look.shown != "" and f.label(f.look.shown) == "": gone_.append(f.mode + " " + f.look.best)
	ok(gone_.is_empty(), "G2 football: only a button that is there", str(gone_.slice(0, 4))); var a_ := flips_ * 3600.0 / maxi(live_, 1); ok(a_ <= 40.0 and lit_.has("ball shoot") and lit_.has("def shoot"), "G3 football: calm", "%.0f changes a minute; %s" % [a_, lit_])
	# between a basket and the next check, a goal and the next kick-off (CR-111): what one will do next, whoever picks the ball up
	var bm := MatchRunner.new(); root.add_child(bm); bm.set_physics_process(false); bm.start(L.slice(0, 3), L.slice(3, 6), [3, 3, 3, 3, 3, 3], 31); bm.sim.human_id = 0; var b_ := _between(func() -> void: bm.tick(), func() -> bool: return bm.sim.phase == MatchSim.Phase.LIVE, func() -> String: return Main.role(bm.sim), func() -> int: return bm.sim.offense)
	ok(b_.n >= 6 and b_.sides.size() == 2 and b_.odd.is_empty(), "G5 basketball: between two plays the buttons say what comes next, and do not change", str(b_)); bm.free()
	var fm := FbRunner.new(); root.add_child(fm); fm.set_physics_process(false); fm.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 5, {"time": 240.0}); var f_ := _between(func() -> void: fm.tick(), func() -> bool: return fm.sim.live(), func() -> String: return FbInput.role(fm.sim, 0), func() -> int: return fm.sim.starts)
	ok(f_.n >= 2 and f_.odd.is_empty(), "G6 football: the same between a goal and the kick-off", str(f_)); fm.free()
	ok(sums[0] == sums[1], "G4 asking changes nothing"); f.free(); r.free(); print("advice: %d failed" % bad); quit(int(bad > 0))
