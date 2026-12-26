extends SceneTree
## What the arms do once the ball has left (CR-045). godot --headless --path game -s ../tests/arms.gd [-- seed]
## A1 the wrist of a shooter goes through the ball: his hand ends up level or lower (a wrist folds about 80 degrees, his forearm stands at about 70). A2 the guide hand comes off and lower. A3 a man who comes down without the ball, which has been out of his reach for a sixth of a second, brings his arms down before his feet touch the floor. A4 and no arm is still up a third of a second after a landing.
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func at(l: Array, q: float) -> float: l.sort(); return l[mini(int(l.size() * q), l.size() - 1)] if l.size() else -1.0
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a_ := OS.get_cmdline_user_args(); var from := int(a_[0]) if a_.size() else 1; var L := Roster.LIST; var wrist := []; var guide := []; var arm := []; var down := {}; var late := []; var cur := {}; var since := {}; var gone := {}
	for s in 5:
		var l := L.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s + from]) < hash([y.id, s + from]))
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 1700 + s + from); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false); cur.clear(); since.clear(); gone.clear()
		for i in 6000:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); v._process(1.0 / 60.0); var m := run.sim
			for p in m.players:
				var an: Animator = v.anims[p.id]; var h: float = p.data.height; var lh: float = (an.gp[8].y - p.y) / h; var rh: float = (an.gp[12].y - p.y) / h; var far := m.owner != p.id and m.ball.pos.distance_to(Vector3(p.pos.x, p.y + p.reach, p.pos.y)) > 1.5
				gone[p.id] = gone.get(p.id, 0) + 1 if far else 0          # ticks since the ball went out of his reach: nobody reacts at once
				if p.act == PlayerSim.Act.SHOT and p.info.get("done", false) and p.air:
					var c: Dictionary = cur.get(p.id, {}); if c.is_empty(): c = {"low": 90.0, "gap": 0.0, "top": 0.0, "n": 0}; cur[p.id] = c
					var fd: Vector3 = -(an.g[12] * Vector3.RIGHT); c.n += 1; c.low = minf(c.low, rad_to_deg(asin(clampf(fd.y, -1.0, 1.0)))); c.gap = maxf(c.gap, (rh - lh) * h); c.top = maxf(c.top, rh)
				elif cur.has(p.id):
					var c: Dictionary = cur[p.id]; cur.erase(p.id); if c.n >= 10: wrist.append(c.low); guide.append(c.gap); arm.append(c.top)
				if p.air and p.vy < 0.0 and p.act in [PlayerSim.Act.BLOCK, PlayerSim.Act.REBOUND] and gone[p.id] >= 10 and p.y / -p.vy < 0.09:
					var k: String = PlayerSim.Act.keys()[p.act]; if not down.has(k): down[k] = []
					down[k].append(maxf(lh, rh))
				if p.air: since[p.id] = 0
				else: since[p.id] = since.get(p.id, 99) + 1
				if since[p.id] == 20 and far and p.act in [PlayerSim.Act.NONE, PlayerSim.Act.LAND] and not p.hands_up and p.calling == 0: late.append(maxf(lh, rh))
		v.free(); run.free()
	ok(wrist.size() > 10 and at(wrist, 0.5) <= 0.0 and at(wrist, 0.9) <= 15.0, "A1 the wrist goes through the ball", "the hand at its lowest %.0f degrees above level (median), %.0f (p90) of %d shots; hand up to %.2f of his height" % [at(wrist, 0.5), at(wrist, 0.9), wrist.size(), at(arm, 0.5)])
	ok(guide.size() > 10 and at(guide, 0.5) >= 0.30 and at(guide, 0.1) >= 0.20, "A2 the guide hand comes off", "%.2f m lower (median), %.2f (p10)" % [at(guide, 0.5), at(guide, 0.1)])
	for k: String in ["BLOCK", "REBOUND"]: var d: Array = down.get(k, []); var up := d.filter(func(x: float) -> bool: return x > 1.02).size(); ok(d.size() > 10 and up <= 0.15 * d.size(), "A3 the arms come down with him, " + k.to_lower(), "a hand over his head in %d of the last %d ticks, median %.2f of his height" % [up, d.size(), at(d, 0.5)])
	ok(late.size() > 10 and at(late, 0.9) <= 0.95, "A4 no arm is still up after a landing", "%.2f of his height (median), %.2f (p90) of %d" % [at(late, 0.5), at(late, 0.9), late.size()])
	print("arms: %d failed" % bad); quit(int(bad > 0))
