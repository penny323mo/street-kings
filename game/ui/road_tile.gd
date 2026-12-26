class_name RoadTile
extends SlantButton
## One stage of the street road (CR-093): who waits there, how many stars he gave, and what is still ahead as a dark shape one wants to know.
var n := 0
var stars := 0
var boss := false
var next := false                          # this is where one goes on
var t := 0.0
func _process(dt: float) -> void:
	super(dt); if next: t += dt; queue_redraw()
func faced() -> bool: return true
func plate() -> float: return minf(size.y * 0.90, size.x * 0.33)
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var cut := size.y * 0.22; var base := Kit.RED if boss else Kit.INK
	Kit.panel(self, Rect2(Vector2(6, 7), size), Color(0, 0, 0, 0.32)); Kit.panel(self, r, Color(base.lerp(Kit.ORANGE, k), 0.96) if not disabled else Color(Color("1c2338"), 0.94))
	seen = portrait(self, Rect2(0, 0, plate(), size.y), face, true, 1.0, disabled)
	var x := plate() + cut + 8.0; var w := size.x - x - cut - 6.0; var pale := 1.0 if not disabled else 0.55
	Kit.text(self, str(n), Vector2(size.x - cut * 0.76 - 10.0, size.y * 0.77), 32, Color(Kit.MIST, 0.30 if disabled else 0.55), Kit.num, 2)
	Kit.text(self, label, Vector2(x, size.y * 0.27), 25, Color(Kit.MIST, pale), null, 0, 0, Kit.INK, size.x - cut * 0.4 - x - 4.0); Kit.text(self, sub, Vector2(x - cut * 0.25, size.y * 0.52), 17, Color(Kit.MIST, pale * 0.9), Kit.body, 0, 0, Kit.INK, w)
	for i in 3:
		var at := Vector2(x - cut * 0.5 + 12.0 + i * 27.0, size.y * 0.79)
		if disabled: Ink.disc(self, at, 4.0, Color(Kit.MIST, 0.22))
		else: Glyph.star(self, at, 13.0, Kit.GOLD if i < stars else Color(0, 0, 0, 0.40))
	if boss: Glyph.draw(self, "crown", Vector2(cut + 17.0, 19.0), 13.0, Color(Kit.GOLD, pale), base)          # in the corner of his picture
	if hot: Kit.frame(self, r, Kit.MIST, 3.0)
	elif next: Kit.frame(self, r, Color(Kit.GOLD, 0.6 + 0.4 * sin(t * 4.0)), 3.0)
	if next: var y := -13.0 + 4.0 * sin(t * 5.0); Ink.tri(self, Vector2(size.x * 0.5 - 13.0, y - 16.0), Vector2(size.x * 0.5 + 13.0, y - 16.0), Vector2(size.x * 0.5, y), Kit.GOLD)
