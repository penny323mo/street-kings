class_name ExtraScreens
extends MoreScreens
## My player, the after-match breakdown and save codes.
func _s_chars() -> void:
	super(); var a := area(); btn("自創球員" if not MyPlayer.made() else "修改我的球員", Vector2(a.end.x - 370, a.position.y + 4), func() -> void: go("mine"), Vector2(226, 48), "", Kit.TEAL).fsize = 20
func _s_mine() -> void:
	head("我的球員"); var a := area(); var s := MyPlayer.saved(); var x := a.position.x + 350; var y := a.position.y + 80
	var put := func(k: String, v: Variant) -> void: s[k] = v; s.made = true; SaveGame.data.mine = s; SaveGame.store(); go("mine", k)
	var d := MyPlayer.data(s); char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(MyPlayer.ID)
	var rows := [["name", "名字", MyPlayer.NAMES, s.name], ["body", "體型", Roster.LIST.map(func(c: Dictionary) -> String: return "%.2f 米　%d 公斤" % [c.height, c.mass]), Roster.LIST.find_custom(func(c: Dictionary) -> bool: return c.id == s.body)], ["style", "球風", MyPlayer.STYLES.map(func(c: Dictionary) -> String: return c.t), s.style], ["kit", "球衣", MyPlayer.KITS.map(func(c: Array) -> String: return c[0]), s.kit]]
	for i in rows.size():
		var r: Array = rows[i]; var b := pick(r[1], x + (i % 2) * 410, y + (i / 2) * 64, r[2], r[3], func(k: int) -> void: put.call(r[0], Roster.LIST[k].id if r[0] == "body" else k), 396)
		if r[0] == str(ctx): first = b
	lab("特質（最多四項，一加一減）　已選 %d" % s.traits.size(), Vector2(x, y + 140), 20, Kit.GOLD, Kit.bold); var names := {}
	for g: Array in Career.GROW + [["strength", "力量"]]: names[g[0]] = g[1]
	for i in MyPlayer.TRAITS.size():
		var t: Dictionary = MyPlayer.TRAITS[i]; var on: bool = t.id in s.traits
		var b := btn(t.t, Vector2(x + (i % 5) * 166, y + 172 + (i / 5) * 72), func() -> void:
			var l: Array = s.traits.duplicate(); if on: l.erase(t.id)
			elif l.size() < 4: l.append(t.id)
			else: toast("最多四項特質"); return
			put.call("traits", l), Vector2(160, 64), "%s＋%d　%s－%d" % [names[t.up], t.n, names[t.dn], t.n]); b.on = on; b.fsize = 20
	var txt := PackedStringArray()
	for g: Array in Career.GROW + [["strength", "力量"]]: txt.append("%s %d" % [g[1], d[g[0]]])
	lab("　".join(txt.slice(0, 7)) + "\n" + "　".join(txt.slice(7)), Vector2(x, y + 336), 20, Kit.MIST); lab("總能力 %d，任何組合都一樣。成長只能靠比賽取得。" % MyPlayer.total(d), Vector2(x, y + 408), 19, Kit.GREY)
	btn("用這名球員", Vector2(a.end.x - 300, a.end.y - 76), func() -> void: s.made = true; SaveGame.data.mine = s; SaveGame.data.last.me = MyPlayer.ID; who = MyPlayer.ID; SaveGame.store(); go("setup"), Vector2(300, 74), "", Kit.TEAL)

func _s_settings() -> void:
	super(); var a := area(); btn("製作資料", Vector2(a.end.x - 300, a.position.y + 4), func() -> void: go("credits"), Vector2(156, 48)).fsize = 20
func _s_credits() -> void:
	head("製作資料"); var a := area(); var t := RichTextLabel.new(); add(t, a.position + Vector2(20, 74)); t.size = a.size - Vector2(40, 84); t.focus_mode = Control.FOCUS_ALL; t.scroll_active = true
	t.add_theme_font_override("normal_font", Kit.body); t.add_theme_font_size_override("normal_font_size", 20); t.add_text("街頭王者　原創角色、球場、音樂及音效。動作資料來自 CMU 動作捕捉資料庫，其餘來源如下。\n\n")
	t.push_font(ThemeDB.fallback_font, 15); t.add_text(FileAccess.get_file_as_string("res://assets/licences.txt") + "\n\nGODOT ENGINE\n" + Engine.get_license_text() + "\nComponents of the engine\n")
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts: t.add_text("%s: %s (%s)\n" % [c.name, "; ".join(p.copyright), p.license])
	var l := Engine.get_license_info()
	for k: String in l: t.add_text("\n" + k + "\n" + l[k] + "\n")
	t.pop(); t.gui_input.connect(func(e: InputEvent) -> void: var b := t.get_v_scroll_bar(); b.value += (float(e.is_action_pressed("ui_down", true)) - float(e.is_action_pressed("ui_up", true))) * 80.0)

func _s_tape() -> void:
	var r: Dictionary = ctx; head("賽後拆解"); var a := area(); var y := a.position.y + 96; var l: Array = r.tape
	for f: Dictionary in l:
		lab(f.t, Vector2(a.position.x + 30, y), 32, Kit.GOLD, Kit.bold); lab(f.d, Vector2(a.position.x + 30, y + 50), 23, Kit.MIST, null, 720)
		var b := btn("看片段", Vector2(a.end.x - 250, y + 8), func() -> void: main.play_highlights(r.rec, r, r.cfg.get("court", "macau"), [{"tick": f.tick, "v": 1.0, "t": f.t, "who": 0}], "tape"), Vector2(230, 64), "", Kit.TEAL); if f == l[0]: first = b
		y += 150

func _s_records() -> void:
	super(); var a := area(); var y := a.end.y - 64; lab("存檔碼：換瀏覽器、換網址或換裝置時用來搬進度。網頁版的存檔可能被瀏覽器清除。", Vector2(a.position.x + 20, y - 34), 18, Kit.GREY)
	first = btn("複製存檔碼", Vector2(a.position.x + 20, y), _copy_code, Vector2(260, 56), "", Kit.TEAL)
	btn("貼上存檔碼", Vector2(a.position.x + 296, y), _load_code, Vector2(260, 56))
## A browser may refuse the clipboard and never says so; only what can be read back is called copied.
func _copy_code() -> void:
	var c := SaveGame.to_code(); DisplayServer.clipboard_set(c)
	if not OS.has_feature("web") and DisplayServer.clipboard_get() == c: toast("已複製存檔碼")
	else: toast("已要求複製。請先貼到別處，確定有內容。", 6.0)
func _load_code() -> void:
	var c := str(JavaScriptBridge.eval("window.prompt('貼上存檔碼（會取代目前紀錄）') || ''")) if OS.has_feature("web") else DisplayServer.clipboard_get()
	var why := SaveGame.from_code(c); if why == "": main.apply_settings(); go("records")
	toast("已載入存檔" if why == "" else why)
func back() -> void:
	match current:
		"mine": main.sound.play("ui_back", 0.6); who = MyPlayer.ID; go("chars")
		"tape": go("results", ctx)
		"credits": go("settings")
		_: super()
