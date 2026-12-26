class_name PlaceStrip
extends Control
## The grounds of the free roam as pictures: where one can go, what is still shut, where the crown has been won (CR-112). To be looked at, not pressed: the map is where one chooses.
const COLS := 4
const GAP := 12.0
var d := {}                                 # the journey shown (Journey)
static func places() -> Array: return Places.ids().filter(func(i: String) -> bool: return not Places.ready(i).is_empty())
## The picture of a place: its basketball court, or its pitch where only football is played.
static func shot(id: String) -> String: return Places.ground(id, "basketball") if Places.built(id, "basketball") else "fb_" + Places.ground(id, "football")
func cell(i: int) -> Rect2:
	var rows := ceili(places().size() / float(COLS)); var s := Vector2((size.x - GAP * (COLS - 1)) / COLS, (size.y - GAP * (rows - 1)) / rows)
	return Rect2(Vector2(i % COLS, i / COLS) * (s + Vector2(GAP, GAP)), s)
func _draw() -> void:
	var ids := places()
	for i in ids.size():
		var r := cell(i); var id: String = ids[i]; var open := Journey.is_open(d, id); var k := PlaceCard.CUT; var slope := r.size.y * k; var won := Places.ready(id).filter(func(s: String) -> bool: return Journey.is_king(d, id, s)).size()
		Kit.panel(self, r, Kit.INK, k); PlaceCard.picture(self, r, shot(id), 1.0 if open else 0.3); PlaceCard.shade(self, r, 46.0)
		if not open: Wx.icon(self, "lock", r.get_center() - Vector2(0, 10), 17.0, 0.9)
		for q in won: Wx.icon(self, "crown", Vector2(r.end.x - 22.0 - q * 32.0, r.position.y + 20.0), 15.0)
		Kit.text(self, Places.title(id), Vector2(r.position.x + 12.0, r.end.y - 17.0), 19, Kit.MIST if open else Color(Kit.MIST, 0.62), null, 0, 3, Kit.INK, r.size.x - slope - 24.0)
		Kit.frame(self, r, Kit.ORANGE if open else Color(Kit.MIST, 0.28), 2.5 if open else 1.5, k)
