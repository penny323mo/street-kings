class_name ExtraScreens
extends MoreScreens
## My player, the after-match breakdown and save codes.
func _s_chars() -> void:
	super(); var a := area(); btn(Tx.s("mine.make") if not MyPlayer.made() else Tx.s("mine.edit"), Vector2(a.end.x - 370, a.position.y + 4), func() -> void: go("mine"), Vector2(226, 48), "", Kit.TEAL).fsize = 20
func _s_mine() -> void:
	head(Tx.s("mine.title")); var a := area(); var s := MyPlayer.saved(); var x := a.position.x + 350; var y := a.position.y + 80
	var put := func(k: String, v: Variant) -> void: s[k] = v; s.made = true; SaveGame.data.mine = s; SaveGame.store(); go("mine", k)
	var d := MyPlayer.data(s); char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(MyPlayer.ID)
	var rows := [["name", Tx.s("mine.name"), MyPlayer.NAMES, s.name], ["body", Tx.s("mine.body"), Roster.LIST.map(func(c: Dictionary) -> String: return Tx.s("meters", ["%.2f" % c.height])), Roster.LIST.find_custom(func(c: Dictionary) -> bool: return c.id == s.body)], ["style", Tx.s("mine.style"), MyPlayer.STYLES.map(func(c: Dictionary) -> String: return Tx.s("style_t." + c.id)), s.style], ["kit", Tx.s("mine.kit"), MyPlayer.KITS.map(func(c: Array) -> String: return Tx.s("kit." + c[0])), s.kit]]
	var w := a.end.x - x          # everything he can be made of, in sight (CR-103), over the whole page (CR-186)
	for i in rows.size():
		var r: Array = rows[i]; var b := choose(r[1], x, y + i * 56, r[2], r[3], func(k: int) -> void: put.call(r[0], Roster.LIST[k].id if r[0] == "body" else k), w, 0.0, MyPlayer.KITS.map(func(k: Array) -> Color: return Color.from_hsv(k[1] if k[1] >= 0.0 else MyPlayer.HUE[s.body], 0.72 * k[2], 0.86)) if r[0] == "kit" else [])
		if r[0] == str(ctx): first = b
		if r[0] == "body" and b is SetRow: b.subs = Roster.LIST.map(func(c: Dictionary) -> String: return Tx.s("mine.kg", [c.mass]))
	lab(Tx.s("mine.traits", [4, s.traits.size()]), Vector2(x, y + 230), 20, Kit.GOLD, Kit.bold); var tw := w / 5.0
	for i in MyPlayer.TRAITS.size():
		var t: Dictionary = MyPlayer.TRAITS[i]; var on: bool = t.id in s.traits
		var b := TraitTile.of(t, Vector2(tw - 6, 58), on, func() -> void:
			main.sound.play("ui_ok", 0.6)
			var l: Array = s.traits.duplicate(); if on: l.erase(t.id)
			elif l.size() < 4: l.append(t.id)
			else: toast(Tx.s("mine.full", [4])); return
			s.traits = l; s.made = true; SaveGame.data.mine = s; SaveGame.store(); go("mine", "trait." + t.id)); add(b, Vector2(x + (i % 5) * tw, y + 258 + (i / 5) * 64)); b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
		if str(ctx) == "trait." + t.id: first = b          # he stays on the one he has just pressed
	lab(Tx.s("mine.total", [MyPlayer.total(d)]), Vector2(x, y + 386), 18, Kit.GREY)
	_bars((Career.GROW + ["strength"]).map(func(g: String) -> Array: return [Tx.s("rate." + g), d[g]]), Vector2(x, y + 422), 3, (w if a.end.y - 90.0 > y + 574.0 else minf(w, a.end.x - 310.0 - x)) / 3.0, 30.0)
	btn(Tx.s("mine.use"), Vector2(a.end.x - 300, a.end.y - 76), func() -> void: s.made = true; SaveGame.data.mine = s; SaveGame.data.last.me = MyPlayer.ID; who = MyPlayer.ID; SaveGame.store(); go("setup"), Vector2(300, 74), "", Kit.TEAL)

func _s_settings() -> void:
	super(); var a := area(); btn(Tx.s("set.credits"), Vector2(a.end.x - 300, a.position.y + 4), func() -> void: go("credits"), Vector2(156, 48)).fsize = 20
## What people agree on before a game (CR-065): four sets on the left, every rule by itself on the right.
func _s_rules() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("rules.head")); var x := a.position.x + 20.0; var y := a.position.y + 84.0; var sets: Array[SlantButton] = []; var lw := 150.0 if Tx.en() else 110.0
	for r: Dictionary in RuleSet.AGREED:
		var b := btn(Tx.s("agreed." + r.id), Vector2(x, y + sets.size() * 98), func() -> void:
			for k: String in ["shot", "keep", "margin", "ot", "house"]: L[k] = r[k]
			SaveGame.store(); go("rules"), Vector2(330, 86), Tx.s("agreed_d." + r.id)); sets.append(b)
	var mark := func() -> void: for k in sets.size(): sets[k].on = RuleSet.AGREED[k].id == RuleSet.name_of(L); sets[k].queue_redraw()
	mark.call(); first = sets[maxi(sets.find_custom(func(b: SlantButton) -> bool: return b.on), 0)]; var rx := x + 366.0; var w := a.end.x - rx; var n := 0
	for k: String in ["shot", "keep", "margin", "ot", "house"]:
		var vals: Array = RuleSet.CHOICES.get(k, Hype.HOUSE); var now := vals.find_custom(func(v: Variant) -> bool: return str(v) == str(int(L[k]) if L[k] is float else L[k])); var at := y + n * 98; n += 1
		var word := func(v: Variant) -> String: return Tx.s("house." + _house(v)) if k == "house" else Tx.s("rule." + ("%s.%s" % [k, v]))
		var why := func(v: Variant) -> String: return Tx.s("house_d." + _house(v)) + (" " + Tx.s("bank.how") if v == "bank" else " " + Tx.s("share.how") if v == "share" else "") if k == "house" else Tx.s("rule_d." + ("%s.%s" % [k, v]))
		var say := lab(why.call(vals[maxi(now, 0)]), Vector2(rx + 4, at + 56), 17, Color(Kit.MIST, 0.8), Kit.body, w - 8.0)
		lab(Tx.s("rules.bonus") if k == "house" else Tx.s("rules." + k), Vector2(rx + 4, at + 10), 20); var r := SetRow.of(SetRow.Kind.PICK, vals.map(word), maxi(now, 0), func(i: int) -> void: main.sound.play("ui_ok", 0.6); L[k] = vals[i]; say.text = why.call(vals[i]); SaveGame.store(); mark.call())          # every choice in sight (CR-101)
		add(r, Vector2(rx + lw, at)); r.size = Vector2(minf(w - lw, 172.0 * vals.size() + 12.0), 50.0); r.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
	btn(Tx.s("rules.done"), Vector2(x, y + 4 * 98 + 10), back, Vector2(330, 72), "", Kit.TEAL).fsize = 26

## What was chosen is still on its way (CR-064). It begins by itself when it has come.
## On the way to a place that is not here yet: what it looks like, how much has come, and something to learn meanwhile (CR-117).
func _s_wait() -> void:
	var need: Array = ctx.need; Packs.want(need); _behind(PROCESS_MODE_DISABLED)          # the map or the street behind takes no taps
	var c := size.x / 2.0; var h := minf(size.y * 0.47, 420.0); var w := h / 0.5625; var y := maxf(area().position.y + 6.0, (size.y - h - 224.0) / 2.0); var seen := need.filter(func(p: String) -> bool: return p in PlaceCard.ORDER)
	add(PlaceView.of(seen[0] if seen else "macau", Vector2(w, h)), Vector2(c - w / 2.0, y)); var foot := Control.new(); foot.mouse_filter = MOUSE_FILTER_IGNORE; add(foot, Vector2(c - w / 2.0, y)); foot.draw.connect(func() -> void: PlaceCard.shade(foot, Rect2(0, 0, w, h), 96.0))
	mid(ctx.title, y + h - 62.0, w - 60.0, 40, Color.WHITE, Kit.bold); y += h + 20.0; var bw := w - 30.0; var say := lab("", Vector2(c - 450, y + 26.0), 22, Kit.MIST, Kit.body, 900.0); say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bar := Control.new(); bar.mouse_filter = MOUSE_FILTER_IGNORE; add(bar, Vector2(c - bw / 2.0, y)); bar.size = Vector2(bw, 18)
	bar.draw.connect(func() -> void: Kit.panel(bar, Rect2(0, 0, bw, 18), Color(Kit.MIST, 0.2), 0.3); var k := bw * clampf(Packs.share(need), 0.0, 1.0); if k > 8.0: Kit.panel(bar, Rect2(0, 0, k, 18), Kit.ORANGE, 0.3))
	var fb: bool = need.any(func(p: String) -> bool: return p.begins_with("fb_")) and SaveGame.data.last.sport == "football"; var L: Array = FbTips.ALL if fb else BbTips.ALL; var one: Dictionary = L[int(Time.get_ticks_msec() / 1000.0) % L.size()]; var dev: String = main.input.device; var tip := TipLine.of(one, FbTips.words(one.id, dev) if fb else BbTips.words(one.id, dev), fb, w); add(tip, Vector2(c - w / 2.0, y + 74.0))
	btn(Tx.s("wait.stop"), Vector2(c - 130, y + 144.0), back, Vector2(260, 60))
	var t := Timer.new(); t.wait_time = 0.2; t.autostart = true; box.add_child(t); var here := box; var left := [need.filter(func(p: String) -> bool: return not Packs.has(p)).size()]
	var look := func() -> void:
		if here != box: return
		if Packs.here(need): var then: Callable = ctx.then; _behind(PROCESS_MODE_INHERIT); go("none"); then.call(); return
		var n := need.filter(func(p: String) -> bool: return not Packs.has(p)).size(); if n < left[0]: left[0] = n; Packs.want(need)          # the next of them to the front
		var p := Packs.share(need); bar.queue_redraw(); var whom := Packs.here(need.filter(func(q: String) -> bool: return not q.begins_with("cast")))
		if Packs.offline(): say.text = Tx.s("wait.who_off") if whom else Tx.s("wait.off")
		elif p < 0.0: say.text = Tx.s("wait.who_bad") if whom else Tx.s("wait.bad")
		else: say.text = _coming(need, p)          # the place is here, somebody is not (CR-225)
	t.timeout.connect(look); look.call_deferred()
func _coming(need: Array, p: float) -> String:
	var m := Packs.amount(need); var how := Tx.s("wait.on", [floori(clampf(p, 0.0, 1.0) * 100.0)]); return how if m[1] <= 0.0 else how + Tx.s("gap") + Tx.s("wait.mb", ["%.1f" % m[0], "%.1f" % m[1]])
## The map or the street behind a page: it stands still, and its own words and buttons are put away, for they lie above the pages.
func _behind(m: ProcessMode) -> void:
	for n: Node in [main.map, main.street]:
		if n != null: n.process_mode = m; for c in n.get_children(): if c is CanvasLayer: c.visible = m != PROCESS_MODE_DISABLED
func _s_credits() -> void:
	head(Tx.s("set.credits")); var a := area(); var t := RichTextLabel.new(); add(t, a.position + Vector2(20, 74)); t.size = a.size - Vector2(40, 84); t.focus_mode = Control.FOCUS_ALL; t.scroll_active = true
	t.add_theme_font_override("normal_font", Kit.body); t.add_theme_font_size_override("normal_font_size", 20); t.add_text(Tx.s("credits.intro") + "\n\n")
	t.push_font(ThemeDB.fallback_font, 15); t.add_text(FileAccess.get_file_as_string("res://assets/licences.txt") + "\n\nGODOT ENGINE\n" + Engine.get_license_text() + "\nComponents of the engine\n")
	for c: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in c.parts: t.add_text("%s: %s (%s)\n" % [c.name, "; ".join(p.copyright), p.license])
	var l := Engine.get_license_info()
	for k: String in l: t.add_text("\n" + k + "\n" + l[k] + "\n")
	t.pop(); t.gui_input.connect(func(e: InputEvent) -> void: var b := t.get_v_scroll_bar(); b.value += (float(e.is_action_pressed("ui_down", true)) - float(e.is_action_pressed("ui_up", true))) * 80.0)

const TAPE_ICON := {"late": "clock", "early": "clock", "contest": "block", "lost": "steal", "against": "guard", "assist": "pass", "perfect": "rings"}
func _s_tape() -> void:
	var r: Dictionary = ctx; head(Tx.s("tape.title")); var a := area(); var y := a.position.y + 96; var l: Array = r.tape
	for f: Dictionary in l:          # what to do better on red, what to keep on teal, each with its picture (CR-114)
		var back := Kit.TEAL.darkened(0.15) if f.k in ["assist", "perfect"] else Color("a63a38"); var row := Control.new(); row.mouse_filter = MOUSE_FILTER_IGNORE; add(row, Vector2(a.position.x + 10, y - 22)); row.size = Vector2(a.size.x - 20.0, 128)
		row.draw.connect(func() -> void: Kit.panel(row, Rect2(5, 6, row.size.x, 128), Color(0, 0, 0, 0.28)); Kit.panel(row, Rect2(Vector2.ZERO, row.size), Color(Kit.INK, 0.92)); Kit.panel(row, Rect2(0, 0, 150, 128), back); Badge.mark(row, TAPE_ICON[f.k], Vector2(75, 64), 34.0, Color.WHITE, back))
		lab(f.t, Vector2(a.position.x + 176, y), 32, Kit.GOLD, Kit.bold); lab(f.d, Vector2(a.position.x + 176, y + 46), 22, Kit.MIST, null, a.size.x - 176.0 - 290.0)
		var b := btn(Tx.s("tape.watch"), Vector2(a.end.x - 250, y + 8), func() -> void: main.play_highlights(r.rec, r, r.cfg.get("court", "macau"), [{"tick": f.tick, "v": 1.0, "t": f.t, "who": 0}], "tape"), Vector2(230, 64), "", Kit.TEAL); if f == l[0]: first = b
		y += 150

func _s_records() -> void:
	super(); var a := area(); var x := a.position.x + minf(372.0, a.size.x * 0.25); var y := a.end.y - 64; lab(Tx.s("code.hint"), Vector2(x, y - 34), 18, Kit.GREY)
	first = btn(Tx.s("code.copy"), Vector2(x, y), _copy_code, Vector2(260, 56), "", Kit.TEAL)
	btn(Tx.s("code.paste"), Vector2(x + 276, y), _load_code, Vector2(260, 56))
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
		"wear", "cheers": main.sound.play("ui_back", 0.6); go("chars")
		"arts": main.sound.play("ui_back", 0.6); go(back_to)
		"tape": go("results", ctx)
		"credits": go("settings")
		"rules": main.sound.play("ui_back", 0.6); go("setup")
		"wait":
			main.sound.play("ui_back", 0.6); _behind(PROCESS_MODE_INHERIT)
			go(ctx.from, ctx.ctx)
		_: super()
