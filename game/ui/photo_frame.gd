class_name PhotoFrame
extends Control
## What stands on the photo of one's own side (CR-136): the name of the game and who is on it on the left, where and when on the right, and how the match ended. It is there while one looks for the picture, and comes out the same.
const EDGE := 14.0
var names := ""
var place := ""
var day := ""
var score := ""                             # "" when there was no match
var flash := 0.0
static func of(names_: Array, place_: String, score_: Array) -> PhotoFrame:
	var f := PhotoFrame.new(); f.mouse_filter = MOUSE_FILTER_IGNORE; f.names = Tx.s("gap").join(names_); f.place = place_; var d := Time.get_date_dict_from_system(); f.day = "%04d.%02d.%02d" % [d.year, d.month, d.day]; f.score = "" if score_.size() < 2 else "%d – %d" % score_; return f
func shot() -> void: flash = 1.0
func _process(dt: float) -> void: if flash > 0.0: flash = maxf(flash - dt / 0.35, 0.0); queue_redraw()
func _draw() -> void:
	var s := size; var L := s.x * 0.5; var sf := Kit.safe(self); var xl := maxf(EDGE + 22.0, sf.position.x + 8.0); var xr := minf(s.x - EDGE - 20.0, sf.end.x - 8.0)          # words keep clear of the corners of a phone
	var low := s.y - EDGE; var ink := Kit.INK
	for r: Rect2 in [Rect2(0, 0, s.x, EDGE), Rect2(0, low, s.x, EDGE), Rect2(0, 0, EDGE, s.y), Rect2(s.x - EDGE, 0, EDGE, s.y)]: Ink.box(self, r, Color("fff6e4"))
	# left: a band of ink with the name of the game, a line in the colour of the side, and who is on it
	var w1 := Kit.width("STREET ", 58, Kit.num); var w2 := Kit.width("KINGS", 58, Kit.num); var nw := Kit.width(names, 22); var bw := minf(maxf(w1 + w2, nw) + xl + 56.0, L - 20.0)
	Kit.panel(self, Rect2(EDGE - 40.0, low - 116.0, bw + 14.0, 116.0), Kit.ORANGE, 0.3); Kit.panel(self, Rect2(EDGE - 40.0, low - 116.0, bw, 116.0), ink, 0.3); Ink.box(self, Rect2(0, low - 116.0, EDGE, 116.0), Color("fff6e4"))
	Kit.text(self, "STREET", Vector2(xl, low - 72.0), 58, Kit.MIST, Kit.num, 0); Kit.text(self, "KINGS", Vector2(xl + w1, low - 72.0), 58, Kit.ORANGE, Kit.num, 0); Kit.text(self, names, Vector2(xl + 1.0, low - 24.0), 22, Kit.GOLD, null, 0, 0, ink, bw - xl - 56.0)
	# right: where, when, and the score on a plate of its own
	var pw := maxf(Kit.width(place, 32), Kit.width(day, 24, Kit.num)) + 46.0; var x := xr - pw; Kit.panel(self, Rect2(x, low - 88.0, s.x - x + 20.0, 88.0), Color(ink, 0.94), 0.3); Ink.box(self, Rect2(s.x - EDGE, low - 88.0, EDGE, 88.0), Color("fff6e4"))
	Kit.text(self, place, Vector2(xr, low - 56.0), 32, Color.WHITE, null, 2); Kit.text(self, day, Vector2(xr, low - 22.0), 24, Kit.GOLD, Kit.num, 2)
	if score != "": var sw := Kit.width(score, 40, Kit.num) + 52.0; var q := Rect2(x - sw + 14.0, low - 62.0, sw, 62.0); Kit.panel(self, q, Kit.GOLD, 0.3); Kit.text(self, score, q.get_center(), 40, ink, Kit.num)
	if flash > 0.0: Ink.box(self, Rect2(Vector2.ZERO, s), Color(1, 1, 1, flash * flash))
