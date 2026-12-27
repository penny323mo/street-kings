class_name Glyph
## Small pictures for buttons, drawn out of the shapes of Ink, so they cost the renderer nothing extra (CR-087). r: half the height; the picture lies around the middle.
static func bar(c: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal() * w * 0.5; Ink.plate(c, PackedVector2Array([a + n, b + n, b - n, a - n]), col)
static func poly(c: CanvasItem, o: Vector2, r: float, pts: Array, col: Color) -> void:          # a fan of plates round the first point: only for shapes that can be seen whole from there
	for i in range(1, pts.size() - 1, 2): Ink.plate(c, PackedVector2Array([o + pts[0] * r, o + pts[i] * r, o + pts[i + 1] * r, o + pts[mini(i + 2, pts.size() - 1)] * r]), col)
static func path(c: CanvasItem, o: Vector2, r: float, pts: Array, w: float, col: Color) -> void:
	for i in pts.size() - 1: bar(c, o + pts[i] * r, o + pts[i + 1] * r, w * r, col)
static func arrow(c: CanvasItem, o: Vector2, r: float, a: Vector2, b: Vector2, col: Color, w := 0.2) -> void:
	var d := (b - a).normalized(); var n := d.orthogonal(); bar(c, o + a * r, o + (b - d * 0.3) * r, w * r, col); Ink.tri(c, o + b * r, o + (b - d * 0.52 + n * 0.4) * r, o + (b - d * 0.52 - n * 0.4) * r, col)
static func star(c: CanvasItem, o: Vector2, r: float, col: Color) -> void:
	for i in 5: var a := -PI / 2 + TAU * i / 5; Ink.plate(c, PackedVector2Array([o, o + Vector2.from_angle(a - TAU / 10) * r * 0.45, o + Vector2.from_angle(a) * r, o + Vector2.from_angle(a + TAU / 10) * r * 0.45]), col)

## back: the colour underneath, for the lines inside a filled shape.
static func draw(c: CanvasItem, k: String, o: Vector2, r: float, col: Color, back := Kit.INK) -> void:
	var v := Vector2.ZERO
	match k:
		"ball":
			Ink.disc(c, o, r * 0.95, col); bar(c, o + Vector2(-0.93, 0) * r, o + Vector2(0.93, 0) * r, 0.13 * r, back); bar(c, o + Vector2(0, -0.93) * r, o + Vector2(0, 0.93) * r, 0.13 * r, back)
			Ink.ring(c, o + Vector2(-1.18, 0) * r, r * 0.88, 0.13 * r, back, -0.95, 0.95); Ink.ring(c, o + Vector2(1.18, 0) * r, r * 0.88, 0.13 * r, back, PI - 0.95, PI + 0.95)
		"foot":
			Ink.disc(c, o, r * 0.95, col); var p := []
			for i in 5: p.append(Vector2.from_angle(-PI / 2 + TAU * i / 5))
			for i in 5: Ink.tri(c, o, o + p[i] * r * 0.4, o + p[(i + 1) % 5] * r * 0.4, back); bar(c, o + p[i] * r * 0.38, o + p[i] * r * 0.72, 0.12 * r, back); bar(c, o + p[i] * r * 0.72, o + Vector2.from_angle(p[i].angle() + 0.42) * r * 0.9, 0.12 * r, back); bar(c, o + p[i] * r * 0.72, o + Vector2.from_angle(p[i].angle() - 0.42) * r * 0.9, 0.12 * r, back)
		"road": bar(c, o + Vector2(-0.45, 0.95) * r, o + Vector2(-0.45, -0.95) * r, 0.16 * r, col); Ink.plate(c, PackedVector2Array([o + Vector2(-0.37, -0.9) * r, o + Vector2(0.8, -0.72) * r, o + Vector2(0.5, -0.32) * r, o + Vector2(-0.37, 0.05) * r]), col); Ink.plate(c, PackedVector2Array([o + Vector2(0.5, -0.32) * r, o + Vector2(0.8, 0.08) * r, o + Vector2(-0.37, 0.05) * r, o + Vector2(-0.37, -0.1) * r]), col)
		"map": Ink.disc(c, o + Vector2(0, -0.28) * r, r * 0.62, col); Ink.tri(c, o + Vector2(-0.56, -0.02) * r, o + Vector2(0.56, -0.02) * r, o + Vector2(0, 0.95) * r, col); Ink.disc(c, o + Vector2(0, -0.28) * r, r * 0.25, back)
		"crown":
			for x: float in [-0.9, 0.0, 0.9]: Ink.tri(c, o + Vector2(x, -0.62 if x != 0.0 else -0.85) * r, o + Vector2(clampf(x - 0.5, -0.75, 0.4), 0.45) * r, o + Vector2(clampf(x + 0.5, -0.4, 0.75), 0.45) * r, col)
			Ink.box(c, Rect2(o + Vector2(-0.75, 0.4) * r, Vector2(1.5, 0.36) * r), col)
		"clock": Ink.ring(c, o + Vector2(0, 0.08) * r, r * 0.78, 0.2 * r, col); Ink.box(c, Rect2(o + Vector2(-0.24, -1.0) * r, Vector2(0.48, 0.2) * r), col); bar(c, o + Vector2(0, 0.12) * r, o + Vector2(0, -0.4) * r, 0.18 * r, col); bar(c, o + Vector2(0, 0.08) * r, o + Vector2(0.36, 0.26) * r, 0.18 * r, col)
		"rings": Ink.ring(c, o, r * 0.84, 0.19 * r, col); Ink.ring(c, o, r * 0.46, 0.17 * r, col); Ink.disc(c, o, r * 0.2, col)
		"cup": Ink.plate(c, PackedVector2Array([o + Vector2(-0.6, -0.85) * r, o + Vector2(0.6, -0.85) * r, o + Vector2(0.28, 0.2) * r, o + Vector2(-0.28, 0.2) * r]), col); Ink.ring(c, o + Vector2(-0.6, -0.5) * r, r * 0.3, 0.14 * r, col); Ink.ring(c, o + Vector2(0.6, -0.5) * r, r * 0.3, 0.14 * r, col); bar(c, o + Vector2(0, 0.1) * r, o + Vector2(0, 0.7) * r, 0.2 * r, col); Ink.box(c, Rect2(o + Vector2(-0.5, 0.62) * r, Vector2(1.0, 0.26) * r), col)
		"bolt": Ink.tri(c, o + Vector2(0.3, -1.0) * r, o + Vector2(-0.6, 0.18) * r, o + Vector2(0.12, 0.18) * r, col); Ink.tri(c, o + Vector2(-0.3, 1.0) * r, o + Vector2(0.6, -0.18) * r, o + Vector2(-0.12, -0.18) * r, col)
		"versus": arrow(c, o, r, Vector2(-0.95, -0.36), Vector2(0.6, -0.36), col); arrow(c, o, r, Vector2(0.95, 0.4), Vector2(-0.6, 0.4), col)
		"cone": Ink.tri(c, o + Vector2(0, -0.95) * r, o + Vector2(-0.55, 0.6) * r, o + Vector2(0.55, 0.6) * r, col); Ink.box(c, Rect2(o + Vector2(-0.85, 0.6) * r, Vector2(1.7, 0.24) * r), col); bar(c, o + Vector2(-0.3, 0.05) * r, o + Vector2(0.3, 0.05) * r, 0.2 * r, back)
		"man": Ink.disc(c, o + Vector2(0, -0.5) * r, r * 0.42, col); Ink.plate(c, PackedVector2Array([o + Vector2(-0.45, 0.05) * r, o + Vector2(0.45, 0.05) * r, o + Vector2(0.82, 0.9) * r, o + Vector2(-0.82, 0.9) * r]), col)
		"medal": bar(c, o + Vector2(-0.45, -0.95) * r, o + Vector2(-0.1, -0.1) * r, 0.28 * r, col); bar(c, o + Vector2(0.45, -0.95) * r, o + Vector2(0.1, -0.1) * r, 0.28 * r, col); Ink.disc(c, o + Vector2(0, 0.35) * r, r * 0.58, col); star(c, o + Vector2(0, 0.35) * r, r * 0.4, back)
		"hoop": Ink.box(c, Rect2(o + Vector2(-0.9, -0.95) * r, Vector2(1.8, 0.18) * r), col); Ink.box(c, Rect2(o + Vector2(-0.6, -0.15) * r, Vector2(1.2, 0.18) * r), col); path(c, o, r, [Vector2(-0.5, 0.0), Vector2(-0.28, 0.9), Vector2(0.28, 0.9), Vector2(0.5, 0.0)], 0.13, col); path(c, o, r, [Vector2(-0.42, 0.35), Vector2(0.3, 0.8)], 0.1, col); path(c, o, r, [Vector2(0.42, 0.35), Vector2(-0.3, 0.8)], 0.1, col)
		"book": Ink.plate(c, PackedVector2Array([o + Vector2(-0.95, -0.6) * r, o + Vector2(-0.07, -0.42) * r, o + Vector2(-0.07, 0.78) * r, o + Vector2(-0.95, 0.6) * r]), col); Ink.plate(c, PackedVector2Array([o + Vector2(0.07, -0.42) * r, o + Vector2(0.95, -0.6) * r, o + Vector2(0.95, 0.6) * r, o + Vector2(0.07, 0.78) * r]), col)
		"bars": for i in 3: Ink.box(c, Rect2(o + Vector2(-0.8 + i * 0.58, 0.8 - [0.8, 1.6, 1.15][i]) * r, Vector2(0.42, [0.8, 1.6, 1.15][i]) * r), col)
		"gear":
			for i in 8: var d := Vector2.from_angle(TAU * i / 8 + 0.2); bar(c, o + d * r * 0.5, o + d * r * 0.98, 0.3 * r, col)
			Ink.disc(c, o, r * 0.7, col); Ink.disc(c, o, r * 0.28, back)
		"star": star(c, o, r, col)
		"camera": Ink.box(c, Rect2(o + Vector2(-0.98, -0.5) * r, Vector2(1.96, 1.32) * r), col); Ink.plate(c, PackedVector2Array([o + Vector2(-0.42, -0.86) * r, o + Vector2(0.42, -0.86) * r, o + Vector2(0.58, -0.46) * r, o + Vector2(-0.58, -0.46) * r]), col); Ink.disc(c, o + Vector2(0, 0.16) * r, r * 0.5, back); Ink.disc(c, o + Vector2(0, 0.16) * r, r * 0.31, col); Ink.box(c, Rect2(o + Vector2(0.64, -0.34) * r, Vector2(0.2, 0.17) * r), back)
		"home": Ink.tri(c, o + Vector2(0, -0.95) * r, o + Vector2(1.0, 0.0) * r, o + Vector2(-1.0, 0.0) * r, col); Ink.box(c, Rect2(o + Vector2(-0.68, 0.0) * r, Vector2(1.36, 0.85) * r), col); Ink.box(c, Rect2(o + Vector2(-0.2, 0.3) * r, Vector2(0.4, 0.56) * r), back)
		"film":
			Ink.box(c, Rect2(o + Vector2(-0.98, -0.72) * r, Vector2(1.96, 1.44) * r), col); Ink.tri(c, o + Vector2(-0.24, -0.36) * r, o + Vector2(0.4, 0.0) * r, o + Vector2(-0.24, 0.36) * r, back)
			for i in 8: Ink.box(c, Rect2(o + Vector2(-0.84 + 0.45 * (i % 4), -0.62 + 1.04 * (i / 4)) * r, Vector2(0.22, 0.18) * r), back)
		"up": path(c, o, r, [Vector2(-0.8, 0.1), Vector2(0.0, -0.7), Vector2(0.8, 0.1)], 0.26, col); path(c, o, r, [Vector2(-0.8, 0.8), Vector2(0.0, 0.0), Vector2(0.8, 0.8)], 0.26, col)
		"down": path(c, o, r, [Vector2(-0.8, -0.8), Vector2(0.0, 0.0), Vector2(0.8, -0.8)], 0.26, col); path(c, o, r, [Vector2(-0.8, -0.1), Vector2(0.0, 0.7), Vector2(0.8, -0.1)], 0.26, col)
		"play": Ink.tri(c, o + Vector2(-0.6, -0.85) * r, o + Vector2(0.9, 0) * r, o + Vector2(-0.6, 0.85) * r, col)
		_: Ink.disc(c, o, r * 0.3, col)
