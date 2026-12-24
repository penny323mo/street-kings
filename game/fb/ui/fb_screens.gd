class_name FbScreens
extends ExtraScreens
## The menus with the football half in them. Used in place of ExtraScreens while SportFlags.football() is on (ADR-017).
const TIMES := [120, 180, 300]
const GOALS := [3, 5, 7, 0]
static var pick_ := {"time": 1, "goal": 1, "pitch": 0}
func _s_menu() -> void:
	super(); var a := area(); var b := btn(FbText.s("menu"), Vector2(a.end.x - 380, a.position.y + 8), func() -> void: go("fb_setup"), Vector2(370, 66), FbText.s("menu_sub"), Kit.TEAL); b.left = true
func _s_fb_setup() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(FbText.s("menu")); var x := a.position.x + 370
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(L.me)
	for i in Roster.LIST.size():
		var c: Dictionary = Roster.LIST[i]; var b := btn(Roster.title(c.id), Vector2(x + (i % 3) * 172, a.position.y + 74 + (i / 3) * 66), func() -> void: L.me = c.id; go("fb_setup"), Vector2(166, 58)); b.fsize = 21; b.on = c.id == L.me; if b.on: first = b
	var y := a.position.y + 230; lab(FbText.s("alpha"), Vector2(x, y), 20, Kit.GOLD); y += 44
	pick(FbText.s("setup.pitch"), x, y, FbStage.PITCHES.keys().map(func(k: String) -> String: return FbStage.title(k, "en" if Tx.en() else "zh")), pick_.pitch, func(i: int) -> void: pick_.pitch = i, 420); y += 62
	pick(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(i: int) -> void: SaveGame.data.settings.level = i, 420); y += 62
	pick(FbText.s("setup.time"), x, y, TIMES.map(func(t: int) -> String: return Tx.s("minutes", [t / 60])), pick_.time, func(i: int) -> void: pick_.time = i, 420); y += 62
	pick(FbText.s("setup.goal"), x, y, GOALS.map(func(t: int) -> String: return FbText.s("setup.goals", [t]) if t > 0 else FbText.s("setup.free")), pick_.goal, func(i: int) -> void: pick_.goal = i, 420)
	btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), kick_off, Vector2(300, 76), "", Kit.TEAL).fsize = 32
func kick_off() -> void:
	var L: Dictionary = SaveGame.data.last; if not Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == L.me): L.me = "lok"
	var rest: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != L.me); rest.shuffle(); SaveGame.store(); var lv: int = SaveGame.data.settings.level
	main.start_match({"sport": "football", "kind": "football", "home": [L.me] + rest.slice(0, 2), "away": rest.slice(2, 5), "level": lv, "mate_level": lv, "pitch": FbStage.PITCHES.keys()[pick_.pitch], "time": TIMES[pick_.time], "target": GOALS[pick_.goal]})
func _s_fb_results() -> void:
	var r: Dictionary = ctx; var a := area(); var won: bool = r.won; var t := FbText.s("win" if won else "loss"); lab(t, a.position + Vector2(24, 0), 62, Kit.GOLD if won else Kit.GREY, Kit.bold); lab("%d – %d" % [r.score[0], r.score[1]], a.position + Vector2(maxf(190.0, 48.0 + Kit.width(t, 62, Kit.bold)), 2), 62, Color.WHITE, Kit.num)
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, a.position + Vector2(16, 96)); c.draw.connect(_fb_table.bind(c, r)); var m := int(r.mvp)
	if m >= 0: char_view = CharView.new(Vector2(330, 500)); add(char_view, Vector2(a.end.x - 330, a.position.y + 40)); char_view.size = Vector2(330, 500); char_view.show_char(r.ids[m], true); lab(FbText.s("mvp", [Roster.title(r.ids[m])]), Vector2(a.end.x - 300, a.position.y + 8), 22, Kit.GOLD, Kit.bold)
	for i in mini(r.lines.size(), 3): lab(r.lines[i][0], Vector2(a.position.x + 24, a.position.y + 440 + i * 32), 20, Kit.GOLD, Kit.bold); lab(r.lines[i][1], Vector2(a.position.x + 176, a.position.y + 440 + i * 32), 19)
	if r.cfg.get("kind", "") == "world": btn(Tx.s("res.map"), Vector2(a.position.x + 20, a.end.y - 74), main.open_map.bind(r.cfg.home[0]), Vector2(300, 68), "", Kit.TEAL); btn(FbText.s("menu.back"), Vector2(a.position.x + 336, a.end.y - 74), main.to_menu, Vector2(240, 68)); return
	btn(FbText.s("again"), Vector2(a.position.x + 20, a.end.y - 74), func() -> void: var k: Dictionary = r.cfg.duplicate(); k.erase("seed"); main.start_match(k), Vector2(300, 68), "", Kit.TEAL); btn(FbText.s("menu.back"), Vector2(a.position.x + 336, a.end.y - 74), main.to_menu, Vector2(240, 68))
func _fb_table(c: Control, r: Dictionary) -> void:
	var ks := ["goals", "assists", "shots", "on_target", "passes", "tackles", "dribbles"]; var y := 12.0; var w := 82.0; var x0 := 200.0
	for i in ks.size(): Kit.text(c, FbText.s("c." + ks[i]), Vector2(x0 + i * w, y), 18, Kit.GREY, null, 1, 0, Kit.INK, w - 6.0)
	y += 34
	for tm in 2:
		for i in r.ids.size():
			if r.teams[i] != tm: continue
			var s: Dictionary = r.stats[i]; Kit.panel(c, Rect2(0, y - 20, x0 + 6 * w + 44, 42), Color(Kit.GOLD if i == 0 else Kit.TEAM[tm], 0.24)); Kit.panel(c, Rect2(0, y - 20, 14, 42), Kit.TEAM[tm]); Kit.text(c, Tx.s("you", [Roster.title(r.ids[i])]) if i == 0 else Roster.title(r.ids[i]), Vector2(24, y), 20, Kit.MIST, null, 0, 0, Kit.INK, x0 - 62.0)
			for k in ks.size(): Kit.text(c, "%d/%d" % [s.completed, s.passes] if ks[k] == "passes" else str(s[ks[k]]), Vector2(x0 + k * w, y), 25, Color.WHITE, Kit.num)
			y += 48
		y += 14
func back() -> void:
	if current == "fb_results": main.sound.play("ui_back", 0.6); main.to_menu()
	else: super()
