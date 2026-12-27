extends SceneTree
## CR-136: the photo of one's own side after a win. Without a window nothing is drawn: then the photo itself (part of R5, R6) is not looked at
var ok := 0
var bad := 0
var main: Main
func check(b: bool, what: String) -> void:
	if b: ok += 1
	else: bad += 1; print("  FAILED: ", what)
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
## A real match that ends at once: what the page of the results shows afterwards.
func played(foot: bool, n: int, won: bool) -> Dictionary:
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	if foot: main.start_match({"sport": "football", "kind": "football", "home": ids.slice(0, n), "away": ids.slice(3, 3 + n), "level": 1, "pitch": "taipa", "time": 120.0, "target": 5, "seed": 3})
	else: main.start_match({"kind": "quick", "home": ids.slice(0, n), "away": ids.slice(3, 3 + n), "level": 1, "court": "harbor", "seed": 3, "first": 0, "rules": RuleSet.make("street")})
	await frames(3)
	if foot: main.fb.run.sim.score = [5, 1] if won else [1, 5]; main.fb.run.sim._over("goals"); main.fb.over_t = 4.1
	else: main.run.sim.score = [21, 15] if won else [15, 21]; main.run.sim.finish("TARGET"); main.over_t = 3.3
	await frames(4); check(main.screens.current == ("fb_results" if foot else "results"), "the page after the match: " + main.screens.current); return main.screens.ctx
func buttons() -> Array: return main.screens.box.get_children().filter(func(n: Node) -> bool: return n is ModeButton)
func by(pic: String) -> ModeButton: var l := buttons().filter(func(b: ModeButton) -> bool: return b.pic == pic); return l[0] if l.size() else null
func _go() -> void:
	SaveGame.path = "user://photo.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; Photos.dir = OS.get_user_data_dir().path_join("photo_test"); Kit.side = 54.0; main = Main.new(); root.add_child(main); await frames(6); var S := main.screens
	for foot: bool in [false, true]:
		var sp := "football" if foot else "basketball"; await played(foot, 3, false); check(by("camera") == null, sp + " R1: no camera after a defeat")
		for n: int in [1, 2, 3]:
			var r := await played(foot, n, true); r.mvp = n; check(Studio.crew(r).size() == n and Studio.crew(r)[0] == r.cfg.home[0], "%s %d R2: who was played stands in the middle when the best man was one of the others" % [sp, n])
			r.mvp = n - 1; check(Studio.crew(r).size() == n and Studio.crew(r)[0] == r.ids[n - 1], "%s %d R2: and the best man when he is one's own" % [sp, n])
			if n == 2 and not foot: main._demo(); S.go("results", r)          # as after the replay of the last basket: another match runs behind the page
			var stands: bool = not main.demo; var saved := JSON.stringify(SaveGame.data); check(by("camera") != null, "%s %d R1: a camera after a win" % [sp, n]); if by("camera") == null: continue
			var there := main.world; by("camera").pressed.emit(); await frames(3); var st := main.studio; check((main.world == there) == stands and (st.stage == null) == stands, "%s %d R2: the court of the match serves if it still stands" % [sp, n])
			check(S.current == "photo" and st != null and st.chars.size() == n and st.cam.is_current(), "%s %d R2: his own side and nobody else is before the camera" % [sp, n])
			check((by("versus") != null) == (n > 1), "%s %d R3: to change places takes two" % [sp, n])
			for k in 3:          # R3: wherever the camera goes, all of them are in the picture, it is above the ground and inside the fence
				for d: Vector2 in [Vector2(9, 0), Vector2(-9, 9), Vector2(0, -9), Vector2(0.5, 0.3)]:
					st.drag(d); st._new = true; st._process(1.0 / 60.0); var c := st.cam.global_position; check(c.y >= Studio.UP.x - 0.01 and c.y <= Studio.UP.y + 0.01 and absf(st.turn) <= Studio.TURN, "%s %d R3: the camera stays where it can stand (%s)" % [sp, n, c])
					var size := root.get_visible_rect().size; var h: Vector2 = st.cam.unproject_position(st.chars[0].global_position + Vector3.UP * st.chars[0].height * 0.9); check(Rect2(Vector2.ZERO, size).has_point(h), "%s %d R3: the head of the hero is in the picture, lens %d, %s" % [sp, n, st.lens, h])
				st.next_lens()
			var know: Array = FbCheer.ALL.filter(func(q: String) -> bool: return q in st.party.who or SaveGame.data.cheers.got.has(q)); check(st.styles() == [""] + know, "%s %d R3: everybody his own, or one that one of them knows: %s" % [sp, n, st.styles()]); st.next_style(); check(st.party.figures.all(func(f: FbAnimator) -> bool: return f.style == st.styles()[1]), "%s %d R3: then all do the same" % [sp, n])
			if n > 1: var was := st.chars[0].position.x; st.next_place(); st._process(1.0 / 60.0); check(absf(st.chars[0].position.x - was) > 0.8, "%s %d R3: another one stands in the middle" % [sp, n])
			var ys := 0.0; for i in 240: st._process(1.0 / 60.0); for c in st.chars: ys = maxf(ys, absf(c.position.x) + absf(c.position.z - st.party.mid))
			check(ys < 3.0, "%s %d R2: they stay where they stand, round after round (%.2f)" % [sp, n, ys]); while st.party.n != 0: st._process(1.0 / 60.0)
			for i in 70: st._process(1.0 / 60.0)
			check(st.party.figures.all(func(f: FbAnimator) -> bool: return f.cheered and f.plan.on), "%s %d R2: and every one of them does it again" % [sp, n])
			check(S.frame.score == "%d – %d" % r.score and S.frame.names.contains(Roster.title(r.ids[0])) and S.frame.place != "" and S.frame.day.length() == 10, "%s %d R4: name, place, day and score: %s %s %s" % [sp, n, S.frame.names, S.frame.place, S.frame.day])
			Photos.last = PackedByteArray(); var q := [root.scaling_3d_scale, root.msaa_3d]; S._shoot(); check(by("camera") == null or not by("camera").visible, "%s %d R5: no button is on the photo" % [sp, n]); await frames(6)
			if DisplayServer.get_name() != "headless": check(by("camera").visible and q == [root.scaling_3d_scale, root.msaa_3d], "%s %d R5: buttons and drawing are as before" % [sp, n])
			if DisplayServer.get_name() != "headless": var im := Image.new(); check(im.load_jpg_from_buffer(Photos.last) == OK and im.get_size() == DisplayServer.window_get_size(), "%s %d R6: the photo is a picture of the whole screen %s %s" % [sp, n, im.get_size(), DisplayServer.window_get_size()])
			S.back(); await frames(2); check(S.current == ("fb_results" if foot else "results") and S.ctx == r and main.studio == null and (not stands or not main.demo and (main.fb.view if foot else main.view).cam.is_current()), "%s %d R7: back to the results" % [sp, n]); check(JSON.stringify(SaveGame.data) == saved, "%s %d R7: nothing in the file has changed" % [sp, n])
	print("photo: %d checks, %d failed" % [ok + bad, bad]); quit(int(bad > 0))
