class_name DrillSheet
extends DrillTile
## After an exercise (CR-116): its drawing, a line that fills up to what one did with a star where each is given, and what it brought.
var n := 0
var gain := ""
var t := 0.0
static func after(id: String, n_: int, need_: Array, best_: String, gain_: String, sz: Vector2) -> DrillSheet:
	var b := DrillSheet.new(); b.plan = id; b.n = n_; b.need = need_; b.best = best_; b.gain = gain_; b.disabled = true; b.focus_mode = FOCUS_NONE; b.mouse_filter = MOUSE_FILTER_IGNORE; b.custom_minimum_size = sz; b.size = sz; return b
func _process(dt: float) -> void: if t < 1.2: t += dt; queue_redraw()
func _draw() -> void:
	var h := 214.0; var bw := h * 0.86; Kit.panel(self, Rect2(Vector2(5, 5), Vector2(size.x, h)), Color(0, 0, 0, 0.28), SLOPE); Kit.panel(self, Rect2(0, 0, size.x, h), Color(Kit.INK, 0.94), SLOPE); board(Rect2(18, 12, bw, h - 24.0))
	var x := bw + 70.0; var w := size.x - x - 70.0; var top: float = need[-1]; var y := 96.0; var done := minf(float(n), top) / top * smoothstep(0.0, 1.0, clampf((t - 0.15) / 0.8, 0.0, 1.0)); Kit.text(self, best, Vector2(x - 6.0, 34.0), 21, Kit.GOLD, Kit.body, 0, 0, Kit.INK, w)
	Kit.panel(self, Rect2(x, y - 9.0, w, 18.0), Color(Kit.MIST, 0.16), 0.3); if done > 0.0: Kit.panel(self, Rect2(x, y - 9.0, maxf(w * done, 12.0), 18.0), Kit.TEAL, 0.3)
	for i in need.size():
		var at := Vector2(x + w * need[i] / top, y); var got: bool = done >= need[i] / top - 0.001; Ink.disc(self, at, 27.0, Kit.INK); Glyph.star(self, at, 25.0 + (5.0 * maxf(0.0, 1.0 - absf(done - need[i] / top) * 9.0) if got and t < 1.2 else 0.0), Kit.GOLD if got else Color("4a5268")); Kit.text(self, str(need[i]), at + Vector2(0, 48.0), 27, Kit.MIST if got else Kit.GREY, Kit.num, 1)
	if gain != "": Kit.panel(self, Rect2(0, h + 18.0, size.x, 50.0), Color(Kit.TEAL, 0.9), 0.2); Glyph.draw(self, "up", Vector2(40.0, h + 43.0), 14.0, Color.WHITE, Kit.TEAL); Kit.text(self, gain, Vector2(66.0, h + 43.0), 21, Color.WHITE, null, 0, 0, Kit.INK, size.x - 90.0)
