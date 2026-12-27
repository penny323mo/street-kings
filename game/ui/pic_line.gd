class_name PicLine
extends Control
## Short rules, each with its picture, one beside the other; what has no room goes to the next line (CR-118).
const H := 38.0
var items: Array = []                      # [picture, words, colour]
var rows := 1
var at: Array[Rect2] = []
static func of(what: Array, w: float) -> PicLine:
	var c := PicLine.new(); c.items = what; c.mouse_filter = MOUSE_FILTER_IGNORE; var p := Vector2.ZERO
	for q: Array in what:
		var need := 60.0 + Kit.width(q[1], 19); if p.x > 0.0 and p.x + need > w: p = Vector2(0, p.y + H + 6.0); c.rows += 1
		c.at.append(Rect2(p, Vector2(minf(need, w), H))); p.x += need + 6.0
	c.size = Vector2(w, c.rows * (H + 6.0) - 6.0); c.custom_minimum_size = c.size; return c
func _draw() -> void:
	for i in items.size(): var r := at[i]; Kit.panel(self, r, Color(Kit.INK, 0.9), 0.2); Badge.mark(self, items[i][0], Vector2(r.position.x + 27.0, r.get_center().y), 11.0, items[i][2], Kit.INK); Kit.text(self, items[i][1], Vector2(r.position.x + 46.0, r.get_center().y), 19, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 56.0)
