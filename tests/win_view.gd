extends SceneTree
## CR-189: the last page: who has won does the cheer the player has chosen for him, an opponent his own, with hands, head and feet in the picture all the time; who has lost just stands there. Both sports say it with the same words.
var fails := 0; var done := 0; var main: Node
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://win_view.json"; Versus.off = true; main = load("res://main.tscn").instantiate(); root.add_child(main); for i in 4: await process_frame
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Tx.set_lang("zh")
	for sz: Vector2 in [Vector2(400, 480), Vector2(330, 560)]:
		for id: String in FbCheer.ALL:
			for c: String in FbCheer.ALL:
				var v := WinView.new(sz); v.football = false; v.style = c; root.add_child(v); v.size = sz; v.show_char(id); v.set_process(false); var page := Rect2(Vector2.ZERO, v.vp.size); var out := {}; var up := 0.0; var proud := 0; var cheered := false; await process_frame
				for i in WinView.AGAIN + 4:
					v._process(1.0 / 60.0); cheered = cheered or v.foot.plan.on; proud += int(v.foot.feel == "proud")
					for b: int in [4, 8, 12, 15, 18]:
						var at: Vector3 = v.foot.gp[b] + (v.foot.g[b] * Vector3(0.0, 0.22, 0.0) if b == 4 else Vector3.ZERO); var s := v.cam.unproject_position(at); up = maxf(up, at.y)
						if not page.grow(-6.0).has_point(s): out[b] = s
				ok(out.is_empty(), "%s does the cheer of %s at %s: all of him is in the picture" % [id, c, sz], "%s of %s" % [out, page.size]); ok(cheered and proud > 40, "%s, %s: a cheer, then hands on his hips" % [id, c], str(proud)); v.queue_free()
	var ids: Array = Roster.LIST.slice(0, 6).map(func(q: Dictionary) -> String: return q.id); var zero := ids.map(func(_q: String) -> Dictionary: return {"pts": 9, "fgm": 4, "fga": 9, "tpm": 1, "tpa": 3, "reb": 2, "ast": 4, "stl": 1, "blk": 1, "tov": 1, "goals": 2, "assists": 1, "shots": 5, "on_target": 3, "passes": 12, "completed": 9, "tackles": 2, "dribbles": 3})
	SaveGame.data.cheers = {"got": {"bao": 1}, "use": {"lok": "bao"}}; var said := {}
	for foot: bool in [false, true]: for won: bool in [true, false]: for m: int in [0, 4]:
		var r := {"cfg": {"kind": "football", "sport": "football", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "pitch": "areia"} if foot else {"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau"}, "won": won, "score": [5, 3] if won else [3, 5], "stats": zero, "ids": ids, "teams": [0, 0, 0, 1, 1, 1], "mvp": m, "why": "TARGET", "rec": null, "lines": [], "tape": []}
		Kit.spy = []; main.screens.go("fb_results" if foot else "results", r); for i in 4: await process_frame
		for w: Dictionary in Kit.spy: for k: String in ["勝利", "落敗", "全場最佳"]: if (w.s as String).begins_with(k): said["%s %s" % [k, foot]] = true
		Kit.spy = null; var v: CharView = main.screens.char_view; var glad := won == (m == 0); var here := "%s, %s, best is %s" % ["football" if foot else "basketball", "won" if won else "lost", ids[m]]
		ok(v is WinView == glad and v.football == foot and v.held == null, "%s: %s" % [here, "cheers" if glad else "stands"]); if glad: ok((v as WinView).foot.style == ("bao" if m == 0 else ids[m]), "%s: with the right cheer" % here, (v as WinView).foot.style)
	ok(said.size() == 6, "both sports say it with the same words", str(said.keys()))
	print("win_view: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
