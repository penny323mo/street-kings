class_name ExtraScreens
extends MoreScreens
## My player, the after-match breakdown and save codes.
func _s_chars() -> void:
	super(); var a := area(); btn(Tx.s("mine.make") if not MyPlayer.made() else Tx.s("mine.edit"), Vector2(a.end.x - 370, a.position.y + 4), func() -> void: go("mine"), Vector2(226, 48), "", Kit.TEAL).fsize = 20
func _s_mine() -> void:
	head(Tx.s("mine.title")); var a := area(); var s := MyPlayer.saved(); var x := a.position.x + 350; var y := a.position.y + 80
	var put := func(k: String, v: Variant) -> void: s[k] = v; s.made = true; SaveGame.data.mine = s; SaveGame.store(); go("mine", k)
	var d := MyPlayer.data(s); char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(MyPlayer.ID)
	var rows := [["name", Tx.s("mine.name"), MyPlayer.NAMES, s.name], ["body", Tx.s("mine.body"), Roster.LIST.map(func(c: Dictionary) -> String: return Tx.s("mine.body_n", ["%.2f" % c.height, c.mass])), Roster.LIST.find_custom(func(c: Dictionary) -> bool: return c.id == s.body)], ["style", Tx.s("mine.style"), MyPlayer.STYLES.map(func(c: Dictionary) -> String: return Tx.s("style_t." + c.id)), s.style], ["kit", Tx.s("mine.kit"), MyPlayer.KITS.map(func(c: Array) -> String: return Tx.s("kit." + c[0])), s.kit]]
	for i in rows.size():
		var r: Array = rows[i]; var b := pick(r[1], x + (i % 2) * 410, y + (i / 2) * 64, r[2], r[3], func(k: int) -> void: put.call(r[0], Roster.LIST[k].id if r[0] == "body" else k), 396)
		if r[0] == str(ctx): first = b
	lab(Tx.s("mine.traits", [4, s.traits.size()]), Vector2(x, y + 140), 20, Kit.GOLD, Kit.bold); var tw := minf((a.end.x - x) / 5.0, 190.0)
	for i in MyPlayer.TRAITS.size():
		var t: Dictionary = MyPlayer.TRAITS[i]; var on: bool = t.id in s.traits
		var b := btn(Tx.s("trait." + t.id), Vector2(x + (i % 5) * tw, y + 172 + (i / 5) * 72), func() -> void:
			var l: Array = s.traits.duplicate(); if on: l.erase(t.id)
			elif l.size() < 4: l.append(t.id)
			else: toast(Tx.s("mine.full", [4])); return
			put.call("traits", l), Vector2(tw - 6, 64), Tx.s("mine.trait_d", [Tx.s("short." + t.up), Tx.s("short." + t.dn), t.n])); b.on = on; b.fsize = 20
	var txt := PackedStringArray()
	for g: String in Career.GROW + ["strength"]: txt.append("%s %d" % [Tx.s("rate." + g), d[g]])
	lab(Tx.s("gap").join(txt.slice(0, 7)) + "\n" + Tx.s("gap").join(txt.slice(7)), Vector2(x, y + 336), 20, Kit.MIST); lab(Tx.s("mine.total", [MyPlayer.total(d)]), Vector2(x, y + 408), 19, Kit.GREY)
	btn(Tx.s("mine.use"), Vector2(a.end.x - 300, a.end.y - 76), func() -> void: s.made = true; SaveGame.data.mine = s; SaveGame.data.last.me = MyPlayer.ID; who = MyPlayer.ID; SaveGame.store(); go("setup"), Vector2(300, 74), "", Kit.TEAL)

func _s_settings() -> void:
	super(); var a := area(); btn(Tx.s("set.credits"), Vector2(a.end.x - 300, a.position.y + 4), func() -> void: go("credits"), Vector2(156, 48)).fsize = 20
## What was chosen is still on its way (CR-064). It begins by itself when it has come.
func _s_wait() -> void:
	var need: Array = ctx.need; Packs.want(need); _behind(PROCESS_MODE_DISABLED)          # the map or the street behind takes no taps
	mid(ctx.title, size.y * 0.24, 900.0, 46, Kit.MIST, Kit.bold); var say := lab("", Vector2(size.x / 2 - 450, size.y * 0.54), 24, Kit.MIST, Kit.body, 900.0); say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := Control.new(); bar.mouse_filter = MOUSE_FILTER_IGNORE; add(bar, Vector2(size.x / 2 - 260, size.y * 0.44)); bar.size = Vector2(520, 16)
	bar.draw.connect(func() -> void: Kit.panel(bar, Rect2(0, 0, 520, 16), Color(Kit.MIST, 0.18)); var w := 520.0 * clampf(Packs.share(need), 0.0, 1.0); if w > 8.0: Kit.panel(bar, Rect2(0, 0, w, 16), Kit.ORANGE))
	btn(Tx.s("wait.stop"), Vector2(size.x / 2 - 150, size.y * 0.70), back, Vector2(300, 70))
	var t := Timer.new(); t.wait_time = 0.2; t.autostart = true; box.add_child(t); var here := box; var left := [need.filter(func(p: String) -> bool: return not Packs.has(p)).size()]
	var look := func() -> void:
		if here != box: return
		if Packs.here(need): var then: Callable = ctx.then; _behind(PROCESS_MODE_INHERIT); go("none"); then.call(); return
		var n := need.filter(func(p: String) -> bool: return not Packs.has(p)).size(); if n < left[0]: left[0] = n; Packs.want(need)          # the next of them to the front
		var p := Packs.share(need); bar.queue_redraw(); say.text = Tx.s("wait.off") if Packs.offline() else (Tx.s("wait.bad") if p < 0.0 else Tx.s("wait.on", [floori(clampf(p, 0.0, 1.0) * 100.0)]))
	t.timeout.connect(look); look.call_deferred()
func _behind(m: ProcessMode) -> void: for n: Node in [main.map, main.street]: if n != null: n.process_mode = m
func _s_credits() -> void:
	head(Tx.s("set.credits")); var a := area(); var t := RichTextLabel.new(); add(t, a.position + Vector2(20, 74)); t.size = a.size - Vector2(40, 84); t.focus_mode = Control.FOCUS_ALL; t.scroll_active = true
	t.add_theme_font_override("normal_font", Kit.body); t.add_theme_font_size_override("normal_font_size", 20); t.add_text(Tx.s("credits.intro") + "\n\n")
	t.push_font(ThemeDB.fallback_font, 15); t.add_text(FileAccess.get_file_as_string("res://assets/licences.txt") + "\n\nGODOT ENGINE\n" + Engine.get_license_text() + "\nComponents of the engine\n")
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts: t.add_text("%s: %s (%s)\n" % [c.name, "; ".join(p.copyright), p.license])
	var l := Engine.get_license_info()
	for k: String in l: t.add_text("\n" + k + "\n" + l[k] + "\n")
	t.pop(); t.gui_input.connect(func(e: InputEvent) -> void: var b := t.get_v_scroll_bar(); b.value += (float(e.is_action_pressed("ui_down", true)) - float(e.is_action_pressed("ui_up", true))) * 80.0)

func _s_tape() -> void:
	var r: Dictionary = ctx; head(Tx.s("tape.title")); var a := area(); var y := a.position.y + 96; var l: Array = r.tape
	for f: Dictionary in l:
		lab(f.t, Vector2(a.position.x + 30, y), 32, Kit.GOLD, Kit.bold); lab(f.d, Vector2(a.position.x + 30, y + 50), 23, Kit.MIST, null, 720)
		var b := btn(Tx.s("tape.watch"), Vector2(a.end.x - 250, y + 8), func() -> void: main.play_highlights(r.rec, r, r.cfg.get("court", "macau"), [{"tick": f.tick, "v": 1.0, "t": f.t, "who": 0}], "tape"), Vector2(230, 64), "", Kit.TEAL); if f == l[0]: first = b
		y += 150

func _s_records() -> void:
	super(); var a := area(); var y := a.end.y - 64; lab(Tx.s("code.hint"), Vector2(a.position.x + 20, y - 34), 18, Kit.GREY)
	first = btn(Tx.s("code.copy"), Vector2(a.position.x + 20, y), _copy_code, Vector2(260, 56), "", Kit.TEAL)
	btn(Tx.s("code.paste"), Vector2(a.position.x + 296, y), _load_code, Vector2(260, 56))
## A browser may refuse the clipboard and never says so; only what can be read back is called copied.
func _copy_code() -> void:
	var c := SaveGame.to_code(); DisplayServer.clipboard_set(c)
	if not OS.has_feature("web") and DisplayServer.clipboard_get() == c: toast(Tx.s("code.copied"))
	else: toast(Tx.s("code.asked"), 6.0)
func _load_code() -> void:
	var c := str(JavaScriptBridge.eval("window.prompt(%s) || ''" % JSON.stringify(Tx.s("code.prompt")))) if OS.has_feature("web") else DisplayServer.clipboard_get()
	var why := SaveGame.from_code(c); if why == "": main.apply_settings(); go("records")
	toast(Tx.s("code.loaded") if why == "" else why)
func back() -> void:
	match current:
		"mine": main.sound.play("ui_back", 0.6); who = MyPlayer.ID; go("chars")
		"wear": main.sound.play("ui_back", 0.6); go("chars")
		"tape": go("results", ctx)
		"credits": go("settings")
		"wait":
			main.sound.play("ui_back", 0.6); _behind(PROCESS_MODE_INHERIT)
			go(ctx.from, ctx.ctx)
		_: super()
