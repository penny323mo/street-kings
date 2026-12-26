class_name GrowthLine
extends Control
## What a character has been given to train with (CR-100): the points to spend now, and how many of all there are have been earned.
var points := 0
var earned := 0
var total := 30
static func of(points_: int, earned_: int, total_: int, w: float) -> GrowthLine: var g := GrowthLine.new(); g.points = points_; g.earned = earned_; g.total = total_; g.size = Vector2(w, 34.0); g.mouse_filter = MOUSE_FILTER_IGNORE; return g
func _draw() -> void:
	var t := Tx.s("chars.points", [points]); var hot := points > 0; var w := Kit.width(t, 20) + 34.0; Kit.panel(self, Rect2(0, 0, w, 32), Kit.GOLD if hot else Color(Kit.INK, 0.94)); Kit.text(self, t, Vector2(w * 0.5, 16), 20, Kit.INK if hot else Kit.MIST)
	var n := "%d/%d" % [earned, total]; var bw := 150.0; var x := w + 14.0; Kit.panel(self, Rect2(x, 11, bw, 10), Color(1, 1, 1, 0.16), 0.4); if earned > 0: Kit.panel(self, Rect2(x, 11, maxf(bw * earned / total, 6.0), 10), Kit.GOLD, 0.4)
	Kit.text(self, n, Vector2(x + bw + 10.0, 16), 20, Kit.MIST, Kit.num, 0); x += bw + 22.0 + Kit.width(n, 20, Kit.num); if earned < total: Kit.text(self, Tx.s("chars.how"), Vector2(x, 16), 18, Color(Kit.MIST, 0.8), Kit.body, 0, 0, Kit.INK, size.x - x)
