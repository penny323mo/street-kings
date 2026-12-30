class_name DrillTile
extends SlantButton
## An exercise as a trainer draws it (CR-106): me, the others, where one runs and where the ball goes; beside it what counts and what each star asks for.
const SLOPE := 0.10
const BOARD := 146.0
const ME := Color("ffd54a")
## Places as shares of the board, the goal at the right. me, mates, foes: men; run: a way on foot; ball: ways of the ball, broken lines.
const PLANS := {
	"basic": {"hoop": true, "me": [0.22, 0.56], "run": [[0.28, 0.55], [0.46, 0.52]], "ball": [[[0.54, 0.51], [0.80, 0.50]]]},
	"board": {"hoop": true, "me": [0.50, 0.76], "foes": [[0.26, 0.24], [0.62, 0.30]], "run": [[0.56, 0.71], [0.68, 0.58]], "ball": [[[0.32, 0.27], [0.82, 0.48]]], "at": [0.75, 0.52]},
	"block": {"hoop": true, "me": [0.50, 0.51], "foes": [[0.26, 0.53]], "run": [[0.44, 0.51], [0.36, 0.52]], "at": [0.28, 0.40]},
	"stop": {"hoop": true, "me": [0.52, 0.50], "foes": [[0.18, 0.48]], "run": [[0.24, 0.48], [0.42, 0.49]], "at": [0.24, 0.58], "wall": true},
	"finish": {"me": [0.40, 0.52], "spots": [[0.34, 0.18], [0.30, 0.84], [0.56, 0.24]], "ball": [[[0.46, 0.52], [0.93, 0.44]]]},
	"attack": {"me": [0.14, 0.58], "foes": [[0.44, 0.52]], "run": [[0.20, 0.60], [0.34, 0.80], [0.52, 0.82], [0.64, 0.64]], "ball": [[[0.68, 0.60], [0.93, 0.48]]]},
	"defend": {"me": [0.62, 0.52], "foes": [[0.24, 0.44]], "run": [[0.31, 0.45], [0.50, 0.49]], "at": [0.31, 0.54], "wall": true},
	"keep": {"me": [0.24, 0.76], "mates": [[0.42, 0.16], [0.80, 0.66]], "foes": [[0.40, 0.52], [0.60, 0.46]], "ball": [[[0.26, 0.68], [0.39, 0.25]], [[0.48, 0.20], [0.77, 0.57]], [[0.73, 0.70], [0.32, 0.78]]], "whole": true}}
var plan := "finish"
var about := ""
var stars := 0
var need: Array = []
var best := ""
static func of(id: String, name_: String, about_: String, stars_: int, need_: Array, best_: String, cb: Callable) -> DrillTile:
	var b := DrillTile.new(); b.plan = id; b.label = name_; b.about = about_; b.stars = stars_; b.need = need_; b.best = best_; b.fsize = 25; b.pressed.connect(cb); return b
## Lines no wider than w: between words, or between signs where there are no words; a number stays with what it counts, a mark with what it ends.
static var NUMBER := RegEx.create_from_string("(?:[0-9]+ ?.|.)[，。、]?")
static func broken(s: String, sz: int, w: float) -> PackedStringArray:
	var each := s.replace("。", "。\n").replace(". ", ".\n").split("\n", false)          # a line for each sentence, if every one of them fits into one (CR-196)
	return each if Array(each).all(func(q: String) -> bool: return Kit.width(q, sz, Kit.body) <= w) else _broken(s, sz, w)
static func _broken(s: String, sz: int, w: float) -> PackedStringArray:
	var out := PackedStringArray(); var now := ""; var parts := s.split(" ") if Tx.en() else PackedStringArray(NUMBER.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string()))
	for p in parts:
		var more := p if now == "" else now + (" " if Tx.en() else "") + p
		if Kit.width(more, sz, Kit.body) > w and now != "": out.append(now); now = p
		else: now = more
	if now != "": out.append(now)
	return out
## The board, the words and the lines between them for this size of tile (CR-175).
func board_w() -> float: return maxf(BOARD, minf(size.x * 0.36, size.y * 0.85))
func big() -> bool: return size.y >= 215.0 and size.x >= 440.0
func say() -> int: return 20 if big() else 17
func text_w() -> float: return size.x - board_w() - 58.0
## The words have their room, and the stars do not run into the best result.
func fits() -> bool:
	var used := 0.0; for n: int in need: used += 28.0 + Kit.width(str(n), say() + 1, Kit.num)
	return broken(about, say(), text_w()).size() <= 4 and Kit.width(label, fsize) <= text_w() and used + Kit.width(best, say() - 1, Kit.body) <= size.x - 27.0 - board_w() - 42.0
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var bw := board_w(); var x := bw + 42.0; var w := text_w(); var sz := say()
	Kit.panel(self, Rect2(Vector2(5, 5), size), Color(0, 0, 0, 0.28), SLOPE); Kit.panel(self, r, Color(Kit.INK.lerp(Kit.ORANGE, 1.0 if hot else 0.0), 0.94), SLOPE); if hot: Kit.frame(self, r, Kit.MIST, 3.0, SLOPE)
	board(Rect2(22, 12, bw, size.y - 24.0)); Kit.text(self, label, Vector2(x, 28 if sz < 20 else 34), fsize if sz < 20 else fsize + 4, Kit.MIST, null, 0, 0, Kit.INK, w); var y := 56.0 if sz < 20 else 70.0
	for l in broken(about, sz, w): Kit.text(self, l, Vector2(x, y), sz, Color(Kit.MIST, 0.85), Kit.body, 0, 0, Kit.INK, w); y += sz + 5.0
	y = size.y - 24.0; var gone := x
	for i in need.size(): Glyph.star(self, Vector2(gone + 9.0, y), 9.5, (Kit.MIST if hot else Kit.GOLD) if i < stars else Kit.INK.lerp(Kit.MIST, 0.32)); gone += 21.0 + Kit.text(self, str(need[i]), Vector2(gone + 21.0, y), sz + 1, Kit.MIST if i < stars or hot else Kit.GREY, Kit.num, 0) + 7.0
	Kit.text(self, best, Vector2(size.x - 27.0, y), sz - 1, Kit.GOLD if best != "" and not hot else Kit.MIST, Kit.body, 2)
func board(r: Rect2) -> void:
	var p: Dictionary = PLANS[plan]; var line := Color(1, 1, 1, 0.5); Kit.panel(self, r, Color("2b6e4c") if not p.get("hoop", false) else Color("2f5f9e"), SLOPE)
	if p.get("hoop", false):          # a basketball court: the arc, the lane, the board and the ring
		var arc: Array = range(13).map(func(i: int) -> Vector2: var g := -PI * 0.5 + PI * i / 12.0; return _at(r, [0.86 - cos(g) * 0.55, 0.5 + sin(g) * 0.42]))
		for i in 12: _stroke(arc[i], arc[i + 1], 2.0, line)
		for y in [0.34, 0.66]: _stroke(_at(r, [0.58, y]), _at(r, [0.985, y]), 2.0, line)
		_stroke(_at(r, [0.58, 0.34]), _at(r, [0.58, 0.66]), 2.0, line); _stroke(_at(r, [0.93, 0.40]), _at(r, [0.93, 0.60]), 4.0, Color.WHITE); Ink.ring(self, _at(r, [0.875, 0.5]), 6.0 * r.size.x / BOARD, 2.5, Kit.ORANGE)
	elif p.get("whole", false): Ink.ring(self, _at(r, [0.5, 0.5]), r.size.y * 0.24, 2.0, line); _stroke(_at(r, [0.5, 0.03]), _at(r, [0.5, 0.97]), 2.0, line)
	else:
		_stroke(_at(r, [0.76, 0.16]), _at(r, [0.76, 0.84]), 2.0, line); for y in [0.16, 0.84]: _stroke(_at(r, [0.76, y]), _at(r, [0.985, y]), 2.0, line)
		_stroke(_at(r, [0.965, 0.32]), _at(r, [0.965, 0.68]), 5.0, Color.WHITE)
	for s: Array in p.get("spots", []): Ink.ring(self, _at(r, s), 8.0 * r.size.x / BOARD, 2.0, Color(ME, 0.75))
	var run: Array = p.get("run", []); var c := Kit.TEAM[1] if p.get("wall", false) else ME
	for i in run.size() - 1: _stroke(_at(r, run[i]), _at(r, run[i + 1]), 3.0, c)
	if run.size() > 1: _tip(_at(r, run[-2]), _at(r, run[-1]), c)
	for b: Array in p.get("ball", []): _dash(_at(r, b[0]), _at(r, b[1])); _tip(_at(r, b[0]), _at(r, b[1]), Color.WHITE)
	if p.get("wall", false): _stroke(_at(r, [0.55, 0.22]), _at(r, [0.55, 0.82]), 4.0, Color(ME, 0.9))
	for m: Array in p.get("mates", []): _man(_at(r, m), Kit.TEAM[0], Color.WHITE, r.size.x / BOARD)
	for m: Array in p.get("foes", []): _man(_at(r, m), Color("5d6270"), Kit.TEAM[1], r.size.x / BOARD)
	_man(_at(r, p.me), Kit.TEAM[0], ME, r.size.x / BOARD); Ink.disc(self, _at(r, p.at) if p.has("at") else _at(r, p.me) + Vector2(11, 6) * r.size.x / BOARD, 4.5 * r.size.x / BOARD, Color.WHITE)
## A place on the leaning board: 0 and 1 are its edges at that height.
func _at(r: Rect2, q: Array) -> Vector2: var d := r.size.y * SLOPE; return r.position + Vector2(d * (1.0 - q[1]) + (r.size.x - d) * q[0], r.size.y * q[1])
func _man(at: Vector2, c: Color, rim: Color, k: float) -> void: Ink.disc(self, at, 10.5 * k, rim); Ink.disc(self, at, 8.0 * k, c)
func _stroke(a: Vector2, b: Vector2, w: float, c: Color) -> void: var n := (b - a).normalized().orthogonal() * w * 0.5; Ink.plate(self, PackedVector2Array([a + n, b + n, b - n, a - n]), c)
func _dash(a: Vector2, b: Vector2) -> void:
	var n := maxi(int(a.distance_to(b) / 9.0), 1); for i in n: _stroke(a.lerp(b, float(i) / n), a.lerp(b, (i + 0.55) / n), 2.5, Color.WHITE)
func _tip(a: Vector2, b: Vector2, c: Color) -> void: var d := (b - a).normalized(); var n := d.orthogonal() * 5.5; Ink.tri(self, b + d * 5.0, b - d * 5.0 + n, b - d * 5.0 - n, c)
