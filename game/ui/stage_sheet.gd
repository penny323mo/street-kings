class_name StageSheet
extends Control
## Beside the picture of the court (CR-115): how the match is played, and what each of the three stars is given for.
var stage := 0
var won := 0                               # stars he has from this stage already
func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func _draw() -> void:
	var s: Dictionary = Career.STAGES[stage]; var h := (size.y - 56.0) / 3.0; var cut := size.y * PlaceCard.CUT
	Kit.text(self, Tx.s("gap").join([Tx.s("court." + s.court), Tx.s("versus", [s.n])]), Vector2(16.0, 12.0), 22, Kit.GOLD, null, 0, 0, Kit.INK, size.x - (24.0 if won == 0 else 106.0))
	Kit.text(self, Tx.s("gap").join([Tx.s("first_to", [s.target]) if s.target > 0 else Tx.s("road.timed", [s.time]), Tx.s("road.level", [Tx.s("level." + str(s.lv))])]), Vector2(10.0, 38.0), 19, Kit.MIST, Kit.body, 0, 0, Kit.INK, size.x - 20.0)
	for i in 3:
		var y := 56.0 + i * h; var x := -cut * (y + h * 0.5) / size.y + 14.0; var r := Rect2(x, y + 3.0, size.x - x - 6.0, h - 6.0); var pic: String = ["cup", MoreScreens.CHAL_ICON.get(s.goal[0], "guard"), "bars"][i]; var say: String = [Tx.s("road.win"), Career.goal_text(stage), Tx.s("road.clear", [Career.CLEAR_WIN])][i]
		Kit.panel(self, r, Color(Kit.INK, 0.9), 0.2); Glyph.star(self, Vector2(r.position.x + 28.0, r.get_center().y), h * 0.30, Kit.GOLD); Badge.mark(self, pic, Vector2(r.position.x + 66.0, r.get_center().y), h * 0.25, Kit.MIST, Kit.INK); Kit.text(self, say, Vector2(r.position.x + 94.0, r.get_center().y), 20, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 108.0)
	for i in 3: if won > 0: Glyph.star(self, Vector2(size.x - 74.0 + i * 26.0, 12.0), 11.0, Kit.GOLD if i < won else Color(0, 0, 0, 0.45))
