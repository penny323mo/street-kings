class_name ClutchScreens
extends ShootScreens
## The last seconds (CR-084): which situation, which step, and what the results offer afterwards.
var clu := "last"
var clu_step := -1                        # -1: the highest one that may be played

func _s_menu() -> void: clu_step = -1
func _s_clutch() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("menu.clutch")); var x := a.position.x + 390; var y := a.position.y + 78; var w := a.end.x - x; var sw := minf(w / 3.0, 230.0)          # the whole width of the page (CR-177)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(L.me)
	lab("★ %d/%d" % [Clutch.total(), Clutch.SITS.size() * 3], a.position + Vector2(60.0 + Kit.width(Tx.s("menu.clutch"), 40, Kit.bold), 12), 26, Kit.GOLD, Kit.bold)
	var ppl := people(); var cw := row_w(x, w) / maxi(ppl.size(), 6)
	for i in ppl.size(): var id: String = ppl[i].id; var b := btn(Roster.title(id), Vector2(x + i * cw, y), func() -> void: L.me = id; go("clutch"), Vector2(cw - 6, 52)); b.face = id; b.fsize = 20; b.on = id == L.me
	y += 68
	for i in Clutch.SITS.size():
		var d: Dictionary = Clutch.SITS[i]; var b := MomentTile.of(Tx.s("clu." + d.id), "", Clutch.stars(d.id), func() -> void: main.sound.play("ui_ok", 0.6); clu = d.id; clu_step = -1; go("clutch")); b.home = d.start.score[0]; b.away = d.start.score[1]; b.time = _time(d); b.first = int(d.start.first); b.on = d.id == clu; _tile(b, Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * 76), Vector2(w / 2.0 - 8, 70))
	y += 236; var step := clu_step if clu_step >= 0 and Clutch.open(clu, clu_step) else mini(Clutch.stars(clu), 2)
	for k in 3: var ok := Clutch.open(clu, k); var b := btn(Tx.s("clutch.step", [k + 1, Tx.s("level." + str(Clutch.STEPS[k]))]), Vector2(x + k * sw, y), func() -> void: clu_step = k; go("clutch"), Vector2(sw - 6.0, 46)); b.fsize = 19; b.on = k == step; b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE
	y += 60; var d := Clutch.by_id(clu); var tall := a.size.y > 800.0; var bh := minf(a.end.y - y - 4.0, 320.0 if tall else 250.0); var bw := minf(bh * 1.36, w * (0.48 if tall else 0.42)); add(MomentBoard.of_moment(int(d.start.first), Vector2(bw, bh)), Vector2(x, y)); var x2 := x + bw + 18.0; var w2 := x + w - x2
	lab(whole(d), Vector2(x2, y - 2.0), 22, Kit.GOLD, Kit.bold, w2); lab(Tx.s("clu_t." + clu), Vector2(x2, y + 28.0), 19, Color.WHITE, null, w2); add(MomentWays.of(d, minf(w2, 430.0)), Vector2(x2, y + 62.0))
	first = btn(Tx.s("clutch.start"), Vector2(a.end.x - 300, a.end.y - 78), _clutch.bind(clu, step), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32
## The clock of the board.
static func _time(d: Dictionary) -> String: return Tx.s("clutch.extra") if d.start.get("golden", false) else MomentTile.clock(d.secs)
func _tile(b: SlantButton, at: Vector2, sz: Vector2) -> void: b.custom_minimum_size = sz; b.size = sz; add(b, at); b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
## The score and the time it begins with, in words: always what the match is given.
static func state(d: Dictionary) -> String:
	var s: Array = d.start.score; var v := [s[0], s[1], int(d.secs)]; return Tx.s("clutch.over", v) if d.start.get("golden", false) else Tx.s("clutch.at", v)
static func whole(d: Dictionary) -> String: return Tx.s("clutch.ball1", [state(d)]) if int(d.start.first) == 1 else Tx.s("clutch.ball0", [state(d)])
func _clutch(id: String, step: int) -> void:
	var court: String = SaveGame.data.last.court; if not Career.court_open(court): court = "macau"
	clu = id; clu_step = step; SaveGame.store(); main.start_match(Clutch.cfg(id, SaveGame.data.last.me, step, court))

func back() -> void:
	if current == "clutch": main.sound.play("ui_back", 0.6); go("menu"); return
	super()
