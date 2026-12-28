class_name MoreScreens
extends Screens
## Progress screens: street road, hold the court, characters, challenges, highlight captions.
var sel := 0
var who := ""
var next_run := {}                         # hold the court: the run that starts next, so its opponents can be shown first
var next_look := ""                       # the body of my player when next_run was made: nobody plays beside a twin
var won := {}                              # the results the card screen was opened from

## Who walks: every character has a journey of their own (CR-050).
func _s_world() -> void:
	var W: Dictionary = SaveGame.data.world; var a := area(); head(Tx.s("menu.world")); var me: String = ctx if ctx is String else (W.me if W.me != "" else SaveGame.data.last.me)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(me)
	var x := a.position.x + 390; var y := a.position.y + 84; var ppl := people(); var w := a.end.x - x; var cols := 4 if ppl.size() > 6 and w > 1000.0 else 3; var cw := w / cols; lab(Tx.s("world.who"), Vector2(x, y), 26, Kit.GOLD, Kit.bold); y += 46
	for i in ppl.size():
		var id: String = ppl[i].id; var began: bool = W.by.has(id); var b := btn(Roster.title(id), Vector2(x + (i % cols) * cw, y + (i / cols) * 76), func() -> void: go("world", id), Vector2(cw - 8, 68), Wx.s("city.%d" % Journey.city_rank(W.by[id])) + Tx.s("gap") + Tx.s("world.crowns", [Journey.crowns(W.by[id])]) if began else Tx.s("world.new")); b.fsize = 24; b.face = id; b.on = id == me; if b.on: first = b
	y += ceili(ppl.size() / float(cols)) * 76 + 10; var d: Dictionary = W.by[me] if W.by.has(me) else Journey.fresh(me); var ids := PlaceStrip.places(); var foot := a.end.y - 94.0
	lab(Tx.s("world.places", [ids.filter(func(i: String) -> bool: return Journey.is_open(d, i)).size(), ids.size()]), Vector2(x, y), 22, Kit.GOLD, Kit.bold); y += 38
	var strip := PlaceStrip.new(); strip.d = d; strip.mouse_filter = MOUSE_FILTER_IGNORE; add(strip, Vector2(x, y)); strip.size = Vector2(w - 6.0, minf(foot - y, 380.0))
	var under := y + strip.size.y + 16.0; var tall := foot - under > 110.0; lab(Tx.s("world.about"), Vector2(x, under if tall else foot + 8.0), 20 if tall else 17, Kit.MIST, null, w if tall else a.end.x - 324.0 - x)
	btn(Tx.s("world.go_on") if W.by.has(me) else Tx.s("world.start"), Vector2(a.end.x - 300, a.end.y - 78), main.open_map.bind(me), Vector2(300, 76), "", Kit.TEAL).fsize = 32

func star_text(n: int) -> String: return "★".repeat(n) + "☆".repeat(3 - n)
func _s_career() -> void:
	head(Tx.s("menu.road")); var a := area(); var road := Control.new(); road.mouse_filter = MOUSE_FILTER_IGNORE; add(road, Vector2.ZERO); road.size = size; var mids := PackedVector2Array(); var here := -1; var keep: SlantButton
	var w := minf((a.size.x - 40.0) / 4.0, 350.0); var step := minf((a.end.y - a.position.y - 88.0) / 3.0, 280.0 if a.size.y > 800.0 else 204.0); var x0 := a.position.x + (a.size.x - w * 4.0) / 2.0
	lab("★ %d/%d" % [range(Career.STAGES.size()).reduce(func(n: int, i: int) -> int: return n + int(SaveGame.data.career.get(str(i), 0)), 0), Career.STAGES.size() * 3], a.position + Vector2(60.0 + Kit.width(Tx.s("menu.road"), 40, Kit.bold), 12), 26, Kit.GOLD, Kit.bold); if FinaleView.open(false): _end_again(false, Tx.s("menu.road") + "★ 36/36")
	for i in Career.STAGES.size():
		var s: Dictionary = Career.STAGES[i]; var row := i / 4; var col := i % 4 if row % 2 == 0 else 3 - i % 4; var ok := Career.open_stage(i); var stars := int(SaveGame.data.career.get(str(i), 0)); var p := Vector2(x0 + col * w + 12.0, a.position.y + 114.0 + row * step)
		if i % 4 == 0: lab(Tx.s("court." + s.court), Vector2(x0 + 14.0, p.y - 34.0), 20, Kit.GOLD if ok else Kit.GREY, Kit.bold)
		var b := RoadTile.new(); b.label = Tx.s("stage." + str(i)); b.sub = Tx.s("versus", [s.n]) if ok else (Tx.s("road.before") if Career.open_stage(i - 1) else Tx.s("road.locked")); b.n = i + 1; b.stars = stars; b.boss = s.has("boss"); b.face = s.away[0]; b.them = true
		b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.next = ok and stars == 0; add(b, p); b.size = Vector2(w - 24.0, minf(step - 58.0, 148.0 if a.size.y > 800.0 else 122.0)); b.pressed.connect(func() -> void: main.sound.play("ui_ok", 0.6); go("stage", i)); b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
		mids.append(p + b.size * 0.5); if ok: keep = b; here = i
	road.draw.connect(_road.bind(road, mids, here)); first = keep
## Who has seen the end may see it again (CR-195). after: what stands before it in the head line.
func _end_again(foot: bool, after: String) -> void: _icon("crown", Tx.s("end.again"), area().position + Vector2(96.0 + Kit.width(after, 40, Kit.bold), 0.0), _see_end.bind(foot, SaveGame.data.last.me), Vector2(190, 52)).fsize = 20
func _see_end(foot: bool, me: String) -> void: if not main._wait(Packs.of_people([me], foot), Roster.title(me), _see_end.bind(foot, me)): go("finale", {"foot": foot, "me": me})
## The street from stage to stage: as far as one has come it is lit.
func _road(c: Control, mids: PackedVector2Array, here: int) -> void:
	var pts := PackedVector2Array(); var done := 0; var turn := 46.0
	for i in mids.size():
		if i > 0 and absf(mids[i].y - mids[i - 1].y) > 1.0:          # round the corner into the next row
			var side := 1.0 if i / 4 % 2 == 1 else -1.0; var m := (mids[i] + mids[i - 1]) * 0.5; var ry := (mids[i].y - mids[i - 1].y) * 0.5; var out := c.size.x - Kit.safe(self).position.x if side > 0.0 else Kit.safe(self).position.x; var rx := clampf(absf(out - m.x) - 6.0, turn, 250.0)
			for q in 13: var an := -PI / 2.0 + PI * q / 12.0; pts.append(m + Vector2(cos(an) * rx * side, sin(an) * ry))
		pts.append(mids[i]); if i == here: done = pts.size()
	c.draw_polyline(pts, Color(0.05, 0.06, 0.11, 0.85), 40.0, true); c.draw_polyline(pts, Color("3a4258"), 32.0, true)
	if done > 1: c.draw_polyline(pts.slice(0, done), Color(Kit.ORANGE, 0.85), 32.0, true)
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1]); var u := (pts[i + 1] - pts[i]) / maxf(l, 0.01); var at := 6.0
		while at < l - 6.0: c.draw_line(pts[i] + u * at, pts[i] + u * minf(at + 16.0, l), Color(1, 1, 1, 0.75), 4.0, true); at += 32.0
## One stage: where, how many, what the three stars are for, who stands with you and who against you (CR-115).
func _s_stage() -> void:
	var i: int = ctx; var s: Dictionary = Career.STAGES[i]; var L: Dictionary = SaveGame.data.last; head(Tx.s("road.stage", [i + 1, Tx.s("stage." + str(i))])); var a := area(); var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var ph := 112.0; var x := a.position.x + 20.0; var w := rx - x - 34.0; var y := a.position.y + 70.0
	if who == "" or who in s.away: who = L.me if not L.me in s.away else _free(s.away)[0]
	var pw := clampf(w * 0.40, 330.0, 420.0); var h := pw * 0.5; add(PlaceView.of(s.court, Vector2(pw, h)), Vector2(x, y)); var sheet := StageSheet.new(); sheet.stage = i; sheet.won = int(Career.d().career.get(str(i), 0)); add(sheet, Vector2(x + pw + 6.0, y)); sheet.size = Vector2(w - pw - 6.0, h); y += h + 14.0
	var f := 84.0; var mine := FaceRow.of(_side(i), false, f); mine.named = true; add(mine, Vector2(x + 4.0, y)); var foes := FaceRow.of(s.away, true, f); foes.named = true; var mw: float = s.n * mine.step(); add(foes, Vector2(x + 4.0 + mw + 84.0, y)); lab(Tx.s("vs"), Vector2(x + mw + 18.0, y + 20.0), 38, Kit.GOLD, Kit.num); y += f + 26.0
	lab(Tx.s("road.pick") if s.n > 1 else Tx.s("road.pick1"), Vector2(x + 4.0, y), 20); y += 32.0; var fr := _free(s.away); var bw := w / 3.0
	for k in fr.size(): var c := Roster.by_id(fr[k]); var b := btn(Roster.title(c.id), Vector2(x + (k % 3) * bw, y + (k / 3) * 74), func() -> void: who = c.id; go("stage", i), Vector2(bw - 8.0, 66), Roster.tag(c.id)); b.face = c.id; b.on = c.id == who; b.fsize = 22; if b.on: first = b
	var ch := a.size.y - ph - 84.0; char_view = CharView.new(Vector2(rw, ch)); add(char_view, Vector2(rx, a.position.y + 64.0)); char_view.size = Vector2(rw, ch); char_view.show_char(who)
	var p := _icon("ball", Tx.s("road.go"), Vector2(rx, a.end.y - ph - 4.0), func() -> void: play_stage(i), Vector2(rw, ph), "", "", Kit.ORANGE); p.big = true; p.fsize = 44
func _free(away: Array) -> Array: return people().map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return not c in away)
## You and those who fill in.
func _side(i: int) -> Array:
	var s: Dictionary = Career.STAGES[i]; var home: Array = [who]; var left := _free(s.away).filter(func(c: String) -> bool: return c != who and c != MyPlayer.ID); left.reverse()
	while home.size() < s.n: home.append(left.pop_front())
	return home
func play_stage(i: int) -> void:
	var s: Dictionary = Career.STAGES[i]; var home := _side(i)
	SaveGame.data.last.me = who; main.start_match({"kind": "career", "stage": i, "home": home, "away": s.away.duplicate(), "level": s.lv, "mate_level": AIDirector.mate(s.lv), "rules": RuleSet.make("road", s), "court": s.court})

## Hold the court: the rules in four pictures, how hard it becomes, and both sides of the next match (CR-118).
func _s_htc() -> void: _hold(false)
func _new_run(me: String, _foot: bool) -> Dictionary: return Career.new_run(me, mates_for(me, 3).home.slice(1))
func _hold(foot: bool) -> void:          # the same page for both sports (CR-206)
	head(Tx.s("menu.hold")); var a := area(); var x := a.position.x + 20.0; var L: Dictionary = SaveGame.data.last; var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var ph := 112.0; var w := rx - x - 24.0; var y := a.position.y + 72.0
	if next_run.is_empty() or next_run.me != L.me or next_look != MyPlayer.look() or foot != FbHold.is_run(next_run): next_look = MyPlayer.look(); next_run = _new_run(L.me, foot)
	var rules: Dictionary = {"target": FbHold.TARGET, "time": FbHold.TIME} if foot else RuleSet.make("hold"); var how := PicLine.of([["crown", Tx.s("hold.win"), Kit.GOLD], ["versus", Tx.s("hold.lose"), Kit.TEAM[1]], ["cup", FbText.s("first", [rules.target]) if foot else Tx.s("first_to", [rules.target]), Kit.MIST], ["clock", Tx.s("hold.time", [int(rules.time / 60.0)]), Kit.MIST]], w); add(how, Vector2(x, y)); y += how.size.y + 14.0
	add(HoldLadder.of(FbHold.best() if foot else int(SaveGame.data.htc.best)), Vector2(x + 4.0, y)); y += 98.0; var ppl := people(); var bw := w / 3.0; var tall := a.size.y > 800.0; var bh := 74.0 if tall else 60.0
	for k in ppl.size(): var c: Dictionary = ppl[k]; var b := btn(Roster.title(c.id), Vector2(x + (k % 3) * bw, y + (k / 3) * (bh + 7.0)), func() -> void: L.me = c.id; go(current), Vector2(bw - 8.0, bh)); b.face = c.id; b.on = c.id == L.me; b.fsize = 22; if b.on: first = b
	y += ceilf(ppl.size() / 3.0) * (bh + 7.0) + 9.0; var s := Career.scout(next_run); var f := 108.0 if tall else 92.0
	lab(Tx.s("hold.first", [Tx.s("level." + str(s.level))]), Vector2(x + 4.0, y), 20, Kit.GOLD, Kit.bold, w); y += 32.0; var mine := FaceRow.of([L.me] + next_run.mates, false, f); mine.named = true; add(mine, Vector2(x + 4.0, y)); var foes := FaceRow.of(s.away, true, f); foes.named = true; var mw := mine.ids.size() * mine.step(); add(foes, Vector2(x + 4.0 + mw + 76.0, y)); lab(Tx.s("vs"), Vector2(x + mw + 14.0, y + f * 0.5 - 24.0), 36, Kit.GOLD, Kit.num)
	y += f + 22.0; lab(_watch(s), Vector2(x + 4.0, y), 19, Kit.MIST, null, w); lab(_answer(s), Vector2(x + 4.0, y + 27.0), 19, Kit.MIST, null, w)
	var ch := a.size.y - ph - 84.0; char_view = CharView.new(Vector2(rw, ch)); char_view.football = foot; add(char_view, Vector2(rx, a.position.y + 64.0)); char_view.size = Vector2(rw, ch); char_view.show_char(L.me)
	var p := _icon("crown", Tx.s("hold.start"), Vector2(rx, a.end.y - ph - 4.0), func() -> void: var r := next_run; next_run = {}; SaveGame.store(); main.start_match(Career.run_match(r)), Vector2(rw, ph), "", "", LobbyScreens.SPORT["football"] if foot else Kit.ORANGE); p.big = true; p.fsize = 44 if not Tx.en() else 32
func _watch(s: Dictionary) -> String: return Tx.s("scout.good", [Roster.title(s.id), FbText.s("grow." + s.key) if s.has("foot") else Tx.s("rate." + s.key), s.value, roundi(s.average)])
func _answer(s: Dictionary) -> String: return FbText.s("scout." + s.kind) if s.has("foot") else Tx.s("scout." + s.kind)
## Who comes next, what stands out and what to do about it (REQ-CORE-012).
func scouting(r: Dictionary, at: Vector2, w: float) -> void:
	var s := Career.scout(r); lab(Tx.s("scout.title", [Career.names(s.away), Tx.s("level." + str(s.level))]), at, 21, Kit.GOLD, Kit.bold, w)
	var row := FaceRow.of(s.away, true, 84.0); add(row, at + Vector2(0, 36)); var x: float = s.away.size() * row.step() + 36.0; lab(_watch(s), at + Vector2(x, 34), 20, Kit.MIST, null, w - x); lab(_answer(s), at + Vector2(x, 64), 20, Kit.MIST, null, w - x)
func _s_card() -> void:
	var r: Dictionary = ctx; var a := area(); var c := size.x / 2; mid(Tx.s("hold.held", [r.streak]), a.position.y + 4, 900, 42, Kit.GOLD, Kit.bold); mid(Tx.s("hold.pick"), a.position.y + 62, 600, 22); var o := Career.offer(r); var y := a.position.y + 108.0
	if o.is_empty(): btn(Tx.s("hold.next"), Vector2(c - 160, 320), func() -> void: main.start_match(Career.run_match(r)), Vector2(320, 80), "", Kit.TEAL)
	for i in o.size():
		var k: Dictionary = o[i]; var b := StreetCard.of(k, func() -> void: main.sound.play("ui_ok", 0.6); r.cards.append(k.id); main.start_match(Career.run_match(r)), i); b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); add(b, Vector2(c - o.size() * 143.0 + i * 286.0 + 10.0, y)); b.size = Vector2(266, 324); if i == 0: first = b
	if not r.cards.is_empty(): var w := minf(a.size.x - 20.0, 1240.0); add(StreetCard.hand(r.cards, w), Vector2(c - w / 2.0, y + 340.0))
	scouting(r, Vector2(c - 430, y + 394.0), 860)

func _s_chars() -> void:
	head(Tx.s("menu.chars")); var L: Dictionary = SaveGame.data.last; var a := area(); if who == "": who = L.me
	var d := Career.rated(who); var s := Career.sheet(who); var x := a.position.x + 350; var y := a.position.y + 78
	char_view = CharView.new(Vector2(330, 540)); add(char_view, Vector2(a.position.x + 6, size.y - 556)); char_view.size = Vector2(330, 540); char_view.show_char(who)
	var ppl := people(); var gw := a.end.x - x; var cw := gw / maxi(ppl.size(), 6)          # the whole width of the page (CR-175)
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("chars"), Vector2(cw - 6, 50)); b.face = c.id; b.fsize = 19; b.on = c.id == who; if b.on and sel < 0: first = b
	lab(Tx.s("gap").join([Roster.title(who), "#%d" % d.num, Roster.tag(who)]), Vector2(x, y + 58), 24, Kit.GOLD, Kit.bold); _signature(Tx.s("ult.line", [Tx.s("ult." + d.ult), Tx.s("ult_d." + d.ult)]), Vector2(x, y + 90), gw); add(GrowthLine.of(s.points, s.earned, Career.GROW_TOTAL, gw), Vector2(x, y + 130)); y += 14
	for i in Career.GROW.size():
		var g: String = Career.GROW[i]; var up := int(s.up.get(g, 0)); var p := Vector2(x + (i % 3) * gw / 3.0, y + 156 + (i / 3) * 60)
		var b := _ability(AbilityButton.of(Tx.s("rate." + g), d[g], up, s.points, _train.bind(i, g)), p, Vector2(gw / 3.0 - 8.0, 54)); if i == sel: first = b; b.fresh = float(trained); trained = false
	btn(Tx.s("chars.reset"), Vector2(x, y + 400), func() -> void: Career.reset(who); go("chars"), Vector2(180, 48)).fsize = 19
	var ids_ := Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != who); add(BondRow.with(ids_, ids_.map(func(c: String) -> int: return Career.chem(who, c))), Vector2(x + 190, y + 399)); lab(Tx.s("chars.chem"), Vector2(x + 524, y + 402), 17, Kit.MIST, null, minf(a.end.x - x - 530.0, 560.0)); y += 14; var bw := (gw - 282.0) / 3.0
	var balls: Array[BallButton] = []          # all five of them, not one name after the other (CR-171)
	for i in Career.BALLS.size():
		var id_: String = Career.BALLS[i].id; var b := BallButton.of(Career.BALLS[i], id_ == SaveGame.data.settings.ball, Career.stars(), func() -> void:
			SaveGame.data.settings.ball = id_; main.view.ball_skin(id_); SaveGame.store(); main.sound.play("ui_ok", 0.5)
			for q in balls: q.on = q.look.id == id_; q.queue_redraw())
		b.custom_minimum_size = Vector2(50, 50); balls.append(b); add(b, Vector2(x + i * 54.0, y + 464)); b.size = Vector2(50, 50)
	btn(Tx.s("arts.title"), Vector2(x + 282, y + 464), func() -> void: back_to = "chars"; go("arts"), Vector2(bw - 8.0, 50), "", Kit.ORANGE).fsize = 23
	btn(Tx.s("wear.title"), Vector2(x + 282 + bw, y + 464), func() -> void: go("wear"), Vector2(bw - 8.0, 50), "", Kit.TEAL).fsize = 20
	_top_of(who, false)
	btn(Tx.s("cheer.title"), Vector2(x + 282 + 2.0 * bw, y + 464), go.bind("cheers"), Vector2(bw - 8.0, 50), "", Kit.TEAL).fsize = 20

## Which three of his five skills he takes into a match (CR-141).
var back_to := "chars"                    # the page the skills were opened from
func _s_arts() -> void:
	var fb := _on_pitch(); head(Tx.s("arts.title")); var a := area(); if who == "": who = SaveGame.data.last.me
	var side := 300.0; var x := a.position.x + side + 10.0; var y := a.position.y + 78.0; var w := a.end.x - x; char_view = CharView.new(Vector2(side, 560)); char_view.football = fb; add(char_view, Vector2(a.position.x + 2, size.y - 572)); char_view.size = Vector2(side, 560); char_view.show_char(who)
	var ppl := people(); var cw := w / maxi(ppl.size(), 6)
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("arts"), Vector2(cw - 2, 50)); b.face = c.id; b.fsize = 18; b.on = c.id == who; if b.on: first = b
	lab(Tx.s("arts.about"), Vector2(x, y + 58), 19, Kit.MIST, null, w); y += 92.0; var step := minf((a.end.y - y) / 5.0, 118.0); var row: Array[ArtCard] = []; var mine := SkillBook.on(who, fb)
	for q: String in SkillBook.pool(who, fb): var c := ArtCard.of(who, q, q in mine, func() -> void: _art(row, q), Vector2(w, step - 9.0)); c.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); row.append(c); add(c, Vector2(x, y + step * (row.size() - 1)))
func _art(row: Array[ArtCard], a: String) -> void:
	if not SkillBook.turn(who, a): main.sound.play("ui_back", 0.5); toast(Tx.s("arts.need", [SkillBook.need(who, a)]) if SkillBook.need(who, a) > 0 else Tx.s("arts.full")); return
	main.sound.play("ui_ok", 0.6); var now := SkillBook.on(who, SkillBook.foot(a)); for c in row: c.on = c.art in now; c.queue_redraw()

## Accessories (CR-059): what the character wears in every match, on the map and in the street.
func _on_pitch() -> bool: return false     # FbScreens knows
## His best match, over his head on his own page (CR-139).
func _top_of(id: String, foot: bool) -> void:
	var p := TopPlate.best(id, foot, 318.0); if p != null: var a := area(); add(p, Vector2(a.position.x + 12.0, a.position.y + 76.0))
## What each of them does after a goal and after a win (CR-131). One that is not learnt yet can be looked at, not chosen.
func _s_cheers() -> void:
	head(Tx.s("cheer.title")); var a := area(); if who == "": who = SaveGame.data.last.me
	var x := a.position.x + 390; var y := a.position.y + 78; var w := a.end.x - x; var v := FbCheerView.new(Vector2(370, 600)); v.football = _on_pitch(); v.style = Cheers.of(who); char_view = v; add(v, Vector2(a.position.x + 6, size.y - 612)); v.size = Vector2(370, 600); v.show_char(who)
	var ppl := people(); var cw := w / maxi(ppl.size(), 6)          # the whole width of the page (CR-175)
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("cheers"), Vector2(cw - 6, 50)); b.face = c.id; b.fsize = 19; b.on = c.id == who; if b.on: first = b
	lab(Tx.s("cheer.about"), Vector2(x, y + 62), 19, Kit.MIST, null, w); y += 116; var row: Array[SlantButton] = []; var step := minf((a.end.y - y) / 4.0, 132.0); var tw := w / 3.0          # twelve of them (CR-225)
	for i in FbCheer.ALL.size():
		var c: String = FbCheer.ALL[i]; var ok := Cheers.knows(who, c); var note := Tx.s("cheer.mine") if c == FbCheer.own(who) else (Tx.s("cheer.from", [Roster.title(c)]) if ok else Tx.s("cheer.beat", [Roster.title(c)])) if tw > 300.0 or c == FbCheer.own(who) else Roster.title(c)          # on a square screen the name alone
		var b := btn(Tx.s("cheer." + c), Vector2(x + (i % 3) * tw, y + (i / 3) * step), func() -> void: _cheer(v, row, i), Vector2(tw - 8, step - 10.0), note); b.face = c; b.them = not ok; b.fsize = 23 if tw > 300.0 else 20; b.on = c == v.style; row.append(b)
func _cheer(v: FbCheerView, row: Array[SlantButton], i: int) -> void:
	v.show_cheer(FbCheer.ALL[i]); if not Cheers.choose(who, FbCheer.ALL[i]): toast(Tx.s("cheer.beat", [Roster.title(FbCheer.ALL[i])])); return
	for o in row: o.on = o == row[i]; o.queue_redraw()
func _s_wear() -> void:
	head(Tx.s("wear.title")); var a := area(); if who == "": who = SaveGame.data.last.me
	var x := a.position.x + 390; var y := a.position.y + 78; var w := Wear.of(who); if not Wear.open(w.col): w.col = 0
	char_view = CharView.new(Vector2(370, 600)); char_view.bare = true; char_view.football = _on_pitch(); add(char_view, Vector2(a.position.x + 6, size.y - 612)); char_view.size = Vector2(370, 600); char_view.show_char(who); var ppl := people(); var cw := (a.end.x - x) / maxi(ppl.size(), 6)
	for i in ppl.size(): var c: Dictionary = ppl[i]; var b := btn(Roster.title(c.id), Vector2(x + i * cw, y), func() -> void: who = c.id; go("wear"), Vector2(cw - 6, 50)); b.face = c.id; b.fsize = 19; b.on = c.id == who; if b.on: first = b
	lab(Tx.s("wear.about"), Vector2(x, y + 62), 20); y += 108; var step := clampf((a.end.y - y) / 5.0, 62.0, 88.0)          # five rows
	var lw := 108.0 if Tx.en() else 86.0; var rw := a.end.x - x - lw - 6.0; var sw := clampf((rw - 150.0) / Wear.COLOURS.size(), 60.0, 96.0)          # everything there is to wear, side by side (CR-101)
	for k: String in Wear.SLOTS:
		lab(Tx.s("wear." + k), Vector2(x + 4, y + step * 0.5 - 19.0), 22); var r := SetRow.of(SetRow.Kind.PICK, Wear.SLOTS[k].map(func(o: String) -> String: return Tx.s("wear." + o)), w[k], func(i: int) -> void: main.sound.play("ui_ok", 0.6); _dress(w, k, i)); r.fsize = 21; add(r, Vector2(x + lw, y)); r.size = Vector2(rw, step - 10.0); r.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); y += step
	lab(Tx.s("wear.col"), Vector2(x + 4, y + step * 0.5 - 19.0), 22); var name_ := lab(Tx.s("dye." + Wear.COLOURS[w.col][0]), Vector2(x + lw + 16.0 + Wear.COLOURS.size() * sw, y + step * 0.5 - 19.0), 22); var row: Array[Swatch] = []
	for i in Wear.COLOURS.size():
		var c: Array = Wear.COLOURS[i]; var b := Swatch.new(); b.tint = c[1]; b.trim = c[2]; b.on = i == w.col; b.need = 0 if Wear.open(i) else int(c[3]); b.disabled = b.need > 0; b.label = Tx.s("dye." + c[0]); b.custom_minimum_size = Vector2(sw - 4.0, step - 10.0); b.size = Vector2(sw - 4.0, step - 10.0); row.append(b); add(b, Vector2(x + lw + i * sw, y))
		b.pressed.connect(func() -> void: _dress(w, "col", i); name_.text = b.label; for o in row: o.on = o == b; o.queue_redraw())
	y += step + 6.0; btn(Tx.s("wear.turn"), Vector2(x + lw, y), func() -> void: char_view.yaw += PI, Vector2(226, 54)).fsize = 20; btn(Tx.s("wear.off"), Vector2(x + lw + 236, y), func() -> void: SaveGame.data.wear.erase(who); SaveGame.store(); go("wear"), Vector2(226, 54)).fsize = 20
func _dress(w: Dictionary, k: String, v: int) -> void:
	w[k] = v; SaveGame.data.wear[who] = w
	if Wear.bare(w) and w.col == 0: SaveGame.data.wear.erase(who)
	if char_view.model != null: Wear.put(char_view.model, w)
	SaveGame.store()

const CHAL_ICON := {"tpm": "shoot", "ast": "pass", "reb": "board", "blk": "block", "stl": "steal", "perfect": "rings", "dunk": "dunk", "pts": "ball", "clean": "guard", "lead": "bars", "level": "crown", "streak": "cup"}
func _s_challenges() -> void:
	head(Tx.s("menu.challenges")); var a := area(); var w := minf((a.size.x - 20) / 3.0, 480.0); var x := a.position.x + (a.size.x - w * 3.0) * 0.5 + 6.0; var step := clampf((a.size.y - 238.0) / 4.0, 100.0, 132.0)
	lab(Tx.s("chal.hint"), a.position + Vector2(24, 58), 20, Kit.GOLD)
	for i in Career.CHALLENGES.size():
		var c: Dictionary = Career.CHALLENGES[i]; var b := Badge.medal(CHAL_ICON[c.k], Career.challenge_title(c), Career.challenge_text(c), SaveGame.data.challenges.has(c.id)).toward(int(SaveGame.data.near.get(c.id, 0)), c.n if Career.counted(c) else 1); add(b, Vector2(x + (i % 3) * w, a.position.y + 98 + (i / 3) * step)); b.size = Vector2(w - 14, step - 12.0)
	var t := StarTrack.new(); t.stars = Career.stars(); t.mouse_filter = MOUSE_FILTER_IGNORE; add(t, Vector2(a.position.x + 14, a.end.y - 122.0)); t.size = Vector2(a.size.x - 28.0, 116.0)

func _s_clip() -> void:
	_clip(ctx, Tx.s("tape.title") if main.show_ret == "tape" else Tx.s("clips.title") if ctx.n > 1 else Tx.s("clips.last"), main._next_clip, main.end_highlights)
## One play once more, the same page for both sports (CR-129). c: i, n, id, name, t, team, score, win
func _clip(c: Dictionary, title: String, next: Callable, stop: Callable) -> void:
	var a := area(); lab(title + (Tx.s("gap") + "%d/%d" % [c.i + 1, c.n] if c.n > 1 else ""), Vector2(a.position.x + 10, a.position.y - 4), 26, Kit.GOLD, Kit.bold)
	add(ClipPlate.of(c), Vector2(a.position.x + 10, a.end.y - ClipPlate.H - 6.0)); var more: bool = c.i + 1 < c.n
	if more: btn(Tx.s("clip.next"), Vector2(a.end.x - 322, a.end.y - 64), next, Vector2(156, 58), "", Kit.TEAL).fsize = 22
	btn(Tx.s("clip.skip") if c.n == 1 and main.show_ret != "tape" else Tx.s("back"), Vector2(a.end.x - 160, a.end.y - 64), stop, Vector2(156, 58)).fsize = 22

func _s_pause() -> void:
	super(); var L: Dictionary = SaveGame.data.last; var x := size.x / 2 + 200; var y := size.y / 2 - 134; var now := SoFar.of(main)
	if now != null:
		now.size = Vector2(minf(size.x / 2 - 210.0 - area().position.x, 400.0), now.high()); add(now, Vector2(size.x / 2 - 200.0 - now.size.x, clampf(size.y / 2 - now.size.y * 0.5 - 20.0, area().position.y + 62.0, 400.0)))
	if main.cfg.get("home", []).size() > 1 and main.fb == null:          # football has no such orders
		var pw := minf(area().end.x - x, 440.0); lab(Tx.s("tactic"), Vector2(x, y - 40), 24, Kit.GOLD, Kit.bold); choose(Tx.s("tactic.off"), x, y, Tx.row("off.", range(3)), int(L.off), func(k: int) -> void: L.off = k; main.set_tactic(), pw); choose(Tx.s("tactic.def"), x, y + 60, Tx.row("def.", range(3)), int(L.def), func(k: int) -> void: L.def = k; main.set_tactic(), pw)
func back() -> void:
	match current:
		"stage": main.sound.play("ui_back", 0.6); go("career")
		"clip": main.end_highlights()
		"photo": main.sound.play("ui_back", 0.6); main.close_photo(ctx)
		"card": go("results", won) if not won.is_empty() else main.to_menu()
		"challenges", "career", "htc", "chars", "world": main.sound.play("ui_back", 0.6); go("menu")
		_: super()
func _train(i: int, key: String) -> void:
	sel = i; var s := Career.sheet(who)
	if Career.train(who, key): trained = true; main.sound.play("perfect", 0.5); go("chars")
	else: toast(Tx.s("chars.none") if s.points <= 0 else Tx.s("chars.top", [Tx.s("rate." + key)]))
var trained := false                       # the page is made again because something has just been trained
func _ability(b: AbilityButton, at: Vector2, sz: Vector2) -> AbilityButton: b.custom_minimum_size = sz; add(b, at); b.size = sz; b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); return b
## The signature move with its star, on a plate of its own.
func _signature(t: String, at: Vector2, w: float) -> void:
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, at); var tw := minf(Kit.width(t, 17, Kit.body) + 58.0, w)
	c.draw.connect(func() -> void: Kit.panel(c, Rect2(0, 0, tw, 32), Color(Kit.INK, 0.9)); Kit.panel(c, Rect2(0, 0, 34, 32), Kit.RED); Glyph.star(c, Vector2(17, 16), 10.0, Kit.GOLD); Kit.text(c, t, Vector2(46, 16), 17, Kit.MIST, Kit.body, 0, 0, Kit.INK, tw - 58.0))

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
