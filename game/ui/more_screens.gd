class_name MoreScreens
extends Screens
## Progress screens: main menu, street road, hold the court, characters, challenges, highlight captions.
var sel := 0
var who := ""
var next_run := {}                         # hold the court: the run that starts next, so its opponents can be shown first
var next_look := ""                       # the body of my player when next_run was made: nobody plays beside a twin
var won := {}                              # the results the card screen was opened from

func _s_menu() -> void:
	var a := area(); var x := a.position.x + 24; var y := maxf(a.position.y + 6, size.y * 0.5 - 300)
	lab(Tx.s("main_menu"), Vector2(x, y), 40, Kit.MIST, Kit.bold); lab("★ %d" % Career.stars(), Vector2(x + 250, y + 8), 28, Kit.GOLD, Kit.bold); y += 66
	var done := 0
	for i in Career.STAGES.size(): done += int(int(SaveGame.data.career.get(str(i), 0)) > 0)
	var items := [[Tx.s("menu.world"), Tx.s("menu.world_sub"), func() -> void: go("world")], [Tx.s("menu.road"), Tx.s("menu.road_sub", [done]), func() -> void: go("career")], [Tx.s("menu.hold"), Tx.s("menu.hold_sub", [SaveGame.data.htc.best]), func() -> void: go("htc"), [Tx.s("menu.shoot"), Tx.s("menu.shoot_sub", [SaveGame.data.shoot.best]), func() -> void: go("shoot")]], [Tx.s("menu.quick"), Tx.s("menu.quick_sub"), func() -> void: go("setup"), [Tx.s("menu.clutch"), "★ %d/%d" % [Clutch.total(), Clutch.SITS.size() * 3], func() -> void: go("clutch")]], [Tx.s("menu.chars"), Tx.s("menu.chars_sub"), func() -> void: go("chars")]]
	if not SaveGame.data.flags.tutorial: items.insert(0, [Tx.s("menu.tutorial"), Tx.s("menu.tutorial_sub"), tutorial])
	for it: Array in items:
		var two: bool = it.size() > 3; var b := btn(it[0], Vector2(x, y), it[2], Vector2(182 if two else 370, 66), it[1]); b.left = true
		if two: b = btn(it[3][0], Vector2(x + 188, y), it[3][2], Vector2(182, 66), it[3][1]); b.left = true
		y += 76
	var small := [[Tx.s("menu.challenges"), func() -> void: go("challenges")], [Tx.s("menu.practice"), practice], [Tx.s("menu.records"), func() -> void: go("records")], [Tx.s("menu.settings"), func() -> void: go("settings")]]
	if SaveGame.data.flags.tutorial: small.insert(1, [Tx.s("menu.tutorial"), tutorial])
	for i in small.size(): var b := btn(small[i][0], Vector2(x + (i % 3) * 126, y + 4 + (i / 3) * 54), small[i][1], Vector2(120, 48)); b.fsize = 20
	var v := version(); lab(v, Vector2(x + 258, y + 70), Kit.fit(v, 17, 112.0, Kit.body), Kit.GREY)          # the last place of the second row is always free; below it a phone has its home bar

## Who walks: every character has a journey of their own (CR-050).
func _s_world() -> void:
	var W: Dictionary = SaveGame.data.world; var a := area(); head(Tx.s("menu.world")); var me: String = ctx if ctx is String else (W.me if W.me != "" else SaveGame.data.last.me)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(me)
	var x := a.position.x + 390; var y := a.position.y + 84; var ppl := people(); var w := minf(a.end.x - x - 10.0, 860.0); var cw := w / 2.0; lab(Tx.s("world.who"), Vector2(x, y), 26, Kit.GOLD, Kit.bold); y += 46
	for i in ppl.size():
		var id: String = ppl[i].id; var began: bool = W.by.has(id); var b := btn(Roster.title(id), Vector2(x + (i % 2) * cw, y + (i / 2) * 76), func() -> void: go("world", id), Vector2(cw - 8, 68), Wx.s("city.%d" % Journey.city_rank(W.by[id])) + Tx.s("gap") + Tx.s("world.crowns", [Journey.crowns(W.by[id])]) if began else Tx.s("world.new")); b.fsize = 24; b.on = id == me; if b.on: first = b
	y += ceili(ppl.size() / 2.0) * 76 + 14; lab(Tx.s("world.about"), Vector2(x + 6, y), 20, Kit.MIST, null, w - 20.0)
	btn(Tx.s("world.go_on") if W.by.has(me) else Tx.s("world.start"), Vector2(a.end.x - 300, a.end.y - 78), main.open_map.bind(me), Vector2(300, 76), "", Kit.TEAL).fsize = 32

func star_text(n: int) -> String: return "★".repeat(n) + "☆".repeat(3 - n)
func _s_career() -> void:
	head(Tx.s("menu.road")); var a := area(); var w := minf((a.size.x - 30) / 4.0, 330.0); var keep: SlantButton
	for i in Career.STAGES.size():
		var s: Dictionary = Career.STAGES[i]; var n := int(SaveGame.data.career.get(str(i), 0)); var p := a.position + Vector2(14 + (i % 4) * w, 116 + (i / 4) * 128)
		if i % 4 == 0: lab(Tx.s("court." + s.court), p + Vector2(4, -32), 20, Kit.GOLD, Kit.bold)
		var ok := Career.open_stage(i); var b := btn(Tx.s("stage." + str(i)) if ok else Tx.s("road.locked"), p, func() -> void: go("stage", i), Vector2(w - 14, 82), star_text(n) if ok else Tx.s("road.before"), Kit.RED if s.has("boss") and ok else Kit.INK); b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.fsize = 24
		if ok: keep = b
	first = keep
func _s_stage() -> void:
	var i: int = ctx; var s: Dictionary = Career.STAGES[i]; var L: Dictionary = SaveGame.data.last; head(Tx.s("road.stage", [i + 1, Tx.s("stage." + str(i))])); var a := area(); var x := a.position.x + 24; var y := a.position.y + 84
	if who == "" or who in s.away: who = L.me if not L.me in s.away else _free(s.away)[0]
	lab(Tx.s("gap").join([Tx.s("court." + s.court), Tx.s("versus", [s.n]), Tx.s("first_to", [s.target]) if s.target > 0 else Tx.s("road.timed", [s.time]), Tx.s("road.level", [Tx.s("level." + str(s.lv))])]), Vector2(x, y), 23)
	lab(Tx.s("road.stars", [Career.goal_text(i), Career.CLEAR_WIN]), Vector2(x, y + 38), 22, Kit.GOLD)
	lab(Tx.s("road.foes", [Career.names(s.away)]), Vector2(x, y + 76), 22); lab(Tx.s("road.pick"), Vector2(x, y + 132), 20)
	var fr := _free(s.away)
	for k in fr.size(): var c := Roster.by_id(fr[k]); var b := btn(Roster.title(c.id), Vector2(x + (k % 3) * 214, y + 168 + (k / 3) * 82), func() -> void: who = c.id; go("stage", i), Vector2(206, 72), Roster.tag(c.id)); b.on = c.id == who; b.fsize = 24; if b.on: first = b
	char_view = CharView.new(Vector2(360, 520)); add(char_view, Vector2(a.end.x - 380, a.position.y + 60)); char_view.size = Vector2(360, 520); char_view.show_char(who)
	var go_ := btn(Tx.s("road.go"), Vector2(a.end.x - 320, a.end.y - 76), func() -> void: play_stage(i), Vector2(310, 74), "", Kit.TEAL); go_.fsize = 32
func _free(away: Array) -> Array: return people().map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return not c in away)
func play_stage(i: int) -> void:
	var s: Dictionary = Career.STAGES[i]; var home: Array = [who]
	var left := _free(s.away).filter(func(c: String) -> bool: return c != who and c != MyPlayer.ID); left.reverse()
	while home.size() < s.n: home.append(left.pop_front())
	SaveGame.data.last.me = who; main.start_match({"kind": "career", "stage": i, "home": home, "away": s.away.duplicate(), "level": s.lv, "mate_level": AIDirector.mate(s.lv), "rules": RuleSet.make("road", s), "court": s.court})

func _s_htc() -> void:
	head(Tx.s("menu.hold")); var a := area(); var x := a.position.x + 24; var L: Dictionary = SaveGame.data.last; var y := a.position.y + 90
	var rules := RuleSet.make("hold"); lab(Tx.s("hold.rules", [rules.target, int(rules.time / 60.0)]), Vector2(x, y - 6), 20, Kit.MIST, null, 640); lab(Tx.s("hold.best"), Vector2(x, y + 134), 22); lab(str(int(SaveGame.data.htc.best)), Vector2(x + 16 + Kit.width(Tx.s("hold.best"), 22, Kit.body), y + 112), 52, Kit.GOLD, Kit.num)
	if next_run.is_empty() or next_run.me != L.me or next_look != MyPlayer.look(): next_look = MyPlayer.look(); next_run = Career.new_run(L.me, mates_for(L.me, 3).home.slice(1))
	var ppl := people()
	for k in ppl.size(): var c: Dictionary = ppl[k]; var b := btn(Roster.title(c.id), Vector2(x + (k % 3) * 214, y + 188 + (k / 3) * 66), func() -> void: L.me = c.id; go("htc"), Vector2(206, 58), c.pos); b.on = c.id == L.me; b.fsize = 22; if b.on: first = b
	char_view = CharView.new(Vector2(360, 520)); add(char_view, Vector2(a.end.x - 380, a.position.y + 60)); char_view.size = Vector2(360, 520); char_view.show_char(L.me)
	scouting(next_run, Vector2(x, y + 394), minf(a.end.x - 340 - x, 860.0))
	btn(Tx.s("hold.start"), Vector2(a.end.x - 320, a.end.y - 76), func() -> void: var r := next_run; next_run = {}; SaveGame.store(); main.start_match(Career.run_match(r)), Vector2(310, 74), "", Kit.TEAL).fsize = 32
## Who comes next, what stands out and what to do about it (REQ-CORE-012).
func scouting(r: Dictionary, at: Vector2, w: float) -> void:
	var s := Career.scout(r); lab(Tx.s("scout.title", [Career.names(s.away), Tx.s("level." + str(s.level))]), at, 21, Kit.GOLD, Kit.bold, w)
	lab(Tx.s("scout.good", [Roster.title(s.id), Tx.s("rate." + s.key), s.value, roundi(s.average)]), at + Vector2(0, 34), 20, Kit.MIST, null, w); lab(Tx.s("scout." + s.kind), at + Vector2(0, 64), 20, Kit.MIST, null, w)
func _s_card() -> void:
	var r: Dictionary = ctx; var a := area(); var c := size.x / 2; mid(Tx.s("hold.held", [r.streak]), a.position.y + 30, 900, 44, Kit.GOLD, Kit.bold); mid(Tx.s("hold.pick"), a.position.y + 100, 600, 24); var o := Career.offer(r)
	if o.is_empty(): btn(Tx.s("hold.next"), Vector2(c - 160, 320), func() -> void: main.start_match(Career.run_match(r)), Vector2(320, 80), "", Kit.TEAL)
	for i in o.size(): var k: Dictionary = o[i]; var b := btn(k.t, Vector2(c - o.size() * 165 + i * 330 + 5, 230), func() -> void: r.cards.append(k.id); main.start_match(Career.run_match(r)), Vector2(320, 190), k.d, [Kit.TEAL, Kit.INK, Kit.RED][i]); b.fsize = 34
	if not r.cards.is_empty(): mid(Tx.s("hold.have", [Tx.s("list").join(r.cards.map(Career.card_title))]), 436, 980, 20)
	scouting(r, Vector2(c - 430, 510), 860)

func _s_chars() -> void:
	head(Tx.s("menu.chars")); var L: Dictionary = SaveGame.data.last; var a := area(); if who == "": who = L.me
	var d := Career.rated(who); var s := Career.sheet(who); var x := a.position.x + 350; var y := a.position.y + 78
	char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(who)
	var ppl := people(); var cw := minf(136.0, (a.end.x - x) / ppl.size())
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("chars"), Vector2(cw - 6, 50)); b.fsize = 19; b.on = c.id == who; if b.on and sel < 0: first = b
	lab(Tx.s("gap").join([Roster.title(who), "#%d" % d.num, Roster.tag(who)]), Vector2(x, y + 58), 24, Kit.GOLD, Kit.bold); lab(Tx.s("chars.points", [s.points, s.earned, Career.GROW_TOTAL]), Vector2(x, y + 92), 20); lab(Tx.s("ult.line", [Tx.s("ult." + d.ult), Tx.s("ult_d." + d.ult)]), Vector2(x, y + 123), 17, Kit.TEAL)
	for i in Career.GROW.size():
		var g: String = Career.GROW[i]; var up := int(s.up.get(g, 0)); var p := Vector2(x + (i % 3) * 272, y + 156 + (i / 3) * 60)
		var b := btn("%s %d" % [Tx.s("rate." + g), d[g]], p, _train.bind(i, g), Vector2(264, 54), Tx.s("plus", [up]) if up > 0 else "", Kit.TEAL if up > 0 else Kit.INK); b.fsize = 21
		if i == sel: first = b
	btn(Tx.s("chars.reset"), Vector2(x, y + 400), func() -> void: Career.reset(who); go("chars"), Vector2(180, 48)).fsize = 19
	var ch := PackedStringArray()
	for c in Roster.LIST: if c.id != who: ch.append("%s %d" % [Roster.title(c.id), Career.chem(who, c.id)])
	lab(Tx.s("chars.chem"), Vector2(x + 196, y + 396), 17, Kit.GREY); lab(Tx.s("gap").join(ch), Vector2(x + 196, y + 420), 19)
	var open := Career.BALLS.filter(func(b: Dictionary) -> bool: return Career.stars() >= b.need); var ids := open.map(func(b: Dictionary) -> String: return b.id)
	pick(Tx.s("chars.ball"), x, y + 464, open.map(func(b: Dictionary) -> String: return Tx.s("ball." + b.id)), maxi(ids.find(SaveGame.data.settings.ball), 0), func(i: int) -> void: SaveGame.data.settings.ball = ids[i]; main.view.ball_skin(ids[i]); SaveGame.store(), 300)
	btn(Tx.s("wear.title"), Vector2(x + 320, y + 464), func() -> void: go("wear"), Vector2(200, 50), "", Kit.TEAL).fsize = 21

## Accessories (CR-059): what the character wears in every match, on the map and in the street.
func _s_wear() -> void:
	head(Tx.s("wear.title")); var a := area(); if who == "": who = SaveGame.data.last.me
	var x := a.position.x + 390; var y := a.position.y + 78; var w := Wear.of(who); if not Wear.open(w.col): w.col = 0
	char_view = CharView.new(Vector2(370, 600)); add(char_view, Vector2(a.position.x + 6, size.y - 612)); char_view.size = Vector2(370, 600); char_view.show_char(who); var ppl := people(); var cw := minf(136.0, (a.end.x - x) / ppl.size())
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("wear"), Vector2(cw - 6, 50)); b.fsize = 19; b.on = c.id == who; if b.on: first = b
	lab(Tx.s("wear.about"), Vector2(x, y + 62), 20); y += 108
	for k: String in Wear.SLOTS: pick(Tx.s("wear." + k), x, y, Wear.SLOTS[k].map(func(o: String) -> String: return Tx.s("wear." + o)), w[k], func(i: int) -> void: _dress(w, k, i), 470); y += 62
	lab(Tx.s("wear.col"), Vector2(x + 4, y + 10), 20); var name_ := lab(Tx.s("dye." + Wear.COLOURS[w.col][0]), Vector2(x + 108 + 8 * 68, y + 10), 20); var row: Array[Swatch] = []
	for i in Wear.COLOURS.size():
		var c: Array = Wear.COLOURS[i]; var b := Swatch.new(); b.tint = c[1]; b.trim = c[2]; b.on = i == w.col; b.need = 0 if Wear.open(i) else int(c[3]); b.disabled = b.need > 0; b.label = Tx.s("dye." + c[0]); b.custom_minimum_size = Vector2(66, 54); b.size = Vector2(66, 54); row.append(b); add(b, Vector2(x + (108.0 if Tx.en() else 86.0) + i * 68, y))
		b.pressed.connect(func() -> void: _dress(w, "col", i); name_.text = b.label; for o in row: o.on = o == b; o.queue_redraw())
	y += 74; btn(Tx.s("wear.turn"), Vector2(x, y), func() -> void: char_view.yaw += PI, Vector2(226, 54)).fsize = 20; btn(Tx.s("wear.off"), Vector2(x + 236, y), func() -> void: SaveGame.data.wear.erase(who); SaveGame.store(); go("wear"), Vector2(226, 54)).fsize = 20
func _dress(w: Dictionary, k: String, v: int) -> void:
	w[k] = v; SaveGame.data.wear[who] = w
	if Wear.bare(w) and w.col == 0: SaveGame.data.wear.erase(who)
	Wear.put(char_view.model, w); SaveGame.store()

func _s_challenges() -> void:
	head(Tx.s("menu.challenges")); var a := area(); var w := minf((a.size.x - 20) / 3.0, 430.0); lab(Tx.s("chal.hint", [Career.stars()]), a.position + Vector2(24, 66), 20, Kit.GOLD)
	for i in Career.CHALLENGES.size():
		var c: Dictionary = Career.CHALLENGES[i]; var ok: bool = SaveGame.data.challenges.has(c.id); var b := btn(("★ " if ok else "") + Career.challenge_title(c), a.position + Vector2(16 + (i % 3) * w, 112 + (i / 3) * 104), func() -> void: pass, Vector2(w - 14, 90), Career.challenge_text(c), Kit.TEAL if ok else Kit.INK); b.fsize = 25
	first = null; var courts := []; var balls := []          # two lines: with five courts one is too long in English
	for k: String in Career.COURT_NEED: if Career.COURT_NEED[k] > 0: courts.append("%s ★%d" % [Tx.s("court." + k), Career.COURT_NEED[k]])
	for b in Career.BALLS: if b.need > 0: balls.append("%s ★%d" % [Tx.s("ball." + b.id), b.need])
	lab(Tx.s("chal.unlock", [Tx.s("gap").join(courts)]), Vector2(a.position.x + 24, a.end.y - 60), 19); lab(Tx.s("gap").join(balls), Vector2(a.position.x + 24, a.end.y - 34), 19)

func _s_clip() -> void:
	var a := area(); lab(Tx.s("clip.of", [Tx.s("tape.title") if main.show_ret == "tape" else Tx.s("clips.title"), ctx.i + 1, ctx.n]) if ctx.n > 1 or main.show_ret == "tape" else Tx.s("clips.last"), Vector2(a.position.x + 10, a.position.y - 4), 26, Kit.GOLD, Kit.bold); lab(ctx.name + Tx.s("gap") + ctx.t, Vector2(a.position.x + 10, a.end.y - 40), 26, Kit.MIST, Kit.bold); var b := btn(Tx.s("clip.skip"), Vector2(a.end.x - 130, a.end.y - 43), main.end_highlights, Vector2(126, 42)); b.fsize = 20

func _result_buttons(r: Dictionary, a: Rect2) -> void:
	var y := a.position.y + (440 if r.ids.size() > 4 else 350)
	for i in mini(r.lines.size(), 4): lab(r.lines[i][0], Vector2(a.position.x + 24, y + i * 30), 20, Kit.GOLD, Kit.bold); lab(r.lines[i][1], Vector2(a.position.x + 176, y + i * 30), 19)
	if not r.get("tape", []).is_empty(): btn(Tx.s("tape.title"), Vector2(a.end.x - 300 - 708, a.end.y - 70), func() -> void: go("tape", r), Vector2(226, 68))
	var bx := a.end.x - 300; var by := a.end.y - 70; var c: Dictionary = r.cfg; var main_t := Tx.s("res.again"); var cb := func() -> void: var n: Dictionary = c.duplicate(); n.erase("seed"); main.start_match(n)
	if c.kind == "world": main_t = Tx.s("res.map"); cb = main.open_map.bind(c.home[0])
	elif c.kind == "career" and r.won: main_t = Tx.s("res.map"); cb = func() -> void: main.to_menu(); go("career")
	elif c.kind == "htc": main_t = Tx.s("res.card") if r.won else Tx.s("res.hold"); cb = (func() -> void: won = r; go("card", c.run)) if r.won else (func() -> void: main.to_menu(); go("htc"))
	btn(main_t, Vector2(bx, by), cb, Vector2(300, 68), "", Kit.TEAL); btn(Tx.s("main_menu"), Vector2(bx - 236, by), main.to_menu, Vector2(226, 68))
	var to := Records.advice(c)
	if to != int(c.get("level", 0)): btn(Tx.s("res.easier", [Tx.s("level." + str(to))]) if to < int(c.level) else Tx.s("res.harder", [Tx.s("level." + str(to))]), Vector2(bx, by - 66), func() -> void: SaveGame.data.settings.level = to; SaveGame.store(); var n: Dictionary = c.duplicate(); n.erase("seed"); n.level = to; n["mate_level"] = AIDirector.mate(to); main.start_match(n), Vector2(300, 56), "", Kit.INK).fsize = 22
	if r.rec and not r.rec.marks.is_empty(): btn(Tx.s("clips.title"), Vector2(bx - 472, by), func() -> void: main.play_highlights(r.rec, r, c.court), Vector2(226, 68))

func _s_pause() -> void:
	super(); var L: Dictionary = SaveGame.data.last; var x := size.x / 2 + 200; var y := size.y / 2 - 134
	if main.cfg.get("home", []).size() > 1:
		lab(Tx.s("tactic"), Vector2(x, y - 40), 24, Kit.GOLD, Kit.bold); pick(Tx.s("tactic.off"), x, y, Tx.row("off.", range(3)), int(L.off), func(k: int) -> void: L.off = k; main.set_tactic(), 270); pick(Tx.s("tactic.def"), x, y + 60, Tx.row("def.", range(3)), int(L.def), func(k: int) -> void: L.def = k; main.set_tactic(), 270)
func back() -> void:
	match current:
		"stage": main.sound.play("ui_back", 0.6); go("career")
		"clip": main.end_highlights()
		"card": go("results", won) if not won.is_empty() else main.to_menu()
		"challenges", "career", "htc", "chars", "world": main.sound.play("ui_back", 0.6); go("menu")
		_: super()
func _train(i: int, key: String) -> void:
	sel = i
	if Career.train(who, key): go("chars")
	else: toast(Tx.s("chars.full"))

# ---------------------------------------------------------------- keyboard
const ACTIONS := ["up", "down", "left", "right", "shoot", "pass", "lob", "bounce", "sprint", "guard", "call", "pop", "skill", "ult", "k_up", "k_down", "k_left", "k_right"]
var waiting := ""
func _s_keys() -> void:
	head(Tx.s("set.keys")); var a := area(); waiting = ""; var keep: SlantButton = null
	for i in ACTIONS.size():
		var k: String = ACTIONS[i]; var at := Vector2(a.position.x + 20 + (i % 3) * 400.0, a.position.y + 90 + int(i / 3.0) * 66.0); lab(Tx.s("key." + k), at + Vector2(0, 12), 20)
		var b := btn(OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(PlayerInput.binds[k][0]) if not OS.has_feature("web") and DisplayServer.get_name() != "headless" else PlayerInput.binds[k][0]), at + Vector2(200, 0), func() -> void: pass, Vector2(176, 54)); b.fsize = 20
		b.pressed.connect(func() -> void: _wait_key(k, b))
		if k == str(ctx): keep = b
	first = keep if keep else first
	lab(Tx.s("keys.hint"), Vector2(a.position.x + 20, a.position.y + 500), 20, Kit.GREY)
	btn(Tx.s("keys.reset"), Vector2(a.end.x - 240, a.position.y + 490), func() -> void: PlayerInput.load_binds({}); SaveGame.data.settings.binds = {}; SaveGame.store(); go("keys"), Vector2(240, 54)).fsize = 20
func _wait_key(k: String, b: SlantButton) -> void: waiting = k; b.label = Tx.s("keys.wait"); b.queue_redraw()
func _input(e: InputEvent) -> void:
	super(e)
	if waiting == "" or current != "keys" or not e is InputEventKey or not e.pressed or e.echo: return
	get_viewport().set_input_as_handled(); var k := waiting; waiting = ""
	if e.physical_keycode != KEY_ESCAPE:
		if PlayerInput.rebind(k, e.physical_keycode): SaveGame.data.settings.binds = PlayerInput.saved_binds(); SaveGame.store()
		else: toast(Tx.s("keys.bad"))
	go("keys", k)
