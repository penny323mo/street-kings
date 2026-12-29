extends SceneTree
## REQ-CORE-012: in any five matches in a row of hold the court there are at least three different answers to give, and the page before the match says which and why.
## Every one of the twelve and the player's own, 40 runs each, 12 wins long, basketball and football.  godot --headless --path game -s ../tests/hold_counters.gd   exit 1 on failure
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_counters.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var bad := 0; var n := 0
	for foot: bool in [false, true]:
		var least := 99; var windows := 0; var silent := 0
		for c: Dictionary in Roster.LIST:
			for sd in 40:
				var o: Array = Roster.LIST.map(func(x: Dictionary) -> String: return x.id).filter(func(i: String) -> bool: return i != c.id); var mates := [o[sd % o.size()], o[(sd * 3 + 1) % o.size()]]
				if mates[0] == mates[1]: mates[1] = o[(sd + 1) % o.size()]
				var r: Dictionary = FbHold.new_run(c.id, mates, "areia") if foot else Career.new_run(c.id, mates); r.seed = 1000 + sd * 7919; var kinds := []
				for st in 12:
					r.streak = st; var s := Career.scout(r); kinds.append(s.kind); n += 1
					if Roster.title(s.id) == "" or not Career.run_match(r).away.has(s.id) or str(Career.run_match(r).style) != str(s.kind): silent += 1
				windows += 8
				for i in 8:
					var k := {}
					for x: String in kinds.slice(i, i + 5): k[x] = true
					least = mini(least, k.size())
		print("     %s: %d windows of five matches, at least %d different answers; %d times the page and the match did not agree" % ["football" if foot else "basketball", windows, least, silent])
		if least < 3: bad += 1; print("FAIL C1 three answers in five matches  ", least)
		if silent > 0: bad += 1; print("FAIL C2 the page says what comes  ", silent)
	print("hold_counters: %d matches, %d failed" % [n, bad]); quit(1 if bad else 0)
