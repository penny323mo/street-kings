class_name Badge
extends Control
## One thing somebody has done (CR-094): a medal, gold when it is won and dark until then, or a number of the records with its picture.
const PLAIN := ["ball", "foot", "crown", "cup", "bolt", "clock", "rings", "bars", "star", "man", "hoop", "versus"]
var title := ""
var text := ""
var icon := "star"
var done := false
var foot := false
var number := ""                           # empty: a medal
var share := -1.0                          # 0 to 1: how much of the ring round the picture is lit
var main_one := false
static func medal(icon_: String, title_: String, text_: String, done_: bool, foot_ := false) -> Badge:
	var b := Badge.new(); b.icon = icon_; b.title = title_; b.text = text_; b.done = done_; b.foot = foot_; b.mouse_filter = MOUSE_FILTER_IGNORE; return b
static func stat(icon_: String, number_: String, title_: String, share_ := -1.0, foot_ := false) -> Badge:
	var b := medal(icon_, title_, "", true, foot_); b.number = number_; b.share = share_; return b
static func mark(c: CanvasItem, k: String, o: Vector2, r: float, col: Color, back: Color, foot_ := false) -> void:
	if k in PLAIN: Glyph.draw(c, k, o, r, col, back)
	else: TouchGlyph.draw(c, k, o, r, col, back, foot_)
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var cut := size.y * 0.22
	Kit.panel(self, Rect2(Vector2(5, 6), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(Kit.INK if done else Color("1c2338"), 0.94))
	if number != "": _number(cut); return
	var h := size.y * 0.40; var o := Vector2(cut + h + 6.0, size.y * 0.52); var gold := Kit.GOLD if done else Color("333b56")
	if done:
		for s: float in [-1.0, 1.0]: Ink.plate(self, PackedVector2Array([o + Vector2(s * h * 0.20, 0), o + Vector2(s * h * 0.85, 0), o + Vector2(s * h * 0.95, size.y - o.y), o + Vector2(s * h * 0.30, size.y - o.y)]), Kit.RED)
	Ink.disc(self, o, h, gold); Ink.ring(self, o, h * 0.84, h * 0.07, Color(Kit.INK, 0.45)); mark(self, icon, o, h * 0.54, Kit.INK if done else Color(Kit.MIST, 0.30), gold, foot)
	if done: Ink.ring(self, o, h * 0.95, h * 0.09, Color(1, 1, 1, 0.75), PI * 1.05, PI * 1.55)
	var x := o.x + h + 14.0; var w := size.x - x - cut * 0.6 - 6.0
	Kit.text(self, title, Vector2(x + 4.0, size.y * 0.34), 25, Kit.GOLD if done else Color(Kit.MIST, 0.80), null, 0, 0, Kit.INK, w); Kit.text(self, text, Vector2(x, size.y * 0.69), 18, Color(Kit.MIST, 0.90 if done else 0.62), Kit.body, 0, 0, Kit.INK, w)
func _number(cut: float) -> void:
	var h := minf(minf(size.y * 0.30, 27.0), size.x * 0.13); var o := Vector2(cut + h + 4.0, size.y * 0.5); var hot := Kit.GOLD if main_one else Kit.TEAL
	if share >= 0.0: Ink.ring(self, o, h, 5.0, Color(Kit.MIST, 0.16)); if share > 0.01: Ink.ring(self, o, h, 5.0, hot, -PI / 2.0, -PI / 2.0 + TAU * minf(share, 1.0))
	mark(self, icon, o, h * (0.56 if share >= 0.0 else 0.86), hot, Kit.INK, foot)
	var x := o.x + h + 9.0; var w := size.x - x - cut * 0.4 - 2.0
	Kit.text(self, number, Vector2(x + 3.0, size.y * 0.36), int(clampf(size.y * 0.46, 34.0, 50.0)), Kit.GOLD if main_one else Color.WHITE, Kit.num, 0, 0, Kit.INK, w); Kit.text(self, title, Vector2(x, size.y * 0.78), 18, Color(Kit.MIST, 0.86), Kit.body, 0, 0, Kit.INK, w)
