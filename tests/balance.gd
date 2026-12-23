extends SceneTree
## One part of the balance check: plays matches and prints JSON counters. Use tests/balance.py.
func _init() -> void:
	var a := {"what": "line", "i": 0, "matches": 60, "seed": 1, "target": 21}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); a[k[0]] = k[1] if k[0] == "what" else int(k[1])
	var w := 0; var stop := 0; var r := RandomNumberGenerator.new(); r.seed = a.seed * 977 + a.i
	var sets := []; for x in range(1, 6): for y in range(x + 1, 6): sets.append([0, x, y])      # the ten ways to split six players
	for g: int in a.matches:
		var ids: Array = sets[a.i % 10] if a.what == "line" else []; var tac := [0, 0]
		if a.what != "line": ids = range(6); for i in range(5, 0, -1): var j := r.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
		if a.what == "tactic": ids = ids.slice(0, 3); tac = [[1, 0], [2, 0], [0, 1], [0, 2]][a.i % 4]
		if a.what == "mine": ids = ids.slice(0, 3)
		var rest := range(6).filter(func(q: int) -> bool: return not q in ids); var home := ids.map(func(q: int) -> Dictionary: return Roster.LIST[q].duplicate(true)); var away := rest.map(func(q: int) -> Dictionary: return Roster.LIST[q].duplicate(true))
		if a.what == "mine":                                  # a made player takes the place of the same body
			var b: String = home[0].id; home[0] = MyPlayer.data({"body": b, "style": a.i % 5, "traits": [], "kit": 0, "name": 0})
		var swap: bool = g % 2 == 1; var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(away if swap else home, home if swap else away, a.seed * 7919 + g * 31 + a.i, {"target": a.target}); ai.setup(m, [3, 3, 3, 3, 3, 3], a.seed * 104729 + g * 17 + a.i)
		if a.what == "tactic": ai.tactic[int(swap)] = tac
		var its := []; for p in m.players: its.append(Intent.new())
		while m.phase != MatchSim.Phase.OVER and m.tick < 43200: ai.think(m, its); m.step(its); m.events.clear()
		if m.phase != MatchSim.Phase.OVER: stop += 1
		elif m.winner == int(swap): w += 1
	print("JSON" + JSON.stringify({"n": a.matches, "w": w, "bad": stop, "i": a.i, "what": a.what, "ids": sets[a.i % 10] if a.what == "line" else []})); quit(0)
