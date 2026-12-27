extends SceneTree
## CR-134: the best of the match on the page after it, in both sports. godot --headless --path game -s ../tests/best_one.gd
##   R1 one of the others has no colour and wears dark, one's own is as he is     R2 arms in the air only on the side that won
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func _grey(m: ShaderMaterial) -> bool: var x: Variant = m.get_shader_parameter("grey"); return x != null and float(x) > 0.5
func _cheers(v: CharView) -> bool: return (v as WinView).game.sim.players[0].act == FbPlayer.Act.CELEBRATE if v is WinView else v.sim != null and v.sim.players[0].act == PlayerSim.Act.CELEBRATE
func frames(k := 3) -> void: for i in k: await process_frame
func _go() -> void:
	SaveGame.path = "user://test_best_one.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var main := Main.new(); root.add_child(main); await frames(6); var L := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	for foot: bool in [false, true]:
		for won: bool in [true, false]:
			if foot: main.start_match({"sport": "football", "kind": "football", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3})
			else: main.start_match({"kind": "quick", "home": L.slice(0, 3), "away": L.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")})
			await frames()
			if foot: main.fb.run.sim.score = [5, 1] if won else [1, 5]; main.fb.run.sim._over("goals"); main.fb.over_t = 4.1
			else: main.run.sim.score = [21, 3] if won else [3, 21]; main.run.sim.finish("TARGET"); main.over_t = 3.3
			await frames(4); var page := "fb_results" if foot else "results"
			if main.screens.current != page: main.screens.back(); await frames()          # the winning basket is shown first
			ok(main.screens.current == page, "the page", main.screens.current); if main.screens.current != page: continue
			for m in 6:
				var r: Dictionary = main.screens.ctx; r.mvp = m; main.screens.go(page, r); await frames(2); var v: CharView = main.screens.char_view; var them := m > 2; var what := "%s, %s, %s" % [page, "won" if won else "lost", L[m]]
				ok(v != null and v.id == L[m] and v.football == foot, "it is he " + what); if v == null: continue
				ok(_grey(v.model.body_mat) == them and _grey(v.model.face_mat) == them, "R1 colour " + what); ok((v.model.body_mat.get_shader_parameter("atlas") as Texture2D).resource_path.contains("_away") == them, "R1 clothes " + what, (v.model.body_mat.get_shader_parameter("atlas") as Texture2D).resource_path)
				var glad := won != them; var began := -1          # what he does, in whichever body: since CR-189 the winner cheers in a WinView
				for i in 40:
					if _cheers(v): began = i; break
					v._process(1.0 / 60.0)
				ok((v is WinView) == glad and (began >= 0 and began < 30 if glad else began < 0 and not v.cheer), "R2 mood " + what, "began at %d" % began)
			main.to_menu(); await frames()
	print("best_one: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
