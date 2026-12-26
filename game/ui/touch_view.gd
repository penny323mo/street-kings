class_name TouchView
extends Control
## The screen of a phone in small, with the stick and the buttons as they are set now: size, tint and side (CR-098).
const BIG := Vector2(1558.0, 720.0)         # the canvas on a telephone
func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func _draw() -> void:
	var S: Dictionary = SaveGame.data.settings; var k := size.x / BIG.x; var r := Rect2(Vector2.ZERO, size); var foot: bool = SportFlags.football() and SaveGame.data.last.get("sport", "") == "football"; var u := BIG.y / 100.0 * float(S.touch_size) * k; var a: float = S.touch_alpha
	var id: String = "fb_" + FbStage.PITCHES.keys()[0] if foot else str(SaveGame.data.last.court); PlaceCard.picture(self, r, id, 1.0, 0.0)
	var e := size - Vector2(18, 14) * k; var side := func(p: Vector2) -> Vector2: return Vector2(size.x - p.x, p.y) if S.flip else p
	var o: Vector2 = side.call(Vector2(18.0 * k + 17.0 * u, size.y - 22.0 * u)); Ink.disc(self, o, 9.5 * u, Color(Kit.INK, a * 0.5)); Ink.ring(self, o, 9.5 * u, maxf(0.4 * u, 1.0), Color(Kit.MIST, a)); Ink.disc(self, o, 4.6 * u, Color(Kit.MIST, minf(a * 1.1, 1.0)))
	for q: Array in [["shoot", 11.5, 16.0, 10.5, Kit.ORANGE], ["pass", 29.6, 11.0, 8.0, Kit.TEAL], ["skill", 27.0, 30.0, 8.0, TouchControls.LOW], ["sprint", 9.5, 37.0, 7.6, TouchControls.LOW]]:
		var at: Vector2 = side.call(e - Vector2(q[1], q[2]) * u); var w: float = q[3] * u; var col: Color = q[4]; var t := a / 0.55
		Ink.disc(self, at, w, Color(Kit.INK, minf(1.0, 0.52 * t))); Ink.disc(self, at, w * 0.90, Color(col.lerp(Kit.INK, 0.42), minf(1.0, 0.48 * t))); Ink.ring(self, at, w, maxf(0.45 * u, 1.0), Color(Kit.MIST, minf(1.0, 0.85 * t)))
		TouchGlyph.draw(self, q[0], at, w * 0.55, Color(Kit.MIST, minf(1.0, t)), col.lerp(Kit.INK, 0.42), foot)
	Kit.frame(self, r, Color(Kit.MIST, 0.6), 3.0, 0.0)
