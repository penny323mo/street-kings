class_name MomentTile
extends SlantButton
## A match that begins half way, or a crew to beat, as one sees it on the wall (CR-105): the scoreboard or the faces, the name, the stars.
const SIDE := 150.0                         # width of the board or of the faces
var home := -1                              # the score it begins with, -1: no board
var away := 0
var time := ""
var first := -1                             # who has the ball: 0 my side
var who: Array = []                         # or the faces of a crew
var stars := 0
static func of(name_: String, note: String, stars_: int, cb: Callable) -> MomentTile:
	var b := MomentTile.new(); b.label = name_; b.sub = note; b.stars = stars_; b.fsize = 22; b.pressed.connect(cb); return b
## Width for the words, and whether they stand there at a size one can read.
func _wide() -> float: return size.x - size.y * 0.44 - SIDE - 32.0
func _by() -> float: return 0.0 if disabled else 70.0         # one that is shut has no stars yet: what opens it stands in their place
func fits() -> bool: return Kit.width(label, Kit.fit(label, fsize, _wide(), Kit.bold), Kit.bold) <= _wide() and Kit.width(sub, Kit.fit(sub, 16, _wide() - _by(), Kit.body), Kit.body) <= _wide() - _by()
static func clock(secs: float) -> String: return "%d:%02d" % [int(secs) / 60, int(secs) % 60]
func _process(dt: float) -> void: super(dt); if not seen: queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var a := 1.0 if not disabled else 0.45; var c := (tint if not on else Kit.TEAL).lerp(Kit.ORANGE, 1.0 if hot else 0.0); seen = true
	Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(c, 0.94 if not disabled else 0.45)); if hot: Kit.frame(self, r, Kit.MIST, 3.0)
	var x := size.y * 0.22 + 10.0
	if home >= 0: board(self, Rect2(x, size.y * 0.5 - 21.0, SIDE, 42.0), home, away, time, first, a)
	else:
		for i in who.size(): if not portrait(self, Rect2(x + i * 46.0, 9.0, 42.0, size.y - 18.0), who[i], true, a): seen = false
	x += SIDE + 16.0; var w := _wide(); Kit.text(self, label, Vector2(x, 24.0), fsize, Color(Kit.MIST, a), null, 0, 0, Kit.INK, w)
	for i in 0 if disabled else 3: Glyph.star(self, Vector2(x + 9.0 + i * 21.0, 51.0), 9.5, Color(Kit.GOLD if i < stars else Kit.INK.lerp(Kit.MIST, 0.28), a))
	if sub != "": Kit.text(self, sub, Vector2(x + _by(), 51.0), 16, Color(Kit.MIST, 0.85 * a), Kit.body, 0, 0, Kit.INK, w - _by())
## The scoreboard of the match itself, as small or as big as it has to be: my side, the clock, the others, a ball at the side that begins.
static func board(c: CanvasItem, r: Rect2, us: int, them_: int, time_: String, ball := -1, a := 1.0) -> void:
	var h := r.size.y; var w := r.size.x; var m := w * 0.38; var side := (w - m) * 0.5
	for i in 2:
		var q := Rect2(r.position.x + (side + m) * i, r.position.y, side, h); Kit.panel(c, q, Color(Kit.INK.lerp(Color.BLACK, 0.35), a), 0.25); Kit.panel(c, Rect2(q.position + Vector2(0.0, h * 0.88), Vector2(q.size.x - h * 0.22, h * 0.12)), Color(Kit.TEAM[i], a), 0.25)
		Kit.text(c, str([us, them_][i]), q.get_center(), int(h * 0.68), Color(Color.WHITE, a), Kit.num)
		if ball == i: Ink.disc(c, Vector2(q.position.x + (h * 0.20 if i == 0 else side - h * 0.10), r.position.y + h * 0.16), h * 0.13, Color(Kit.INK, a)); Ink.disc(c, Vector2(q.position.x + (h * 0.20 if i == 0 else side - h * 0.10), r.position.y + h * 0.16), h * 0.095, Color(Kit.ORANGE, a))
	Kit.panel(c, Rect2(r.position.x + side, r.position.y - h * 0.05, m, h * 1.10), Color(Kit.MIST, a), 0.25); Kit.text(c, time_, Vector2(r.position.x + w * 0.5, r.get_center().y), int(h * 0.50), Color(Kit.INK, a), Kit.num, 1, 0, Kit.INK, m - h * 0.35)
## The place it is played at: its picture (PlaceCard.ORDER) with its name.
static func where(pic: String, name_: String) -> Control:
	assert(pic in PlaceCard.ORDER); var c := Control.new(); c.set_meta("place", pic); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = Vector2(228, 118); c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size); PlaceCard.picture(c, r, pic); PlaceCard.shade(c, r, 52.0); Kit.text(c, name_, Vector2(14, 98), 19, Kit.MIST, null, 0, 3, Kit.INK, 196.0); Kit.frame(c, r, Color(Kit.MIST, 0.55), 2.0, PlaceCard.CUT))
	return c
