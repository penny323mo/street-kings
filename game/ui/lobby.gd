class_name LobbyScreens
extends ClutchScreens
## The first page (CR-087): the player's own character in the middle, both sports one press away, what comes next, and one big button that starts a match.
## FbScreens puts the football half in: the same page with other modes.
var centre := 0.0                          # where the character stands
var slide := 0                              # the side the next one comes from
const SPORT := {"basketball": Kit.ORANGE, "football": Kit.TEAL}

func fb_on() -> bool: return false
func sport() -> String: return "football" if fb_on() and SaveGame.data.last.sport == "football" else "basketball"
func _s_menu() -> void: super(); _lobby()
## The match behind the page follows the sport, a moment after the press has been answered (CR-087).
var other := 0.0
func _process(dt: float) -> void:
	super(dt); other = other + dt if _shows() and main.demo and (main.fb != null) != (main.demo_sport() == "football") else 0.0
	if other > 0.3: other = 0.0; main._demo()
	if main.demo and main.world and not main.show_rec: main.world.visible = not (_shows() and drawn())          # nobody sees it behind the drawing
func _shows() -> bool: return not current in ["none", "title", "clip", "fb_clip"]          # pages with the sport of the player behind them
func drawn() -> bool: return sport() == "football" and main.fb == null
func _lobby() -> void:
	var a := area(); var x := a.position.x + 8; var y := a.position.y; var L: Dictionary = SaveGame.data.last; var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var fb := sport() == "football"
	centre = (x + 348.0 + rx) / 2.0; Faces.ahead(people().map(func(c: Dictionary) -> String: return c.id))
	var hw := minf(rx - x - 348.0 + 60.0, 520.0); char_view = _hero(Vector2(hw, size.y)); add(char_view, Vector2(centre - hw / 2.0, 0)); char_view.size = Vector2(hw, size.y); char_view.show_char(L.me)
	var ppl := people().map(func(c: Dictionary) -> String: return c.id); var at := maxi(ppl.find(L.me), 0); var pick := func(side: int) -> void: L.me = ppl[posmod(at + side, ppl.size())]; slide = side; go(current)
	var pad := HeroPad.over(char_view, false, Rect2(x + 348.0, 0, rx - x - 348.0, size.y), slide); slide = 0; add(pad, pad.position)          # below everything else on the page (CR-148)
	pad.swiped.connect(func(side: int) -> void: main.sound.play("ui_ok", 0.4); pick.call(side)); pad.tapped.connect((char_view as HeroView).show_off)
	var tabs := _sports()
	for i in tabs.size(): var t: Array = tabs[i]; var b := _icon(t[0], t[1], Vector2(x + i * 238, y), t[2], Vector2(232, 58), "", "", SPORT[t[3]] if t[3] == sport() else Kit.INK); b.fsize = 23; b.on = t[3] == sport()
	y += 74
	for m: Array in _modes(): var b := _icon(m[0], m[1], Vector2(x, y), m[4], Vector2(340, 68), m[2], m[3]); b.fsize = 24; y += 75
	var small := _small(); y = maxf(y + 4.0, a.end.y - 154.0); var per := 2 if small.size() == 4 else 3; var sw := 342.0 / per          # four are two and two: none of them alone in a row
	for i in small.size(): var s: Array = small[i]; var b := _icon(s[0], s[1], Vector2(x + (i % per) * sw, y + (i / per) * 66), s[2], Vector2(sw - 2.0, 60)); b.fsize = 18
	var v := version(); lab(v, Vector2(x + 4, a.end.y - 21), Kit.fit(v, 15, 330.0, Kit.body), Kit.GREY)
	# who it is, and the way to the others
	var ny := a.end.y - 66.0
	for side: int in [-1, 1]: var b := btn("◀" if side < 0 else "▶", Vector2(centre + side * 158.0 - 29.0, ny), pick.bind(side), Vector2(58, 58)); b.fsize = 24
	var king := 30.0 if FinaleView.open(fb) else 0.0          # who has come to the end wears a crown before his name (CR-195)
	var d := Roster.by_id(L.me); var plate := Control.new(); plate.mouse_filter = MOUSE_FILTER_IGNORE; add(plate, Vector2(centre - 122.0, ny)); plate.draw.connect(func() -> void:
		Kit.panel(plate, Rect2(0, 0, 244, 58), Color(Kit.INK, 0.9)); Kit.text(plate, Roster.title(L.me), Vector2(122 + king / 2.0, 21), 25, Kit.GOLD, null, 1, 0, Kit.INK, 210 - king); Kit.text(plate, _good_at(d.id), Vector2(122, 44), 16, Kit.MIST, Kit.body, 1, 0, Kit.INK, 214)
		if king > 0.0: Glyph.draw(plate, "crown", Vector2(122.0 - minf(Kit.width(Roster.title(L.me), 25), 180.0) / 2.0 - 3.0, 20), 12.0, Kit.GOLD, Kit.INK))
	# what comes next, and the match
	var stars := "★ %d" % _stars(); lab(stars, Vector2(a.end.x - 18 - Kit.width(stars, 30), a.position.y + 6), 30, Kit.GOLD, Kit.bold)
	var g := _aim(); var card := GoalCard.of(g, func() -> void: main.sound.play("ui_ok", 0.6); _follow(g), Vector2(rw, 172)); add(card, Vector2(rx, a.position.y + 62)); card.size = Vector2(rw, 172)
	var k := _icon("bolt", Tx.s("arts.title"), Vector2(rx, a.end.y - 292), _open_arts, Vector2(rw, 66), Tx.s("lobby.arts")); k.fsize = 23; k.arts = SkillBook.on(L.me, fb)
	var s: Array = _setup(); var e := _icon("gear", s[0], Vector2(rx, a.end.y - 218), s[2], Vector2(rw, 66), s[1]); e.fsize = 23
	var p := _icon("foot" if fb else "ball", Tx.s("lobby.play"), Vector2(rx, a.end.y - 142), s[3], Vector2(rw, 138), s[4], "", SPORT[sport()]); p.big = true; p.fsize = 58; first = p

func _follow(g: Dictionary) -> void:
	if g.go == "tutorial": tutorial()
	else: go(g.go, g.get("ctx"))
# ---- what differs between the sports: FbScreens has its own ----
func _open_arts() -> void: who = SaveGame.data.last.me; back_to = "menu"; go("arts")
func _hero(sz: Vector2) -> CharView: return HeroView.new(sz)
func _good_at(id: String) -> String: return Roster.tag(id)
func _sports() -> Array: return [["ball", Tx.s("lobby.basket"), func() -> void: SaveGame.data.last.sport = "basketball"; go("menu"), "basketball"]]
func _stars() -> int: return Career.stars()
func _aim() -> Dictionary: return Goals.next()
func _modes() -> Array:                    # {picture, name, what it is, how far, where}
	var done := 0
	for i in Career.STAGES.size(): done += int(int(SaveGame.data.career.get(str(i), 0)) > 0)
	return [["road", Tx.s("menu.road"), Tx.s("menu.road_sub", [done]), "%d/%d" % [done, Career.STAGES.size()], go.bind("career")], ["map", Tx.s("menu.world"), Tx.s("menu.world_sub"), "", go.bind("world")], ["crown", Tx.s("menu.hold"), Tx.s("menu.hold_sub", [SaveGame.data.htc.best]), "", go.bind("htc")],
		["clock", Tx.s("menu.clutch"), Tx.s("lobby.clutch"), "%d/%d" % [Clutch.total(), Clutch.SITS.size() * 3], go.bind("clutch")], ["rings", Tx.s("menu.shoot"), Tx.s("menu.shoot_sub", [SaveGame.data.shoot.best]), "", go.bind("shoot")],
		["versus", Tx.s("menu.duel"), Tx.s("menu.duel_sub"), "%d/%d" % [SaveGame.data.duel.size(), Roster.LIST.size()], go.bind("duel")]]
func _small() -> Array: return [["man", Tx.s("menu.chars"), go.bind("chars")], ["medal", Tx.s("menu.challenges"), go.bind("challenges")], ["hoop", Tx.s("menu.practice"), practice], ["book", Tx.s("menu.tutorial"), go.bind("train")], ["bars", Tx.s("menu.records"), go.bind("records")], ["gear", Tx.s("menu.settings"), go.bind("settings")]]
## [button, what is set, its page, how a match starts, what the big button says below]
func _setup() -> Array: var L: Dictionary = SaveGame.data.last; return [Tx.s("menu.quick"), Tx.s("versus", [L.mode]) + Tx.s("gap") + Tx.s("court." + (L.court if Career.court_open(L.court) else "macau")) + Tx.s("gap") + Tx.s("level." + str(SaveGame.data.settings.level)), go.bind("setup"), quick, Tx.s("lobby.now")]

## Until a football match has been played there is a drawing of a cage behind the page, never the basketball court.
func _cage() -> void:
	var w := size.x; var h := size.y; var y := h * 0.30; var line := Color(1, 1, 1, 0.75); draw_rect(Rect2(0, 0, w, h), Color("2b3550")); draw_rect(Rect2(0, y, w, h - y), Color("2f7d55"))
	for i in 5: var a := h * (0.36 + i * i * 0.05); draw_rect(Rect2(0, a, w, h * (0.018 + i * 0.012)), Color("2a724d"))
	for i in int(w / 26.0) + 24: var x := i * 26.0 - 300.0; draw_line(Vector2(x, 0), Vector2(x + y, y), Color(0.75, 0.82, 0.9, 0.16), 2.0, true); draw_line(Vector2(x + y, 0), Vector2(x, y), Color(0.75, 0.82, 0.9, 0.16), 2.0, true)
	for i in int(w / 260.0) + 1: draw_rect(Rect2(i * 260.0 + 60.0, 0, 9, y), Color("1f5a46"))
	draw_rect(Rect2(0, y - 58, w, 58), Color("24508f")); draw_rect(Rect2(0, y - 62, w, 7), Color("e7a53a")); draw_rect(Rect2(0, y - 3, w, 6), Color("16233d"))
	var c := Vector2(w * 0.5, h * 0.72); var ring := PackedVector2Array(); for i in 65: ring.append(c + Vector2(cos(TAU * i / 64.0) * w * 0.27, sin(TAU * i / 64.0) * h * 0.19))
	draw_colored_polygon(ring.slice(0, 64), Color("2d5fae")); draw_polyline(ring, line, 6.0, true); draw_line(Vector2(w * 0.5 + (c.y - y) * 0.16, y + 3), Vector2(w * 0.5 - (h - c.y) * 0.16, h), line, 6.0, true)
	for s: float in [-1.0, 1.0]: var box := PackedVector2Array([Vector2(w * 0.5 + s * w * 0.62, h * 0.42), Vector2(w * 0.5 + s * w * 0.40, h * 0.42), Vector2(w * 0.5 + s * w * 0.46, h * 1.02)]); draw_polyline(box, line, 6.0, true)

func _draw() -> void:
	if not current in ["menu", "fb_hub"]:
		if main.demo and main.show_rec == null and _shows() and drawn(): _cage()
		super(); return
	var h := size.y; var c: Color = SPORT[sport()]; var d := h * 0.2
	if drawn(): _cage()
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.INK, 0.30))
	Ink.plate(self, PackedVector2Array([Vector2(centre - 150 + d, 0), Vector2(centre + 190 + d, 0), Vector2(centre + 150 - d, h), Vector2(centre - 190 - d, h)]), Color(c, 0.92))          # the band behind the character, in the colour of the sport
	for i in 3: var x := centre - 250.0 - i * 26.0; var w := 14.0 - i * 4.0; Ink.plate(self, PackedVector2Array([Vector2(x + 60 + d, 0), Vector2(x + 60 + w + d, 0), Vector2(x + w + 20 - d, h), Vector2(x + 20 - d, h)]), Color(c, 0.75 - i * 0.2))
	Kit.text(self, str(Roster.by_id(SaveGame.data.last.me).num), Vector2(centre + 18, h * 0.36), 470 if size.x > 1400.0 else 380, Color(1, 1, 1, 0.16), Kit.num)

# ---------------------------------------------------------------- one against one, the same page in both sports (CR-168, CR-233)
var rival := "rocco"
func _duel_pick(id: String, them: bool) -> void:
	main.sound.play("ui_ok", 0.6)
	if them: rival = id
	else: SaveGame.data.last.me = id
	go(current)
func _s_duel() -> void: _duel_page(false, Tx.s("menu.duel"), SaveGame.data.duel, Tx.s("duel.rule", [RuleSet.DUEL.target, int(RuleSet.DUEL.time) / 60]), func() -> void:
	var L: Dictionary = SaveGame.data.last; main.start_match({"kind": "duel", "home": [L.me], "away": [rival], "level": int(SaveGame.data.settings.level), "rules": RuleSet.make("street", RuleSet.DUEL), "court": L.court if Career.court_open(L.court) else "macau"}))
## Two men face to face, and between them who it may be and what each of them is good at. done: whom one has beaten, and at which level (1 to 5).
func _duel_page(foot: bool, title: String, done: Dictionary, rule: String, start: Callable) -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(title); var twin: String = L.me if L.me != MyPlayer.ID else MyPlayer.look()
	if rival == twin: rival = Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin)[0].id
	var side := clampf(a.size.x * 0.235, 250.0, 340.0); var tall := minf(side * 1.7, a.size.y - 150.0); var feet := a.end.y - 84.0
	for who_: Array in [[L.me, false, a.position.x], [rival, true, a.end.x - side]]:
		var v := CharView.new(Vector2(side, tall)); v.football = foot; v.them = who_[1]; v.yaw = -0.45 if who_[1] else 0.45; add(v, Vector2(who_[2], feet - tall)); v.size = Vector2(side, tall); v.show_char(who_[0])
		if not who_[1]: char_view = v
	var x := a.position.x + side + 10.0; var w := a.size.x - side * 2.0 - 20.0; var y := a.position.y + 66.0; var gap := 8.0; y += maxf(0.0, (a.end.y - 100.0 - y - 316.0 - DuelSheet.high()) * 0.5)          # in the middle of a high screen
	var foes := Roster.LIST.filter(func(c: Dictionary) -> bool: return c.id != twin).map(func(c: Dictionary) -> String: return c.id)
	for row: Array in [[people().map(func(c: Dictionary) -> String: return c.id), false, "duel.me"], [foes, true, "duel.foe"]]:
		lab(FbText.s(row[2]), Vector2(x, y), 20, Kit.GOLD, Kit.bold); y += 30.0; var ids: Array = row[0]; var cw := minf((w + gap) / ids.size(), 128.0); var x0 := x + (w + gap - cw * ids.size()) * 0.5
		for i in ids.size():
			var id: String = ids[i]; var b := FaceTile.new(); b.face = id; b.label = Roster.title(id); b.them = row[1]; b.on = id == (rival if row[1] else L.me); b.named = cw >= 84.0; b.star = row[1] and int(done.get(id, 0)) > 0; b.custom_minimum_size = Vector2(cw - gap, 88)
			b.pressed.connect(_duel_pick.bind(id, b.them)); add(b, Vector2(x0 + i * cw, y)); b.size = Vector2(cw - gap, 88)
		y += 96.0
	var lv := int(done.get(rival, 0)); add(DuelSheet.of(foot, L.me, rival, FbText.s("duel.beaten", [Tx.s("level." + str(lv - 1))]) if lv > 0 else FbText.s("duel.new"), lv > 0, w), Vector2(x, y + 4.0)); y += DuelSheet.high() + 10.0
	choose(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(v: int) -> void: SaveGame.data.settings.level = v, w); lab(rule, Vector2(a.position.x + 20.0, a.end.y - 50), 19, Kit.MIST, null, a.size.x - 360.0)
	first = btn(FbText.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), func() -> void: SaveGame.store(); start.call(), Vector2(300, 76), "", Kit.TEAL if foot else Kit.ORANGE); first.fsize = 32
