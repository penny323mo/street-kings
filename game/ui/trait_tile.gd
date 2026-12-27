class_name TraitTile
extends SlantButton
## One trait of his own player: its name, and under it what it gives and what it costs, each in a colour of its own (CR-186).
var gives := ""
var costs := ""
static func of(t: Dictionary, sz: Vector2, chosen: bool, cb: Callable) -> TraitTile:
	var b := TraitTile.new(); b.label = Tx.s("trait." + t.id); b.custom_minimum_size = sz; b.size = sz; b.on = chosen; b.pressed.connect(cb); b.fsize = 24
	b.gives = Tx.s("mine.up", [Tx.s("short." + t.up), t.n]); b.costs = Tx.s("mine.down", [Tx.s("short." + t.dn), t.n]); return b
func _ready() -> void: super(); accessibility_name = "%s: %s, %s" % [label, gives, costs]
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var lit := hot or on; var cut := size.y * 0.22; var half := (size.x - cut) / 2.0 - 10.0
	Kit.panel(self, Rect2(r.position + Vector2(5, 5), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color((Kit.TEAL if on else Kit.INK).lerp(Kit.ORANGE, 1.0 if hot else 0.0), 0.94))
	if hot: Kit.frame(self, r, Kit.MIST, 3.0)
	if on: var q := Vector2(size.x - cut - 12.0, 15.0); draw_polyline(PackedVector2Array([q + Vector2(-8, 0), q + Vector2(-3, 5), q + Vector2(7, -6)]), Kit.MIST, 3.5, true)          # chosen, also while it is the lit one
	Kit.text(self, label, Vector2(size.x / 2, size.y * 0.33), fsize, Kit.MIST, null, 1, 0, Kit.INK, _room())
	Kit.text(self, gives, Vector2(size.x / 2 - 7.0, size.y * 0.74), 19, Color.WHITE if lit else Kit.TEAL.lightened(0.30), null, 2, 0, Kit.INK, half)
	Kit.text(self, costs, Vector2(size.x / 2 + 7.0, size.y * 0.74), 19, Kit.INK if lit else Kit.RED.lightened(0.35), null, 0, 0, Kit.INK, half)
