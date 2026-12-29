extends SceneTree
## One against one in basketball (CR-233): from its page through a whole match to the result, and what is kept of it.
## godot --headless --fixed-fps 60 --path game -s ../tests/duel.gd   exit 1 on failure
var main: Main
var n := 0
var bad := 0
func ok(c: bool, s: String, info := "") -> void:
	n += 1
	if not c: bad += 1; print("FAIL ", s, "  ", info)
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
func find(c: Node, l: String) -> SlantButton:
	if c is SlantButton and c.label == l and not c.is_queued_for_deletion(): return c
	for x in c.get_children(): var r := find(x, l); if r: return r
	return null
func _go() -> void:
	SaveGame.path = "user://test_duel.json"
	for x: String in ["", ".bak", ".bak2", ".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	Versus.off = true; main = Main.new(); root.add_child(main); await frames(6); SaveGame.data.flags.tutorial = true; SaveGame.data.last.sport = "basketball"; SaveGame.data.last.me = "rocco"; SaveGame.data.settings.level = 0; main.to_menu(); await frames()
	var b := find(main.screens, Tx.s("menu.duel")); ok(b != null, "U1 the first page has it"); if b == null: quit(1); return
	b.pressed.emit(); await frames(4); ok(main.screens.current == "duel", "U1 and it opens", main.screens.current); ok(main.screens.rival != "rocco", "U1 nobody against himself", main.screens.rival)
	main.screens._duel_pick("mika", true); await frames(4); var seen := {}
	for level: int in [0, 0, 3]:
		SaveGame.data.settings.level = level; if main.screens.current != "duel": main.to_menu(); main.screens.go("duel"); await frames(4)
		main.screens.first.pressed.emit(); await frames(10); ok(main.run != null and main.fb == null and main.run.sim.n == 1 and main.run.sim.players.size() == 2, "U2 two men on the court"); ok(main.run.sim.target == 11 and main.hud.names == [Roster.title("rocco"), Roster.title("mika")], "U2 first to eleven, both by name", "%s %s" % [main.run.sim.target, main.hud.names])
		var s := main.run.sim; main.run.human = -1; var had: Dictionary = SaveGame.data.duel.duplicate(); var f := 0          # the computer plays for both: it is the way through that is tested
		while main.screens.current != "results" and f < 60 * 420: f += 1; await process_frame; if main.screens.current == "clip": main.screens.back()
		ok(main.screens.current == "results", "U2 the match comes to its result", "%s after %d s" % [main.screens.current, f / 60]); var won: bool = s.winner == 0; print("     level %d: %s, %s, %d s" % [level, s.score, s.over_reason, f / 60])
		var want := had.duplicate(); if won: want["mika"] = maxi(int(had.get("mika", 0)), level + 1)
		ok(SaveGame.data.duel == want, "U3 who was beaten, and at which level", "%s, was %s, won %s" % [SaveGame.data.duel, had, won]); seen[won] = true
		b = find(main.screens, FbText.s("duel.back")); ok(b != null, "U4 another opponent can be chosen"); if b: b.pressed.emit(); await frames(4); ok(main.screens.current == "duel" and main.screens.rival == "mika", "U4 back at the page", main.screens.current)
	SaveGame.data.duel = {"mika": 4}; SaveGame.store(); SaveGame.load_all(); ok(SaveGame.data.duel == {"mika": 4}, "U5 it is kept", str(SaveGame.data.duel))
	SaveGame.data.duel = {"mika": 9, "zz": 1, "bao": "x", "me": 2, "lok": 5}; SaveGame.store(); SaveGame.load_all(); ok(SaveGame.data.duel == {"lok": 5}, "U5 and what cannot be is left out", str(SaveGame.data.duel))
	print("duel: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
