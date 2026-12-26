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
	lab(Tx.s("shoot.rules", [int(Shootout.SECONDS), 30]), Vector2(x, y), 20, Kit.MIST, null, 642); var bx := x + 642 - 120 - Kit.width(Tx.s("shoot.best"), 22, Kit.body)
	var ppl := people(); y += 104
	for k in ppl.size(): var c: Dictionary = ppl[k]; var b := btn(Roster.title(c.id), Vector2(x + (k % 3) * 214, y + (k / 3) * 66), func() -> void: L.me = c.id; SaveGame.store(); go("shoot"), Vector2(206, 58), "%s %d" % [Tx.s("rate.three"), c.three]); b.face = c.id; b.on = c.id == L.me; b.fsize = 22; if b.on: first = b
	y += ceili(ppl.size() / 3.0) * 66 + 14
	choose(Tx.s("level"), x, y, Tx.row("level.", range(LEVELS)), int(B.level), func(i: int) -> void: B.level = i; SaveGame.store(); _new_field(L.me), bx - x - 16.0); lab(Tx.s("shoot.best"), Vector2(bx, y + 10), 22); lab(str(int(B.best)), Vector2(x + 642 - 100, y - 10), 52, Kit.GOLD, Kit.num)
	y += 72; lab(Tx.s("shoot.rivals"), Vector2(x, y), 21, Kit.GOLD, Kit.bold); board = Control.new(); board.mouse_filter = MOUSE_FILTER_IGNORE; add(board, Vector2(x, y + 34)); board.draw.connect(_rows.bind(board, 0.0))
	char_view = CharView.new(Vector2(360, 520)); add(char_view, Vector2(a.end.x - 380, a.position.y + 60)); char_view.size = Vector2(360, 520); char_view.show_char(L.me)
	btn(Tx.s("shoot.start"), Vector2(a.end.x - 320, a.end.y - 76), _begin, Vector2(310, 74), "", Kit.TEAL).fsize = 32
func _begin() -> void:
	var me: String = SaveGame.data.last.me; var court: String = SaveGame.data.last.court; if not Career.court_open(court): court = "macau"
	field.mine = {}; main.start_match({"kind": "shootout", "home": [me], "away": [], "level": 1, "rules": RuleSet.make("shootout"), "court": court, "field": field})
func _process(dt: float) -> void:
	super(dt)
	if current == "shoot" and field != null: if not field.done(): field.work(4.0)
	if current in ["shoot", "shoot_end"] and is_instance_valid(board): board.queue_redraw()
## One row for each shooter: place, name, balls, points.
func _rows(c: Control, extra: float) -> void:
	var i := 0
	for r: Dictionary in field.table():
		var y := 21.0 + i * (42.0 + extra); var q := Rect2(0, y - 18 - extra * 0.3, 642, 37 + extra * 0.6); Kit.panel(c, q, Color(Kit.INK, 0.94 if r.me else 0.75), 0.2); if r.me: Kit.frame(c, q, Kit.GOLD, 3.0, 0.2)
		i += 1
		Kit.text(c, str(i), Vector2(26, y), 22, Kit.GOLD if i == 1 else Kit.GREY, Kit.num); Kit.text(c, Tx.s("you", [Roster.title(r.id)]) if r.me else Roster.title(r.id), Vector2(48, y), 21, Kit.GOLD if r.me else Kit.MIST, null, 0, 0, Kit.INK, 122.0)
		pips(c, r.got, Vector2(182, y), 5.6, -1, 0); Kit.text(c, str(r.pts), Vector2(604, y), 28, Color.WHITE, Kit.num)

func _s_shoot_end() -> void:
	var r: Dictionary = ctx; var a := area(); field = r.cfg.field; var won_: bool = r.rank == 1; var x := a.position.x + 24
	var t := Tx.s("shoot.first") if won_ else Tx.s("shoot.place", [r.rank]); lab(t, a.position + Vector2(24, 0), 62, Kit.GOLD if won_ else Kit.GREY, Kit.bold); var w := Kit.width(t, 62, Kit.bold)
	lab(Tx.s("shoot.pts", [r.pts]), Vector2(x + w + 40, a.position.y + 2), 58, Color.WHITE, Kit.bold); if r.new: lab(Tx.s("shoot.new"), Vector2(x, a.position.y + 84), 26, Kit.GOLD, Kit.bold)
	board = Control.new(); board.mouse_filter = MOUSE_FILTER_IGNORE; add(board, Vector2(x, a.position.y + 136)); board.draw.connect(_rows.bind(board, 26.0))
	char_view = CharView.new(Vector2(330, 500)); add(char_view, Vector2(a.end.x - 340, a.position.y + 40)); char_view.size = Vector2(330, 500); char_view.show_char(r.cfg.home[0], won_)
	var by := a.end.y - 70; btn(Tx.s("shoot.again"), Vector2(a.end.x - 300, by), _begin, Vector2(300, 68), "", Kit.TEAL); btn(Tx.s("shoot.others"), Vector2(a.end.x - 536, by), func() -> void: main.to_menu(); go("shoot"), Vector2(226, 68)); btn(Tx.s("main_menu"), Vector2(a.end.x - 772, by), main.to_menu, Vector2(226, 68))
func back() -> void:
	if current == "shoot_end": main.sound.play("ui_back", 0.6); main.to_menu(); return
	super()
