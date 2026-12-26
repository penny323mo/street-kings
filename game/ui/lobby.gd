class_name LobbyScreens
extends ClutchScreens
## The first page (CR-087): the player's own character in the middle, both sports one press away, what comes next, and one big button that starts a match.
## FbScreens puts the football half in: the same page with other modes.
var centre := 0.0                          # where the character stands
const SPORT := {"basketball": Kit.ORANGE, "football": Kit.TEAL}

func fb_on() -> bool: return false
func sport() -> String: return "football" if fb_on() and SaveGame.data.last.sport == "football" else "basketball"
func _s_menu() -> void: super(); _lobby()
func _icon(k: String, t: String, at: Vector2, cb: Callable, sz: Vector2, sub := "", note := "", tint := Kit.INK) -> ModeButton:
	var b := ModeButton.of(k, t, func() -> void: main.sound.play("ui_ok", 0.6); cb.call(), sz, sub, note, tint); add(b, at); b.size = sz; b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); return b

func _lobby() -> void:
	var a := area(); var x := a.position.x + 8; var y := a.position.y; var L: Dictionary = SaveGame.data.last; var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var fb := sport() == "football"
	centre = (x + 348.0 + rx) / 2.0
	var hw := minf(rx - x - 348.0 + 60.0, 520.0); char_view = _hero(Vector2(hw, size.y)); add(char_view, Vector2(centre - hw / 2.0, 0)); char_view.size = Vector2(hw, size.y); char_view.show_char(L.me)
	var tabs := _sports()
	for i in tabs.size(): var t: Array = tabs[i]; var b := _icon(t[0], t[1], Vector2(x + i * 238, y), t[2], Vector2(232, 58), "", "", SPORT[t[3]] if t[3] == sport() else Kit.INK); b.fsize = 23; b.on = t[3] == sport()
	y += 74
	for m: Array in _modes(): var b := _icon(m[0], m[1], Vector2(x, y), m[4], Vector2(340, 68), m[2], m[3]); b.fsize = 24; y += 75
	var small := _small(); y = maxf(y + 4.0, a.end.y - 150.0)
	for i in small.size(): var s: Array = small[i]; var b := _icon(s[0], s[1], Vector2(x + (i % 3) * 114, y + (i / 3) * 66), s[2], Vector2(112, 60)); b.fsize = 18
	var v := version(); lab(v, Vector2(x + 4, a.end.y - 21), Kit.fit(v, 15, 330.0, Kit.body), Kit.GREY)
	# who it is, and the way to the others
	var ppl := people().map(func(c: Dictionary) -> String: return c.id); var at := maxi(ppl.find(L.me), 0); var ny := a.end.y - 66.0
	for side: int in [-1, 1]: var b := btn("◀" if side < 0 else "▶", Vector2(centre + side * 158.0 - 29.0, ny), func() -> void: L.me = ppl[posmod(at + side, ppl.size())]; go(current), Vector2(58, 58)); b.fsize = 24
	var d := Roster.by_id(L.me); var plate := Control.new(); plate.mouse_filter = MOUSE_FILTER_IGNORE; add(plate, Vector2(centre - 122.0, ny)); plate.draw.connect(func() -> void:
		Kit.panel(plate, Rect2(0, 0, 244, 58), Color(Kit.INK, 0.9)); Kit.text(plate, Roster.title(L.me), Vector2(122, 21), 25, Kit.GOLD, null, 1, 0, Kit.INK, 210); Kit.text(plate, _good_at(d.id), Vector2(122, 44), 16, Kit.MIST, Kit.body, 1, 0, Kit.INK, 214))
	# what comes next, and the match
	var stars := "★ %d" % _stars(); lab(stars, Vector2(a.end.x - 18 - Kit.width(stars, 30), a.position.y + 6), 30, Kit.GOLD, Kit.bold)
	var g := _aim(); var card := GoalCard.of(g, func() -> void: main.sound.play("ui_ok", 0.6); _follow(g), Vector2(rw, 172)); add(card, Vector2(rx, a.position.y + 62)); card.size = Vector2(rw, 172)
	var s: Array = _setup(); var e := _icon("gear", s[0], Vector2(rx, a.end.y - 218), s[2], Vector2(rw, 66), s[1]); e.fsize = 23
	var p := _icon("foot" if fb else "ball", Tx.s("lobby.play"), Vector2(rx, a.end.y - 142), s[3], Vector2(rw, 138), s[4], "", SPORT[sport()]); p.big = true; p.fsize = 58; first = p

func _follow(g: Dictionary) -> void:
	if g.go == "tutorial": tutorial()
	else: go(g.go, g.get("ctx"))
# ---- what differs between the sports: FbScreens has its own ----
func _hero(sz: Vector2) -> CharView: return HeroView.new(sz)
func _good_at(id: String) -> String: return Roster.tag(id)
func _sports() -> Array: return [["ball", Tx.s("lobby.basket"), func() -> void: SaveGame.data.last.sport = "basketball"; go("menu"), "basketball"]]
func _stars() -> int: return Career.stars()
func _aim() -> Dictionary: return Goals.next()
func _modes() -> Array:                    # {picture, name, what it is, how far, where}
	var done := 0
	for i in Career.STAGES.size(): done += int(int(SaveGame.data.career.get(str(i), 0)) > 0)
	return [["road", Tx.s("menu.road"), Tx.s("menu.road_sub", [done]), "%d/%d" % [done, Career.STAGES.size()], go.bind("career")], ["map", Tx.s("menu.world"), Tx.s("menu.world_sub"), "", go.bind("world")], ["crown", Tx.s("menu.hold"), Tx.s("menu.hold_sub", [SaveGame.data.htc.best]), "", go.bind("htc")],
		["clock", Tx.s("menu.clutch"), Tx.s("lobby.clutch"), "%d/%d" % [Clutch.total(), Clutch.SITS.size() * 3], go.bind("clutch")], ["rings", Tx.s("menu.shoot"), Tx.s("menu.shoot_sub", [SaveGame.data.shoot.best]), "", go.bind("shoot")]]
func _small() -> Array: return [["man", Tx.s("menu.chars"), go.bind("chars")], ["medal", Tx.s("menu.challenges"), go.bind("challenges")], ["hoop", Tx.s("menu.practice"), practice], ["book", Tx.s("menu.tutorial"), tutorial], ["bars", Tx.s("menu.records"), go.bind("records")], ["gear", Tx.s("menu.settings"), go.bind("settings")]]
## [button, what is set, its page, how a match starts, what the big button says below]
func _setup() -> Array: var L: Dictionary = SaveGame.data.last; return [Tx.s("menu.quick"), Tx.s("versus", [L.mode]) + Tx.s("gap") + Tx.s("court." + (L.court if Career.court_open(L.court) else "macau")) + Tx.s("gap") + Tx.s("level." + str(SaveGame.data.settings.level)), go.bind("setup"), quick, Tx.s("lobby.now")]

func _draw() -> void:
	if not current in ["menu", "fb_hub"]: super(); return
	var h := size.y; var c: Color = SPORT[sport()]; var d := h * 0.2
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.INK, 0.30))
	Ink.plate(self, PackedVector2Array([Vector2(centre - 150 + d, 0), Vector2(centre + 190 + d, 0), Vector2(centre + 150 - d, h), Vector2(centre - 190 - d, h)]), Color(c, 0.92))          # the band behind the character, in the colour of the sport
	for i in 3: var x := centre - 250.0 - i * 26.0; var w := 14.0 - i * 4.0; Ink.plate(self, PackedVector2Array([Vector2(x + 60 + d, 0), Vector2(x + 60 + w + d, 0), Vector2(x + w + 20 - d, h), Vector2(x + 20 - d, h)]), Color(c, 0.75 - i * 0.2))
	Kit.text(self, str(Roster.by_id(SaveGame.data.last.me).num), Vector2(centre + 18, h * 0.36), 470 if size.x > 1400.0 else 380, Color(1, 1, 1, 0.16), Kit.num)
