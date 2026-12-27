class_name DistrictCard
extends SlantButton
## One district of the league as a tall picture of its pitch (CR-166): the four of them side by side are the way from the first to the last.
const CUT := 0.09
const FOOT := 96.0                           # how much of the picture is dark at the foot, for the words
var n := 1
var stars := 0
var level := ""
var shut := ""                               # what opens it, when it is not open yet
var last := false                            # nothing comes after it
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var d := size.y * CUT; var w := size.x - d - 32.0; var name_ := lines(label, w, 19); var two := name_.size() > 1; var foot := FOOT + (24.0 if disabled else 0.0); var pale := 0.62 if disabled else 1.0
	Kit.panel(self, Rect2(Vector2(6, 7), size), Color(0, 0, 0, 0.32), CUT); Kit.panel(self, r, Kit.INK, CUT); PlaceCard.picture(self, r, place, 0.34 if disabled else 1.0, CUT); PlaceCard.shade(self, r, foot + (64.0 if two else 40.0), CUT); seen = true
	Kit.panel(self, Rect2(d + 2.0, 0, 50, 42), Kit.TEAL if on else Color(Kit.INK, 0.88), 0.18); Kit.text(self, str(n), Vector2(d + 27.0, 21), 27, Color(Kit.MIST, pale), Kit.num)
	if disabled: _lock(Vector2(size.x * 0.5 + d * 0.3, (size.y - foot - (24.0 if two else 0.0)) * 0.5 + 12.0))
	var x := 20.0; var y := size.y - foot + 14.0          # a long name takes two lines instead of small letters
	for i in name_.size(): Kit.text(self, name_[i], Vector2(x + d * (0.24 + 0.09 * (name_.size() - 1 - i)), y - 25.0 * (name_.size() - 1 - i)), 22 if two else fsize, Color(Kit.MIST, pale), null, 0, 4, Kit.INK, w)
	Kit.text(self, level, Vector2(x + d * 0.16, y + 31.0), 19, Color(Kit.GOLD, pale), Kit.body, 0, 3, Kit.INK, w)
	if disabled:
		var words := lines(shut, w, 18, Kit.body); for i in words.size(): Kit.text(self, words[i], Vector2(x + d * 0.10, y + 58.0 + i * 23.0), 18, Kit.MIST, Kit.body, 0, 3, Kit.INK, w)
	else: for i in 3: Glyph.star(self, Vector2(x + 14.0 + i * 31.0, y + 62.0), 14.0, Kit.GOLD if i < stars else Color(Kit.MIST, 0.30))
	Kit.frame(self, r, Kit.MIST if hot else Kit.TEAL if on else Color(Kit.MIST, 0.30), 5.0 if on or hot else 2.0, CUT)
	if not last: Ink.tri(self, Vector2(size.x - 7.0, size.y * 0.5 - 15.0), Vector2(size.x + 13.0, size.y * 0.5), Vector2(size.x - 7.0, size.y * 0.5 + 15.0), Kit.MIST if on else Color(Kit.MIST, 0.55))          # on to the next one
func _lock(o: Vector2) -> void:
	Ink.disc(self, o, 34.0, Color(Kit.INK, 0.80)); Ink.ring(self, o + Vector2(0, -7), 9.0, 4.5, Kit.MIST, PI, TAU); Ink.box(self, Rect2(o + Vector2(-13, -6), Vector2(26, 20)), Kit.MIST); Ink.disc(self, o + Vector2(0, 3), 3.6, Kit.INK)
## In one line, or in two when it is too long for one: at a space, or anywhere in Chinese.
static func lines(s: String, w: float, sz: int, f: Font = null) -> Array[String]:
	if s == "": return []
	if Kit.width(s, sz, f) <= w: return [s]
	var best := s.length() / 2; var far := 999
	for i in range(1, s.length()):
		var here := s[i] == " " or s.unicode_at(i) > 0x2e80
		if here and absi(i - s.length() / 2) < far: far = absi(i - s.length() / 2); best = i
	return [s.left(best).strip_edges(), s.substr(best).strip_edges()]
