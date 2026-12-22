class_name MoreScreens
extends Screens
## Progress screens: main menu, street road, hold the court, characters, challenges, highlight captions.
var sel := 0
var who := ""
var won := {}                              # the results the card screen was opened from

func _s_menu() -> void:
	var a := area(); var x := a.position.x + 24; var y := maxf(a.position.y + 6, size.y * 0.5 - 300)
	lab("主選單", Vector2(x, y), 40, Kit.MIST, Kit.bold); lab("★ %d" % Career.stars(), Vector2(x + 250, y + 8), 28, Kit.GOLD, Kit.bold); y += 66
	var done := 0
	for i in Career.STAGES.size(): done += int(int(SaveGame.data.career.get(str(i), 0)) > 0)
	var items := [["街頭之路", "十二關　已過 %d 關" % done, func() -> void: go("career")], ["守擂", "連勝挑戰　最高 %d 場" % int(SaveGame.data.htc.best), func() -> void: go("htc")], ["快速比賽", "自選角色、隊友、球場", func() -> void: go("setup")], ["角色", "能力訓練、默契", func() -> void: go("chars")]]
	if not SaveGame.data.flags.tutorial: items.insert(0, ["教學", "六個動作，約兩分鐘", tutorial])
	for it: Array in items: var b := btn(it[0], Vector2(x, y), it[2], Vector2(370, 66), it[1]); b.left = true; y += 76
	var small := [["挑戰", func() -> void: go("challenges")], ["練習", practice], ["紀錄", func() -> void: go("records")], ["設定", func() -> void: go("settings")]]
	if SaveGame.data.flags.tutorial: small.insert(1, ["教學", tutorial])
	for i in small.size(): var b := btn(small[i][0], Vector2(x + (i % 3) * 126, y + 4 + (i / 3) * 54), small[i][1], Vector2(120, 48)); b.fsize = 20

func star_text(n: int) -> String: return "★".repeat(n) + "☆".repeat(3 - n)
func _s_career() -> void:
	head("街頭之路"); var a := area(); var w := minf((a.size.x - 30) / 4.0, 330.0); var keep: SlantButton
	for i in Career.STAGES.size():
		var s: Dictionary = Career.STAGES[i]; var n := int(SaveGame.data.career.get(str(i), 0)); var p := a.position + Vector2(14 + (i % 4) * w, 116 + (i / 4) * 128)
		if i % 4 == 0: lab(Stage.COURTS[s.court].name, p + Vector2(4, -32), 20, Kit.GOLD, Kit.bold)
		var ok := Career.open_stage(i); var b := btn(s.t if ok else "未開放", p, func() -> void: go("stage", i), Vector2(w - 14, 82), star_text(n) if ok else "先通過上一關", Kit.RED if s.has("boss") and ok else Kit.INK); b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.fsize = 24
		if ok: keep = b
	first = keep
func _s_stage() -> void:
	var i: int = ctx; var s: Dictionary = Career.STAGES[i]; var L: Dictionary = SaveGame.data.last; head("第 %d 關　%s" % [i + 1, s.t]); var a := area(); var x := a.position.x + 24; var y := a.position.y + 84
	if who == "" or who in s.away: who = L.me if not L.me in s.away else _free(s.away)[0]
	lab("%s　%d 對 %d　%s　難度：%s" % [Stage.COURTS[s.court].name, s.n, s.n, "先到 %d 分" % s.target if s.target > 0 else "%d 秒計時賽" % s.time, LEVELS[s.lv]], Vector2(x, y), 23)
	lab("★ 勝出　　★ %s　　★ 贏 4 分以上" % s.goal[2], Vector2(x, y + 38), 22, Kit.GOLD)
	lab("對手：" + "、".join(s.away.map(func(c: String) -> String: return Roster.by_id(c).name)), Vector2(x, y + 76), 22); lab("選擇你的角色（隊友自動補上）", Vector2(x, y + 132), 20)
	var fr := _free(s.away)
	for k in fr.size(): var c := Roster.by_id(fr[k]); var b := btn(c.name, Vector2(x + (k % 3) * 214, y + 168 + (k / 3) * 82), func() -> void: who = c.id; go("stage", i), Vector2(206, 72), c.tag); b.on = c.id == who; b.fsize = 24; if b.on: first = b
	char_view = CharView.new(Vector2(360, 520)); add(char_view, Vector2(a.end.x - 380, a.position.y + 60)); char_view.size = Vector2(360, 520); char_view.show_char(who)
	var go_ := btn("出場", Vector2(a.end.x - 320, a.end.y - 76), func() -> void: play_stage(i), Vector2(310, 74), "", Kit.TEAL); go_.fsize = 32
func _free(away: Array) -> Array: return people().map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return not c in away)
func play_stage(i: int) -> void:
	var s: Dictionary = Career.STAGES[i]; var home: Array = [who]
	var left := _free(s.away).filter(func(c: String) -> bool: return c != who and c != MyPlayer.ID); left.reverse()
	while home.size() < s.n: home.append(left.pop_front())
	SaveGame.data.last.me = who; main.start_match({"kind": "career", "stage": i, "home": home, "away": s.away.duplicate(), "level": s.lv, "mate_level": maxi(2, s.lv), "time": s.get("time", 240), "target": s.target, "court": s.court, "names": ["我方", s.t]})

func _s_htc() -> void:
	head("守擂"); var a := area(); var x := a.position.x + 24; var L: Dictionary = SaveGame.data.last; var y := a.position.y + 90
	lab("贏就留低，輸就落場。每場先到 7 分，限時兩分鐘。每次守住球場，可以選一張街頭卡強化全隊，效果保留到落敗為止。對手逐隊變強；第八隊起對手能力也會上升。", Vector2(x, y), 22, Kit.MIST, null, 640); lab("最高連勝", Vector2(x, y + 150), 22); lab(str(int(SaveGame.data.htc.best)), Vector2(x + 120, y + 122), 60, Kit.GOLD, Kit.num)
	var ppl := people()
	for k in ppl.size(): var c: Dictionary = ppl[k]; var b := btn(c.name, Vector2(x + (k % 3) * 214, y + 216 + (k / 3) * 74), func() -> void: L.me = c.id; go("htc"), Vector2(206, 64), c.pos); b.on = c.id == L.me; b.fsize = 22; if b.on: first = b
	char_view = CharView.new(Vector2(360, 520)); add(char_view, Vector2(a.end.x - 380, a.position.y + 60)); char_view.size = Vector2(360, 520); char_view.show_char(L.me)
	btn("開擂", Vector2(a.end.x - 320, a.end.y - 76), func() -> void: SaveGame.store(); main.start_match(Career.run_match(Career.new_run(L.me, mates_for(L.me, 3).home.slice(1)))), Vector2(310, 74), "", Kit.TEAL).fsize = 32
func _s_card() -> void:
	var r: Dictionary = ctx; var a := area(); var c := size.x / 2; lab("守住！連勝 %d 場" % int(r.streak), Vector2(c - 170, a.position.y + 30), 44, Kit.GOLD, Kit.bold); lab("選一張街頭卡", Vector2(c - 72, a.position.y + 100), 24); var o := Career.offer(r)
	if o.is_empty(): btn("下一隊", Vector2(c - 160, 320), func() -> void: main.start_match(Career.run_match(r)), Vector2(320, 80), "", Kit.TEAL)
	for i in o.size(): var k: Dictionary = o[i]; var b := btn(k.t, Vector2(c - o.size() * 165 + i * 330 + 5, 230), func() -> void: r.cards.append(k.id); main.start_match(Career.run_match(r)), Vector2(320, 190), k.d, [Kit.TEAL, Kit.INK, Kit.RED][i]); b.fsize = 34
	if not r.cards.is_empty(): lab("已有：" + "、".join(r.cards.map(card_name)), Vector2(c - 300, 470), 20, Kit.MIST, null, 600)

func _s_chars() -> void:
	head("角色"); var L: Dictionary = SaveGame.data.last; var a := area(); if who == "": who = L.me
	var d := Career.rated(who); var s := Career.sheet(who); var x := a.position.x + 350; var y := a.position.y + 78
	char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(who)
	var ppl := people(); var cw := minf(136.0, (a.end.x - x) / ppl.size())
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(c.name, Vector2(x + i * cw, y), func() -> void: who = c.id; go("chars"), Vector2(cw - 6, 50)); b.fsize = 19; b.on = c.id == who; if b.on and sel < 0: first = b
	lab("%s　#%d　%s" % [d.name, d.num, d.tag], Vector2(x, y + 64), 24, Kit.GOLD, Kit.bold); lab("訓練點 %d　（已得 %d／%d）" % [s.points, s.earned, Career.GROW_TOTAL], Vector2(x, y + 102), 20)
	for i in Career.GROW.size():
		var g: Array = Career.GROW[i]; var up := int(s.up.get(g[0], 0)); var p := Vector2(x + (i % 3) * 272, y + 144 + (i / 3) * 62)
		var b := btn("%s %d" % [g[1], d[g[0]]], p, _train.bind(i, g[0]), Vector2(264, 54), "＋%d" % up if up > 0 else "", Kit.TEAL if up > 0 else Kit.INK); b.fsize = 21
		if i == sel: first = b
	btn("重新分配", Vector2(x, y + 400), func() -> void: Career.reset(who); go("chars"), Vector2(180, 48)).fsize = 19
	var ch := PackedStringArray()
	for c in Roster.LIST: if c.id != who: ch.append("%s %d" % [c.name, Career.chem(who, c.id)])
	lab("默契（0–3，一齊比賽會提升，隊友反應更快）", Vector2(x + 196, y + 396), 17, Kit.GREY); lab("　".join(ch), Vector2(x + 196, y + 420), 19)
	var open := Career.BALLS.filter(func(b: Dictionary) -> bool: return Career.stars() >= b.need); var ids := open.map(func(b: Dictionary) -> String: return b.id)
	pick("籃球", x, y + 464, open.map(func(b: Dictionary) -> String: return b.t), maxi(ids.find(SaveGame.data.settings.ball), 0), func(i: int) -> void: SaveGame.data.settings.ball = ids[i]; main.view.ball_skin(ids[i]); SaveGame.store(), 300)

func _s_challenges() -> void:
	head("挑戰"); var a := area(); var w := minf((a.size.x - 20) / 3.0, 430.0); lab("每項完成得 ★ 1。★ 用作解鎖球場及籃球。目前 ★ %d" % Career.stars(), a.position + Vector2(24, 66), 20, Kit.GOLD)
	for i in Career.CHALLENGES.size():
		var c: Dictionary = Career.CHALLENGES[i]; var ok: bool = SaveGame.data.challenges.has(c.id); var b := btn(("★ " if ok else "") + c.t, a.position + Vector2(16 + (i % 3) * w, 112 + (i / 3) * 104), func() -> void: pass, Vector2(w - 14, 90), c.d, Kit.TEAL if ok else Kit.INK); b.fsize = 25
	first = null; lab("解鎖：碼頭 ★4　天台 ★12　｜　海水藍 ★4　鍍金 ★12　夜光紫 ★20　王者紅 ★30", Vector2(a.position.x + 24, a.end.y - 34), 19)

func _s_clip() -> void:
	var a := area(); lab(("賽後拆解　" if main.show_ret == "tape" else "精彩重播　") + "%d／%d" % [ctx.i + 1, ctx.n], Vector2(a.position.x + 10, 8), 26, Kit.GOLD, Kit.bold); lab("%s　%s" % [ctx.name, ctx.t], Vector2(a.position.x + 10, size.y - 46), 26, Kit.MIST, Kit.bold); var b := btn("略過", Vector2(a.end.x - 130, size.y - 52), main.end_highlights, Vector2(126, 46)); b.fsize = 20

func _result_buttons(r: Dictionary, a: Rect2) -> void:
	var y := a.position.y + (440 if r.ids.size() > 4 else 350)
	for i in mini(r.lines.size(), 4): lab(r.lines[i][0], Vector2(a.position.x + 24, y + i * 30), 20, Kit.GOLD, Kit.bold); lab(r.lines[i][1], Vector2(a.position.x + 176, y + i * 30), 19)
	if not r.get("tape", []).is_empty(): btn("賽後拆解", Vector2(a.end.x - 300 - 708, a.end.y - 70), func() -> void: go("tape", r), Vector2(226, 68))
	var bx := a.end.x - 300; var by := a.end.y - 70; var c: Dictionary = r.cfg; var main_t := "再打一場"; var cb := func() -> void: var n: Dictionary = c.duplicate(); n.erase("seed"); main.start_match(n)
	if c.kind == "career" and r.won: main_t = "返回地圖"; cb = func() -> void: main.to_menu(); go("career")
	elif c.kind == "htc": main_t = "選街頭卡" if r.won else "再開擂"; cb = (func() -> void: won = r; go("card", c.run)) if r.won else (func() -> void: main.to_menu(); go("htc"))
	btn(main_t, Vector2(bx, by), cb, Vector2(300, 68), "", Kit.TEAL); btn("主選單", Vector2(bx - 236, by), main.to_menu, Vector2(226, 68))
	if r.rec and not r.rec.marks.is_empty(): btn("精彩重播", Vector2(bx - 472, by), func() -> void: main.play_highlights(r.rec, r, c.court), Vector2(226, 68))

func _s_pause() -> void:
	super(); var L: Dictionary = SaveGame.data.last; var x := size.x / 2 + 200; var y := size.y / 2 - 134
	if main.cfg.get("home", []).size() > 1:
		lab("戰術", Vector2(x, y - 40), 24, Kit.GOLD, Kit.bold); pick("進攻", x, y, ["均衡", "外線", "內線"], int(L.off), func(k: int) -> void: L.off = k; main.set_tactic(), 270); pick("防守", x, y + 60, ["標準", "緊逼", "收縮"], int(L.def), func(k: int) -> void: L.def = k; main.set_tactic(), 270)
func back() -> void:
	match current:
		"stage": main.sound.play("ui_back", 0.6); go("career")
		"clip": main.end_highlights()
		"card": go("results", won) if not won.is_empty() else main.to_menu()
		"challenges", "career", "htc", "chars": main.sound.play("ui_back", 0.6); go("menu")
		_: super()
func card_name(z: String) -> String:
	for q in Career.CARDS: if q.id == z: return q.t
	return z
func _train(i: int, key: String) -> void:
	sel = i
	if Career.train(who, key): go("chars")
	else: toast("訓練點不足，或已達上限")

# ---------------------------------------------------------------- keyboard
const ACTIONS := [["up", "向前"], ["down", "向後"], ["left", "向左"], ["right", "向右"], ["shoot", "投籃／封阻"], ["pass", "傳球／抄截"], ["lob", "高吊傳球"], ["bounce", "地板傳球"], ["sprint", "衝刺"], ["guard", "貼防／背後運球"], ["call", "叫掩護"], ["k_up", "花式：停頓"], ["k_down", "花式：後撤步"], ["k_left", "花式：左"], ["k_right", "花式：右"]]
var waiting := ""
func _s_keys() -> void:
	head("鍵盤設定"); var a := area(); waiting = ""; var keep: SlantButton = null
	for i in ACTIONS.size():
		var k: String = ACTIONS[i][0]; var at := Vector2(a.position.x + 20 + (i % 3) * 400.0, a.position.y + 96 + int(i / 3.0) * 78.0); lab(ACTIONS[i][1], at + Vector2(0, 12), 20)
		var b := btn(OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(PlayerInput.binds[k][0]) if not OS.has_feature("web") and DisplayServer.get_name() != "headless" else PlayerInput.binds[k][0]), at + Vector2(180, 0), func() -> void: pass, Vector2(190, 54)); b.fsize = 20
		b.pressed.connect(func() -> void: _wait_key(k, b))
		if k == str(ctx): keep = b
	first = keep if keep else first
	lab("撳一個動作，再撳新的按鍵。Esc 取消。已用的按鍵會互換。", Vector2(a.position.x + 20, a.position.y + 500), 20, Kit.GREY)
	btn("還原預設", Vector2(a.end.x - 240, a.position.y + 490), func() -> void: PlayerInput.load_binds({}); SaveGame.data.settings.binds = {}; SaveGame.store(); go("keys"), Vector2(240, 54)).fsize = 20
func _wait_key(k: String, b: SlantButton) -> void: waiting = k; b.label = "請按鍵…"; b.queue_redraw()
func _input(e: InputEvent) -> void:
	super(e)
	if waiting == "" or current != "keys" or not e is InputEventKey or not e.pressed or e.echo: return
	get_viewport().set_input_as_handled(); var k := waiting; waiting = ""
	if e.physical_keycode != KEY_ESCAPE:
		if PlayerInput.rebind(k, e.physical_keycode): SaveGame.data.settings.binds = PlayerInput.saved_binds(); SaveGame.store()
		else: toast("這個按鍵不能使用")
	go("keys", k)
