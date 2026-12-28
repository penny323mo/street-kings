class_name ShootScreens
extends ExtraScreens
## The shooting contest (CR-066): who shoots, what the three others have scored, and the table at the end.
var field: ShootField
var board: Control

## Five groups of five balls round `at`: made, missed, in the air, still on the rack. The last of each group is gold. now: the rack he shoots from.
static func pips(c: CanvasItem, got: Array, at: Vector2, r: float, now := -1, al := 1) -> void:
	var step := r * 2.5; var gap := r * 2.0; var w := step * 24 + gap * 4; var x := at.x - (w / 2 if al == 1 else 0.0)
	for i in 5:
		if i == now: Kit.panel(c, Rect2(x - r * 1.7, at.y - r * 1.9, step * 4 + r * 3.4, r * 3.8), Color(Kit.INK, 0.80), 0.2)
		for k in 5:
			var p := Vector2(x + k * step, at.y); var col := Kit.GOLD if k == 4 else Kit.TEAL; var v: int = got[i][k] if k < got[i].size() else -2
			Ink.disc(c, p, r + 1.5, Color(Kit.INK, 0.85))
			match v:
				-2: Ink.ring(c, p, r - 1.0, 2.0, Color(col, 0.55))
				-1: Ink.disc(c, p, r * 0.55, Color.WHITE)
				0: Ink.disc(c, p, r * 0.36, Color(Kit.GREY, 0.8))
				_: Ink.disc(c, p, r, col)
		x += step * 5 + gap

func _new_field(me: String) -> void: field = ShootField.new(me, int(SaveGame.data.shoot.level), randi())
func _s_shoot() -> void:
	head(Tx.s("menu.shoot")); var a := area(); var x := a.position.x + 24; var L: Dictionary = SaveGame.data.last; var B: Dictionary = SaveGame.data.shoot; var y := a.position.y + 84
	if field == null or field.me != L.me or field.level != int(B.level) or not field.mine.is_empty(): _new_field(L.me)
	add(PicLine.of([["ball", Tx.s("shoot.five"), Kit.MIST], ["clock", Tx.s("shoot.time", [int(Shootout.SECONDS)]), Kit.MIST], ["ball", Tx.s("shoot.one"), Kit.ORANGE], ["ball", Tx.s("shoot.two"), Kit.GOLD], ["versus", Tx.s("shoot.level"), Kit.MIST]], 690.0), Vector2(x, y)); var bx := x + 642 - 120 - Kit.width(Tx.s("shoot.best"), 22, Kit.body)
	var ppl := people(); y += 98; var cols := 4 if a.size.x > 1300.0 or ppl.size() > 12 else 3          # five rows would push the board of the others off the page
	for k in ppl.size(): var c: Dictionary = ppl[k]; var b := btn(Roster.title(c.id), Vector2(x + (k % cols) * 214, y + (k / cols) * 66), func() -> void: L.me = c.id; SaveGame.store(); go("shoot"), Vector2(206, 58), "%s %d" % [Tx.s("rate.three"), c.three]); b.face = c.id; b.on = c.id == L.me; b.fsize = 22; if b.on: first = b
	y += ceili(ppl.size() / float(cols)) * 66 + 14
	choose(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), int(B.level), func(i: int) -> void: B.level = i; SaveGame.store(); _new_field(L.me), bx - x - 16.0); lab(Tx.s("shoot.best"), Vector2(bx, y + 10), 22); lab(str(int(B.best)), Vector2(x + 642 - 100, y - 10), 52, Kit.GOLD, Kit.num)
	y += 72; lab(Tx.s("shoot.rivals"), Vector2(x, y), 21, Kit.GOLD, Kit.bold); board = Control.new(); board.mouse_filter = MOUSE_FILTER_IGNORE; add(board, Vector2(x, y + 34)); board.draw.connect(_rows.bind(board, minf(a.end.x - 400.0 - x, 860.0), 37.0, 5.0))
	var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var ch := a.size.y - 196.0; char_view = CharView.new(Vector2(rw, ch)); add(char_view, Vector2(a.end.x - rw, a.position.y + 64.0)); char_view.size = Vector2(rw, ch); char_view.show_char(L.me)
	var p := _icon("ball", Tx.s("shoot.start"), Vector2(a.end.x - rw, a.end.y - 116.0), _begin, Vector2(rw, 112), "", "", Kit.ORANGE); p.big = true; p.fsize = 44
func _begin() -> void:
	var me: String = SaveGame.data.last.me; var court: String = SaveGame.data.last.court; if not Career.court_open(court): court = "macau"
	field.mine = {}; main.start_match({"kind": "shootout", "home": [me], "away": [], "level": 1, "rules": RuleSet.make("shootout"), "court": court, "field": field})
func _process(dt: float) -> void:
	super(dt)
	if current == "shoot" and field != null: if not field.done(): field.work(4.0)
	if current in ["shoot", "shoot_end"] and is_instance_valid(board): board.queue_redraw()
## One row for each shooter: place, face, name, balls, points. w: width of the table, h: height of a row, gap: between two.
func _rows(c: Control, w: float, h: float, gap: float) -> void:
	var i := 0; var big := h > 50.0; var fs := 27 if big else 21; var face_x := 40.0 + h * 0.2; var name_x := face_x + 10.0 + h * 1.17; var name_w := minf(w * 0.22, 230.0); var px := name_x + name_w + 10.0; var pr := minf((w - px - 92.0) / 68.0, h * 0.2)
	for r: Dictionary in field.table():
		var q := Rect2(0, i * (h + gap), w, h); var y := q.get_center().y; Kit.panel(c, q, Color(Kit.INK, 0.94 if r.me else 0.8), 0.2); if r.me: Kit.frame(c, q, Kit.GOLD, 3.0, 0.2)
		i += 1
		Kit.text(c, str(i), Vector2(h * 0.2 + 20.0, y), fs + 5, Kit.GOLD if i == 1 else Kit.GREY, Kit.num, 1); SlantButton.portrait(c, Rect2(face_x, q.position.y + 3.0, h * 0.95, h - 6.0), r.id, not r.me); Kit.text(c, Tx.s("you", [Roster.title(r.id)]) if r.me else Roster.title(r.id), Vector2(name_x, y), fs, Kit.GOLD if r.me else Kit.MIST, null, 0, 0, Kit.INK, name_w)
		pips(c, r.got, Vector2(px + pr, y), pr, -1, 0); Kit.text(c, str(r.pts), Vector2(w - 44.0, y), fs + 9, Kit.GOLD if i == 1 else Color.WHITE, Kit.num, 1)
