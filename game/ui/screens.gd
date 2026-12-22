class_name Screens
extends Control
## Every menu outside play. go(name) rebuilds the screen; the match demo keeps running behind.
var main: Main
var current := "none"
var ctx: Variant = null
var box: Control
var first: Control
var char_view: CharView
var toast_l := {"t": 9.0, "s": "", "len": 3.2, "col": Kit.INK}
var title_t := 0.0
var top := Control.new()
const MODES := [[3, "3 對 3", "帶領兩名隊友，完整街場比賽"], [2, "2 對 2", "一名隊友，空間更大"], [1, "1 對 1", "單挑，全靠自己"]]
const LEVELS := ["入門", "街坊", "好手", "強隊", "球王"]

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	top.mouse_filter = MOUSE_FILTER_IGNORE; top.z_index = 50; add_child(top); top.draw.connect(_draw_top)
	get_viewport().size_changed.connect(func() -> void: if current != "none": go(current, ctx))
func toast(s: String, len := 3.2, col := Kit.INK) -> void: toast_l = {"t": 0.0, "s": s, "len": len, "col": col}
func _draw_top() -> void:
	if toast_l.t < toast_l.len and toast_l.s != "": var w := 560.0; var r := Rect2(size.x / 2 - w / 2, size.y - 96, w, 48); Kit.panel(top, r, Color(toast_l.col, 0.94)); Kit.text(top, toast_l.s, r.get_center(), 20, Kit.MIST)
func _process(dt: float) -> void: toast_l.t += dt; title_t += dt; top.queue_redraw(); if current != "none": queue_redraw()

func go(n: String, c: Variant = null) -> void:
	if box: box.queue_free(); box = null
	current = n; ctx = c; first = null; char_view = null; visible = true; queue_redraw()
	if n == "none": return
	size = get_viewport_rect().size; box = Control.new(); box.mouse_filter = MOUSE_FILTER_IGNORE; add_child(box); box.size = size
	call("_s_" + n)
	if first: first.call_deferred("grab_focus")
func back() -> void:
	main.sound.play("ui_back", 0.6)
	match current:
		"title", "none": pass
		"results", "tutorial_done": main.to_menu()
		"settings": go("pause" if main.paused else "menu")
		"menu": go("title")
		"keys", "wipe": go("settings")
		"pause": main.resume()
		_: go("menu")

# ---------------------------------------------------------------- building blocks
func area() -> Rect2: return Kit.safe(self)
func add(c: Control, at: Vector2) -> Control: c.position = at; box.add_child(c); return c
func btn(t: String, at: Vector2, cb: Callable, sz := Vector2(320, 60), sub := "", tint := Kit.INK) -> SlantButton:
	var b := SlantButton.make(t, func() -> void: main.sound.play("ui_ok", 0.6); cb.call(), sz, sub, tint); add(b, at); b.size = sz
	b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
	if first == null: first = b
	return b
func lab(t: String, at: Vector2, sz := 22, col := Kit.MIST, f: Font = null, w := 0.0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else Kit.body); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	if w > 0: l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY; l.custom_minimum_size.x = w
	add(l, at)
	if w > 0: l.size = Vector2(w, 0)
	return l
func head(t: String) -> void:
	var a := area(); lab(t, a.position + Vector2(20, 2), 40, Kit.MIST, Kit.bold); var b := btn("返回", Vector2(a.end.x - 130, a.position.y + 4), back, Vector2(130, 48)); b.fsize = 20; first = null

func _draw() -> void:
	if current == "none": return
	var full := Rect2(Vector2.ZERO, size)
	match current:
		"title":
			draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.60, 0), Vector2(size.x * 0.40, size.y), Vector2(0, size.y)]), Color(Kit.INK, 0.90)); draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.60, 0), Vector2(size.x * 0.615, 0), Vector2(size.x * 0.415, size.y), Vector2(size.x * 0.40, size.y)]), Kit.ORANGE)
			var a := area(); var x := a.position.x + 36; var y := size.y * 0.26
			Kit.text(self, "STREET", Vector2(x + 26, y), 118, Kit.MIST, Kit.num, 0); Kit.text(self, "KINGS", Vector2(x, y + 104), 132, Kit.ORANGE, Kit.num, 0); Kit.text(self, "街頭王者　澳門街場三對三", Vector2(x, y + 196), 25, Kit.GOLD, null, 0)
			Kit.text(self, "輕觸或按任何鍵開始", Vector2(x, size.y * 0.80), 24, Color(Kit.MIST, 0.55 + 0.45 * sin(title_t * 3.0)), null, 0)
		"menu": draw_rect(full, Color(Kit.INK, 0.35)); draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.46, 0), Vector2(size.x * 0.34, size.y), Vector2(0, size.y)]), Color(Kit.INK, 0.90))
		"clip": draw_rect(Rect2(0, 0, size.x, 54), Kit.INK); draw_rect(Rect2(0, size.y - 54, size.x, 54), Kit.INK)
		_: draw_rect(full, Color(Kit.INK, 0.80))

func _input(e: InputEvent) -> void:
	if current == "title" and title_t > 0.4 and (e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed):
		get_viewport().set_input_as_handled(); main.sound.play("ui_ok"); go("menu")

# ---------------------------------------------------------------- screens
func _s_title() -> void: title_t = 0.0
func people() -> Array: return Roster.LIST + ([MyPlayer.data()] if MyPlayer.made() else [])      # everyone the player can control
func mates_for(me: String, n: int) -> Dictionary:           # balanced default line-ups by size
	var who_ := me; if me == MyPlayer.ID: me = MyPlayer.look()
	var small := ["lok", "mika"]; var wing := ["rocco", "imani"]; var big := ["chiu", "bao"]; var home := [who_]; var away := []
	for g: Array in [small, wing, big]:
		var other: Array = g.duplicate()
		if me in g: other.erase(me); away.append(other[0])
		else: home.append(g[randi() % 2]); away.append(g[1 - g.find(home[-1])])
	if n < 3: home = home.slice(0, n)
	if n == 1: away = [away[[small, wing, big].find_custom(func(g: Array) -> bool: return me in g)]]
	elif n == 2: away = [away[0], away[2]] if home[1] in big or me in big else [away[0], away[1]]
	return {"home": home, "away": away}

func _s_setup() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head("快速比賽"); var d := Roster.by_id(L.me)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(L.me)
	var x := a.position.x + 370
	var ppl := people(); var cols := 3 if ppl.size() < 7 else 4; var cw := 516.0 / cols
	for i in ppl.size():
		var c: Dictionary = ppl[i]; var b := btn(c.name, Vector2(x + (i % cols) * cw, a.position.y + 74 + (i / cols) * 66), func() -> void: L.me = c.id; go("setup"), Vector2(cw - 6, 58), "%s　%.2f 米" % [c.pos, c.height]); b.fsize = 21; b.on = c.id == L.me; if b.on: first = b
	var y := a.position.y + 220; lab(d.name + "　#%d" % d.num, Vector2(x, y), 30, Kit.GOLD, Kit.bold); lab(d.tag, Vector2(x, y + 42), 19)
	var rt := [["速度", d.speed], ["運球", d.handle], ["傳球", d.passing], ["中投", d.mid], ["三分", d.three], ["上籃", d.layup], ["入樽", d.dunk], ["防守", d.defense], ["封阻", d.block], ["籃板", d.rebound]]
	var bars := Control.new(); bars.mouse_filter = MOUSE_FILTER_IGNORE; add(bars, Vector2(x, y + 82)); bars.draw.connect(func() -> void:
		for i in rt.size():
			var p := Vector2((i % 2) * 258, (i / 2) * 32); Kit.text(bars, rt[i][0], p + Vector2(0, 12), 18, Kit.MIST, Kit.body, 0); Kit.panel(bars, Rect2(p + Vector2(48, 5), Vector2(150, 13)), Color(1, 1, 1, 0.14), 0.5); Kit.panel(bars, Rect2(p + Vector2(48, 5), Vector2(150 * rt[i][1] / 100.0, 13)), Kit.TEAL if rt[i][1] < 80 else Kit.ORANGE, 0.5); Kit.text(bars, str(rt[i][1]), p + Vector2(206, 12), 21, Color.WHITE, Kit.num, 0))
	var rx := maxf(x + 540, a.end.x - 300); var ry := a.position.y + 74
	for m: Array in MODES: var b := btn(m[1], Vector2(rx, ry), func() -> void: L.mode = m[0]; go("setup"), Vector2(290, 58), m[2]); b.on = L.mode == m[0]; b.fsize = 22; ry += 66
	ry += 8; pick("難度", rx, ry, LEVELS, SaveGame.data.settings.level, func(i: int) -> void: SaveGame.data.settings.level = i); ry += 60
	ry -= 6; var tm := [120, 180, 300]; pick("時間", rx, ry, ["2 分鐘", "3 分鐘", "5 分鐘"], maxi(tm.find(int(L.time)), 0), func(i: int) -> void: L.time = tm[i]); ry += 60
	var tg := [7, 11, 15, 21]; pick("分數", rx, ry, ["先到 7", "先到 11", "先到 15", "先到 21"], maxi(tg.find(int(L.target)), 0), func(i: int) -> void: L.target = tg[i]); ry += 60
	pick("能力", rx, ry, ["計成長", "標準"], int(L.std), func(i: int) -> void: L.std = i == 1)
	var fy := a.position.y + 474; var open: Array = Stage.COURTS.keys().filter(Career.court_open); var cn := open.map(func(c: String) -> String: return Stage.COURTS[c].name)
	pick("球場", x, fy, cn, maxi(open.find(L.court), 0), func(k: int) -> void: L.court = open[k], 260); pick("進攻", x + 270, fy, ["均衡", "外線", "內線"], int(L.off), func(k: int) -> void: L.off = k, 250)
	if L.mode > 1:
		var rest: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != L.me); var combo: Array = [[]]
		for p in rest.size():
			if L.mode == 2: combo.append([rest[p]])
			else: for q in range(p + 1, rest.size()): combo.append([rest[p], rest[q]])
		var show := combo.map(func(c: Array) -> String: return "自動" if c.is_empty() else "＋".join(c.map(func(z: String) -> String: return Roster.by_id(z).name)))
		pick("隊友", x, fy + 58, show, maxi(combo.find(L.mates), 0), func(k: int) -> void: L.mates = combo[k], 260)
	pick("防守", x + 270, fy + 58, ["標準", "緊逼", "收縮"], int(L.def), func(k: int) -> void: L.def = k, 250)
	btn("開始比賽", Vector2(a.end.x - 300, a.end.y - 78), quick, Vector2(300, 76), "", Kit.TEAL).fsize = 32

## A one-line chooser: name, then a button that cycles through the options.
func pick(name_: String, x: float, y: float, opts: Array, i: int, cb: Callable, w := 290.0) -> SlantButton:
	lab(name_, Vector2(x + 4, y + 10), 20); var st := {"i": clampi(i, 0, opts.size() - 1)}; var b: SlantButton
	b = btn(opts[st.i] + "　▶", Vector2(x + 86, y), func() -> void: st.i = (st.i + 1) % opts.size(); b_set(st, opts); cb.call(st.i), Vector2(w - 86, 50)); b.fsize = 20; st.b = b; return b
func b_set(st: Dictionary, opts: Array) -> void: st.b.label = opts[st.i] + "　▶"; st.b.queue_redraw()

func quick() -> void:
	var L: Dictionary = SaveGame.data.last; var t := mates_for(L.me, L.mode); var home: Array = t.home; var away: Array = t.away
	if L.mates.size() == int(L.mode) - 1 and not L.me in L.mates and L.mode > 1:
		home = [L.me] + L.mates; away = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(i: String) -> bool: return not i in home); away.shuffle(); away = away.slice(0, home.size())
	if not Career.court_open(L.court): L.court = "macau"
	SaveGame.store()
	main.start_match({"kind": "quick", "home": home, "away": away, "level": SaveGame.data.settings.level, "mate_level": maxi(2, SaveGame.data.settings.level), "time": L.time, "target": L.target, "court": L.court})
func practice() -> void: main.start_match({"kind": "practice", "home": [SaveGame.data.last.me], "away": [], "level": 1, "court": SaveGame.data.last.court})
func tutorial() -> void: main.start_match({"kind": "tutorial", "home": [SaveGame.data.last.me, "imani" if SaveGame.data.last.me != "imani" else "rocco"], "away": [], "level": 1, "court": SaveGame.data.last.court})

func _s_pause() -> void:
	var c := size / 2 + Vector2(-170, -190); lab("暫停", c + Vector2(110, -20), 44, Kit.MIST, Kit.bold); var y := c.y + 56
	var lose := "當作落敗，連勝 %d 場完結" % int(main.cfg.run.streak) if main.cfg.get("kind", "") == "htc" else ""
	btn("繼續", Vector2(c.x, y), main.resume, Vector2(340, 62), "", Kit.TEAL)
	btn("重新開始", Vector2(c.x, y + 74), main.restart, Vector2(340, 62), lose); btn("設定", Vector2(c.x, y + 148), func() -> void: go("settings"), Vector2(340, 62)); btn("離開比賽", Vector2(c.x, y + 222), main.leave, Vector2(340, 62), lose, Kit.RED)
	var inp := main.input.device
	lab({"keys": "WASD 移動　Space 投籃　J 傳球　方向鍵 花式　Shift 衝刺　K 防守　L 掩護", "pad": "左桿 移動　X 投籃　A 傳球　右桿 花式　RT 衝刺　LT 防守　Y 掩護", "touch": "左邊推桿移動；投籃：按住再放手；花式：在鍵上掃動"}[inp], Vector2(size.x / 2 - 400, size.y - 86), 19, Kit.MIST, null, 800).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _s_tutorial_done() -> void:
	var c := size / 2; lab("教學完成", c + Vector2(-100, -150), 48, Kit.GOLD, Kit.bold); lab("防守時：貼近持球人，按投籃鍵封阻、傳球鍵抄截。搶到球後先帶出三分線。", c + Vector2(-330, -70), 21, Kit.MIST, null, 680)
	btn("打一場比賽", c + Vector2(-170, 10), func() -> void: main.to_menu(); go("setup"), Vector2(340, 64), "", Kit.TEAL); btn("主選單", c + Vector2(-170, 86), main.to_menu, Vector2(340, 60))

func _s_results() -> void:
	var r: Dictionary = ctx; var a := area(); var won: bool = r.won
	lab("勝利" if won else "落敗", a.position + Vector2(24, 0), 62, Kit.GOLD if won else Kit.GREY, Kit.bold); lab("%d – %d" % [r.score[0], r.score[1]], a.position + Vector2(190, 2), 62, Color.WHITE, Kit.num)
	lab({"TARGET": "先達目標分", "TIME": "完場", "GOLDEN": "加時黃金入球"}.get(r.why, ""), a.position + Vector2(400, 34), 20)
	var t := Control.new(); t.mouse_filter = MOUSE_FILTER_IGNORE; add(t, a.position + Vector2(16, 96)); t.draw.connect(_table.bind(t, r))
	char_view = CharView.new(Vector2(330, 500)); add(char_view, Vector2(a.end.x - 330, a.position.y + 40)); char_view.size = Vector2(330, 500); char_view.show_char(r.ids[r.mvp], true)
	lab("全場最佳　" + Roster.by_id(r.ids[r.mvp]).name, Vector2(a.end.x - 300, a.position.y + 8), 22, Kit.GOLD, Kit.bold)
	_result_buttons(r, a)
func _result_buttons(_r: Dictionary, _a: Rect2) -> void: pass
func _table(c: Control, r: Dictionary) -> void:
	var cols := ["分", "投籃", "三分", "籃板", "助攻", "抄截", "封阻", "失誤"]; var y := 12.0; var w := 74.0; var x0 := 190.0
	for i in cols.size(): Kit.text(c, cols[i], Vector2(x0 + i * w, y), 18, Kit.GREY)
	y += 34
	for tm in 2:
		for i in r.ids.size():
			if r.teams[i] != tm: continue
			var s: Dictionary = r.stats[i]; Kit.panel(c, Rect2(0, y - 20, x0 + 7 * w + 44, 42), Color(Kit.GOLD if i == 0 else Kit.TEAM[tm], 0.24)); Kit.panel(c, Rect2(0, y - 20, 14, 42), Kit.TEAM[tm])
			Kit.text(c, Roster.by_id(r.ids[i]).name + ("（你）" if i == 0 else ""), Vector2(24, y), 20, Kit.MIST, null, 0); var v := [s.pts, "%d/%d" % [s.fgm, s.fga], "%d/%d" % [s.tpm, s.tpa], s.reb, s.ast, s.stl, s.blk, s.tov]
			for k in v.size(): Kit.text(c, str(v[k]), Vector2(x0 + k * w, y), 25, Color.WHITE, Kit.num)
			y += 48
		y += 14

func _s_records() -> void:
	head("紀錄"); var a := area(); var t: Dictionary = SaveGame.data.totals; var pc := func(m: int, n: int) -> String: return "—" if n == 0 else "%d%%" % roundi(100.0 * m / n)
	var v := [["比賽", t.games], ["勝場", t.wins], ["勝率", pc.call(t.wins, t.games)], ["最長連勝", t.best_streak], ["總得分", t.pts], ["單場最高", t.best_pts], ["投籃命中", pc.call(t.fgm, t.fga)], ["三分命中", pc.call(t.tpm, t.tpa)], ["籃板", t.reb], ["助攻", t.ast], ["抄截", t.stl], ["封阻", t.blk], ["入樽", t.dunk], ["完美出手", t.perfect], ["失誤", t.tov]]
	var w := minf((a.size.x - 40) / 5.0, 250.0)
	for i in v.size(): var p := a.position + Vector2(20 + (i % 5) * w, 100 + (i / 5) * 150); lab(str(v[i][1]), p, 58, Kit.GOLD if i < 5 else Color.WHITE, Kit.num); lab(v[i][0], p + Vector2(2, 70), 20)

func _s_settings() -> void:
	head("設定"); var S: Dictionary = SaveGame.data.settings; var a := area(); var x := a.position.x + 20; var x2 := maxf(size.x / 2 + 20, x + 560); var y := a.position.y + 82; var vol := ["關", "20%", "40%", "60%", "80%", "100%"]; var yn := ["關", "開"]
	var put := func(k: String, v: Variant) -> void: S[k] = v; main.apply_settings(); SaveGame.store()
	first = pick("音樂", x, y, vol, roundi(S.music * 5), func(i: int) -> void: put.call("music", i / 5.0), 480); pick("音效", x, y + 62, vol, roundi(S.sfx * 5), func(i: int) -> void: put.call("sfx", i / 5.0), 480)
	pick("畫質", x, y + 124, ["省電", "標準", "精細"], S.quality, func(i: int) -> void: put.call("quality", i), 480); pick("震動鏡", x, y + 186, ["關", "弱", "標準"], roundi(S.shake * 2), func(i: int) -> void: put.call("shake", i / 2.0), 480)
	pick("字體", x, y + 248, ["標準", "大", "特大"], roundi((S.text - 1.0) / 0.2), func(i: int) -> void: put.call("text", 1.0 + i * 0.2), 480); pick("幀數", x, y + 310, yn, int(S.fps), func(i: int) -> void: put.call("fps", i == 1), 480)
	pick("出手提示", x2, y, yn, int(S.timing), func(i: int) -> void: put.call("timing", i == 1), 480); var of := [-50, -25, 0, 25, 50, 75, 100]; pick("延遲校準", x2, y + 62, of.map(func(v: int) -> String: return "%d 毫秒" % v), maxi(of.find(int(S.offset_ms)), 0), func(i: int) -> void: put.call("offset_ms", float(of[i])), 480)
	var sz := [0.8, 0.9, 1.0, 1.15, 1.3]; pick("按鍵大小", x2, y + 124, sz.map(func(v: float) -> String: return "%d%%" % roundi(v * 100)), maxi(sz.find(S.touch_size), 0), func(i: int) -> void: put.call("touch_size", sz[i]), 480)
	var al := [0.3, 0.55, 0.8]; pick("按鍵濃度", x2, y + 186, ["淡", "中", "濃"], maxi(al.find(S.touch_alpha), 0), func(i: int) -> void: put.call("touch_alpha", al[i]), 480); pick("左右反轉", x2, y + 248, yn, int(S.flip), func(i: int) -> void: put.call("flip", i == 1), 480)
	pick("閃光特效", x2, y + 310, yn, int(S.fx), func(i: int) -> void: put.call("fx", i == 1), 480); pick("出手輔助", x, y + 372, ["關", "一按即射"], int(S.assist), func(i: int) -> void: put.call("assist", i == 1), 480)
	lab(build_text(), Vector2(x, a.end.y - 30), 16, Kit.GREY); btn("清除所有紀錄", Vector2(x2, y + 434), func() -> void: go("wipe"), Vector2(300, 50), "", Kit.RED).fsize = 20
	btn("鍵盤設定", Vector2(x2 + 320, y + 434), func() -> void: go("keys"), Vector2(160, 50)).fsize = 20
func build_text() -> String:
	var t := FileAccess.get_file_as_string("res://build_info.json") if FileAccess.file_exists("res://build_info.json") else ""; var i: Variant = JSON.parse_string(t) if t != "" else null; var dg := ""
	if OS.has_feature("web"): dg = str(JavaScriptBridge.eval("window.__digest || ''")).left(12)
	return "開發版本" if not i is Dictionary else "版本 %s　%s　%s" % [i.version, str(i.sha).left(10), dg]
func _s_wipe() -> void:
	var c := size / 2; lab("清除所有紀錄？設定會保留，進度不能還原。", c + Vector2(-260, -90), 26); btn("保留", c + Vector2(-310, 0), func() -> void: go("settings"), Vector2(300, 64), "", Kit.TEAL)
	btn("確定清除", c + Vector2(10, 0), func() -> void: var s: Dictionary = SaveGame.data.settings; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.settings = s; var kept := SaveGame.store(); main.to_menu(); toast("紀錄已清除") if kept else toast("未能寫入這部裝置，舊紀錄仍在", 7.0, Kit.RED); SaveGame.failed = false, Vector2(300, 64), "", Kit.RED)
