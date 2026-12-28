extends SceneTree
## The looks of the signature moves (FB-CAM-01): everybody has one of his own, it ends with the move, and with the effects off nothing of it is there. The ult is forced here; whether the simulation starts one is not looked at.
## godot --headless --path game -s ../tests/fb_anim_ults.gd
var bad := 0
func ok(c: bool, name_: String, what: String) -> void:
	print("%s %s  %s" % ["PASS" if c else "FAIL", name_, what]); if not c: bad += 1
func _initialize() -> void: _go.call_deferred()
func _match(seed_: int, on: bool) -> Array:
	var L := Roster.LIST; var run: Node = load("res://fb/app/fb_runner.gd").new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], seed_, {})
	var v := FbView.new(); root.add_child(v); v.set_process(false); v.size_ = Vector2(844, 390); v.setup(run); v.fx.on = on; return [run, v]
func _alive(v: FbView) -> int: return v.ults.ghosts.pool.filter(func(g: Dictionary) -> bool: return g.n.visible).size()
class Spy extends Pop:          # without a screen the pieces cannot be read back: it notes when they are born
	var held: Array[float] = []
	func hold(at: Vector3, half: Vector3, w: float, c: Color, life: float) -> void: held.append(now); super(at, half, w, c, life)
func _new(s: Spy) -> int: return s.held.filter(func(b: float) -> bool: return absf(b - s.now) < 0.0005).size()          # pieces held for this picture that are born in it
func _rim(v: FbView, i: int) -> Color: return v.chars[i].body_mat.get_shader_parameter("rim_col")
func _go() -> void:
	var kinds := {}; var missing := []; var stays := []; var most := 0; var other := 0; var marks_ := 0; var drew := {}
	for d: Dictionary in Roster.LIST: var k: String = FbRoster.by_id(d.id).fb.ult; kinds[k] = d.id; if not FbUlts.COL.has(k) or not FbUlts.SECOND.has(k): missing.append(k)
	ok(missing.is_empty() and kinds.size() == Roster.LIST.size(), "U1 one for everybody", "%d players, %d kinds, without a look: %s" % [Roster.LIST.size(), kinds.size(), str(missing)])
	for i in 6:
		var m := _match(5, true); var run: Node = m[0]; var v: FbView = m[1]; var p: FbPlayer = run.sim.players[i]; var k: String = p.data.fb.ult
		for t in 200: run.tick(); v.draw(1.0 / 60.0); run.hold = 0
		var base := _rim(v, i); p.ult = 180; run.happened.emit({"type": "ULT", "id": i, "tick": run.sim.tick, "kind": k}); var changed := false
		while p.ult > 0:
			run.tick(); v.draw(1.0 / 60.0); run.hold = 0; changed = changed or _rim(v, i).is_equal_approx(Fx.tint(FbUlts.COL[k], p.team == 0)); marks_ = maxi(marks_, v.marks.n)
			if k == "phantom": most = maxi(most, _alive(v))
			else: other = maxi(other, _alive(v))
		drew[k] = changed
		for t in 60: run.tick(); v.draw(1.0 / 60.0); run.hold = 0
		if not _rim(v, i).is_equal_approx(base) or _alive(v) > 0: stays.append(k)
		v.free(); run.free()
	ok(drew.values().all(func(x: bool) -> bool: return x) and drew.size() == 6, "U2 his edges shine in its colour, those of a rival in red (CR-197)", str(drew))
	ok(stays.is_empty(), "U3 a second after the end nothing is left", str(stays))
	ok(most >= 2 and most <= 6 and other == 0, "U4 images only behind the phantom, and few", "at most %d at a time, others %d" % [most, other])
	ok(marks_ > 0 and marks_ < FbMarks.N, "U5 room for the rings on the floor", "%d of %d" % [marks_, FbMarks.N])
	var old := {}
	for i in 6:          # wings, plates and half moons are placed anew for every picture
		var m := _match(5, true); var run: Node = m[0]; var v: FbView = m[1]; var p: FbPlayer = run.sim.players[i]; var k: String = p.data.fb.ult
		if k in ["iron", "sky", "bend"]:
			var spy := Spy.new(); v.fx.add_child(spy); v.fx.pop = spy
			for t in 60: run.tick(); v.draw(1.0 / 60.0); run.hold = 0
			p.ult = 200; var least := 99
			for t in 40: run.tick(); run.hold = 2 if t % 4 == 3 else 0; spy.held.clear(); v.draw(1.0 / 60.0); least = mini(least, _new(spy)); run.hold = 0
			old[k] = least
		v.free(); run.free()
	ok(old.size() == 3 and old.values().min() >= 5, "U7 what is held for one picture is new in it, also when the match stands still for a hit", "fewest pieces %s" % str(old))
	var q := _match(5, false); var r: Node = q[0]; var w: FbView = q[1]; r.sim.players[0].ult = 120; r.happened.emit({"type": "ULT", "id": 0, "tick": 0, "kind": "phantom"}); var seen := 0
	for t in 300: r.tick(); w.draw(1.0 / 60.0); r.hold = 0; seen = maxi(seen, _alive(w))
	ok(seen == 0 and w.ults.shot == "", "U6 effects off: none", "%d images" % seen); print("fb_anim_ults: %d failed" % bad); quit(1 if bad else 0)
