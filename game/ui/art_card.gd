class_name ArtCard
extends SlantButton
## One skill on the page where one chooses them (CR-141): the picture, the name and its stars, when it can be used, what it does and what helps against it.
var art := ""
var stars := 0
var times := 0
var need := 0                               # growth points still missing; 0 = it is his
static func of(id: String, a: String, taken: bool, cb: Callable, sz: Vector2) -> ArtCard:
	var b := ArtCard.new(); b.art = a; b.on = taken; b.times = SkillBook.times(id, a); b.stars = SkillBook.star(b.times); b.need = SkillBook.need(id, a); b.label = Tx.s("art." + a); b.custom_minimum_size = sz; b.size = sz; b.pressed.connect(cb); return b
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var cut := size.y * 0.22; var h := size.y; var open := need == 0; var ink := Color(Kit.MIST, 1.0 if open else 0.62)
	Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(Kit.INK.lerp(Kit.TEAL, 0.42 if on else 0.0), 0.95)); if on: Kit.panel(self, Rect2(0, 0, 16.0 + cut, h), Kit.GOLD)
	if has_focus(): Kit.frame(self, r, Kit.ORANGE, 3.0)
	var o := Vector2(cut + 14.0 + h * 0.36, h * 0.5); ArtGlyph.badge(self, art, o, h * 0.36, 1.0 if open else 0.0, float(on)); var x := o.x + h * 0.42 + 10.0; var w1 := size.x * 0.27
	Kit.text(self, label, Vector2(x, h * 0.27), 25, Kit.GOLD if on else ink, null, 0, 0, Kit.INK, w1)
	for i in 3: Glyph.star(self, Vector2(x + 11.0 + i * 25.0, h * 0.56), 10.5, Kit.GOLD if i <= stars and open else Color(1, 1, 1, 0.16))
	var note: String = Tx.s("arts.need", [need]) if not open else Tx.s("arts.next", [SkillBook.STAR[stars] - times]) if stars < 2 else Tx.s("arts.used", [times]); Kit.text(self, note, Vector2(x, h * 0.82), 16, Color(ink, 0.80), Kit.body, 0, 0, Kit.INK, w1)
	var x2 := x + w1 + 14.0; var tag := 74.0 if not Tx.en() else 92.0; var w2 := size.x - cut - 14.0 - x2 - tag; var row := [["arts.when", "art_w.", Kit.TEAL], ["arts.what", "art_d.", Kit.GOLD], ["arts.answer", "art_x.", Kit.GREY]]
	for i in 3: var y := h * (0.22 + 0.28 * i); Kit.text(self, heads()[i], Vector2(x2, y), 16, Color(row[i][2], ink.a), null, 0, 0, Kit.INK, tag - 10.0); Kit.text(self, says()[i], Vector2(x2 + tag, y), 18, Color(ink, ink.a if i < 2 else ink.a * 0.8), Kit.body, 0, 0, Kit.INK, w2)
static func heads() -> Array: return [Tx.s("arts.when"), Tx.s("arts.what"), Tx.s("arts.answer")]
func says() -> Array: return [Tx.s("art_w." + art), Tx.s("art_d." + art), Tx.s("art_x." + art)]
