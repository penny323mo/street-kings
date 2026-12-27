class_name TopPlate
extends Control
## The most a man has done in one match (CR-139): after a match what is new, on his own page what he has.
var head := ""
var said := ""
var fresh := false
var room := 0.0
static func word(k: String) -> String: return Tx.s("top." + k)
## Beside the score: a crown, "personal best" and what it was before. As many of them as there is room for, the first ones first.
static func news(list: Array, room_: float) -> TopPlate:
	var p := TopPlate.new(); p.fresh = true; p.head = Tx.s("top.new"); var hw := p.head_w(); var parts := []
	for q: Array in list:
		var more: Array = parts + [Tx.s("top.was", [word(q[0]), q[1], q[2]])]
		if parts.size() > 0 and hw + Kit.width(Tx.s("gap").join(more), 21) + 40.0 > room_: break
		parts = more
	p.said = Tx.s("gap").join(parts); p.size = Vector2(minf(hw + Kit.width(p.said, 21) + 40.0, room_), 34.0); return p
## On his page: the numbers of his best matches.
static func best(id: String, foot: bool, w: float) -> TopPlate:
	var b := Tops.best(id, foot); if b.is_empty(): return null
	var p := TopPlate.new(); p.head = Tx.s("top.best"); p.said = Tx.s("gap").join(b.map(func(q: Array) -> String: return "%s %d" % [word(q[0]), q[1]])); p.size = Vector2(w, 62.0); return p
func head_w() -> float: return Kit.width(head, 20) + 62.0
func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func _draw() -> void:
	var w := size.x; var h := size.y
	if fresh:
		var hw := head_w(); Kit.panel(self, Rect2(0, 0, w, h), Color(Kit.INK, 0.92), 0.3); Kit.panel(self, Rect2(0, 0, hw, h), Kit.GOLD, 0.3); Badge.mark(self, "crown", Vector2(28, h * 0.5), 11.0, Kit.INK, Kit.GOLD)
		Kit.text(self, head, Vector2(46, h * 0.5), 20, Kit.INK, null, 0); Kit.text(self, said, Vector2(hw + 10.0, h * 0.5), 21, Color.WHITE, null, 0, 0, Kit.INK, w - hw - 26.0); return
	Kit.panel(self, Rect2(0, 0, w, h), Color(Kit.INK, 0.86), 0.2); Badge.mark(self, "crown", Vector2(32, h * 0.5), 14.0, Kit.GOLD, Kit.INK)
	Kit.text(self, head, Vector2(58, 18), 17, Kit.GOLD, null, 0); Kit.text(self, said, Vector2(58, 42), 21, Color.WHITE, null, 0, 0, Kit.INK, w - 78.0)
## It drops in after the score has been read.
func pop(wait: float) -> void:
	pivot_offset = Vector2(0, size.y * 0.5); modulate.a = 0.0; scale = Vector2(1.25, 1.25); var t := create_tween(); t.tween_interval(wait); t.tween_property(self, "modulate:a", 1.0, 0.08); t.parallel().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
