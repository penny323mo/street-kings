class_name EndScreens
extends LobbyScreens
## The end of a match (CR-087 FS-07), one page for both sports. Left: how it went and what it brought. Right: the best man, the next goal and how much nearer it is, and one big button that plays on.
const LINE := 33.0
## play: [picture, words, what it does, words below]. small: [[picture, word, what it does, width], ...], from the left; the last pages of a match have at most four.
func _ending(r: Dictionary, word: String, why: String, table: Callable, best: String, play: Array, small: Array) -> void:
	var a := area(); var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var won_: bool = r.won; var x := a.position.x + 16; var foot: bool = r.cfg.get("sport", "") == "football"
	var top := Control.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; add(top, Vector2(x, a.position.y)); var w := Kit.width(word, 58) + 66.0
	top.draw.connect(func() -> void: Kit.panel(top, Rect2(6, 6, w, 78), Color(0, 0, 0, 0.35)); Kit.panel(top, Rect2(0, 0, w, 78), Kit.GOLD if won_ else Color("5b6478")); Kit.text(top, word, Vector2(w / 2.0, 39), 58, Kit.INK if won_ else Color.WHITE, null, 1); Kit.text(top, "%d – %d" % [r.score[0], r.score[1]], Vector2(w + 26.0, 38), 64, Color.WHITE, Kit.num, 0))
	lab(why, Vector2(x + w + 40.0 + Kit.width("%d – %d" % [r.score[0], r.score[1]], 64, Kit.num), a.position.y + 30), 20)
	var t := Control.new(); t.mouse_filter = MOUSE_FILTER_IGNORE; add(t, Vector2(x, a.position.y + 96)); t.draw.connect(table.bind(t, r))
	var L: Array = r.lines.slice(0, 4); var y := minf(a.position.y + (446.0 if r.ids.size() > 4 else 350.0), a.end.y - 78.0 - L.size() * LINE)          # what it brought, one after the other
	for i in L.size():
		var l := Control.new(); l.mouse_filter = MOUSE_FILTER_IGNORE; add(l, Vector2(x, y + i * LINE)); var h: String = L[i][0]; var d: String = L[i][1]; var hw := maxf(Kit.width(h, 19) + 34.0, 132.0); var room_ := rx - x - hw - 30.0
		l.draw.connect(func() -> void: Kit.panel(l, Rect2(0, 0, hw, 28), Kit.GOLD, 0.3); Kit.text(l, h, Vector2(hw / 2.0, 14), 19, Kit.INK, null, 1); Kit.text(l, d, Vector2(hw + 14.0, 14), 19, Kit.MIST, Kit.body, 0, 4, Color(Kit.INK, 0.8), room_))
		l.modulate.a = 0.0; var tw := l.create_tween(); tw.tween_interval(0.35 + i * 0.22); tw.tween_property(l, "modulate:a", 1.0, 0.16)
	var goal: Dictionary = r.get("goal", {}); var card := 164.0 if not goal.is_empty() else 0.0; var ph := 128.0
	if best != "":
		var ch := a.size.y - ph - card - 24.0; char_view = CharView.new(Vector2(rw, ch * 1.45)); char_view.football = foot; var win := Control.new(); win.clip_contents = true; win.mouse_filter = MOUSE_FILTER_IGNORE; add(win, Vector2(rx, a.position.y + 30)); win.size = Vector2(rw, ch - 20.0); win.add_child(char_view); char_view.size = Vector2(rw, ch * 1.45); char_view.show_char(r.ids[int(r.mvp)], true)
		var bw := minf(Kit.width(best, 22) + 40.0, rw); var b := Control.new(); b.mouse_filter = MOUSE_FILTER_IGNORE; add(b, Vector2(rx + (rw - bw) / 2.0, a.position.y)); b.draw.connect(func() -> void: Kit.panel(b, Rect2(0, 0, bw, 34), Color(Kit.INK, 0.9)); Kit.text(b, best, Vector2(bw / 2.0, 17), 22, Kit.GOLD, null, 1, 0, Kit.INK, bw - 26.0))
	if card > 0.0:
		var g: Dictionary = goal.get("then", goal); var c := GoalCard.of(goal, func() -> void: main.sound.play("ui_ok", 0.6); main.to_menu(); _follow(g), Vector2(rw, card)); add(c, Vector2(rx, a.end.y - ph - card - 16.0)); c.size = Vector2(rw, card)
	var p := _icon(play[0], play[1], Vector2(rx, a.end.y - ph - 4.0), play[2], Vector2(rw, ph), play[3] if play.size() > 3 else "", "", SPORT["football" if foot else "basketball"]); p.big = true; p.fsize = 46; first = p
	var sx := x
	for s: Array in small: var sw: float = s[3] if s.size() > 3 else 128.0; var b := _icon(s[0], s[1], Vector2(sx, a.end.y - 64.0), s[2], Vector2(sw, 60)); b.fsize = 18; sx += sw + 6.0

func _s_results() -> void:
	var r: Dictionary = ctx; var c: Dictionary = r.cfg; var home := ["home", Tx.s("main_menu"), main.to_menu]; var small := [home]
	var play := ["ball", Tx.s("res.again"), func() -> void: var n: Dictionary = c.duplicate(); n.erase("seed"); main.start_match(n)]
	match c.kind:
		"world": play = ["map", Tx.s("res.map"), main.open_map.bind(c.home[0])]
		"career":
			if r.won:
				var i := Goals.stage(); small.append(["road", Tx.s("menu.road"), func() -> void: main.to_menu(); go("career")])
				if i >= 0: play = ["road", Tx.s("res.next"), func() -> void: main.to_menu(); go("stage", i), Tx.s("stage." + str(i))]
		"htc": play = ["crown", Tx.s("res.card"), func() -> void: won = r; go("card", c.run)] if r.won else ["crown", Tx.s("res.hold"), func() -> void: main.to_menu(); go("htc")]
		"clutch":
			var id: String = c.clutch; var step: int = c.step; var up: bool = r.won and step < 2; play = ["clock", Tx.s("clutch.next") if up else Tx.s("clutch.again"), _clutch.bind(id, step + int(up))]
			small.append(["clock", Tx.s("clutch.others"), func() -> void: main.to_menu(); clu = id; go("clutch"), 150.0])
	if not r.get("tape", []).is_empty(): small.append(["bars", Tx.s("tape.title"), func() -> void: go("tape", r)])
	if r.rec and not r.rec.marks.is_empty(): small.append(["film", Tx.s("clips.title"), func() -> void: main.play_highlights(r.rec, r, c.get("court", "macau"))])
	var to := Records.advice(c)          # a harder or an easier one, when it is time for it
	if to != int(c.get("level", 0)): var more := to > int(c.level); small.append(["up" if more else "down", Tx.s("res.harder", [Tx.s("level." + str(to))]) if more else Tx.s("res.easier", [Tx.s("level." + str(to))]), func() -> void: SaveGame.data.settings.level = to; SaveGame.store(); var n: Dictionary = c.duplicate(); n.erase("seed"); n.level = to; n["mate_level"] = AIDirector.mate(to); main.start_match(n), 236.0])
	_ending(r, Tx.s("res.win") if r.won else Tx.s("res.loss"), Tx.s("why." + r.why), _table, Tx.s("res.mvp", [Roster.title(r.ids[r.mvp])]) if int(r.mvp) >= 0 else "", play, small)
