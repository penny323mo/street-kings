class_name MomentBoard
extends DrillTile
## The situation of 絕殺時刻 as a coach draws it (CR-118): who has the ball, who stands before whom, where it has to go. Half a court, the ring at the right.
var theirs := false                        # they have the ball
static func of_moment(first_: int, sz: Vector2) -> MomentBoard:
	var b := MomentBoard.new(); b.theirs = first_ == 1; b.disabled = true; b.focus_mode = FOCUS_NONE; b.mouse_filter = MOUSE_FILTER_IGNORE; b.custom_minimum_size = sz; b.size = sz; return b
func _draw() -> void: Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28), SLOPE); board(Rect2(Vector2.ZERO, size)); Kit.frame(self, Rect2(Vector2.ZERO, size), Color(Kit.MIST, 0.55), 2.0, SLOPE)
func board(r: Rect2) -> void:
	var line := Color(1, 1, 1, 0.55); Kit.panel(self, r, Color("2f5d9e"), SLOPE); var key := PackedVector2Array([_at(r, [0.66, 0.32]), _at(r, [0.985, 0.32]), _at(r, [0.985, 0.68]), _at(r, [0.66, 0.68])]); Ink.plate(self, key, Color("b5503a"))
	for i in 4: _stroke(key[i], key[(i + 1) % 4], 2.5, line)
	var last := _at(r, [0.985, 0.07])
	for i in 25: var a := PI / 2.0 + PI * i / 24.0; var p := _at(r, [0.89 + cos(a) * 0.50, 0.5 - sin(a) * 0.43]); _stroke(last, p, 2.5, line); last = p
	_stroke(last, _at(r, [0.985, 0.93]), 2.5, line); var ring := _at(r, [0.925, 0.5]); _stroke(_at(r, [0.962, 0.40]), _at(r, [0.962, 0.60]), 5.0, Color.WHITE); Ink.ring(self, ring, 9.0, 3.0, Kit.ORANGE)
	var out: Array = [[0.20, 0.50], [0.50, 0.13], [0.50, 0.87]]; var into: Array = [[0.36, 0.52], [0.63, 0.23], [0.63, 0.77]]; var mine: Array = into if theirs else out; var foes: Array = out if theirs else into; var k := size.y / 170.0
	if theirs: _stroke(_at(r, [0.43, 0.30]), _at(r, [0.43, 0.72]), 4.0 * k, Color(ME, 0.9)); _way(r, [[0.25, 0.44], [0.31, 0.33], [0.38, 0.28]], Kit.TEAM[1])
	else: _way(r, [[0.25, 0.44], [0.36, 0.33], [0.52, 0.36], [0.62, 0.45]], ME); _dash(_at(r, [0.68, 0.47]), _at(r, [0.87, 0.495]))
	for i in range(1, 3): _big(_at(r, mine[i]), Kit.TEAM[0], Color.WHITE, k); _big(_at(r, foes[i]), Color("5d6270"), Kit.TEAM[1], k)
	_big(_at(r, foes[0]), Color("5d6270"), Kit.TEAM[1], k); _big(_at(r, mine[0]), Kit.TEAM[0], ME, k); Glyph.draw(self, "ball", _at(r, out[0]) + Vector2(4, 19) * k, 8.0 * k, Color("f08a3c"), Kit.INK)
func _way(r: Rect2, q: Array, c: Color) -> void:
	for i in q.size() - 1: _stroke(_at(r, q[i]), _at(r, q[i + 1]), 3.5, c)
	_tip(_at(r, q[-2]), _at(r, q[-1]), c)
func _big(at: Vector2, c: Color, rim: Color, k: float) -> void: Ink.disc(self, at, 13.0 * k, rim); Ink.disc(self, at, 10.0 * k, c)
