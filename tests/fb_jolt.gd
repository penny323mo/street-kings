extends SceneTree
## CR-086: a body that is hit answers. A real shot at a man 3 m away (blocked by the simulation), slow and hard, and a won tackle as the view hears of it; the same moment with and without it, so that running and turning do not count.
## godot --headless --path game -s ../tests/fb_jolt.gd [-- why]        about 10 s
##   J1 a hard shot (24 m/s) that is blocked bends the chest of the man who stops it by 12 degrees or more along the shot, a slow one (10 m/s, from so near that he cannot bring it under control) by less, but by 4
##   J2 a man who loses the ball in a tackle is thrown forward or aside by 10 degrees or more
##   J3 it is over soon: less than 3 degrees left after 0.6 s; and nothing snaps: 12 degrees from one picture to the next at most
##   J4 the match is the same with it
##   J5 a ball that is only picked off his foot (STEAL, no tackle) throws him as well: 10 degrees; and either way it can be seen from the camera of a match: within the first half second his hands are 0.25 of his height further apart in the picture than without it
##   J6 who has it now: the ring of the new owner opens by 0.15 m or more within 0.2 s and is back after 0.8 s; one who only poked it away has none
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func _state(s: FbSim) -> Array:
	var l := [s.ball.pos, s.ball.vel, s.owner]
	for p in s.players: l.append_array([p.pos, p.vel, p.act])
	return l
## The chest of the man in every picture from the hit on, and the state of the match at the end; empty when nothing was hit.
func _hit(kind: String, speed: float, feels: bool) -> Array:
	var L := Roster.LIST; var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.fixed_alpha = 1.0; r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 7, {"time": 60.0}); var v := FbView.new(); root.add_child(v); v.set_process(false); v.size_ = Vector2(844, 390); v.setup(r); v.halves = false
	if "hits" in v: v.hits = feels
	r.sim.arrange([Vector2(0, 0), Vector2(-9, 5), Vector2(-9, -5), Vector2(3.4, 0), Vector2(11, 6), Vector2(11, -6)], Vector2(0.5, 0), 0); var at := [-1]; var n := 0; var ups: Array = []; var wide := []; var cam_ := FbCamera.basis_of(0.0)
	if "why" in OS.get_cmdline_user_args() and feels: r.happened.connect(func(e: Dictionary) -> void: print("     event %d %s %s" % [r.sim.tick, e.type, str(e.get("id", ""))]))
	r.happened.connect(func(e: Dictionary) -> void: if e.type == "BLOCK" and e.id == 3 and kind == "BLOCK" and at[0] < 0: at[0] = 0)
	while n < 70:
		n += 1; r.tick(); r.hold = 0
		if n == 6 and kind == "BLOCK": r.sim.owner = -1; r.sim.last_touch = 0; r.sim.ball.place(r.sim.players[3].pos - Vector2(2.5 if speed > 20.0 else 0.75, 0)); r.sim.ball.pos.y = 0.8; r.sim.ball.vel = Vector3(speed, 1.0, 0); r.sim.shot = {"by": 0, "tick": r.sim.tick, "on": true, "from": Vector2(0.9, 0), "dir": r.sim.ball.vel}; r.sim.fresh()
		if n == 12 and kind in ["TACKLE", "TAKEN"]: v._event({"type": "TACKLE", "id": 3, "ok": true, "on": 0, "tick": r.sim.tick}); at[0] = 0; if "hits" in v: v.hits = false          # the real tackles that follow do not count
		if n == 12 and kind in ["STEAL", "TAKEN"]: FbDuel._robbed(r.sim, r.sim.players[0], r.sim.players[3]); r.sim.ball.vel = Vector3(5, 0, 3); r.sim.fresh(); at[0] = 0          # it is really gone; the view hears of it with the next tick
		if n == 13 and kind == "STEAL" and "hits" in v: v.hits = false
		v.draw(1.0 / 60.0); if at[0] >= 0 and kind != "BLOCK": var o: Vector3 = v.anims[0].gp[8] - v.anims[0].gp[12]; wide.append(Vector2(o.dot(cam_.x), o.dot(cam_.y)).length() / v.chars[0].height)
		if at[0] >= 0 and ups.size() < 44: ups.append((v.anims[3 if kind == "BLOCK" else 0].g[2] as Quaternion) * Vector3.UP)
	var end := _state(r.sim); v.free(); r.free(); return [ups, end, wide]
## Radius of the ring under the new owner in every picture after a steal; owns: he has the ball, or it is loose.
func _ring(owns: bool) -> Array:
	var L := Roster.LIST; var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.fixed_alpha = 1.0; r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 7, {"time": 60.0}); var v := FbView.new(); root.add_child(v); v.set_process(false); v.size_ = Vector2(844, 390); v.setup(r); v.halves = false
	r.sim.arrange([Vector2(0, 0), Vector2(-9, 5), Vector2(-9, -5), Vector2(1.0, 0), Vector2(11, 6), Vector2(11, -6)], Vector2(0.5, 0), 0); var out := []
	for i in 6: r.tick(); r.hold = 0; v.draw(1.0 / 60.0)
	r.sim.owner = 3 if owns else -1; v._event({"type": "STEAL", "id": 3, "from": 0, "tick": r.sim.tick})
	for i in 54:
		r.sim.owner = 3 if owns else -1; v.draw(1.0 / 60.0); out.append(v.rings[3])          # the match stands, only the picture goes on
	v.free(); r.free(); return out
func _go() -> void:
	var why := "why" in OS.get_cmdline_user_args(); var big := {}; var left := 0.0; var snap := 0.0; var same := true; var open_ := {}
	for row: Array in [["hard", "BLOCK", 24.0], ["slow", "BLOCK", 10.0], ["tackle", "TACKLE", 0.0], ["taken", "TAKEN", 0.0], ["picked", "STEAL", 0.0]]:
		var a := _hit(row[1], row[2], true); var b := _hit(row[1], row[2], false); same = same and a[1] == b[1]; var d := []; for i in mini(a[0].size(), b[0].size()): d.append(rad_to_deg((a[0][i] as Vector3).angle_to(b[0][i])))
		big[row[0]] = d.max() if d.size() else -1.0; if d.size() > 37: left = maxf(left, d.slice(36, 40).max())
		for i in range(1, d.size()): snap = maxf(snap, absf(d[i] - d[i - 1]))
		if row[1] in ["TAKEN", "STEAL"]:
			var w := 0.0; for i in range(3, 30): w = maxf(w, a[2][i] - b[2][i])
			open_[row[0]] = w
		if why: print("     %s: %s" % [row[0], " ".join(d.map(func(x: float) -> String: return "%.0f" % x))])
	ok(big.hard >= 12.0 and big.slow >= 4.0 and big.slow < big.hard * 0.8, "J1 who stops a shot feels it", "hard %.0f degrees, slow %.0f" % [big.hard, big.slow]); ok(big.tackle >= 10.0, "J2 who loses the ball feels it", "%.0f degrees" % big.tackle)
	ok(left < 3.0 and snap <= 12.0, "J3 over soon, no snap", "%.1f degrees left after 0.6 s, %.1f from one picture to the next" % [left, snap]); ok(same, "J4 the match is the same", str(same))
	ok(minf(big.taken, big.picked) >= 10.0 and minf(open_.taken, open_.picked) >= 0.25, "J5 seen from the match camera", "a ball picked off his foot %.0f degrees; hands further apart by %.2f of his height (tackle), %.2f (picked off)" % [big.picked, open_.taken, open_.picked])
	var has := _ring(true); var not_ := _ring(false); ok(has.size() == 54 and has.slice(0, 12).max() >= has[53] + 0.15 and absf(has[53] - 0.46) < 0.01 and not_.max() - not_.min() < 0.01, "J6 who has it now", "ring %.2f m, then %.2f; of one who only poked it away %.2f" % [has.max(), has[53], not_.max()]); print("fb_jolt: %d failed" % bad); quit(1 if bad else 0)
