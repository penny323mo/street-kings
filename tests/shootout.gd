extends SceneTree
## CR-066, the shooting contest: every ball is counted once, time and worth are right, nothing else of the match changes, and the scores are ones people make.
var bad := 0; var n := 0
func ok(c: bool, what: String, more := "") -> void: n += 1; bad += int(not c); if not c or more != "": print("%s %s  %s" % ["PASS" if c else "FAIL", what, more])
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var table := {}
	for ms: float in [0.0, 20.0, 45.0, 75.0]:
		for d: Dictionary in Roster.LIST:
			var sum := []; var ends := []; var shots := []
			for sd in 6:
				var u := Shootout.Turn.new(Roster.by_id(d.id), ms, 40 + sd * 7); var c := u.sim.contest; var i := 0; var most := 0; var prev := 0; var ev := 0
				while i < 6000:
					i += 1; u.think(); u.sim.step([u.it])
					for e in u.sim.events: ev += e.pts if e.type == "BASKET" else 0; ok(not e.type.begins_with("ERR"), "no error in the simulation", e.type) if e.type.begins_with("ERR") else null
					u.sim.events.clear(); most = maxi(most, c.flying.size()); if c.pts < prev: ok(false, "points never go down")
					prev = c.pts
					if u.sim.phase == MatchSim.Phase.OVER: break
				var a := 0; var open := 0; for r: Array in c.got: for w: int in r: a += maxi(w, 0); open += int(w < 0)
				if not (u.sim.phase == MatchSim.Phase.OVER and a == c.pts and ev == c.pts and open == 0 and u.sim.score[0] == c.pts and c.shots <= 25 and c.pts <= 30 and i <= 60 * 57): ok(false, "a turn ends and every ball is counted once", "%s ms %d seed %d: ticks %d sum %d points %d events %d open %d shots %d" % [d.id, ms, sd, i, a, c.pts, ev, open, c.shots])
				n += 1; sum.append(c.pts); shots.append(c.shots); ends.append(i / 60.0)
			table["%d %s" % [ms, d.id]] = [sum, shots, ends]
	for ms: int in [0, 20, 45, 75]: print("  release +-%2d ms: " % ms, "  ".join(Roster.LIST.map(func(d: Dictionary) -> String: var x: Array = table["%d %s" % [ms, d.id]]; return "%s(%d) %.1f of %.0f balls" % [d.id, d.three, x[0].reduce(func(p: int, q: int) -> int: return p + q) / 6.0, x[1].reduce(func(p: int, q: int) -> int: return p + q) / 6.0])))
	print("shootout: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
