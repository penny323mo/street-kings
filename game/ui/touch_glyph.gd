class_name TouchGlyph
## The pictures on the buttons for the thumbs (CR-087 FS-05), one for each thing a button can mean, in both sports. Drawn out of the shapes of Ink like Glyph. r: half the height; back: the colour of the button behind it.
static func _p(o: Vector2, r: float, x: float, y: float) -> Vector2: return o + Vector2(x, y) * r
static func _ball(c: CanvasItem, o: Vector2, r: float, x: float, y: float, s: float, col: Color, back: Color, foot: bool) -> void:
	var m := _p(o, r, x, y); Ink.disc(c, m, (s + 0.10) * r, back); Ink.disc(c, m, s * r, col); var w := 0.17 * s * r
	if foot:
		for i in 5: var a := Vector2.from_angle(-PI / 2 + TAU * i / 5); var b := Vector2.from_angle(-PI / 2 + TAU * (i + 1) / 5); Ink.tri(c, m, m + a * s * r * 0.44, m + b * s * r * 0.44, back); Glyph.bar(c, m + a * s * r * 0.4, m + a * s * r * 0.95, w, back)
	else:
		var a := Vector2.from_angle(0.5); var b := a.orthogonal(); Glyph.bar(c, m - a * s * r, m + a * s * r, w, back); Glyph.bar(c, m - b * s * r, m + b * s * r, w, back)          # leaning, or it looks like a gun sight
		for z: float in [-1.0, 1.0]: Ink.ring(c, m + a * z * 1.22 * s * r, s * r * 0.86, w, back, a.angle() + (PI if z > 0.0 else 0.0) - 0.88, a.angle() + (PI if z > 0.0 else 0.0) + 0.88)
## Ring and net; x, y: the middle of the ring.
static func _hoop(c: CanvasItem, o: Vector2, r: float, x: float, y: float, s: float, col: Color) -> void:
	Ink.box(c, Rect2(_p(o, r, x - 0.62 * s, y - 0.09 * s), Vector2(1.24, 0.20) * s * r), col)
	for q: Array in [[-0.50, -0.26], [-0.17, 0.10], [0.17, -0.10], [0.50, 0.26]]: Glyph.bar(c, _p(o, r, x + q[0] * s, y), _p(o, r, x + q[1] * s, y + 0.72 * s), 0.11 * s * r, col)
	Glyph.bar(c, _p(o, r, x - 0.30 * s, y + 0.70 * s), _p(o, r, x + 0.30 * s, y + 0.70 * s), 0.11 * s * r, col)
static func _hand(c: CanvasItem, o: Vector2, r: float, x: float, y: float, s: float, col: Color) -> void:
	var q := func(a: float, b: float) -> Vector2: return _p(o, r, x + a * s, y + b * s)
	Ink.plate(c, PackedVector2Array([q.call(-0.42, 0.05), q.call(0.42, 0.05), q.call(0.30, 0.90), q.call(-0.30, 0.90)]), col)
	for i in 4: Glyph.bar(c, q.call(-0.33 + 0.22 * i, 0.15), q.call(-0.39 + 0.26 * i, [-0.62, -0.88, -0.86, -0.60][i]), 0.18 * s * r, col)
	Glyph.bar(c, q.call(-0.30, 0.62), q.call(-0.82, 0.08), 0.21 * s * r, col)
static func _shoe(c: CanvasItem, o: Vector2, r: float, x: float, y: float, s: float, col: Color, back: Color) -> void:
	var q := func(a: float, b: float) -> Vector2: return _p(o, r, x + a * s, y + b * s)
	Ink.plate(c, PackedVector2Array([q.call(-0.85, -0.55), q.call(-0.22, -0.55), q.call(-0.05, 0.38), q.call(-0.85, 0.38)]), col); Ink.plate(c, PackedVector2Array([q.call(-0.22, -0.30), q.call(0.30, -0.02), q.call(0.92, 0.38), q.call(-0.22, 0.38)]), col)
	Ink.box(c, Rect2(q.call(-0.92, 0.46), Vector2(1.90, 0.20) * s * r), col)
	for i in 2: Glyph.bar(c, q.call(-0.12 + 0.24 * i, -0.02 + 0.10 * i), q.call(-0.26 + 0.24 * i, 0.18 + 0.10 * i), 0.09 * s * r, back)
static func _man(c: CanvasItem, o: Vector2, r: float, x: float, s: float, col: Color) -> void: Glyph.draw(c, "man", _p(o, r, x, 0.0), r * s, col)
static func _dots(c: CanvasItem, o: Vector2, r: float, pts: Array, col: Color) -> void: for p: Vector2 in pts: Ink.disc(c, o + p * r, 0.11 * r, col)

static func draw(c: CanvasItem, k: String, o: Vector2, r: float, col: Color, back: Color, foot := false) -> void:
	match k:
		"shoot":
			if foot:
				for i in 3: Glyph.bar(c, _p(o, r, -1.0 + 0.10 * absf(i - 1), -0.42 + 0.42 * i), _p(o, r, -0.42 + 0.06 * absf(i - 1), -0.42 + 0.42 * i), 0.15 * r, col)
				_ball(c, o, r, 0.36, 0.0, 0.64, col, back, true)
			else: _hoop(c, o, r, 0.42, 0.10, 0.92, col); _ball(c, o, r, -0.62, 0.42, 0.40, col, back, false); _dots(c, o, r, [Vector2(-0.52, -0.28), Vector2(-0.20, -0.66), Vector2(0.24, -0.62)], col)
		"fake": _ball(c, o, r, 0.0, 0.0, 0.46, col, back, foot); Glyph.arrow(c, o, r, Vector2(-0.78, 0.80), Vector2(-0.78, -0.80), col, 0.20); Glyph.arrow(c, o, r, Vector2(0.78, -0.80), Vector2(0.78, 0.80), col, 0.20)          # up, and down again
		"layup": _hoop(c, o, r, 0.42, -0.28, 0.92, col); _ball(c, o, r, -0.50, 0.50, 0.42, col, back, false); Glyph.arrow(c, o, r, Vector2(-0.55, -0.02), Vector2(-0.42, -0.95), col, 0.17)
		"dunk", "put": _hoop(c, o, r, 0.0, 0.18, 1.10, col); _ball(c, o, r, 0.0, -0.22, 0.46, col, back, false); for x: float in [-0.80, 0.80]: Glyph.bar(c, _p(o, r, x, -0.95), _p(o, r, x, -0.35), 0.16 * r, col)
		"clutch": Glyph.arrow(c, o, r, Vector2(0.95, -0.62), Vector2(-0.95, -0.62), col, 0.20); _ball(c, o, r, 0.0, 0.32, 0.56, col, back, false)
		"step": _ball(c, o, r, 0.52, -0.40, 0.42, col, back, false); Glyph.path(c, o, r, [Vector2(0.52, 0.20), Vector2(0.52, 0.62), Vector2(-0.30, 0.62)], 0.20, col); Glyph.arrow(c, o, r, Vector2(0.0, 0.62), Vector2(-0.95, 0.62), col, 0.20)
		"pass", "touch": _ball(c, o, r, -0.55, 0.0, 0.46, col, back, foot); Glyph.arrow(c, o, r, Vector2(0.06, 0.0), Vector2(1.0, 0.0), col, 0.24)
		"skill", "euro": Glyph.path(c, o, r, [Vector2(-0.95, 0.62), Vector2(-0.40, -0.55), Vector2(0.06, 0.45)], 0.22, col); Glyph.arrow(c, o, r, Vector2(0.0, 0.50), Vector2(0.80, -0.80), col, 0.22)
		"sprint": for i in 3: var x := -0.95 + 0.62 * i; Glyph.path(c, o, r, [Vector2(x, -0.68), Vector2(x + 0.56, 0.0), Vector2(x, 0.68)], 0.24, col)
		"screen", "set", "shield", "box":
			if k == "shield" and foot: _man(c, o, r, -0.28, 0.92, col); _ball(c, o, r, 0.66, 0.55, 0.36, col, back, true)
			elif k == "box":
				_man(c, o, r, 0.0, 0.85, col)
				for x: float in [-1.0, 1.0]: Glyph.path(c, o, r, [Vector2(x * 0.78, -0.55), Vector2(x, -0.55), Vector2(x, 0.62), Vector2(x * 0.78, 0.62)], 0.15, col)
			else: _man(c, o, r, -0.42, 0.88, col); Ink.box(c, Rect2(_p(o, r, 0.52, -0.92), Vector2(0.34, 1.72) * r), col)
		"call": _hand(c, o, r, 0.0, 0.0, 1.0, col)
		"block", "tip": _hand(c, o, r, -0.20, 0.16, 0.92, col); _ball(c, o, r, 0.52, -0.58, 0.40, col, back, foot)
		"steal": _ball(c, o, r, -0.42, 0.35, 0.50, col, back, foot); Glyph.path(c, o, r, [Vector2(-0.30, -0.62), Vector2(0.25, -0.72), Vector2(0.62, -0.40)], 0.20, col); Glyph.arrow(c, o, r, Vector2(0.56, -0.50), Vector2(0.86, 0.42), col, 0.20)
		"guard", "jockey": Ink.plate(c, PackedVector2Array([_p(o, r, -0.72, -0.80), _p(o, r, 0.72, -0.80), _p(o, r, 0.66, 0.05), _p(o, r, -0.66, 0.05)]), col); Ink.plate(c, PackedVector2Array([_p(o, r, -0.66, 0.04), _p(o, r, 0.66, 0.04), _p(o, r, 0.10, 0.98), _p(o, r, -0.10, 0.98)]), col); Glyph.path(c, o, r, [Vector2(-0.34, -0.18), Vector2(-0.04, 0.16), Vector2(0.38, -0.42)], 0.18, back)
		"board": _ball(c, o, r, 0.0, -0.50, 0.46, col, back, false); for i in 2: Glyph.path(c, o, r, [Vector2(-0.62, 0.52 + 0.38 * i), Vector2(0.0, 0.10 + 0.38 * i), Vector2(0.62, 0.52 + 0.38 * i)], 0.20, col)
		"roll": _hoop(c, o, r, 0.45, -0.55, 0.80, col); Glyph.path(c, o, r, [Vector2(-0.85, 0.85), Vector2(-0.10, 0.85)], 0.20, col); Glyph.arrow(c, o, r, Vector2(-0.18, 0.85), Vector2(0.42, 0.18), col, 0.20)
		"pop": _hoop(c, o, r, 0.45, -0.55, 0.80, col); Glyph.arrow(c, o, r, Vector2(0.25, 0.30), Vector2(-0.85, 0.85), col, 0.22)
		"oop": _hoop(c, o, r, 0.48, 0.02, 0.86, col); _ball(c, o, r, 0.48, -0.62, 0.36, col, back, false); Glyph.path(c, o, r, [Vector2(-0.95, 0.80), Vector2(-0.72, 0.05)], 0.20, col); Glyph.arrow(c, o, r, Vector2(-0.76, 0.12), Vector2(-0.10, -0.60), col, 0.20)
		"first": _ball(c, o, r, -0.42, 0.30, 0.54, col, back, true); Glyph.draw(c, "bolt", _p(o, r, 0.56, -0.18), r * 0.72, col)
		"tackle": _shoe(c, o, r, -0.18, -0.05, 0.86, col, back); _ball(c, o, r, 0.72, 0.42, 0.34, col, back, true)
		"slide": _shoe(c, o, r, 0.16, 0.06, 0.84, col, back); for i in 3: Glyph.bar(c, _p(o, r, -1.0, -0.40 + 0.40 * i), _p(o, r, -0.72, -0.40 + 0.40 * i), 0.15 * r, col)
		_: Ink.disc(c, o, r * 0.3, col)
