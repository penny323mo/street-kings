extends SceneTree
## What a body can do between the take-off and the landing (CR-044). godot --headless --path game -s ../tests/airborne.gd [-- seed]
## F1 nothing pushes back in the air: a turn that is not there at the take-off cannot be started there. Finishes that are thrown as a spin (spin, spin360, reverse) are left out: their turn begins on the floor.
## F2 so a blocker comes down about as he went up; his head follows the ball. F3 a rebound is kept at the chin, not at the waist. F4 nobody lands on his knees.
const STARTS := 9.0                         # rad/s2: what swinging arms and legs can do
const OVER := 0.35                         # m beside his head: a ball straight above him has no side, its bearing turns over within a few ticks
const KNEE := 0.17                          # of his height
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func at(l: Array, q: float) -> float: l.sort(); return l[mini(int(l.size() * q), l.size() - 1)] if l.size() else -1.0
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a_ := OS.get_cmdline_user_args(); var from := int(a_[0]) if a_.size() else 1; var L := Roster.LIST; var air := 0; var fast := 0; var worst := 0.0; var turned := {}; var chin := []; var knee := []; var low := 0; var feet := 0; var look := []; var saw := 0; var lost := 0
	for s in 5:
		var l := L.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s + from]) < hash([y.id, s + from]))
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 900 + s + from); run.fixed_alpha = 1.0; var v := MatchView.new(); root.add_child(v); v.setup(run); v.halves = false; v.set_process(false); var on := {}; var last := {}; var rate := {}
		for i in 6000:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); v._process(1.0 / 60.0); var m := run.sim
			for p in m.players:
				var r := wrapf(p.face - float(last.get(p.id, p.face)), -PI, PI) * 60.0; last[p.id] = p.face; var thrown: bool = p.info.get("st", "") in ["spin", "spin360", "reverse"]
				if p.air:
					if not on.has(p.id): on[p.id] = {"act": p.act, "sum": 0.0, "n": 0, "thrown": false, "reb": false}
					var o: Dictionary = on[p.id]; o.n += 1; o.sum += r / 60.0; o.thrown = o.thrown or thrown
					if o.n > 2 and not o.thrown: var da := absf(r - float(rate[p.id])) * 60.0; air += 1; fast += int(da > STARTS); worst = maxf(worst, da)
					if p.act == PlayerSim.Act.REBOUND and m.owner == p.id and m.hold_blend == 0: chin.append((m.ball.pos.y - p.y) / p.data.height)
					if p.act == PlayerSim.Act.BLOCK and o.n > 12:
						var to := m.ball.pos - v.anims[p.id].gp[4]; var side := absf(rad_to_deg(wrapf(atan2(to.x, to.z) - p.face, -PI, PI)))
						if side > 40.0 and side < 120.0 and Vector2(to.x, to.z).length() > OVER: saw += 1; var h: Vector3 = v.anims[p.id].g[4] * Vector3(0, 0, 1); lost += int(absf(rad_to_deg(wrapf(atan2(h.x, h.z) - atan2(to.x, to.z), -PI, PI))) > 60.0)
				elif on.has(p.id):
					var o: Dictionary = on[p.id]; on.erase(p.id); if not o.thrown: var k: String = PlayerSim.Act.keys()[o.act]; if not turned.has(k): turned[k] = []
					if not o.thrown: turned[PlayerSim.Act.keys()[o.act]].append(rad_to_deg(absf(o.sum)))
				rate[p.id] = r
				if p.act == PlayerSim.Act.LAND: var g: Array = v.anims[p.id].gp; feet += 1; var kh := minf(g[14].y, g[17].y) / float(p.data.height); knee.append(kh); low += int(kh < KNEE)
		v.free(); run.free()
	ok(100.0 * fast / maxi(air, 1) <= 1.0, "F1 no turn is started in the air", "%.2f %% of %d ticks change faster than %.0f rad/s2, worst %.0f" % [100.0 * fast / maxi(air, 1), air, STARTS, worst])
	var t := []; for k: String in turned: t.append("%s %.0f, %.0f of %d" % [k.to_lower(), at(turned[k], 0.5), at(turned[k], 0.9), turned[k].size()])
	ok(at(turned.get("BLOCK", [0.0]), 0.5) <= 45.0 and at(turned.get("BLOCK", [0.0]), 0.9) <= 90.0 and at(turned.get("REBOUND", [0.0]), 0.9) <= 100.0, "F2 he comes down about as he went up", "degrees turned, median and p90: " + "; ".join(t))
	ok(100.0 * lost / maxi(saw, 1) <= 10.0, "F2 the head follows the ball", "looks elsewhere in %.0f %% of %d ticks with the ball beside him" % [100.0 * lost / maxi(saw, 1), saw])
	ok(at(chin, 0.1) >= 0.70 and at(chin, 0.9) <= 0.95 or chin.size() < 50, "F3 a rebound is kept at the chin", "%.2f to %.2f of his height, %d ticks" % [at(chin, 0.1), at(chin, 0.9), chin.size()])
	ok(100.0 * low / maxi(feet, 1) <= 0.5, "F4 nobody lands on his knees", "knee under %.2f of his height in %.1f %% of %d ticks, lowest %.2f" % [KNEE, 100.0 * low / maxi(feet, 1), feet, at(knee, 0.0)])
	print("airborne: %d failed" % bad); quit(int(bad > 0))
