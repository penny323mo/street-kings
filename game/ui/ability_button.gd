class_name AbilityButton
extends SlantButton
## One ability of a character (CR-100): how good it is, what has been trained, how far it can still go, and a + while there is a point to spend.
var value := 0
var grown := 0
var most := 99                              # as far as training can take it
var can := false                           # there is a point for it
var fresh := 0.0                           # 1 when it has just been trained, down to 0
static func of(name_: String, value_: int, grown_: int, points: int, cb: Callable) -> AbilityButton:
	var b := AbilityButton.new(); b.value = value_; b.grown = grown_; b.most = mini(99, value_ - grown_ + Career.GROW_MAX); b.can = points > 0 and value_ < b.most; b.label = "%s %d" % [name_, value_]; b.sub = name_; b.fsize = 20; b.pressed.connect(cb); return b
func _process(dt: float) -> void:
	super(dt)
	if fresh > 0.0: fresh = maxf(fresh - dt * 1.6, 0.0); queue_redraw()
func _draw() -> void:
	var k := clampf(size.y / 58.0, 1.0, 1.35); var r := Rect2(Vector2.ZERO, size); var cut := size.y * 0.22; var plus := 40.0 if can else 0.0; var x0 := minf(cut, 17.6) + 10.0; var x1 := size.x - minf(cut, 17.6) - 8.0 - plus; var y := size.y * 0.36; var hop := sin(fresh * PI)
	Kit.panel(self, Rect2(Vector2(4, 4), size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(Kit.INK.lerp(Kit.GOLD, 0.45 * fresh), 0.94))
	Kit.text(self, str(value), Vector2(x1 - 17.0 * k, y), int(28.0 * k) + int(8.0 * hop), Kit.GOLD if grown > 0 else Color.WHITE, Kit.num); Kit.text(self, sub, Vector2(x0, y), int(fsize * k), Kit.MIST, null, 0, 0, Kit.INK, x1 - x0 - 42.0 * k)
	var at := Vector2(x0 - 6.0, size.y - 16.0 * k); var w := x1 - at.x; var part := func(a: float, b: float, c: Color) -> void: if b > a: Kit.panel(self, Rect2(at.x + w * a / 99.0, at.y, w * (b - a) / 99.0, 8.0 * k), c, 0.4)
	part.call(0.0, 99.0, Color(1, 1, 1, 0.10)); part.call(0.0, float(most), Color(1, 1, 1, 0.16)); part.call(0.0, float(value - grown), Kit.TEAL if value - grown < 80 else Kit.ORANGE); part.call(float(value - grown), float(value), Kit.GOLD.lerp(Color.WHITE, fresh))
	if can: var b := Rect2(size.x - cut - plus, 0.0, plus + cut, size.y); var o := Vector2(b.get_center().x, size.y * 0.5); Kit.panel(self, b, Kit.GOLD); Ink.box(self, Rect2(o - Vector2(9, 2.5), Vector2(18, 5)), Kit.INK); Ink.box(self, Rect2(o - Vector2(2.5, 9), Vector2(5, 18)), Kit.INK)
	if has_focus(): Kit.frame(self, r, Kit.ORANGE, 3.0)
