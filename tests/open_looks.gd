extends SceneTree
## CR-023: a man who shoots the moment he catches it must sometimes be free. Every pass caught outside 4.6 m is shot at once with perfect timing, as a good player would.
## Free: contested by less than 0.25 when the ball leaves the hand. godot --headless --path game -s ../tests/open_looks.gd -- level(0-4) [matches=40] [seed=900]; exit 1 below NEED.
const NEED := [25.0, 22.0, 15.0, 6.0, 0.0]          # per cent, L1 to L5; beginners leave more room than champions, L5 is measured only
func near(m: MatchSim, p: PlayerSim) -> float:
	var b := 99.0
	for o in m.opp_team(p.team): b = minf(b, o.pos.distance_to(p.pos))
	return b
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var lv := int(a[0]); var n := int(a[1]) if a.size() > 1 else 40; var sd := int(a[2]) if a.size() > 2 else 900; var R := []
	for g in n:
		var ids := range(6); var r := RandomNumberGenerator.new(); r.seed = sd + g
		for i in range(5, 0, -1): var j := r.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
		var L := ids.map(func(i: int) -> Dictionary: return Roster.LIST[i])
		var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(L.slice(0, 3), L.slice(3, 6), 400 + g); ai.setup(m, [lv, lv, lv, lv, lv, lv], 500 + g)
		var its := []; for i in 6: its.append(Intent.new())
		var pas := {}; var sh := {}; var pend := {}
		while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
			ai.think(m, its)
			if not sh.is_empty():
				var p: PlayerSim = m.players[sh.id]; var it: Intent = its[sh.id]
				if m.owner != p.id or m.tick - sh.t > 90 or m.phase != MatchSim.Phase.LIVE: sh = {}
				else:
					it.clear(); it.shoot = true
					if p.act == PlayerSim.Act.SHOT and p.t + 1 >= int(Moves.ideal(p)): it.shoot = false; it.sub_ms = 0.0
			m.step(its)
			for e in m.events:
				if e.type == "SHOT" and not sh.is_empty() and e.who == sh.id: sh["c"] = e.c; sh["rel"] = m.tick - sh.t; sh["dr"] = near(m, m.players[sh.id]); sh["tc"] = e.tc; sh["pts"] = e.pts; pend = sh; sh = {}
				if e.type == "BASKET" and not pend.is_empty(): pend["in"] = true
			m.events.clear()
			if m.passing.has("to") and pas.get("tick", -1) != m.passing.tick: pas = {"tick": m.passing.tick, "to": m.passing.to, "T": m.passing.T, "dt": near(m, m.players[m.passing.to]), "by": m.passing.by}
			if not pas.is_empty() and m.owner == pas.to and m.phase == MatchSim.Phase.LIVE and m.cleared:
				var p: PlayerSim = m.players[pas.to]
				if p.pos.length() > 4.6: sh = {"id": p.id, "t": m.tick, "dt": pas.dt, "dc": near(m, p), "fl": m.tick - pas.tick, "d": p.pos.length()}
				pas = {}
			if not pend.is_empty() and (m.shot.is_empty() or m.owner >= 0 or m.phase != MatchSim.Phase.LIVE): R.append(pend); pend = {}
	var q := func(k: String) -> String:
		var v := R.map(func(x): return float(x[k])); v.sort(); return "%s %.2f/%.2f/%.2f" % [k, v[int(v.size() * .25)], v[v.size() / 2], v[int(v.size() * .75)]]
	var free := 100.0 * R.filter(func(x): return x.c < .25).size() / maxi(R.size(), 1); var ok: bool = R.size() >= 100 and free >= NEED[lv]
	print("%s open looks L%d: %.0f %% free (need %.0f) of %d; quartiles: %s at the throw, %s at the catch, %s m at the release, %s contest; %.0f %% went in" % ["PASS" if ok else "FAIL", lv + 1, free, NEED[lv], R.size(), q.call("dt"), q.call("dc"), q.call("dr"), q.call("c"), 100.0 * R.filter(func(x): return x.has("in")).size() / maxi(R.size(), 1)])
	quit(0 if ok else 1)
