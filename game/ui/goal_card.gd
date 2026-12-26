class_name GoalCard
extends SlantButton
## What comes next and how far it is (CR-087). Pressing it goes there. from: how much of the bar was full before, so that it can grow in front of the player.
var goal := {}
var shown := 0.0
var from := -1.0
static func of(g: Dictionary, cb: Callable, sz: Vector2) -> GoalCard:
	var b := GoalCard.new(); b.goal = g; b.label = g.title; b.from = g.get("from", -1.0); b.custom_minimum_size = sz; b.size = sz; b.pressed.connect(cb); return b
func part() -> float: return clampf(float(goal.have) / maxf(goal.need, 1.0), 0.0, 1.0)
func _process(dt: float) -> void:
	super(dt); var to := part()
	if from >= 0.0: shown = from; from = -1.0
	if absf(shown - to) > 0.002: shown = lerpf(shown, to, 1.0 - exp(-dt * 3.5)); queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var d := size.y * 0.1; Kit.panel(self, Rect2(Vector2(5, 6), size), Color(0, 0, 0, 0.32), 0.1); Kit.panel(self, r, Color(Kit.INK, 0.92), 0.1); Kit.panel(self, Rect2(Vector2(d * 0.79, 0), Vector2(size.x - d * 0.79, 34)), Color(Kit.GOLD, 0.95), 0.1)
	var done: bool = goal.get("done", false)
	Kit.text(self, Tx.s("aim.done") if done else Tx.s("aim.next"), Vector2(d + 16, 17), 19, Kit.INK, null, 0, 0, Kit.INK, size.x - 60.0)
	var y := 34.0 + (size.y - 34.0) * 0.27; var h := 25.0; Glyph.draw(self, goal.icon, Vector2(d + 14 + h, y + 12), h, Kit.GOLD, Kit.INK); var x := d + 14 + h * 2 + 16
	Kit.text(self, goal.title, Vector2(x, y), 25, Kit.MIST, null, 0, 0, Kit.INK, size.x - x - 22.0); Kit.text(self, goal.text, Vector2(x - 2, y + 30), 18, Color(Kit.MIST, 0.86), Kit.body, 0, 0, Kit.INK, size.x - x - 20.0)
	var b := Rect2(Vector2(18, size.y - 40), Vector2(size.x - 118.0, 16)); Kit.panel(self, b, Color(1, 1, 1, 0.16), 0.5); if shown > 0.02: Kit.panel(self, Rect2(b.position, Vector2(maxf(b.size.x * shown, 12.0), 16)), Kit.GOLD if done else Kit.TEAL, 0.5)
	Kit.text(self, "%d/%d" % [goal.have, goal.need], Vector2(size.x - 24.0, size.y - 32), 22, Kit.MIST, Kit.num, 2)
	if has_focus(): Kit.frame(self, r, Kit.MIST, 3.0, 0.1)
