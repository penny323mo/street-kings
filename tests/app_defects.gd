extends SceneTree
## Defects found by review in the application layer, one group each, plus where Back leads from every screen.
## godot --headless --path game -s ../tests/app_defects.gd   exit 1 on failure
var main: Main
var passed := 0
var fails := 0
var log := Errors.new()
class Errors extends Logger:                             # a script error does not stop a test by itself, so count them
	var n := 0
	var last := ""
	func _log_error(_f: String, file: String, line: int, code: String, why: String, _e: bool, type: int, _b: Array[ScriptBacktrace]) -> void: if type == ERROR_TYPE_SCRIPT: n += 1; last = "%s:%d %s %s" % [file, line, code, why]
func ok(c: bool, n: String, info := "") -> void:
	if c: passed += 1
	else: fails += 1; print("FAIL ", n, "  ", info)
func clean(n: String) -> void: ok(log.n == 0, n + ": no script error", "%d, last %s" % [log.n, log.last]); log.n = 0
func _initialize() -> void: Versus.off = true; OS.add_logger(log); SaveGame.path = "user://test_defects.json"; _wipe(); _go.call_deferred()
func _wipe() -> void:
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged", ".newer"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 2) -> void: for i in n: await process_frame
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String) -> void:
	var b := _find(main.screens, l); ok(b != null, "button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func fresh() -> void:
	if main: main.queue_free(); paused = false; await frames()
	SaveGame.path = "user://test_defects.json"; _wipe(); SaveGame.load_all(); main = Main.new(); root.add_child(main); await frames(); log.n = 0
func _go() -> void:
	await _touch(); await _through(); await _effects(); await _saves(); await _hide(); await _streak(); await _store(); _backups(); _versions(); _cut_codes(); await _coach(); await _call(); await _copy(); await _back()
	OS.remove_logger(log); print("app_defects: %d passed, %d failed" % [passed, fails]); quit(1 if fails else 0)

# ---------------------------------------------------------------- 0 the switch for effects holds from the first moment of a match, for the fireworks by the lake too
func _effects() -> void:
	for on: bool in [false, true]:
		await fresh(); SaveGame.data.settings.fx = on; main.start_match({"kind": "quick", "home": ["lok"], "away": ["mika"], "level": 0, "time": 300, "target": 21, "court": "harbor", "seed": 1}); main.run.set_physics_process(false); main.set_physics_process(false)
		main.stage.event({"type": "GAME_OVER"}); ok(main.view.fx.on == on and (main.stage.show < 1.0) == on, "0 effects %s: fireworks %s" % [on, main.stage.show < 1.0])
		SaveGame.data.settings.fx = not on; main.apply_settings(); ok(main.stage.party != on, "0 the switch works during a match")
	SaveGame.data.settings.fx = true; clean("0 effects")
# ---------------------------------------------------------------- 1 touch
func finger(b: String, down: bool, id := 3) -> void: var e := InputEventScreenTouch.new(); e.index = id; e.position = main.touch.spots()[b][0]; e.pressed = down; main.touch._input(e)
func passes() -> bool: var it := Intent.new(); main.touch.fill(it, Vector2.ZERO, main.input); return it.pass_ball
func _touch() -> void:
	await fresh(); main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 0, "time": 300, "target": 21, "court": "macau", "seed": 1}); main.run.set_physics_process(false); main.set_physics_process(false); var t := main.touch; t.visible = true
	t.mode = "ball"; finger("pass", true); finger("pass", false); ok(passes(), "a tap with the ball passes")
	t.pass_pulse = 0; t.mode = "mate"; finger("pass", true); ok(passes(), "holding calls for the ball"); finger("pass", false); t.mode = "ball"; ok(not passes(), "1 a call for the ball does not pass it away after the catch")
	t.pass_pulse = 0; t.mode = "mate"; finger("pass", true); t.mode = "ball"; finger("pass", false); ok(not passes(), "1 a call still held at the catch does not pass either")
	t.pass_pulse = 0; t.mode = "ball"; finger("pass", true); t.mode = "def"; t.mode = "ball"; finger("pass", false); ok(not passes(), "1 a press from before the ball was lost is void")
	t.pass_pulse = 0; t.mode = "ball"; finger("pass", true); finger("pass", false); t.mode = "mate"; t.mode = "ball"; ok(not passes(), "1 a mode change clears a waiting pass")
	finger("pass", true); finger("pass", false); main.pause(); main.resume(); ok(not passes(), "1 resume clears a waiting pass")
	main.input.skill_q = 0; t.mode = "def"; finger("skill", true); t.mode = "ball"; finger("skill", false); ok(main.input.skill_q == 0, "1 letting go of guard after a steal does no move", str(main.input.skill_q))
	t.mode = "def"; finger("skill", true); t.mode = "ball"; var d := InputEventScreenDrag.new(); d.index = 3; d.position = t.spots().skill[0] + Vector2(-90, 0); t._input(d); finger("skill", false); ok(main.input.skill_q == 0, "1 nor does sliding off it", str(main.input.skill_q))
	finger("skill", true); finger("skill", false); ok(main.input.skill_q != 0, "a tap on the skill button with the ball still works"); main.input.skill_q = 0; clean("1 touch")

# ---------------------------------------------------------------- 2 saves
## A man behind a button is seen through it (CR-042): the fill goes, the ring and the word stay.
func _through() -> void:
	await fresh(); main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 0, "time": 300, "target": 21, "court": "macau", "seed": 1}); main.run.set_physics_process(false); await frames(3); var t := main.touch
	t.visible = true; t.mode = "ball"; main.set_process(false); main.set_physics_process(false); main.view.set_process(false); t.behind.clear()
	var c := main.view.chars; for i in c.size(): c[i].position = Vector3(-5, 0, -1)
	for i in 40: t.see(main.view.cam, c, 1.0 / 60.0)
	ok(t.behind.get("shoot", 0.0) < 0.02 and t.behind.get("pass", 0.0) < 0.02, "through: nobody there, the buttons are as they were", str(t.behind))
	var ray: Vector3 = main.view.cam.project_ray_normal(t.spots()["pass"][0]); var o: Vector3 = main.view.cam.project_ray_origin(t.spots()["pass"][0]); var k := (0.9 - o.y) / ray.y; c[1].position = Vector3(o.x + ray.x * k, 0, o.z + ray.z * k)
	for i in 20: t.see(main.view.cam, c, 1.0 / 60.0)
	ok(t.behind.get("pass", 0.0) > 0.9, "through: a man behind PASS is seen through it within a third of a second", str(t.behind)); ok(t.behind.get("ult", 0.0) < 0.02, "through: the other buttons stay as they were", str(t.behind))
	c[1].visible = false; for i in 40: t.see(main.view.cam, c, 1.0 / 60.0)
	ok(t.behind.get("pass", 0.0) < 0.05, "through: and it comes back when he is gone", str(t.behind)); clean("through")

func over(base: Dictionary, ch: Dictionary) -> Dictionary:
	var d := base.duplicate(true)
	for k: String in ch:
		if ch[k] is Dictionary and d.get(k) is Dictionary: d[k] = over(d[k], ch[k])
		else: d[k] = ch[k]
	return d
func _saves() -> void:
	await fresh(); var good := over(SaveGame.DEFAULTS, {"career": {"0": 3, "1": 2}, "chars": {"mika": {"points": 1, "earned": 3, "up": {"three": 2}}}, "chem": {"lok+mika": 7}, "challenges": {"ast5": 1}, "totals": {"games": 9, "wins": 5}, "htc": {"best": 4}, "last": {"me": "mika", "mode": 2}, "settings": {"level": 3}})
	var cases := {
		"career list": {"career": {"0": []}}, "career text": {"career": {"0": "x"}}, "career range": {"career": {"0": 99, "2": -4, "50": 3, "x": 3}}, "career is a list": {"career": []},
		"up list": {"chars": {"lok": {"points": 1, "earned": 1, "up": []}}}, "up text": {"chars": {"lok": {"points": "a", "earned": [], "up": {"three": "x", "zzz": 5, "speed": 900}}}}, "char list": {"chars": {"lok": []}}, "char unknown": {"chars": {"zzz": {"points": 1, "earned": 1, "up": {}}}}, "points range": {"chars": {"lok": {"points": 9999, "earned": -3, "up": {}}}},
		"chem": {"chem": {"lok+bao": [], "zz+yy": 5, "bao+lok": "x"}}, "challenge": {"challenges": {"zzz": 1, "tri3": []}}, "near": {"challenges": {"ast5": 1}, "near": {"zzz": 1, "tri3": 9, "ast5": 4, "reb6": "x", "pts11": 7, "clean": 1}}, "nearer": {"near": [3]}, "clutch": {"clutch": {"zzz": 2, "last": 9, "two": "x"}}, "totals": {"totals": {"pts": -5, "ast": 1e300}}, "best": {"htc": {"best": -9}}, "contest": {"shoot": {"best": 77, "wins": -1, "played": [], "level": 9}}, "contest list": {"shoot": []},
		"me": {"last": {"me": "zzz"}}, "me without a player": {"last": {"me": "me"}}, "mode": {"last": {"mode": 0}}, "mode high": {"last": {"mode": 50}}, "off": {"last": {"off": 9, "def": -1}}, "court": {"last": {"court": "zzz"}}, "mates": {"last": {"mates": ["zz", "zz"], "mode": 3}}, "mates types": {"last": {"mates": [[], 4], "mode": 3}}, "mates twins": {"last": {"mates": ["bao", "bao"], "mode": 3}}, "mates me": {"last": {"me": "bao", "mates": ["bao"], "mode": 2}}, "time": {"last": {"time": -5, "target": 100000}},
		"level": {"settings": {"level": 50}}, "level low": {"settings": {"level": -1}}, "quality": {"settings": {"quality": 9}}, "ball": {"settings": {"ball": "zzz"}}, "sizes": {"settings": {"touch_size": 900.0, "touch_alpha": -1.0, "text": 50.0, "shake": 1e9, "music": -4.0, "sfx": 1e12, "offset_ms": 1e9}}, "binds": {"settings": {"binds": {"shoot": [], "zzz": 3, "pass": "x"}}}, "mine": {"mine": {"made": true, "body": 5, "name": [], "style": {}, "kit": "x"}}}
	for n: String in cases:
		var bad := over(good, cases[n]); var enc := SaveGame.encode(bad)
		for way: String in ["import", "file"]:
			if way == "import": var why := SaveGame.from_code("SK1." + Marshalls.raw_to_base64(enc.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))); ok(why == "", "2 %s imports" % n, why)
			else: var f := FileAccess.open(SaveGame.path, FileAccess.WRITE); f.store_string(enc); f.close(); SaveGame.load_all()
			var w := "2 %s by %s" % [n, way]; var d: Dictionary = SaveGame.data; var why2 := _legal(d); ok(why2 == "", w + " is legal", why2)
			ok(int(d.career.get("1", 0)) == 2 or cases[n].get("career") is Array, w + " keeps the career"); ok(d.totals.games == 9 and d.totals.wins == 5 and Career.sheet("mika").up.get("three", 0) == 2 and int(d.chem.get("lok+mika", 0)) == 7 and d.challenges.has("ast5"), w + " keeps good progress", str(d.chars, d.chem, d.totals.games))
			if way == "file": continue
			main.apply_settings()
			for s: String in ["menu", "career", "htc", "shoot", "clutch", "duel", "setup", "chars", "challenges", "records", "settings"]: main.screens.go(s); await process_frame; ok(main.screens.box != null and main.screens.box.get_child_count() >= 4, w + ": %s is whole" % s, str(main.screens.box.get_child_count()) if main.screens.box else "none")
			main.screens.quick(); await process_frame; for i in 60: main.run.tick()
			ok(not main.demo and main.run.sim.players.size() == 2 * int(d.last.mode), w + ": a match starts", str(main.run.sim.players.size())); main.to_menu(); await process_frame; clean(w)
	# the good save itself passes through untouched
	var t := JSON.stringify(SaveGame.decode(SaveGame.encode(good)).data, "", true); ok(JSON.stringify(JSON.parse_string(t), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(SaveGame.merge(SaveGame.DEFAULTS, good))), "", true), "2 a good save is not changed", t.left(300))
	var later := good.duplicate(true); later["next"] = {"totals": {"goals": 12}, "season": {"me": "lok", "rows": [[3, 1], [0, 0]]}}; later["fb"] = later.next.duplicate(true); var known := SaveGame.DEFAULTS.has("fb"); later["junk"] = 5; later["huge"] = {"x": "y".repeat(1 << 17)}; var once: Dictionary = SaveGame.decode(SaveGame.encode(later)).data; var twice: Dictionary = SaveGame.decode(SaveGame.encode(once)).data
	if known: ok(twice.fb.totals.goals == 12 and twice.fb.season.is_empty(), "and football, which this version knows, keeps what is right in it")
	else: ok(JSON.stringify(twice.get("fb"), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(later.fb)), "", true), "a football career goes through a version without football")
	ok(JSON.stringify(twice.get("next"), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(later.next)), "", true) and not twice.has("junk") and not twice.has("huge"), "a part of a later version goes through the save unchanged (CR-057)", JSON.stringify(twice.get("next")).left(120)); later.erase("fb"); later.erase("next"); later.erase("junk"); later.erase("huge")
	var lost := SaveGame.decode(SaveGame.encode(over(good, {"chars": {"lok": {"points": 1, "earned": 6, "up": []}}}))).data as Dictionary; ok(lost.chars.has("lok") and lost.chars.lok.earned == 6 and lost.chars.lok.points == 6, "2 unreadable training gives its points back", str(lost.chars.get("lok")))
func num(v: Variant, lo: float, hi: float) -> bool: return (v is int or v is float) and v >= lo and v <= hi
func _legal(d: Dictionary) -> String:
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id) + ["me"]
	for k: Variant in d.career: if not k in range(12).map(func(i: int) -> String: return str(i)) or not num(d.career[k], 0, 3): return "career %s %s" % [k, d.career[k]]
	for k: Variant in d.chars:
		var c: Variant = d.chars[k]; if not k in ids or not c is Dictionary or not c.get("up") is Dictionary or not num(c.get("earned"), 0, 30) or not num(c.get("points"), 0, 30): return "chars %s %s" % [k, c]
		for u: Variant in c.up: if not Roster.KEYS.has(u) or not num(c.up[u], 0, 8): return "up %s" % c.up
	for k: String in d.chem: if not num(d.chem[k], 0, 99) or not k.get_slice("+", 0) in ids or not k.get_slice("+", 1) in ids or k.get_slice("+", 0) >= k.get_slice("+", 1): return "chem %s" % d.chem
	for k: String in d.challenges: if not Career.CHALLENGES.any(func(c: Dictionary) -> bool: return c.id == k) or not num(d.challenges[k], 1, 1): return "challenges"
	for k: String in d.near: if d.challenges.has(k) or not Career.CHALLENGES.any(func(c: Dictionary) -> bool: return c.id == k and num(d.near[k], 1, c.n - 1)): return "near %s" % d.near
	for k: String in d.clutch: if Clutch.by_id(k).is_empty() or not num(d.clutch[k], 1, 3): return "clutch %s" % d.clutch
	for k: String in d.totals: if not num(d.totals[k], 0, 1e9): return "totals " + k
	var l: Dictionary = d.last; var s: Dictionary = d.settings
	if not l.me in ids or l.me == "me" and not MyPlayer.made() or not num(l.mode, 1, 3) or not num(l.off, 0, 2) or not num(l.def, 0, 2) or not num(l.time, 30, 1200) or not num(l.target, 1, 99) or not Career.COURT_NEED.has(l.court): return "last %s" % l
	var seen := [l.me]
	for m: Variant in l.mates: if not m is String or not m in ids or m in seen: return "mates %s" % [l.mates]
	else: seen.append(m)
	if not num(s.level, 0, 4) or not num(s.quality, 0, 2) or not num(s.music, 0, 1) or not num(s.sfx, 0, 1) or not num(s.shake, 0, 1) or not num(s.text, 1, 1.5) or not num(s.touch_size, 0.8, 1.3) or not num(s.touch_alpha, 0.1, 1) or not num(s.offset_ms, -200, 200) or not Career.BALLS.any(func(b: Dictionary) -> bool: return b.id == s.ball): return "settings %s" % s
	return "" if num(d.htc.best, 0, 1e9) else "best"

# ---------------------------------------------------------------- 3 the page or window goes away
func _hide() -> void:
	await fresh(); main.screens.quick(); await frames(); main.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT); ok(paused and main.screens.current == "pause", "3 losing the window pauses", main.screens.current); main.resume()
	main.touch.visible = true; main.touch.mode = "ball"; finger("sprint", true); main.touch.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT); ok(main.touch.held.is_empty(), "3 and lets go of the buttons")
	ok(main.has_method("_page_hidden"), "3 there is a function for the web page to call")
	if main.has_method("_page_hidden"): main.call("_page_hidden", []); ok(paused and main.screens.current == "pause", "3 the page calling it pauses"); main.call("_page_hidden", []); main.resume(); main.to_menu(); main.call("_page_hidden", []); ok(not paused and main.screens.current == "menu", "3 menus are left alone")
	clean("3 hide")

# ---------------------------------------------------------------- 4 runs cannot be saved by leaving
func behind(streak: int) -> Dictionary:
	var run := Career.new_run("lok", ["imani", "bao"]); run.streak = streak; run.cards = ["legs"]; main.start_match(Career.run_match(run)); await frames(); main.run.sim.score = [0, 6]; main.pause(); await frames(); return run
func _streak() -> void:
	await fresh(); var run: Dictionary = await behind(3); SaveGame.data.totals.streak = 5; var b := _find(main.screens, "重新開始"); ok(b != null and b.sub != "", "4 restart warns in hold the court"); b = _find(main.screens, "離開比賽"); ok(b != null and b.sub != "", "4 so does leaving")
	await press("重新開始"); ok(main.cfg.run.streak == 0 and main.cfg.run.cards.is_empty() and run.get("over", false), "4 restart ends the run", str(main.cfg.run)); ok(SaveGame.data.totals.games == 1 and SaveGame.data.totals.wins == 0 and SaveGame.data.totals.streak == 0, "4 and is a loss in the records", str(SaveGame.data.totals)); ok(main.cfg.home == ["lok", "imani", "bao"] and not main.demo and main.run.sim.score == [0, 0], "4 the new run has the same team")
	ok(Career.sheet("lok").earned == 0 and SaveGame.data.chem.is_empty(), "4 giving up earns nothing")
	run = await behind(4); await press("離開比賽"); ok(run.get("over", false) and SaveGame.data.totals.games == 2 and main.screens.current == "menu", "4 leaving is a loss too", str(SaveGame.data.totals.games))
	run = await behind(4); await press("設定"); await press("清除所有紀錄"); await press("確定清除"); ok(not paused and main.demo, "4 erasing during a match leaves it", str(main.screens.current, paused))
	# street road: a restart brings nothing, so nothing can be kept by it
	main.screens.who = "lok"; main.screens.play_stage(0); await frames(); main.run.sim.score = [0, 6]; main.pause(); await frames(); var was := JSON.stringify(SaveGame.data); await press("重新開始"); ok(JSON.stringify(SaveGame.data) == was and main.cfg.kind == "career" and main.run.sim.score == [0, 0] and not main.cfg.has("run"), "4 a stage restart carries nothing over"); main.to_menu(); clean("4 streak")

# ---------------------------------------------------------------- 5 saves that cannot be written
func _store() -> void:
	await fresh(); SaveGame.data.totals.games = 3; var c := SaveGame.to_code(); SaveGame.data.totals.games = 8; SaveGame.path = "user://no_such_folder/x.json"
	var why := SaveGame.from_code(c); ok(why != "", "5 an import that is not stored does not claim success"); ok(SaveGame.data.totals.games == 8, "5 and leaves the progress as it was", str(SaveGame.data.totals.games)); await frames()
	main.screens.toast(""); main.screens.quick(); await frames(); main.run.sim.score = [11, 3]; main.run.sim.finish("TARGET"); main.over_t = 3.3; await frames(4); ok(main.screens.current == "results" and main.screens.toast_l.s != "", "5 a result that is not stored gives a warning", main.screens.toast_l.s)
	main.to_menu(); main.screens.go("wipe"); await frames(); await press("確定清除"); ok(main.screens.toast_l.s != "紀錄已清除" and main.screens.toast_l.s != "", "5 erasing does not claim success either", main.screens.toast_l.s)
	SaveGame.path = "user://test_defects.json"; main.screens.toast(""); ok(SaveGame.store(), "a normal save works"); await frames(); ok(main.screens.toast_l.s == "", "and says nothing", main.screens.toast_l.s)
	var f := FileAccess.open(SaveGame.path, FileAccess.WRITE); f.store_string(JSON.stringify({"v": 99, "sum": "x", "body": "{}"})); f.close(); SaveGame.load_all(); ok(SaveGame.from_code(c) == "" and FileAccess.file_exists(SaveGame.path + ".newer"), "5 a code loaded over a newer save keeps that file"); clean("5 store")

# ---------------------------------------------------------------- two older copies, and saves of older versions (REQ-SAVE-001)
func junk(x: String) -> void: var f := FileAccess.open(SaveGame.path + x, FileAccess.WRITE); f.store_string("zz not json"); f.close()
func games() -> Array: SaveGame.load_all(); return [SaveGame.status, SaveGame.data.totals.games]
func three() -> void:                                   # file 3, first copy 2, second copy 1
	_wipe(); SaveGame.load_all()
	for i in [1, 2, 3]: SaveGame.data.totals.games = i; SaveGame.store()
func _backups() -> void:
	three(); ok(games() == ["OK", 3], "the newest save is used"); junk(""); ok(games() == ["BACKUP", 2], "then the first copy", str(SaveGame.status, SaveGame.data.totals.games)); junk(".bak"); ok(games() == ["BACKUP", 1], "then the second copy", str(SaveGame.status, SaveGame.data.totals.games))
	ok(SaveGame.store() and games() == ["OK", 1], "play goes on from the second copy"); junk(".bak2"); junk(".bak"); junk(""); ok(games() == ["RESET", 0], "all three gone: start again")
	three(); junk(".bak"); SaveGame.load_all(); SaveGame.data.totals.games = 4; SaveGame.store(); junk(""); junk(".bak"); ok(games() == ["BACKUP", 1], "a damaged copy never replaces a good one", str(SaveGame.status, SaveGame.data.totals.games))
	var d := DirAccess.open("user://"); var p := SaveGame.path; var good := SaveGame.encode(SaveGame.DEFAULTS)
	for step in 4:                                       # the program stops after each rename of a save
		three(); var f := FileAccess.open(p + ".tmp", FileAccess.WRITE); f.store_string(good.left(50) if step == 0 else good); f.close()
		if step >= 2: d.rename(p + ".bak", p + ".bak2")
		if step >= 3: d.rename(p, p + ".bak")
		var g := games(); ok(g[1] == 3 and g[0] == ("BACKUP" if step == 3 else "OK"), "stopped at step %d nothing is lost" % step, str(g))
	clean("backups")
const V1 := "SK1.H4sIAAAAAAAAE01T7bKjIAx9F3537qi91mtfZd3pRAjKFMWF0Ps1vvsCiu0vT5LDOUnAX9Yb8c2u7LdjHCyi7dg14CJ8zqeOleFbrQHwEbTGeUAXCXvGuo2tzX0DCHZGEfB7ICxGzRQZZQj8sjFoDCZRfF03EZyyoNQw7ILkyVgFOkQStMNYHolvxR4dRYuY1JBw7N54G2HHJuDgOxaqAmXIFKeYo9T5n78xwMSzhnOTeJMRuA9sZD7iSGT7EBHYAaN+GachlTTKjyI2MakZ8xAOidSc5wDnVGowy/Rhi8mc61jjyb5Xs3DPLajl5YBc3Gv0FQKyPmKND9T7dieftK7F2/s2Q2jjNrmUibP886AVfe9sl2SKtzbiEe5plMQj/KJnoMJgw9OQjOfjDfQyQjpe10fSqZ9dZE05Cv3mDdC+z3httyU9iCN0ZBHuOaMzEn7OUA5woGlHA0zpMssqvjK0Enk2eepb7I+L1Ad6sSPzyGiBA2WPTzVHpWZd2Yk5P4VfpC2rknOo+aVt+rpBXlVSct5WbQ0F53UvoRUFv4AUl0JUPXycK9HAGZv+cm4Bg9AjNL3+B4Sqo7F0AwAA"      # made by 1.0.0-rc.1
func _versions() -> void:
	_wipe(); SaveGame.load_all(); ok(SaveGame.from_code(V1) == "", "a code of version 1 loads"); var d := SaveGame.data; ok(d.totals.games == 12 and d.career["0"] == 3 and d.htc.best == 4 and d.chars.lok.up.three == 3 and d.last.me == "rocco" and is_equal_approx(d.settings.music, 0.4) and d.settings.lang == "zh", "with all its progress", str(d.totals.games, d.career, d.chars))
	var raw := Marshalls.base64_to_raw(V1.substr(4)).decompress_dynamic(1 << 20, FileAccess.COMPRESSION_GZIP).get_string_from_utf8(); var o: Dictionary = JSON.parse_string(raw); ok(o.v == 1.0 and not "lang" in o.body, "it really is version 1", str(o.v))
	_wipe(); var f := FileAccess.open(SaveGame.path, FileAccess.WRITE); f.store_string(raw); f.close(); ok(games() == ["OK", 12], "a file of version 1 loads", str(SaveGame.status)); ok(SaveGame.store() and JSON.parse_string(FileAccess.get_file_as_string(SaveGame.path)).v == SaveGame.VERSION and games() == ["OK", 12], "and is written in the present version")
	ok(SaveGame.VERSION == 3 and SaveGame.migrate({"settings": {"music": 1.0}}, 1).settings == {"music": 1.0, "lang": "zh"} and SaveGame.migrate({"settings": {"lang": "en"}}, 2).settings.lang == "en" and SaveGame.migrate({"settings": 5}, 1).settings == 5, "one step per version, only where it applies")
	for v: Variant in [0, -3]: ok(not SaveGame.decode(JSON.stringify({"v": v, "sum": o.sum, "body": o.body})).ok, "version %s does not exist" % v)
	clean("versions")

# A code cut short, or with other last characters, once froze the game for good. If that returns, this test never ends.
func _cut_codes() -> void:
	_wipe(); SaveGame.load_all(); var let_in := 0; var tried := 0
	for g in 6:                                          # several contents, so that codes end with no, one and two "="
		SaveGame.data.totals.games = [7, 70, 700, 7000, 70000, 5][g]; var c := SaveGame.to_code(); var raw := Marshalls.base64_to_raw(c.substr(4)); SaveGame.data.totals.games = 41; var l: Array[String] = []
		for n in range(1, raw.size(), 1 if g == 0 else 9): l.append("SK1." + Marshalls.raw_to_base64(raw.slice(0, n)))
		for n in range(1, 13): l.append("SK1." + Marshalls.raw_to_base64(raw.slice(0, raw.size() - n))); for a: String in "ABDwz9+/=": l.append(c.left(c.length() - n) + a + c.substr(c.length() - n + 1))
		for x in l:
			tried += 1
			if x != c and SaveGame.from_code(x) == "" and SaveGame.data.totals.games != [7, 70, 700, 7000, 70000, 5][g]: let_in += 1
			SaveGame.data.totals.games = 41
	ok(tried > 1000 and let_in == 0, "a code cut anywhere, or with a wrong end, gets an answer", str(tried, " ", let_in)); clean("cut codes")

# ---------------------------------------------------------------- 6 after the tutorial
func _coach() -> void:
	await fresh(); main.screens.tutorial(); await frames(); var co := main.coach; co.i = Coach.STEPS.size() - 1; co._hit(); var n := 0
	while main.screens.current != "tutorial_done" and n < 4000: await process_frame; n += 1
	ok(main.screens.current == "tutorial_done", "the tutorial ends"); log.n = 0
	for t: String in ["CATCH", "SHOT", "MOVE", "PASS"]: main.run.happened.emit({"type": t, "who": 0, "from": 1, "tc": 0, "ms": 0.0, "c": 0.0, "pts": 2, "kind": 0, "to": 1})
	ok(not main.run.happened.is_connected(co._on), "6 the coach stops listening"); clean("6 coach"); main.to_menu()
	await fresh(); main.screens.tutorial(); await frames(); ok(main.hud.hint != "", "6 the coach speaks"); main.screens.practice(); await frames(); ok(main.hud.hint == "", "6 another match does not keep his word (CR-157)", main.hud.hint); clean("6 word"); main.to_menu()

# ---------------------------------------------------------------- 7 the screen key
func _call() -> void:
	await fresh(); var h := []
	for on in [false, true]:                             # without the ball the key changes nothing at all: there is no switch on defence
		var r := MatchRunner.new(); r.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [2, 2, 2, 2, 2, 2], 12, {"human": 0, "first": 1}); r.human_input = func(it: Intent) -> void: it.call_screen = on and r.sim.owner != 0
		for i in 1200: r.tick()
		h.append(r.sim.state_hash()); r.free()
	ok(h[0] == h[1], "7 the key does nothing off the ball"); main.screens.go("keys"); await frames(); var words := PackedStringArray()
	for l in main.screens.box.get_children(): if l is Label: words.append(l.text)
	ok(not "換人" in "".join(words) and "叫掩護" in "".join(words), "7 so its label does not promise it", " ".join(words)); clean("7 key")

# ---------------------------------------------------------------- 8 clipboard
func _copy() -> void:
	await fresh(); main.screens.go("records"); await frames(); await press("複製存檔碼"); var sure := DisplayServer.clipboard_get() == SaveGame.to_code(); print("      clipboard readable here: ", sure)
	ok(main.screens.toast_l.s.begins_with("已複製") == sure, "8 success is only claimed when it was checked", main.screens.toast_l.s); clean("8 copy")

# ---------------------------------------------------------------- Back
func _back() -> void:
	await fresh(); SaveGame.data.mine = {"made": true, "body": "chiu"}
	for x: Array in [["title", "title"], ["menu", "title"], ["career", "menu"], ["htc", "menu"], ["shoot", "menu"], ["clutch", "menu"], ["duel", "menu"], ["setup", "menu"], ["rules", "setup"], ["chars", "menu"], ["challenges", "menu"], ["records", "menu"], ["settings", "menu"], ["mine", "chars"], ["credits", "settings"], ["keys", "settings"], ["wipe", "settings"], ["tutorial_done", "menu"]]:
		main.screens.go(x[0]); await frames(); main.screens.back(); await frames(); ok(main.screens.current == x[1] and main.demo and not paused, "Back from %s" % x[0], main.screens.current)
	main.screens.go("stage", 0); await frames(); main.screens.back(); ok(main.screens.current == "career", "Back from stage", main.screens.current)
	# with a match waiting, every way out of the settings leads back to the pause
	main.screens.quick(); await frames(); main.pause(); await frames()
	for x: String in ["settings", "keys", "credits", "wipe"]:
		main.screens.go("settings"); await frames(); if x != "settings": main.screens.go(x); await frames(); main.screens.back(); await frames(); ok(main.screens.current == "settings", "Back from %s in a pause" % x, main.screens.current)
		main.screens.back(); await frames(); ok(main.screens.current == "pause" and paused and not main.demo, "Back from settings in a pause", main.screens.current)
	main.screens.back(); ok(main.screens.current == "none" and not paused, "Back from pause resumes")
	# results, breakdown, clip, card
	var run := Career.new_run("lok", ["imani", "bao"]); main.start_match(Career.run_match(run)); await frames(); for i in 900: main.run.tick()
	main.run.sim.score = [7, 0]; main.run.sim.finish("TARGET"); main.over_t = 3.3; await frames(4); var res: Dictionary = main.screens.ctx; res.tape = [{"k": "lost", "t": "x", "d": "y", "tick": 600}]; main.screens.go("results", res); await frames()
	await press("賽後拆解"); ok(main.screens.current == "tape", "breakdown opens"); await press("看片段"); ok(main.screens.current == "clip", "clip opens"); main.screens.back(); await frames(); ok(main.screens.current == "tape", "Back from a breakdown clip", main.screens.current); main.screens.back(); ok(main.screens.current == "results", "Back from the breakdown", main.screens.current); await frames()
	if not res.rec.marks.is_empty(): await press("精彩重播"); main.screens.back(); await frames(); ok(main.screens.current == "results", "Back from the highlights", main.screens.current)
	await press("選街頭卡"); main.screens.back(); await frames(); ok(main.screens.current == "results" and _find(main.screens, "選街頭卡") != null, "Back from the cards does not end the run", main.screens.current)
	main.screens.back(); await frames(); ok(main.screens.current == "menu", "Back from the results", main.screens.current); clean("Back")
