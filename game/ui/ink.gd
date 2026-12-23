class_name Ink
## Discs, rings and plates of the overlay, all cut out of one small picture (tools/pipeline/ink.py), so the renderer draws them in one go (CR-043).
## The engine's draw_circle, draw_arc and draw_colored_polygon build a mesh for every shape in every frame and draw each by itself; in a browser that was half of all the work in a frame.
const TEX := preload("res://assets/ui/ink.png")
const CELL := 0.25                          # one of 4 x 4 cells
const RING := 74.0 / 192.0                  # radius of the line, in cells
const BIG := 88.0 / 192.0
const SMALL := 22.0 / 192.0
const RATIO0 := 0.035
const STEP := 1.2
const SOLID := Vector2(0.125, 0.875)        # middle of the large disc
static var plain := PackedVector2Array([SOLID, SOLID, SOLID, SOLID])
static var count := 0                       # tests: shapes drawn

static func plate(c: CanvasItem, p: PackedVector2Array, col: Color) -> void:
	count += 1; c.draw_primitive(p, PackedColorArray([col, col, col, col]), plain, TEX)
static func tri(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, col: Color) -> void: plate(c, PackedVector2Array([a, b, d, d]), col)
static func box(c: CanvasItem, r: Rect2, col: Color) -> void: plate(c, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)
static func disc(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var small := r < 14.0; _quad(c, at, r * 0.5 / (SMALL if small else BIG), 13 if small else 12, col)
static func _mid(i: int) -> Vector2: return Vector2(i % 4 + 0.5, i / 4 + 0.5) * CELL
static func _quad(c: CanvasItem, at: Vector2, h: float, i: int, col: Color) -> void:
	var m := _mid(i); var k := CELL * 0.5; count += 1
	c.draw_primitive(PackedVector2Array([at + Vector2(-h, -h), at + Vector2(h, -h), at + Vector2(h, h), at + Vector2(-h, h)]), PackedColorArray([col, col, col, col]), PackedVector2Array([m + Vector2(-k, -k), m + Vector2(k, -k), m + Vector2(k, k), m + Vector2(-k, k)]), TEX)
## The cell whose line is nearest to this thickness (never more than a tenth off).
static func cell(r: float, w: float) -> int: return clampi(roundi(log(maxf(w / maxf(r, 0.01), 0.001) / RATIO0) / log(STEP)), 0, 11)
## A ring, or the part of it from angle a to angle b, line w wide. One piece for a whole ring, one for every quarter turn of a part.
static func ring(c: CanvasItem, at: Vector2, r: float, w: float, col: Color, a := 0.0, b := TAU) -> void:
	var i := cell(r, w); var px := r / RING          # canvas units in one cell
	if absf(b - a) >= TAU - 0.001: _quad(c, at, px * 0.5, i, col); return
	var n := ceili(absf(b - a) / (PI * 0.5) - 0.001); var m := _mid(i); var cols := PackedColorArray([col, col, col, col])
	for k in n:
		var s := (b - a) / n; var a0 := a + s * k; var far := (RING * (1.0 + 0.5 * RATIO0 * pow(STEP, i)) + 0.01) / cos(s * 0.25); count += 1
		var d0 := Vector2.from_angle(a0) * far; var d1 := Vector2.from_angle(a0 + s * 0.5) * far; var d2 := Vector2.from_angle(a0 + s) * far
		c.draw_primitive(PackedVector2Array([at, at + d0 * px, at + d1 * px, at + d2 * px]), cols, PackedVector2Array([m, m + d0 * CELL, m + d1 * CELL, m + d2 * CELL]), TEX)
