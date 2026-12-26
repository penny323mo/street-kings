class_name TipLine
extends Control
## One lesson on a line of its own, with the picture of its button: something to read while one waits (CR-117).
var tip: Dictionary = {}
var say := ""
var foot := false
static func of(what: Dictionary, words: String, foot_: bool, w: float) -> TipLine: var c := TipLine.new(); c.tip = what; c.say = words; c.foot = foot_; c.size = Vector2(w, 50.0); c.mouse_filter = MOUSE_FILTER_IGNORE; return c
func _draw() -> void:
	var back := Kit.TEAL.darkened(0.18); Kit.panel(self, Rect2(Vector2.ZERO, size), Color(Kit.INK, 0.94)); Kit.panel(self, Rect2(0, 0, 70, size.y), back)
	Badge.mark(self, "star" if tip.icon == "ult" else tip.icon, Vector2(35, size.y / 2.0), 15.0, Color.WHITE, back, foot); Kit.text(self, say, Vector2(86, size.y / 2.0), 22, Kit.MIST, Kit.body, 0, 0, Kit.INK, size.x - 106.0)
