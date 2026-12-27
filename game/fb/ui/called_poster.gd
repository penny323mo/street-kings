class_name CalledPoster
extends Control
## Who calls one out (CR-169): the three of a crew in front of their own ground, with their name and how strong they are. Of a match half way: the ground, and the board as it stands when one comes on.
const CUT := 0.06
var id := ""
var place := ""
var who: Array = []
static func of(id_: String, who_: Array, place_: String, sz: Vector2) -> CalledPoster:
	var c := CalledPoster.new(); c.id = id_; c.who = who_; c.place = place_; c.mouse_filter = MOUSE_FILTER_IGNORE; c.custom_minimum_size = sz; c.size = sz; c.set_meta("place", place_)
	if not who_.is_empty():
		var v := TeamView.new(Vector2(sz.x, sz.y - 12.0)); v.show_team(who_, true, true, -1.0); v.position = Vector2(0, 8.0); c.add_child(v); v.size = Vector2(sz.x, sz.y - 12.0)          # their feet end behind the plate
	var top := Control.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; top.size = sz; c.add_child(top); top.draw.connect(c._over.bind(top)); return c
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); Kit.panel(self, Rect2(Vector2(6, 7), size), Color(0, 0, 0, 0.32), CUT); Kit.panel(self, r, Kit.INK, CUT); PlaceCard.picture(self, r, place, 0.62, CUT)
	if not who.is_empty(): PlaceCard.shade(self, r, size.y * 0.7, CUT)
## In front of the men: the name on a plate, and the frame.
func _over(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, size); var d := FbCalled.by_id(id); var slope := size.y * CUT
	if who.is_empty():
		var g: Array = d.start.get("score", [0, 0]); var bw := minf(size.x * 0.74, 440.0); var bh := bw * 0.27; MomentTile.board(c, Rect2((size.x - bw) * 0.5, size.y * 0.42 - bh * 0.5, bw, bh), g[0], g[1], MomentTile.clock(d.time), int(d.start.get("first", -1)))
	var h := 70.0 if not who.is_empty() else 46.0; var foot := Rect2(0.0, size.y - h, size.x - slope + h * CUT, h); Kit.panel(c, foot, Color(Kit.INK, 0.90), CUT); Kit.panel(c, Rect2(foot.position, Vector2(8.0 + h * CUT, h)), Kit.RED if not who.is_empty() else Kit.GOLD, CUT)
	var w := foot.size.x - 44.0; var name_ := Kit.text(c, FbText.s("ca." + id), Vector2(24.0, foot.position.y + (22.0 if not who.is_empty() else 23.0)), 30, Kit.MIST, null, 0, 0, Kit.INK, w * 0.56)
	if who.is_empty(): Kit.text(c, FbText.s("ca.men", [d.home, 3]), Vector2(foot.end.x - 22.0, foot.position.y + 23.0), 24, Kit.GOLD, null, 2)
	else:
		Kit.text(c, FbText.s("lg.level", [Tx.s("level." + str(d.lv))]), Vector2(foot.end.x - 22.0, foot.position.y + 21.0), 21, Kit.GOLD, Kit.body, 2, 0, Kit.INK, w - name_ - 20.0); Kit.text(c, Tx.s("gap").join([Places.title(d.pitch), Career.names(who)]), Vector2(23.0, foot.position.y + 53.0), 18, Color(Kit.MIST, 0.85), Kit.body, 0, 0, Kit.INK, w)
	Kit.frame(c, r, Color(Kit.MIST, 0.7), 3.0, CUT)
