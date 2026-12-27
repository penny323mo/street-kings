class_name ArtGlyph
## A picture for every skill (CR-141), drawn out of the same pieces as the buttons (TouchGlyph, Glyph). r: half the height; back: the colour underneath.
static func draw(c: CanvasItem, a: String, o: Vector2, r: float, col: Color, back: Color) -> void:
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * r
	var man := func(x: float, y: float, s: float) -> void: Glyph.draw(c, "man", p.call(x, y), r * s, col, back)
	var ball := func(x: float, y: float, s: float) -> void: TouchGlyph._ball(c, o, r, x, y, s, col, back, false)
	var ftb := func(x: float, y: float, s: float) -> void: TouchGlyph._ball(c, o, r, x, y, s, col, back, true)
	var goal := func(x: float, y: float, s: float) -> void: for q: Array in [[-0.95, 0.60, -0.95, -0.60], [-0.95, -0.60, 0.95, -0.60], [0.95, -0.60, 0.95, 0.60]]: Glyph.bar(c, p.call(x + q[0] * s, y + q[1] * s), p.call(x + q[2] * s, y + q[3] * s), 0.17 * r, col)
	match a:
		"corner":                                  # the floor from above, a man's mark in the corner
			for q: Array in [[-0.95, -0.80, 0.95, -0.80], [-0.95, -0.80, -0.95, 0.85], [0.95, -0.80, 0.95, 0.85]]: Glyph.bar(c, p.call(q[0], q[1]), p.call(q[2], q[3]), 0.15 * r, col)
			Ink.ring(c, p.call(0.0, -0.62), 0.66 * r, 0.13 * r, col, 0.0, PI); Ink.disc(c, p.call(0.0, -0.58), 0.15 * r, col); ball.call(-0.62, 0.42, 0.40)
		"catch": ball.call(-0.20, 0.0, 0.52); for i in 3: Glyph.bar(c, p.call(-1.0, -0.42 + 0.42 * i), p.call(-0.78 - 0.04 * absf(i - 1.0), -0.42 + 0.42 * i), 0.14 * r, col); Glyph.draw(c, "bolt", p.call(0.62, 0.0), r * 0.72, col, back)
		"glass":
			for q: Array in [[-0.55, -0.95, 0.95, -0.95], [-0.55, 0.05, 0.95, 0.05], [-0.55, -0.95, -0.55, 0.05], [0.95, -0.95, 0.95, 0.05]]: Glyph.bar(c, p.call(q[0], q[1]), p.call(q[2], q[3]), 0.15 * r, col)
			Ink.box(c, Rect2(p.call(-0.02, -0.62), Vector2(0.44, 0.36) * r), Color(col, 0.55)); ball.call(-0.62, 0.58, 0.36); Glyph.arrow(c, o, r, Vector2(-0.30, 0.34), Vector2(0.20, -0.40), col, 0.15); TouchGlyph._hoop(c, o, r, 0.36, 0.30, 0.50, col)
		"space": man.call(-0.52, 0.12, 0.80); Glyph.arrow(c, o, r, Vector2(-0.02, 0.10), Vector2(0.95, 0.10), col, 0.22); ball.call(0.50, -0.52, 0.32)
		"teardrop": TouchGlyph._hoop(c, o, r, 0.60, 0.08, 0.66, col); TouchGlyph._dots(c, o, r, [Vector2(-0.72, 0.18), Vector2(-0.62, -0.24), Vector2(-0.36, -0.62), Vector2(0.02, -0.80), Vector2(0.38, -0.62)], col); ball.call(-0.70, 0.66, 0.32); Glyph.bar(c, p.call(-0.06, 0.90), p.call(-0.06, -0.20), 0.20 * r, col)
		"power": man.call(-0.40, 0.0, 0.92); for i in 2: Glyph.path(c, o, r, [Vector2(0.18 + 0.36 * i, -0.52), Vector2(0.50 + 0.36 * i, 0.0), Vector2(0.18 + 0.36 * i, 0.52)], 0.19, col)
		"poster": man.call(-0.50, 0.48, 0.52); TouchGlyph._hoop(c, o, r, 0.52, -0.10, 0.80, col); ball.call(0.40, -0.52, 0.34); Glyph.path(c, o, r, [Vector2(-0.98, 0.10), Vector2(-0.52, -0.62), Vector2(-0.02, -0.62)], 0.16, col)
		"needle": man.call(-0.20, -0.62, 0.42); man.call(-0.20, 0.66, 0.42); Glyph.arrow(c, o, r, Vector2(-0.95, 0.02), Vector2(0.95, 0.02), col, 0.20)
		"kick": Ink.ring(c, o, 0.36 * r, 0.14 * r, col); for q: float in [0.35, PI - 0.35, PI * 0.5]: Glyph.arrow(c, o, r, Vector2.from_angle(q) * 0.42, Vector2.from_angle(q) * 1.02, col, 0.17); TouchGlyph._hoop(c, o, r, 0.0, -0.78, 0.62, col)
		"first": TouchGlyph._shoe(c, o, r, 0.22, 0.02, 0.80, col, back); for i in 3: Glyph.bar(c, p.call(-1.0, -0.34 + 0.34 * i), p.call(-0.66 + 0.08 * i, -0.34 + 0.34 * i), 0.14 * r, col)
		"bully": man.call(-0.44, 0.10, 0.86); man.call(0.62, 0.24, 0.62); Glyph.arrow(c, o, r, Vector2(-0.30, -0.84), Vector2(0.80, -0.84), col, 0.19)
		"pick": TouchGlyph._hand(c, o, r, 0.32, 0.12, 0.76, col); ball.call(-0.56, -0.42, 0.40)
		"lane":                                    # an eye
			for z: float in [-1.0, 1.0]: Ink.ring(c, p.call(0.0, 0.62 * z), 1.12 * r, 0.17 * r, col, -z * PI * 0.5 - 0.98, -z * PI * 0.5 + 0.98)
			ball.call(0.0, 0.0, 0.36)
		"wall":
			for y in 3: for x in 3: var w := 0.62; var at := -0.95 + x * 0.68 - (0.34 if y == 1 else 0.0); var x1 := minf(at + w, 0.98); var x0 := maxf(at, -0.98); if x1 > x0 + 0.1: Ink.box(c, Rect2(p.call(x0, -0.80 + 0.56 * y), Vector2(x1 - x0, 0.46) * r), col)
			Ink.box(c, Rect2(p.call(0.74, -0.24), Vector2(0.24, 0.46) * r), col)
		"chase": TouchGlyph._hand(c, o, r, 0.40, 0.10, 0.80, col); for i in 3: Glyph.bar(c, p.call(-1.0, -0.50 + 0.46 * i), p.call(-0.42 - 0.10 * i, -0.50 + 0.46 * i), 0.16 * r, col)
		"roof": TouchGlyph._hoop(c, o, r, 0.0, 0.16, 1.02, col); Glyph.bar(c, p.call(-0.82, -0.28), p.call(0.0, -0.88), 0.22 * r, col); Glyph.bar(c, p.call(0.82, -0.28), p.call(0.0, -0.88), 0.22 * r, col)
		"box": man.call(0.0, 0.24, 0.78); for z: float in [-1.0, 1.0]: Glyph.arrow(c, o, r, Vector2(0.42 * z, 0.20), Vector2(1.0 * z, 0.20), col, 0.18); ball.call(0.0, -0.72, 0.28)
		# ---- street football (CR-142) ----
		"cannon": ftb.call(0.42, 0.0, 0.52); for i in 3: Glyph.bar(c, p.call(-1.0 + 0.10 * absf(i - 1.0), -0.40 + 0.40 * i), p.call(-0.26, -0.40 + 0.40 * i), 0.18 * r, col)
		"calm": goal.call(0.0, -0.30, 0.95); ftb.call(0.0, 0.62, 0.36)
		"onetouch": TouchGlyph._shoe(c, o, r, -0.30, 0.20, 0.66, col, back); ftb.call(0.66, 0.44, 0.32); Glyph.draw(c, "bolt", p.call(0.50, -0.50), r * 0.56, col, back)
		"swerve": man.call(-0.12, 0.10, 0.62); Ink.ring(c, p.call(-0.12, 0.62), 1.12 * r, 0.17 * r, col, -PI * 0.92, -PI * 0.22); ftb.call(0.70, -0.14, 0.34)
		"thread": man.call(0.0, -0.64, 0.40); man.call(0.0, 0.68, 0.40); ftb.call(-0.72, 0.02, 0.32); Glyph.arrow(c, o, r, Vector2(-0.28, 0.02), Vector2(0.98, 0.02), col, 0.18)
		"boards": Glyph.bar(c, p.call(-0.95, -0.84), p.call(0.95, -0.84), 0.24 * r, col); Glyph.path(c, o, r, [Vector2(-0.52, 0.34), Vector2(0.0, -0.56)], 0.17, col); Glyph.arrow(c, o, r, Vector2(0.0, -0.56), Vector2(0.62, 0.62), col, 0.17); ftb.call(-0.66, 0.62, 0.32)
		"givego": man.call(-0.56, 0.10, 0.74); Glyph.arrow(c, o, r, Vector2(-0.06, -0.52), Vector2(0.95, -0.52), col, 0.18); Glyph.arrow(c, o, r, Vector2(-0.06, 0.42), Vector2(0.80, 0.42), col, 0.18); ftb.call(0.42, -0.02, 0.22)
		"burst": TouchGlyph._shoe(c, o, r, 0.02, 0.16, 0.66, col, back); ftb.call(0.78, 0.44, 0.24); for i in 3: Glyph.bar(c, p.call(-1.0, -0.30 + 0.32 * i), p.call(-0.70, -0.30 + 0.32 * i), 0.14 * r, col)
		"nutmeg": ftb.call(0.0, 0.62, 0.30); for z: float in [-1.0, 1.0]: Glyph.path(c, o, r, [Vector2(0.14 * z, -0.84), Vector2(0.44 * z, 0.0), Vector2(0.62 * z, 0.86)], 0.26, col)
		"chain": for i in 2: Ink.ring(c, p.call(-0.42 + 0.84 * i, 0.0), 0.50 * r, 0.20 * r, col); Glyph.bar(c, p.call(-0.26, 0.0), p.call(0.26, 0.0), 0.20 * r, col)
		"spin": Ink.ring(c, o, 0.78 * r, 0.19 * r, col, -PI * 0.35, PI * 1.25); Glyph.arrow(c, o, r, Vector2(-0.60, -0.40), Vector2(-0.18, -0.86), col, 0.17); ftb.call(0.0, 0.0, 0.36)
		"hook": Ink.ring(c, p.call(0.02, -0.02), 0.62 * r, 0.21 * r, col, -PI * 0.10, PI * 0.95); Glyph.bar(c, p.call(0.62, -0.10), p.call(0.62, -0.92), 0.21 * r, col); ftb.call(-0.02, -0.02, 0.28)
		"recover": man.call(-0.30, 0.0, 0.74); ftb.call(0.70, 0.52, 0.30); for i in 3: Glyph.bar(c, p.call(-1.0, -0.36 + 0.36 * i), p.call(-0.78, -0.36 + 0.36 * i), 0.13 * r, col)
		"sweep": TouchGlyph._shoe(c, o, r, -0.10, 0.30, 0.66, col, back); ftb.call(0.74, 0.36, 0.28); Glyph.bar(c, p.call(-0.95, 0.86), p.call(0.95, 0.86), 0.15 * r, col)
		"shutter": goal.call(0.0, -0.06, 1.05); for i in 3: Glyph.bar(c, p.call(-0.66, -0.36 + 0.36 * i), p.call(0.66, -0.36 + 0.36 * i), 0.19 * r, col)
		"anchor": Ink.ring(c, p.call(0.0, -0.72), 0.20 * r, 0.13 * r, col); Glyph.bar(c, p.call(0.0, -0.52), p.call(0.0, 0.82), 0.19 * r, col); Glyph.bar(c, p.call(-0.42, -0.30), p.call(0.42, -0.30), 0.17 * r, col); Ink.ring(c, p.call(0.0, 0.06), 0.78 * r, 0.19 * r, col, PI * 0.10, PI * 0.90)
## A skill as a badge: a hexagon that fills while it rests. light: 0..1, the moment to use it is now.
static func badge(c: CanvasItem, a: String, o: Vector2, r: float, rest: float, light := 0.0, alpha := 1.0) -> void:
	var on := rest >= 1.0; var col := Kit.GOLD if on else Kit.GREY; var in_ := Kit.INK.lerp(Color("4a3a12"), 0.75 if on else 0.0).lerp(Kit.GOLD, light)
	if light > 0.0: _hex(c, o, r * (1.22 + 0.06 * sin(Time.get_ticks_msec() * 0.012)), Color(Kit.GOLD, 0.35 * light * alpha))
	_hex(c, o, r * 1.10, Color(Kit.INK, 0.85 * alpha)); _hex(c, o, r, Color(col, alpha)); _hex(c, o, r * 0.86, Color(in_, alpha))
	draw(c, a, o, r * 0.50, Color(Kit.INK if light > 0.5 else (Kit.MIST if on else Kit.GREY), alpha), in_)
	if not on: Ink.ring(c, o, r * 0.98, r * 0.16, Color(Kit.INK, 0.8 * alpha)); Ink.ring(c, o, r * 0.98, r * 0.12, Color(Kit.TEAL, alpha), -PI / 2, -PI / 2 + TAU * rest)
static func _hex(c: CanvasItem, o: Vector2, r: float, col: Color) -> void:
	var q := func(i: int) -> Vector2: return o + Vector2.from_angle(PI / 6 + PI / 3 * i) * r
	Ink.plate(c, PackedVector2Array([q.call(0), q.call(1), q.call(2), q.call(3)]), col); Ink.plate(c, PackedVector2Array([q.call(3), q.call(4), q.call(5), q.call(0)]), col)
