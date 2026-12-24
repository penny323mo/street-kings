class_name Swatch
extends SlantButton
## One colour of the accessories (CR-059): the cloth with its trim. The chosen one has a frame; one that is still locked shows the stars it takes.
var trim := Color.WHITE
var need := 0                                   # stars, 0 when it is open
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var a := 0.35 if need > 0 else 1.0
	Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Kit.INK); Kit.panel(self, r, Color(tint, a)); Kit.panel(self, Rect2(size.x * 0.12, size.y * 0.76, size.x * 0.72, size.y * 0.10), Color(trim, a))
	Kit.frame(self, r, Color(Kit.MIST, 0.4 * a), 1.5)          # black would be lost on the dark page
	if on or has_focus(): Kit.frame(self, r.grow(4), Kit.GOLD if on else Kit.MIST, 4.0)
	if need > 0: Kit.text(self, "★%d" % need, size / 2.0, 20, Kit.MIST, null, 1, 0, Kit.INK, size.x)
