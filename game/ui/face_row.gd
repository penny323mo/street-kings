class_name FaceRow
extends Control
## Who one meets, or who plays along: their faces, with the names below unless the line above has them (CR-092). Opponents have no colour.
var ids: Array = []
var them := true
var h := 74.0
var named := false
var seen := false
static func of(who: Array, away := true, high := 74.0) -> FaceRow: var c := FaceRow.new(); c.ids = who; c.them = away; c.h = high; c.mouse_filter = MOUSE_FILTER_IGNORE; c.custom_minimum_size = Vector2(who.size() * c.step(), high + 16.0); return c
func step() -> float: return h * (1.24 if named else 1.02) + 10.0
func _process(_dt: float) -> void: if not seen: queue_redraw()
func _draw() -> void:
	seen = true
	for i in ids.size():
		var x := 8.0 + i * step(); if not SlantButton.portrait(self, Rect2(x, 0, h * 1.02, h), ids[i], them): seen = false
		if named: _name(ids[i], x)
func _name(id: String, x: float) -> void: Kit.panel(self, Rect2(x - 8.0, h - 12.0, h * 1.24, 26.0), Color(Kit.INK, 0.94)); Kit.text(self, Roster.title(id), Vector2(x - 8.0 + h * 0.62, h + 1.0), 17, Kit.MIST, null, 1, 0, Kit.INK, h * 1.10)
