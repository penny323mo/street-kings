class_name ClutchScreens
extends ShootScreens
## The last seconds (CR-084): which situation, which step, and what the results offer afterwards.
var clu := "last"
var clu_step := -1                        # -1: the highest one that may be played

func _s_menu() -> void: clu_step = -1
func _s_clutch() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("menu.clutch")); var x := a.position.x + 390; var y := a.position.y + 78; var w := minf(a.end.x - x - 10.0, 820.0)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(L.me)
	lab("★ %d/%d" % [Clutch.total(), Clutch.SITS.size() * 3], a.position + Vector2(60.0 + Kit.width(Tx.s("menu.clutch"), 40, Kit.bold), 12), 26, Kit.GOLD, Kit.bold)
	var ppl := people(); var cw := w / 7.0
	for i in ppl.size(): var id: String = ppl[i].id; var b := btn(Roster.title(id), Vector2(x + (i % 7) * cw, y + (i / 7) * 60), func() -> void: L.me = id; go("clutch"), Vector2(cw - 6, 52)); b.fsize = 20; b.on = id == L.me
	y += ceili(ppl.size() / 7.0) * 60 + 8
	for i in Clutch.SITS.size():
		var d: Dictionary = Clutch.SITS[i]; var b := btn(Tx.s("clu." + d.id), Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * 76), func() -> void: clu = d.id; clu_step = -1; go("clutch"), Vector2(w / 2.0 - 8, 70), Clutch.star(Clutch.stars(d.id)) + Tx.s("gap") + state(d)); b.fsize = 23; b.left = true; b.on = d.id == clu
	y += 236; var step := clu_step if clu_step >= 0 and Clutch.open(clu, clu_step) else mini(Clutch.stars(clu), 2)
	for k in 3: var ok := Clutch.open(clu, k); var b := btn(Tx.s("clutch.step", [k + 1, Tx.s("level." + str(Clutch.STEPS[k]))]), Vector2(x + k * 172.0, y), func() -> void: clu_step = k; go("clutch"), Vector2(166, 46)); b.fsize = 19; b.on = k == step; b.disabled = not ok; b.focus_mode = FOCUS_ALL if ok else FOCUS_NONE
	y += 58; var d := Clutch.by_id(clu); lab(whole(d), Vector2(x, y), 22, Kit.GOLD, Kit.bold); lab(Tx.s("clu_t." + clu), Vector2(x, y + 32), 20, Color.WHITE, null, w - 310.0)
	first = btn(Tx.s("clutch.start"), Vector2(a.end.x - 300, a.end.y - 78), _clutch.bind(clu, step), Vector2(300, 76), "", Kit.TEAL); first.fsize = 32
## The score and the time it begins with, in words: always what the match is given.
static func state(d: Dictionary) -> String:
	var s: Array = d.start.score; var v := [s[0], s[1], int(d.secs)]; return Tx.s("clutch.over", v) if d.start.get("golden", false) else Tx.s("clutch.at", v)
static func whole(d: Dictionary) -> String: return Tx.s("clutch.ball1", [state(d)]) if int(d.start.first) == 1 else Tx.s("clutch.ball0", [state(d)])
func _clutch(id: String, step: int) -> void:
	var court: String = SaveGame.data.last.court; if not Career.court_open(court): court = "macau"
	clu = id; clu_step = step; SaveGame.store(); main.start_match(Clutch.cfg(id, SaveGame.data.last.me, step, court))

func _result_buttons(r: Dictionary, a: Rect2) -> void:
	if r.cfg.kind != "clutch": super(r, a); return
	var id: String = r.cfg.clutch; var step: int = r.cfg.step; var up: bool = r.won and step < 2; var y := a.position.y + 442
	for i in r.lines.size(): lab(r.lines[i][0], Vector2(a.position.x + 24, y + i * 30), 20, Kit.GOLD, Kit.bold); lab(r.lines[i][1], Vector2(a.position.x + 176, y + i * 30), 19)
	var bx := a.end.x - 300; var by := a.end.y - 70; first = btn(Tx.s("clutch.next") if up else Tx.s("clutch.again"), Vector2(bx, by), _clutch.bind(id, step + int(up)), Vector2(300, 68), "", Kit.TEAL)
	btn(Tx.s("clutch.others"), Vector2(bx - 236, by), func() -> void: main.to_menu(); clu = id; go("clutch"), Vector2(226, 68)); btn(Tx.s("main_menu"), Vector2(bx - 472, by), main.to_menu, Vector2(226, 68))
	if r.rec and not r.rec.marks.is_empty(): btn(Tx.s("clips.title"), Vector2(bx - 708, by), func() -> void: main.play_highlights(r.rec, r, r.cfg.court), Vector2(226, 68))
func back() -> void:
	if current == "clutch": main.sound.play("ui_back", 0.6); go("menu"); return
	super()
