class_name Kit
## Shared look: colours, fonts and slanted comic panels (docs/05 §3).
const INK := Color("141a2a")
const MIST := Color("f2efe6")
const ORANGE := Color("f27a1a")
const TEAL := Color("1fb5a8")
const RED := Color("e0483e")
const GOLD := Color("f4c542")
const GREY := Color("8f97a8")
const TEAM: Array[Color] = [TEAL, RED]
static var bold: FontFile = preload("res://assets/fonts/ui_bold.ttf")
static var body: FontFile = preload("res://assets/fonts/ui.ttf")
static var num: FontFile = _num(preload("res://assets/fonts/num.ttf"))
static func _num(f: FontFile) -> FontFile: f.fallbacks = [bold]; return f     # the digits font has no Chinese; browsers have no system font to help out

static func slant(r: Rect2, k := 0.22) -> PackedVector2Array:
	var d := r.size.y * k
	return PackedVector2Array([r.position + Vector2(d, 0), r.position + Vector2(r.size.x, 0), r.end - Vector2(d, 0), r.position + Vector2(0, r.size.y)])
static func panel(c: CanvasItem, r: Rect2, col: Color, k := 0.22) -> void: c.draw_colored_polygon(slant(r, k), col)
static func frame(c: CanvasItem, r: Rect2, col: Color, w := 2.0, k := 0.22) -> void:
	var p := slant(r, k); p.append(p[0]); c.draw_polyline(p, col, w, true)
const SMALL := 15                          # text that has to be reduced never goes below this
static var spy: Variant = null             # tests: an Array that receives every drawn text with its place
static var side := -1.0                    # tests: side margin of a phone with a notch
static func width(s: String, size: int, f: Font = null) -> float: return (f if f != null else bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
## The largest size up to the wanted one at which the text fits the width.
static func fit(s: String, size: int, w: float, f: Font = null) -> int:
	while size > SMALL and width(s, size, f) > w: size -= 1
	return size
## Text centred on, or starting at, a point. al: 0 left, 1 centre, 2 right. max_w: room for it, 0 = unlimited.
static func text(c: CanvasItem, s: String, at: Vector2, size: int, col: Color, f: Font = null, al := 1, edge := 0, edge_col := INK, max_w := 0.0) -> float:
	var ft := f if f != null else bold; var want := size
	if max_w > 0.0: size = fit(s, size, max_w, ft)
	var w := ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w * 0.5 * al, (ft.get_ascent(size) - ft.get_descent(size)) * 0.5)
	if edge > 0: c.draw_string_outline(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, edge_col)
	c.draw_string(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	if spy != null: spy.append({"c": c, "s": s, "r": Rect2(p.x, p.y - ft.get_ascent(size) * 0.8, w, ft.get_ascent(size) * 0.8), "size": size, "want": want, "max": max_w})
	return w
## Safe rectangle in canvas units (notch, rounded corners).
static func safe(c: CanvasItem) -> Rect2:
	var v := c.get_viewport_rect(); var m := Vector2(18, 14)
	if side >= 0.0: m.x = side
	elif OS.has_feature("mobile") and not OS.has_feature("web"):
		var w := Vector2(DisplayServer.window_get_size()); var s := Rect2(DisplayServer.get_display_safe_area()); var k := v.size / w
		m.x = maxf(m.x, maxf(s.position.x, w.x - s.end.x) * k.x); m.y = maxf(m.y, maxf(s.position.y, w.y - s.end.y) * k.y)
	elif OS.has_feature("web") and v.size.x / v.size.y > 1.9: m.x = 54.0
	return v.grow_individual(-m.x, -m.y, -m.x, -m.y)
