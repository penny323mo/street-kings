extends SceneTree
## One part of the football acceptance (SPEC-FB-001 FB-CHAR-01, FB-AI-02): plays whole matches, computer against computer, and prints one JSON row for each. Use tests/fb_accept.py.
##   what=line i=0..9     the ten ways to split the six, both sides at level 3
##   what=ladder i=0..3   level i+1 against level i, a line-up drawn for every two matches and then the levels changed over
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"what": "line", "i": 0, "matches": 10, "seed": 1}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: a[k[0]] = k[1] if k[0] == "what" else int(k[1])
	var sets := []; for x in range(1, 6): for y in range(x + 1, 6): sets.append([0, x, y])
	var all := FbRoster.all(); var out := []
	for g: int in a.matches:
		var ids: Array = []; var sd: int = a.seed * 100003 + a.i * 1009 + g
		if a.what == "line": ids = sets[a.i].duplicate()
		else:
			var r := RandomNumberGenerator.new(); r.seed = a.seed * 7717 + a.i * 131 + g / 2; ids = range(6)
			for i in range(5, 0, -1): var j := r.randi() % (i + 1); var t: int = ids[i]; ids[i] = ids[j]; ids[j] = t
			ids = ids.slice(0, 3)
		var rest := range(6).filter(func(q: int) -> bool: return not q in ids); var turn := g % 2 == 1          # line: the ends; ladder: the levels
		var home: Array = rest if turn and a.what == "line" else ids; var away: Array = ids if turn and a.what == "line" else rest
		var hi: int = 3 if a.what == "line" else a.i + 1; var lo: int = 3 if a.what == "line" else a.i; var up := int(turn)          # the team that is counted: the split itself, or the higher level
		var lv := [hi, hi, hi, lo, lo, lo] if up == 0 else [lo, lo, lo, hi, hi, hi]
		var m := FbSim.new(); var ai := FbAI.new(); m.setup(home.map(func(q: int) -> Variant: return all[q]), away.map(func(q: int) -> Variant: return all[q]), sd * 7919); ai.setup(m, lv, sd * 104729 + 1); var its := []; for p in m.players: its.append(FbIntent.new())
		while m.phase != FbSim.Phase.OVER and m.tick < 60 * 60 * 9: ai.think(m, its); m.step(its); m.events.clear()
		var over := m.phase == FbSim.Phase.OVER
		out.append({"what": a.what, "i": a.i, "home": home, "away": away, "over": over, "won": over and m.winner == up, "winner": m.winner if over else -1, "goals": [m.score[up], m.score[1 - up]], "ticks": m.tick})
	print("JSON" + JSON.stringify(out)); quit(0)
