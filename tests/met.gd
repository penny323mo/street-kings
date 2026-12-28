extends SceneTree
## CR-198: they remember. How it went the last times against each of them decides what the first of the others says on the card before the match.
##   godot --headless --path game -s ../tests/met.gd
##   M1 what he says after one, three and more matches     M2 what belongs to a stage or a final comes first, unless one has lost there and tries again     M3 both sports write it down, once, for everybody on the other side; an exercise, the last seconds and half a match do not
##   M4 the save: kept, carried in the code, rubbish thrown out, an old one has none     M5 the card takes it
var bad := 0; var n := 0
var main: Main
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
func after(row: Array, at := "") -> Dictionary:
	var b := {}
	for w: bool in row: Met.note(b, ["bao"], w, at)
	return b
func _go() -> void:
	SaveGame.path = "user://test_met.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true
	for q: Array in [[[], ""], [[true], "l"], [[false], "w"], [[true, true], "l"], [[false, false], "w"], [[true, true, true], "s"], [[false, false, false], "t"], [[true, false], "w"], [[false, false, false, true], "l"], [[true, true, true, true], ""], [[true, true, true, true, true], "s"], [[false, false, false, false], ""], [[false, false, false, false, false], "t"]]:
		ok(Met.mood(after(q[0]), "bao") == q[1], "M1 after %s" % [q[0]], Met.mood(after(q[0]), "bao")); ok(Met.words(after(q[0]), "bao", "bao") == ("bao" if q[1] == "" else "bao." + q[1]), "M1 the words after %s" % [q[0]], Met.words(after(q[0]), "bao", "bao"))
	var b := after([true, true, false]); ok(b.bao.won == 2 and b.bao.lost == 1 and b.bao.row == -1, "M1 how many of each", str(b)); Met.note(b, ["me", "nobody", ""], true, ""); ok(b.size() == 1, "M1 only the six", str(b.keys()))
	ok(Met.words({}, "bao", "road.7") == "road.7", "M2 a stage has its words the first time"); ok(Met.words(after([false], "road.7"), "bao", "road.7") == "bao.w", "M2 lost there, and here again"); ok(Met.words(after([false, false, false], "road.7"), "bao", "road.7") == "bao.t", "M2 lost there three times")
	ok(Met.words(after([true], "road.7"), "bao", "road.7") == "road.7", "M2 won there: the words of the stage"); ok(Met.words(after([false], "bao"), "bao", "road.7") == "road.7", "M2 lost elsewhere: the words of the stage"); ok(Met.words(after([false], "final.taipa"), "bao", "final.taipa") == "bao.w", "M2 a final the same")
	for id: String in Roster.LIST.map(func(c: Dictionary) -> String: return c.id): for k: String in ["l", "w", "s", "t"]: for lang: String in Tx.LANGS: Tx.lang = lang; var s := Tx.s("dare.%s.%s" % [id, k]); ok(s != "" and not s.begins_with("dare."), "M1 %s has words for %s" % [id, k], s)
	Tx.lang = "zh"; _tally(); await _played(); _saved()
	print("met: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
## M6 (CR-211): how it stands between the two, on the page of one against one and on the results.
func _tally() -> void:
	var c := {"kind": "quick", "home": ["lok"], "away": ["bao", "mika"]}; ok(Met.tally({}, "bao") == "" and Met.line({}, c).is_empty(), "M6 never met: nothing is said"); ok(Met.tally(after([true]), "bao") == "1 勝 0 負", "M6 after one match", Met.tally(after([true]), "bao")); ok(Met.line(after([true]), c).is_empty(), "M6 the results say it from the second match on")
	ok(Met.line(after([true, true, false]), c) == ["2 勝 1 負", "對大廈的戰績"], "M6 the line", str(Met.line(after([true, true, false]), c))); ok(Met.line(after([true, true]), c.merged({"away": ["mika", "bao"]}, true)).is_empty(), "M6 only about their captain")
	for k: String in ["clutch", "sit", "drill"]: ok(Met.line(after([true, true]), c.merged({"kind": k}, true)).is_empty(), "M6 %s is no match" % k)
	ok(Met.line(after([true, true]), {"kind": "drill"}).is_empty(), "M6 without another side")
func _played() -> void:
	main = Main.new(); root.add_child(main); await frames(6); var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var them := L.slice(3, 6); var m: Dictionary
	for won: bool in [true, false]:
		SaveGame.data.met = {}; main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": them, "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")}); await frames(4); main.run.running = false; var s := main.run.sim; s.phase = MatchSim.Phase.OVER; s.winner = 0 if won else 1; Records.finish(main.cfg, s)
		m = SaveGame.data.met; ok(m.size() == 3 and them.all(func(i: String) -> bool: return m.has(i) and m[i].row == (1 if won else -1) and m[i].won + m[i].lost == 1), "M3 basketball, won %s" % won, str(m))
		main.to_menu(); await frames(); SaveGame.data.met = {}; main.start_match({"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": them, "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3}); await frames(4); main.fb.run.running = false; var f := main.fb.run.sim; f.winner = 0 if won else 1; f.score = [2, 1] if won else [1, 2]; main.fb.result()
		m = SaveGame.data.met; ok(m.size() == 3 and them.all(func(i: String) -> bool: return m.has(i) and m[i].row == (1 if won else -1) and m[i].won + m[i].lost == 1), "M3 football, won %s" % won, str(m)); main.to_menu(); await frames()
	SaveGame.data.met = {}; FbCareer.settle({"kind": "duel", "home": ["lok"], "away": ["mika"], "level": 0}, {"won": true, "score": [3, 0], "stats": [{}], "ids": ["lok", "mika"]}); ok(SaveGame.data.met.keys() == ["mika"] and SaveGame.data.met.mika.row == 1, "M3 one against one", str(SaveGame.data.met))
	# the card
	Versus.off = false; SaveGame.data.met = after([false]); SaveGame.data.met = {"imani": SaveGame.data.met.bao}; Versus.last = ""; var c := {"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 2, "court": "macau", "seed": 4}
	var v := Versus.open(main, c, ["a", "b"], "", ""); ok(v.words == "imani.w", "M5 the card: he won the last time", v.words); v.free(); SaveGame.data.met = {}; Versus.last = ""; v = Versus.open(main, c, ["a", "b"], "", ""); ok(v.words == "imani", "M5 the card: never met", v.words); v.free()
	# at once again: shorter, and only about a match that has ended since
	v = Versus.open(main, c, ["a", "b"], "", ""); ok(v.length == Versus.SHORT and v.rival == "", "M5 left and started again: nothing has happened", str([v.length, v.words])); v.free()
	Met.note(SaveGame.data.met, c.away, false, "imani"); v = Versus.open(main, c, ["a", "b"], "", ""); ok(v.length == Versus.AGAIN and v.words == "imani.w", "M5 lost to him, and at once again", str([v.length, v.words])); v.free()
	v = Versus.open(main, c, ["a", "b"], "", ""); ok(v.length == Versus.SHORT and v.rival == "", "M5 and he does not say it twice", str([v.length, v.words])); v.free()
	var road := c.merged({"kind": "career", "stage": 3}, true); Met.note(SaveGame.data.met, c.away, true, "road.3"); v = Versus.open(main, road, ["a", "b"], "", ""); ok(v.length == Versus.AGAIN and v.words == "imani.l", "M5 beaten, and at once again", str([v.length, v.words])); v.free()
	ok(Versus.AGAIN - Versus.OUT - Versus.SAYS >= 1.1 and Versus.AGAIN < Versus.LONG, "M5 long enough to read it"); Versus.off = true
func _saved() -> void:
	var good := {"won": 2, "lost": 1, "row": -1, "at": "road.3"}; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.met = {"bao": good}; var got := SaveGame.decode(SaveGame.encode(SaveGame.data)); ok(got.ok and got.data.met.keys() == ["bao"] and got.data.met.bao.hash() == good.hash(), "M4 carried in the code", str(got.get("data", {}).get("met")))
	var old := SaveGame.DEFAULTS.duplicate(true); old.erase("met"); got = SaveGame.decode(SaveGame.encode(old)); ok(got.ok and got.data.met.is_empty(), "M4 a save from before has none")
	var r := Met.mend({"bao": {"won": -4, "lost": "x", "row": 1e12, "at": 7}, "lok": 3, "ghost": good, "mika": good, 5: good}); ok(r.keys().size() == 2 and r.mika.hash() == good.hash() and r.bao.hash() == {"won": 0, "lost": 0, "row": 0, "at": ""}.hash(), "M4 rubbish is thrown out", str(r)); ok(Met.mend("x").is_empty() and Met.mend(null).is_empty(), "M4 no dictionary at all")
