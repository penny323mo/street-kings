extends SceneTree
## Only a controller, from the title to a finished match and another one (UI-003, INPUT-005), and every page: can each button be reached with the
## direction pad, and does B lead out? A made-up controller: joypad events, no real device.  With `part=stops`: a match broken off 20 times in each way (SAVE-003).
## godot --headless --fixed-fps 60 --path game -s ../tests/pad_flow.gd -- [part=pages|basketball|football|stops]   exit 1 on failure
const PAGES := ["menu", "career", "htc", "clutch", "shoot", "duel", "chars", "mine", "wear", "rules", "settings", "keys", "credits", "wipe", "records", "challenges", "cheers", "arts", "setup", "world",
	"fb_league", "fb_hold", "fb_called", "fb_duel", "fb_train", "fb_chars", "fb_feats", "fb_rules", "fb_records", "fb_setup"]
var main: Main
var passed := 0
var fails := 0
var part := ""
var rng := RandomNumberGenerator.new()
func ok(c: bool, n: String, info := "") -> void:
	if c: passed += 1
	else: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("part="): part = a.substr(5)
	rng.seed = 5; _go.call_deferred()
func frames(n := 2) -> void: for i in n: await process_frame
func button(b: JoyButton, on: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; e.pressure = float(on); Input.parse_input_event(e)
func axis(a: JoyAxis, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
func tap(b: JoyButton) -> void: button(b, true); await frames(3); button(b, false); await frames(3)
func fresh(sport: String) -> void:
	if main: main.queue_free(); paused = false; await frames(4)
	SaveGame.path = "user://test_pad.json"
	for x: String in ["", ".bak", ".bak2", ".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	main = Main.new(); root.add_child(main); SaveGame.data.flags.tutorial = true; SaveGame.data.last.sport = sport; await frames(8)          # it reads the file when it starts
func focusable(n: Node, out: Array) -> void:
	if n is Control and n.focus_mode == Control.FOCUS_ALL and n.is_visible_in_tree() and not n.is_queued_for_deletion() and not (n is BaseButton and n.disabled): out.append(n)
	for c in n.get_children(): focusable(c, out)
func label(c: Node) -> String: return "%s '%s'" % [c.get_class() if c.get_script() == null else c.get_script().get_global_name(), c.get("label") if "label" in c else ""]
func pages() -> void:
	for sport: String in ["basketball", "football"]:
		await fresh(sport); await frames(30); await tap(JOY_BUTTON_A); ok(main.screens.current == "menu", sport + ": any button leaves the title", main.screens.current)
		for q: String in PAGES:
			if q.begins_with("fb_") != (sport == "football") and q != "menu": continue
			main.to_menu(); await frames(4); main.screens.go(q); await frames(6); if root.gui_get_focus_owner() == null: await tap(JOY_BUTTON_DPAD_DOWN)
			var all := []; focusable(main.screens.box, all); var at := root.gui_get_focus_owner(); ok(at != null, q + ": something is chosen when it opens")
			if at == null: continue
			var seen := {at: true}; var todo: Array = [at]
			while not todo.is_empty():
				var c: Control = todo.pop_back()
				for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: var o := c.find_valid_focus_neighbor(side); if o and not seen.has(o): seen[o] = true; todo.append(o)
			var lost := all.filter(func(c: Control) -> bool: return not seen.has(c)); ok(lost.is_empty(), q + ": every button can be reached", "%d of %d not: %s" % [lost.size(), all.size(), ", ".join(lost.slice(0, 4).map(label))])
			await tap(JOY_BUTTON_B); ok(main.screens.current != q or q == "menu", q + ": B leads out", main.screens.current)
## the match itself: the stick towards somewhere, now and then a button; nothing here has to be good play
func play(n: int) -> void:
	var held := -1
	for i in n:
		if main.screens.current != "none": break
		if i % 40 == 0: var d := Vector2.from_angle(rng.randf() * TAU); axis(JOY_AXIS_LEFT_X, d.x); axis(JOY_AXIS_LEFT_Y, d.y)
		if i % 25 == 0: held = [JOY_BUTTON_X, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_X][rng.randi() % 5]; button(held, true)
		if i % 25 == 14 and held >= 0: button(held, false); held = -1
		await process_frame
	if held >= 0: button(held, false)
	axis(JOY_AXIS_LEFT_X, 0.0); axis(JOY_AXIS_LEFT_Y, 0.0); await frames(2)
func to_match(sport: String) -> void:
	await fresh(sport); await frames(30); await tap(JOY_BUTTON_A); await frames(20)
	ok(main.screens.current == "menu", sport + ": the menu", main.screens.current); await tap(JOY_BUTTON_A)          # the big button is the one chosen
	for i in 900:
		if not main.demo and main.screens.current == "none" and main.versus == null: break
		if i % 60 == 59: await tap(JOY_BUTTON_A)
		await process_frame
	ok(not main.demo and main.screens.current == "none" and (main.fb != null) == (sport == "football"), sport + ": A on the menu starts a match of this sport", main.screens.current)
func whole(sport: String) -> void:
	await to_match(sport); await tap(JOY_BUTTON_START); ok(main.paused and main.screens.current == "pause", sport + ": START stops the match"); await tap(JOY_BUTTON_START); ok(not main.paused, sport + ": START goes on")
	var end := "results" if sport == "basketball" else "fb_results"; var n := 0
	while main.screens.current != end and n < 200:
		n += 1; await play(300)
		if main.screens.current in ["clip", "fb_clip", "tape"]: await tap(JOY_BUTTON_A); await frames(60)
		elif main.screens.current == "none" and main.paused: await tap(JOY_BUTTON_START)
		else: await frames(10)
	ok(main.screens.current == end, sport + ": the match ends at its result", main.screens.current); print("     %s: %d pieces of 5 s" % [sport, n]); await frames(240)
	var again := false; var all := []; focusable(main.screens.box, all); print("     buttons there: ", ", ".join(all.map(label)))
	for i in 12:
		var f := root.gui_get_focus_owner(); if f and str(f.get("label")).begins_with("再"): again = true; break
		await tap([JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP][i % 4])
	ok(again, sport + ": once more can be chosen"); await tap(JOY_BUTTON_A); await frames(60); ok(main.screens.current == "none" and not main.demo, sport + ": and begins", main.screens.current)
## SAVE-003: a call, another window, another tab
func stops(sport: String) -> void:
	await to_match(sport); await play(200)
	for w: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED]:
		var good := 0; var why := ""
		for i in 20:
			if main.screens.current != "none": await play(1); if main.screens.current != "none": why = "page " + main.screens.current; break
			button(JOY_BUTTON_X, true); axis(JOY_AXIS_LEFT_X, 1.0); await frames(4); var s: Object = main.fb.run.sim if main.fb else main.run.sim; var t: int = s.tick
			root.propagate_notification(w); await frames(3); var t1: int = s.tick; var sc0 := str(s.score); await frames(25); var stood: bool = main.paused and s.tick == t1 and t1 - t <= 24 * 3
			var sc2 := str(s.score); button(JOY_BUTTON_X, false); axis(JOY_AXIS_LEFT_X, 0.0); await frames(2); await tap(JOY_BUTTON_START); await frames(2); var free_ := not Input.is_joy_button_pressed(0, JOY_BUTTON_X); var t2: int = s.tick; var wait := 0
			while s.tick == t2 and wait < 120: wait += 1; await process_frame          # a match may stand for a moment by itself, after a basket
			if stood and free_ and not main.paused and s.tick > t2 and sc2 == sc0: good += 1
			else: why = "stood %s, free %s, paused %s, ticks %d %d, score %s %s" % [stood, free_, main.paused, t2, s.tick, sc0, sc2]
			await play(40)
		ok(good >= 20, "%s: stopped and went on 20 times, kind %d" % [sport, w], "%d; %s" % [good, why])
func _go() -> void:
	if part in ["", "pages"]: await pages()
	for sport: String in ["basketball", "football"]:
		if part in ["", sport]: await whole(sport)
		if part in ["", "stops"]: await stops(sport)
	print("pad_flow: %d passed, %d failed" % [passed, fails]); quit(1 if fails else 0)
