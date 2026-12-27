class_name BallButton
extends SlantButton
## One ball to choose (CR-171): the ball itself in its two colours. The chosen one lies on teal; one that is still locked is dim and shows the stars it takes.
var look := {}                                 # a row of Career.BALLS
var need := 0                                  # stars, 0 when it is open
static func of(ball: Dictionary, chosen: bool, stars: int, cb: Callable) -> BallButton:
	var b := BallButton.new(); b.look = ball; b.on = chosen; b.need = 0 if stars >= ball.need else int(ball.need); b.disabled = b.need > 0; b.label = Tx.s("ball." + ball.id); b.pressed.connect(cb); return b
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var a := 0.30 if need > 0 else 1.0; var o := r.get_center(); var h := size.y * 0.38
	Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Kit.TEAL if on else Kit.INK)
	Ink.disc(self, o, h * 1.12, Color(Kit.INK, a)); Glyph.draw(self, "ball", o, h, Color(Color(look.a), a), Color(Color(look.b), a)); Ink.disc(self, o + Vector2(-0.34, -0.42) * h, h * 0.17, Color(1, 1, 1, 0.55 * a))
	if on or has_focus(): Kit.frame(self, r, Kit.GOLD if on else Kit.MIST, 3.0)
	if need > 0: Kit.text(self, "★%d" % need, o, 18, Kit.GOLD, null, 1, 3, Kit.INK, size.x - 8.0)
