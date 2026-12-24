class_name TilePlate
## The name of a place on glazed tiles, white and blue, the way the streets of Macau are written on: Chinese above, Portuguese below. Drawn here, nothing is copied from a photo.
const BLUE := Color("1f4f9a")
const PALE := Color("a9c3e4")
const GLAZE := Color("f5f3ea")
const JOINT := Color("c4c6c2")
const N := Vector2i(8, 3)                 # tiles
## How wide it has to be for its words at a height h.
static func width(zh: String, pt: String, h: float) -> float: return maxf(maxf(Kit.width(zh, int(h * 0.36)), Kit.width(pt, int(h * 0.145))) + h * 0.62, h * 2.2)
## a: 0 not there .. 1. Every tile comes in by itself, from the left.
static func draw(c: CanvasItem, r: Rect2, zh: String, pt: String, a: float) -> void:
	if a <= 0.0: return
	var h := r.size.y; var s := Vector2(r.size.x / N.x, h / N.y); var fine := clampf(a * 2.0 - 1.0, 0.0, 1.0); Ink.box(c, Rect2(r.position + Vector2(0.03, 0.045) * h, r.size), Color(0, 0, 0, 0.30 * fine)); Ink.box(c, r, Color(JOINT, fine))
	for y in N.y: for x in N.x:
		var k := clampf(a * 2.0 * 1.6 - (x + y * 0.5) / float(N.x + 1) * 1.2, 0.0, 1.0); if k <= 0.0: continue
		var q := Rect2(r.position + Vector2(x, y) * s, s).grow(-1.0); var m := q.get_center(); q = Rect2(m - q.size * 0.5 * Vector2(k, 1.0), q.size * Vector2(k, 1.0)); var t := 0.965 + 0.035 * sin(x * 12.9 + y * 78.2); Ink.box(c, q, Color(GLAZE.r * t, GLAZE.g * t, GLAZE.b * (t - 0.004), k))
		Ink.box(c, Rect2(q.position, Vector2(q.size.x, 1.5)), Color(1, 1, 1, 0.7 * k)); Ink.box(c, Rect2(q.position + Vector2(q.size.x * 0.12, q.size.y * 0.14), Vector2(q.size.x * 0.26, 2.0)), Color(1, 1, 1, 0.55 * k))          # the light on the glaze
	for e: Array in [[0.045, 0.040], [0.115, 0.014]]:                # two lines round it
		var o := r.grow(-h * e[0]); var w: float = h * e[1]; var col := Color(BLUE, fine)
		for b: Rect2 in [Rect2(o.position, Vector2(o.size.x, w)), Rect2(o.position.x, o.end.y - w, o.size.x, w), Rect2(o.position.x, o.position.y, w, o.size.y), Rect2(o.end.x - w, o.position.y, w, o.size.y)]: Ink.box(c, b, col)
	var g := r.grow(-h * 0.215)
	for q: Vector2 in [g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)]:                # a flower of four leaves in every corner
		for i in 4: Ink.disc(c, q + Vector2.from_angle(PI / 4 + i * PI / 2) * h * 0.030, h * 0.026, Color(BLUE, fine))
		Ink.disc(c, q, h * 0.020, Color(Kit.GOLD, fine))
	Kit.text(c, zh, r.position + Vector2(r.size.x * 0.5, h * 0.41), int(h * 0.36), Color(BLUE, fine)); Kit.text(c, pt, r.position + Vector2(r.size.x * 0.5, h * 0.735), int(h * 0.145), Color(BLUE, fine))
