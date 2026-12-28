class_name FbScreens
extends EndScreens
## The menus with the football half in them. Used in place of LobbyScreens while SportFlags.football() is on (ADR-017).
const TIMES := [120, 180, 300]
const GOALS := [3, 5, 7, 0]
var fb_sel := 0
var district := -1
var from_fb := false                       # the page of accessories was opened from here and goes back here
var sure := false                          # giving up a season asks twice
func fb_on() -> bool: return true
func _sports() -> Array: return super() + [["foot", FbText.s("menu"), func() -> void: go("fb_hub"), "football"]]
func _s_fb_hub() -> void: SaveGame.data.last.sport = "football"; _lobby()
func _good_at(id: String) -> String: return FbText.s("role." + str(FbCareer.rated(id).fb.role)) if sport() == "football" else super(id)
func _on_pitch() -> bool: return from_fb
func _open_arts() -> void:
	from_fb = sport() == "football"; super(); if from_fb: back_to = "fb_hub"
func _hero(sz: Vector2) -> CharView: return FbHero.new(sz) if sport() == "football" else super(sz)
func _stars() -> int: return FbCareer.stars() if sport() == "football" else super()
func _aim() -> Dictionary: return FbGoals.next() if sport() == "football" else super()
func _modes() -> Array:
	if sport() != "football": return super()
	var D := FbCareer.d(); var won_ := 0
	for i in FbCareer.DISTRICTS.size(): won_ += int(D.league.get(str(i), 0))
	return [["cup", FbText.s("hub.league"), FbText.s("aim.league"), "%d/%d" % [won_, FbCareer.DISTRICTS.size() * 3], go.bind("fb_league")], ["map", Tx.s("menu.world"), Tx.s("menu.world_sub"), "", go.bind("world")], ["crown", Tx.s("menu.hold"), Tx.s("menu.hold_sub", [FbHold.best()]), "", go.bind("fb_hold")], ["bolt", FbText.s("hub.called"), FbText.s("aim.called"), "%d/%d" % [FbCalled.total(), (FbCalled.CREWS.size() + FbCalled.sits().size()) * 3], go.bind("fb_called")],
		["versus", FbText.s("hub.duel"), FbText.s("aim.duel"), "", go.bind("fb_duel")], ["cone", FbText.s("hub.train"), FbText.s("aim.train"), "", go.bind("fb_train")]]
func _new_run(me: String, foot: bool) -> Dictionary: return FbHold.new_run(me, crew().home.slice(1), _pitch()) if foot else super(me, foot)
func _s_fb_hold() -> void: _hold(true)
func _small() -> Array: return super() if sport() != "football" else [["man", FbText.s("hub.s_chars"), go.bind("fb_chars")], ["medal", FbText.s("hub.s_feats"), go.bind("fb_feats")], ["bars", FbText.s("hub.s_records"), go.bind("fb_records")], ["gear", Tx.s("menu.settings"), go.bind("settings")]]
func _setup() -> Array: return super() if sport() != "football" else [FbText.s("hub.quick"), Tx.s("versus", [3]) + Tx.s("gap") + FbStage.title(_pitch(), "en" if Tx.en() else "zh") + Tx.s("gap") + Tx.s("level." + str(SaveGame.data.settings.level)), go.bind("fb_setup"), kick_off, FbText.s("alpha")]
func _who_view(id: String, w := 360.0) -> void: var a := area(); char_view = CharView.new(Vector2(w, 560)); char_view.football = true; add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(w, 560); char_view.show_char(id)
## Everybody one can play as, side by side. Returns the height used.
func _choose(me: String, at: Vector2, w: float, per: int, cb: Callable) -> float:
	var ppl := people(); var cw := w / per
	for i in ppl.size(): var id: String = ppl[i].id; var b := btn(Roster.title(id), at + Vector2((i % per) * cw, (i / per) * 60), cb.bind(id), Vector2(cw - 6, 52)); b.face = id; b.fsize = 20; b.on = id == me; if b.on: first = b
	return ceili(float(ppl.size()) / per) * 60.0
# ---- the district league ----
func _s_fb_league() -> void:
	sure = false; var se: Dictionary = FbCareer.d().season
	if se.is_empty(): _new_season()
	else: _season(se)
func _new_season() -> void:
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.league")); if FinaleView.open(true): _end_again(true, FbText.s("hub.league"))
	_who_view(L.me, 330.0); var x := a.position.x + 350.0; var y := a.position.y + 70.0; var w := a.end.x - x - 6.0; var all := FbCareer.DISTRICTS.size()
	if district < 0 or not FbCareer.open_district(district): district = range(all).filter(FbCareer.open_district)[-1]
	var about := lab(FbText.s("lg.about"), Vector2(x, y), 20, Kit.MIST, null, w); y += about.get_line_count() * 28.0 + 14.0
	var ppl := people().size(); var per := ppl if w / ppl >= 137.0 else ceili(ppl / 2.0); var low := a.end.y - 78.0 - 16.0 - ceili(float(ppl) / per) * 60.0 - 36.0; var gap := 16.0; var cw := (w - gap * (all - 1)) / all; var ch := clampf(low - y - 14.0, 190.0, 330.0)
	for i in all:          # the four pitches from the first to the last (CR-166)
		var o: Dictionary = FbCareer.DISTRICTS[i]; var ok := FbCareer.open_district(i); var b := DistrictCard.new(); b.n = i + 1; b.label = FbCareer.district(i); b.place = "fb_" + str(o.pitch); b.level = FbText.s("lg.level", [Tx.s("level." + str(o.lv))]); b.stars = int(D.league.get(str(i), 0)); b.shut = "" if ok else FbText.s("lg.locked"); b.last = i == all - 1; b.fsize = 24
		b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.on = ok and i == district; b.custom_minimum_size = Vector2(cw, ch); b.pressed.connect(func() -> void: main.sound.play("ui_ok", 0.6); district = i; go("fb_league")); add(b, Vector2(x + i * (cw + gap), y)); b.size = Vector2(cw, ch)
	y += ch + 14.0; lab(FbText.s("lg.who"), Vector2(x, y), 22, Kit.GOLD, Kit.bold); y += 36.0; _choose(L.me, Vector2(x, y), w, per, func(id: String) -> void: L.me = id; go("fb_league"))
	btn(FbText.s("lg.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: D.season = FbCareer.new_season(district, L.me); SaveGame.store(); go("fb_league"), Vector2(300, 76), "", Kit.TEAL).fsize = 30
func _season(se: Dictionary) -> void:
	var a := area(); var final_ := int(se.round) == FbCareer.FINAL; head(FbCareer.district(se.d) + Tx.s("gap") + (FbText.s("lg.final") if final_ else FbText.s("lg.next", [int(se.round) + 1]))); _who_view(se.me, 330.0); var x := a.position.x + 350; var y := a.position.y + 90
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, Vector2(x, y)); c.draw.connect(_fb_league.bind(c, se)); y += 254; lab(FbText.s("lg.drawn"), Vector2(x, y), 16, Kit.GREY); y += 44; var m := FbCareer.cfg(se)
	var h := 84.0; var mine := FaceRow.of(m.home, false, h); mine.named = true; add(mine, Vector2(x, y)); var mw: float = m.home.size() * mine.step(); lab(Tx.s("vs"), Vector2(x + mw + 14.0, y + 20.0), 38, Kit.GOLD, Kit.num); var foes := FaceRow.of(m.away, true, h); foes.named = true; add(foes, Vector2(x + mw + 80.0, y))
	var px := x + 644.0; var pw := minf(a.end.x - px, 440.0); add(PlaceView.of("fb_" + str(m.pitch), Vector2(pw, pw * 0.5625)), Vector2(px, a.position.y + 78.0)); lab(FbText.s("lg.level", [Tx.s("level." + str(m.level))]), Vector2(px, a.position.y + 88.0 + pw * 0.5625), 22, Kit.GOLD, Kit.bold)          # where, who with whom, and how strong they are (CR-116)
	var q := btn(FbText.s("lg.quit"), Vector2(x, a.end.y - 66), func() -> void: pass, Vector2(220, 56)); q.fsize = 20; q.pressed.connect(func() -> void:
		if sure: FbCareer.d().season = {}; SaveGame.store(); go("fb_league"); return
		sure = true; q.label = FbText.s("lg.sure"); q.queue_redraw())
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); main.start_match(m), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32
func _fb_league(c: Control, se: Dictionary) -> void:
	var t := FbCareer.table(se); var y := 12.0; var cols := [[FbText.s("lg.w"), 330.0], [FbText.s("lg.l"), 400.0], [FbText.s("lg.gd"), 480.0], [FbText.s("lg.pts"), 570.0]]
	for k: Array in cols: Kit.text(c, k[0], Vector2(k[1], y), 18, Kit.GREY, null, 1)
	y += 38
	for i in 4:
		var r: Dictionary = se.rows[t[i]]; var me: bool = t[i] == 0; Kit.panel(c, Rect2(0, y - 22, 620, 46), Color(Kit.GOLD if me else Kit.INK, 0.30 if me else 0.72)); Kit.panel(c, Rect2(0, y - 22, 14, 46), Kit.TEAL if i < 2 else Kit.GREY)
		Kit.text(c, str(i + 1), Vector2(36, y), 25, Kit.GOLD if i < 2 else Kit.GREY, Kit.num, 1); Kit.text(c, FbCareer.team_title(se, t[i]), Vector2(62, y), 21, Kit.MIST, null, 0, 0, Kit.INK, 230.0)
		for k: Array in [[r.w, 330.0], [r.l, 400.0], ["0" if r.gf == r.ga else "%+d" % (r.gf - r.ga), 480.0], [r.pts, 570.0]]: Kit.text(c, str(k[0]), Vector2(k[1], y), 25, Color.WHITE, Kit.num, 1)
		y += 52

# ---- training and one against one (CR-062) ----
var rival := "rocco"
func _pitch() -> String: var keys := FbStage.PITCHES.keys(); return keys[mini(FbCareer.d().setup.pitch, keys.size() - 1)]
func _s_fb_train() -> void:
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.train")); _who_view(L.me); var x := a.position.x + 390; var y := a.position.y + 78; var w := a.end.x - x
	y += _choose(L.me, Vector2(x, y), row_w(x, w), maxi(people().size(), 6), func(id: String) -> void: L.me = id; go("fb_train")) + 4.0; var h := minf((a.end.y - y - 54.0) / 2.0, 260.0)          # the whole width of the page (CR-175)
	for i in FbDrill.LIST.size():
		var k: Dictionary = FbDrill.LIST[i]; var b := DrillTile.of(k.id, FbText.s("dr." + k.id), FbText.s("dr_d." + k.id), int(D.drill.get(k.id, 0)), k.stars, FbText.s("tr.best", [int(D.best.get(k.id, 0))]), func() -> void: main.sound.play("ui_ok", 0.6); SaveGame.store(); main.start_match(FbDrill.cfg(k.id, L.me, _pitch())))
		_tile(b, Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * h), Vector2(w / 2.0 - 8, h - 10.0)); if i == 0: first = b
	lab(FbText.s("tr.about"), Vector2(x, y + 2.0 * h + 4.0), 18, Kit.MIST, null, w)
func _duel_pick(id: String, them: bool) -> void:
	main.sound.play("ui_ok", 0.6)
	if them: rival = id
	else: SaveGame.data.last.me = id
	go("fb_duel")
## Two men face to face, and between them who it may be and what each of them is good at (CR-168).
func _s_fb_duel() -> void:
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.duel")); var twin: String = L.me if L.me != MyPlayer.ID else MyPlayer.look()
	if rival == twin: rival = Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin)[0].id
	var side := clampf(a.size.x * 0.235, 250.0, 340.0); var tall := minf(side * 1.7, a.size.y - 150.0); var feet := a.end.y - 84.0
	for who_: Array in [[L.me, false, a.position.x], [rival, true, a.end.x - side]]:
		var v := CharView.new(Vector2(side, tall)); v.football = true; v.them = who_[1]; v.yaw = -0.45 if who_[1] else 0.45; add(v, Vector2(who_[2], feet - tall)); v.size = Vector2(side, tall); v.show_char(who_[0])
		if not who_[1]: char_view = v
	var x := a.position.x + side + 10.0; var w := a.size.x - side * 2.0 - 20.0; var y := a.position.y + 66.0; var gap := 8.0; y += maxf(0.0, (a.end.y - 100.0 - y - 316.0 - DuelSheet.high()) * 0.5)          # in the middle of a high screen
	var foes := Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin).map(func(c: Dictionary) -> String: return c.id)
	for row: Array in [[people().map(func(c: Dictionary) -> String: return c.id), false, "duel.me"], [foes, true, "duel.foe"]]:
		lab(FbText.s(row[2]), Vector2(x, y), 20, Kit.GOLD, Kit.bold); y += 30.0; var ids: Array = row[0]; var cw := minf((w + gap) / ids.size(), 128.0); var x0 := x + (w + gap - cw * ids.size()) * 0.5
		for i in ids.size():
			var id: String = ids[i]; var b := FaceTile.new(); b.face = id; b.label = Roster.title(id); b.them = row[1]; b.on = id == (rival if row[1] else L.me); b.star = row[1] and int(D.duel.get(id, 0)) > 0; b.custom_minimum_size = Vector2(cw - gap, 88)
			b.pressed.connect(_duel_pick.bind(id, b.them)); add(b, Vector2(x0 + i * cw, y)); b.size = Vector2(cw - gap, 88)
		y += 96.0
	var lv := int(D.duel.get(rival, 0)); add(DuelSheet.of(L.me, rival, FbText.s("duel.beaten", [Tx.s("level." + str(lv - 1))]) if lv > 0 else FbText.s("duel.new"), lv > 0, w), Vector2(x, y + 4.0)); y += DuelSheet.high() + 10.0
	choose(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(v: int) -> void: SaveGame.data.settings.level = v, w); lab(FbText.s("duel.rule"), Vector2(a.position.x + 20.0, a.end.y - 50), 19, Kit.MIST, null, a.size.x - 360.0)
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); main.start_match({"sport": "football", "kind": "duel", "home": [L.me], "away": [rival], "level": int(SaveGame.data.settings.level), "pitch": _pitch(), "time": FbCareer.TIME, "target": FbCareer.TARGET}), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32

# ---- called out: five crews, and matches taken over half way (CR-083) ----
var call_id := "quick"
var call_step := -1                         # of a situation; -1: the next one to be done
func _s_fb_called() -> void:
	if not FbCalled.open(call_id): call_id = "quick"                # first of all: what is marked and what is described are the same one
	var L: Dictionary = SaveGame.data.last; var a := area(); head(FbText.s("hub.called")); _who_view(L.me, 300.0); char_view.yaw = 0.45; var x := a.position.x + 316.0; var y := a.position.y + 78; var crews := FbCalled.is_crew(call_id); var d: Dictionary = FbCalled.by_id(call_id)
	_choose(L.me, Vector2(x, y), row_w(x, 0.0), maxi(people().size(), 6), func(id: String) -> void: L.me = id; go("fb_called")); y += 64
	var w := clampf((a.end.x - x) * 0.42, 390.0, 470.0); var px := x + w + 14.0; var pw := a.end.x - px - 6.0
	for k in 2: var t := btn(FbText.s(["ca.crews", "ca.sits"][k]), Vector2(x + k * w / 2.0, y), func() -> void: call_id = [FbCalled.CREWS, FbCalled.sits()][k][0].id; call_step = -1; go("fb_called"), Vector2(w / 2.0 - 8, 48)); t.on = crews == (k == 0); t.fsize = 23
	var ty := y + 58.0; var i := 0
	for q: Dictionary in FbCalled.CREWS if crews else FbCalled.sits():
		var ok := FbCalled.open(q.id); var b := MomentTile.of(FbText.s("ca." + q.id), (Tx.s("level." + str(q.lv)) if ok else FbText.s("ca.locked")) if crews else "", FbCalled.stars(q.id), func() -> void: main.sound.play("ui_ok", 0.6); call_id = q.id; call_step = -1; go("fb_called"))
		if crews: b.who = FbCalled.crew(q.id, L.me)
		else: var g: Array = q.start.get("score", [0, 0]); b.home = g[0]; b.away = g[1]; b.time = MomentTile.clock(q.time); b.first = int(q.start.get("first", -1))
		_tile(b, Vector2(x, ty + i * 78.0), Vector2(w - 8.0, 70)); b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.on = q.id == call_id; i += 1
	# what one is called out to: they stand on their own ground, or the board as it is when one comes on (CR-169)
	var step := call_step if call_step >= 0 and FbCalled.open(call_id, call_step) else mini(FbCalled.stars(call_id), 2)
	var rule := lab(FbText.s("ca_t." + call_id), Vector2.ZERO, 21, Color.WHITE, null, pw - 8.0); var stars_ := lab(FbText.s("ca_s." + (d.third if crews else "sit")), Vector2.ZERO, 18, Kit.GOLD if crews else Kit.MIST, null, pw - 8.0); var high := [rule.get_line_count() * 35.0, stars_.get_line_count() * 30.0]
	var ph := clampf(a.end.y - 100.0 - y - high[0] - high[1] - (0.0 if crews else 52.0), 230.0, 420.0)          # the words take what they need, the picture has the rest
	add(CalledPoster.of(call_id, FbCalled.crew(call_id, L.me) if crews else [], "fb_" + (str(d.pitch) if crews else _pitch()), Vector2(pw, ph)), Vector2(px, y)); y += ph + 10.0
	if not crews:
		for k in 3: var ok := FbCalled.open(call_id, k); var sw := minf((pw + 6.0) / 3.0, 190.0); var b := btn(FbText.s("ca.step", [k + 1, Tx.s("level." + str(FbCalled.STEPS[k]))]), Vector2(px + k * sw, y), func() -> void: call_step = k; go("fb_called"), Vector2(sw - 6.0, 46)); b.fsize = 19; b.on = k == step; b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE
		y += 52
	rule.position = Vector2(px + 4.0, y); stars_.position = Vector2(px + 4.0, y + high[0])
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); _call(call_id, step), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32
func _call(id: String, step: int) -> void:
	var c := FbCalled.cfg(id, SaveGame.data.last.me, step); if not c.has("pitch"): c["pitch"] = _pitch()
	main.start_match(c)
## An exercise is over (CR-116): how many, how far it is to each star, and what it brought.
func _drill_done(r: Dictionary) -> void:
	var d: Dictionary = r.drill; var id: String = r.cfg.drill; var me: String = r.cfg.home[0]; var k := FbDrill.by_id(id); var word := FbText.s("dr." + id)
	var q := _done(word, d.stars > 0, me, d.stars > 0, ["cone", FbText.s("tr.again"), func() -> void: main.start_match(FbDrill.cfg(id, me, r.cfg.pitch))], [["home", FbText.s("menu.back"), main.to_menu], ["cone", FbText.s("tr.back"), func() -> void: main.to_menu(); go("fb_train"), 150.0]], true)
	_beside(word, FbText.s("tr.times", [r.n]), FbText.s("tr.record") if d.record else "", q); add(DrillSheet.after(id, r.n, k.stars, FbText.s("tr.best", [d.best]), "%s%s%s" % [FbText.s("line.points", [d.points]), Tx.s("gap"), FbText.s("line.points_d", [Roster.title(me)])] if d.points > 0 else "", Vector2(q.size.x, 330.0)), q.position + Vector2(0, 108.0))

# ---- growth, feats, records ----
func _s_fb_chars() -> void:
	head(FbText.s("hub.chars")); var L: Dictionary = SaveGame.data.last; var a := area(); if who == "": who = L.me
	var d := FbCareer.rated(who); var s := FbCareer.sheet(who); var x := a.position.x + 350; var y := a.position.y + 78; _who_view(who, 330.0); y += _choose(who, Vector2(x, y), row_w(x, a.end.x - x), maxi(people().size(), 6), func(id: String) -> void: who = id; fb_sel = -1; go("fb_chars"))
	lab(Tx.s("gap").join([Roster.title(who), FbText.s("role." + d.fb.role)]), Vector2(x, y + 4), 25, Kit.GOLD, Kit.bold); add(GrowthLine.of(s.points, s.earned, FbCareer.GROW_TOTAL, a.end.x - x), Vector2(x, y + 42)); y += 88; var gw := a.end.x - x; var gh := minf((a.end.y - y - 58.0) / 4.0, 88.0); var bw := gw / 4.0; var by := y + 4.0 * gh + 8.0          # the whole width of the page (CR-175)
	for i in FbCareer.GROW.size():
		var g: String = FbCareer.GROW[i]; var up := int(s.up.get(g, 0)); var b := _ability(AbilityButton.of(FbText.s("grow." + g), d.fb[g], up, s.points, _fb_train.bind(i, g)), Vector2(x + (i % 3) * gw / 3.0, y + (i / 3) * gh), Vector2(gw / 3.0 - 8.0, gh - 8.0)); if i == fb_sel: first = b; b.fresh = float(trained); trained = false
	btn(Tx.s("chars.reset"), Vector2(x, by), func() -> void: FbCareer.reset(who); go("fb_chars"), Vector2(bw - 8.0, 50)).fsize = 19
	btn(Tx.s("arts.title"), Vector2(x + bw, by), func() -> void: from_fb = true; back_to = "fb_chars"; go("arts"), Vector2(bw - 8.0, 50), "", Kit.ORANGE).fsize = 23          # CR-142
	btn(Tx.s("wear.title"), Vector2(x + 2.0 * bw, by), func() -> void: from_fb = true; go("wear"), Vector2(bw - 8.0, 50), "", Kit.TEAL).fsize = 21          # accessories, the same ones as in basketball (CR-059)
	btn(Tx.s("cheer.title"), Vector2(x + 3.0 * bw, by), func() -> void: from_fb = true; go("cheers"), Vector2(bw - 8.0, 50), "", Kit.TEAL).fsize = 21          # and the cheers (CR-131)
	_top_of(who, true)
func _fb_train(i: int, key: String) -> void:
	fb_sel = i; var s := FbCareer.sheet(who)
	if FbCareer.train(who, key): trained = true; main.sound.play("perfect", 0.5); go("fb_chars")
	else: toast(Tx.s("chars.none") if s.points <= 0 else Tx.s("chars.top", [FbText.s("grow." + key)]))
const FEAT_ICON := {"goals": "foot", "assists": "pass", "nutmegs": "man", "dribbles": "skill", "tackles": "tackle", "interceptions": "steal", "blocks": "block", "completed": "versus", "clean": "guard", "lead": "bars", "level": "crown", "champ": "cup"}
func _s_fb_feats() -> void:
	head(FbText.s("hub.feats")); var a := area(); var w := minf((a.size.x - 20) / 3.0, 480.0); var x := a.position.x + (a.size.x - w * 3.0) * 0.5 + 6.0; var step := clampf((a.size.y - 100.0) / 4.0, 108.0, 140.0)
	for i in FbCareer.FEATS.size():
		var f: Dictionary = FbCareer.FEATS[i]; var b := Badge.medal(FEAT_ICON[f.k], FbText.s("feat." + f.id), FbText.s("feat_d." + f.id), FbCareer.d().feats.has(f.id), true).toward(int(FbCareer.d().near.get(f.id, 0)), f.n if Career.counted(f) else 1); add(b, Vector2(x + (i % 3) * w, a.position.y + 88 + (i / 3) * step)); b.size = Vector2(w - 14, step - 14.0)
func _s_fb_records() -> void:
	head(FbText.s("hub.records")); var a := area(); var t: Dictionary = FbCareer.d().totals; var pc := func(m: int, n: int) -> String: return "—" if n == 0 else "%d%%" % roundi(100.0 * m / n)
	var v := [["games", t.games, "foot"], ["wins", t.wins, "cup"], ["row", t.best_row, "bolt"], ["mvp", t.mvp, "star"], ["goals", t.goals, "shoot"], ["best_goals", t.best_goals, "crown"], ["assists", t.assists, "pass"], ["shots", t.shots, "rings"], ["on", pc.call(t.on_target, t.shots), "shoot", t.on_target, t.shots], ["pass", pc.call(t.completed, t.passes), "pass", t.completed, t.passes], ["dribbles", t.dribbles, "skill"], ["nutmegs", t.nutmegs, "man"], ["tackles", t.tackles, "tackle"], ["interceptions", t.interceptions, "steal"], ["blocks", t.blocks, "block"], ["kept", pc.call(t.kept, t.live), "shield", t.kept, t.live]]
	_who_view(SaveGame.data.last.me); var x := a.position.x + minf(372.0, a.size.x * 0.25); var w := (a.end.x - x) / 4.0; var step := clampf((a.size.y - 260.0) / 4.0, 80.0, 112.0)
	for i in v.size():
		var q: Array = v[i]; var b := Badge.stat(q[2], str(q[1]), FbText.s("rec." + q[0]), -1.0 if q.size() < 5 else float(q[3]) / maxf(q[4], 1.0), true); b.main_one = i < 4; add(b, Vector2(x + (i % 4) * w, a.position.y + 74.0 + (i / 4) * step)); b.size = Vector2(w - 10.0, step - 10.0)
	var y := a.position.y + 84.0 + step * 4.0; lab(FbText.s("rec.seasons"), Vector2(x, y), 24, Kit.GOLD, Kit.bold); y += 40; var past: Array = FbCareer.d().past; if past.is_empty(): lab(FbText.s("rec.none"), Vector2(x, y), 20, Kit.GREY)
	for i in mini(past.size(), int((a.end.y - y) / 32.0)): var q: Dictionary = past[i]; lab(FbText.s("rec.season", [FbCareer.district(q.d), Roster.title(q.me), FbText.s("place.%d" % q.place), q.w, q.l, q.gf, q.ga]), Vector2(x, y + i * 32), 20, Kit.GOLD if q.place == 0 else Kit.MIST)

# ---- one match of one's own choice ----
func _s_fb_setup() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(FbText.s("hub.quick")); var x := a.position.x + 370; var P: Dictionary = FbCareer.d().setup; _who_view(L.me, 340.0)
	var room_ := a.end.x - x; var from := minf(x, a.end.x - 127.0 * people().size()); _choose(L.me, Vector2(from, a.position.y + 78), minf(a.end.x - from, 1120.0), maxi(people().size(), 6), func(id: String) -> void: L.me = id; go("fb_setup"))
	var y := a.position.y + 156
	var ks := FbStage.PITCHES.keys(); var w := clampf(room_ - 560.0, 440.0, 620.0); var cw := minf(minf(room_ - w - 20.0, 560.0), (a.end.y - 206.0 - y) / 0.5625)          # the pitch as big as the team-mates and the button under it allow (CR-173)
	place_card(ks, ks[int(P.pitch) % ks.size()], Vector2(x + w + 16.0, y), Vector2(cw, cw * 0.5625), func(k: String) -> void: P.pitch = ks.find(k), func(k: String) -> String: return FbStage.title(k, "en" if Tx.en() else "zh"), "", [], "fb_").fsize = 28
	var row := MateRow.of(others(L.me), FbCareer.d().mates, 2, true, func(k: Array) -> void: main.sound.play("ui_ok", 0.6); FbCareer.d().mates = k); add(row, Vector2(x + w + 16.0, y + cw * 0.5625 + 10.0)); row.size = Vector2(cw, 106)
	choose(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(i: int) -> void: SaveGame.data.settings.level = i, w); y += 64
	choose(FbText.s("setup.time"), x, y, TIMES.map(func(t: int) -> String: return Tx.s("minutes", [t / 60])), P.time, func(i: int) -> void: P.time = i, w); y += 64
	choose(FbText.s("setup.goal"), x, y, GOALS.map(func(t: int) -> String: return FbText.s("setup.goals", [t]) if t > 0 else FbText.s("setup.free")), P.goal, func(i: int) -> void: P.goal = i, w); y += 82
	var d := FbCareer.rated(L.me); lab(Tx.s("gap").join([Roster.title(L.me), FbText.s("role." + d.fb.role)]), Vector2(x, y), 25, Kit.GOLD, Kit.bold); _bars(FbCareer.GROW.map(func(g: String) -> Array: return [FbText.s("grow." + g), d.fb[g]]), Vector2(x, y + 44), 2, minf(258.0, (w + 16.0) / 2.0))
	btn(FbText.s("rules"), Vector2(a.end.x - 300 - 226, a.end.y - 70), go.bind("fb_rules"), Vector2(214, 60)).fsize = 22
	btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), kick_off, Vector2(300, 76), "", Kit.TEAL).fsize = 32
## The rules of the street game (CR-223): what a foul brings, and what there is not in a cage.
const RULES := ["foul", "free", "pen", "aim", "cage", "start"]
func _s_fb_rules() -> void:
	head(FbText.s("rules")); var a := area(); var w := minf((a.size.x - 24.0) * 0.5, 620.0); var x := a.position.x + (a.size.x - w * 2.0 - 24.0) * 0.5; var h := minf((a.size.y - 100.0) / 3.0, 190.0)
	var back_ := Control.new(); back_.mouse_filter = MOUSE_FILTER_IGNORE; add(back_, Vector2.ZERO); back_.draw.connect(func() -> void: for i in RULES.size(): var r := Rect2(x - 18.0 + (i % 2) * (w + 24.0), a.position.y + 78.0 + (i / 2) * h, w + 14.0, h - 12.0); Kit.panel(back_, r, Color(Kit.INK, 0.86), 0.06); Kit.panel(back_, Rect2(r.position, Vector2(7.0, r.size.y)), Kit.GOLD, 0.06))
	for i in RULES.size():
		var at := Vector2(x + (i % 2) * (w + 24.0), a.position.y + 88.0 + (i / 2) * h); lab(FbText.s("ru." + RULES[i]), at, 26, Kit.GOLD, Kit.bold); lab(FbText.s("ru_d." + RULES[i]), at + Vector2(0, 38), 20, Kit.MIST, Kit.body, w - 24.0)
## The team of the quick match: who was chosen first, then anybody; the other three are against them.
func crew() -> Dictionary:
	var me: String = SaveGame.data.last.me; var rest := others(me); var got: Array = FbCareer.d().mates.filter(func(m: String) -> bool: return m in rest); rest.shuffle(); rest = got + rest.filter(func(m: String) -> bool: return not m in got)
	return {"home": [me] + rest.slice(0, 2), "away": rest.slice(2, 5)}
func kick_off() -> void:
	var L: Dictionary = SaveGame.data.last; if not people().any(func(c: Dictionary) -> bool: return c.id == L.me): L.me = "lok"
	var P: Dictionary = FbCareer.d().setup; var keys := FbStage.PITCHES.keys()
	var t := crew(); SaveGame.store(); var lv: int = SaveGame.data.settings.level
	main.start_match({"sport": "football", "kind": "football", "home": t.home, "away": t.away, "level": lv, "mate_level": lv, "pitch": keys[mini(P.pitch, keys.size() - 1)], "time": TIMES[mini(P.time, TIMES.size() - 1)], "target": GOALS[mini(P.goal, GOALS.size() - 1)]})
func _s_fb_results() -> void:
	if ctx.cfg.get("kind", "") == "drill": _drill_done(ctx); return
	var r: Dictionary = ctx; var c: Dictionary = r.cfg; var up: bool = c.get("kind", "") == "sit" and r.won and int(c.get("step", 0)) < 2; var small := [["home", FbText.s("menu.back"), main.to_menu]]
	var play := ["foot", FbText.s("again"), func() -> void: var k: Dictionary = c.duplicate(); k.erase("seed"); main.start_match(k)]
	match str(c.get("kind", "")):
		"league": play = ["cup", FbText.s("lg.back"), func() -> void: main.to_menu(); go("fb_league")]
		"world": play = ["map", Tx.s("res.map"), main.open_map.bind(c.home[0])]
		"hold": play = ["crown", Tx.s("res.card"), func() -> void: go("card", c.run)] if r.won else ["crown", Tx.s("res.hold"), func() -> void: main.to_menu(); go("fb_hold")]
		"duel": small.append(["versus", FbText.s("duel.back"), func() -> void: main.to_menu(); go("fb_duel"), 150.0])
		_: if c.has("called"): play = ["bolt", FbText.s("ca.next" if up else "again"), func() -> void: _call(c.called, int(c.get("step", 0)) + int(up))]; small.append(["bolt", FbText.s("ca.back"), func() -> void: main.to_menu(); go("fb_called"), 150.0])
	if r.get("finale", false): play = _to_end(true, c.home[0])
	if main.fb != null and main.fb.view.moments.reel.size(): small.append(["film", Tx.s("clips.title"), _reel.bind(r)])
	_ending(r, FbText.s("win" if r.won else "loss"), "", _fb_table, FbText.s("mvp", [Roster.title(r.ids[int(r.mvp)])]) if int(r.mvp) >= 0 else "", play, small)
## The best goals once more, from the pictures the match has left behind (CR-129). They are shown on the pitch that still stands behind the page.
func _reel(r: Dictionary, i := 0) -> void:
	var v := main.fb.view; var l := v.moments.best(main.fb.run.sim)
	if i >= l.size(): v.moments.leave(v); go("fb_results", r); return
	var g := l[i]; var t := FbText.s("gk." + str(g.k)); var id := str(r.ids[g.who])
	go("fb_clip", {"r": r, "i": i, "n": l.size(), "id": id, "name": Roster.title(id), "t": Tx.s("mark.win", [t]) if g.get("win", false) else t, "team": g.team, "score": g.score, "win": g.get("win", false)}); v.moments.play(v, g, _reel.bind(r, i + 1))
func _s_fb_clip() -> void: _clip(ctx, Tx.s("clips.title"), _reel.bind(ctx.r, int(ctx.i) + 1), _reel.bind(ctx.r, 99))
func _fb_table(c: Control, r: Dictionary) -> void:
	var ks := ["goals", "assists", "shots", "on_target", "passes", "tackles", "dribbles"]; var g := _grown(); var st := _row_step(); var up := 20.0 if st == 48.0 else st * 0.5 - 3.0; var y := 12.0; var w := 82.0 * g; var x0 := 200.0 * g
	for i in ks.size(): Kit.text(c, FbText.s("c." + ks[i]), Vector2(x0 + i * w, y), int(18.0 * g), Kit.GREY, null, 1, 0, Kit.INK, w - 6.0)
	y += st - 14.0
	for tm in 2:
		for i in r.ids.size():
			if r.teams[i] != tm: continue
			var s: Dictionary = r.stats[i]; Kit.panel(c, Rect2(0, y - up, x0 + 6 * w + 44, st - 6.0), Color(Kit.GOLD if i == 0 else Kit.TEAM[tm], 0.24)); Kit.panel(c, Rect2(0, y - up, 14, st - 6.0), Kit.TEAM[tm]); Kit.text(c, Tx.s("you", [Roster.title(r.ids[i])]) if i == 0 else Roster.title(r.ids[i]), Vector2(24, y), int(20.0 * g), Kit.MIST, null, 0, 0, Kit.INK, x0 - 62.0)
			for k in ks.size(): _cell(c, "%d/%d" % [s.completed, s.passes] if ks[k] == "passes" else str(s[ks[k]]), Vector2(x0 + k * w, y), w, i == 0 and _is_top(r, ks[k]))
			y += st
		y += 14
func back() -> void:
	match current:
		"fb_results": main.sound.play("ui_back", 0.6); main.to_menu()
		"fb_clip": main.sound.play("ui_back", 0.6); _reel(ctx.r, 99)
		"fb_league", "fb_setup", "fb_chars", "fb_feats", "fb_records", "fb_train", "fb_duel", "fb_called", "fb_hold": main.sound.play("ui_back", 0.6); SaveGame.store(); go("fb_hub")
		"fb_hub": main.sound.play("ui_back", 0.6); go("title")
		"fb_rules": main.sound.play("ui_back", 0.6); go("fb_setup")
		"card" when FbHold.is_run(ctx): main.sound.play("ui_back", 0.6); main.to_menu(); go("fb_hub")
		"arts" when from_fb: from_fb = false; main.sound.play("ui_back", 0.6); go(back_to)
		"wear", "cheers" when from_fb: from_fb = false; main.sound.play("ui_back", 0.6); go("fb_chars")
		_: super()
