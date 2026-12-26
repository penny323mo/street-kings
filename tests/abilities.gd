extends SceneTree
## CR-100: the pages of abilities in both sports. What a button shows is what the save says; the + is there only while a point can go there; a notice never lies on something that can be pressed. godot --headless --path game -s ../tests/abilities.gd
var done := 0
var fails := 0
var main: Main
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n := 3) -> void: for i in n: await process_frame
func all() -> Array: return main.screens.box.get_children().filter(func(c: Node) -> bool: return c is AbilityButton)
func one(name_: String) -> AbilityButton:
	for b: AbilityButton in all(): if b.sub == name_: return b
	return null
func _go() -> void:
	SaveGame.path = "user://abilities_test.json"
	for q in DirAccess.get_files_at("user://"): if q.begins_with("abilities_test"): DirAccess.remove_absolute("user://" + q)
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; root.size = Vector2i(1558, 720); main = Main.new(); root.add_child(main); await frames(4)
	for foot: bool in [false, true]:
		var page := "fb_chars" if foot else "chars"; var tag := page + ": "
		var word := func(k: String) -> String: return FbText.s("grow." + k) if foot else Tx.s("rate." + k)
		var grow: Array = FbCareer.GROW if foot else Career.GROW; var key: String = grow[0]
		var sheet := func() -> Dictionary: return FbCareer.sheet("lok") if foot else Career.sheet("lok")
		var worth := func(k: String) -> int: return FbCareer.rated("lok").fb[k] if foot else Career.rated("lok")[k]
		main.screens.who = "lok"; main.screens.go(page); await frames(); ok(all().size() == 12, tag + "twelve abilities"); ok(all().all(func(b: AbilityButton) -> bool: return not b.can), tag + "without a point there is no +")
		for k: String in grow: var b := one(word.call(k)); ok(b != null and b.value == worth.call(k) and b.grown == 0 and b.most <= 99, tag + "shows " + k)
		one(word.call(key)).pressed.emit(); await frames(); ok(main.screens.toast_l.s == Tx.s("chars.none") and sheet.call().up.is_empty(), tag + "it says where points come from", main.screens.toast_l.s)
		if foot: FbCareer.earn("lok", 10)
		else: Career.put("lok", {"points": 10, "earned": 10, "up": {}})
		main.screens.go(page); await frames(); ok(all().any(func(b: AbilityButton) -> bool: return b.can), tag + "with points there is a +"); var was: int = worth.call(key); var steps := 0
		while one(word.call(key)).can and steps < 12: one(word.call(key)).pressed.emit(); steps += 1; await frames(2)
		var b := one(word.call(key)); ok(steps == mini(8, 99 - was) and b.value == was + steps and b.grown == steps and b.value == b.most, tag + "a + is there as long as it goes further", "%d steps, %d of %d" % [steps, b.value, b.most]); ok(main.screens.first == b, tag + "the same ability is chosen afterwards")
		b.pressed.emit(); await frames(); ok(main.screens.toast_l.s == Tx.s("chars.top", [word.call(key)]) and int(sheet.call().points) == 10 - steps, tag + "at the end it says so and takes nothing", main.screens.toast_l.s)
		var w := clampf(Kit.width(main.screens.toast_l.s, 20) + 60.0, 320.0, main.screens.size.x - 40.0); var plate := Rect2(main.screens.size.x / 2 - w / 2, Kit.safe(main.screens).position.y + 8.0, w, 48.0)
		var under: Array = main.screens.box.get_children().filter(func(c: Node) -> bool: return c is SlantButton and Rect2(c.position, c.size).intersects(plate)).map(func(c: SlantButton) -> String: return c.label); ok(under.is_empty(), tag + "the notice lies on nothing that can be pressed", str(under))
		await create_timer(0.2).timeout; main.screens.back(); await frames(2); ok(main.screens.toast_l.t >= main.screens.toast_l.len, tag + "and is gone on the next page")
	main.queue_free(); await frames(3); print("abilities: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
