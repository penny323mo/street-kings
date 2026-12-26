class_name StarTrack
extends Control
## The stars collected so far on one line, and what the next ones open: courts above it, balls below (CR-094).
var stars := 0
static func gifts() -> Dictionary:         # stars needed -> {court, ball}
	var o := {}
	for k: String in Career.COURT_NEED: if Career.COURT_NEED[k] > 0: o.get_or_add(Career.COURT_NEED[k], {})["court"] = k
	for b: Dictionary in Career.BALLS: if b.need > 0: o.get_or_add(b.need, {})["ball"] = b
	return o
func _draw() -> void:
	var all := gifts(); var most: int = all.keys().max(); var x0 := 92.0; var w := size.x - x0 - 74.0; var y := size.y * 0.5; var ns := all.keys(); ns.sort(); var room := w / ns.size() - 10.0; var next := -1; var part := 1.0 if stars >= most else 0.0          # the same room for each, however many stars lie between
	for i in ns.size(): if next < 0 and ns[i] > stars: next = ns[i]; var last: int = ns[i - 1] if i > 0 else 0; part = (i + float(stars - last) / (ns[i] - last)) / ns.size()
	Glyph.star(self, Vector2(20, y), 19.0, Kit.GOLD); Kit.text(self, str(stars), Vector2(44, y), 34, Kit.GOLD, Kit.num, 0)
	Ink.box(self, Rect2(x0, y - 6.0, w, 12.0), Color(0.05, 0.06, 0.11, 0.9)); Ink.box(self, Rect2(x0 + 2.0, y - 4.0, w - 4.0, 8.0), Color("3a4258")); if part > 0.0: Ink.box(self, Rect2(x0 + 2.0, y - 4.0, (w - 4.0) * part, 8.0), Kit.GOLD)
	for i in ns.size():
		var n: int = ns[i]; var x := x0 + w * (i + 1) / ns.size(); var ok := stars >= n; var g: Dictionary = all[n]; var pale := 1.0 if ok or n == next else 0.55
		Ink.disc(self, Vector2(x, y), 17.0, Kit.INK); Ink.disc(self, Vector2(x, y), 14.0, Kit.GOLD if ok else (Kit.ORANGE if n == next else Color("3a4258"))); Kit.text(self, str(n), Vector2(x, y), 18, Kit.INK if ok else Kit.MIST, Kit.num)
		if g.has("court"): Kit.text(self, Tx.s("court." + g.court), Vector2(x, y - 33.0), 18, Color(Kit.GOLD if ok else Kit.MIST, pale), Kit.body, 1, 0, Kit.INK, room)
		if g.has("ball"):
			var s := Tx.s("ball." + g.ball.id); var tw := minf(Kit.width(s, 18, Kit.body), room - 34.0); var bx := x - tw * 0.5 - 2.0; Glyph.draw(self, "ball", Vector2(bx - 8.0, y + 34.0), 13.0, Color(Color(g.ball.a), pale), Color(g.ball.b)); Kit.text(self, s, Vector2(bx + 11.0, y + 34.0), 18, Color(Kit.GOLD if ok else Kit.MIST, pale), Kit.body, 0, 0, Kit.INK, room - 34.0)
