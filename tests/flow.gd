extends SceneTree
## godot --headless --path game -s ../tests/flow.gd   Plays the real application from the menu: matches, results, progress, highlights, save. Exit 1 on failure.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, " ", info)
func _initialize() -> void:
	SaveGame.path = "user://test_flow.json"
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	_go.call_deferred()
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String) -> bool:
	var b := _find(main.screens, l); ok(b != null and not b.disabled, "button " + l, main.screens.current)
	if b == null or b.disabled: return false
	b.pressed.emit(); await process_frame; await process_frame; return true
var replays := 0
## The AI plays the human's part, so the whole application path is exercised at full speed.
func play() -> void:
	ok(not main.demo and main.run.sim.human_id == 0, "a match is running"); main.run.human = -1; var n := 0
	while main.run.sim.phase != MatchSim.Phase.OVER and n < 60 * 60 * 12: main.run.tick(); n += 1
	main.run.tick(); ok(main.run.sim.phase == MatchSim.Phase.OVER, "match ends", str(n)); main.over_t = 3.3; await process_frame; await process_frame
	if main.screens.current == "clip": replays += 1; ok(main.show_back.won, "only a match that was won shows its last basket again"); await press("略過")          # CR-029 B3
	ok(main.screens.current == "results", "results appear", main.screens.current)
func _go() -> void:
	main = Main.new(); root.add_child(main); await process_frame
	ok(main.screens.current == "title", "starts at the title"); main.screens.go("menu"); await process_frame
	for s: String in ["career", "htc", "setup", "chars", "challenges", "records", "settings", "credits", "mine", "wipe"]: main.screens.go(s); await process_frame; await process_frame; main.screens.back(); await process_frame
	main.screens.go("setup"); await process_frame
	for m in [1, 2, 3]:
		SaveGame.data.last.mode = m; main.screens.go("setup"); await process_frame; await press("開始比賽"); ok(main.run.sim.n == m, "mode", str(m)); await play(); await press("主選單")
	ok(SaveGame.data.totals.games == 3, "totals count", str(SaveGame.data.totals.games))
	# street road: play until the first stage is won, then the second must be open
	var tries := 0
	while int(SaveGame.data.career.get("0", 0)) == 0 and tries < 12: main.screens.go("stage", 0); await process_frame; await press("出場"); main.run.ai.minds[0].level = 4; main.run.ai.minds[0].L = AIDirector.LEVELS[4]; await play(); main.to_menu(); tries += 1
	ok(int(SaveGame.data.career.get("0", 0)) >= 1 and Career.open_stage(1), "stage 1 won opens stage 2", str(tries)); ok(Career.sheet("lok").earned > 0, "training points are earned")
	var was: int = Career.rated("lok").three; ok(Career.train("lok", "three") and Career.rated("lok").three == was + 1, "training raises a rating")
	# hold the court: win, card, next team
	var run := {}; tries = 0
	while tries < 12:
		main.screens.go("htc"); await process_frame; await press("開擂"); await play(); run = main.screens.ctx.cfg.run; tries += 1
		if run.streak == 1: break
	ok(run.streak == 1, "hold the court counts a win")
	if run.streak == 1:
		await press("選街頭卡"); ok(main.screens.current == "card", "card screen"); var o := Career.offer(run); await press(o[0].t); ok(main.cfg.run.cards == [o[0].id] and not main.demo, "card applies to the next match"); await play()
	# highlights
	await press("精彩重播"); ok(main.screens.current == "clip" and main.run.play_until > 0, "highlights play"); var h := 0
	while main.show_rec and h < 3000:
		h += 1
		if main.run.running: main.run.tick()
		else: await process_frame
	ok(main.screens.current == "results" and Engine.time_scale == 1.0, "highlights return to the results"); main.to_menu()
	# every way into a match gives two equal teams of different players, for every character
	SaveGame.data.mine = {"made": true, "body": "chiu"}; var odd_ := ""; var starts := 0
	for id: String in ["lok", "mika", "rocco", "imani", "chiu", "bao", "me"]:
		SaveGame.data.last.me = id; main.screens.who = id
		for k in 21:
			main.screens.who = id
			if k < 3: SaveGame.data.last.mode = k + 1; SaveGame.data.last.mates = []; main.screens.quick()
			elif k < 15:
				main.screens.go("stage", k - 3); starts += 0          # the screen itself replaces a character that plays for the other side
				main.screens.play_stage(k - 3)
			else:
				var t3: Dictionary = main.screens.mates_for(id, 3); var hr := Career.new_run(id, t3.home.slice(1)); hr.streak = k - 15; main.start_match(Career.run_match(hr))
			var c := main.cfg; var all: Array = c.home + c.away; var u := {}; starts += 1
			for x: String in all: u[x] = 1
			if c.home.size() != c.away.size() or c.home.size() != main.run.sim.n or u.size() != all.size() or c.home[0] != id and not (k >= 3 and k < 15 and id in c.away): odd_ = "%s %d %s %s" % [id, k, c.home, c.away]
	ok(odd_ == "" and starts == 147, "all line-ups are fair", odd_); main.to_menu(); SaveGame.data.mine = {}; SaveGame.data.last.me = "lok"; await process_frame
	# my player: make one, play as it, look at the breakdown and a clip
	main.screens.go("chars"); await process_frame; await press("自創球員"); await press("長程炮"); ok(MyPlayer.saved().traits == ["deep"], "a trait is chosen"); await press("用這名球員"); SaveGame.data.last.mode = 2; await press("開始比賽")
	ok(main.run.sim.players[0].data.id == "me" and main.run.sim.n == 2, "the match is played with my player"); await play()
	var res: Dictionary = main.screens.ctx; if res.tape.is_empty(): res.tape = [{"k": "lost", "t": "測試", "d": "測試", "tick": 600}]; main.screens.go("results", res); await process_frame
	await press("賽後拆解"); await press("看片段"); ok(main.screens.current == "clip", "the breakdown shows a clip"); h = 0
	while main.show_rec and h < 3000:
		h += 1
		if main.run.running: main.run.tick()
		else: await process_frame
	ok(main.screens.current == "tape", "the clip returns to the breakdown", main.screens.current); await press("返回"); ok(main.screens.current == "results", "and back to the results"); main.to_menu(); SaveGame.data.last.me = "lok"
	# pause, tactics, resume, quit
	main.screens.quick(); await process_frame; main.pause(); ok(paused and main.screens.current == "pause", "pause stops the match"); main.resume(); ok(not paused, "resume"); main.pause(); await press("離開比賽"); ok(main.demo and not paused, "leaving returns to the menu")
	main.screens.tutorial(); await process_frame; ok(main.coach != null and main.run.sim.practice, "tutorial starts"); main.to_menu(); await process_frame
	# keyboard settings
	main.screens.go("keys"); await process_frame; main.screens.waiting = "shoot"; var ke := InputEventKey.new(); ke.physical_keycode = KEY_J; ke.pressed = true; root.push_input(ke); await process_frame
	ok(PlayerInput.binds.shoot == [KEY_J] and PlayerInput.binds.pass == [KEY_SPACE], "rebinding swaps the two keys", str(PlayerInput.binds)); SaveGame.load_all(); PlayerInput.load_binds(SaveGame.data.settings.binds); ok(PlayerInput.binds.shoot == [KEY_J], "bindings survive a restart")
	ok(not PlayerInput.rebind("shoot", KEY_ESCAPE), "Esc stays a menu key"); PlayerInput.load_binds({"shoot": KEY_W, "nope": 5, "pass": "x"}); ok(PlayerInput.binds.shoot == [KEY_SPACE], "a doubled key falls back to the defaults")
	await press("還原預設"); ok(SaveGame.data.settings.binds.is_empty(), "defaults restored"); main.to_menu(); await process_frame
	# save
	var t: Dictionary = SaveGame.data.duplicate(true); ok(SaveGame.store(), "store"); SaveGame.load_all(); ok(norm(SaveGame.data) == norm(t), "save round trip"); ok(SaveGame.status == "OK", "status", SaveGame.status)
	SaveGame.store(); var f := FileAccess.open(SaveGame.path, FileAccess.WRITE); f.store_string("{broken"); f.close(); SaveGame.load_all(); ok(SaveGame.status == "BACKUP" and SaveGame.data.totals.games == t.totals.games, "a damaged save falls back to the backup", SaveGame.status)
	for x: String in ["", ".bak"]: f = FileAccess.open(SaveGame.path + x, FileAccess.WRITE); f.store_string("zz not json"); f.close()
	SaveGame.load_all(); ok(SaveGame.status == "BACKUP" and SaveGame.data.totals.games == t.totals.games, "two damaged: the second backup keeps the progress", SaveGame.status)
	for x: String in ["", ".bak", ".bak2"]: f = FileAccess.open(SaveGame.path + x, FileAccess.WRITE); f.store_string("zz not json"); f.close()
	SaveGame.load_all(); ok(SaveGame.status == "RESET" and SaveGame.data.totals.games == 0 and FileAccess.file_exists(SaveGame.path + ".damaged"), "all three damaged: defaults, damaged file kept", SaveGame.status)
	f = FileAccess.open(SaveGame.path, FileAccess.WRITE); f.store_string(JSON.stringify({"v": 99, "sum": "x", "body": "{}"})); f.close(); SaveGame.load_all(); ok(SaveGame.status == "FUTURE" and not SaveGame.store(), "a newer save is never overwritten", SaveGame.status)
	var odd := SaveGame.merge(SaveGame.DEFAULTS, {"settings": {"music": "loud", "sfx": 1}, "extra": 5, "totals": 3}); ok(odd.settings.music == 0.7 and odd.settings.sfx == 1.0 and not odd.has("extra") and odd.totals is Dictionary, "wrong types are ignored")
	await _ending()
	print("flow: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)

func norm(d: Variant) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)
## CR-087 FS-07: when a match is over the page says how much nearer the next goal is, and one press plays again.
func _ending() -> void:
	var was := {"icon": "map", "title": "a", "text": "", "have": 5, "need": 8, "go": "challenges"}; var on := was.duplicate(); on.have = 7; var m := Goals.moved(was, on); ok(is_equal_approx(m.from, 0.625) and m.have == 7 and not m.has("done"), "the bar begins where it was")
	on = was.duplicate(); on.title = "b"; on.have = 8; on.need = 12; m = Goals.moved(was, on); ok(m.done and m.title == "a" and m.have == 8 and m.then.title == "b", "a goal that was reached is shown full, and leads to the one after it")
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; main.screens.quick(); await play(); var res: Dictionary = main.screens.ctx; var cards := main.screens.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is GoalCard and not n.is_queued_for_deletion())
	ok(res.has("goal") and cards.size() == 1 and main.screens.first is ModeButton and main.screens.first.big and main.screens.first.label == Tx.s("res.again"), "one goal, and the big button plays again"); var home: Array = res.cfg.home.duplicate()
	main.screens.first.pressed.emit(); await process_frame; await process_frame; ok(main.screens.current == "none" and not main.demo and main.cfg.kind == "quick" and main.cfg.home == home, "one press and the next match runs"); main.to_menu()
	SaveGame.data.career = {}; main.screens.play_stage(0); main.run.human = -1; main.run.sim.score = [11, 2]; main.run.sim.finish("TARGET"); main.over_t = 3.3; await process_frame; await process_frame; if main.screens.current == "clip": await press("略過")
	ok(main.screens.current == "results" and main.screens.ctx.goal.have > 0 and main.screens.first.label == Tx.s("res.next"), "a stage that was won leads to the next one", str(main.screens.ctx.get("goal"))); main.screens.first.pressed.emit(); await process_frame; await process_frame; ok(main.screens.current == "stage", "and there it is", main.screens.current); main.to_menu()
