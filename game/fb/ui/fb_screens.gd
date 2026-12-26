class_name FbScreens
extends LobbyScreens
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
func _hero(sz: Vector2) -> CharView: return FbHero.new(sz) if sport() == "football" else super(sz)
func _stars() -> int: return FbCareer.stars() if sport() == "football" else super()
func _aim() -> Dictionary:
	if sport() != "football": return super()
	var D := FbCareer.d(); var se: Dictionary = D.season
	if not se.is_empty(): return {"icon": "cup", "title": FbText.s("hub.league"), "text": FbText.s("hub.league_on", [FbCareer.district(se.d), FbText.s("lg.final") if int(se.round) == FbCareer.FINAL else FbText.s("lg.next", [int(se.round) + 1])]), "have": int(se.round), "need": FbCareer.FINAL + 1, "go": "fb_league"}
	for i in FbCareer.DISTRICTS.size():
		var n := int(D.league.get(str(i), 0)); if FbCareer.open_district(i) and n < 3: return {"icon": "cup", "title": FbText.s("aim.district", [FbCareer.district(i)]), "text": FbText.s("hub.league_new"), "have": n, "need": 3, "go": "fb_league"}
	return {"icon": "medal", "title": FbText.s("hub.feats"), "text": FbText.s("aim.feats"), "have": D.feats.size(), "need": FbCareer.FEATS.size(), "go": "fb_feats"}
func _modes() -> Array:
	if sport() != "football": return super()
	var D := FbCareer.d(); var won_ := 0
	for i in FbCareer.DISTRICTS.size(): won_ += int(D.league.get(str(i), 0))
	return [["cup", FbText.s("hub.league"), FbText.s("aim.league"), "%d/%d" % [won_, FbCareer.DISTRICTS.size() * 3], go.bind("fb_league")], ["map", Tx.s("menu.world"), Tx.s("menu.world_sub"), "", go.bind("world")], ["bolt", FbText.s("hub.called"), FbText.s("aim.called"), "%d/%d" % [FbCalled.total(), (FbCalled.CREWS.size() + FbCalled.sits().size()) * 3], go.bind("fb_called")],
		["versus", FbText.s("hub.duel"), FbText.s("aim.duel"), "", go.bind("fb_duel")], ["cone", FbText.s("hub.train"), FbText.s("aim.train"), "", go.bind("fb_train")]]
func _small() -> Array: return super() if sport() != "football" else [["man", FbText.s("hub.s_chars"), go.bind("fb_chars")], ["medal", FbText.s("hub.s_feats"), go.bind("fb_feats")], ["bars", FbText.s("hub.s_records"), go.bind("fb_records")], ["gear", Tx.s("menu.settings"), go.bind("settings")]]
func _setup() -> Array: return super() if sport() != "football" else [FbText.s("hub.quick"), Tx.s("versus", [3]) + Tx.s("gap") + FbStage.title(_pitch(), "en" if Tx.en() else "zh") + Tx.s("gap") + Tx.s("level." + str(SaveGame.data.settings.level)), go.bind("fb_setup"), kick_off, FbText.s("alpha")]
func _who_view(id: String, w := 360.0) -> void: var a := area(); char_view = CharView.new(Vector2(w, 560)); char_view.football = true; add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(w, 560); char_view.show_char(id)
## Everybody one can play as, side by side. Returns the height used.
func _choose(me: String, at: Vector2, w: float, per: int, cb: Callable) -> float:
	var ppl := people(); var cw := w / per
	for i in ppl.size(): var id: String = ppl[i].id; var b := btn(Roster.title(id), at + Vector2((i % per) * cw, (i / per) * 60), cb.bind(id), Vector2(cw - 6, 52)); b.fsize = 20; b.on = id == me; if b.on: first = b
	return ceili(float(ppl.size()) / per) * 60.0
# ---- the district league ----
func _s_fb_league() -> void:
	sure = false; var se: Dictionary = FbCareer.d().season
	if se.is_empty(): _new_season()
	else: _season(se)
func _new_season() -> void:
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.league")); _who_view(L.me); var x := a.position.x + 390; var y := a.position.y + 78; var w := minf(a.end.x - x - 10.0, 820.0)
	if district < 0 or not FbCareer.open_district(district): district = range(FbCareer.DISTRICTS.size()).filter(FbCareer.open_district)[-1]
	lab(FbText.s("lg.about"), Vector2(x, y), 19, Kit.MIST, null, w); y += 84
	for i in FbCareer.DISTRICTS.size():
		var ok := FbCareer.open_district(i); var b := btn(FbCareer.district(i), Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * 84), func() -> void: district = i; go("fb_league"), Vector2(w / 2.0 - 8, 76), star_text(int(D.league.get(str(i), 0))) + Tx.s("gap") + FbText.s("lg.level", [Tx.s("level." + str(FbCareer.DISTRICTS[i].lv))]) if ok else FbText.s("lg.locked")); b.fsize = 22; b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.on = ok and i == district
	y += 178; lab(FbText.s("lg.who"), Vector2(x, y), 22, Kit.GOLD, Kit.bold); y += 38; _choose(L.me, Vector2(x, y), w, 4, func(id: String) -> void: L.me = id; go("fb_league"))
	btn(FbText.s("lg.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: D.season = FbCareer.new_season(district, L.me); SaveGame.store(); go("fb_league"), Vector2(300, 76), "", Kit.TEAL).fsize = 30
func _season(se: Dictionary) -> void:
	var a := area(); var final_ := int(se.round) == FbCareer.FINAL; head(FbCareer.district(se.d) + Tx.s("gap") + (FbText.s("lg.final") if final_ else FbText.s("lg.next", [int(se.round) + 1]))); _who_view(se.me, 330.0); var x := a.position.x + 350; var y := a.position.y + 90
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, Vector2(x, y)); c.draw.connect(_fb_league.bind(c, se)); y += 254; lab(FbText.s("lg.drawn"), Vector2(x, y), 16, Kit.GREY); y += 40; var m := FbCareer.cfg(se)
	lab(FbText.s("lg.versus", [Career.names(m.away)]), Vector2(x, y), 24, Kit.GOLD, Kit.bold); lab(FbText.s("lg.with", [Career.names(m.home.slice(1))]), Vector2(x, y + 38), 22); lab(FbText.s("lg.level", [Tx.s("level." + str(m.level))]), Vector2(x, y + 72), 22)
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
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.train")); _who_view(L.me); var x := a.position.x + 390; var y := a.position.y + 78; var w := minf(a.end.x - x - 10.0, 820.0)
	lab(FbText.s("tr.about"), Vector2(x, y), 19, Kit.MIST, null, w); y += 62; y += _choose(L.me, Vector2(x, y), w, 4, func(id: String) -> void: L.me = id; go("fb_train")) + 14.0
	for i in FbDrill.LIST.size():
		var k: Dictionary = FbDrill.LIST[i]; var at := Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * 142); var b := btn(FbText.s("dr." + k.id) + "  " + star_text(int(D.drill.get(k.id, 0))), at, func() -> void: SaveGame.store(); main.start_match(FbDrill.cfg(k.id, L.me, _pitch())), Vector2(w / 2.0 - 8, 72), FbText.s("tr.need", k.stars) + Tx.s("gap") + FbText.s("tr.best", [int(D.best.get(k.id, 0))]), Kit.TEAL); b.left = true
		lab(FbText.s("dr_d." + k.id), at + Vector2(6, 78), 17, Kit.MIST, null, w / 2.0 - 20); if i == 0: first = b
func _s_fb_duel() -> void:
	var L: Dictionary = SaveGame.data.last; var D := FbCareer.d(); var a := area(); head(FbText.s("hub.duel")); _who_view(L.me); var x := a.position.x + 390; var y := a.position.y + 78; var w := minf(a.end.x - x - 10.0, 820.0); var twin: String = L.me if L.me != MyPlayer.ID else MyPlayer.look()
	if rival == twin: rival = Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin)[0].id
	lab(FbText.s("duel.me"), Vector2(x, y), 22, Kit.GOLD, Kit.bold); y += 36; y += _choose(L.me, Vector2(x, y), w, 4, func(id: String) -> void: L.me = id; go("fb_duel")) + 8.0; lab(FbText.s("duel.foe"), Vector2(x, y), 22, Kit.GOLD, Kit.bold); y += 36; var i := 0
	for c: Dictionary in Roster.LIST:
		if c.id == twin: continue
		var lv := int(D.duel.get(c.id, 0)); var b := btn(Roster.title(c.id), Vector2(x + (i % 3) * w / 3.0, y + (i / 3) * 76), func() -> void: rival = c.id; go("fb_duel"), Vector2(w / 3.0 - 6, 68), FbText.s("duel.beaten", [Tx.s("level." + str(lv - 1))]) if lv > 0 else FbText.s("duel.new")); b.on = c.id == rival; b.fsize = 21; i += 1
	y += 160; pick(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(v: int) -> void: SaveGame.data.settings.level = v, 440); lab(FbText.s("duel.rule"), Vector2(x, a.end.y - 58), 18, Kit.MIST, null, w - 320.0)
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); main.start_match({"sport": "football", "kind": "duel", "home": [L.me], "away": [rival], "level": int(SaveGame.data.settings.level), "pitch": _pitch(), "time": FbCareer.TIME, "target": FbCareer.TARGET}), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32

# ---- called out: five crews, and matches taken over half way (CR-083) ----
var call_id := "quick"
var call_step := -1                         # of a situation; -1: the next one to be done
func _s_fb_called() -> void:
	if not FbCalled.open(call_id): call_id = "quick"                # first of all: what is marked and what is described are the same one
	var L: Dictionary = SaveGame.data.last; var a := area(); head(FbText.s("hub.called")); _who_view(L.me); var x := a.position.x + 390; var y := a.position.y + 78; var w := minf(a.end.x - x - 10.0, 820.0); var crews := FbCalled.is_crew(call_id)
	_choose(L.me, Vector2(x, y), w, 7, func(id: String) -> void: L.me = id; go("fb_called")); y += 64
	for k in 2: var t := btn(FbText.s(["ca.crews", "ca.sits"][k]), Vector2(x + k * w / 2.0, y), func() -> void: call_id = [FbCalled.CREWS, FbCalled.sits()][k][0].id; call_step = -1; go("fb_called"), Vector2(w / 2.0 - 8, 48)); t.on = crews == (k == 0); t.fsize = 23
	y += 58; var i := 0
	for d: Dictionary in FbCalled.CREWS if crews else FbCalled.sits():
		var ok := FbCalled.open(d.id); var b := btn(FbText.s("ca." + d.id) + "  " + star_text(FbCalled.stars(d.id)), Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * 76), func() -> void: call_id = d.id; call_step = -1; go("fb_called"), Vector2(w / 2.0 - 8, 70), (Places.title(d.pitch) + Tx.s("gap") + Tx.s("level." + str(d.lv)) if ok else FbText.s("ca.locked")) if crews else ""); b.fsize = 22; b.left = true
		b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE; b.on = d.id == call_id; i += 1
	y += 236
	var step := call_step if call_step >= 0 and FbCalled.open(call_id, call_step) else mini(FbCalled.stars(call_id), 2)
	if crews: lab(FbText.s("lg.versus", [Career.names(FbCalled.crew(call_id, L.me))]), Vector2(x, y), 21, Kit.GOLD, Kit.bold); y += 34
	else:
		for k in 3: var ok := FbCalled.open(call_id, k); var b := btn(FbText.s("ca.step", [k + 1, Tx.s("level." + str(FbCalled.STEPS[k]))]), Vector2(x + k * 172.0, y), func() -> void: call_step = k; go("fb_called"), Vector2(166, 46)); b.fsize = 19; b.on = k == step; b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE
		y += 56
	lab(FbText.s("ca_t." + call_id), Vector2(x, y), 20, Color.WHITE, null, w - 310.0); y += 68; lab(FbText.s("ca_s." + (FbCalled.by_id(call_id).third if crews else "sit")), Vector2(x, y), 18, Kit.MIST, null, w - 310.0)
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); _call(call_id, step), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32
func _call(id: String, step: int) -> void:
	var c := FbCalled.cfg(id, SaveGame.data.last.me, step); if not c.has("pitch"): c["pitch"] = _pitch()
	main.start_match(c)
func _drill_done(r: Dictionary) -> void:
	var a := area(); var q: Dictionary = r.drill; var id: String = r.cfg.drill; var x := a.position.x + 390; var y := a.position.y + 90; head(FbText.s("dr." + id)); char_view = CharView.new(Vector2(360, 560)); char_view.football = true; add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(r.cfg.home[0], q.stars > 0)
	lab(str(r.n), Vector2(x, y), 110, Color.WHITE, Kit.num); lab(star_text(q.stars), Vector2(x + 180, y + 20), 60, Kit.GOLD); y += 150; lab(FbText.s("tr.need", FbDrill.by_id(id).stars), Vector2(x, y), 22, Kit.MIST); y += 40; lab(FbText.s("tr.record") if q.record else FbText.s("tr.best", [q.best]), Vector2(x, y), 28, Kit.GOLD, Kit.bold); y += 52
	if q.points > 0: lab(FbText.s("line.points", [q.points]) + Tx.s("gap") + FbText.s("line.points_d", [Roster.title(r.cfg.home[0])]), Vector2(x, y), 22, Kit.TEAL, Kit.bold)
	first = btn(FbText.s("tr.again"), Vector2(x, a.end.y - 74), func() -> void: main.start_match(FbDrill.cfg(id, r.cfg.home[0], r.cfg.pitch)), Vector2(300, 68), "", Kit.TEAL); btn(FbText.s("tr.back"), Vector2(x + 316, a.end.y - 74), func() -> void: main.to_menu(); go("fb_train"), Vector2(240, 68))

# ---- growth, feats, records ----
func _s_fb_chars() -> void:
	head(FbText.s("hub.chars")); var L: Dictionary = SaveGame.data.last; var a := area(); if who == "": who = L.me
	var d := FbCareer.rated(who); var s := FbCareer.sheet(who); var x := a.position.x + 350; var y := a.position.y + 78; _who_view(who, 330.0); y += _choose(who, Vector2(x, y), minf(a.end.x - x, 820.0), 7, func(id: String) -> void: who = id; fb_sel = -1; go("fb_chars"))
	lab(Tx.s("gap").join([Roster.title(who), FbText.s("role." + d.fb.role)]), Vector2(x, y + 4), 25, Kit.GOLD, Kit.bold); lab(Tx.s("chars.points", [s.points, s.earned, FbCareer.GROW_TOTAL]), Vector2(x, y + 40), 20); y += 82
	for i in FbCareer.GROW.size():
		var g: String = FbCareer.GROW[i]; var up := int(s.up.get(g, 0)); var b := btn("%s %d" % [FbText.s("grow." + g), d.fb[g]], Vector2(x + (i % 3) * 272, y + (i / 3) * 66), _fb_train.bind(i, g), Vector2(264, 58), Tx.s("plus", [up]) if up > 0 else "", Kit.TEAL if up > 0 else Kit.INK); b.fsize = 21
		if i == fb_sel: first = b
	btn(Tx.s("chars.reset"), Vector2(x, y + 276), func() -> void: FbCareer.reset(who); go("fb_chars"), Vector2(200, 50)).fsize = 19
	btn(Tx.s("wear.title"), Vector2(x + 272, y + 276), func() -> void: from_fb = true; go("wear"), Vector2(200, 50), "", Kit.TEAL).fsize = 21          # accessories, the same ones as in basketball (CR-059)
func _fb_train(i: int, key: String) -> void:
	fb_sel = i
	if FbCareer.train(who, key): go("fb_chars")
	else: toast(Tx.s("chars.full"))
func _s_fb_feats() -> void:
	head(FbText.s("hub.feats")); var a := area(); var w := minf((a.size.x - 20) / 3.0, 430.0)
	for i in FbCareer.FEATS.size():
		var id: String = FbCareer.FEATS[i].id; var ok: bool = FbCareer.d().feats.has(id); var b := btn(("★ " if ok else "") + FbText.s("feat." + id), a.position + Vector2(16 + (i % 3) * w, 96 + (i / 3) * 108), func() -> void: pass, Vector2(w - 14, 94), FbText.s("feat_d." + id), Kit.TEAL if ok else Kit.INK); b.fsize = 25
	first = null
func _s_fb_records() -> void:
	head(FbText.s("hub.records")); var a := area(); var t: Dictionary = FbCareer.d().totals; var pc := func(m: int, n: int) -> String: return "—" if n == 0 else "%d%%" % roundi(100.0 * m / n)
	var v := [["games", t.games], ["wins", t.wins], ["row", t.best_row], ["mvp", t.mvp], ["goals", t.goals], ["best_goals", t.best_goals], ["assists", t.assists], ["shots", t.shots], ["on", pc.call(t.on_target, t.shots)], ["pass", pc.call(t.completed, t.passes)], ["dribbles", t.dribbles], ["nutmegs", t.nutmegs], ["tackles", t.tackles], ["interceptions", t.interceptions], ["blocks", t.blocks], ["kept", pc.call(t.kept, t.live)]]
	var w := minf((a.size.x - 40) / 8.0, 158.0)
	for i in v.size(): var p := a.position + Vector2(20 + (i % 8) * w, 84 + (i / 8) * 104); lab(str(v[i][1]), p, 40, Kit.GOLD, Kit.num); lab(FbText.s("rec." + v[i][0]), p + Vector2(0, 50), Kit.fit(FbText.s("rec." + v[i][0]), 18, w - 8.0, Kit.body))
	var y := a.position.y + 306; lab(FbText.s("rec.seasons"), Vector2(a.position.x + 20, y), 24, Kit.GOLD, Kit.bold); y += 40; var past: Array = FbCareer.d().past; if past.is_empty(): lab(FbText.s("rec.none"), Vector2(a.position.x + 20, y), 20, Kit.GREY)
	for i in mini(past.size(), int((a.end.y - y) / 32.0)): var q: Dictionary = past[i]; lab(FbText.s("rec.season", [FbCareer.district(q.d), Roster.title(q.me), FbText.s("place.%d" % q.place), q.w, q.l, q.gf, q.ga]), Vector2(a.position.x + 20, y + i * 32), 20, Kit.GOLD if q.place == 0 else Kit.MIST)
	first = null

# ---- one match of one's own choice ----
func _s_fb_setup() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(FbText.s("hub.quick")); var x := a.position.x + 370; var P: Dictionary = FbCareer.d().setup; _who_view(L.me)
	_choose(L.me, Vector2(x, a.position.y + 78), 560.0, 4, func(id: String) -> void: L.me = id; go("fb_setup"))
	var y := a.position.y + 226
	pick(FbText.s("setup.pitch"), x, y, FbStage.PITCHES.keys().map(func(k: String) -> String: return FbStage.title(k, "en" if Tx.en() else "zh")), P.pitch, func(i: int) -> void: P.pitch = i, 440); y += 64
	pick(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(i: int) -> void: SaveGame.data.settings.level = i, 440); y += 64
	pick(FbText.s("setup.time"), x, y, TIMES.map(func(t: int) -> String: return Tx.s("minutes", [t / 60])), P.time, func(i: int) -> void: P.time = i, 440); y += 64
	pick(FbText.s("setup.goal"), x, y, GOALS.map(func(t: int) -> String: return FbText.s("setup.goals", [t]) if t > 0 else FbText.s("setup.free")), P.goal, func(i: int) -> void: P.goal = i, 440)
	btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), kick_off, Vector2(300, 76), "", Kit.TEAL).fsize = 32
func kick_off() -> void:
	var L: Dictionary = SaveGame.data.last; if not people().any(func(c: Dictionary) -> bool: return c.id == L.me): L.me = "lok"
	var twin: String = L.me if L.me != MyPlayer.ID else MyPlayer.look(); var P: Dictionary = FbCareer.d().setup; var keys := FbStage.PITCHES.keys()
	var rest: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin); rest.shuffle(); SaveGame.store(); var lv: int = SaveGame.data.settings.level
	main.start_match({"sport": "football", "kind": "football", "home": [L.me] + rest.slice(0, 2), "away": rest.slice(2, 5), "level": lv, "mate_level": lv, "pitch": keys[mini(P.pitch, keys.size() - 1)], "time": TIMES[mini(P.time, TIMES.size() - 1)], "target": GOALS[mini(P.goal, GOALS.size() - 1)]})
func _s_fb_results() -> void:
	if ctx.cfg.get("kind", "") == "drill": _drill_done(ctx); return
	var r: Dictionary = ctx; var a := area(); var won: bool = r.won; var t := FbText.s("win" if won else "loss"); lab(t, a.position + Vector2(24, 0), 62, Kit.GOLD if won else Kit.GREY, Kit.bold); lab("%d – %d" % [r.score[0], r.score[1]], a.position + Vector2(maxf(190.0, 48.0 + Kit.width(t, 62, Kit.bold)), 2), 62, Color.WHITE, Kit.num)
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, a.position + Vector2(16, 96)); c.draw.connect(_fb_table.bind(c, r)); var m := int(r.mvp)
	if m >= 0: char_view = CharView.new(Vector2(330, 500)); char_view.football = true; add(char_view, Vector2(a.end.x - 330, a.position.y + 40)); char_view.size = Vector2(330, 500); char_view.show_char(r.ids[m], true); lab(FbText.s("mvp", [Roster.title(r.ids[m])]), Vector2(a.end.x - 300, a.position.y + 8), 22, Kit.GOLD, Kit.bold)
	for i in mini(r.lines.size(), 4): lab(r.lines[i][0], Vector2(a.position.x + 24, a.position.y + 440 + i * 32), 20, Kit.GOLD, Kit.bold); lab(r.lines[i][1], Vector2(a.position.x + 176, a.position.y + 440 + i * 32), 19)
	if r.cfg.get("kind", "") == "league": btn(FbText.s("lg.back"), Vector2(a.position.x + 20, a.end.y - 74), func() -> void: main.to_menu(); go("fb_league"), Vector2(300, 68), "", Kit.TEAL); btn(FbText.s("menu.back"), Vector2(a.position.x + 336, a.end.y - 74), main.to_menu, Vector2(240, 68)); return
	if r.cfg.get("kind", "") == "world": btn(Tx.s("res.map"), Vector2(a.position.x + 20, a.end.y - 74), main.open_map.bind(r.cfg.home[0]), Vector2(300, 68), "", Kit.TEAL); btn(FbText.s("menu.back"), Vector2(a.position.x + 336, a.end.y - 74), main.to_menu, Vector2(240, 68)); return
	if r.cfg.has("called"):
		btn(FbText.s("ca.back"), Vector2(a.position.x + 336, a.end.y - 74), func() -> void: main.to_menu(); go("fb_called"), Vector2(240, 68)); var up: bool = r.cfg.kind == "sit" and won and int(r.cfg.step) < 2
		first = btn(FbText.s("ca.next" if up else "again"), Vector2(a.position.x + 20, a.end.y - 74), func() -> void: _call(r.cfg.called, int(r.cfg.get("step", 0)) + int(up)), Vector2(300, 68), "", Kit.TEAL); return
	if r.cfg.get("kind", "") == "duel": btn(FbText.s("duel.back"), Vector2(a.position.x + 592, a.end.y - 74), func() -> void: main.to_menu(); go("fb_duel"), Vector2(240, 68))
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
	match current:
		"fb_results": main.sound.play("ui_back", 0.6); main.to_menu()
		"fb_league", "fb_setup", "fb_chars", "fb_feats", "fb_records", "fb_train", "fb_duel", "fb_called": main.sound.play("ui_back", 0.6); SaveGame.store(); go("fb_hub")
		"fb_hub": main.sound.play("ui_back", 0.6); go("title")
		"wear" when from_fb: from_fb = false; main.sound.play("ui_back", 0.6); go("fb_chars")
		_: super()
