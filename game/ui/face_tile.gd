class_name FaceTile
extends SlantButton
## Somebody to choose by the face, with the name at the foot (CR-168). A star in the corner: beaten before.
var star := false
var named := true                          # false: only the face; the page says elsewhere who it is
func faced() -> bool: return true
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var d := size.y * 0.22; var tone := Kit.RED if them else Kit.TEAL
	Kit.panel(self, Rect2(Vector2(4, 4), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, tone if on else Color(Kit.INK, 0.94)); seen = portrait(self, Rect2(0, 0, size.x - d, size.y), face, them, 1.0 if on else 0.86)
	if named: _foot(tone, d)
	if star: Ink.disc(self, Vector2(size.x - 17.0, 15.0), 12.5, Color(Kit.INK, 0.85)); Glyph.star(self, Vector2(size.x - 17.0, 15.0), 9.0, Kit.GOLD)
	if on: Kit.frame(self, r.grow(-1.0), Kit.GOLD, 3.0)
	if hot: Kit.frame(self, r, Kit.ORANGE, 4.0)
func _foot(tone: Color, d: float) -> void:
	var foot := Rect2(0, size.y - 25.0, size.x - d + 5.5, 25.0); Kit.panel(self, foot, tone if on else Color(Kit.INK, 0.92)); Kit.text(self, label, foot.get_center(), 18, Color(Kit.MIST, 1.0 if on else 0.85), null, 1, 0, Kit.INK, foot.size.x - 14.0)
