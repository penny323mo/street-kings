class_name ClipPlate
extends Control
## Whose play it is: his face, what it was, his name, and the score after it. One plate for the replays of both sports (CR-129), and a loud one for the moment itself (CR-130). Opponents have no colour, as in the match.
const H := 88.0
var c := {}                                  # {id, name, t: what it was, team, score: [us, them] after it or nothing when the recording does not know, win: it decided the match}
var seen := false
var t := 0.0
static func of(c_: Dictionary) -> ClipPlate:
	var p := ClipPlate.new(); p.c = c_; p.mouse_filter = MOUSE_FILTER_IGNORE; p.size = Vector2(wide(c_), H); return p
static func _text_w(d: Dictionary, z: float) -> float: return maxf(Kit.width(d.t, int(32 * z)), Kit.width(d.name, int(21 * z))) + 34.0 * z
## z: how large, 1 on a page.
static func wide(d: Dictionary, z := 1.0) -> float: return (H * 1.38 + (138.0 if (d.get("score", []) as Array).size() == 2 else 0.0)) * z + _text_w(d, z)
func _process(dt: float) -> void:
	t += dt
	if t < 0.4 or not seen: queue_redraw()
func _draw() -> void: seen = paint(self, Vector2.ZERO, c, 1.0, clampf(t / 0.24, 0.0, 1.0))
## a: how much of it is there. Back comes whether the face was ready.
static func paint(o: CanvasItem, at: Vector2, d: Dictionary, z: float, a: float) -> bool:
	var k := 1.0 - pow(1.0 - a, 3.0); at.x -= 60.0 * (1.0 - k); var h := H * z; var w := wide(d, z); var win: bool = d.get("win", false); var col: Color = Kit.GOLD if win else Kit.TEAM[int(d.team)]; var x := at.x + h * 1.16
	Kit.panel(o, Rect2(at + Vector2(8, 8) * z, Vector2(w, h)), Color(0, 0, 0, 0.35 * k)); Kit.panel(o, Rect2(at, Vector2(w, h)), Color(Kit.INK, 0.95 * k)); Kit.panel(o, Rect2(at.x, at.y + h - 7.0 * z, w - h * 0.18, 7.0 * z), Color(col, k))
	var there := SlantButton.portrait(o, Rect2(at.x + 4.0 * z, at.y, h * 1.02, h - 7.0 * z), d.id, int(d.team) == 1, k)
	Kit.text(o, d.t, Vector2(x + 20.0 * z, at.y + 32.0 * z), int(32 * z), Color(Kit.GOLD if win else Color.WHITE, k), null, 0); Kit.text(o, d.name, Vector2(x + 20.0 * z, at.y + 62.0 * z), int(21 * z), Color(Kit.MIST, k), null, 0)
	var s: Array = d.get("score", [])
	if s.size() == 2: Kit.text(o, "%d – %d" % s, Vector2(x + _text_w(d, z) + 62.0 * z, at.y + h * 0.5 - 4.0 * z), int(44 * z), Color(Color.WHITE, k), Kit.num, 1)
	return there

## In the match, at the moment it happens: the word on the colour of his side, his name on dark below it, his face before both. z, sz: the size of the word and of the name.
static func loud_size(word: String, sub: String, z: int, sz: int, big: bool) -> Vector2:
	var h := z * (1.24 if big else 1.3) + 3.0 + sz * 1.5; return Vector2(h * 0.92 + 5.0 + maxf(Kit.width(word, z) + z * 1.5 + sz * 0.33, Kit.width(sub, sz) + 44.0), h)
static func loud(o: CanvasItem, at: Vector2, id: String, them: bool, word: String, sub: String, col: Color, z: int, sz: int, big: bool, a: float) -> Rect2:
	var all := loud_size(word, sub, z, sz, big); var h := z * (1.24 if big else 1.3); var fw := all.y * 0.92; var x := at.x + fw + 5.0 + sz * 0.33; var w := Kit.width(word, z) + z * 1.5; var r := Rect2(x, at.y, w, h)
	Kit.panel(o, Rect2(r.position + Vector2(5, 5), r.size), Color(Kit.INK, 0.55 * a), 0.3); Kit.panel(o, r, Color(col if big else Kit.INK, 0.96 * a if big else 0.88 * a), 0.3)
	if not big: Kit.panel(o, Rect2(x, at.y + h - 5.0, w * 0.96, 5), Color(col, a), 0.3)
	SlantButton.portrait(o, Rect2(at.x, at.y, fw, all.y), id, them, a); Kit.text(o, word, r.get_center(), z, Color(Color.WHITE, a), null, 1, 10 if big else 0, Color(Kit.INK, a))
	var q := Rect2(x - sz * 0.33, at.y + h + 3.0, Kit.width(sub, sz) + 44.0, sz * 1.5); Kit.panel(o, q, Color(Kit.INK, 0.88 * a), 0.3); Kit.text(o, sub, q.get_center(), sz, Color(Kit.MIST, a)); return Rect2(at, all)
