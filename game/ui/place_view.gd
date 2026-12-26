class_name PlaceView
extends Control
## The picture of a court where it is only told, not chosen (CR-096).
var id := "macau"
static func of(what: String, sz: Vector2) -> PlaceView: var v := PlaceView.new(); v.id = what; v.custom_minimum_size = sz; v.size = sz; v.mouse_filter = MOUSE_FILTER_IGNORE; return v
func _draw() -> void: var r := Rect2(Vector2.ZERO, size); PlaceCard.picture(self, r, id); Kit.frame(self, r, Color(Kit.MIST, 0.55), 2.0, PlaceCard.CUT)
